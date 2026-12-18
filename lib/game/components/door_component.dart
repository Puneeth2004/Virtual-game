import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../art/iso_pen.dart';
import '../art/palette.dart';
import '../iso.dart';
import '../pg_layout.dart';

/// A wooden bedroom door in the hallway wall: panelled leaf, brass knob,
/// letter plate, owner name plate, doormat and any sticky notes.
class DoorComponent extends PositionComponent {
  DoorComponent(this.door)
    : super(
        position: gridToWorld(door.tile.x.toDouble(), door.tile.y.toDouble()),
        priority: depthPriority(door.tile.x.toDouble(), door.tile.y.toDouble()) + 2,
      );
  final Door door;
  bool isOpen = false;
  String ownerName = 'Vacant';
  int noteCount = 0;
  double _swing = 0;

  /// The door is on a wall running along y; the hallway is on this side.
  double get _hallSide => door.outside.x > door.tile.x ? 1 : -1;

  @override
  void update(double dt) {
    final target = isOpen ? 1.0 : 0.0;
    _swing += (target - _swing).clamp(-dt * 4, dt * 4);
  }

  @override
  void render(Canvas canvas) {
    final pen = IsoPen(canvas);
    const a = -0.34, b = 0.34, h = 37.0;
    // Doormat on the hallway side.
    final mx = _hallSide * 0.72;
    pen.floorRect(
      mx - 0.2,
      mx + 0.2,
      -0.3,
      0.3,
      0.5,
      const Color(0xFF8E6E53),
      stroke: IsoPen.shade(const Color(0xFF8E6E53), 0.3),
    );
    // Frame.
    pen.faceX(
      0,
      a - 0.06,
      b + 0.06,
      0,
      h + 5,
      Palette.woodLight,
      stroke: IsoPen.shade(Palette.wood, 0.4),
    );
    // Dark doorway behind the leaf.
    pen.faceX(0, a, b, 0, h, const Color(0xFF3B2618));
    if (_swing < 0.98) {
      // Closed leaf narrows toward the hinge as it swings open.
      final w = (b - a) * (1 - _swing);
      final la = a, lb = a + w;
      pen.faceX(0, la, lb, 0, h, Palette.wood, stroke: Palette.woodDark);
      if (w > 0.2) {
        final inset = IsoPen.shade(Palette.wood, 0.12);
        pen.faceX(
          0,
          la + w * 0.15,
          lb - w * 0.15,
          24,
          h - 5,
          inset,
          stroke: Palette.woodDark.withValues(alpha: 0.5),
        );
        pen.faceX(
          0,
          la + w * 0.15,
          lb - w * 0.15,
          5,
          20,
          inset,
          stroke: Palette.woodDark.withValues(alpha: 0.5),
        );
        // Knob and letter plate.
        pen.circle(
          IsoPen.pt(0, lb - w * 0.12, 20),
          2.2,
          const Color(0xFFE8C15A),
          stroke: const Color(0xFF9C7A23),
        );
        final plate = IsoPen.pt(0, la + w / 2, h - 13);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: plate, width: 14, height: 10),
            const Radius.circular(2),
          ),
          Paint()..color = const Color(0xFFE8C15A),
        );
        pen.text(
          door.room.label.substring(door.room.label.length - 1),
          plate,
          size: 8,
          color: Palette.woodDark,
        );
      }
      if (noteCount > 0 && w > 0.3) {
        for (var i = 0; i < noteCount.clamp(1, 3); i++) {
          final c = IsoPen.pt(0, la + w * (0.3 + i * 0.18), 30 - i * 4.0);
          canvas.drawRect(
            Rect.fromCenter(center: c, width: 7, height: 7),
            Paint()
              ..color = [
                const Color(0xFFFFF176),
                const Color(0xFFFFAB91),
                const Color(0xFF80DEEA),
              ][i % 3],
          );
        }
      }
    } else {
      // Fully open: leaf against the inside wall.
      final s = -_hallSide * 0.55;
      pen.faceY(a, 0, s, 0, h, IsoPen.shade(Palette.wood, 0.1), stroke: Palette.woodDark);
    }
    // Doorbell beside the frame.
    pen.circle(IsoPen.pt(0, b + 0.12, 22), 2.4, const Color(0xFFFFD54F), stroke: Palette.woodDark);
    _namePlate(pen);
  }

  void _namePlate(IsoPen pen) {
    final c = IsoPen.pt(0, 0, 58);
    final label = '${door.room.label}  ·  $ownerName';
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(fontSize: 10, color: Palette.woodDark, fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final r = Rect.fromCenter(center: c, width: tp.width + 16, height: tp.height + 8);
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(8));
    pen.canvas
      ..drawRRect(rr.shift(const Offset(0, 2)), Paint()..color = const Color(0x33000000))
      ..drawRRect(rr, Paint()..color = Palette.cream)
      ..drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Palette.woodLight,
      );
    tp.paint(pen.canvas, Offset(r.left + 8, r.top + 4));
  }
}
