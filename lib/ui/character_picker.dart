import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../game/characters.dart';
import '../state/providers.dart';

/// Pick a display name and one of the ready-made characters.
/// Presets already taken by other residents are unavailable.
class CharacterPicker extends ConsumerStatefulWidget {
  const CharacterPicker({super.key});

  @override
  ConsumerState<CharacterPicker> createState() => _CharacterPickerState();
}

class _CharacterPickerState extends ConsumerState<CharacterPicker> {
  final _name = TextEditingController();
  CharacterPreset? _picked;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final taken = ref.watch(residentsProvider).values.map((r) => r.preset.id).toSet();
    final ready = _picked != null && _name.text.trim().isNotEmpty;
    return Scaffold(
      backgroundColor: const Color(0xFF2B2D42),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Move into Frnds PG',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 280,
                  child: TextField(
                    controller: _name,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Display name',
                      labelStyle: TextStyle(color: Colors.white70),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final p in CharacterPreset.all)
                      _PresetCard(
                        preset: p,
                        selected: _picked == p,
                        taken: taken.contains(p.id),
                        onTap: () => setState(() => _picked = p),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: ready
                      ? () => ref
                            .read(meProvider.notifier)
                            .choose(displayName: _name.text.trim(), preset: _picked!)
                      : null,
                  child: const Text('Arrive at the PG'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.preset,
    required this.selected,
    required this.taken,
    required this.onTap,
  });
  final CharacterPreset preset;
  final bool selected;
  final bool taken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: taken ? 0.35 : 1,
    child: InkWell(
      onTap: taken ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 96,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? Colors.amber : Colors.transparent, width: 3),
        ),
        child: Column(
          children: [
            CircleAvatar(radius: 14, backgroundColor: preset.hair),
            Container(
              width: 26,
              height: 30,
              margin: const EdgeInsets.only(top: 2),
              color: preset.outfit,
            ),
            const SizedBox(height: 6),
            Text(taken ? 'Taken' : preset.name, style: const TextStyle(color: Colors.white)),
            Text(
              preset.gender == Gender.female ? 'Female' : 'Male',
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ],
        ),
      ),
    ),
  );
}
