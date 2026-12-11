import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/painting.dart';

import '../iso.dart';
import '../pg_layout.dart';

/// A player avatar. Holds a continuous grid position and walks a tile path,
/// interpolating smoothly every frame. Pure rendering + movement: no
/// networking or permission logic lives here.
class AvatarComponent extends PositionComponent {
  AvatarComponent({required this.name, required this.color, required GridPoint start})
    : gx = start.x.toDouble(),
      gy = start.y.toDouble(),
      super(anchor: Anchor.center);

  final String name;
  final Color color;
  double gx;
  double gy;

  /// Tiles per second.
  double speed = 4;
  final List<GridPoint> _path = [];

  /// Emoji status shown above offline friends (e.g. 💤).
  String? status;

  /// Asked before stepping onto each tile; return false to stop walking.
  bool Function(GridPoint next)? beforeStep;

  GridPoint get tile => GridPoint(gx.round(), gy.round());
  bool get isMoving => _path.isNotEmpty;

  void walk(List<GridPoint> path) {
    _path
      ..clear()
      ..addAll(path);
  }

  void stop() => _path.clear();

  /// Remote avatars: glide toward a target without a path.
  void teleportTo(GridPoint p) {
    gx = p.x.toDouble();
    gy = p.y.toDouble();
    _path.clear();
  }

  void say(String text) {
    children.whereType<SpeechBubble>().forEach((b) => b.removeFromParent());
    add(SpeechBubble(text));
  }

  @override
  void update(double dt) {
    if (_path.isNotEmpty) {
      final next = _path.first;
      if (beforeStep != null && (gx.round() != next.x || gy.round() != next.y)) {
        final arrivedAtCurrent = (gx - gx.round()).abs() < 0.001 && (gy - gy.round()).abs() < 0.001;
        if (arrivedAtCurrent && !beforeStep!(next)) {
          _path.clear();
        }
      }
      if (_path.isNotEmpty) {
        final dx = next.x - gx, dy = next.y - gy;
        final dist = dx * dx + dy * dy;
        final step = speed * dt;
        if (dist <= step * step) {
          gx = next.x.toDouble();
          gy = next.y.toDouble();
          _path.removeAt(0);
        } else {
          final norm = step / math.sqrt(dist);
          gx += dx * norm;
          gy += dy * norm;
        }
      }
    }
    position = gridToWorld(gx, gy);
    // +1 so an avatar draws above floor-level props on the same diagonal.
    priority = depthPriority(gx, gy) + 1;
  }

  @override
  void render(Canvas canvas) {
    canvas
      ..drawOval(const Rect.fromLTWH(-12, -5, 24, 10), Paint()..color = const Color(0x33000000))
      ..drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-9, -30, 18, 28), const Radius.circular(8)),
        Paint()..color = color,
      )
      ..drawCircle(const Offset(0, -38), 10, Paint()..color = const Color(0xFFFFE0BD));
    _text(canvas, name, const Offset(0, 4), 10, const Color(0xFF333333));
    if (status != null) _text(canvas, status!, const Offset(0, -66), 16, const Color(0xFF000000));
  }

  void _text(Canvas canvas, String s, Offset at, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontSize: size, color: color, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width / 2, 0));
  }
}

/// Comic speech bubble. Child of the avatar so it tracks movement; removes
/// itself after 5 seconds.
class SpeechBubble extends PositionComponent {
  SpeechBubble(this.text) : super(position: Vector2(0, -56));
  final String text;
  late final TextPainter _tp;

  @override
  Future<void> onLoad() async {
    _tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontSize: 12, color: Color(0xFF222222)),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: 140);
    add(RemoveEffect(delay: 5));
  }

  @override
  void render(Canvas canvas) {
    final w = _tp.width + 16, h = _tp.height + 10;
    final rect = Rect.fromLTWH(-w / 2, -h - 8, w, h);
    final fill = Paint()..color = const Color(0xFFFFFFFF);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF222222);
    final tail = Path()
      ..moveTo(-5, -9)
      ..lineTo(0, 0)
      ..lineTo(6, -9);
    canvas
      ..drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(10)), fill)
      ..drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(10)), stroke)
      ..drawPath(tail, fill)
      ..drawPath(tail, stroke);
    _tp.paint(canvas, Offset(rect.left + 8, rect.top + 5));
  }
}
