extends RefCounted
## Unit tests for P9.1 Watering Helper NPC ("Tí Mây"):
## - Unlock gate: Summer Day 1 (day >= 8) AND Balloon Tier >= 2
## - Daily wage: 250 Xu normal/rain/wind, 350 Xu on snow days
## - Auto-charge on new day (including rainy days!), auto-pause when coins insufficient
## - SaveManager JSON v1 round-trip of watering_helper_state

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

	ism.call("reset_world")
	inv.call("reset_bag")
	inv.set("coins", 2000)

	# 1. Unlock requirements: day >= 8 AND balloon_tier >= 2
	ism.set("balloon_tier", 1)
	_assert(not bool(ism.call("is_watering_helper_unlocked", 1)), "Helper locked on Spring Day 1 Tier 1")
	_assert(not bool(ism.call("is_watering_helper_unlocked", 8)), "Helper locked on Summer Day 1 if Balloon Tier < 2")
	ism.set("balloon_tier", 2)
	_assert(not bool(ism.call("is_watering_helper_unlocked", 7)), "Helper locked on Spring Day 7 even at Balloon Tier 2")
	_assert(bool(ism.call("is_watering_helper_unlocked", 8)), "Helper unlocked on Summer Day 1 (Day 8) with Balloon Tier 2")

	# 2. Daily wages (250 normal/rain/wind, 350 snow)
	_assert(int(ism.call("get_watering_helper_daily_wage", TimeManager.WeatherType.SUNNY)) == 250, "Sunny wage should be 250 Xu")
	_assert(int(ism.call("get_watering_helper_daily_wage", TimeManager.WeatherType.RAIN)) == 250, "Rainy wage should still be 250 Xu")
	_assert(int(ism.call("get_watering_helper_daily_wage", TimeManager.WeatherType.WINDY)) == 250, "Windy wage should be 250 Xu")
	_assert(int(ism.call("get_watering_helper_daily_wage", TimeManager.WeatherType.SNOW)) == 350, "Snow wage should be 350 Xu")

	# 3. Hiring on Day 8 Sunny deducts 250 Xu; dismissing & re-hiring same day does NOT double-charge
	var hire_res: Dictionary = ism.call("hire_watering_helper", 8, TimeManager.WeatherType.SUNNY) as Dictionary
	_assert(bool(hire_res.get("ok", false)), "Hiring helper on Day 8 should succeed")
	_assert(bool(ism.call("is_watering_helper_hired")), "Helper should be marked hired")
	_assert(int(inv.get("coins")) == 1750, "Coins should drop from 2000 to 1750")

	ism.call("dismiss_watering_helper")
	_assert(not bool(ism.call("is_watering_helper_hired")), "Helper should be dismissed")
	var rehire_res: Dictionary = ism.call("hire_watering_helper", 8, TimeManager.WeatherType.SUNNY) as Dictionary
	_assert(bool(rehire_res.get("ok", false)), "Re-hiring same day should succeed")
	_assert(int(inv.get("coins")) == 1750, "Re-hiring same day should not double-charge")

	# 4. New day auto-charge: Rain still deducts 250 Xu; Snow deducts 350 Xu
	var rain_msg: String = String(ism.call("process_watering_helper_new_day", 9, TimeManager.WeatherType.RAIN))
	_assert(not rain_msg.is_empty(), "Rainy day should return charge notification")
	_assert(int(inv.get("coins")) == 1500, "Rainy day should still deduct 250 Xu (1750 -> 1500)")

	var snow_msg: String = String(ism.call("process_watering_helper_new_day", 10, TimeManager.WeatherType.SNOW))
	_assert(not snow_msg.is_empty(), "Snow day should return surcharge notification")
	_assert(int(inv.get("coins")) == 1150, "Snow day should deduct 350 Xu (1500 -> 1150)")

	# 5. Insufficient coins auto-pauses contract without going negative
	inv.set("coins", 100)
	var pause_msg: String = String(ism.call("process_watering_helper_new_day", 11, TimeManager.WeatherType.SUNNY))
	_assert(not pause_msg.is_empty(), "Insufficient coins should return pause notification")
	_assert(not bool(ism.call("is_watering_helper_hired")), "Contract should auto-pause when coins < wage")
	_assert(int(inv.get("coins")) == 100, "Coins should remain 100 when auto-paused")

	# 6. Save/Load JSON v1 round-trip preserves watering_helper_state
	inv.set("coins", 500)
	ism.call("hire_watering_helper", 11, TimeManager.WeatherType.SUNNY)
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	ism.call("reset_world")
	_assert(not bool(ism.call("is_watering_helper_hired")), "reset_world clears hired state")
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert(bool(ism.call("is_watering_helper_hired")), "Restored snapshot recovers watering_helper_state.hired")
	_assert(int((ism.get("watering_helper_state") as Dictionary).get("paid_day", 0)) == 11, "Restored snapshot recovers paid_day=11")

	# 7. Off-island background watering works when player visits expansion or flying islands
	tm.set("day", 11)
	tm.set("current_weather", TimeManager.WeatherType.SUNNY)
	var home_inst: IslandInstance = ism.call("get_instance", IslandManager.HOME_INSTANCE_ID) as IslandInstance
	home_inst.farm_plots = {
		"4,4": { "tilled": true, "watered": false, "crop_id": "turnip", "stage": 0, "days_in_stage": 0, "empty_days": 0 },
		"5,4": { "tilled": true, "watered": false, "crop_id": "", "stage": 0, "days_in_stage": 0, "empty_days": 0 },
	}
	# On Home Island: background ticker should NOT double-water
	gm.set("current_island_id", IslandManager.HOME_INSTANCE_ID)
	var bg_home: bool = bool(ism.call("tick_watering_helper_background", 25.0))
	_assert(not bg_home, "Background watering should not run while player is on Home Island")

	# On expansion island (e.g. home_west_workshop): Tí Mây keeps watering Home Island plots!
	gm.set("current_island_id", "home_west_workshop")
	var bg_exp: bool = bool(ism.call("tick_watering_helper_background", 25.0))
	_assert(bg_exp, "Background watering should water a Home Island plot while player is on expansion island")
	_assert(bool((home_inst.farm_plots["4,4"] as Dictionary).get("watered", false)), "Planted plot 4,4 should be watered in background")

	# On a flying/visiting island: Tí Mây waters remaining plot 5,4
	gm.set("current_island_id", "inst_forest_day11")
	var bg_fly: bool = bool(ism.call("tick_watering_helper_background", 25.0))
	_assert(bg_fly, "Background watering should also run while player is on a flying island")
	_assert(bool((home_inst.farm_plots["5,4"] as Dictionary).get("watered", false)), "Tilled plot 5,4 should be watered in background")

	# On rainy day: background watering skips (rainy umbrella idle!)
	home_inst.farm_plots["6,4"] = { "tilled": true, "watered": false, "crop_id": "", "stage": 0, "days_in_stage": 0, "empty_days": 0 }
	tm.set("current_weather", TimeManager.WeatherType.RAIN)
	var bg_rain: bool = bool(ism.call("tick_watering_helper_background", 25.0))
	_assert(not bg_rain, "Background watering should not run on rainy days")
	tm.set("current_weather", TimeManager.WeatherType.SUNNY)
	gm.set("current_island_id", IslandManager.HOME_INSTANCE_ID)

	# 8. NPC script & texture load cleanly
	var npc_script: Script = load("res://src/islands/watering_helper_npc.gd") as Script
	var npc_tex: Texture2D = load("res://assets/sprites/npc/watering_helper.png") as Texture2D
	_assert(npc_script != null and npc_tex != null, "watering_helper_npc.gd and watering_helper.png should load cleanly")

	ism.call("reset_world")
	return { "passed": passed, "failed": failed, "errors": errors }
