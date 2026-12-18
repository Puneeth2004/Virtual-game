import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/characters.dart';
import '../game/pg_layout.dart';
import '../services/services.dart';

// ---- Services --------------------------------------------------------------

final authServiceProvider = Provider<AuthService>((ref) => StubAuthService());
final realtimeServiceProvider = Provider<RealtimeService>((ref) => StubRealtimeService());
final pushServiceProvider = Provider<PushService>((ref) {
  final push = StubPushService();
  push.simulateOwnerLetsIn = (room, guestId) =>
      ref.read(doorsProvider.notifier).letIn(room, guestId);
  return push;
});
final voiceServiceProvider = Provider<VoiceService>((ref) => StubVoiceService());

final layoutProvider = Provider<PgLayout>((ref) => PgLayout());

// ---- Me --------------------------------------------------------------------

class Me {
  const Me({required this.userId, required this.displayName, this.preset});
  final String userId;
  final String displayName;
  final CharacterPreset? preset;
}

class MeNotifier extends Notifier<Me> {
  @override
  Me build() => Me(userId: ref.read(authServiceProvider).currentUserId, displayName: 'You');

  void choose({required String displayName, required CharacterPreset preset}) =>
      state = Me(userId: state.userId, displayName: displayName, preset: preset);
}

final meProvider = NotifierProvider<MeNotifier, Me>(MeNotifier.new);

// ---- Residents (who owns which bedroom) ------------------------------------

class Resident {
  const Resident({
    required this.userId,
    required this.displayName,
    required this.preset,
    required this.utcOffset,
    this.online = false,
  });
  final String userId;
  final String displayName;
  final CharacterPreset preset;
  final Duration utcOffset;
  final bool online;
}

/// One owner per bedroom; the first confirmed claim wins. Room choices are
/// fixed for the first release. Demo data stands in for the backend.
class ResidentsNotifier extends Notifier<Map<RoomId, Resident>> {
  @override
  Map<RoomId, Resident> build() => {
    RoomId.bedroomC: Resident(
      userId: 'aditi',
      displayName: 'Aditi',
      preset: CharacterPreset.byId('f2'),
      utcOffset: const Duration(hours: 5, minutes: 30),
    ),
    RoomId.bedroomD: Resident(
      userId: 'ravi',
      displayName: 'Ravi',
      preset: CharacterPreset.byId('m2'),
      utcOffset: const Duration(hours: -5),
    ),
  };

  /// Returns true if [room] was vacant and [me] had no room yet.
  bool claim(RoomId room, Me me) {
    if (state.containsKey(room) || me.preset == null) return false;
    if (state.values.any((r) => r.userId == me.userId)) return false;
    state = {
      ...state,
      room: Resident(
        userId: me.userId,
        displayName: me.displayName,
        preset: me.preset!,
        utcOffset: DateTime.now().timeZoneOffset,
        online: true,
      ),
    };
    return true;
  }
}

final residentsProvider = NotifierProvider<ResidentsNotifier, Map<RoomId, Resident>>(
  ResidentsNotifier.new,
);

/// The bedroom the local player owns, if any.
final myRoomProvider = Provider<RoomId?>((ref) {
  final me = ref.watch(meProvider);
  for (final e in ref.watch(residentsProvider).entries) {
    if (e.value.userId == me.userId) return e.key;
  }
  return null;
});

// ---- Doors -----------------------------------------------------------------

/// A one-person, time-limited permission to cross a bedroom door.
class DoorPass {
  const DoorPass(this.guestId, this.expiresAt);
  final String guestId;
  final DateTime expiresAt;
}

/// Bedrooms are locked. The owner's "Let in" gives one named guest up to
/// [window] to enter; the pass is used up the moment they cross.
class DoorsNotifier extends Notifier<Map<RoomId, DoorPass>> {
  static const window = Duration(seconds: 30);
  final _timers = <RoomId, Timer>{};

  @override
  Map<RoomId, DoorPass> build() {
    ref.onDispose(() {
      for (final t in _timers.values) {
        t.cancel();
      }
    });
    return const {};
  }

  void letIn(RoomId room, String guestId) {
    state = {...state, room: DoorPass(guestId, DateTime.now().add(window))};
    _timers[room]?.cancel();
    _timers[room] = Timer(window, () => close(room));
  }

  /// Guest crossed the threshold: the door shuts behind them.
  void close(RoomId room) {
    _timers.remove(room)?.cancel();
    if (!state.containsKey(room)) return;
    state = {...state}..remove(room);
  }
}

final doorsProvider = NotifierProvider<DoorsNotifier, Map<RoomId, DoorPass>>(DoorsNotifier.new);

// ---- Door notes ------------------------------------------------------------

class DoorNote {
  const DoorNote({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.text,
  });
  final int id;
  final String authorId;
  final String authorName;
  final String text;
}

