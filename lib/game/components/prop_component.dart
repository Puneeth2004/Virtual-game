import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../art/iso_pen.dart';
import '../art/palette.dart';
import '../iso.dart';
import '../pg_layout.dart';

/// Furniture, drawn procedurally in the warm illustrated style.
/// Local origin is the centre of the prop's first tile; the footprint spans
/// x in [-0.5, w - 0.5] and y in [-0.5, h - 0.5].
class PropComponent extends PositionComponent {
  PropComponent(this.prop, {required this.isRevealed})
    : super(
        position: gridToWorld(prop.at.x.toDouble(), prop.at.y.toDouble()),
        priority: prop.isFlat
            ? -900000
            : depthPriority(
                (prop.at.x + prop.w - 1).toDouble(),
                (prop.at.y + prop.h - 1).toDouble(),
              ),
      );
  final Prop prop;
  final bool Function(RoomId room) isRevealed;
  double _t = 0;

  @override
  void update(double dt) => _t += dt;

  @override
  void render(Canvas canvas) {
    if (prop.type == PropType.memoryWall) return; // drawn on the wall itself
    if (prop.room.isBedroom && !isRevealed(prop.room)) return;
    final pen = IsoPen(canvas);
    switch (prop.type) {
      case PropType.bed:
        _bed(pen);
      case PropType.telephone:
        _telephone(pen);
      case PropType.wardrobe:
        _wardrobe(pen);
      case PropType.desk:
        _desk(pen);
      case PropType.plant:
        pen.plant(0, 0);
      case PropType.rug:
        _rug(pen);
      case PropType.bookshelf:
        _bookshelf(pen);
      case PropType.sofa:
        _sofa(pen);
      case PropType.armchair:
        _armchair(pen);
      case PropType.coffeeTable:
        _coffeeTable(pen);
      case PropType.tv:
        _tv(pen);
      case PropType.soundSystem:
        _speaker(pen);
      case PropType.ticTacToe:
        _ticTacToe(pen);
      case PropType.scribble:
        _easel(pen);
      case PropType.numberGuess:
        _numberBoard(pen);
      case PropType.beanBag:
        _beanBag(pen);
      case PropType.toyShelf:
        _toyShelf(pen);
      case PropType.entranceMat:
        pen.floorRect(
          -0.4,
          0.4,
          -0.3,
          0.3,
          0.5,
          const Color(0xFFB0483A),
          stroke: const Color(0xFF7E2F25),
        );
        pen.text('WELCOME', IsoPen.pt(0, 0, 1), size: 6, color: Palette.cream);
      case PropType.memoryWall:
        break;
    }
  }

  List<Color> get _quilt => Palette.quilt[prop.room] ?? Palette.quilt[RoomId.bedroomA]!;

  void _legs(IsoPen pen, double x0, double x1, double y0, double y1, double z, Color c) {
    for (final (x, y) in [(x0, y0), (x1, y0), (x0, y1), (x1, y1)]) {
      pen.box(x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0, z, c, outline: false);
    }
  }

