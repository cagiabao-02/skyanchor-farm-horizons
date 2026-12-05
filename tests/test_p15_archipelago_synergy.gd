extends RefCounted
## Unit tests for Phase P15 — Archipelago Wind-Conduit Synergy:
## - All 4 special islands (Crystal, Frost Spire, Sakura Sanctuary, Ancient Ruins) are anchorable & conduit-capable
## - Reject linking non-anchored islands, Home Island, or regular islands
## - Linking/unlinking anchored special islands activates exact ecological buffs:
##   * Crystal Sanctuary -> 2x Artisan machine speed
##   * Frost Spire -> Unlocks Cold Food recipes (Cloud Snow Cream & Frost Cheese)
##   * Sakura Sanctuary -> 35% bonus harvest pollination chance
##   * Ancient Ruins -> 30% bonus mining rare ore/relic chance
## - SaveManager JSON v1 round-trip of conduit_linked_islands
## - New cold food items, recipes, and Sprout Lands pixel-art sprites exist & register cleanly

var passed: int = 0
var failed: int = 0
var errors: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		errors.append(msg)


func _make_test_instance(ism: Node, inst_id: String, data_id: StringName, anchored: bool) -> IslandInstance:
	var inst: IslandInstance = IslandInstance.new()
	inst.instance_id = inst_id
	inst.data_id = data_id
	inst.seed = 1515
	inst.spawn_day = 1
	inst.discovered = true
	inst.state = IslandInstance.IslandState.ANCHORED if anchored else IslandInstance.IslandState.ACCESSIBLE
	ism.active_instances[inst_id] = inst
	return inst


