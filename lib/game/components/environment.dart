import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../art/iso_pen.dart';
import '../art/palette.dart';
import '../iso.dart';
import '../pg_layout.dart';

/// Height of interior walls and of the closed-room roof, in pixels.
const interiorWallHeight = 40.0;

/// Closed bedrooms get a low privacy cover instead of a tall roof, so they
/// never hide people walking in the hallway behind them.
const roofHeight = 7.0;
const outerBackWallHeight = 78.0;
const outerFrontWallHeight = 14.0;

int _hash(int x, int y) => ((x * 73856093) ^ (y * 19349663)) & 0x7fffffff;

/// Grass plot, dirt edge and the stone path up to the main entrance.
class GroundComponent extends Component {
  GroundComponent() : super(priority: -2000000);

  static const _path = [GridPoint(9, 20), GridPoint(9, 21), GridPoint(9, 22)];

  @override
  void render(Canvas canvas) {
    final pen = IsoPen(canvas);
    const x0 = -2.0, y0 = -2.0, x1 = PgLayout.width + 1.0, y1 = PgLayout.height + 3.5;
    // Dirt sides, then the grass top.
    pen.faceY(y1, x0, x1, -18, 0, Palette.dirt);
    pen.faceX(x1, y0, y1, -18, 0, IsoPen.shade(Palette.dirt, 0.2));
    pen.floorRect(x0, x1, y0, y1, 0, Palette.grass);
    final rnd = math.Random(7);
    for (var i = 0; i < 260; i++) {
      final x = x0 + rnd.nextDouble() * (x1 - x0), y = y0 + rnd.nextDouble() * (y1 - y0);
      if (x > -0.6 && x < PgLayout.width - 0.4 && y > -0.6 && y < PgLayout.height - 0.4) continue;
      final p = IsoPen.pt(x, y);
      if (i % 9 == 0) {
        pen.circle(
          p,
          2.2,
          [const Color(0xFFF7D96B), const Color(0xFFF29BB0), const Color(0xFFFFFFFF)][i % 3],
        );
      } else {
        canvas.drawLine(
          p,
          p + const Offset(-2, -5),
          Paint()
            ..color = Palette.grassDark
            ..strokeWidth = 1.4,
        );
        canvas.drawLine(
          p,
          p + const Offset(2, -4),
          Paint()
            ..color = Palette.grassDark
            ..strokeWidth = 1.4,
        );
      }
    }
    for (final t in _path) {
      final c = gridToWorld(t.x.toDouble(), t.y.toDouble());
      canvas.save();
      canvas.translate(c.x, c.y);
      pen.floorRect(
        -0.42,
        0.42,
        -0.42,
        0.42,
        0.5,
        Palette.stone,
        stroke: IsoPen.shade(Palette.stone, 0.3),
      );
      canvas.restore();
    }
    // Bushes along the front.
    for (final (x, y) in const [(4.0, 20.2), (14.0, 20.2), (19.6, 6.0), (19.6, 14.0)]) {
      final c = IsoPen.pt(x, y, 10);
      for (var k = 0; k < 4; k++) {
        pen.circle(
          c + Offset(k * 9.0 - 13, (k % 2) * 4.0),
          10,
          k.isEven ? Palette.grassDark : const Color(0xFF5E8F3A),
        );
      }
    }
  }
}

/// Warm plank floors for every walkable tile (and under walls).
class FloorComponent extends Component {
  FloorComponent(this.layout) : super(priority: -1000000);
  final PgLayout layout;

  RoomId? _roomFor(int x, int y) {
    final r = layout.roomAt(x, y);
    if (r != null) return r;
    for (final (dx, dy) in const [(1, 0), (0, 1), (-1, 0), (0, -1)]) {
      final n = layout.roomAt(x + dx, y + dy);
      if (n != null) return n;
    }
    return null;
  }

