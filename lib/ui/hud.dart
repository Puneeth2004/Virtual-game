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
            child: Chip(
              backgroundColor: const Color(0xFFFFF6E6),
              side: const BorderSide(color: Color(0xFFC89262), width: 1.5),
              avatar: const Icon(Icons.place, size: 18, color: Color(0xFF6E4527)),
              label: Text(
                room?.label ?? '',
                style: const TextStyle(color: Color(0xFF6E4527), fontWeight: FontWeight.w700),
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Minimap(
                  layout: ref.read(layoutProvider),
                  player: game.playerGrid,
                  onTap: game.toggleOverview,
                ),
                const SizedBox(height: 4),
                ValueListenableBuilder<bool>(
                  valueListenable: game.overview,
                  builder: (_, on, _) => Text(
                    on ? 'Tap map to return' : 'Tap map for full view',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF6E4527),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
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
          Positioned(
            right: 24,
            bottom: 28,
            child: _ActionButton(action: location.action, game: game),
          ),
          if (location.atDoor case final door?)
            Positioned(right: 24, bottom: 104, child: _NotesButton(room: door)),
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
  const _ActionButton({required this.action, required this.game});
  final NearbyAction? action;
  final FriendsPgGame game;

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
    ActionKind.stand => (Icons.accessibility_new, 'Stand up'),
    ActionKind.ticTacToe => (Icons.grid_3x3, 'Tic-tac-toe'),
    ActionKind.scribble => (Icons.brush, 'Scribble'),
    ActionKind.numberGuess => (Icons.pin, 'Number Guessing'),
  };

  void _run(BuildContext context, WidgetRef ref, NearbyAction a) {
    void toast(String text) => ScaffoldMessenger.of(context).showSnackBar(_toast(context, text));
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
        game.world.sitNear(a.prop!);
      case ActionKind.stand:
        game.world.standUp();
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

/// Opens the notes stuck on the door you're standing at.
class _NotesButton extends ConsumerWidget {
  const _NotesButton({required this.room});
  final RoomId room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(doorNotesProvider.select((m) => m[room]?.length ?? 0));
    return FilledButton.tonalIcon(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFFFF176),
        foregroundColor: const Color(0xFF6E4527),
      ),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: const Color(0xFFFFF6E6),
        builder: (_) => _DoorNotesSheet(room: room),
      ),
      icon: const Icon(Icons.sticky_note_2),
      label: Text(count == 0 ? 'Leave a note' : 'Door notes ($count)'),
    );
  }
}

class _DoorNotesSheet extends ConsumerStatefulWidget {
  const _DoorNotesSheet({required this.room});
  final RoomId room;

  @override
  ConsumerState<_DoorNotesSheet> createState() => _DoorNotesSheetState();
}

class _DoorNotesSheetState extends ConsumerState<_DoorNotesSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final notes = ref.watch(doorNotesProvider)[room] ?? const [];
    final me = ref.watch(meProvider);
    final myRoom = ref.watch(myRoomProvider);
    final n = ref.read(doorNotesProvider.notifier);
    final owner = ref.watch(residentsProvider)[room]?.displayName ?? 'Vacant';
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('${room.label} · $owner', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              if (myRoom == room && notes.isNotEmpty)
                TextButton(onPressed: () => n.clear(room), child: const Text('Clear door')),
            ],
          ),
          const SizedBox(height: 8),
          if (notes.isEmpty) const Text('No notes yet.'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final note in notes)
                Container(
                  width: 180,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF176),
                    boxShadow: const [
                      BoxShadow(color: Color(0x33000000), blurRadius: 3, offset: Offset(1, 2)),
                    ],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(note.text),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (n.canRemove(room, note, me.userId, myRoom))
                            InkWell(
                              onTap: () => n.remove(room, note.id),
                              child: const Icon(Icons.close, size: 16),
                            ),
                          const Spacer(),
                          Text(
                            '— ${note.authorName}',
                            style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  maxLength: DoorNotesNotifier.maxLength,
                  decoration: const InputDecoration(hintText: 'Write a short note…'),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  n.add(room, me, _text.text);
                  _text.clear();
                },
                child: const Text('Stick it'),
              ),
            ],
          ),
        ],
      ),
    );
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

/// Small floating toast near the top, so it never covers the joystick,
/// the action button or the chat bar.
SnackBar _toast(BuildContext context, String text) {
  final size = MediaQuery.sizeOf(context);
  return SnackBar(
    content: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: Color(0xFF3E2723)),
    ),
    duration: const Duration(seconds: 2),
    behavior: SnackBarBehavior.floating,
    backgroundColor: const Color(0xFFFFF6E6),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0xFFC89262), width: 1.5),
    ),
    margin: EdgeInsets.only(
      bottom: size.height - 120,
      left: size.width * 0.25,
      right: size.width * 0.25,
    ),
  );
}
