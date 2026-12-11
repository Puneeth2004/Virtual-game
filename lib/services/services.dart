// Backend integration boundaries. Real implementations (Supabase, FCM,
// LiveKit) plug in behind these interfaces; for now everything is a stub so
// the app runs offline with no keys or config files.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../game/pg_layout.dart';

/// Supabase Auth: who am I?
abstract class AuthService {
  String get currentUserId;
}

/// Supabase Realtime Broadcast: avatar positions and chat bubbles.
abstract class RealtimeService {
  void broadcastPosition(double gx, double gy);
  void broadcastChat(String text);
}

/// FCM: phone notifications (doorbell, telephone ringing).
abstract class PushService {
  /// Sends "someone is at your door" to [ownerId]'s phone.
  Future<void> ringDoorbell({
    required RoomId room,
    required String ownerId,
    required String guestId,
  });
}

/// LiveKit: voice. The mic is only ever opened after explicit acceptance.
abstract class VoiceService {
  /// Rings the other person. Completes with true when they accept.
  Future<bool> ringTelephone({required RoomId room});

  /// Shared room call (sitting room, playroom). Joining is always opt-in.
  Future<void> joinRoomCall(RoomId room);
  Future<void> setMic({required bool enabled});
  Future<void> leave();
}

// ---------------------------------------------------------------------------
// Stubs
// ---------------------------------------------------------------------------

class StubAuthService implements AuthService {
  @override
  String get currentUserId => 'me';
}

class StubRealtimeService implements RealtimeService {
  @override
  void broadcastPosition(double gx, double gy) {}
  @override
  void broadcastChat(String text) => debugPrint('[realtime] chat: $text');
}

class StubPushService implements PushService {
  /// Called to simulate the owner tapping "Let in" from the notification.
  void Function(RoomId room, String guestId)? simulateOwnerLetsIn;

  @override
  Future<void> ringDoorbell({
    required RoomId room,
    required String ownerId,
    required String guestId,
  }) async {
    debugPrint('[push] doorbell -> $ownerId (${room.label})');
    await Future<void>.delayed(const Duration(seconds: 2));
    simulateOwnerLetsIn?.call(room, guestId);
  }
}

class StubVoiceService implements VoiceService {
  @override
  Future<bool> ringTelephone({required RoomId room}) async {
    debugPrint('[voice] ringing telephone in ${room.label}');
    await Future<void>.delayed(const Duration(seconds: 3));
    return true; // pretend the other person accepted
  }

  @override
  Future<void> joinRoomCall(RoomId room) async => debugPrint('[voice] joined ${room.label} call');

  @override
  Future<void> setMic({required bool enabled}) async =>
      debugPrint('[voice] mic ${enabled ? 'on' : 'off'}');

  @override
  Future<void> leave() async => debugPrint('[voice] left call, mic off');
}
