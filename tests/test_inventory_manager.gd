extends RefCounted
## Unit tests for InventoryManager (20 slots, stack 99, full-bag protection, consume/remove).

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
	var inv_script: Script = load("res://src/autoload/inventory_manager.gd")
	var inv: Node = inv_script.new()
	inv.load_registries()
	inv.reset_bag()

	var full_events: Array[StringName] = []
	inv.inventory_full.connect(func(id: StringName) -> void: full_events.append(id))

	# Stack up to 99 + spill to second slot
	var rem1: int = inv.add_item(&"crop_turnip", 120)
	_assert_eq(rem1, 0, "120 turnips fit across 2 slots")
	_assert_eq(inv.count_item(&"crop_turnip"), 120, "count_item returns 120")
	_assert_eq(inv.bag_slots[0]["count"], 99, "first slot capped at 99")
	_assert_eq(inv.bag_slots[1]["count"], 21, "second slot holds overflow 21")

	# Remove item cleanly
	var ok_rem: bool = inv.remove_item(&"crop_turnip", 25)
	_assert_eq(ok_rem, true, "remove_item succeeds when enough count")
	_assert_eq(inv.count_item(&"crop_turnip"), 95, "count after removing 25 is 95")

	# Fill all 20 slots with tools (max_stack = 1) to test full-bag protection
	inv.reset_bag()
	var tool_leftover: int = inv.add_item(&"tool_hoe", 22)
	_assert_eq(tool_leftover, 2, "20-slot bag keeps 20 tools and returns leftover 2 without losing them")
	_assert_eq(full_events.size(), 1, "inventory_full signal emitted once")
	_assert_eq(inv.can_add_item(&"crop_carrot", 1), false, "can_add_item returns false when bag is full")

	inv.free()
	return { "passed": _passed, "failed": _failed, "errors": _errors }
