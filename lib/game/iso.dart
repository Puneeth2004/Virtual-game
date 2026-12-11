import 'package:flame/components.dart';

/// Isometric 2:1 diamond grid helpers. See CLAUDE.md rule 1.
const double tileWidth = 64.0;
const double tileHeight = 32.0;

/// Centre of grid tile (gx, gy) in world (screen) space.
Vector2 gridToWorld(double gx, double gy) =>
    Vector2((gx - gy) * tileWidth / 2, (gx + gy) * tileHeight / 2);

/// Inverse of [gridToWorld], returning continuous grid coordinates.
Vector2 worldToGrid(Vector2 world) {
  final a = world.x / (tileWidth / 2);
  final b = world.y / (tileHeight / 2);
  return Vector2((a + b) / 2, (b - a) / 2);
}

/// Painter's algorithm depth for something standing at (gx, gy).
int depthPriority(double gx, double gy) => ((gx + gy) * 100).round();
