import 'dart:collection';
import 'dart:math';

/// Every walkable area in the PG.
enum RoomId {
  bedroom101('Room 101', 'friend_1'),
  bedroom102('Room 102', 'friend_2'),
  bedroom103('Room 103', 'friend_3'),
  bedroom104('Room 104', 'friend_4'),
  corridor('Corridor', null),
  sittingRoom('Sitting Room', null),
  playRoom('Play Room', null);

  const RoomId(this.label, this.ownerId);
  final String label;

  /// Player who owns this room (bedrooms only).
  final String? ownerId;

  bool get isBedroom => ownerId != null;

  static const bedrooms = [bedroom101, bedroom102, bedroom103, bedroom104];
}

enum TileType { wall, floor, door }

enum PropType { bed, desk, telephone, campfire, memoryWall, sofa, chess, carrom, scribble }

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
  const Prop(this.type, this.at, {this.room, this.blocking = true});
  final PropType type;
  final GridPoint at;
  final RoomId? room;
  final bool blocking;
}

/// The fixed floor plan of the 4-sharing PG.
///
/// ```
///  y0  #####################   x: 0..20
///  y1  #101 #102 #103 #104#    bedrooms (interior 4x3 each)
///  y4  ###D####D####D####D##   doors (one per bedroom)
///  y5  #   corridor        #
///  y7  ####..#########..####   openings
///  y8  # sitting  # play   #
///  y14 #####################
/// ```
class PgLayout {
  PgLayout() {
    _build();
  }

  static const int width = 21;
  static const int height = 15;

  final _tiles = List.generate(height, (_) => List.filled(width, TileType.wall));
  final _rooms = List.generate(height, (_) => List<RoomId?>.filled(width, null));
  final Map<RoomId, GridPoint> doors = {};
  final List<Prop> props = [];

  TileType tileAt(int x, int y) =>
      (x < 0 || y < 0 || x >= width || y >= height) ? TileType.wall : _tiles[y][x];

  RoomId? roomAt(int x, int y) =>
      (x < 0 || y < 0 || x >= width || y >= height) ? null : _rooms[y][x];

  /// The bedroom a door tile belongs to, if any.
  RoomId? doorRoomAt(GridPoint p) {
    for (final e in doors.entries) {
      if (e.value == p) return e.key;
    }
    return null;
  }

  /// Corridor tile directly outside a bedroom door: where the doorbell is.
  GridPoint doorbellSpot(RoomId room) {
    final d = doors[room]!;
    return GridPoint(d.x, d.y + 1);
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
    for (var i = 0; i < 4; i++) {
      final room = RoomId.bedrooms[i];
      final x0 = 1 + 5 * i;
      _fill(x0, x0 + 3, 1, 3, room);
      final door = GridPoint(x0 + 2, 4);
      _tiles[door.y][door.x] = TileType.door;
      _rooms[door.y][door.x] = room;
      doors[room] = door;
      props
        ..add(Prop(PropType.bed, GridPoint(x0, 1), room: room))
        ..add(Prop(PropType.desk, GridPoint(x0 + 3, 1), room: room))
        ..add(Prop(PropType.telephone, GridPoint(x0 + 3, 3), room: room));
    }
    _fill(1, 19, 5, 6, RoomId.corridor);
    // Openings from the corridor into the common rooms.
    _fill(4, 5, 7, 7, RoomId.corridor);
    _fill(14, 15, 7, 7, RoomId.corridor);
    _fill(1, 9, 8, 13, RoomId.sittingRoom);
    _fill(11, 19, 8, 13, RoomId.playRoom);

    props.addAll(const [
      Prop(PropType.memoryWall, GridPoint(1, 9), room: RoomId.sittingRoom),
      Prop(PropType.memoryWall, GridPoint(1, 10), room: RoomId.sittingRoom),
      Prop(PropType.campfire, GridPoint(5, 11), room: RoomId.sittingRoom),
      Prop(PropType.sofa, GridPoint(7, 11), room: RoomId.sittingRoom),
      Prop(PropType.sofa, GridPoint(5, 13), room: RoomId.sittingRoom),
      Prop(PropType.chess, GridPoint(13, 10), room: RoomId.playRoom),
      Prop(PropType.carrom, GridPoint(17, 10), room: RoomId.playRoom),
      Prop(PropType.scribble, GridPoint(15, 13), room: RoomId.playRoom),
    ]);
  }

  bool _blockedByProp(GridPoint p) => props.any((prop) => prop.blocking && prop.at == p);

  /// Whether an avatar may stand on [p]. Doors are passable only when
  /// [canPassDoor] says so (open, or the walker is the owner).
  bool isWalkable(GridPoint p, {required bool Function(RoomId room) canPassDoor}) {
    switch (tileAt(p.x, p.y)) {
      case TileType.wall:
        return false;
      case TileType.door:
        return canPassDoor(doorRoomAt(p)!);
      case TileType.floor:
        return !_blockedByProp(p);
    }
  }

  /// Breadth-first shortest path from [from] to [to] (excluding [from]).
  /// Returns an empty list when unreachable.
  List<GridPoint> findPath(
    GridPoint from,
    GridPoint to, {
    required bool Function(RoomId room) canPassDoor,
  }) {
    if (from == to) return const [];
    if (!isWalkable(to, canPassDoor: canPassDoor)) return const [];
    final prev = <GridPoint, GridPoint>{};
    final queue = Queue<GridPoint>()..add(from);
    final seen = {from};
    const dirs = [GridPoint(1, 0), GridPoint(-1, 0), GridPoint(0, 1), GridPoint(0, -1)];
    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      if (cur == to) break;
      for (final d in dirs) {
        final n = GridPoint(cur.x + d.x, cur.y + d.y);
        if (seen.contains(n) || !isWalkable(n, canPassDoor: canPassDoor)) continue;
        seen.add(n);
        prev[n] = cur;
        queue.add(n);
      }
    }
    if (!prev.containsKey(to)) return const [];
    final path = <GridPoint>[];
    for (var p = to; p != from; p = prev[p]!) {
      path.add(p);
    }
    return path.reversed.toList();
  }

  /// Nearest walkable tile to [target] (used when a tap lands on a prop/wall).
  GridPoint nearestWalkable(GridPoint target, {required bool Function(RoomId) canPassDoor}) {
    GridPoint? best;
    var bestD = double.infinity;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final p = GridPoint(x, y);
        if (!isWalkable(p, canPassDoor: canPassDoor)) continue;
        final d = pow(x - target.x, 2) + pow(y - target.y, 2);
        if (d < bestD) {
          bestD = d.toDouble();
          best = p;
        }
      }
    }
    return best ?? target;
  }
}
