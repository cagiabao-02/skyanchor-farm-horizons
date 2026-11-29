extends RefCounted
## Unit tests for P3 core logic (Bag <-> Storage transfer, Hybrid seed determinism, node_states).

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
	# 1. InventoryManager Bag <-> Storage transfer
	var inv_script: Script = load("res://src/autoload/inventory_manager.gd")
	var inv: Node = inv_script.new()
	inv.load_registries()
	inv.reset_bag()
	inv.reset_storage()

	inv.add_item(&"material_wood", 15)
	_assert_eq(inv.count_item(&"material_wood"), 15, "bag starts with 15 wood")

	var moved_to_storage: bool = inv.transfer_bag_to_storage(0)
	_assert_eq(moved_to_storage, true, "transfer bag -> storage succeeds")
	_assert_eq(inv.count_item(&"material_wood"), 0, "bag has 0 wood after transfer")
	_assert_eq(inv.storage_slots[0].get("item_id", ""), "material_wood", "storage slot 0 holds wood")
	_assert_eq(inv.storage_slots[0].get("count", 0), 15, "storage slot 0 holds count 15")

	var moved_back: bool = inv.transfer_storage_to_bag(0)
	_assert_eq(moved_back, true, "transfer storage -> bag succeeds")
	_assert_eq(inv.count_item(&"material_wood"), 15, "bag has 15 wood again")
	_assert_eq(inv.storage_slots[0].is_empty(), true, "storage slot 0 is empty again")

	# 2. Hybrid deterministic seed spawning
	var k1: ResourceNode.NodeKind = VisitingIsland.roll_kind_deterministic(999111, 3, IslandData.IslandArchetype.FOREST)
	var k2: ResourceNode.NodeKind = VisitingIsland.roll_kind_deterministic(999111, 3, IslandData.IslandArchetype.FOREST)
	_assert_eq(k1, k2, "same seed and marker index always roll the exact same resource kind")

	# 3. IslandInstance node_states persistence
	var inst: IslandInstance = IslandInstance.new()
	inst.instance_id = "day_002_forest_island"
	inst.data_id = &"forest_island"
	inst.seed = 999111
	inst.node_states["Marker_01"] = { "hp": 0, "depleted": true }
	inst.node_states["Marker_02"] = { "hp": 1, "depleted": false }

	var restored: IslandInstance = IslandInstance.from_dict(inst.to_dict())
	_assert_eq(restored.node_states["Marker_01"]["depleted"], true, "depleted tree remains depleted after serialize")
	_assert_eq(restored.node_states["Marker_02"]["hp"], 1, "damaged resource node keeps remaining hp")

	inv.free()
	return { "passed": _passed, "failed": _failed, "errors": _errors }
