import 'dart:async';
import 'dart:math';

import '../models/tag.dart';
import 'tag_repository.dart';

/// In-memory stand-in for Firestore while the Firebase project is being set up.
///
/// It behaves like a remote source: changes are emitted on a broadcast stream
/// after a small latency, so the UI already handles loading and async states.
class FakeTagRepository implements TagRepository {
  FakeTagRepository() {
    _tags = _seed();
    _controller = StreamController<List<Tag>>.broadcast(onListen: _emit);
  }

  static const Duration _latency = Duration(milliseconds: 200);

  /// Buzzer + LED stay on for five minutes, like the firmware rule.
  static const Duration alertDuration = Duration(minutes: 5);

  late List<Tag> _tags;
  late final StreamController<List<Tag>> _controller;
  final Map<String, Timer> _alertTimers = {};
  final Random _random = Random();

  @override
  Stream<List<Tag>> watchTags() => _controller.stream;

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(List<Tag>.unmodifiable(_tags));
    }
  }

  void _replace(String id, Tag Function(Tag tag) update) {
    _tags = [
      for (final tag in _tags)
        if (tag.id == id) update(tag) else tag,
    ];
    _emit();
  }

  @override
  Future<Tag> addTag({required String name, required String mac}) async {
    await Future<void>.delayed(_latency);

    // Stand-in for reading the tag's latest X/Y from Firebase. The firmware
    // already reported a position for this MAC, the app never invents one.
    final position = _latestReadingFor(mac);
    final tag = Tag(
      id: mac,
      name: name,
      x: position.$1,
      y: position.$2,
      lastSeen: DateTime.now(),
      rssi: -55 - _random.nextInt(26),
      accuracy: 0.5 + _random.nextDouble() * 0.7,
    );

    _tags = [tag, ..._tags];
    _emit();
    return tag;
  }

  @override
  Future<void> renameTag(String id, String name) async {
    await Future<void>.delayed(_latency);
    _replace(id, (tag) => tag.copyWith(name: name));
  }

  @override
  Future<void> deleteTag(String id) async {
    await Future<void>.delayed(_latency);
    _alertTimers.remove(id)?.cancel();
    _tags = _tags.where((tag) => tag.id != id).toList();
    _emit();
  }

  Future<Tag> refreshLocation(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));

    final current = _tags.firstWhere((tag) => tag.id == id);
    final nextX = (current.x + (_random.nextDouble() - 0.5) * 1.6)
        .clamp(0.3, Tag.gridWidth - 0.3)
        .toDouble();
    final nextY = (current.y + (_random.nextDouble() - 0.5) * 1.6)
        .clamp(0.3, Tag.gridHeight - 0.3)
        .toDouble();
    final updated = current.copyWith(
      x: nextX,
      y: nextY,
      lastSeen: DateTime.now(),
      rssi: -55 - _random.nextInt(26),
      accuracy: 0.4 + _random.nextDouble() * 0.8,
    );
    _replace(id, (_) => updated);
    return updated;
  }

  @override
  Future<void> setAlert(String id, bool on) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _alertTimers.remove(id)?.cancel();
    _replace(id, (tag) => tag.copyWith(buzzer: on, led: on));
    if (on) _scheduleAlertOff(id);
  }

  void _scheduleAlertOff(String id) {
    _alertTimers[id]?.cancel();
    _alertTimers[id] = Timer(alertDuration, () {
      _alertTimers.remove(id);
      _replace(id, (tag) => tag.copyWith(buzzer: false, led: false));
    });
  }

  /// Deterministic pseudo "latest reading" so the same MAC always lands in the
  /// same place while Firebase is not connected yet.
  (double, double) _latestReadingFor(String mac) {
    final hash = mac.codeUnits.fold<int>(
      7,
      (value, unit) => (value * 31 + unit) & 0x7fffffff,
    );
    final x = 0.6 + (hash % 68) / 10;
    final y = 0.6 + ((hash ~/ 68) % 48) / 10;
    return (x, y);
  }

  List<Tag> _seed() {
    final now = DateTime.now();
    return [
      Tag(
        id: 'A4:C1:38:9F:2B:01',
        name: 'Toolbox Tag',
        x: 5.4,
        y: 4.3,
        lastSeen: now.subtract(const Duration(minutes: 2)),
        rssi: -61,
        accuracy: 0.6,
      ),
      Tag(
        id: 'A4:C1:38:9F:2B:02',
        name: 'Camera Bag',
        x: 2.1,
        y: 4.6,
        lastSeen: now.subtract(const Duration(minutes: 14)),
        rssi: -70,
        accuracy: 0.9,
      ),
      Tag(
        id: 'A4:C1:38:9F:2B:03',
        name: 'Laptop Case',
        x: 5.9,
        y: 1.4,
        lastSeen: now.subtract(const Duration(minutes: 68)),
        rssi: -78,
        accuracy: 1.1,
      ),
      Tag(
        id: 'A4:C1:38:9F:2B:04',
        name: 'Spare Keys',
        x: 1.8,
        y: 1.9,
        lastSeen: now.subtract(const Duration(hours: 26)),
        rssi: -82,
        accuracy: 1.4,
      ),
      Tag(
        id: 'A4:C1:38:9F:2B:05',
        name: 'Drone Case',
        x: 6.8,
        y: 2.2,
        lastSeen: now.subtract(const Duration(hours: 30)),
        rssi: -85,
        accuracy: 1.6,
      ),
      Tag(
        id: 'A4:C1:38:9F:2B:06',
        name: 'Cable Box',
        x: 3.1,
        y: 5.1,
        lastSeen: now.subtract(const Duration(days: 3)),
        rssi: -88,
        accuracy: 1.8,
      ),
    ];
  }
}
