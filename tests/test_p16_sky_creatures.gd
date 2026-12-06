extends RefCounted
## Unit tests for Phase P16 — Sky-Creature Companions (Hệ Sinh Thái Sinh Vật Mây Hoang Dã):
## - Crafting Wind Chime (Chuông Gió Mây) & luring all 3 wild Sky Creatures
## - Cloud Jelly (Sứa Mây): waters up to 4 nearby tilled Home Island plots at dawn
## - Storm Ram (Cừu Sấm): charges on Rain/Windy or Aurora Layer to yield Light Silk (Tơ Ánh Sáng)
## - Terrapin Isle (Rùa Đảo Mini): plants held seed on shell & grows crops at 2x speed
## - Crafting Wind Lantern (Đèn Lồng Tơ Sáng) using Light Silk & PlacementController support
## - SaveManager JSON v1 round-trip of sky_creatures & discovered_sky_creatures
## - Pixel-art sprites, item/recipe resources, and SkyCreatureCompanion script integrity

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
	var ism: Node = root.get_node_or_null("IslandManager")
	var inv: Node = root.get_node_or_null("InventoryManager")
	var tm: Node = root.get_node_or_null("TimeManager")
	var gm: Node = root.get_node_or_null("GameManager")
	var save_script: Script = load("res://src/autoload/save_manager.gd") as Script

	_assert(ism != null and inv != null and tm != null, "Core autoloads should be present")
	if ism == null or inv == null or tm == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	ism.call("reset_world", 161616)
	inv.call("reset_bag")

	# 1. Craft Wind Chime & verify luring fails without Wind Chime
	var fail_lure: Dictionary = ism.call("lure_sky_creature", "cloud_jelly") as Dictionary
	_assert(not bool(fail_lure.get("ok", true)), "Luring should fail without Wind Chime")

	inv.call("add_item", &"material_wood", 18)
	inv.call("add_item", &"bar_iron", 3)
	inv.call("add_item", &"crystal_amethyst", 3)
	for _k in range(3):
		var c_res: Dictionary = inv.call("craft_recipe", &"craft_wind_chime", 2) as Dictionary
		_assert(bool(c_res.get("ok", false)), "Crafting Wind Chime should succeed")
	_assert(int(inv.call("count_item", &"item_wind_chime")) == 3, "Bag should hold 3 Wind Chimes")
	var chime_slot: int = -1
	var slots_arr: Array = inv.get("bag_slots") as Array
	for si in range(slots_arr.size()):
		var sd: Dictionary = slots_arr[si] as Dictionary
		if String(sd.get("item_id", "")) == "item_wind_chime":
			chime_slot = si
			break
	if chime_slot >= 0:
		inv.call("select_hotbar_slot", chime_slot)
	_assert(inv.call("get_selected_hotbar_item_id") == &"item_wind_chime", "get_selected_hotbar_item_id should return item_wind_chime")

	# 2. Lure all 3 Sky Creatures & reject duplicate species
	var lure_jelly: Dictionary = ism.call("lure_sky_creature", "cloud_jelly") as Dictionary
	var lure_ram: Dictionary = ism.call("lure_sky_creature", "storm_ram") as Dictionary
	var lure_turtle: Dictionary = ism.call("lure_sky_creature", "terrapin_isle") as Dictionary
	_assert(bool(lure_jelly.get("ok", false)), "Luring Cloud Jelly should succeed")
	_assert(bool(lure_ram.get("ok", false)), "Luring Storm Ram should succeed")
	_assert(bool(lure_turtle.get("ok", false)), "Luring Terrapin Isle should succeed")
	_assert(int(inv.call("count_item", &"item_wind_chime")) == 0, "Luring 3 creatures should consume 3 Wind Chimes")
	_assert((ism.get("sky_creatures") as Array).size() == 3, "3 sky creatures should live on Home Island")
	_assert((ism.get("discovered_sky_creatures") as Array).size() == 3, "All 3 sky creatures should be recorded in collection")

	inv.call("add_item", &"item_wind_chime", 1)
	var dup_lure: Dictionary = ism.call("lure_sky_creature", "cloud_jelly") as Dictionary
	_assert(not bool(dup_lure.get("ok", true)), "Should not lure duplicate species already on Home Island")

	# 3. Cloud Jelly waters up to 4 nearby dry tilled plots at dawn
	var home_inst: IslandInstance = ism.call("get_instance", "home") as IslandInstance
	home_inst.farm_plots.clear()
	for i in range(6):
		home_inst.farm_plots["%d,9" % (7 + i)] = {
			"tilled": true,
			"watered": false,
			"crop_id": "turnip",
			"stage": 0,
			"days_in_stage": 0,
		}
	ism.call("advance_sky_creatures_new_day", 0) # Sunny weather
	var watered_cnt: int = 0
	for k in home_inst.farm_plots.keys():
		if bool((home_inst.farm_plots[k] as Dictionary).get("watered", false)):
			watered_cnt += 1
	_assert(watered_cnt == 4, "Cloud Jelly should water exactly 4 dry plots at dawn (got %d)" % watered_cnt)

	# 4. Storm Ram charges on Rain/Windy or Aurora Layer -> yields Light Silk
	var ram_uid: String = String(lure_ram.get("uid", ""))
	var ram_sunny: Dictionary = ism.call("interact_sky_creature", ram_uid) as Dictionary
	_assert(not bool(ram_sunny.get("collected", false)), "Storm Ram should not produce silk on Sunny + Sunwind")

	ism.call("advance_sky_creatures_new_day", 1) # Rain weather
	var ram_rain: Dictionary = ism.call("interact_sky_creature", ram_uid) as Dictionary
	_assert(bool(ram_rain.get("collected", false)), "Storm Ram should produce Light Silk after Rain")
	_assert(int(inv.call("count_item", &"rare_light_silk")) == 1, "Bag should receive +1 Light Silk")

	# Also charges on Sunny if Home Island is on Aurora Layer (2)
	ism.set("altitude_layer", 2)
	ism.call("advance_sky_creatures_new_day", 0)
	var ram_aurora: Dictionary = ism.call("interact_sky_creature", ram_uid) as Dictionary
	_assert(bool(ram_aurora.get("collected", false)), "Storm Ram should charge on Aurora Layer even when Sunny")
	_assert(int(inv.call("count_item", &"rare_light_silk")) == 2, "Bag should now hold 2 Light Silk")

	# Craft high-tier Wind Lantern using 2 Light Silk
	inv.call("add_item", &"bar_gold", 1)
	inv.call("add_item", &"material_wood", 4)
	var lantern_res: Dictionary = inv.call("craft_recipe", &"craft_wind_lantern", 2) as Dictionary
	_assert(bool(lantern_res.get("ok", false)), "Crafting Wind Lantern with 2 Light Silk should succeed")
	_assert(int(inv.call("count_item", &"decor_wind_lantern")) == 1, "Bag should receive +1 Wind Lantern")
	_assert(PlacementController.is_placeable_item(&"decor_wind_lantern"), "Wind Lantern should be placeable")

	# 5. Terrapin Isle plants seed on shell & grows at 2x speed (Turnip matures in 2 mornings instead of 3+)
	var turtle_uid: String = String(lure_turtle.get("uid", ""))
	inv.call("add_item", &"seed_turnip", 1)
	var plant_res: Dictionary = ism.call("interact_sky_creature", turtle_uid, &"seed_turnip", -1) as Dictionary
	_assert(bool(plant_res.get("planted", false)), "Planting Turnip seed on Terrapin Isle shell should succeed")
	ism.call("advance_sky_creatures_new_day", 0)
	ism.call("advance_sky_creatures_new_day", 0)
	var harvest_res: Dictionary = ism.call("interact_sky_creature", turtle_uid) as Dictionary
	_assert(bool(harvest_res.get("harvested", false)), "Turnip on Terrapin Isle should mature & harvest after 2 mornings (2x speed)")
	_assert(int(inv.call("count_item", &"crop_turnip")) >= 1, "Bag should receive harvested Turnip from Terrapin Isle")

	# 6. SaveManager JSON v1 round-trip
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	ism.call("reset_world", 99999)
	_assert((ism.get("sky_creatures") as Array).is_empty(), "reset_world should clear sky_creatures")
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert((ism.get("sky_creatures") as Array).size() == 3, "Save/Load should restore all 3 sky_creatures")
	_assert((ism.get("discovered_sky_creatures") as Array).size() == 3, "Save/Load should restore discovered_sky_creatures")

	# 7. Assets & script integrity
	for p in [
		"res://assets/sprites/items/item_wind_chime.png",
		"res://assets/sprites/items/rare_light_silk.png",
		"res://assets/sprites/items/decor_wind_lantern.png",
		"res://assets/sprites/animals/creature_cloud_jelly.png",
		"res://assets/sprites/animals/creature_storm_ram.png",
		"res://assets/sprites/animals/creature_terrapin_isle.png",
	]:
		_assert(ResourceLoader.exists(p), "Asset %s should exist" % p)
	_assert(load("res://src/islands/sky_creature_companion.gd") != null, "sky_creature_companion.gd should load cleanly")

	# Clean reset for subsequent suites
	ism.call("reset_world", 20261129)
	inv.call("reset_bag")

	return { "passed": passed, "failed": failed, "errors": errors }
