import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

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

/// A bedroom door facing the hallway, labelled with the owner's name.
class DoorComponent extends PositionComponent {
  DoorComponent(this.door)
    : super(
        position: gridToWorld(door.tile.x.toDouble(), door.tile.y.toDouble()),
        priority: depthPriority(door.tile.x.toDouble(), door.tile.y.toDouble()),
      );
  final Door door;
  bool isOpen = false;
  String label = 'Vacant';
  int noteCount = 0;

  @override
  void render(Canvas canvas) {
    const wood = Color(0xFF8D6E63);
    if (isOpen) {
      drawIsoBox(canvas, Vector2.zero(), 3, wood, scale: 0.9);
    } else {
      drawIsoBox(canvas, Vector2.zero(), 20, wood, scale: 0.9);
      canvas.drawCircle(const Offset(10, -6), 3, Paint()..color = const Color(0xFFFFD54F));
    }
    final tp = TextPainter(
      text: TextSpan(
        text: '${door.room.label} · $label',
        style: const TextStyle(fontSize: 10, color: Color(0xFFFFFFFF), fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final r = Rect.fromCenter(
      center: const Offset(0, -40),
      width: tp.width + 10,
      height: tp.height + 4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(6)),
      Paint()..color = const Color(0xCC3E2723),
    );
    tp.paint(canvas, Offset(-tp.width / 2, r.top + 2));
  }
}
