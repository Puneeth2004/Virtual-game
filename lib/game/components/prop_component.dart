import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../iso.dart';
import '../pg_layout.dart';
import 'block_component.dart';

/// Furniture placeholder art. Replace with sprites later.
class PropComponent extends PositionComponent {
  PropComponent(this.prop)
    : super(
        position: gridToWorld(prop.at.x.toDouble(), prop.at.y.toDouble()),
        priority: depthPriority(prop.at.x.toDouble(), prop.at.y.toDouble()),
      );
  final Prop prop;
  double _t = 0;

  @override
  void update(double dt) => _t += dt;

  @override
  void render(Canvas canvas) {
    final c = Vector2.zero();
    switch (prop.type) {
      case PropType.bed:
        drawIsoBox(canvas, c, 10, const Color(0xFF90A4AE), scale: 0.9);
        canvas.drawOval(
          const Rect.fromLTWH(-14, -20, 14, 8),
          Paint()..color = const Color(0xFFFFFFFF),
        );
      case PropType.desk:
        drawIsoBox(canvas, c, 18, const Color(0xFFA1887F), scale: 0.7);
      case PropType.telephone:
        drawIsoBox(canvas, c, 12, const Color(0xFF6D4C41), scale: 0.4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-8, -22, 16, 8), const Radius.circular(3)),
          Paint()..color = const Color(0xFFE53935),
        );
      case PropType.campfire:
        drawIsoBox(canvas, c, 4, const Color(0xFF5D4037), scale: 0.6);
        final flicker = 1 + 0.15 * sin(_t * 9);
        canvas
          ..drawOval(
            Rect.fromCenter(center: const Offset(0, -10), width: 18, height: 22 * flicker),
            Paint()..color = const Color(0xFFFF7043),
          )
          ..drawOval(
            Rect.fromCenter(center: const Offset(0, -8), width: 9, height: 12 * flicker),
            Paint()..color = const Color(0xFFFFEB3B),
          );
      case PropType.memoryWall:
        drawIsoBox(canvas, c, 46, const Color(0xFFD7CCC8), scale: 0.5);
        const colors = [Color(0xFF4FC3F7), Color(0xFFF06292), Color(0xFFAED581)];
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(
            Rect.fromLTWH(-12 + i * 8.0, -40 + (i % 2) * 10.0, 7, 9),
            Paint()..color = colors[i],
          );
        }
      case PropType.sofa:
        drawIsoBox(canvas, c, 12, const Color(0xFF7986CB), scale: 0.85);
      case PropType.chess:
        drawIsoBox(canvas, c, 14, const Color(0xFF424242), scale: 0.7);
        _label(canvas, '♟');
      case PropType.carrom:
        drawIsoBox(canvas, c, 10, const Color(0xFFFFCC80), scale: 0.9);
        _label(canvas, '🎯');
      case PropType.scribble:
        drawIsoBox(canvas, c, 30, const Color(0xFFFFFFFF), scale: 0.6);
        _label(canvas, '✏️');
    }
  }

  void _label(Canvas canvas, String text) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: const TextStyle(fontSize: 14)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -44));
  }
}