  @override
  void render(Canvas canvas) {
    final pen = IsoPen(canvas);
    for (var y = 0; y < PgLayout.height; y++) {
      for (var x = 0; x < PgLayout.width; x++) {
        final room = _roomFor(x, y);
        if (room == null) continue;
        final c = gridToWorld(x.toDouble(), y.toDouble());
        canvas.save();
        canvas.translate(c.x, c.y);
        final base = Palette.floor[room]!;
        final v = (_hash(x, y) % 7) / 100.0;
        pen.floorRect(-0.5, 0.5, -0.5, 0.5, 0, IsoPen.shade(base, v));
        // Plank seams. Common rooms run the other way.
        final seam = Paint()
          ..color = IsoPen.shade(base, 0.28)
          ..strokeWidth = 0.8;
        final alongX = room.isBedroom || room == RoomId.hallway;
        for (var k = 1; k < 4; k++) {
          final o = -0.5 + k / 4;
          if (alongX) {
            canvas.drawLine(IsoPen.pt(-0.5, o), IsoPen.pt(0.5, o), seam);
          } else {
            canvas.drawLine(IsoPen.pt(o, -0.5), IsoPen.pt(o, 0.5), seam);
          }
        }
        canvas.restore();
      }
    }
  }
}

/// Thin cutaway walls: tall papered walls at the back of the building, half
/// height interior walls, and a low brick lip along the front.
class WallComponent extends PositionComponent {
  WallComponent(this.grid, this.layout)
    : super(
        position: gridToWorld(grid.x.toDouble(), grid.y.toDouble()),
        priority: depthPriority(grid.x.toDouble(), grid.y.toDouble()),
      );
  final GridPoint grid;
  final PgLayout layout;

  /// The main entrance is an open gap in the front wall.
  static const entranceGap = GridPoint(9, PgLayout.height - 1);

  bool _wall(int x, int y) =>
      x >= 0 &&
      y >= 0 &&
      x < PgLayout.width &&
      y < PgLayout.height &&
      layout.tileAt(x, y) != TileType.floor &&
      GridPoint(x, y) != entranceGap;

  @override
  void render(Canvas canvas) {
    if (grid == entranceGap) return;
    final pen = IsoPen(canvas);
    final x = grid.x, y = grid.y;
    final back = x == 0 || y == 0;
    final front = x == PgLayout.width - 1 || y == PgLayout.height - 1;
    final h = back ? outerBackWallHeight : (front ? outerFrontWallHeight : interiorWallHeight);
    const t = 0.16;

    final runX = _wall(x - 1, y) || _wall(x + 1, y);
    final runY = _wall(x, y - 1) || _wall(x, y + 1);
    final faceYColor = _paper(x, y + 1, front);
    final faceXColor = _paper(x + 1, y, front);

    void bar({required bool alongX}) {
      final x0 = alongX ? (_wall(x - 1, y) ? -0.5 : -t) : -t;
      final x1 = alongX ? (_wall(x + 1, y) ? 0.5 : t) : t;
      final y0 = alongX ? -t : (_wall(x, y - 1) ? -0.5 : -t);
      final y1 = alongX ? t : (_wall(x, y + 1) ? 0.5 : t);
      pen.faceY(y1, x0, x1, 0, h, faceYColor);
      pen.faceX(x1, y0, y1, 0, h, IsoPen.shade(faceXColor, 0.12));
      // Outline only the outer silhouette so wall runs read as one piece.
      final edge = Paint()
        ..color = IsoPen.shade(faceYColor, 0.45).withValues(alpha: 0.6)
        ..strokeWidth = 1;
      if (!_wall(x + 1, y) || !alongX) {
        pen.canvas.drawLine(IsoPen.pt(x1, y1), IsoPen.pt(x1, y1, h), edge);
      }
      if (alongX ? !_wall(x - 1, y) : !_wall(x, y + 1)) {
        pen.canvas.drawLine(IsoPen.pt(x0, y1), IsoPen.pt(x0, y1, h), edge);
      }
      // Skirting board.
      pen.faceY(y1, x0, x1, 0, 5, Palette.trim);
      pen.faceX(x1, y0, y1, 0, 5, IsoPen.shade(Palette.trim, 0.15));
      pen.floorRect(
        x0,
        x1,
        y0,
        y1,
        h,
        front ? IsoPen.tint(Palette.brick, 0.2) : Palette.wallCap,
        stroke: IsoPen.shade(Palette.wallCap, 0.4),
      );
    }

    if (runX || !runY) bar(alongX: true);
    if (runY) bar(alongX: false);

    if (front) _bricks(pen, h);
    if (back) _backWallDecor(pen, x, y);
    _poster(pen, x, y, h);
  }

