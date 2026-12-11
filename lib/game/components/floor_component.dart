import 'dart:ui';

import 'package:flame/components.dart';

import '../iso.dart';
import '../pg_layout.dart';

Path diamondPath(Vector2 c) => Path()
  ..moveTo(c.x, c.y - tileHeight / 2)
  ..lineTo(c.x + tileWidth / 2, c.y)
  ..lineTo(c.x, c.y + tileHeight / 2)
  ..lineTo(c.x - tileWidth / 2, c.y)
  ..close();

const roomFloorColors = <RoomId, Color>{
  RoomId.bedroomA: Color(0xFFF2D7D9),
  RoomId.bedroomB: Color(0xFFD7E8F2),
  RoomId.bedroomC: Color(0xFFDDF2D7),
  RoomId.bedroomD: Color(0xFFF2EBD7),
  RoomId.hallway: Color(0xFFE4E0DA),
  RoomId.sittingRoom: Color(0xFFE8C9A0),
  RoomId.playRoom: Color(0xFFCFC6EA),
};

/// Hidden bedroom interiors are drawn as this flat shade.
const hiddenInteriorColor = Color(0xFF4A4458);

/// Draws every floor diamond in one pass, beneath everything else.
/// A bedroom's interior only shows once you're inside it.
class FloorComponent extends Component {
  FloorComponent(this.layout, {required this.isRevealed}) : super(priority: -1000000);
  final PgLayout layout;
  final bool Function(RoomId room) isRevealed;

  final _fill = Paint();
  final _edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = const Color(0x22000000);

  @override
  void render(Canvas canvas) {
    for (var y = 0; y < PgLayout.height; y++) {
      for (var x = 0; x < PgLayout.width; x++) {
        if (layout.tileAt(x, y) == TileType.wall) continue;
        final room = layout.roomAt(x, y);
        final hidden =
            room != null &&
            room.isBedroom &&
            layout.tileAt(x, y) == TileType.floor &&
            !isRevealed(room);
        _fill.color = hidden
            ? hiddenInteriorColor
            : roomFloorColors[room] ?? const Color(0xFFDDDDDD);
        final path = diamondPath(gridToWorld(x.toDouble(), y.toDouble()));
        canvas
          ..drawPath(path, _fill)
          ..drawPath(path, _edge);
      }
    }
  }
}
