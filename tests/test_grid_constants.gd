extends RefCounted
## Unit tests for GridConstants coordinate conversions.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failed += 1
		_errors.append("%s: expected <%s>, got <%s>" % [label, str(expected), str(actual)])


func run() -> Dictionary:
	_assert_eq(GridConstants.TILE_SIZE, 16, "TILE_SIZE should be 16 for Sprout Lands")
	_assert_eq(GridConstants.world_to_cell(Vector2(0.0, 0.0)), Vector2i(0, 0), "origin maps to (0,0)")
	_assert_eq(GridConstants.world_to_cell(Vector2(15.9, 15.9)), Vector2i(0, 0), "inside first tile")
	_assert_eq(GridConstants.world_to_cell(Vector2(16.0, 32.0)), Vector2i(1, 2), "positive cell conversion")
	_assert_eq(GridConstants.world_to_cell(Vector2(-1.0, -17.0)), Vector2i(-1, -2), "negative cell conversion")
	_assert_eq(GridConstants.cell_to_world_center(Vector2i(2, 3)), Vector2(40.0, 56.0), "cell center conversion")
	_assert_eq(GridConstants.chebyshev_distance(Vector2i(1, 1), Vector2i(2, 2)), 1, "diagonal neighbor distance is 1")
	_assert_eq(GridConstants.chebyshev_distance(Vector2i(0, 0), Vector2i(2, 1)), 2, "two tiles away distance is 2")
	return { "passed": _passed, "failed": _failed, "errors": _errors }
