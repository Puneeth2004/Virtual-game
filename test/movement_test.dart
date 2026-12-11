import 'package:flutter_test/flutter_test.dart';
import 'package:friends_pg/game/characters.dart';
import 'package:friends_pg/game/components/avatar_component.dart';
import 'package:friends_pg/game/pg_layout.dart';

void main() {
  final layout = PgLayout();
  final door = layout.doors[RoomId.bedroomA]!;
  bool ownerCanStand(GridPoint t) => layout.isWalkable(t, canPassDoor: (r) => r == RoomId.bedroomA);

  test('walking slightly off-centre still slides through a doorway', () {
    final a = AvatarComponent(name: 'Me', preset: CharacterPreset.all.first, start: door.outside)
      ..gy = door.outside.y - 0.45; // just above the door's row
    for (var i = 0; i < 60; i++) {
      a.moveBy(-0.05, 0, ownerCanStand);
    }
    expect(layout.roomAtPoint(a.tile), RoomId.bedroomA);
  });

  test('locked doors still block visitors', () {
    final a = AvatarComponent(
      name: 'Guest',
      preset: CharacterPreset.all.first,
      start: door.outside,
    );
    for (var i = 0; i < 60; i++) {
      a.moveBy(-0.05, 0, (t) => layout.isWalkable(t, canPassDoor: (_) => false));
    }
    expect(a.tile, door.outside);
  });
}
