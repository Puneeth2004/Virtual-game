import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/providers.dart';
import 'components/avatar_component.dart';
import 'art/palette.dart';
import 'components/door_component.dart';
import 'components/environment.dart';
import 'components/prop_component.dart';
import 'iso.dart';
import 'pg_layout.dart';
import 'schedule.dart';

/// The Flame side of Frnds PG: rendering, iso math, movement.
/// All backend / permission state is read from and written to Riverpod
/// through [container]; nothing here talks to Supabase, FCM or LiveKit.
class FriendsPgGame extends FlameGame<PgWorld> {
  FriendsPgGame(this.container) : super(world: PgWorld());

  final ProviderContainer container;

  /// Joystick input from the HUD, each axis in [-1, 1] (screen space).
  Offset joystick = Offset.zero;

  /// The local player's continuous grid position, for the minimap.
  final playerGrid = ValueNotifier<Offset>(Offset.zero);

  PgLayout get layout => container.read(layoutProvider);

  @override
  Color backgroundColor() => Palette.background;

  static const playZoom = 1.15;
  static const overviewZoom = 0.42;

  /// True while showing the whole building (tap the minimap to toggle).
  final overview = ValueNotifier<bool>(false);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.zoom = playZoom;
  }

  void toggleOverview() {
    overview.value = !overview.value;
    if (overview.value) {
      camera.stop();
      camera.viewfinder
        ..zoom = overviewZoom
        ..position = gridToWorld(PgLayout.width / 2 - 0.5, PgLayout.height / 2 + 0.5);
    } else {
      camera.viewfinder.zoom = playZoom;
      camera.follow(world.player);
    }
  }

  /// Show a chat bubble above the local player.
  void say(String text) {
    world.player.say(text);
    container.read(realtimeServiceProvider).broadcastChat(text);
  }
}

class PgWorld extends World with HasGameReference<FriendsPgGame> {
  late final AvatarComponent player;
  final _doors = <RoomId, DoorComponent>{};
  final _residents = <String, AvatarComponent>{};
  double _scheduleTimer = 0;

  /// Tiles per second at full joystick tilt.
  static const speed = 3.5;

  PgLayout get layout => game.layout;
  ProviderContainer get container => game.container;
  RoomId? get myRoom => container.read(myRoomProvider);
  String get myId => container.read(meProvider).userId;

  /// The room the player is standing in (a door tile counts as the hallway).
  RoomId? get currentRoom {
    final t = player.tile;
    if (layout.tileAt(t.x, t.y) == TileType.door) return RoomId.hallway;
    return layout.roomAt(t.x, t.y);
  }

  /// Bedroom interiors are only visible from inside.
  bool isRevealed(RoomId room) => !room.isBedroom || currentRoom == room;

  /// Door rule: your own door, a pass that names you, or leaving the room
  /// you're in.
  bool _canPassDoor(RoomId room) {
    if (room == myRoom) return true;
    if (container.read(doorsProvider)[room]?.guestId == myId) return true;
    return layout.roomAtPoint(player.tile) == room;
  }

