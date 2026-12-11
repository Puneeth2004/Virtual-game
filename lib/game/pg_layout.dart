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
  telephone,
  memoryWall,
  sofa,
  tv,
  soundSystem,
  ticTacToe,
  scribble,
  numberGuess,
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

class Prop {
  const Prop(this.type, this.at, {required this.room, this.blocking = true});
  final PropType type;
  final GridPoint at;
  final RoomId room;
  final bool blocking;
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
///  y 19      |          | E |         |   E = main entrance
/// ```
class PgLayout {
  PgLayout() {
    _build();
  }

  static const int width = 19;
  static const int height = 21;

  /// Where everyone arrives.
  static const entrance = GridPoint(9, 19);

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
    _fill(8, 10, 1, 19, RoomId.hallway);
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
      final far = left ? x0 : x1, near = left ? x1 : x0;
      props
        ..add(Prop(PropType.bed, GridPoint(far, y0), room: room))
        ..add(Prop(PropType.desk, GridPoint(far, y0 + 4), room: room))
        ..add(Prop(PropType.telephone, GridPoint(near, y0), room: room));
    }

    bedroom(RoomId.bedroomA, left: true, y0: 8);
    bedroom(RoomId.bedroomB, left: true, y0: 14);
    bedroom(RoomId.bedroomC, left: false, y0: 8);
    bedroom(RoomId.bedroomD, left: false, y0: 14);

    props.addAll(const [
      Prop(PropType.memoryWall, GridPoint(2, 1), room: RoomId.sittingRoom),
      Prop(PropType.memoryWall, GridPoint(3, 1), room: RoomId.sittingRoom),
      Prop(PropType.memoryWall, GridPoint(4, 1), room: RoomId.sittingRoom),
      Prop(PropType.tv, GridPoint(1, 4), room: RoomId.sittingRoom),
      Prop(PropType.soundSystem, GridPoint(1, 6), room: RoomId.sittingRoom),
      Prop(PropType.sofa, GridPoint(4, 4), room: RoomId.sittingRoom),
      Prop(PropType.sofa, GridPoint(4, 5), room: RoomId.sittingRoom),
      Prop(PropType.ticTacToe, GridPoint(14, 2), room: RoomId.playRoom),
      Prop(PropType.scribble, GridPoint(17, 2), room: RoomId.playRoom),
      Prop(PropType.numberGuess, GridPoint(15, 5), room: RoomId.playRoom),
      Prop(PropType.telephone, GridPoint(17, 6), room: RoomId.playRoom),
      Prop(PropType.entranceMat, entrance, room: RoomId.hallway, blocking: false),
    ]);
  }

  bool _blockedByProp(GridPoint p) => props.any((prop) => prop.blocking && prop.at == p);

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
    double d(Prop p) => sqrt(pow(p.at.x - gx, 2) + pow(p.at.y - gy, 2));
    final near = props.where((p) => p.type != PropType.entranceMat && d(p) <= radius).toList()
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
