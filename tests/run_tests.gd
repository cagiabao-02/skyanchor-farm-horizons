extends SceneTree
## Headless unit test runner for Skyanchor Farm: Horizons!.
## Usage: godot --headless --path . -s res://tests/run_tests.gd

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
]


func _init() -> void:
	var total_passed: int = 0
	var total_failed: int = 0

	print("=== Skyanchor Farm: Horizons! Headless Test Suite ===")
	for script_path in TEST_SCRIPTS:
		var script_res: Script = load(script_path)
		if script_res == null:
			push_error("Failed to load test script: %s" % script_path)
			total_failed += 1
			continue

		var suite: RefCounted = script_res.new()
		var result: Dictionary = suite.run()
		var passed: int = result.get("passed", 0)
		var failed: int = result.get("failed", 0)
		total_passed += passed
		total_failed += failed
		print("  [%s] passed=%d failed=%d" % [script_path.get_file(), passed, failed])
		for err in result.get("errors", []):
			printerr("    FAIL: %s" % err)

	print("=== Summary: passed=%d failed=%d ===" % [total_passed, total_failed])
	quit(0 if total_failed == 0 else 1)
