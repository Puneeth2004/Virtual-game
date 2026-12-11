import 'dart:ui';

enum Gender { female, male }

enum HairStyle { long, bun, bob, short, spiky, curly }

enum Accessory { none, glasses, beanie, headband }

/// Ready-made chibi characters with distinct outfits, hair and silhouettes.
/// Each chosen preset is reserved for one player.
class CharacterPreset {
  const CharacterPreset({
    required this.id,
    required this.name,
    required this.gender,
    required this.outfit,
    required this.bottom,
    required this.hair,
    required this.hairStyle,
    this.skin = const Color(0xFFF1C7A0),
    this.shoes = const Color(0xFF5D4037),
    this.accessory = Accessory.none,
  });

  final String id;
  final String name;
  final Gender gender;
  final Color outfit;
  final Color bottom;
  final Color hair;
  final HairStyle hairStyle;
  final Color skin;
  final Color shoes;
  final Accessory accessory;

  static const all = [
    CharacterPreset(
      id: 'f1',
      name: 'Kurti',
      gender: Gender.female,
      outfit: Color(0xFFE8735A),
      bottom: Color(0xFFF4E3C1),
      hair: Color(0xFF3B2416),
      hairStyle: HairStyle.long,
      accessory: Accessory.headband,
    ),
    CharacterPreset(
      id: 'f2',
      name: 'Hoodie',
      gender: Gender.female,
      outfit: Color(0xFF8E7CC3),
      bottom: Color(0xFF3F4E6B),
      hair: Color(0xFF1F1A17),
      hairStyle: HairStyle.bun,
      skin: Color(0xFFD9A47C),
    ),
    CharacterPreset(
      id: 'f3',
      name: 'Denim',
      gender: Gender.female,
      outfit: Color(0xFF5DA9E9),
      bottom: Color(0xFFE5A93B),
      hair: Color(0xFF7A4A2A),
      hairStyle: HairStyle.bob,
      skin: Color(0xFFF6D3B3),
      accessory: Accessory.glasses,
    ),
    CharacterPreset(
      id: 'm1',
      name: 'Tee',
      gender: Gender.male,
      outfit: Color(0xFF6AAE4F),
      bottom: Color(0xFF41566E),
      hair: Color(0xFF1F1A17),
      hairStyle: HairStyle.short,
      accessory: Accessory.glasses,
    ),
    CharacterPreset(
      id: 'm2',
      name: 'Beanie',
      gender: Gender.male,
      outfit: Color(0xFFF2C14E),
      bottom: Color(0xFF5B4A3F),
      hair: Color(0xFF4A2F1E),
      hairStyle: HairStyle.spiky,
      skin: Color(0xFFC68E6A),
      accessory: Accessory.beanie,
    ),
    CharacterPreset(
      id: 'm3',
      name: 'Kurta',
      gender: Gender.male,
      outfit: Color(0xFFF7F1E5),
      bottom: Color(0xFF8A6A4F),
      hair: Color(0xFF141414),
      hairStyle: HairStyle.curly,
      skin: Color(0xFFB57B56),
      shoes: Color(0xFF8D5A3B),
    ),
  ];

  static CharacterPreset byId(String id) => all.firstWhere((p) => p.id == id);
}
