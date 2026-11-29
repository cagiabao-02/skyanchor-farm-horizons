class_name GridConstants
extends RefCounted
## Central grid and pixel-scale constants for Skyanchor Farm: Horizons!.
## Derived from Sprout Lands 16x16 pixel art tileset.

const TILE_SIZE: int = 16
const HALF_TILE_SIZE: int = 8
const INTERACTION_RANGE_TILES: int = 1


static func world_to_cell(world_pos: Vector2) -> Vector2i:
	return Vector2i(
		int(floor(world_pos.x / float(TILE_SIZE))),
		int(floor(world_pos.y / float(TILE_SIZE)))
	)


static func cell_to_world_center(cell: Vector2i) -> Vector2:
	return Vector2(
		float(cell.x * TILE_SIZE + HALF_TILE_SIZE),
		float(cell.y * TILE_SIZE + HALF_TILE_SIZE)
	)


static func chebyshev_distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
