extends RefCounted
## Unit tests for P6.3 Collection & Discovery Log (Items, Recipes, Sky Islands, Save/Load round-trip).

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
	var time_script: Script = load("res://src/autoload/time_manager.gd")
	var inv_script: Script = load("res://src/autoload/inventory_manager.gd")
	var isl_script: Script = load("res://src/autoload/island_manager.gd")
	var gm_script: Script = load("res://src/autoload/game_manager.gd")

	var tm: Node = time_script.new()
	var inv: Node = inv_script.new()
	var im: Node = isl_script.new()
	var gm: Node = gm_script.new()

	inv.load_registries()
	inv.reset_bag()
	inv.reset_storage()
	inv.reset_collection()
	im.load_island_registry()
	im.reset_world(20261201)

	# 1. Registry helpers return all items, recipes, and all 6 visiting islands
	_assert_eq(inv.get_all_registered_items().size() >= 25, true, "get_all_registered_items populated")
	_assert_eq(inv.get_all_registered_recipes().size() >= 16, true, "get_all_registered_recipes populated")
	_assert_eq(im.get_all_visiting_island_data().size(), 9, "get_all_visiting_island_data returns all 9 sky islands")

	# 2. Collecting items records cumulative count in discovered_items
	inv.add_item(&"crop_turnip", 3)
	inv.add_item(&"crop_turnip", 2)
	inv.add_item(&"ore_gold", 4)
	_assert_eq(int(inv.discovered_items.get(&"crop_turnip", 0)), 5, "discovered_items accumulates crop_turnip count (5)")
	_assert_eq(int(inv.discovered_items.get(&"ore_gold", 0)), 4, "discovered_items records ore_gold count (4)")
	_assert_eq(inv.discovered_items.has(&"crop_starfruit"), false, "uncollected item is not in discovered_items")

	# 3. Crafting a recipe records crafted_recipes AND output item in discovered_items
	inv.add_item(&"forage_mushroom", 2)
	inv.add_item(&"material_wood", 1)
	var cook_res: Dictionary = inv.craft_recipe(&"cook_roasted_mushroom", 1)
	_assert_eq(bool(cook_res.get("ok", false)), true, "cook_roasted_mushroom succeeds")
	_assert_eq(int(inv.crafted_recipes.get(&"cook_roasted_mushroom", 0)), 1, "crafted_recipes records 1 craft")
	_assert_eq(int(inv.discovered_items.get(&"food_roasted_mushroom", 0)), 1, "crafted output item recorded in discovered_items")

	# 4. Discovering a visiting island permanently records its data_id in discovered_island_ids
	var inst: IslandInstance = im.try_spawn_daily_island(1)
	_assert_eq(inst != null, true, "day 1 island spawned")
	_assert_eq(im.discovered_island_ids.is_empty(), true, "island not yet in discovered_island_ids before visiting")
	im.mark_island_discovered(inst.instance_id)
	_assert_eq(im.discovered_island_ids.has(inst.data_id), true, "island data_id recorded in discovered_island_ids")

	# Even if the temporary island later departs, discovered_island_ids preserves the discovery!
	im.active_instances.erase(inst.instance_id)
	_assert_eq(im.discovered_island_ids.has(inst.data_id), true, "discovered_island_ids persists after temporary island departs")

	# 5. SaveManager snapshot & restore preserves all collection data
	var snap: Dictionary = SaveManager.build_snapshot_from_managers(tm, inv, im, gm)
	var tm2: Node = time_script.new()
	var inv2: Node = inv_script.new()
	var im2: Node = isl_script.new()
	var gm2: Node = gm_script.new()
	inv2.load_registries()
	im2.load_island_registry()

	var applied: bool = SaveManager.apply_snapshot_to_managers(snap, tm2, inv2, im2, gm2)
	_assert_eq(applied, true, "snapshot with collection data applies cleanly")
	_assert_eq(int(inv2.discovered_items.get(&"crop_turnip", 0)), 5, "restored discovered_items crop_turnip == 5")
	_assert_eq(int(inv2.crafted_recipes.get(&"cook_roasted_mushroom", 0)), 1, "restored crafted_recipes cook_roasted_mushroom == 1")
	_assert_eq(im2.discovered_island_ids.has(inst.data_id), true, "restored discovered_island_ids contains discovered island")

	# 6. Reset clears collection cleanly for New Game
	inv2.reset_collection()
	im2.reset_world()
	_assert_eq(inv2.discovered_items.is_empty(), true, "reset_collection clears discovered_items")
	_assert_eq(inv2.crafted_recipes.is_empty(), true, "reset_collection clears crafted_recipes")
	_assert_eq(im2.discovered_island_ids.is_empty(), true, "reset_world clears discovered_island_ids")

	for n in [tm, inv, im, gm, tm2, inv2, im2, gm2]:
		n.free()

	return {
		"passed": _passed,
		"failed": _failed,
		"errors": _errors,
	}
