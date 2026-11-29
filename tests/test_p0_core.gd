extends RefCounted
## Unit tests for P0 core logic (TileTargeter range clamping & direct targeting).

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
	var player_cell: Vector2i = Vector2i(5, 5)

	var same: Dictionary = TileTargeter.compute_target_cell(player_cell, Vector2i(5, 5))
	_assert_eq(same["cell"], Vector2i(5, 5), "same cell targets player cell")
	_assert_eq(same["in_direct_range"], true, "same cell is in direct range")

	var diag: Dictionary = TileTargeter.compute_target_cell(player_cell, Vector2i(6, 4))
	_assert_eq(diag["cell"], Vector2i(6, 4), "diagonal neighbor targets exact cell")
	_assert_eq(diag["in_direct_range"], true, "diagonal neighbor is in direct range")

	var far_east: Dictionary = TileTargeter.compute_target_cell(player_cell, Vector2i(12, 5))
	_assert_eq(far_east["cell"], Vector2i(6, 5), "far east mouse clamps to adjacent east cell")
	_assert_eq(far_east["in_direct_range"], false, "far east mouse is not in direct range")

	var far_nw: Dictionary = TileTargeter.compute_target_cell(player_cell, Vector2i(1, 0))
	_assert_eq(far_nw["cell"], Vector2i(4, 4), "far NW mouse clamps to NW neighbor")
	_assert_eq(far_nw["in_direct_range"], false, "far NW mouse is not in direct range")

	return { "passed": _passed, "failed": _failed, "errors": _errors }