  Color _paper(int nx, int ny, bool front) {
    if (front) return Palette.brick;
    final r = layout.roomAt(nx, ny);
    return r == null ? Palette.cream : Palette.wallpaper[r]!;
  }

  void _bricks(IsoPen pen, double h) {
    final mortar = Paint()
      ..color = IsoPen.tint(Palette.brick, 0.45)
      ..strokeWidth = 0.8;
    for (var z = 4.0; z < h; z += 5) {
      pen.canvas.drawLine(IsoPen.pt(-0.5, 0.16, z), IsoPen.pt(0.5, 0.16, z), mortar);
      pen.canvas.drawLine(IsoPen.pt(0.16, -0.5, z), IsoPen.pt(0.16, 0.5, z), mortar);
    }
  }

  /// Windows with curtains on the tall back walls, and the memory board.
  void _backWallDecor(IsoPen pen, int x, int y) {
    final memory = layout.props.where(
      (p) => p.type == PropType.memoryWall && p.covers(GridPoint(x, y + 1)),
    );
    if (y == 0 && memory.isNotEmpty) {
      _memoryBoard(pen, memory.first, x);
      return;
    }
    final room = y == 0 ? layout.roomAt(x, 1) : layout.roomAt(1, y);
    if (room == null) return;
    final wantWindow = y == 0
        ? (x % 5 == 3)
        : (y % 6 == 2 || y % 6 == 4) && room.isBedroom || (x == 0 && y == 4);
    if (!wantWindow || room == RoomId.hallway) return;
    if (y == 0) {
      _window(pen, alongX: true);
    } else {
      _window(pen, alongX: false);
    }
  }

  void _window(IsoPen pen, {required bool alongX}) {
    const a = -0.3, b = 0.3, z0 = 30.0, z1 = 64.0, s = 0.17;
    void face(double a, double b, double z0, double z1, Color c, {Color? stroke}) => alongX
        ? pen.faceY(s, a, b, z0, z1, c, stroke: stroke)
        : pen.faceX(s, a, b, z0, z1, c, stroke: stroke);
    face(a - 0.05, b + 0.05, z0 - 3, z1 + 3, Palette.woodLight);
    face(a, b, z0, z1, const Color(0xFFBFE3F0));
    face(a, b, z0 + 18, z1, const Color(0xFFD9F0F7));
    // Mullions.
    face(-0.012, 0.012, z0, z1, Palette.woodLight);
    face(a, b, (z0 + z1) / 2 - 1, (z0 + z1) / 2 + 1, Palette.woodLight);
    // Curtains.
    face(a - 0.1, a + 0.06, z0 - 6, z1 + 4, const Color(0xFFE9A24E));
    face(b - 0.06, b + 0.1, z0 - 6, z1 + 4, const Color(0xFFE9A24E));
    face(a - 0.14, b + 0.14, z1 + 4, z1 + 6, Palette.woodDark);
  }

