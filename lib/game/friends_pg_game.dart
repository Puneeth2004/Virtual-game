import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/providers.dart';
import 'components/avatar_component.dart';
import 'components/block_component.dart';
import 'components/floor_component.dart';
import 'components/prop_component.dart';
import 'iso.dart';
import 'pg_layout.dart';
import 'schedule.dart';

/// The Flame side of Friends PG: rendering, iso math, movement.
/// All backend / permission state is read from and written to Riverpod
/// through [container]; nothing here talks to Supabase, FCM or LiveKit.
class FriendsPgGame extends FlameGame<PgWorld> {
  FriendsPgGame(this.container) : super(world: PgWorld());

  final ProviderContainer container;

  PgLayout get layout => container.read(layoutProvider);
  String get myId => container.read(authServiceProvider).currentUserId;

  @override
  Color backgroundColor() => const Color(0xFF2B2D42);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.zoom = 1.0;
  }

  /// Show a chat bubble above the local player.
  void say(String text) {
    world.player.say(text);
    container.read(realtimeServiceProvider).broadcastChat(text);
  }
}

class PgWorld extends World with TapCallbacks, HasGameReference<FriendsPgGame> {
  late final AvatarComponent player;
  final _doors = <RoomId, DoorComponent>{};
  final _friends = <AvatarComponent>[];
  double _scheduleTimer = 0;

  PgLayout get layout => game.layout;
  ProviderContainer get container => game.container;

  /// Open doors, your own door, and the door of a room you're inside
  /// (so a visitor can always leave) are passable.
  bool _canPassDoor(RoomId room) =>
      container.read(doorsProvider).contains(room) ||
      room.ownerId == game.myId ||
      layout.roomAt(player.tile.x, player.tile.y) == room;

  @override
  Future<void> onLoad() async {
    add(FloorComponent(layout));
    for (var y = 0; y < PgLayout.height; y++) {
      for (var x = 0; x < PgLayout.width; x++) {
        if (layout.tileAt(x, y) == TileType.wall && _touchesFloor(x, y)) {
          add(WallComponent(GridPoint(x, y)));
        }
      }
    }
    for (final e in layout.doors.entries) {
      final door = DoorComponent(e.value, e.key);
      _doors[e.key] = door;
      add(door);
    }
    for (final prop in layout.props) {
      add(PropComponent(prop));
    }

    player = AvatarComponent(
      name: 'You',
      color: const Color(0xFFE57373),
      start: const GridPoint(3, 6),
    )..beforeStep = _beforePlayerStep;
    add(player);
    game.camera.follow(player);

    // Offline friends follow the fixed daily schedule inside their rooms.
    const colors = [Color(0xFF64B5F6), Color(0xFF81C784), Color(0xFFFFB74D)];
    for (var i = 1; i < 4; i++) {
      final room = RoomId.bedrooms[i];
      final friend = AvatarComponent(
        name: room.ownerId!.replaceAll('_', ' '),
        color: colors[i - 1],
        start: GridPoint(2 + 5 * i, 2),
      );
      _friends.add(friend);
      add(friend);
    }
    _applySchedule();

    container.listen<Set<RoomId>>(doorsProvider, (_, open) {
      for (final e in _doors.entries) {
        e.value.isOpen = open.contains(e.key);
      }
    }, fireImmediately: true);
  }

  bool _touchesFloor(int x, int y) {
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (layout.tileAt(x + dx, y + dy) != TileType.wall) return true;
      }
    }
    return false;
  }

  void _applySchedule() {
    final activity = offlineActivityAt(DateTime.now());
    for (var i = 0; i < _friends.length; i++) {
      final x0 = 1 + 5 * (i + 1);
      final spot = switch (activity) {
        OfflineActivity.sleeping => GridPoint(x0 + 1, 1), // beside the bed
        OfflineActivity.working => GridPoint(x0 + 3, 2), // at the desk
        OfflineActivity.yoga => GridPoint(x0 + 1, 2),
        OfflineActivity.eating => GridPoint(x0, 3),
      };
      _friends[i]
        ..teleportTo(spot)
        ..status = activity.emoji;
    }
  }

  /// Door rules: owner's door opens for them automatically; anyone else's
  /// door must already be open (owner opened it after the doorbell).
  bool _beforePlayerStep(GridPoint next) {
    if (layout.tileAt(next.x, next.y) != TileType.door) return true;
    final room = layout.doorRoomAt(next)!;
    if (room.ownerId == game.myId) {
      container.read(doorsProvider.notifier).open(room);
      return true;
    }
    final leaving = layout.roomAt(player.tile.x, player.tile.y) == room;
    return leaving || container.read(doorsProvider).contains(room);
  }

  @override
  void onTapUp(TapUpEvent event) {
    final g = worldToGrid(event.localPosition);
    var target = GridPoint(g.x.round(), g.y.round());
    final targetRoom = layout.roomAt(target.x, target.y);
    // Tapping inside someone else's locked room walks you to their doorbell.
    if (targetRoom != null && targetRoom.isBedroom && !_canPassDoor(targetRoom)) {
      target = layout.doorbellSpot(targetRoom);
    }
    if (!layout.isWalkable(target, canPassDoor: _canPassDoor)) {
      target = layout.nearestWalkable(target, canPassDoor: _canPassDoor);
    }
    player.walk(layout.findPath(player.tile, target, canPassDoor: _canPassDoor));
  }

  @override
  void update(double dt) {
    super.update(dt);
    _scheduleTimer += dt;
    if (_scheduleTimer > 30) {
      _scheduleTimer = 0;
      _applySchedule();
    }

    final t = player.tile;
    RoomId? doorbellFor;
    for (final room in RoomId.bedrooms) {
      if (room.ownerId != game.myId &&
          layout.doorbellSpot(room) == t &&
          !container.read(doorsProvider).contains(room)) {
        doorbellFor = room;
      }
    }
    var room = layout.roomAt(t.x, t.y);
    if (room != null && layout.tileAt(t.x, t.y) == TileType.door) room = RoomId.corridor;
    container
        .read(playerLocationProvider.notifier)
        .update(PlayerLocation(room: room, doorbellFor: doorbellFor));
  }
}
