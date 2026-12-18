import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../iso.dart';

/// Small drawing kit for isometric art in tile-local coordinates.
///
/// (x, y) are grid units relative to the tile centre (a tile spans -0.5..0.5),
/// z is height in pixels. Faces are shaded like a soft light from the top-left.
class IsoPen {
  IsoPen(this.canvas);
  final Canvas canvas;

  static Offset pt(double x, double y, [double z = 0]) =>
      Offset((x - y) * tileWidth / 2, (x + y) * tileHeight / 2 - z);

  static Color shade(Color c, double amount) => Color.lerp(c, const Color(0xFF2A1A10), amount)!;
  static Color tint(Color c, double amount) => Color.lerp(c, const Color(0xFFFFFFFF), amount)!;

  void poly(List<Offset> pts, Color color, {Color? stroke, double strokeWidth = 1}) {
    final path = Path()..addPolygon(pts, true);
    canvas.drawPath(path, Paint()..color = color);
    if (stroke != null) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeJoin = StrokeJoin.round
          ..color = stroke,
      );
    }
  }

  /// Flat diamond-ish rectangle on the plane z.
  void floorRect(
    double x0,
    double x1,
    double y0,
    double y1,
    double z,
    Color color, {
    Color? stroke,
  }) => poly([pt(x0, y0, z), pt(x1, y0, z), pt(x1, y1, z), pt(x0, y1, z)], color, stroke: stroke);

  /// Face at constant x (seen from +x), spanning y0..y1, z0..z1.
  void faceX(double x, double y0, double y1, double z0, double z1, Color color, {Color? stroke}) =>
      poly([pt(x, y0, z0), pt(x, y1, z0), pt(x, y1, z1), pt(x, y0, z1)], color, stroke: stroke);

  /// Face at constant y (seen from +y), spanning x0..x1, z0..z1.
  void faceY(double y, double x0, double x1, double z0, double z1, Color color, {Color? stroke}) =>
      poly([pt(x0, y, z0), pt(x1, y, z0), pt(x1, y, z1), pt(x0, y, z1)], color, stroke: stroke);

  /// A solid box. Draws the three visible faces with soft shading and outline.
  void box(
    double x0,
    double x1,
    double y0,
    double y1,
    double z0,
    double z1,
    Color color, {
    Color? top,
    bool outline = true,
  }) {
    final o = outline ? shade(color, 0.55).withValues(alpha: 0.55) : null;
    faceY(y1, x0, x1, z0, z1, shade(color, 0.18), stroke: o);
    faceX(x1, y0, y1, z0, z1, shade(color, 0.32), stroke: o);
    floorRect(x0, x1, y0, y1, z1, top ?? tint(color, 0.08), stroke: o);
  }

  /// Ellipse lying on plane z, centred at (x, y).
  void floorOval(double x, double y, double z, double rx, double ry, Color color) {
    final c = pt(x, y, z);
    canvas.drawOval(
      Rect.fromCenter(center: c, width: rx * tileWidth, height: ry * tileHeight),
      Paint()..color = color,
    );
  }

  void shadow(double x, double y, double r, {double alpha = 0.22}) =>
      floorOval(x, y, 0, r, r, Color.fromRGBO(40, 20, 10, alpha));

  void circle(Offset c, double r, Color color, {Color? stroke}) {
    canvas.drawCircle(c, r, Paint()..color = color);
    if (stroke != null) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = stroke,
      );
    }
  }

  void text(
    String s,
    Offset at, {
    double size = 10,
    Color color = const Color(0xFF3E2723),
    bool bold = true,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  /// A leafy potted plant at (x, y).
  void plant(double x, double y, {double scale = 1, Color pot = const Color(0xFFC0724A)}) {
    shadow(x, y, 0.28 * scale);
    box(x - 0.13 * scale, x + 0.13 * scale, y - 0.13 * scale, y + 0.13 * scale, 0, 12 * scale, pot);
    final base = pt(x, y, 12 * scale);
    const leaf = [Color(0xFF4E8A3E), Color(0xFF6AAE4F), Color(0xFF3D7032)];
    final rnd = math.Random((x * 31 + y * 17).round());
    for (var i = 0; i < 9; i++) {
      final a = -math.pi / 2 + (i - 4) * 0.33;
      final len = (14 + rnd.nextDouble() * 10) * scale;
      final tip = base + Offset(math.cos(a) * len * 0.8, math.sin(a) * len);
      final path = Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(
          (base.dx + tip.dx) / 2 + 5 * scale,
          (base.dy + tip.dy) / 2,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          (base.dx + tip.dx) / 2 - 5 * scale,
          (base.dy + tip.dy) / 2,
          base.dx,
          base.dy,
        );
      canvas.drawPath(path, Paint()..color = leaf[i % 3]);
    }
  }
}
