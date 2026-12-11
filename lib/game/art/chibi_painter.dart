import 'dart:math' as math;
import 'dart:ui';

import '../characters.dart';

/// Draws a chibi character standing at the origin (feet at 0,0).
///
/// [front] faces the viewer, [right] faces screen-right, [walk] is the walk
/// cycle phase in radians, [moving] enables leg/arm swing, [sitting] bends
/// the legs, [talking] animates the mouth, [t] is time for blinking.
void paintChibi(
  Canvas canvas,
  CharacterPreset p, {
  required bool front,
  required bool right,
  required double walk,
  required bool moving,
  required bool sitting,
  required bool talking,
  required double t,
}) {
  final ink = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0x99402A1A);
  Paint fill(Color c) => Paint()..color = c;
  Color dark(Color c, double a) => Color.lerp(c, const Color(0xFF2A1A10), a)!;

  // Soft ground shadow.
  canvas.drawOval(const Rect.fromLTWH(-13, -4, 26, 8), fill(const Color(0x40281408)));

  canvas.save();
  if (!right) canvas.scale(-1, 1);
  final bob = moving ? -(math.sin(walk * 2).abs() * 1.6) : 0.0;
  final lift = sitting ? 8.0 : 0.0;
  canvas.translate(0, bob + lift);

  final swing = moving ? math.sin(walk) : 0.0;

  // Legs + shoes.
  void leg(double x, double phase) {
    if (sitting) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 3.5, -14, 12, 6),
        const Radius.circular(3),
      );
      canvas
        ..drawRRect(r, fill(p.bottom))
        ..drawRRect(r, ink)
        ..drawOval(Rect.fromLTWH(x + 6, -14, 6, 7), fill(p.shoes));
      return;
    }
    final up = moving ? math.max(0.0, phase) * 3 : 0.0;
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(x - 3, -15 - up, 6, 12),
      const Radius.circular(3),
    );
    canvas
      ..drawRRect(r, fill(p.bottom))
      ..drawRRect(r, ink)
      ..drawOval(Rect.fromLTWH(x - 3.5, -5 - up, 8, 5), fill(p.shoes));
  }

  leg(-4, swing);
  leg(4, -swing);

  // Back hair for long styles sits behind the body.
  final head = const Offset(0, -42);
  if (front && (p.hairStyle == HairStyle.long)) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: head + const Offset(0, 9), width: 28, height: 26),
        const Radius.circular(10),
      ),
      fill(p.hair),
    );
  }

  // Body: dress/skirt flare for female presets, straight top for male.
  final body = Path();
  if (p.gender == Gender.female) {
    body
      ..moveTo(-8, -31)
      ..quadraticBezierTo(0, -33, 8, -31)
      ..lineTo(12, -13)
      ..quadraticBezierTo(0, -10, -12, -13)
      ..close();
  } else {
    body.addRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-9.5, -32, 19, 19), const Radius.circular(6)),
    );
  }
  canvas
    ..drawPath(body, fill(p.outfit))
    ..drawPath(body, ink);
  // Collar / neckline and a pocket detail.
  canvas.drawPath(
    Path()
      ..moveTo(-4, -31)
      ..quadraticBezierTo(0, -27, 4, -31),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = dark(p.outfit, 0.35),
  );
  if (p.gender == Gender.female) {
    canvas.drawLine(
      const Offset(-10.5, -17),
      const Offset(10.5, -17),
      Paint()
        ..color = dark(p.outfit, 0.2)
        ..strokeWidth = 1.5,
    );
  } else {
    canvas.drawRect(const Rect.fromLTWH(2, -24, 5, 4), fill(dark(p.outfit, 0.15)));
  }

  // Arms swing opposite to legs.
  void arm(double x, double phase) {
    canvas.save();
    canvas.translate(x, -29);
    canvas.rotate((sitting ? 0.3 : phase * 0.5) * (x < 0 ? 1 : -1));
    final r = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-2.5, 0, 5, 13),
      const Radius.circular(2.5),
    );
    canvas
      ..drawRRect(r, fill(dark(p.outfit, 0.06)))
      ..drawRRect(r, ink)
      ..drawCircle(const Offset(0, 13.5), 2.6, fill(p.skin));
    canvas.restore();
  }

  arm(-10, -swing);
  arm(10, swing);

  // Head.
  canvas
    ..drawCircle(head, 13, fill(p.skin))
    ..drawCircle(head, 13, ink);

  if (front) {
    // Eyes (blink every few seconds), blush and mouth. Face looks slightly right.
    final blink = (t % 4.0) < 0.12;
    for (final ex in [-4.0, 5.5]) {
      final e = head + Offset(ex + 1, 1);
      if (blink) {
        canvas.drawLine(
          e - const Offset(2, 0),
          e + const Offset(2, 0),
          Paint()
            ..color = const Color(0xFF2A1A10)
            ..strokeWidth = 1.4,
        );
      } else {
        canvas
          ..drawOval(
            Rect.fromCenter(center: e, width: 3.8, height: 5),
            fill(const Color(0xFF2A1A10)),
          )
          ..drawCircle(e + const Offset(-0.7, -1.2), 0.9, fill(const Color(0xFFFFFFFF)));
      }
    }
    canvas
      ..drawOval(
        Rect.fromCenter(center: head + const Offset(-7, 6), width: 5, height: 2.6),
        fill(const Color(0x66F06292)),
      )
      ..drawOval(
        Rect.fromCenter(center: head + const Offset(9, 6), width: 5, height: 2.6),
        fill(const Color(0x66F06292)),
      );
    final m = head + const Offset(1.5, 7);
    if (talking) {
      final open = 1.5 + 2 * math.sin(t * 18).abs();
      canvas.drawOval(
        Rect.fromCenter(center: m, width: 4.5, height: open + 1),
        fill(const Color(0xFF8E3B2E)),
      );
    } else {
      canvas.drawArc(
        Rect.fromCenter(center: m - const Offset(0, 1.5), width: 5, height: 4),
        0.2,
        math.pi - 0.4,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFF6D3B2E),
      );
    }
  }

  _hair(canvas, p, head, front, fill(p.hair), ink);
  _accessory(canvas, p, head, front);
  canvas.restore();
}

