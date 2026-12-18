import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/painting.dart';

import '../iso.dart';
import '../art/chibi_painter.dart';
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
  double _walk = 0;
  late final double _blinkOffset = (name.hashCode % 100) / 25;

  /// Facing, derived from the last movement direction on screen.
  bool facingFront = true;
  bool facingRight = true;

  /// Sitting pose (e.g. on a sofa). A seated player stays put until they
  /// press Stand up.
  bool sitting = false;

  GridPoint get tile => GridPoint(gx.round(), gy.round());

  void teleportTo(GridPoint p) {
    gx = p.x.toDouble();
    gy = p.y.toDouble();
  }

  /// Moves by (dx, dy) grid units, one axis at a time so walls are slid along.
  /// [canStand] decides whether a tile may be entered.
  void moveBy(double dx, double dy, bool Function(GridPoint tile) canStand) {
    _moving = dx != 0 || dy != 0;
    if (_moving) {
      // Grid delta -> screen direction.
      final sx = dx - dy, sy = dx + dy;
      if (sx.abs() > 1e-6) facingRight = sx > 0;
      if (sy.abs() > 1e-6) facingFront = sy > 0;
    }
    if (dx != 0) {
      final nx = gx + dx;
      if (canStand(GridPoint(nx.round(), gy.round()))) {
        gx = nx;
      } else {
        final sy = _slide(gy, dx.abs(), (row) => canStand(GridPoint(nx.round(), row)));
        if (canStand(GridPoint(gx.round(), sy.round()))) gy = sy;
      }
    }
    if (dy != 0) {
      final ny = gy + dy;
      if (canStand(GridPoint(gx.round(), ny.round()))) {
        gy = ny;
      } else {
        final sx = _slide(gx, dy.abs(), (col) => canStand(GridPoint(col, ny.round())));
        if (canStand(GridPoint(sx.round(), gy.round()))) gx = sx;
      }
    }
  }

  /// Corner sliding: when blocked, ease the other axis toward the nearest
  /// open lane (e.g. a doorway you're slightly off-centre of).
  static double _slide(double v, double step, bool Function(int lane) open) {
    final lo = v.floor(), hi = v.ceil();
    final target = open(v.round())
        ? null
        : (open(lo) && (v - lo) < 0.75)
        ? lo
        : (open(hi) && (hi - v) < 0.75)
        ? hi
        : null;
    if (target == null) return v;
    final d = target - v;
    return v + d.sign * (d.abs() < step ? d.abs() : step);
  }

  void say(String text) {
    children.whereType<SpeechBubble>().forEach((b) => b.removeFromParent());
    add(SpeechBubble(text));
  }

  @override
  void update(double dt) {
    _t += dt;
    if (_moving) _walk += dt * 11;
    position = gridToWorld(gx, gy);
    // +1 so an avatar draws above floor-level props on the same diagonal.
    priority = depthPriority(gx, gy) + (sitting ? 250 : 1);
  }

  @override
  void renderTree(Canvas canvas) {
    if (isVisible != null && !isVisible!()) return;
    super.renderTree(canvas);
  }

  @override
  void render(Canvas canvas) {
    paintChibi(
      canvas,
      preset,
      front: facingFront,
      right: facingRight,
      walk: _walk,
      moving: _moving,
      sitting: sitting,
      talking: talking,
      t: _t + _blinkOffset,
    );
    _nameTag(canvas);
  }

  void _nameTag(Canvas canvas) {
    final tp = TextPainter(
      text: TextSpan(
        text: name,
        style: const TextStyle(fontSize: 10, color: Color(0xFFFFF6E6), fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final r = Rect.fromCenter(
      center: const Offset(0, 9),
      width: tp.width + 12,
      height: tp.height + 4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(8)),
      Paint()..color = const Color(0xCC5D4037),
    );
    tp.paint(canvas, Offset(r.left + 6, r.top + 2));
    if (status != null) {
      final sp = TextPainter(
        text: TextSpan(
          text: status,
          style: const TextStyle(
            fontSize: 9,
            color: Color(0xFF5D4037),
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final sr = Rect.fromCenter(
        center: Offset(0, r.bottom + 8),
        width: sp.width + 10,
        height: sp.height + 3,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(sr, const Radius.circular(7)),
        Paint()..color = const Color(0xDDFFF6E6),
      );
      sp.paint(canvas, Offset(sr.left + 5, sr.top + 1.5));
    }
  }
}

/// Comic speech bubble. Child of the avatar so it tracks movement; removes
/// itself after 5 seconds.
class SpeechBubble extends PositionComponent {
  SpeechBubble(this.text) : super(position: Vector2(0, -62));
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
    final fill = Paint()..color = const Color(0xFFFFFDF7);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF5D4037);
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
