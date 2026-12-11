import 'dart:ui';

enum Gender { female, male }

enum HairStyle { long, bun, bob, short, spiky, curly }

/// Ready-made characters. Each chosen preset is reserved for one player.
class CharacterPreset {
  const CharacterPreset({
    required this.id,
    required this.name,
    required this.gender,
    required this.outfit,
    required this.hair,
    required this.hairStyle,
    this.skin = const Color(0xFFE8B98F),
  });

  final String id;
  final String name;
  final Gender gender;
  final Color outfit;
  final Color hair;
  final HairStyle hairStyle;
  final Color skin;

  static const all = [
    CharacterPreset(
      id: 'f1',
      name: 'Kurti',
      gender: Gender.female,
      outfit: Color(0xFFE57373),
      hair: Color(0xFF3E2723),
      hairStyle: HairStyle.long,
    ),
    CharacterPreset(
      id: 'f2',
      name: 'Hoodie',
      gender: Gender.female,
      outfit: Color(0xFF9575CD),
      hair: Color(0xFF212121),
      hairStyle: HairStyle.bun,
      skin: Color(0xFFC68E6A),
    ),
    CharacterPreset(
      id: 'f3',
      name: 'Denim',
      gender: Gender.female,
      outfit: Color(0xFF4FC3F7),
      hair: Color(0xFF6D4C41),
      hairStyle: HairStyle.bob,
      skin: Color(0xFFF1CCA8),
    ),
    CharacterPreset(
      id: 'm1',
      name: 'Tee',
      gender: Gender.male,
      outfit: Color(0xFF81C784),
      hair: Color(0xFF212121),
      hairStyle: HairStyle.short,
    ),
    CharacterPreset(
      id: 'm2',
      name: 'Jersey',
      gender: Gender.male,
      outfit: Color(0xFFFFB74D),
      hair: Color(0xFF4E342E),
      hairStyle: HairStyle.spiky,
      skin: Color(0xFFB07A52),
    ),
    CharacterPreset(
      id: 'm3',
      name: 'Kurta',
      gender: Gender.male,
      outfit: Color(0xFFF5F5F5),
      hair: Color(0xFF1B1B1B),
      hairStyle: HairStyle.curly,
      skin: Color(0xFFD9A47C),
    ),
  ];

  static CharacterPreset byId(String id) => all.firstWhere((p) => p.id == id);
}
