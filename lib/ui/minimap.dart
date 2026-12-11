import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../game/art/palette.dart';
import '../game/pg_layout.dart';

/// Small top-down map of the whole building with the player's dot.
class Minimap extends StatelessWidget {
  const Minimap({super.key, required this.layout, required this.player, this.cell = 6, this.onTap});
  final PgLayout layout;
  final ValueListenable<Offset> player;
  final double cell;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap, child: _map());

  Widget _map() => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: Container(
      color: const Color(0xCC6E4527),
      padding: const EdgeInsets.all(4),
      child: ValueListenableBuilder<Offset>(
        valueListenable: player,
        builder: (_, p, _) => CustomPaint(
          size: Size(PgLayout.width * cell, PgLayout.height * cell),
          painter: _MinimapPainter(layout, p, cell),
        ),
      ),
    ),
  );
}

class _MinimapPainter extends CustomPainter {
  _MinimapPainter(this.layout, this.player, this.cell);
  final PgLayout layout;
  final Offset player;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var y = 0; y < PgLayout.height; y++) {
      for (var x = 0; x < PgLayout.width; x++) {
        final t = layout.tileAt(x, y);
        if (t == TileType.wall) continue;
        paint.color = t == TileType.door
            ? const Color(0xFF8D6E63)
            : Palette.floor[layout.roomAt(x, y)] ?? Colors.grey;
        canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
      }
    }
    canvas.drawCircle(
      Offset((player.dx + 0.5) * cell, (player.dy + 0.5) * cell),
      cell * 0.7,
      Paint()..color = const Color(0xFFE53935),
    );
  }

  @override
  bool shouldRepaint(_MinimapPainter old) => old.player != player;
}
