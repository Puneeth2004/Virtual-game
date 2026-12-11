import 'dart:ui';

import '../pg_layout.dart';

/// Warm, lightly stylized palette (see the style reference).
abstract final class Palette {
  static const background = Color(0xFFF4E9D8);
  static const grass = Color(0xFF8DBF5A);
  static const grassDark = Color(0xFF6E9E43);
  static const dirt = Color(0xFF8A5A3B);
  static const stone = Color(0xFFC9C2B6);
  static const brick = Color(0xFFB5583E);
  static const wallCap = Color(0xFFF7EBD9);
  static const trim = Color(0xFF9A6B45);
  static const wood = Color(0xFF9C6B43);
  static const woodDark = Color(0xFF6E4527);
  static const woodLight = Color(0xFFC89262);
  static const roof = Color(0xFFC98B6B);
  static const ink = Color(0xFF3E2723);
  static const cream = Color(0xFFFFF6E6);

  static const floor = <RoomId, Color>{
    RoomId.bedroomA: Color(0xFFD8A570),
    RoomId.bedroomB: Color(0xFFCF9A68),
    RoomId.bedroomC: Color(0xFFD9AA78),
    RoomId.bedroomD: Color(0xFFD29F6C),
    RoomId.hallway: Color(0xFFE3BC8A),
    RoomId.sittingRoom: Color(0xFFCB8E5A),
    RoomId.playRoom: Color(0xFFD6A06A),
  };

  static const wallpaper = <RoomId, Color>{
    RoomId.bedroomA: Color(0xFFF3E1C6),
    RoomId.bedroomB: Color(0xFFE6EBD3),
    RoomId.bedroomC: Color(0xFFF6E7B8),
    RoomId.bedroomD: Color(0xFFE9DCEB),
    RoomId.hallway: Color(0xFFF5EBDD),
    RoomId.sittingRoom: Color(0xFFF2DFC0),
    RoomId.playRoom: Color(0xFFE2EEDC),
  };

  /// Quilt colours per bedroom.
  static const quilt = <RoomId, List<Color>>{
    RoomId.bedroomA: [Color(0xFFE98A6B), Color(0xFFF4C27A), Color(0xFF8FB8C9)],
    RoomId.bedroomB: [Color(0xFF7FB3A6), Color(0xFFF1D39B), Color(0xFFE7A08F)],
    RoomId.bedroomC: [Color(0xFF8AB6D6), Color(0xFFE8B07A), Color(0xFFB7D39B)],
    RoomId.bedroomD: [Color(0xFFC49BD0), Color(0xFFF2C88A), Color(0xFF86B9A8)],
  };
}
