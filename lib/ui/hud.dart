import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../game/friends_pg_game.dart';
import '../game/pg_layout.dart';
import '../state/providers.dart';
import 'joystick.dart';
import 'minimap.dart';

/// Landscape HUD over the game: joystick (left), context action button
/// (right), quick chat (bottom), minimap (top right) and voice controls.
/// Visibility is driven by Riverpod state.
class Hud extends ConsumerWidget {
  const Hud({super.key, required this.game});
  final FriendsPgGame game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(playerLocationProvider);
    final voice = ref.watch(voiceProvider);
    final room = location.room;

    return SafeArea(
      child: Stack(
        children: [
          Positioned(
            left: 12,
            top: 12,
            child: Chip(avatar: const Icon(Icons.place, size: 18), label: Text(room?.label ?? '')),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: Minimap(layout: ref.read(layoutProvider), player: game.playerGrid),
          ),
          Positioned(
            top: 12,
            left: 0,
            right: 0,
            child: Center(
              child: _VoiceBar(room: room, voice: voice),
            ),
          ),
          Positioned(left: 20, bottom: 20, child: Joystick(onChanged: (v) => game.joystick = v)),
          Positioned(right: 24, bottom: 28, child: _ActionButton(action: location.action)),
          Positioned(left: 180, right: 200, bottom: 12, child: _QuickChatBar(onSend: game.say)),
        ],
      ),
    );
  }
}

/// Join voice in the sitting room; mic and leave controls during any call.
class _VoiceBar extends ConsumerWidget {
  const _VoiceBar({required this.room, required this.voice});
  final RoomId? room;
  final VoiceState voice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.read(voiceProvider.notifier);
    if (voice.status == VoiceStatus.ringing) {
      return FilledButton.icon(
        onPressed: n.leave,
        icon: const Icon(Icons.ring_volume),
        label: const Text('Ringing… mic stays off until they accept · Cancel'),
      );
    }
    if (voice.inCall) {
      final where = switch (voice.status) {
        VoiceStatus.inBedroomCall => 'Room call',
        VoiceStatus.inSittingRoomCall => 'Sitting room voice',
        _ => 'Playroom call',
      };
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Chip(label: Text(where)),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: n.toggleMic,
            icon: Icon(voice.micOn ? Icons.mic : Icons.mic_off),
            tooltip: voice.micOn ? 'Mute' : 'Unmute',
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade400),
            onPressed: n.leave,
            icon: const Icon(Icons.call_end),
            label: const Text('Leave call'),
          ),
        ],
      );
    }
    if (room == RoomId.sittingRoom) {
      return FilledButton.icon(
        onPressed: n.joinSittingRoom,
        icon: const Icon(Icons.record_voice_over),
        label: const Text('Join voice'),
      );
    }
    return const SizedBox.shrink();
  }
}

/// The one big button on the right; its job depends on what you're near.
class _ActionButton extends ConsumerWidget {
  const _ActionButton({required this.action});
  final NearbyAction? action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = action;
    if (a == null) return const SizedBox(width: 150);
    final (icon, label) = _describe(a);
    return SizedBox(
      width: 170,
      height: 64,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        ),
        onPressed: () => _run(context, ref, a),
        icon: Icon(icon),
        label: Text(label, textAlign: TextAlign.center),
      ),
    );
  }

  (IconData, String) _describe(NearbyAction a) => switch (a.kind) {
    ActionKind.claimRoom => (Icons.key, 'Claim ${a.room!.label}'),
    ActionKind.ringDoorbell => (Icons.notifications_active, 'Ring doorbell'),
    ActionKind.telephone => (
      Icons.phone,
      a.room == RoomId.playRoom ? 'Start group call' : 'Telephone',
    ),
    ActionKind.memoryWall => (Icons.photo_library, 'Memory wall'),
    ActionKind.tv => (Icons.tv, 'TV'),
    ActionKind.soundSystem => (Icons.speaker, 'Sound system'),
    ActionKind.sofa => (Icons.weekend, 'Sit'),
    ActionKind.ticTacToe => (Icons.grid_3x3, 'Tic-tac-toe'),
    ActionKind.scribble => (Icons.brush, 'Scribble'),
    ActionKind.numberGuess => (Icons.pin, 'Number Guessing'),
  };

  void _run(BuildContext context, WidgetRef ref, NearbyAction a) {
    void toast(String text) =>
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));
    final voice = ref.read(voiceProvider.notifier);
    switch (a.kind) {
      case ActionKind.claimRoom:
        final ok = ref.read(residentsProvider.notifier).claim(a.room!, ref.read(meProvider));
        toast(
          ok
              ? '${a.room!.label} is yours. You can share the invite link next.'
              : 'Someone claimed it first.',
        );
      case ActionKind.ringDoorbell:
        final owner = ref.read(residentsProvider)[a.room!]!;
        final me = ref.read(meProvider);
        ref
            .read(pushServiceProvider)
            .ringDoorbell(room: a.room!, ownerId: owner.userId, guestId: me.userId);
        toast('Ding dong! ${owner.displayName} was notified.');
      case ActionKind.telephone:
        if (a.room == RoomId.playRoom) {
          voice.joinPlayroom();
        } else {
          voice.ringBedroomTelephone(a.room!);
        }
      case ActionKind.sofa:
        toast('You sit down.');
      case ActionKind.memoryWall:
      case ActionKind.tv:
      case ActionKind.soundSystem:
      case ActionKind.ticTacToe:
      case ActionKind.scribble:
      case ActionKind.numberGuess:
        toast('${_describe(a).$2} is coming in a later phase.');
    }
  }
}

/// Always-visible chat bar. Sends a speech bubble for 5 seconds.
class _QuickChatBar extends StatefulWidget {
  const _QuickChatBar({required this.onSend});
  final void Function(String) onSend;

  @override
  State<_QuickChatBar> createState() => _QuickChatBarState();
}

class _QuickChatBarState extends State<_QuickChatBar> {
  final _controller = TextEditingController();

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSend(text);
    _controller.clear();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(24),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: const InputDecoration(
                hintText: 'Say something…',
                border: InputBorder.none,
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          IconButton(icon: const Icon(Icons.send), onPressed: _send),
        ],
      ),
    ),
  );
}
