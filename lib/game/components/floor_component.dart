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
  RoomId.bedroom101: Color(0xFFF2D7D9),
  RoomId.bedroom102: Color(0xFFD7E8F2),
  RoomId.bedroom103: Color(0xFFDDF2D7),
  RoomId.bedroom104: Color(0xFFF2EBD7),
  RoomId.corridor: Color(0xFFE4E0DA),
  RoomId.sittingRoom: Color(0xFFE8C9A0),
  RoomId.playRoom: Color(0xFFCFC6EA),
};

/// Draws every floor diamond in one pass, beneath everything else.
class FloorComponent extends Component {
  FloorComponent(this.layout) : super(priority: -1000000);
  final PgLayout layout;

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
        _fill.color = roomFloorColors[room] ?? const Color(0xFFDDDDDD);
        final path = diamondPath(gridToWorld(x.toDouble(), y.toDouble()));
        canvas
          ..drawPath(path, _fill)
          ..drawPath(path, _edge);
      }
    }
  }
}
