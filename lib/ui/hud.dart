import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/friends_pg_game.dart';
import '../game/pg_layout.dart';
import '../state/providers.dart';

/// Flutter overlay on top of the game: quick chat, doorbell, telephone and
/// sitting-room call controls. Visibility is driven by Riverpod state.
class Hud extends ConsumerWidget {
  const Hud({super.key, required this.game});
  final FriendsPgGame game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(playerLocationProvider);
    final voice = ref.watch(voiceProvider);
    final room = location.room;

    final actions = <Widget>[
      if (location.doorbellFor case final bellRoom?)
        _ActionChip(
          icon: Icons.notifications_active,
          label: 'Ring doorbell · ${bellRoom.label}',
          onTap: () {
            ref.read(pushServiceProvider).ringDoorbell(room: bellRoom, ownerId: bellRoom.ownerId!);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Ding dong! ${bellRoom.label}\'s owner was notified.')),
            );
          },
        ),
      // Telephone button only exists while you're physically inside a bedroom.
      if (room != null && room.isBedroom && voice == VoiceStatus.idle)
        _ActionChip(
          icon: Icons.phone,
          label: 'Telephone',
          onTap: () => ref.read(voiceProvider.notifier).ringTelephone(room),
        ),
      if (voice == VoiceStatus.ringing)
        _ActionChip(
          icon: Icons.ring_volume,
          label: 'Ringing… (mic off until they accept)',
          onTap: () => ref.read(voiceProvider.notifier).hangUp(),
        ),
      if (room == RoomId.sittingRoom && voice == VoiceStatus.idle)
        _ActionChip(
          icon: Icons.local_fire_department,
          label: 'Join call',
          onTap: () => ref.read(voiceProvider.notifier).joinSittingRoomCall(),
        ),
      if (voice == VoiceStatus.inTelephoneCall || voice == VoiceStatus.inSittingRoomCall)
        _ActionChip(
          icon: Icons.call_end,
          label: voice == VoiceStatus.inTelephoneCall
              ? 'On the phone · Hang up'
              : 'In campfire call · Leave',
          color: Colors.red.shade400,
          onTap: () => ref.read(voiceProvider.notifier).hangUp(),
        ),
    ];

    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Chip(
                avatar: const Icon(Icons.place, size: 18),
                label: Text(room?.label ?? ''),
              ),
            ),
          ),
          const Spacer(),
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: actions),
          const SizedBox(height: 8),
          _QuickChatBar(onSend: game.say),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.icon, required this.label, required this.onTap, this.color});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    style: color == null ? null : FilledButton.styleFrom(backgroundColor: color),
    onPressed: onTap,
    icon: Icon(icon),
    label: Text(label),
  );
}

/// Always-visible chat bar (Layer 1). Sends a speech bubble for 5 seconds.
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
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
