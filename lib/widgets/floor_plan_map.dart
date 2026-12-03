import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/tag.dart';
import '../theme/app_colors.dart';

/// Grid floor plan with zone regions, receivers and the animated tag dot.
class FloorPlanMap extends StatefulWidget {
  const FloorPlanMap({
    super.key,
    required this.tag,
    this.compact = false,
    this.aspectRatio = 1.32,
  });

  final Tag tag;
  final bool compact;
  final double aspectRatio;

  @override
  State<FloorPlanMap> createState() => _FloorPlanMapState();
}

class _FloorPlanMapState extends State<FloorPlanMap>
    with TickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2600),
      )..repeat();

  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
    value: 1,
  );

  late Offset _from = Offset(widget.tag.x, widget.tag.y);
  late Offset _to = _from;

  Offset get _position =>
      Offset.lerp(_from, _to, Curves.easeOutCubic.transform(_move.value))!;

  @override
  void didUpdateWidget(covariant FloorPlanMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = Offset(widget.tag.x, widget.tag.y);
    if (next != _to) {
      _from = _position;
      _to = next;
      _move.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulse, _move]),
        builder: (context, _) {
          return CustomPaint(
            painter: FloorPlanPainter(
              position: _position,
              tagName: widget.tag.name,
              zone: widget.tag.zone,
              pulse: _pulse.value,
              compact: widget.compact,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class FloorPlanPainter extends CustomPainter {
  FloorPlanPainter({
    required this.position,
    required this.tagName,
    required this.zone,
    required this.pulse,
    required this.compact,
  });

  final Offset position;
  final String tagName;
  final String zone;
  final double pulse;
  final bool compact;

  static const double _gridWidth = Tag.gridWidth;
  static const double _gridHeight = Tag.gridHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final doorSpace = compact ? 17.0 : 24.0;
    final mapRect = Rect.fromLTWH(
      3,
      3,
      size.width - 6,
      size.height - 6 - doorSpace,
    );
    if (mapRect.width <= 0 || mapRect.height <= 0) return;

    final border = RRect.fromRectAndRadius(
      mapRect,
      const Radius.circular(15),
    );

    Offset toCanvas(double gx, double gy) => Offset(
      mapRect.left + (gx / _gridWidth) * mapRect.width,
      mapRect.top + (1 - gy / _gridHeight) * mapRect.height,
    );

    Rect gridRect(double x1, double y1, double x2, double y2) {
      final a = toCanvas(x1, y1);
      final b = toCanvas(x2, y2);
      return Rect.fromLTRB(
        math.min(a.dx, b.dx),
        math.min(a.dy, b.dy),
        math.max(a.dx, b.dx),
        math.max(a.dy, b.dy),
      );
    }

    canvas.drawRRect(
      border,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A1526), Color(0xFF08111F)],
        ).createShader(mapRect),
    );

    canvas.save();
    canvas.clipRRect(border);

    final gridPaint = Paint()
      ..color = AppColors.mapGrid
      ..strokeWidth = 1;
    for (var i = 1; i < _gridWidth; i++) {
      final x = mapRect.left + mapRect.width * i / _gridWidth;
      canvas.drawLine(Offset(x, mapRect.top), Offset(x, mapRect.bottom), gridPaint);
    }
    for (var i = 1; i < _gridHeight; i++) {
      final y = mapRect.top + mapRect.height * i / _gridHeight;
      canvas.drawLine(Offset(mapRect.left, y), Offset(mapRect.right, y), gridPaint);
    }

    // Zone regions, with the tag's zone highlighted.
    for (final z in Tag.zones) {
      final region = RRect.fromRectAndRadius(
        _zoneRegion(z, mapRect),
        const Radius.circular(10),
      );
      final active = z == zone;
      canvas.drawRRect(
        region,
        Paint()
          ..color = active
              ? AppColors.accentEnd.withValues(alpha: 0.07)
              : Colors.white.withValues(alpha: 0.015),
      );
      canvas.drawRRect(
        region,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = active
              ? AppColors.accentEnd.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.05),
      );
    }

    final labelStyle = TextStyle(
      color: Colors.white.withValues(alpha: 0.78),
      fontSize: compact ? 9.5 : 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
    );
    for (final z in Tag.zones) {
      final r = _zoneRegion(z, mapRect);
      final alignLeft = z == 'Zone A' || z == 'Zone C';
      _drawChip(
        canvas,
        text: z,
        center: Offset(
          alignLeft ? r.left + (compact ? 24 : 30) : r.right - (compact ? 24 : 30),
          r.top + (compact ? 11 : 14),
        ),
        style: labelStyle,
        fill: AppColors.mapLabelFill,
        border: Colors.white.withValues(alpha: 0.05),
        paddingH: 9,
        paddingV: 4,
      );
    }

    // Faint furniture blocks, like the reference floor plan.
    final wallPaint = Paint()..color = AppColors.mapWall;
    for (final r in [
      gridRect(0.25, 1.2, 0.9, 3.4),
      gridRect(7.1, 0.9, 7.75, 2.7),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(6)),
        wallPaint,
      );
    }

    final minX = toCanvas(3.15, 0).dx;
    final maxX = toCanvas(4.85, 0).dx;
    canvas.drawLine(
      Offset(minX, mapRect.bottom),
      Offset(maxX, mapRect.bottom),
      Paint()
        ..color = AppColors.accentEnd
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    final tagPoint = toCanvas(position.dx, position.dy);
    const receivers = [
      Offset(0.35, 0.35),
      Offset(4.0, 5.6),
      Offset(7.65, 0.35),
    ];

    final linkPaint = Paint()
      ..color = AppColors.accentEnd.withValues(alpha: 0.42)
      ..strokeWidth = 1.3;
    for (final receiver in receivers) {
      _drawDashed(canvas, toCanvas(receiver.dx, receiver.dy), tagPoint, linkPaint);
    }

    for (final receiver in receivers) {
      final p = toCanvas(receiver.dx, receiver.dy);
      final side = compact ? 10.0 : 13.0;
      final rect = Rect.fromCenter(center: p, width: side, height: side);
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(3));
      canvas.drawRRect(rrect, Paint()..color = AppColors.receiver);
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.55),
      );
    }

    // Pulsing tag marker.
    canvas.drawCircle(
      tagPoint,
      (compact ? 15 : 21) + pulse * 11,
      Paint()
        ..color = AppColors.accentEnd.withValues(alpha: 0.18 * (1 - pulse)),
    );
    canvas.drawCircle(
      tagPoint,
      compact ? 11 : 14,
      Paint()..color = AppColors.accentEnd.withValues(alpha: 0.14),
    );
    canvas.drawCircle(
      tagPoint,
      compact ? 7.5 : 10,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      tagPoint,
      compact ? 4.5 : 6.5,
      Paint()..color = AppColors.receiver,
    );

    _drawTagChip(canvas, tagPoint, mapRect);

    canvas.restore();

    canvas.drawRRect(
      border,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.mapBorder,
    );

    final doorLabel = TextPainter(
      text: TextSpan(
        text: 'Door',
        style: TextStyle(
          color: AppColors.textMuted.withValues(alpha: 0.9),
          fontSize: compact ? 9.5 : 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    doorLabel.paint(
      canvas,
      Offset(mapRect.center.dx - doorLabel.width / 2, mapRect.bottom + 5),
    );
  }

  Rect _zoneRegion(String zone, Rect mapRect) {
    const inset = 5.0;
    final gap = compact ? 3.0 : 5.0;
    final midX = mapRect.center.dx;
    final midY = mapRect.center.dy;
    return switch (zone) {
      'Zone A' => Rect.fromLTRB(
        mapRect.left + inset,
        mapRect.top + inset,
        midX - gap / 2,
        midY - gap / 2,
      ),
      'Zone B' => Rect.fromLTRB(
        midX + gap / 2,
        mapRect.top + inset,
        mapRect.right - inset,
        midY - gap / 2,
      ),
      'Zone C' => Rect.fromLTRB(
        mapRect.left + inset,
        midY + gap / 2,
        midX - gap / 2,
        mapRect.bottom - inset,
      ),
      _ => Rect.fromLTRB(
        midX + gap / 2,
        midY + gap / 2,
        mapRect.right - inset,
        mapRect.bottom - inset,
      ),
    };
  }

  void _drawChip(
    Canvas canvas, {
    required String text,
    required Offset center,
    required TextStyle style,
    required Color fill,
    required Color border,
    required double paddingH,
    required double paddingV,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final rect = Rect.fromCenter(
      center: center,
      width: tp.width + paddingH * 2,
      height: tp.height + paddingV * 2,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(7));
    canvas.drawRRect(rrect, Paint()..color = fill);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = border,
    );
    tp.paint(canvas, Offset(rect.left + paddingH, rect.top + paddingV));
  }

  void _drawTagChip(Canvas canvas, Offset point, Rect mapRect) {
    final tp = TextPainter(
      text: TextSpan(
        text: tagName,
        style: TextStyle(
          color: Colors.white,
          fontSize: compact ? 10 : 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: mapRect.width * 0.55);

    const padH = 10.0;
    const padV = 5.0;
    final width = tp.width + padH * 2;
    final height = tp.height + padV * 2;
    final showAbove = point.dy - 18 - height > mapRect.top;

    final left = (point.dx - width / 2)
        .clamp(mapRect.left + 6, mapRect.right - width - 6)
        .toDouble();
    final top = (showAbove ? point.dy - 18 - height : point.dy + 18)
        .clamp(mapRect.top + 6, mapRect.bottom - height - 6)
        .toDouble();

    final rect = Rect.fromLTWH(left, top, width, height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(9));
    canvas.drawRRect(
      rrect,
      Paint()..color = const Color(0xFF0A1424).withValues(alpha: 0.94),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.16),
    );
    tp.paint(canvas, Offset(rect.left + padH, rect.top + padV));
  }

  void _drawDashed(Canvas canvas, Offset from, Offset to, Paint paint) {
    final delta = to - from;
    final distance = delta.distance;
    if (distance <= 0) return;
    final direction = delta / distance;
    var travelled = 0.0;
    while (travelled < distance) {
      final end = math.min(travelled + 5, distance);
      canvas.drawLine(from + direction * travelled, from + direction * end, paint);
      travelled += 9;
    }
  }

  @override
  bool shouldRepaint(covariant FloorPlanPainter oldDelegate) {
    return oldDelegate.position != position ||
        oldDelegate.pulse != pulse ||
        oldDelegate.tagName != tagName ||
        oldDelegate.zone != zone ||
        oldDelegate.compact != compact;
  }
}
