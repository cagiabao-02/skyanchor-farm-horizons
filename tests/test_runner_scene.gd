extends Node
## Scene-based headless test runner that boots with project Autoloads enabled.
## Runs all 10 unit test suites cleanly:
##   godot --headless --path . res://tests/test_runner.tscn

const TEST_SCRIPTS: Array[String] = [
	"res://tests/test_grid_constants.gd",
	"res://tests/test_p0_core.gd",
	"res://tests/test_time_manager.gd",
	"res://tests/test_inventory_manager.gd",
	"res://tests/test_farming.gd",
	"res://tests/test_island_manager.gd",
	"res://tests/test_p3_resources.gd",
	"res://tests/test_economy.gd",
	"res://tests/test_crafting.gd",
	"res://tests/test_save_manager.gd",
	"res://tests/test_food_energy.gd",
	"res://tests/test_p6_2_biomes_tier3.gd",
	"res://tests/test_p6_3_collection.gd",
	"res://tests/test_p6_4_decor_glow.gd",
	"res://tests/test_p7_beta_release.gd",
	"res://tests/test_p8_1_sky_merchant.gd",
	"res://tests/test_p8_2_seasons.gd",
	"res://tests/test_p8_3_sky_fishing.gd",
	"res://tests/test_p8_4_livestock.gd",
	"res://tests/test_p9_1_watering_helper.gd",
	"res://tests/test_p9_2_artisan_machines.gd",
	"res://tests/test_p9_3_quests.gd",
	"res://tests/test_p10_1_qol_pin.gd",
	"res://tests/test_p10_2_events_ranch.gd",
	"res://tests/test_p10_3_audio_vfx.gd",
	"res://tests/test_p11_1_combat_weapons.gd",
	"res://tests/test_p11_2_sky_monsters.gd",
	"res://tests/test_p11_3_tier3_islands.gd",
	"res://tests/test_p12_endgame_gamepad_web.gd",
	"res://tests/test_p13_mobile_android_ios.gd",
	"res://tests/test_p14_skyheart_altitude.gd",
	"res://tests/test_p15_archipelago_synergy.gd",
	"res://tests/test_p16_sky_creatures.gd",
	"res://tests/test_p17_sky_cottage.gd",
	"res://tests/test_p18_cloud_cavern.gd",
	"res://tests/test_p19_sky_visitors.gd",
	"res://tests/test_p20_scout_fleet.gd",
	"res://tests/test_p21_satellite_grafting.gd",
	"res://tests/test_p22_night_market_lanterns.gd",
]


func _ready() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	var total_passed: int = 0
	var total_failed: int = 0

	print("=== Skyanchor Farm: Horizons! Full Test Suite (with Autoloads) ===")
	for script_path in TEST_SCRIPTS:
		var script_res: Script = load(script_path) as Script
		if script_res == null:
			printerr("  [LOAD ERROR] %s" % script_path)
			total_failed += 1
			continue

		var suite: RefCounted = script_res.new()
		var result: Dictionary = suite.run()
		var passed: int = int(result.get("passed", 0))
		var failed: int = int(result.get("failed", 0))
		total_passed += passed
		total_failed += failed
		print("  [%s] passed=%d failed=%d" % [script_path.get_file(), passed, failed])
		for err in result.get("errors", []):
			printerr("    FAIL: %s" % err)

	print("=== Summary: passed=%d failed=%d ===" % [total_passed, total_failed])
	get_tree().quit(0 if total_failed == 0 else 1)
