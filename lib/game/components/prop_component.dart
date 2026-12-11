import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../iso.dart';
import '../pg_layout.dart';
import 'block_component.dart';

/// Furniture placeholder art. Replace with sprites later.
class PropComponent extends PositionComponent {
  PropComponent(this.prop, {required this.isRevealed})
    : super(
        position: gridToWorld(prop.at.x.toDouble(), prop.at.y.toDouble()),
        priority: prop.type == PropType.entranceMat
            ? -999999
            : depthPriority(prop.at.x.toDouble(), prop.at.y.toDouble()),
      );
  final Prop prop;
  final bool Function(RoomId room) isRevealed;
  double _t = 0;

  @override
  void update(double dt) => _t += dt;

  @override
  void render(Canvas canvas) {
    if (prop.room.isBedroom && !isRevealed(prop.room)) return;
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
      case PropType.memoryWall:
        drawIsoBox(canvas, c, 46, const Color(0xFFD7CCC8), scale: 0.6);
        const colors = [Color(0xFF4FC3F7), Color(0xFFF06292), Color(0xFFAED581)];
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(
            Rect.fromLTWH(-12 + i * 8.0, -40 + (i % 2) * 10.0, 7, 9),
            Paint()..color = colors[i],
          );
        }
      case PropType.sofa:
        drawIsoBox(canvas, c, 12, const Color(0xFF7986CB), scale: 0.85);
      case PropType.tv:
        drawIsoBox(canvas, c, 10, const Color(0xFF5D4037), scale: 0.7);
        final glow = 0.7 + 0.3 * sin(_t * 2);
        canvas.drawRect(
          const Rect.fromLTWH(-16, -40, 32, 22),
          Paint()..color = const Color(0xFF212121),
        );
        canvas.drawRect(
          const Rect.fromLTWH(-13, -37, 26, 16),
          Paint()..color = Color.lerp(const Color(0xFF1E88E5), const Color(0xFF80DEEA), glow)!,
        );
      case PropType.soundSystem:
        drawIsoBox(canvas, c, 26, const Color(0xFF37474F), scale: 0.5);
        canvas.drawCircle(const Offset(0, -18), 5, Paint()..color = const Color(0xFF90A4AE));
      case PropType.ticTacToe:
        drawIsoBox(canvas, c, 14, const Color(0xFFFFCC80), scale: 0.8);
        _label(canvas, '#');
      case PropType.scribble:
        drawIsoBox(canvas, c, 30, const Color(0xFFFFFFFF), scale: 0.6);
        _label(canvas, '✏️');
      case PropType.numberGuess:
        drawIsoBox(canvas, c, 14, const Color(0xFFA5D6A7), scale: 0.8);
        _label(canvas, '1–100');
      case PropType.entranceMat:
        canvas.drawPath(
          Path()
            ..moveTo(0, -12)
            ..lineTo(24, 0)
            ..lineTo(0, 12)
            ..lineTo(-24, 0)
            ..close(),
          Paint()..color = const Color(0xFFB71C1C),
        );
    }
  }

  void _label(Canvas canvas, String text) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF333333)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -40));
  }
}
