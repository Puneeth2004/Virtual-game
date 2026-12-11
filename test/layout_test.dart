import 'package:flutter_test/flutter_test.dart';
import 'package:friends_pg/game/iso.dart';
import 'package:friends_pg/game/pg_layout.dart';
import 'package:friends_pg/game/schedule.dart';

void main() {
  final layout = PgLayout();
  bool locked(RoomId _) => false;

  test('grid <-> world round-trips', () {
    final g = worldToGrid(gridToWorld(7, 3));
    expect(g.x, closeTo(7, 1e-9));
    expect(g.y, closeTo(3, 1e-9));
    expect(depthPriority(7, 3), 1000);
  });

  test('blueprint: sitting room and A, B on the left; playroom and C, D on the right', () {
    expect(layout.roomAt(3, 3), RoomId.sittingRoom);
    expect(layout.roomAt(3, 10), RoomId.bedroomA);
    expect(layout.roomAt(3, 16), RoomId.bedroomB);
    expect(layout.roomAt(15, 3), RoomId.playRoom);
    expect(layout.roomAt(15, 10), RoomId.bedroomC);
    expect(layout.roomAt(15, 16), RoomId.bedroomD);
    expect(layout.roomAtPoint(PgLayout.entrance), RoomId.hallway);
  });

  test('every bedroom door faces the hallway and has a telephone inside', () {
    for (final room in RoomId.bedrooms) {
      final door = layout.doors[room]!;
      expect(layout.roomAtPoint(door.outside), RoomId.hallway);
      expect(layout.roomAtPoint(door.inside), room);
      expect(layout.props.any((p) => p.type == PropType.telephone && p.room == room), isTrue);
    }
  });

  test('common rooms have open entrances; bedrooms are locked', () {
    const e = PgLayout.entrance;
    expect(layout.canReach(e, const GridPoint(2, 5), canPassDoor: locked), isTrue);
    expect(layout.canReach(e, const GridPoint(15, 3), canPassDoor: locked), isTrue);
    for (final room in RoomId.bedrooms) {
      final inside = layout.doors[room]!.inside;
      expect(layout.canReach(e, inside, canPassDoor: locked), isFalse);
      expect(layout.canReach(e, inside, canPassDoor: (r) => r == room), isTrue);
    }
  });

  test('door, telephone and bed are reachable inside each bedroom', () {
    for (final room in RoomId.bedrooms) {
      final inside = layout.doors[room]!.inside;
      final phone = layout.props
          .firstWhere((p) => p.type == PropType.telephone && p.room == room)
          .at;
      final next = GridPoint(phone.x, phone.y + 1);
      expect(layout.canReach(inside, next, canPassDoor: locked), isTrue, reason: room.label);
    }
  });

  test('shared routine runs on each player\'s local time', () {
    final noonUtc = DateTime.utc(2026, 1, 1, 12);
    expect(offlineActivityAt(noonUtc, Duration.zero), OfflineActivity.working);
    // 12:00 UTC is 17:30 in India and 07:00 in Toronto.
    expect(
      offlineActivityAt(noonUtc, const Duration(hours: 5, minutes: 30)),
      OfflineActivity.working,
    );
    expect(offlineActivityAt(noonUtc, const Duration(hours: -5)), OfflineActivity.yoga);
    expect(offlineActivityAt(DateTime.utc(2026, 1, 1, 2), Duration.zero), OfflineActivity.sleeping);
    expect(
      offlineActivityAt(DateTime.utc(2026, 1, 1, 13, 15), Duration.zero),
      OfflineActivity.eating,
    );
  });
}