  @override
  Future<void> onLoad() async {
    add(GroundComponent());
    add(FloorComponent(layout));
    for (var y = 0; y < PgLayout.height; y++) {
      for (var x = 0; x < PgLayout.width; x++) {
        if (layout.tileAt(x, y) == TileType.wall && _touchesFloor(x, y)) {
          add(WallComponent(GridPoint(x, y), layout));
        }
        final room = layout.roomAt(x, y);
        if (room != null && room.isBedroom && layout.tileAt(x, y) == TileType.floor) {
          final door = layout.doors[room]!;
          final centerX = (door.inside.x + (door.inside.x < 9 ? 1 : 17)) ~/ 2;
          add(
            RoofComponent(
              GridPoint(x, y),
              room,
              isRevealed: isRevealed,
              isCenter: x == centerX && y == door.inside.y,
            ),
          );
        }
      }
    }
    for (final door in layout.doors.values) {
      final c = DoorComponent(door);
      _doors[door.room] = c;
      add(c);
    }
    for (final prop in layout.props) {
      add(PropComponent(prop, isRevealed: isRevealed));
    }

    final me = container.read(meProvider);
    final start = myRoom != null ? layout.doors[myRoom]!.inside : PgLayout.entrance;
    player = AvatarComponent(name: me.displayName, preset: me.preset!, start: start);
    add(player);
    game.camera.follow(player);

    container.listen<Map<RoomId, Resident>>(residentsProvider, (_, residents) {
      _syncResidents(residents);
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

  /// Door labels, plus an avatar for every other resident.
  void _syncResidents(Map<RoomId, Resident> residents) {
    for (final e in _doors.entries) {
      e.value.ownerName = residents[e.key]?.displayName ?? 'Vacant';
    }
    for (final e in residents.entries) {
      final r = e.value;
      if (r.userId == myId || _residents.containsKey(r.userId)) continue;
      final room = e.key;
      final avatar = AvatarComponent(
        name: r.displayName,
        preset: r.preset,
        start: layout.doors[room]!.inside,
        isVisible: () => isRevealed(room),
      );
      _residents[r.userId] = avatar;
      add(avatar);
    }
    _applySchedule();
  }

  /// Offline avatars stay in their bedroom and follow the shared routine on
  /// their owner's local time.
  void _applySchedule() {
    final residents = container.read(residentsProvider);
    for (final e in residents.entries) {
      final avatar = _residents[e.value.userId];
      if (avatar == null || e.value.online) continue;
      final activity = offlineActivityAt(DateTime.now().toUtc(), e.value.utcOffset);
      avatar
        ..teleportTo(_spotFor(e.key, activity))
        ..status = 'Offline · ${activity.emoji} ${activity.label}'
        ..sitting = activity == OfflineActivity.working;
    }
  }

  /// Where an offline friend stands for each activity (mirrored for rooms
  /// on the right of the hallway).
  GridPoint _spotFor(RoomId room, OfflineActivity activity) {
    final door = layout.doors[room]!;
    final left = door.inside.x < 9;
    final y0 = door.inside.y - 2;
    int mx(int dx) => left ? 1 + dx : 17 - dx;
    return switch (activity) {
      OfflineActivity.sleeping => GridPoint(mx(1), y0 + 1),
      OfflineActivity.working => GridPoint(mx(3), y0 + 1),
      OfflineActivity.yoga => GridPoint(left ? mx(2) : mx(3), y0 + 2),
      OfflineActivity.eating => GridPoint(mx(1), y0 + 3),
    };
  }

  @override
  void update(double dt) {
    _move(dt);
    super.update(dt);

    _scheduleTimer += dt;
    if (_scheduleTimer > 30) {
      _scheduleTimer = 0;
      _applySchedule();
    }

    final passes = container.read(doorsProvider);
    final mine = myRoom;
    final here = currentRoom;

    // A guest's pass is used up as soon as they're over the threshold.
    for (final e in passes.entries) {
      if (e.value.guestId == myId && here == e.key) {
        container.read(doorsProvider.notifier).close(e.key);
      }
    }
    // Doors look open while a pass is live or the owner is at their door.
    final notes = container.read(doorNotesProvider);
    for (final e in _doors.entries) {
      final ownerNear = e.key == mine && _dist(player, e.value.door.tile) < 1.6;
      e.value
        ..isOpen = passes.containsKey(e.key) || ownerNear
        ..noteCount = notes[e.key]?.length ?? 0;
    }

    // Leaving the playroom drops you from its group call.
    final voice = container.read(voiceProvider);
    if (voice.status == VoiceStatus.inPlayroomCall && here != RoomId.playRoom) {
      container.read(voiceProvider.notifier).leave();
    }

    container
        .read(playerLocationProvider.notifier)
        .update(PlayerLocation(room: here, action: _nearbyAction(passes), atDoor: _doorAt()));
    player.talking =
        voice.inCall && voice.micOn && (DateTime.now().millisecondsSinceEpoch ~/ 1400).isEven;
    game.playerGrid.value = Offset(player.gx, player.gy);
  }

  void _move(double dt) {
    final j = game.joystick;
    final mag = math.min(1.0, j.distance);
    // A seated player only moves again after pressing Stand up.
    if (mag < 0.1 || player.sitting) {
      player.moveBy(0, 0, (_) => true);
      return;
    }
    // Screen direction -> grid direction (inverse of the 2:1 projection).
    final a = j.dx / 32, b = j.dy / 16;
    var dgx = (a + b) / 2, dgy = (b - a) / 2;
    final len = math.sqrt(dgx * dgx + dgy * dgy);
    dgx = dgx / len * mag * speed * dt;
    dgy = dgy / len * mag * speed * dt;
    player.moveBy(dgx, dgy, (t) => layout.isWalkable(t, canPassDoor: _canPassDoor));
  }

  double _dist(AvatarComponent a, GridPoint p) =>
      math.sqrt(math.pow(a.gx - p.x, 2) + math.pow(a.gy - p.y, 2));

  /// The bedroom door the player is standing in front of (hallway side).
  RoomId? _doorAt() {
    for (final door in layout.doors.values) {
      if (_dist(player, door.outside) <= 1.2) return door.room;
    }
    return null;
  }

  /// Where the player stood before sitting, so Stand up can put them back.
  (double, double)? _standSpot;

  /// Sit on the nearest sofa, armchair or bean bag. The seat itself isn't
  /// walkable, so the joystick is ignored until [standUp].
  void sitNear(Prop seat) {
    if (player.sitting) return;
    _standSpot = (player.gx, player.gy);
    final (cx, cy) = seat.center;
    player
      ..gx = cx
      ..gy = cy
      ..sitting = true
      ..facingFront = true;
  }

  /// Get up and step back to where the player stood before sitting.
  void standUp() {
    if (!player.sitting) return;
    final spot = _standSpot;
    if (spot != null) {
      player
        ..gx = spot.$1
        ..gy = spot.$2;
    }
    _standSpot = null;
    player.sitting = false;
  }

  NearbyAction? _nearbyAction(Map<RoomId, DoorPass> passes) {
    if (player.sitting) return NearbyAction(ActionKind.stand, room: currentRoom);
    final residents = container.read(residentsProvider);
    for (final door in layout.doors.values) {
      if (_dist(player, door.outside) > 1.2) continue;
      final owner = residents[door.room];
      if (owner == null && myRoom == null) {
        return NearbyAction(ActionKind.claimRoom, room: door.room);
      }
      if (owner != null && owner.userId != myId && passes[door.room]?.guestId != myId) {
        return NearbyAction(ActionKind.ringDoorbell, room: door.room);
      }
    }
    for (final prop in layout.propsNear(player.gx, player.gy, radius: 1.5)) {
      final kind = switch (prop.type) {
        PropType.telephone => ActionKind.telephone,
        PropType.memoryWall => ActionKind.memoryWall,
        PropType.tv => ActionKind.tv,
        PropType.soundSystem => ActionKind.soundSystem,
        PropType.sofa || PropType.armchair || PropType.beanBag => ActionKind.sofa,
        PropType.ticTacToe => ActionKind.ticTacToe,
        PropType.scribble => ActionKind.scribble,
        PropType.numberGuess => ActionKind.numberGuess,
        _ => null,
      };
      if (kind != null && isRevealed(prop.room)) {
        return NearbyAction(kind, room: prop.room, prop: prop);
      }
    }
    return null;
  }
}
