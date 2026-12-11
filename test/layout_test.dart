import 'package:flutter_test/flutter_test.dart';
import 'package:friends_pg/game/iso.dart';
import 'package:friends_pg/game/pg_layout.dart';
import 'package:friends_pg/game/schedule.dart';

void main() {
  final layout = PgLayout();

  test('grid <-> world round-trips', () {
    final w = gridToWorld(7, 3);
    final g = worldToGrid(w);
    expect(g.x, closeTo(7, 1e-9));
    expect(g.y, closeTo(3, 1e-9));
    expect(depthPriority(7, 3), 1000);
  });

  test('every bedroom has a door and a telephone', () {
    for (final room in RoomId.bedrooms) {
      expect(layout.doors[room], isNotNull);
      expect(layout.props.any((p) => p.type == PropType.telephone && p.room == room), isTrue);
    }
  });

  test('locked bedroom is unreachable, open one is reachable', () {
    final start = const GridPoint(3, 6);
    final inside102 = const GridPoint(7, 2);
    expect(layout.findPath(start, inside102, canPassDoor: (_) => false), isEmpty);
    expect(
      layout.findPath(start, inside102, canPassDoor: (r) => r == RoomId.bedroom102),
      isNotEmpty,
    );
  });

  test('common rooms are reachable from the corridor', () {
    const start = GridPoint(3, 6);
    expect(layout.findPath(start, const GridPoint(3, 12), canPassDoor: (_) => false), isNotEmpty);
    expect(layout.findPath(start, const GridPoint(18, 12), canPassDoor: (_) => false), isNotEmpty);
  });

  test('fixed offline schedule', () {
    expect(offlineActivityAt(DateTime(2026, 1, 1, 2)), OfflineActivity.sleeping);
    expect(offlineActivityAt(DateTime(2026, 1, 1, 7, 30)), OfflineActivity.yoga);
    expect(offlineActivityAt(DateTime(2026, 1, 1, 10)), OfflineActivity.working);
    expect(offlineActivityAt(DateTime(2026, 1, 1, 13, 15)), OfflineActivity.eating);
  });
}
