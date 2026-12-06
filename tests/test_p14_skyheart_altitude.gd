extends RefCounted
## Unit tests for Phase P14 — Skyheart Core (Lõi Khinh Đảo) & 3 Cloud Altitude Layers:
## - Repair cost validation & unlocking Skyheart Core
## - Switching between Mist (1,000m), Sunwind (2,500m), and Aurora (4,500m) layers
## - Layer gameplay multipliers (Mist overnight moisture, Aurora Astral Dew chance & 3x meteors)
## - SaveManager JSON v1 round-trip of altitude_layer & skyheart_unlocked
## - Asset & UI script integrity (skyheart_core.png, icon_astral_dew.png, astral_dew.tres, SkyheartUI, SkyheartTransitionOverlay)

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

	# 1. Fresh state starts locked on Sunwind Layer (2,500m)
	ism.call("reset_world", 141414)
	inv.call("reset_bag")
	_assert(not bool(ism.get("skyheart_unlocked")), "Skyheart Core should start locked")
	_assert(int(ism.get("altitude_layer")) == 1, "Default altitude layer should be Sunwind (1)")
	_assert(int(ism.call("get_altitude_meters")) == 2500, "Sunwind layer altitude should be 2500m")

	var locked_shift: Dictionary = ism.call("set_altitude_layer", 2) as Dictionary
	_assert(not bool(locked_shift.get("ok", true)), "Cannot change altitude before repairing Skyheart Core")
	var fail_repair: Dictionary = ism.call("repair_skyheart_core") as Dictionary
	_assert(not bool(fail_repair.get("ok", true)), "Repair should fail without required materials")

	# 2. Provide repair materials & awaken Skyheart Core
	inv.call("add_item", &"material_wood", 12)
	inv.call("add_item", &"material_stone", 10)
	inv.call("add_item", &"bar_iron", 2)
	inv.call("add_item", &"crystal_amethyst", 2)
	var ok_repair: Dictionary = ism.call("repair_skyheart_core") as Dictionary
	_assert(bool(ok_repair.get("ok", false)), "Repair should succeed with all required materials")
	_assert(bool(ism.get("skyheart_unlocked")), "Skyheart Core should be unlocked after repair")
	_assert(int(inv.call("count_item", &"crystal_amethyst")) == 0, "Repair should consume crystal_amethyst")

	# 3. Switch to Aurora Layer (4,500m) & verify gameplay bonuses
	var to_aurora: Dictionary = ism.call("set_altitude_layer", 2) as Dictionary
	_assert(bool(to_aurora.get("ok", false)), "Switching to Aurora layer should succeed")
	_assert(int(ism.call("get_altitude_meters")) == 4500, "Aurora layer should be 4500m")
	_assert(is_equal_approx(float(ism.call("get_aurora_astral_harvest_chance")), 0.35), "Aurora layer should grant 35% Astral Dew harvest chance")
	_assert(is_equal_approx(float(ism.call("get_altitude_meteor_multiplier")), 3.0), "Aurora layer should grant 3x meteor rate")
	_assert(is_equal_approx(float(ism.call("get_overnight_mist_moisture_chance")), 0.0), "Aurora layer should have 0% mist moisture")

	var dup_shift: Dictionary = ism.call("set_altitude_layer", 2) as Dictionary
	_assert(not bool(dup_shift.get("ok", true)), "Switching to already-active layer should be rejected")

	# 4. Switch to Mist Layer (1,000m) & verify moisture + artisan + passive energy bonuses
	var to_mist: Dictionary = ism.call("set_altitude_layer", 0) as Dictionary
	_assert(bool(to_mist.get("ok", false)), "Switching to Mist layer should succeed")
	_assert(int(ism.call("get_altitude_meters")) == 1000, "Mist layer should be 1000m")
	_assert(is_equal_approx(float(ism.call("get_overnight_mist_moisture_chance")), 0.50), "Mist layer should grant 50% overnight soil moisture")
	_assert(is_equal_approx(float(ism.call("get_altitude_artisan_speed_multiplier")), 1.30), "Mist layer should grant +30% artisan speed")
	_assert(is_equal_approx(float(ism.call("get_altitude_passive_energy_multiplier")), 2.0), "Mist layer should grant 2x passive energy regen")
	_assert(is_equal_approx(float(ism.call("get_aurora_astral_harvest_chance")), 0.0), "Mist layer should have 0% Astral Dew chance")

	# 4b. Switch to Sunwind Layer (2,500m) & verify animal double-drop + sun crop growth bonuses
	var to_sun: Dictionary = ism.call("set_altitude_layer", 1) as Dictionary
	_assert(bool(to_sun.get("ok", false)), "Switching to Sunwind layer should succeed")
	_assert(is_equal_approx(float(ism.call("get_altitude_animal_double_bonus")), 0.50), "Sunwind layer should grant +50% animal double drop bonus")
	_assert(is_equal_approx(float(ism.call("get_altitude_sun_growth_bonus_chance")), 0.25), "Sunwind layer should grant 25% double crop growth chance")
	_assert(is_equal_approx(float(ism.call("get_altitude_artisan_speed_multiplier")), 1.0), "Sunwind layer should have 1.0 artisan speed")

	# 5. SaveManager JSON v1 round-trip
	ism.call("set_altitude_layer", 2)
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	ism.call("reset_world", 99999)
	_assert(not bool(ism.get("skyheart_unlocked")), "reset_world should reset skyheart_unlocked")
	_assert(int(ism.get("altitude_layer")) == 1, "reset_world should reset altitude_layer to 1")
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert(bool(ism.get("skyheart_unlocked")), "Save/Load should restore skyheart_unlocked=true")
	_assert(int(ism.get("altitude_layer")) == 2, "Save/Load should restore altitude_layer=2 (Aurora)")

	# 6. Assets, item registry, and UI classes
	var astral_item: ItemData = inv.call("get_item_data", &"astral_dew") as ItemData
	_assert(astral_item != null and astral_item.icon != null, "astral_dew item should be registered with icon")
	_assert(astral_item != null and astral_item.sell_price == 140, "astral_dew sell price should be 140 Xu")
	_assert(ResourceLoader.exists("res://assets/sprites/props/skyheart_core.png"), "skyheart_core.png sprite should exist")
	_assert(load("res://src/ui/skyheart_ui.gd") != null, "skyheart_ui.gd should load cleanly")
	_assert(load("res://src/ui/skyheart_transition_overlay.gd") != null, "skyheart_transition_overlay.gd should load cleanly")

	# Clean reset for subsequent suites
	ism.call("reset_world", 20261129)
	inv.call("reset_bag")

	return { "passed": passed, "failed": failed, "errors": errors }
