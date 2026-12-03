import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/tag_repository.dart';
import '../models/tag.dart';

enum TagFilter { all, active, stale }

extension TagFilterX on TagFilter {
  String get label => switch (this) {
    TagFilter.all => 'All',
    TagFilter.active => 'Active',
    TagFilter.stale => 'Stale',
  };

  bool matches(TagStatus status) => switch (this) {
    TagFilter.all => true,
    TagFilter.active => status == TagStatus.active,
    TagFilter.stale => status == TagStatus.stale,
  };
}

/// Holds the backend list plus the current search / filter state.
class TagStore extends ChangeNotifier {
  TagStore(this._repository) {
    _subscription = _repository.watchTags().listen(
      _onTags,
      onError: (Object e) {
        _loading = false;
        notifyListeners();
      },
    );
  }

  static const Duration ringDuration = Duration(seconds: 10);

  final TagRepository _repository;
  StreamSubscription<List<Tag>>? _subscription;

  List<Tag> _tags = const [];
  String _query = '';
  TagFilter _filter = TagFilter.all;
  String? _zoneFilter;
  bool _loading = true;

  /// Tags whose buzzer/LED is currently ringing from this app session.
  final Set<String> _ringing = {};
  final Map<String, Timer> _ringTimers = {};

  bool get isLoading => _loading;
  String get query => _query;
  TagFilter get filter => _filter;
  String? get zoneFilter => _zoneFilter;
  bool get hasActiveFilters =>
      _query.trim().isNotEmpty ||
      _filter != TagFilter.all ||
      _zoneFilter != null;

  List<Tag> get visibleTags {
    final now = DateTime.now();
    final query = _query.trim().toLowerCase();
    final tags = _tags.where((tag) {
      final matchesQuery =
          query.isEmpty ||
          tag.name.toLowerCase().contains(query) ||
          tag.zone.toLowerCase().contains(query);
      final matchesZone = _zoneFilter == null || tag.zone == _zoneFilter;
      return matchesQuery && matchesZone && _filter.matches(tag.statusAt(now));
    }).toList()..sort((a, b) => b.lastSeen.compareTo(a.lastSeen));
    return tags;
  }

  Tag? tagById(String id) {
    for (final tag in _tags) {
      if (tag.id == id) return tag;
    }
    return null;
  }

  void _onTags(List<Tag> tags) {
    _tags = tags;
    _loading = false;
    notifyListeners();
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  void setFilter(TagFilter value) {
    if (_filter == value) return;
    _filter = value;
    notifyListeners();
  }

  void setZoneFilter(String? zone) {
    if (_zoneFilter == zone) return;
    _zoneFilter = zone;
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _filter = TagFilter.all;
    _zoneFilter = null;
    notifyListeners();
  }

  Future<Tag> addTag({required String name, required String mac}) {
    return _repository.addTag(name: name, mac: mac);
  }

  Future<void> renameTag(String id, String name) =>
      _repository.renameTag(id, name);

  Future<void> deleteTag(String id) {
    _cancelRing(id);
    return _repository.deleteTag(id);
  }

  bool isRinging(String id) => _ringing.contains(id);

  /// Turns the buzzer and LED on, then automatically off after [ringDuration].
  /// The timer lives here (not in a page) so leaving the detail screen cannot
  /// leave the tag ringing forever.
  Future<void> ringBuzzer(String id) async {
    if (_ringing.contains(id)) return;

    _ringTimers.remove(id)?.cancel();
    _ringing.add(id);
    notifyListeners();

    try {
      await _repository.setAlert(id, true);
    } catch (_) {
      _ringing.remove(id);
      notifyListeners();
      rethrow;
    }

    _ringTimers[id] = Timer(ringDuration, () async {
      _ringTimers.remove(id);
      try {
        await _repository
            .setAlert(id, false)
            .timeout(const Duration(seconds: 5));
      } catch (_) {
        // Best effort: the tag still turns its buzzer off on its own.
      }
      _ringing.remove(id);
      notifyListeners();
    });
  }

  Future<void> setAlert(String id, bool on) => _repository.setAlert(id, on);

  void _cancelRing(String id) {
    _ringTimers.remove(id)?.cancel();
    _ringing.remove(id);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    for (final timer in _ringTimers.values) {
      timer.cancel();
    }
    _ringTimers.clear();
    super.dispose();
  }
}