  void _bed(IsoPen pen) {
    pen.shadow(0, 0.5, 0.7);
    // Headboard against the back wall.
    pen.box(-0.44, 0.44, -0.5, -0.4, 0, 34, Palette.wood);
    pen.box(-0.42, 0.42, -0.4, 1.42, 4, 12, Palette.woodDark);
    pen.box(-0.4, 0.4, -0.38, 1.4, 12, 19, const Color(0xFFFFFBF2));
    // Patchwork quilt.
    final q = _quilt;
    const n = 3, m = 4;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < m; j++) {
        final x0 = -0.41 + i * 0.82 / n, y0 = 0.1 + j * 1.31 / m;
        pen.floorRect(
          x0,
          x0 + 0.82 / n,
          y0,
          y0 + 1.31 / m,
          20.5,
          q[(i + j) % q.length],
          stroke: IsoPen.tint(q[(i + j) % q.length], 0.4),
        );
      }
    }
    pen.faceY(1.41, -0.41, 0.41, 12, 20.5, IsoPen.shade(q[0], 0.15));
    pen.faceX(0.41, 0.1, 1.41, 12, 20.5, IsoPen.shade(q[1], 0.25));
    // Pillow.
    final p = IsoPen.pt(0, -0.18, 24);
    pen.canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: p, width: 30, height: 13),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    pen.canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: p, width: 30, height: 13),
        const Radius.circular(6),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x22000000),
    );
    // Footboard.
    pen.box(-0.44, 0.44, 1.4, 1.48, 0, 22, Palette.wood);
  }

  void _telephone(IsoPen pen) {
    pen.shadow(0, 0, 0.35);
    pen.box(-0.28, 0.28, -0.28, 0.28, 0, 22, Palette.woodLight);
    pen.faceY(0.28, -0.2, 0.2, 9, 15, IsoPen.shade(Palette.woodLight, 0.25));
    pen.circle(IsoPen.pt(0, 0.28, 12), 1.5, Palette.woodDark);
    // Retro rotary phone.
    const red = Color(0xFFD9473A);
    pen.box(-0.15, 0.15, -0.12, 0.15, 22, 28, red);
    pen.circle(
      IsoPen.pt(0, 0.02, 28.5),
      3.6,
      const Color(0xFFF3E6D3),
      stroke: IsoPen.shade(red, 0.4),
    );
    final l = IsoPen.pt(-0.12, -0.05, 33), r = IsoPen.pt(0.12, -0.05, 33);
    pen.canvas.drawLine(
      l,
      r,
      Paint()
        ..color = red
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    if (prop.room == RoomId.playRoom) {
      pen.text('Group call', IsoPen.pt(0, 0, 44), size: 8, color: Palette.woodDark);
    }
  }

  void _wardrobe(IsoPen pen) {
    final x0 = prop.flip ? 0.0 : -0.45, x1 = prop.flip ? 0.45 : 0.0;
    pen.shadow((x0 + x1) / 2, 0, 0.45);
    pen.box(x0, x1, -0.42, 0.42, 0, 66, Palette.wood);
    pen.box(x0 - 0.02, x1 + 0.02, -0.44, 0.44, 66, 70, Palette.woodDark);
    // Two doors on the visible side faces.
    final seam = Paint()
      ..color = Palette.woodDark
      ..strokeWidth = 1;
    pen.canvas.drawLine(IsoPen.pt(x1, 0, 4), IsoPen.pt(x1, 0, 62), seam);
    pen.circle(IsoPen.pt(x1, -0.06, 34), 1.6, const Color(0xFFE8C15A));
    pen.circle(IsoPen.pt(x1, 0.06, 34), 1.6, const Color(0xFFE8C15A));
    pen.faceY(0.42, x0 + 0.04, x1 - 0.04, 50, 62, IsoPen.shade(Palette.wood, 0.25));
    // A box on top.
    pen.box(x0 + 0.08, x1 - 0.05, -0.3, 0.1, 70, 78, const Color(0xFF7FB3A6));
  }

  void _desk(IsoPen pen) {
    pen.shadow(0, 0, 0.55);
    _legs(pen, -0.4, 0.4, -0.38, 0.02, 24, Palette.woodDark);
    pen.box(-0.44, 0.44, -0.42, 0.06, 24, 28, Palette.woodLight);
    // Laptop.
    pen.box(-0.16, 0.12, -0.2, 0.0, 28, 29.5, const Color(0xFF9EA7AD));
    pen.faceY(-0.2, -0.16, 0.12, 29.5, 42, const Color(0xFF5A6670));
    pen.faceY(
      -0.19,
      -0.14,
      0.1,
      31,
      41,
      Color.lerp(const Color(0xFF7EC8E3), const Color(0xFFB2EBF2), (math.sin(_t) + 1) / 2)!,
    );
    // Lamp.
    pen.box(0.26, 0.34, -0.34, -0.26, 28, 30, Palette.woodDark);
    pen.canvas.drawLine(
      IsoPen.pt(0.3, -0.3, 30),
      IsoPen.pt(0.3, -0.3, 46),
      Paint()
        ..color = Palette.woodDark
        ..strokeWidth = 2,
    );
    final shadeC = IsoPen.pt(0.3, -0.3, 48);
    pen.canvas.drawPath(
      Path()
        ..moveTo(shadeC.dx - 5, shadeC.dy - 5)
        ..lineTo(shadeC.dx + 5, shadeC.dy - 5)
        ..lineTo(shadeC.dx + 9, shadeC.dy + 4)
        ..lineTo(shadeC.dx - 9, shadeC.dy + 4)
        ..close(),
      Paint()..color = const Color(0xFFF2C14E),
    );
    // Chair.
    const seat = Color(0xFFD9473A);
    _legs(pen, -0.12, 0.12, 0.2, 0.42, 13, Palette.woodDark);
    pen.box(-0.17, 0.17, 0.16, 0.46, 13, 16, seat);
    pen.box(-0.17, 0.17, 0.42, 0.47, 16, 32, IsoPen.shade(seat, 0.08));
  }

  void _rug(IsoPen pen) {
    final x1 = prop.w - 0.5, y1 = prop.h - 0.5;
    final base = switch (prop.room) {
      RoomId.sittingRoom => const Color(0xFFC0583F),
      RoomId.playRoom => const Color(0xFF6FA8A0),
      _ => const Color(0xFF8DB7B0),
    };
    pen.floorRect(-0.35, x1 - 0.15, -0.35, y1 - 0.15, 0.6, base, stroke: IsoPen.shade(base, 0.3));
    pen.floorRect(-0.25, x1 - 0.25, -0.25, y1 - 0.25, 0.7, IsoPen.tint(base, 0.25));
    pen.floorRect(-0.12, x1 - 0.38, -0.12, y1 - 0.38, 0.8, base);
    final cx = (x1 - 0.5) / 2, cy = (y1 - 0.5) / 2;
    pen.poly([
      IsoPen.pt(cx - 0.3, cy, 1),
      IsoPen.pt(cx, cy - 0.3, 1),
      IsoPen.pt(cx + 0.3, cy, 1),
      IsoPen.pt(cx, cy + 0.3, 1),
    ], const Color(0xFFF4D58D));
  }

  void _bookshelf(IsoPen pen) {
    pen.shadow(0, 0.2, 0.4);
    pen.box(-0.42, 0.42, 0.08, 0.44, 0, 36, Palette.wood);
    const books = [
      Color(0xFFD9473A),
      Color(0xFF4F86C6),
      Color(0xFFF2C14E),
      Color(0xFF6AAE4F),
      Color(0xFF9C6ADE),
    ];
    for (final z in [6.0, 20.0]) {
      var x = -0.36;
      var i = (z ~/ 6);
      while (x < 0.32) {
        final w = 0.06 + (i % 3) * 0.02;
        pen.faceY(0.445, x, x + w, z, z + 10 + (i % 2) * 2, books[i % books.length]);
        x += w + 0.01;
        i++;
      }
    }
    pen.plant(0.25, 0.26, scale: 0.45);
  }

  void _sofa(IsoPen pen) {
    const body = Color(0xFFE5A93B);
    final y1 = prop.h - 0.55;
    pen.shadow(0, (prop.h - 1) / 2, 0.9);
    pen.box(-0.4, 0.38, -0.45, y1, 3, 17, body);
    pen.box(0.18, 0.44, -0.45, y1, 17, 34, IsoPen.shade(body, 0.05));
    pen.box(-0.42, 0.44, -0.5, -0.36, 3, 26, IsoPen.shade(body, 0.1));
    pen.box(-0.42, 0.44, y1 - 0.08, y1 + 0.05, 3, 26, IsoPen.shade(body, 0.1));
    // Seat cushions and throw pillows.
    for (var i = 0; i < prop.h; i++) {
      pen.box(
        -0.34,
        0.16,
        -0.32 + i * 0.98,
        0.55 + i * 0.98 - (i == prop.h - 1 ? 0.15 : 0),
        17,
        20,
        IsoPen.tint(body, 0.12),
      );
    }
    pen.box(0.02, 0.16, 0.1, 0.42, 20, 32, const Color(0xFF3F8F8A));
    pen.box(0.02, 0.16, 1.4, 1.72, 20, 32, const Color(0xFFD9473A));
  }

  void _armchair(IsoPen pen) {
    const body = Color(0xFF3F8F8A);
    pen.shadow(0, 0, 0.45);
    pen.box(-0.36, 0.36, -0.36, 0.3, 3, 15, body);
    pen.box(-0.36, 0.36, 0.22, 0.42, 15, 34, IsoPen.shade(body, 0.05));
    pen.box(-0.42, -0.3, -0.36, 0.42, 3, 24, IsoPen.shade(body, 0.1));
    pen.box(0.3, 0.42, -0.36, 0.42, 3, 24, IsoPen.shade(body, 0.1));
    pen.box(-0.28, 0.28, -0.3, 0.2, 15, 18, IsoPen.tint(body, 0.15));
  }

  void _coffeeTable(IsoPen pen) {
    final y1 = prop.h - 0.65;
    pen.shadow(0, (prop.h - 1) / 2, 0.6);
    _legs(pen, -0.3, 0.3, -0.3, y1 - 0.05, 14, Palette.woodDark);
    pen.box(-0.36, 0.36, -0.36, y1, 14, 18, Palette.woodLight);
    // Mugs and a book.
    pen.box(-0.1, 0.05, -0.1, 0.05, 18, 25, const Color(0xFFFFFFFF));
    pen.box(0.1, 0.25, 0.5, 0.65, 18, 25, const Color(0xFFD9473A));
    pen.box(-0.25, 0.05, 0.9, 1.15, 18, 21, const Color(0xFF4F86C6));
    final steam = Paint()
      ..color = const Color(0x88FFFFFF)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final c = IsoPen.pt(-0.02, -0.02, 27);
    final wob = math.sin(_t * 3) * 2;
    pen.canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy)
        ..quadraticBezierTo(c.dx + 4 + wob, c.dy - 5, c.dx, c.dy - 10),
      steam,
    );
  }

  void _tv(IsoPen pen) {
    pen.shadow(-0.2, 0.5, 0.6);
    pen.box(-0.45, -0.02, -0.42, 1.42, 0, 18, Palette.wood);
    pen.faceX(-0.02, -0.3, 0.45, 4, 14, IsoPen.shade(Palette.wood, 0.3));
    pen.faceX(-0.02, 0.55, 1.3, 4, 14, IsoPen.shade(Palette.wood, 0.3));
    // Flat screen.
    pen.box(-0.32, -0.24, -0.32, 1.32, 20, 58, const Color(0xFF263238));
    final glow = (math.sin(_t * 1.3) + 1) / 2;
    pen.faceX(
      -0.235,
      -0.26,
      1.26,
      23,
      55,
      Color.lerp(const Color(0xFF3A7BD5), const Color(0xFF00D2FF), glow)!,
    );
    // A little sunset scene.
    pen.faceX(-0.23, -0.26, 1.26, 23, 34, const Color(0xFF4CAF50));
    pen.circle(IsoPen.pt(-0.23, 0.6, 44), 5, const Color(0xFFFFEB3B));
  }

  void _speaker(IsoPen pen) {
    const dark = Color(0xFF37474F);
    pen.shadow(-0.1, 0, 0.35);
    pen.box(-0.32, 0.1, -0.24, 0.24, 0, 44, dark);
    final pulse = 1 + 0.12 * math.sin(_t * 8);
    pen.circle(
      IsoPen.pt(0.1, 0, 30),
      6 * pulse,
      const Color(0xFF90A4AE),
      stroke: const Color(0xFF263238),
    );
    pen.circle(IsoPen.pt(0.1, 0, 30), 2.5, const Color(0xFF263238));
    pen.circle(IsoPen.pt(0.1, 0, 13), 4, const Color(0xFF90A4AE), stroke: const Color(0xFF263238));
    pen.text(
      '♪',
      IsoPen.pt(0, 0, 54 + 3 * math.sin(_t * 2)),
      size: 12,
      color: const Color(0xFF6D4C41),
    );
  }

  void _stool(IsoPen pen, double x, double y, Color c) {
    pen.box(x - 0.1, x + 0.1, y - 0.1, y + 0.1, 0, 12, c);
  }

  void _ticTacToe(IsoPen pen) {
    pen.shadow(0, 0, 0.55);
    _stool(pen, -0.45, 0.0, const Color(0xFF6AAE4F));
    _legs(pen, -0.32, 0.32, -0.32, 0.32, 18, Palette.woodDark);
    pen.box(-0.38, 0.38, -0.38, 0.38, 18, 22, Palette.woodLight);
    pen.floorRect(-0.3, 0.3, -0.3, 0.3, 22.3, const Color(0xFFFFF6E6));
    final line = Paint()
      ..color = Palette.woodDark
      ..strokeWidth = 1.2;
    for (final o in [-0.1, 0.1]) {
      pen.canvas.drawLine(IsoPen.pt(o, -0.28, 22.5), IsoPen.pt(o, 0.28, 22.5), line);
      pen.canvas.drawLine(IsoPen.pt(-0.28, o, 22.5), IsoPen.pt(0.28, o, 22.5), line);
    }
    pen.text('X', IsoPen.pt(-0.2, -0.2, 23), size: 8, color: const Color(0xFFD9473A));
    pen.text('O', IsoPen.pt(0, 0, 23), size: 8, color: const Color(0xFF4F86C6));
    pen.text('X', IsoPen.pt(0.2, 0.2, 23), size: 8, color: const Color(0xFFD9473A));
    _stool(pen, 0.45, 0.0, const Color(0xFFF2C14E));
  }

  void _easel(IsoPen pen) {
    pen.shadow(0, 0, 0.4);
    final leg = Paint()
      ..color = Palette.woodDark
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    pen.canvas
      ..drawLine(IsoPen.pt(-0.05, -0.3), IsoPen.pt(-0.05, 0, 58), leg)
      ..drawLine(IsoPen.pt(-0.05, 0.3), IsoPen.pt(-0.05, 0, 58), leg)
      ..drawLine(IsoPen.pt(0.3, 0), IsoPen.pt(-0.05, 0, 54), leg);
    pen.faceX(-0.02, -0.32, 0.32, 22, 56, const Color(0xFFFFFFFF), stroke: Palette.woodDark);
    // A doodle: house and sun.
    final c = IsoPen.pt(-0.02, 0, 38);
    final doodle = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF4F86C6);
    pen.canvas
      ..drawRect(Rect.fromCenter(center: c + const Offset(-4, 4), width: 10, height: 8), doodle)
      ..drawPath(
        Path()..addPolygon([
          c + const Offset(-10, 0),
          c + const Offset(-4, -6),
          c + const Offset(2, 0),
        ], false),
        doodle,
      );
    pen.circle(c + const Offset(8, -6), 3, const Color(0xFFF2C14E));
    pen.box(-0.08, 0.06, -0.3, 0.3, 20, 22, Palette.wood);
    pen.text('Scribble', IsoPen.pt(0, 0, 66), size: 8, color: Palette.woodDark);
  }

  void _numberBoard(IsoPen pen) {
    pen.shadow(0, 0, 0.45);
    _legs(pen, -0.25, 0.25, -0.1, 0.1, 18, Palette.woodDark);
    pen.box(-0.3, 0.3, -0.15, 0.15, 18, 20, Palette.wood);
    pen.faceY(0.0, -0.32, 0.32, 20, 50, const Color(0xFF2F4F3A), stroke: Palette.woodLight);
    pen.text('1–100', IsoPen.pt(0, 0, 40), size: 9, color: const Color(0xFFFFFFFF));
    pen.text('▲ ▼', IsoPen.pt(0, 0, 28), size: 8, color: const Color(0xFFF2C14E));
  }

  void _beanBag(IsoPen pen) {
    final c = (prop.at.x + prop.at.y).isEven ? const Color(0xFFF29E4C) : const Color(0xFF5DA9E9);
    pen.shadow(0, 0, 0.4);
    pen.floorOval(0, 0, 6, 0.7, 0.75, IsoPen.shade(c, 0.15));
    pen.floorOval(0, 0, 12, 0.6, 0.62, c);
    pen.floorOval(-0.05, -0.05, 16, 0.32, 0.3, IsoPen.tint(c, 0.25));
  }

  void _toyShelf(IsoPen pen) {
    pen.shadow(0, 0, 0.45);
    pen.box(-0.42, 0.42, -0.4, 0.3, 0, 30, Palette.woodLight);
    const bins = [Color(0xFFD9473A), Color(0xFF4F86C6), Color(0xFF6AAE4F), Color(0xFFF2C14E)];
    for (var i = 0; i < 2; i++) {
      for (var j = 0; j < 2; j++) {
        pen.faceY(
          0.305,
          -0.36 + i * 0.4,
          -0.02 + i * 0.4,
          3 + j * 14.0,
          13 + j * 14.0,
          bins[i * 2 + j],
        );
      }
    }
    // A ball and a teddy on top.
    pen.circle(
      IsoPen.pt(-0.2, -0.1, 36),
      6,
      const Color(0xFFD9473A),
      stroke: const Color(0x55000000),
    );
    pen.circle(IsoPen.pt(0.2, -0.1, 38), 7, const Color(0xFFB07A52));
    pen.circle(IsoPen.pt(0.2, -0.1, 47), 5, const Color(0xFFB07A52));
  }
}
