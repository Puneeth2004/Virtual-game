import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../game/art/chibi_painter.dart';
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
      backgroundColor: const Color(0xFFF4E9D8),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Move into Frnds PG',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(color: const Color(0xFF6E4527), fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 280,
                  child: TextField(
                    controller: _name,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(color: Color(0xFF3E2723)),
                    decoration: const InputDecoration(
                      labelText: 'Display name',
                      labelStyle: TextStyle(color: Color(0xFF9A6B45)),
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
          color: const Color(0xFFFFF6E6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFFD9733F) : const Color(0xFFE6D3B8),
            width: 3,
          ),
        ),
        child: Column(
          children: [
            SizedBox(width: 70, height: 84, child: CustomPaint(painter: _ChibiPreview(preset))),
            const SizedBox(height: 4),
            Text(
              taken ? 'Taken' : preset.name,
              style: const TextStyle(color: Color(0xFF6E4527), fontWeight: FontWeight.w700),
            ),
            Text(
              preset.gender == Gender.female ? 'Female' : 'Male',
              style: const TextStyle(color: Color(0xFF9A6B45), fontSize: 11),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ChibiPreview extends CustomPainter {
  _ChibiPreview(this.preset);
  final CharacterPreset preset;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height - 4)
      ..scale(1.3);
    paintChibi(
      canvas,
      preset,
      front: true,
      right: true,
      walk: 0,
      moving: false,
      sitting: false,
      talking: false,
      t: 1,
    );
  }

  @override
  bool shouldRepaint(_ChibiPreview old) => old.preset != preset;
}
