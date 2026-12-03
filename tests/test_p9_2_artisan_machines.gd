extends RefCounted
## Unit tests for P9.2 Artisan Machines & Sky Fish Cooking:
## - Cheese Press & Mayonnaise Maker items + Workbench recipes registered
## - 3 new Sky Fish dishes (Canh Cá Mây, Lươn Sương Nướng, Sushi Cá Voi Sao) + Campfire recipes
## - PlacementController artisan lifecycle: load input -> busy -> ready -> collect (with remove protection)
## - SaveManager JSON v1 preserves in-progress artisan machine processing state inside IslandInstance.buildings

var passed: int = 0
var failed: int = 0
var errors: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		errors.append(msg)


func run() -> Dictionary:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return { "passed": passed, "failed": failed, "errors": errors }
	var root: Window = tree.root
	var inv: Node = root.get_node_or_null("InventoryManager")
	var ism: Node = root.get_node_or_null("IslandManager")
	var tm: Node = root.get_node_or_null("TimeManager")
	var gm: Node = root.get_node_or_null("GameManager")
	var save_script: Script = load("res://src/autoload/save_manager.gd") as Script

	_assert(inv != null and ism != null and tm != null, "Core autoloads should be present")
	if inv == null or ism == null or tm == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	# 1. All 7 new items registered with icons, prices & energy
	for iid in [
		&"station_cheese_press",
		&"station_mayo_maker",
		&"artisan_cheese",
		&"artisan_mayo",
		&"food_cloud_fish_soup",
		&"food_grilled_mist_eel",
		&"food_star_whale_sushi",
	]:
		var d: ItemData = inv.call("get_item_data", iid) as ItemData
		_assert(d != null, "Item %s should be registered" % String(iid))
		if d != null:
			_assert(d.icon != null, "Item %s should have icon texture" % String(iid))

	var cheese: ItemData = inv.call("get_item_data", &"artisan_cheese") as ItemData
	var mayo: ItemData = inv.call("get_item_data", &"artisan_mayo") as ItemData
	var sushi: ItemData = inv.call("get_item_data", &"food_star_whale_sushi") as ItemData
	_assert(cheese != null and cheese.sell_price == 145 and cheese.energy_restore == 60, "artisan_cheese stats match spec")
	_assert(mayo != null and mayo.sell_price == 85 and mayo.energy_restore == 42, "artisan_mayo stats match spec")
	_assert(sushi != null and sushi.sell_price == 340 and sushi.energy_restore == 100, "food_star_whale_sushi stats match spec")

	# 2. All 5 new recipes registered
	for rid in [
		&"craft_cheese_press",
		&"craft_mayo_maker",
		&"cook_cloud_fish_soup",
		&"cook_grilled_mist_eel",
		&"cook_star_whale_sushi",
	]:
		var r: RecipeData = inv.call("get_recipe_data", rid) as RecipeData
		_assert(r != null, "Recipe %s should be registered" % String(rid))

	# 3. Artisan processing lifecycle on PlacementController
	ism.call("reset_world")
	inv.call("reset_bag")
	var home_inst: IslandInstance = ism.call("get_instance", IslandManager.HOME_INSTANCE_ID) as IslandInstance
	var pc: PlacementController = PlacementController.new()
	var dummy_parent: Node2D = Node2D.new()
	pc.setup(dummy_parent, dummy_parent, Rect2i(0, 0, 20, 20), home_inst)

	inv.call("add_item", &"station_cheese_press", 1)
	var press_slot: int = _find_slot(inv, &"station_cheese_press")
	var cell: Vector2i = Vector2i(5, 5)
	var pl_res: Dictionary = pc.try_place(cell, &"station_cheese_press", press_slot)
	_assert(bool(pl_res.get("ok", false)), "Placing station_cheese_press should succeed")
	_assert(pc.is_artisan_machine_at(cell), "Cell should be recognized as artisan machine")

	# Interact without milk -> rejected
	var no_milk: Dictionary = pc.interact_artisan(cell, 1, 480)
	_assert(not bool(no_milk.get("ok", true)), "Starting cheese press without milk should fail")

	# Add milk to bag, but player is NOT holding it -> must be rejected (no accidental consumption)
	inv.call("add_item", &"animal_milk", 1)
	var milk_slot: int = _find_slot(inv, &"animal_milk")
	inv.call("select_hotbar_slot", 0 if milk_slot != 0 else 1)
	var not_held: Dictionary = pc.interact_artisan(cell, 1, 480)
	_assert(not bool(not_held.get("ok", true)), "Starting cheese press when milk is not held in hand should fail")
	_assert(int(inv.call("count_item", &"animal_milk")) == 1, "Milk must not be consumed if not held in hand")

	# Hold milk in active hotbar slot -> start processing at Day 1 08:00 (480), ready at 11:00 (660)
	inv.call("select_hotbar_slot", milk_slot)
	var start_res: Dictionary = pc.interact_artisan(cell, 1, 480)
	_assert(bool(start_res.get("ok", false)) and bool(start_res.get("started", false)), "Loading milk should start cheese press")
	_assert(int(inv.call("count_item", &"animal_milk")) == 0, "Milk should be consumed on load")
	_assert(not pc.is_artisan_ready(cell, 1, 540), "Cheese should not be ready after 1 hour")

	# Removing while busy should be blocked
	var rem_busy: Dictionary = pc.try_remove(cell)
	_assert(not bool(rem_busy.get("ok", true)), "Removing active artisan machine should be blocked")

	# Save/Load round-trip preserves processing state inside IslandInstance.buildings
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	ism.call("reset_world")
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	var restored_home: IslandInstance = ism.call("get_instance", IslandManager.HOME_INSTANCE_ID) as IslandInstance
	pc.setup(dummy_parent, dummy_parent, Rect2i(0, 0, 20, 20), restored_home)
	_assert(pc.is_artisan_ready(cell, 1, 660), "Restored cheese press should be ready at Day 1 11:00 (660)")

	# Collect ready cheese
	var col_res: Dictionary = pc.interact_artisan(cell, 1, 660)
	_assert(bool(col_res.get("ok", false)) and bool(col_res.get("collected", false)), "Collecting ready cheese should succeed")
	_assert(int(inv.call("count_item", &"artisan_cheese")) == 1, "Bag should contain 1 artisan_cheese")

	# Now machine is empty and can be removed cleanly
	var rem_ok: Dictionary = pc.try_remove(cell)
	_assert(bool(rem_ok.get("ok", false)), "Removing idle artisan machine should succeed")

	dummy_parent.free()
	pc.free()
	ism.call("reset_world")
	return { "passed": passed, "failed": failed, "errors": errors }


func _find_slot(inv: Node, item_id: StringName) -> int:
	var slots: Array = inv.get("bag_slots") as Array
	for i in range(slots.size()):
		if slots[i] is Dictionary and StringName((slots[i] as Dictionary).get("item_id", "")) == item_id:
			return i
	return -1
