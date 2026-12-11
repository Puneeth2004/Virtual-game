import 'dart:ui';

import 'package:flame/components.dart';

import '../iso.dart';
import '../pg_layout.dart';

/// Draws an isometric box sitting on tile (gx, gy).
void drawIsoBox(Canvas canvas, Vector2 c, double height, Color top, {double scale = 1}) {
  final hw = tileWidth / 2 * scale, hh = tileHeight / 2 * scale;
  final left = Path()
    ..moveTo(c.x - hw, c.y)
    ..lineTo(c.x, c.y + hh)
    ..lineTo(c.x, c.y + hh - height)
    ..lineTo(c.x - hw, c.y - height)
    ..close();
  final right = Path()
    ..moveTo(c.x + hw, c.y)
    ..lineTo(c.x, c.y + hh)
    ..lineTo(c.x, c.y + hh - height)
    ..lineTo(c.x + hw, c.y - height)
    ..close();
  final cap = Path()
    ..moveTo(c.x, c.y - hh - height)
    ..lineTo(c.x + hw, c.y - height)
    ..lineTo(c.x, c.y + hh - height)
    ..lineTo(c.x - hw, c.y - height)
    ..close();
  canvas
    ..drawPath(left, Paint()..color = Color.lerp(top, const Color(0xFF000000), 0.25)!)
    ..drawPath(right, Paint()..color = Color.lerp(top, const Color(0xFF000000), 0.4)!)
    ..drawPath(cap, Paint()..color = top);
}

/// A wall block. Depth-sorted with the painter's algorithm.
class WallComponent extends PositionComponent {
  WallComponent(this.grid)
    : super(
        position: gridToWorld(grid.x.toDouble(), grid.y.toDouble()),
        priority: depthPriority(grid.x.toDouble(), grid.y.toDouble()),
      );
  final GridPoint grid;

  static const _wallColor = Color(0xFFB9AFA3);

  @override
  void render(Canvas canvas) => drawIsoBox(canvas, Vector2.zero(), 20, _wallColor);
}

/// A bedroom door. Locked (solid) by default; drawn open when unlocked.
class DoorComponent extends PositionComponent {
  DoorComponent(this.grid, this.room)
    : super(
        position: gridToWorld(grid.x.toDouble(), grid.y.toDouble()),
        priority: depthPriority(grid.x.toDouble(), grid.y.toDouble()),
      );
  final GridPoint grid;
  final RoomId room;
  bool isOpen = false;

  @override
  void render(Canvas canvas) {
    if (isOpen) {
      drawIsoBox(canvas, Vector2.zero(), 4, const Color(0xFF8D6E63), scale: 0.9);
    } else {
      drawIsoBox(canvas, Vector2.zero(), 20, const Color(0xFF8D6E63), scale: 0.9);
      // Little doorbell light.
      canvas.drawCircle(const Offset(10, -8), 3, Paint()..color = const Color(0xFFFFD54F));
    }
  }
}
