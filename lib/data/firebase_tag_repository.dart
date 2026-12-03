import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

import '../models/tag.dart';
import 'tag_repository.dart';

/// Realtime Database implementation of [TagRepository].
///
///   tags/{MAC}/location -> written by the Docker pipeline (read only here)
///   tags/{MAC}/name     -> written by the app
///   tags/{MAC}/alert    -> written by the app, buzzer + LED together
class FirebaseTagRepository implements TagRepository {
  FirebaseTagRepository([FirebaseDatabase? database])
    : _tags = (database ?? FirebaseDatabase.instance).ref('tags');

  final DatabaseReference _tags;

  // ── fetch ────────────────────────────────────────────────────────────────

  @override
  Stream<List<Tag>> watchTags() {
    return _tags.onValue.map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return <Tag>[];

      final tags = <Tag>[];
      value.forEach((key, raw) {
        final tag = _fromNode(key.toString(), raw);
        if (tag != null) tags.add(tag);
      });
      return tags;
    });
  }

  // ── send ─────────────────────────────────────────────────────────────────

  static const Duration _lookupTimeout = Duration(seconds: 10);

  @override
  Future<Tag> addTag({required String name, required String mac}) async {
    final ref = _tags.child(mac);

    // Only MACs the pipeline has already located can be added. The timeout
    // keeps the UI from spinning forever if the device is offline.
    final location = await ref.child('location').get().timeout(_lookupTimeout);
    if (!location.exists) throw TagNotFoundException(mac);

    await ref.update({'name': name, 'alert': false}).timeout(_lookupTimeout);

    final snapshot = await ref.get().timeout(_lookupTimeout);
    final tag = _fromNode(mac, snapshot.value);
    if (tag == null) throw TagNotFoundException(mac);
    return tag;
  }

  @override
  Future<void> renameTag(String id, String name) =>
      _tags.child(id).update({'name': name});

  /// Clears only the app's fields. `location` belongs to the pipeline.
  @override
  Future<void> deleteTag(String id) =>
      _tags.child(id).update({'name': null, 'alert': null});

  @override
  Future<void> setAlert(String id, bool on) =>
      _tags.child(id).update({'alert': on});

  // ── parsing ──────────────────────────────────────────────────────────────

  Tag? _fromNode(String id, Object? raw) {
    if (raw is! Map) return null;

    // Not added in the app yet.
    final name = raw['name'];
    if (name is! String || name.trim().isEmpty) return null;

    // The pipeline has not reported a position.
    final loc = raw['location'];
    if (loc is! Map) return null;
    final x = _num(loc['x']);
    final y = _num(loc['y']);
    if (x == null || y == null) return null;

    final alert = raw['alert'] == true;
    return Tag(
      id: id,
      name: name,
      x: x,
      y: y,
      lastSeen: _fromSeconds(_num(loc['last_updated'])),
      buzzer: alert,
      led: alert,
      rssi: _averageRssi(loc['filtered_rssi']),
      accuracy: _num(loc['rmse_residual']) ?? 1,
    );
  }

  int _averageRssi(Object? filtered) {
    if (filtered is! Map) return -70;
    final values = filtered.values.whereType<num>().toList();
    if (values.isEmpty) return -70;
    return (values.reduce((a, b) => a + b) / values.length).round();
  }

  double? _num(Object? v) => v is num ? v.toDouble() : null;

  /// `last_updated` is epoch seconds with decimals.
  DateTime _fromSeconds(double? s) =>
      DateTime.fromMillisecondsSinceEpoch(s == null ? 0 : (s * 1000).round());
}
