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

	# Drag-and-drop swap & stack merge across bag slots (including hotbar slots 0..8)
	inv.reset_bag()
	inv.bag_slots[0] = { "item_id": "material_wood", "count": 10 }
	inv.bag_slots[12] = { "item_id": "material_stone", "count": 5 }
	_assert_eq(inv.swap_or_merge_bag_slots(12, 0), true, "swap_or_merge swaps different items")
	_assert_eq(inv.bag_slots[0]["item_id"], "material_stone", "slot 0 now holds material_stone")
	_assert_eq(inv.bag_slots[12]["item_id"], "material_wood", "slot 12 now holds material_wood")

	inv.bag_slots[13] = { "item_id": "material_stone", "count": 4 }
	_assert_eq(inv.swap_or_merge_bag_slots(13, 0), true, "swap_or_merge merges identical stacks")
	_assert_eq(inv.bag_slots[0]["count"], 9, "merged stack count is 5 + 4 = 9")
	_assert_eq(inv.bag_slots[13].is_empty(), true, "source slot emptied after full merge")

	# Discard bag slot: deletes normal items, blocks protected tools & sky anchor
	var disc_ok: Dictionary = inv.discard_bag_slot(0)
	_assert_eq(bool(disc_ok.get("ok", false)), true, "discard_bag_slot removes normal material")
	_assert_eq(inv.bag_slots[0].is_empty(), true, "discarded slot is now empty")
	inv.bag_slots[1] = { "item_id": "tool_hoe", "count": 1 }
	var disc_tool: Dictionary = inv.discard_bag_slot(1)
	_assert_eq(bool(disc_tool.get("ok", false)), false, "discard_bag_slot blocks discarding tools")
	_assert_eq(inv.bag_slots[1]["item_id"], "tool_hoe", "protected tool remains in bag")

	# Independent per-chest storage
	inv.bag_slots[0] = { "item_id": "material_wood", "count": 7 }
	_assert_eq(inv.transfer_bag_to_storage(0, "home:5,5"), true, "transfer into custom chest home:5,5 succeeds")
	_assert_eq(inv.is_chest_empty("home:5,5"), false, "chest home:5,5 is no longer empty")
	_assert_eq(inv.is_chest_empty("home:6,5"), true, "separate chest home:6,5 remains empty")
	_assert_eq(inv.is_chest_empty(inv.DEFAULT_CHEST_ID), true, "default home chest remains independent")

	inv.free()
	return { "passed": _passed, "failed": _failed, "errors": _errors }
