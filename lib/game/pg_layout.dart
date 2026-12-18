import 'dart:collection';
import 'dart:math';

/// Every area of the PG.
enum RoomId {
  bedroomA('Bedroom A'),
  bedroomB('Bedroom B'),
  bedroomC('Bedroom C'),
  bedroomD('Bedroom D'),
  hallway('Hallway'),
  sittingRoom('Sitting Room'),
  playRoom('Playroom');

  const RoomId(this.label);
  final String label;

  bool get isBedroom => index <= 3;

  static const bedrooms = [bedroomA, bedroomB, bedroomC, bedroomD];
}

enum TileType { wall, floor, door }

enum PropType {
  bed,
  desk,
  wardrobe,
  bookshelf,
  plant,
  rug,
  telephone,
  memoryWall,
  sofa,
  armchair,
  coffeeTable,
  tv,
  soundSystem,
  ticTacToe,
  scribble,
  numberGuess,
  beanBag,
  toyShelf,
  entranceMat,
}

class GridPoint {
  const GridPoint(this.x, this.y);
  final int x;
  final int y;

  @override
  bool operator ==(Object other) => other is GridPoint && other.x == x && other.y == y;
  @override
  int get hashCode => Object.hash(x, y);
  @override
  String toString() => '($x, $y)';
}

/// A piece of furniture. [at] is its top-left tile; it covers [w] x [h] tiles.
class Prop {
  const Prop(
    this.type,
    this.at, {
    required this.room,
    this.w = 1,
    this.h = 1,
    this.blocking = true,
    this.flip = false,
  });
  final PropType type;
  final GridPoint at;
  final RoomId room;
  final int w;
  final int h;
  final bool blocking;

  /// Mirror the art (used for rooms on the right of the hallway).
  final bool flip;

  /// Floor decals (rugs, mats) and wall-mounted items draw under avatars.
  bool get isFlat =>
      type == PropType.rug || type == PropType.entranceMat || type == PropType.memoryWall;

  bool covers(GridPoint p) => p.x >= at.x && p.x < at.x + w && p.y >= at.y && p.y < at.y + h;

  /// Centre of the footprint in grid units.
  (double, double) get center => (at.x + (w - 1) / 2, at.y + (h - 1) / 2);
}

/// A bedroom door: the door tile, the hallway tile in front of it (doorbell,
/// notes) and the first tile inside.
class Door {
  const Door(this.room, this.tile, this.outside, this.inside);
  final RoomId room;
  final GridPoint tile;
  final GridPoint outside;
  final GridPoint inside;
}

/// The floor plan from Mahitha's blueprint: one floor, main entrance at the
/// bottom, a straight hallway up the middle.
///
/// ```
///            x: 0      7   11      18
///  y 1..6    | Sitting  | H |  Play   |   open entrances
///  y 8..12   | Bed A    D H D  Bed C  |   doors face the hallway
///  y 14..18  | Bed B    D H D  Bed D  |
///  y 19      |__________ E __________|   E = main entrance (gap in the front wall)
/// ```
class PgLayout {
  PgLayout() {
    _build();
  }

  static const int width = 19;
  static const int height = 20;

  /// Where everyone arrives.
  static const entrance = GridPoint(9, 18);

  final _tiles = List.generate(height, (_) => List.filled(width, TileType.wall));
  final _rooms = List.generate(height, (_) => List<RoomId?>.filled(width, null));
  final Map<RoomId, Door> doors = {};
  final List<Prop> props = [];

  TileType tileAt(int x, int y) =>
      (x < 0 || y < 0 || x >= width || y >= height) ? TileType.wall : _tiles[y][x];

  RoomId? roomAt(int x, int y) =>
      (x < 0 || y < 0 || x >= width || y >= height) ? null : _rooms[y][x];

  RoomId? roomAtPoint(GridPoint p) => roomAt(p.x, p.y);

  Door? doorAtTile(GridPoint p) {
    for (final d in doors.values) {
      if (d.tile == p) return d;
    }
    return null;
  }

