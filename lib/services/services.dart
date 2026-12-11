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
  Future<void> ringDoorbell({required RoomId room, required String ownerId});
}

/// LiveKit: voice. The mic is only ever opened after explicit acceptance.
abstract class VoiceService {
  /// Rings the other person. Completes with true when they accept.
  Future<bool> ringTelephone({required RoomId room});
  Future<void> joinSittingRoomCall();
  Future<void> leave();
}

// ---------------------------------------------------------------------------
// Stubs
// ---------------------------------------------------------------------------

class StubAuthService implements AuthService {
  @override
  String get currentUserId => 'friend_1'; // owns Room 101
}

class StubRealtimeService implements RealtimeService {
  @override
  void broadcastPosition(double gx, double gy) {}
  @override
  void broadcastChat(String text) => debugPrint('[realtime] chat: $text');
}

class StubPushService implements PushService {
  /// Called to simulate the owner tapping "Open" in their notification.
  void Function(RoomId room)? simulateOwnerOpens;

  @override
  Future<void> ringDoorbell({required RoomId room, required String ownerId}) async {
    debugPrint('[push] doorbell -> $ownerId (${room.label})');
    await Future<void>.delayed(const Duration(seconds: 2));
    simulateOwnerOpens?.call(room);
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
  Future<void> joinSittingRoomCall() async => debugPrint('[voice] joined sitting room call');

  @override
  Future<void> leave() async => debugPrint('[voice] left call, mic off');
}