func run() -> Dictionary:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return { "passed": passed, "failed": failed, "errors": errors }
	var root: Window = tree.root
	var ism: Node = root.get_node_or_null("IslandManager")
	var inv: Node = root.get_node_or_null("InventoryManager")
	var tm: Node = root.get_node_or_null("TimeManager")
	var gm: Node = root.get_node_or_null("GameManager")
	var save_script: Script = load("res://src/autoload/save_manager.gd") as Script

	_assert(ism != null and inv != null and tm != null, "Core autoloads should be present")
	if ism == null or inv == null or tm == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	ism.call("reset_world", 151515)
	inv.call("reset_bag")

	# 1. All 4 special islands must be anchorable and support Wind-Conduit synergy
	var special_ids: Array[StringName] = [
		&"special_anchorable_island",
		&"frost_spire_island",
		&"sakura_sanctuary_island",
		&"ancient_ruins_island",
	]
	for sid in special_ids:
		var d: IslandData = ism.call("get_island_data", sid) as IslandData
		_assert(d != null and d.can_anchor, "Special island %s should be anchorable" % String(sid))
		_assert(bool(ism.call("supports_conduit_synergy", sid)), "Special island %s should support Wind-Conduit synergy" % String(sid))

	# Baseline multipliers with no conduits linked
	_assert(is_equal_approx(float(ism.call("get_artisan_speed_multiplier")), 1.0), "Baseline artisan speed should be 1.0")
	_assert(not bool(ism.call("is_cold_recipes_unlocked")), "Cold recipes should start locked")
	_assert(is_equal_approx(float(ism.call("get_sakura_bonus_harvest_chance")), 0.0), "Baseline sakura bonus should be 0.0")
	_assert(is_equal_approx(float(ism.call("get_ruins_mining_bonus_chance")), 0.0), "Baseline ruins bonus should be 0.0")

	# 2. Validation rules: reject Home, regular island, and unanchored special island
	var home_res: Dictionary = ism.call("link_conduit", "home") as Dictionary
	_assert(not bool(home_res.get("ok", true)), "Cannot link Wind-Conduit to Home Island itself")

	_make_test_instance(ism, "inst_forest", &"forest_island", true)
	var forest_res: Dictionary = ism.call("link_conduit", "inst_forest") as Dictionary
	_assert(not bool(forest_res.get("ok", true)), "Regular forest island should not support Wind-Conduit")

	_make_test_instance(ism, "inst_crystal", &"special_anchorable_island", false)
	var unanchored_res: Dictionary = ism.call("link_conduit", "inst_crystal") as Dictionary
	_assert(not bool(unanchored_res.get("ok", true)), "Cannot link Wind-Conduit before island is ANCHORED")

	# 3. Anchor & link all 4 special islands and verify each synergy bonus
	var anchor_ok: Dictionary = ism.call("anchor_island", "inst_crystal") as Dictionary
	_assert(bool(anchor_ok.get("ok", false)), "Anchoring Crystal Sanctuary should succeed")
	var link_crystal: Dictionary = ism.call("link_conduit", "inst_crystal") as Dictionary
	_assert(bool(link_crystal.get("ok", false)), "Linking anchored Crystal Sanctuary should succeed")
	_assert(is_equal_approx(float(ism.call("get_artisan_speed_multiplier")), 2.0), "Crystal Sanctuary conduit should grant 2x artisan speed")

	# Verify Cold Food recipes are blocked before Frost Spire conduit is linked
	inv.call("add_item", &"animal_milk", 2)
	inv.call("add_item", &"artisan_cheese", 1)
	inv.call("add_item", &"rare_frost_gem", 2)
	var snow_recipe: RecipeData = inv.call("get_recipe_data", &"cook_cloud_snow_cream") as RecipeData
	var frost_cheese_recipe: RecipeData = inv.call("get_recipe_data", &"cook_frost_cheese") as RecipeData
	_assert(snow_recipe != null and frost_cheese_recipe != null, "Cold food recipes should be registered")
	var blocked_craft: Dictionary = inv.call("can_craft_recipe", snow_recipe, 3) as Dictionary
	_assert(not bool(blocked_craft.get("allowed", true)), "Cloud Snow Cream should be blocked without Frost Spire conduit")

	# Anchor & link Frost Spire -> unlocks Cold Food crafting
	_make_test_instance(ism, "inst_frost", &"frost_spire_island", true)
	var link_frost: Dictionary = ism.call("link_conduit", "inst_frost") as Dictionary
	_assert(bool(link_frost.get("ok", false)), "Linking anchored Frost Spire should succeed")
	_assert(bool(ism.call("is_cold_recipes_unlocked")), "Frost Spire conduit should unlock cold recipes")
	var craft_snow: Dictionary = inv.call("craft_recipe", &"cook_cloud_snow_cream", 3) as Dictionary
	_assert(bool(craft_snow.get("ok", false)), "Crafting Cloud Snow Cream should succeed with Frost Spire conduit")
	_assert(int(inv.call("count_item", &"food_cloud_snow_cream")) == 1, "Cloud Snow Cream should be added to bag")
	var craft_fcheese: Dictionary = inv.call("craft_recipe", &"cook_frost_cheese", 3) as Dictionary
	_assert(bool(craft_fcheese.get("ok", false)), "Crafting Frost Cheese should succeed with Frost Spire conduit")
	_assert(int(inv.call("count_item", &"food_frost_cheese")) == 1, "Frost Cheese should be added to bag")

	# Anchor & link Sakura Sanctuary and Ancient Ruins
	_make_test_instance(ism, "inst_sakura", &"sakura_sanctuary_island", true)
	_make_test_instance(ism, "inst_ruins", &"ancient_ruins_island", true)
	_assert(bool((ism.call("link_conduit", "inst_sakura") as Dictionary).get("ok", false)), "Linking Sakura Sanctuary should succeed")
	_assert(bool((ism.call("link_conduit", "inst_ruins") as Dictionary).get("ok", false)), "Linking Ancient Ruins should succeed")
	_assert(is_equal_approx(float(ism.call("get_sakura_bonus_harvest_chance")), 0.35), "Sakura conduit should grant 35% bonus harvest chance")
	_assert(is_equal_approx(float(ism.call("get_ruins_mining_bonus_chance")), 0.30), "Ancient Ruins conduit should grant 30% bonus mining chance")
	_assert((ism.call("get_active_synergy_summaries") as Array).size() == 4, "All 4 active synergy summaries should be reported")

	# 4. Unlink toggle removes only that island's synergy
	var unlink_res: Dictionary = ism.call("unlink_conduit", "inst_crystal") as Dictionary
	_assert(bool(unlink_res.get("ok", false)), "Unlinking Crystal Sanctuary should succeed")
	_assert(is_equal_approx(float(ism.call("get_artisan_speed_multiplier")), 1.0), "Artisan speed should return to 1.0 after unlink")
	_assert((ism.call("get_active_synergy_summaries") as Array).size() == 3, "3 synergies should remain active")

	# 5. SaveManager JSON v1 round-trip of conduit_linked_islands
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	ism.call("reset_world", 99999)
	_assert((ism.get("conduit_linked_islands") as Array).is_empty(), "reset_world should clear conduit_linked_islands")
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert((ism.get("conduit_linked_islands") as Array).size() == 3, "Save/Load should restore 3 conduit_linked_islands")
	_assert(bool(ism.call("is_cold_recipes_unlocked")), "Save/Load should restore Frost Spire synergy")
	_assert(is_equal_approx(float(ism.call("get_sakura_bonus_harvest_chance")), 0.35), "Save/Load should restore Sakura synergy")
	_assert(is_equal_approx(float(ism.call("get_ruins_mining_bonus_chance")), 0.30), "Save/Load should restore Ancient Ruins synergy")

	# 6. Cold food item data & sprite assets integrity
	var snow_item: ItemData = inv.call("get_item_data", &"food_cloud_snow_cream") as ItemData
	var fcheese_item: ItemData = inv.call("get_item_data", &"food_frost_cheese") as ItemData
	_assert(snow_item != null and snow_item.icon != null and snow_item.energy_restore == 75, "food_cloud_snow_cream should be registered with icon and +75 energy")
	_assert(fcheese_item != null and fcheese_item.icon != null and fcheese_item.energy_restore == 90, "food_frost_cheese should be registered with icon and +90 energy")
	_assert(ResourceLoader.exists("res://assets/sprites/items/food_cloud_snow_cream.png"), "food_cloud_snow_cream.png should exist")
	_assert(ResourceLoader.exists("res://assets/sprites/items/food_frost_cheese.png"), "food_frost_cheese.png should exist")

	# Clean reset for subsequent suites
	ism.call("reset_world", 20261129)
	inv.call("reset_bag")

	return { "passed": passed, "failed": failed, "errors": errors }