  void _fill(int x0, int x1, int y0, int y1, RoomId room) {
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        _tiles[y][x] = TileType.floor;
        _rooms[y][x] = room;
      }
    }
  }

  void _build() {
    _fill(8, 10, 1, 18, RoomId.hallway);
    _fill(1, 6, 1, 6, RoomId.sittingRoom);
    _fill(12, 17, 1, 6, RoomId.playRoom);
    // Open entrances into the common rooms.
    _fill(7, 7, 3, 4, RoomId.sittingRoom);
    _fill(11, 11, 3, 4, RoomId.playRoom);

    void bedroom(RoomId room, {required bool left, required int y0}) {
      final x0 = left ? 1 : 12, x1 = left ? 6 : 17;
      _fill(x0, x1, y0, y0 + 4, room);
      final doorY = y0 + 2;
      final doorX = left ? 7 : 11;
      _tiles[doorY][doorX] = TileType.door;
      _rooms[doorY][doorX] = room;
      doors[room] = Door(
        room,
        GridPoint(doorX, doorY),
        GridPoint(left ? 8 : 10, doorY),
        GridPoint(left ? 6 : 12, doorY),
      );
      // Mirror x for rooms on the right so both sides read the same way.
      int mx(int dx) => left ? x0 + dx : x1 - dx;
      final flip = !left;
      props.addAll([
        Prop(PropType.bed, GridPoint(mx(0), y0), room: room, h: 2, flip: flip),
        Prop(PropType.telephone, GridPoint(mx(1), y0), room: room, flip: flip),
        Prop(PropType.wardrobe, GridPoint(mx(0), y0 + 4), room: room, flip: flip),
        Prop(PropType.desk, GridPoint(mx(3), y0), room: room, flip: flip),
        Prop(PropType.plant, GridPoint(mx(5), y0), room: room),
        Prop(
          PropType.rug,
          GridPoint(left ? mx(2) : mx(3), y0 + 2),
          room: room,
          w: 2,
          h: 2,
          blocking: false,
        ),
        Prop(PropType.bookshelf, GridPoint(mx(3), y0 + 4), room: room, flip: flip),
      ]);
    }

    bedroom(RoomId.bedroomA, left: true, y0: 8);
    bedroom(RoomId.bedroomB, left: true, y0: 14);
    bedroom(RoomId.bedroomC, left: false, y0: 8);
    bedroom(RoomId.bedroomD, left: false, y0: 14);

    props.addAll(const [
      // Sitting room: TV wall on the left, sofa facing it, memory board on the back wall.
      Prop(PropType.rug, GridPoint(2, 2), room: RoomId.sittingRoom, w: 3, h: 4, blocking: false),
      Prop(PropType.memoryWall, GridPoint(2, 1), room: RoomId.sittingRoom, w: 3, blocking: false),
      Prop(PropType.tv, GridPoint(1, 3), room: RoomId.sittingRoom, h: 2),
      Prop(PropType.soundSystem, GridPoint(1, 5), room: RoomId.sittingRoom),
      Prop(PropType.plant, GridPoint(1, 1), room: RoomId.sittingRoom),
      Prop(PropType.coffeeTable, GridPoint(3, 3), room: RoomId.sittingRoom, h: 2),
      Prop(PropType.sofa, GridPoint(5, 2), room: RoomId.sittingRoom, h: 3),
      Prop(PropType.armchair, GridPoint(3, 6), room: RoomId.sittingRoom),
      Prop(PropType.plant, GridPoint(6, 6), room: RoomId.sittingRoom),
      // Playroom.
      Prop(PropType.rug, GridPoint(13, 2), room: RoomId.playRoom, w: 3, h: 3, blocking: false),
      Prop(PropType.toyShelf, GridPoint(12, 1), room: RoomId.playRoom),
      Prop(PropType.ticTacToe, GridPoint(14, 3), room: RoomId.playRoom),
      Prop(PropType.scribble, GridPoint(17, 2), room: RoomId.playRoom),
      Prop(PropType.numberGuess, GridPoint(15, 5), room: RoomId.playRoom),
      Prop(PropType.beanBag, GridPoint(13, 5), room: RoomId.playRoom),
      Prop(PropType.beanBag, GridPoint(16, 4), room: RoomId.playRoom),
      Prop(PropType.telephone, GridPoint(17, 6), room: RoomId.playRoom),
      Prop(PropType.plant, GridPoint(17, 1), room: RoomId.playRoom),
      // Hallway.
      Prop(PropType.plant, GridPoint(8, 1), room: RoomId.hallway),
      Prop(PropType.plant, GridPoint(10, 1), room: RoomId.hallway),
      Prop(PropType.entranceMat, entrance, room: RoomId.hallway, blocking: false),
    ]);
  }

  bool _blockedByProp(GridPoint p) => props.any((prop) => prop.blocking && prop.covers(p));

  /// Whether an avatar may stand on [p]. Doors are passable only when
  /// [canPassDoor] says so.
  bool isWalkable(GridPoint p, {required bool Function(RoomId room) canPassDoor}) {
    switch (tileAt(p.x, p.y)) {
      case TileType.wall:
        return false;
      case TileType.door:
        return canPassDoor(doorAtTile(p)!.room);
      case TileType.floor:
        return !_blockedByProp(p);
    }
  }

  /// Props within [radius] tiles of a continuous grid position, nearest first.
  List<Prop> propsNear(double gx, double gy, {double radius = 1.5}) {
    // Distance to the nearest tile of the footprint.
    double d(Prop p) {
      final cx = gx.clamp(p.at.x.toDouble(), (p.at.x + p.w - 1).toDouble());
      final cy = gy.clamp(p.at.y.toDouble(), (p.at.y + p.h - 1).toDouble());
      return sqrt(pow(cx - gx, 2) + pow(cy - gy, 2));
    }

    final near =
        props
            .where(
              (p) => p.type != PropType.entranceMat && p.type != PropType.rug && d(p) <= radius,
            )
            .toList()
          ..sort((a, b) => d(a).compareTo(d(b)));
    return near;
  }

  /// Whether [to] can be walked to from [from] (4-way steps). Used by tests
  /// now, and later to keep the door and telephone reachable when decorating.
  bool canReach(GridPoint from, GridPoint to, {required bool Function(RoomId room) canPassDoor}) {
    final seen = {from};
    final queue = Queue<GridPoint>()..add(from);
    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      if (cur == to) return true;
      for (final d in const [
        GridPoint(1, 0),
        GridPoint(-1, 0),
        GridPoint(0, 1),
        GridPoint(0, -1),
      ]) {
        final n = GridPoint(cur.x + d.x, cur.y + d.y);
        if (seen.add(n) && isWalkable(n, canPassDoor: canPassDoor)) queue.add(n);
      }
    }
    return false;
  }
}
