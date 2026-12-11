import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/painting.dart';

import '../iso.dart';
import '../characters.dart';
import '../pg_layout.dart';

/// A player avatar drawn from a [CharacterPreset]. Holds a continuous grid
/// position; movement is driven by the joystick (local player) or by remote
/// updates. Pure rendering + movement: no networking or permission logic.
class AvatarComponent extends PositionComponent {
  AvatarComponent({
    required this.name,
    required this.preset,
    required GridPoint start,
    this.isVisible,
  }) : gx = start.x.toDouble(),
       gy = start.y.toDouble(),
       super(anchor: Anchor.center);

  String name;
  CharacterPreset preset;
  double gx;
  double gy;

  /// Optional extra line under the name, e.g. "Offline · 💤 Sleeping".
  String? status;

  /// Hidden when false (e.g. inside a bedroom you're not in).
  bool Function()? isVisible;

  /// Shows a talking animation while true (voice activity).
  bool talking = false;

  bool _moving = false;
  double _t = 0;

  GridPoint get tile => GridPoint(gx.round(), gy.round());

  void teleportTo(GridPoint p) {
    gx = p.x.toDouble();
    gy = p.y.toDouble();
  }

  /// Moves by (dx, dy) grid units, one axis at a time so walls are slid along.
  /// [canStand] decides whether a tile may be entered.
  void moveBy(double dx, double dy, bool Function(GridPoint tile) canStand) {
    _moving = dx != 0 || dy != 0;
    if (dx != 0) {
      final nx = gx + dx;
      if (canStand(GridPoint(nx.round(), gy.round()))) gx = nx;
    }
    if (dy != 0) {
      final ny = gy + dy;
      if (canStand(GridPoint(gx.round(), ny.round()))) gy = ny;
    }
  }

  void say(String text) {
    children.whereType<SpeechBubble>().forEach((b) => b.removeFromParent());
    add(SpeechBubble(text));
  }

  @override
  void update(double dt) {
    _t += dt;
    position = gridToWorld(gx, gy);
    // +1 so an avatar draws above floor-level props on the same diagonal.
    priority = depthPriority(gx, gy) + 1;
  }

  @override
  void renderTree(Canvas canvas) {
    if (isVisible != null && !isVisible!()) return;
    super.renderTree(canvas);
  }

  @override
  void render(Canvas canvas) {
    final bob = _moving ? (math.sin(_t * 14) * 2).abs() : 0.0;
    final p = preset;
    canvas
      ..drawOval(const Rect.fromLTWH(-12, -5, 24, 10), Paint()..color = const Color(0x33000000))
      ..save()
      ..translate(0, -bob);
    // Body: dress silhouette for female presets, straight for male.
    final body = p.gender == Gender.female
        ? (Path()
            ..moveTo(-7, -30)
            ..lineTo(7, -30)
            ..lineTo(12, -2)
            ..lineTo(-12, -2)
            ..close())
        : (Path()..addRRect(
            RRect.fromRectAndRadius(const Rect.fromLTWH(-9, -30, 18, 28), const Radius.circular(6)),
          ));
    canvas
      ..drawPath(body, Paint()..color = p.outfit)
      ..drawCircle(const Offset(0, -38), 10, Paint()..color = p.skin);
    _drawHair(canvas, p);
    if (talking) {
      final open = 1.5 + 1.5 * math.sin(_t * 20).abs();
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -33), width: 5, height: open),
        Paint()..color = const Color(0xFF6D1B1B),
      );
    }
    canvas.restore();
    _text(canvas, name, const Offset(0, 4), 10, const Color(0xFF333333));
    if (status != null) _text(canvas, status!, const Offset(0, 16), 9, const Color(0xFF555555));
  }

  void _drawHair(Canvas canvas, CharacterPreset p) {
    final hair = Paint()..color = p.hair;
    switch (p.hairStyle) {
      case HairStyle.long:
        canvas
          ..drawArc(const Rect.fromLTWH(-11, -49, 22, 20), math.pi, math.pi, true, hair)
          ..drawRect(const Rect.fromLTWH(-11, -40, 4, 16), hair)
          ..drawRect(const Rect.fromLTWH(7, -40, 4, 16), hair);
      case HairStyle.bun:
        canvas
          ..drawArc(const Rect.fromLTWH(-11, -49, 22, 20), math.pi, math.pi, true, hair)
          ..drawCircle(const Offset(0, -51), 5, hair);
      case HairStyle.bob:
        canvas
          ..drawArc(const Rect.fromLTWH(-12, -49, 24, 22), math.pi, math.pi, true, hair)
          ..drawRect(const Rect.fromLTWH(-12, -39, 4, 8), hair)
          ..drawRect(const Rect.fromLTWH(8, -39, 4, 8), hair);
      case HairStyle.short:
        canvas.drawArc(const Rect.fromLTWH(-10, -48, 20, 16), math.pi, math.pi, true, hair);
      case HairStyle.spiky:
        final spikes = Path()..moveTo(-10, -40);
        for (var i = 0; i < 5; i++) {
          spikes
            ..lineTo(-8 + i * 4.5, -52)
            ..lineTo(-6 + i * 4.5, -44);
        }
        spikes
          ..lineTo(10, -40)
          ..close();
        canvas.drawPath(spikes, hair);
      case HairStyle.curly:
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(Offset(-8 + i * 4.0, -46 + (i % 2) * 2.0), 4, hair);
        }
    }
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