  void _memoryBoard(IsoPen pen, Prop board, int x) {
    const s = 0.17;
    final first = x == board.at.x, last = x == board.at.x + board.w - 1;
    final a = first ? -0.42 : -0.5, b = last ? 0.42 : 0.5;
    pen.faceY(s, a, b, 22, 66, Palette.woodLight);
    pen.faceY(s, first ? a + 0.05 : a, last ? b - 0.05 : b, 25, 63, const Color(0xFFD9B48A));
    // Polaroids with pins.
    final rnd = math.Random(x * 13 + 5);
    const photo = [
      Color(0xFF8CC7E8),
      Color(0xFFF3A6A0),
      Color(0xFFA9D18E),
      Color(0xFFF6D57E),
      Color(0xFFC9A6E0),
    ];
    for (var i = 0; i < 3; i++) {
      final cx = -0.3 + i * 0.3 + rnd.nextDouble() * 0.06;
      final cz = 32.0 + rnd.nextDouble() * 20;
      pen.faceY(
        s,
        cx - 0.1,
        cx + 0.1,
        cz - 8,
        cz + 9,
        const Color(0xFFFFFFFF),
        stroke: const Color(0x33000000),
      );
      pen.faceY(s, cx - 0.08, cx + 0.08, cz - 3, cz + 7, photo[(x + i) % photo.length]);
      pen.circle(IsoPen.pt(cx, s, cz + 8), 1.6, const Color(0xFFE53935));
    }
    // Fairy lights along the top.
    for (var i = 0; i < 4; i++) {
      final cx = a + (b - a) * (i + 0.5) / 4;
      pen.circle(IsoPen.pt(cx, s, 69 + (i.isEven ? 0 : 2)), 2.2, const Color(0xFFFFE08A));
    }
    if (last) {
      pen.text('Memories', IsoPen.pt(-(board.w - 1) / 2, s, 76), size: 9, color: Palette.woodDark);
    }
  }

  /// Little framed pictures on interior walls facing into bedrooms.
  void _poster(IsoPen pen, int x, int y, double h) {
    if (h != interiorWallHeight || _hash(x, y) % 4 != 0) return;
    final r = layout.roomAt(x, y + 1);
    if (r == null || !r.isBedroom || _wall(x, y + 1)) return;
    const colors = [Color(0xFF7FB3D5), Color(0xFFF5B7B1), Color(0xFFA9DFBF)];
    pen.faceY(0.17, -0.18, 0.18, 20, 38, Palette.woodDark);
    pen.faceY(0.17, -0.14, 0.14, 22, 36, colors[_hash(y, x) % 3]);
  }
}

/// Covers a bedroom you're not inside: a lid at wall height with a small lock.
class RoofComponent extends PositionComponent {
  RoofComponent(this.grid, this.room, {required this.isRevealed, this.isCenter = false})
    : super(
        position: gridToWorld(grid.x.toDouble(), grid.y.toDouble()),
        priority: depthPriority(grid.x.toDouble(), grid.y.toDouble()) + 60,
      );
  final GridPoint grid;
  final RoomId room;
  final bool Function(RoomId) isRevealed;
  final bool isCenter;

  @override
  void render(Canvas canvas) {
    if (isRevealed(room)) return;
    final pen = IsoPen(canvas);
    const z = roofHeight;
    final base = IsoPen.shade(Palette.roof, (_hash(grid.x, grid.y) % 4) / 50.0);
    pen.floorRect(-0.52, 0.52, -0.52, 0.52, z, base);
    // Shingle rows.
    final line = Paint()
      ..color = IsoPen.shade(Palette.roof, 0.22)
      ..strokeWidth = 1;
    for (final o in [-0.25, 0.0, 0.25]) {
      canvas.drawLine(IsoPen.pt(-0.5, o, z), IsoPen.pt(0.5, o, z), line);
    }
    for (final o in [-0.375, 0.125]) {
      final dx = (grid.y.isEven ? 0.0 : 0.25);
      canvas.drawLine(IsoPen.pt(o + dx, -0.5, z), IsoPen.pt(o + dx, -0.25, z), line);
      canvas.drawLine(IsoPen.pt(o + dx + 0.25, 0.0, z), IsoPen.pt(o + dx + 0.25, 0.25, z), line);
    }
    if (isCenter) _lock(pen, IsoPen.pt(0, 0, z));
  }

  void _lock(IsoPen pen, Offset c) {
    final canvas = pen.canvas;
    canvas.drawCircle(c, 14, Paint()..color = const Color(0xE6FFF6E6));
    canvas.drawArc(
      Rect.fromCenter(center: c + const Offset(0, -3), width: 10, height: 12),
      3.14159,
      3.14159,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = Palette.woodDark,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c + const Offset(0, 3), width: 14, height: 10),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFE8B04A),
    );
    canvas.drawCircle(c + const Offset(0, 3), 1.6, Paint()..color = Palette.woodDark);
  }
}
