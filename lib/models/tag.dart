import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum TagStatus { active, stale }

extension TagStatusX on TagStatus {
  String get label => switch (this) {
    TagStatus.active => 'Active',
    TagStatus.stale => 'Stale',
  };

  Color get color => switch (this) {
    TagStatus.active => AppColors.live,
    TagStatus.stale => AppColors.stale,
  };
}

/// A bluetooth tag positioned on the room's X/Y grid.
///
/// The zone is derived from the coordinates (see [zoneFor]) so the data
/// source only has to provide coordinates, buzzer and LED state.
class Tag {
  const Tag({
    required this.id,
    required this.name,
    required this.x,
    required this.y,
    required this.lastSeen,
    this.buzzer = false,
    this.led = false,
    this.rssi = -68,
    this.accuracy = 0.8,
  });

  final String id;
  final String name;
  final double x;
  final double y;
  final DateTime lastSeen;
  final bool buzzer;
  final bool led;
  final int rssi;
  final double accuracy;

  static const double gridWidth = 8;
  static const double gridHeight = 6;

  static const List<String> zones = ['Zone A', 'Zone B', 'Zone C', 'Zone D'];

  /// Buzzer and LED are driven together as one alert.
  bool get alert => buzzer || led;

  String get zone => zoneFor(x, y);

  static String zoneFor(double x, double y) {
    final left = x < gridWidth / 2;
    final top = y >= gridHeight / 2;
    if (left) return top ? 'Zone A' : 'Zone C';
    return top ? 'Zone B' : 'Zone D';
  }

  /// Active while the tag reported within the last hour, stale after that.
  TagStatus statusAt(DateTime now) {
    final age = now.difference(lastSeen);
    if (age.inMinutes < 60) return TagStatus.active;
    return TagStatus.stale;
  }

  String get coordinateLabel =>
      '${x.toStringAsFixed(1)}, ${y.toStringAsFixed(1)}';

  String get accuracyLabel => '±${accuracy.toStringAsFixed(1)} · $rssi dBm';

  Tag copyWith({
    String? id,
    String? name,
    double? x,
    double? y,
    DateTime? lastSeen,
    bool? buzzer,
    bool? led,
    int? rssi,
    double? accuracy,
  }) {
    return Tag(
      id: id ?? this.id,
      name: name ?? this.name,
      x: x ?? this.x,
      y: y ?? this.y,
      lastSeen: lastSeen ?? this.lastSeen,
      buzzer: buzzer ?? this.buzzer,
      led: led ?? this.led,
      rssi: rssi ?? this.rssi,
      accuracy: accuracy ?? this.accuracy,
    );
  }
}