/// Short signed notes on bedroom doors. Anyone can leave one, even when the
/// owner is offline; writers remove their own, owners clear their door.
class DoorNotesNotifier extends Notifier<Map<RoomId, List<DoorNote>>> {
  static const maxLength = 140;
  var _nextId = 1;

  @override
  Map<RoomId, List<DoorNote>> build() => {
    RoomId.bedroomC: [
      DoorNote(
        id: _nextId++,
        authorId: 'ravi',
        authorName: 'Ravi',
        text: 'Chai at 5? Bring the carrom coins!',
      ),
    ],
  };

  void add(RoomId room, Me me, String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    final note = DoorNote(
      id: _nextId++,
      authorId: me.userId,
      authorName: me.displayName,
      text: t.length > maxLength ? t.substring(0, maxLength) : t,
    );
    state = {
      ...state,
      room: [...?state[room], note],
    };
  }

  /// Writers can remove their own note; the room owner can remove any.
  bool canRemove(RoomId room, DoorNote note, String userId, RoomId? myRoom) =>
      note.authorId == userId || myRoom == room;

  void remove(RoomId room, int id) => state = {
    ...state,
    room: [...?state[room]]..removeWhere((n) => n.id == id),
  };

  void clear(RoomId room) => state = {...state, room: const []};
}

final doorNotesProvider = NotifierProvider<DoorNotesNotifier, Map<RoomId, List<DoorNote>>>(
  DoorNotesNotifier.new,
);

// ---- Where the local player is and what they can do ----------------------

enum ActionKind {
  claimRoom,
  ringDoorbell,
  telephone,
  memoryWall,
  tv,
  soundSystem,
  sofa,

  /// Shown instead of every other action while the player is seated.
  stand,
  ticTacToe,
  scribble,
  numberGuess,
}

class NearbyAction {
  const NearbyAction(this.kind, {this.room, this.prop});
  final ActionKind kind;
  final RoomId? room;

  /// The furniture this action is about, if any (e.g. which sofa to sit on).
  final Prop? prop;

  @override
  bool operator ==(Object other) =>
      other is NearbyAction && other.kind == kind && other.room == room;
  @override
  int get hashCode => Object.hash(kind, room);
}

class PlayerLocation {
  const PlayerLocation({required this.room, this.action, this.atDoor});
  final RoomId? room;
  final NearbyAction? action;

  /// Bedroom whose door the player is standing at (for door notes).
  final RoomId? atDoor;
}

class PlayerLocationNotifier extends Notifier<PlayerLocation> {
  @override
  PlayerLocation build() => const PlayerLocation(room: RoomId.hallway);

  void update(PlayerLocation location) {
    if (location.room != state.room ||
        location.action != state.action ||
        location.atDoor != state.atDoor) {
      state = location;
    }
  }
}

final playerLocationProvider = NotifierProvider<PlayerLocationNotifier, PlayerLocation>(
  PlayerLocationNotifier.new,
);

// ---- Voice -----------------------------------------------------------------

enum VoiceStatus { idle, ringing, inBedroomCall, inSittingRoomCall, inPlayroomCall }

class VoiceState {
  const VoiceState(this.status, {this.micOn = false});
  final VoiceStatus status;
  final bool micOn;
  bool get inCall => status != VoiceStatus.idle && status != VoiceStatus.ringing;
}

class VoiceNotifier extends Notifier<VoiceState> {
  @override
  VoiceState build() => const VoiceState(VoiceStatus.idle);

  VoiceService get _voice => ref.read(voiceServiceProvider);

  /// Bedroom telephone: the mic stays off until the other person accepts.
  Future<void> ringBedroomTelephone(RoomId room) async {
    if (state.status != VoiceStatus.idle) return;
    state = const VoiceState(VoiceStatus.ringing);
    final accepted = await _voice.ringTelephone(room: room);
    if (state.status != VoiceStatus.ringing) return; // hung up meanwhile
    state = accepted
        ? const VoiceState(VoiceStatus.inBedroomCall, micOn: true)
        : const VoiceState(VoiceStatus.idle);
  }

  /// Sitting room: join with a button, keep walking while in the call.
  Future<void> joinSittingRoom() => _join(VoiceStatus.inSittingRoomCall, RoomId.sittingRoom);

  /// Playroom telephone: starts (or joins) the room's group call.
  Future<void> joinPlayroom() => _join(VoiceStatus.inPlayroomCall, RoomId.playRoom);

  Future<void> _join(VoiceStatus status, RoomId room) async {
    if (state.status != VoiceStatus.idle) return;
    await _voice.joinRoomCall(room);
    state = VoiceState(status, micOn: true);
  }

  void toggleMic() {
    if (!state.inCall) return;
    state = VoiceState(state.status, micOn: !state.micOn);
    _voice.setMic(enabled: state.micOn);
  }

  Future<void> leave() async {
    state = const VoiceState(VoiceStatus.idle);
    await _voice.leave();
  }
}

final voiceProvider = NotifierProvider<VoiceNotifier, VoiceState>(VoiceNotifier.new);
