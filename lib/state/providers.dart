import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/pg_layout.dart';
import '../services/services.dart';

// ---- Services --------------------------------------------------------------

final authServiceProvider = Provider<AuthService>((ref) => StubAuthService());
final realtimeServiceProvider = Provider<RealtimeService>((ref) => StubRealtimeService());
final pushServiceProvider = Provider<PushService>((ref) {
  final push = StubPushService();
  push.simulateOwnerOpens = (room) => ref.read(doorsProvider.notifier).open(room);
  return push;
});
final voiceServiceProvider = Provider<VoiceService>((ref) => StubVoiceService());

final layoutProvider = Provider<PgLayout>((ref) => PgLayout());

// ---- Doors -----------------------------------------------------------------

/// Which bedroom doors are currently open. All locked by default; doors
/// auto-shut a few seconds after opening.
class DoorsNotifier extends Notifier<Set<RoomId>> {
  static const autoShut = Duration(seconds: 4);
  final _timers = <RoomId, Timer>{};

  @override
  Set<RoomId> build() {
    ref.onDispose(() {
      for (final t in _timers.values) {
        t.cancel();
      }
    });
    return const {};
  }

  void open(RoomId room) {
    state = {...state, room};
    _timers[room]?.cancel();
    _timers[room] = Timer(autoShut, () => close(room));
  }

  void close(RoomId room) {
    _timers.remove(room)?.cancel();
    state = {...state}..remove(room);
  }
}

final doorsProvider = NotifierProvider<DoorsNotifier, Set<RoomId>>(DoorsNotifier.new);

// ---- Where the local player is --------------------------------------------

class PlayerLocation {
  const PlayerLocation({required this.room, this.doorbellFor});
  final RoomId? room;

  /// Set when standing outside a locked bedroom door you don't own.
  final RoomId? doorbellFor;
}

class PlayerLocationNotifier extends Notifier<PlayerLocation> {
  @override
  PlayerLocation build() => const PlayerLocation(room: RoomId.corridor);

  void update(PlayerLocation location) {
    if (location.room != state.room || location.doorbellFor != state.doorbellFor) {
      state = location;
    }
  }
}

final playerLocationProvider = NotifierProvider<PlayerLocationNotifier, PlayerLocation>(
  PlayerLocationNotifier.new,
);

// ---- Voice -----------------------------------------------------------------

enum VoiceStatus { idle, ringing, inTelephoneCall, inSittingRoomCall }

class VoiceNotifier extends Notifier<VoiceStatus> {
  @override
  VoiceStatus build() => VoiceStatus.idle;

  VoiceService get _voice => ref.read(voiceServiceProvider);

  /// Mic stays off until the other side accepts.
  Future<void> ringTelephone(RoomId room) async {
    if (state != VoiceStatus.idle) return;
    state = VoiceStatus.ringing;
    final accepted = await _voice.ringTelephone(room: room);
    if (state != VoiceStatus.ringing) return; // hung up meanwhile
    state = accepted ? VoiceStatus.inTelephoneCall : VoiceStatus.idle;
  }

  Future<void> joinSittingRoomCall() async {
    if (state != VoiceStatus.idle) return;
    await _voice.joinSittingRoomCall();
    state = VoiceStatus.inSittingRoomCall;
  }

  Future<void> hangUp() async {
    state = VoiceStatus.idle;
    await _voice.leave();
  }
}

final voiceProvider = NotifierProvider<VoiceNotifier, VoiceStatus>(VoiceNotifier.new);