void _hair(Canvas canvas, CharacterPreset p, Offset head, bool front, Paint hair, Paint ink) {
  // Cap of hair over the top of the head.
  final cap = Path()
    ..addArc(Rect.fromCenter(center: head, width: 28, height: 28), math.pi, math.pi);
  if (!front) {
    // From behind the hair covers the whole head.
    canvas.drawCircle(head, 13.6, hair);
    if (p.hairStyle == HairStyle.long) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: head + const Offset(0, 10), width: 26, height: 22),
          const Radius.circular(9),
        ),
        hair,
      );
    }
    if (p.hairStyle == HairStyle.bun) canvas.drawCircle(head + const Offset(0, -12), 6, hair);
    return;
  }
  switch (p.hairStyle) {
    case HairStyle.long:
    case HairStyle.bob:
      canvas.drawPath(cap, hair);
      // Side-swept fringe.
      canvas.drawPath(
        Path()
          ..moveTo(head.dx - 13, head.dy - 1)
          ..quadraticBezierTo(head.dx - 4, head.dy - 2, head.dx + 2, head.dy - 9)
          ..quadraticBezierTo(head.dx + 8, head.dy - 3, head.dx + 13, head.dy - 1)
          ..lineTo(head.dx + 13, head.dy - 8)
          ..lineTo(head.dx - 13, head.dy - 8)
          ..close(),
        hair,
      );
      final side = p.hairStyle == HairStyle.bob ? 10.0 : 18.0;
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(head.dx - 14.5, head.dy - 4, 5, side),
            const Radius.circular(2.5),
          ),
          hair,
        )
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(head.dx + 9.5, head.dy - 4, 5, side),
            const Radius.circular(2.5),
          ),
          hair,
        );
    case HairStyle.bun:
      canvas
        ..drawCircle(head + const Offset(0, -13), 6.5, hair)
        ..drawPath(cap, hair)
        ..drawPath(
          Path()
            ..moveTo(head.dx - 13, head.dy - 2)
            ..quadraticBezierTo(head.dx, head.dy - 8, head.dx + 13, head.dy - 2)
            ..lineTo(head.dx + 13, head.dy - 8)
            ..lineTo(head.dx - 13, head.dy - 8)
            ..close(),
          hair,
        );
    case HairStyle.short:
      canvas
        ..drawPath(cap, hair)
        ..drawPath(
          Path()
            ..moveTo(head.dx - 13.5, head.dy - 1)
            ..lineTo(head.dx - 7, head.dy - 6)
            ..lineTo(head.dx, head.dy - 4)
            ..lineTo(head.dx + 7, head.dy - 7)
            ..lineTo(head.dx + 13.5, head.dy - 2)
            ..lineTo(head.dx + 13.5, head.dy - 8)
            ..lineTo(head.dx - 13.5, head.dy - 8)
            ..close(),
          hair,
        );
    case HairStyle.spiky:
      final spikes = Path()..moveTo(head.dx - 14, head.dy - 1);
      for (var i = 0; i < 6; i++) {
        spikes
          ..lineTo(head.dx - 12 + i * 5, head.dy - 19 + (i.isEven ? 0 : 3))
          ..lineTo(head.dx - 9.5 + i * 5, head.dy - 6);
      }
      spikes
        ..lineTo(head.dx + 14, head.dy - 1)
        ..close();
      canvas.drawPath(spikes, hair);
    case HairStyle.curly:
      for (var i = 0; i < 7; i++) {
        final a = math.pi + i * math.pi / 6;
        canvas.drawCircle(head + Offset(math.cos(a) * 12, math.sin(a) * 12 - 1), 5, hair);
      }
      canvas.drawCircle(head + const Offset(0, -9), 7, hair);
  }
}

void _accessory(Canvas canvas, CharacterPreset p, Offset head, bool front) {
  switch (p.accessory) {
    case Accessory.none:
      break;
    case Accessory.glasses:
      if (!front) return;
      final g = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = const Color(0xFF2A1A10);
      canvas
        ..drawCircle(head + const Offset(-3, 1), 4, g)
        ..drawCircle(head + const Offset(6.5, 1), 4, g)
        ..drawLine(head + const Offset(1, 1), head + const Offset(2.5, 1), g);
    case Accessory.beanie:
      final b = Paint()..color = const Color(0xFF3F6E9E);
      canvas
        ..drawPath(
          Path()..addArc(
            Rect.fromCenter(center: head + const Offset(0, -1), width: 30, height: 30),
            math.pi,
            math.pi,
          ),
          b,
        )
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: head + const Offset(0, -2), width: 30, height: 6),
            const Radius.circular(3),
          ),
          Paint()..color = const Color(0xFF2F5680),
        )
        ..drawCircle(head + const Offset(0, -17), 3.5, Paint()..color = const Color(0xFFF2C14E));
    case Accessory.headband:
      canvas.drawArc(
        Rect.fromCenter(center: head, width: 27, height: 27),
        math.pi * 1.05,
        math.pi * 0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFFF2C14E),
      );
  }
}
