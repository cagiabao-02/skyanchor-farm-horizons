extends RefCounted
## Unit tests for SaveManager (P4.5): JSON v1 round-trip, atomic write,
## .bak rotation, automatic backup recovery on corruption, and no-overwrite safety.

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
	var sm_script: Script = load("res://src/autoload/save_manager.gd")
	var test_dir: String = ProjectSettings.globalize_path("res://.godot/test_saves")
	var slot: String = "unit_slot"
	var paths: Dictionary = sm_script.get_slot_paths(test_dir, slot)

	# Clean any leftover test files
	for k in ["main", "tmp", "bak"]:
		var p: String = String(paths[k])
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

	# 1. Payload validation rejects invalid schemas
	_assert_eq(sm_script.validate_payload({}), false, "empty dict rejected")
	_assert_eq(sm_script.validate_payload({ "schema_version": 99, "world": {}, "inventory": {}, "islands": {} }), false, "wrong schema_version rejected")

	# 2. Atomic save v1 round-trip (world + unlock_flags + anchored island + buildings + farm_plots + tool_tiers)
	var home_inst: IslandInstance = IslandInstance.new()
	home_inst.instance_id = "home"
	home_inst.data_id = &"home_island"
	home_inst.state = IslandInstance.IslandState.ANCHORED
	home_inst.farm_plots = { "8,7": { "tilled": true, "watered": true, "crop_id": "turnip", "stage": 1 } }
	home_inst.buildings = [{ "item_id": "decor_fence", "x": 5, "y": 5 }]

	var anchored_inst: IslandInstance = IslandInstance.new()
	anchored_inst.instance_id = "day_003_special_anchorable_island"
	anchored_inst.data_id = &"special_anchorable_island"
	anchored_inst.seed = 424242
	anchored_inst.state = IslandInstance.IslandState.ANCHORED
	anchored_inst.node_states = { "Spawn01": { "hp": 0, "depleted": true, "stump": false } }

	var payload_v1: Dictionary = {
		"schema_version": 1,
		"saved_at_unix": 1764400000,
		"world": {
			"day": 4,
			"minutes_in_day": 540,
			"world_seed": 20261129,
			"last_spawned_day": 4,
			"balloon_tier": 2,
			"current_island_id": "home",
			"unlock_flags": ["home_workshop_bridge", "home_garden_bridge"],
			"recent_spawn_ids": ["forest_island"],
			"departed_history": [],
			"notification_log": [],
		},
		"inventory": {
			"coins": 325,
			"selected_hotbar_index": 2,
			"bag_slots": [{ "item_id": "sky_anchor", "count": 1 }],
			"storage_slots": [{ "item_id": "bar_iron", "count": 7 }],
			"tool_tiers": { "tool_pickaxe": 2 },
		},
		"islands": {
			"home": home_inst.to_dict(),
			"day_003_special_anchorable_island": anchored_inst.to_dict(),
		},
	}

	var w1: Dictionary = sm_script.write_atomic_json(test_dir, slot, payload_v1)
	_assert_eq(bool(w1["ok"]), true, "first atomic write succeeds")
	_assert_eq(FileAccess.file_exists(String(paths["main"])), true, "main .json exists")
	_assert_eq(FileAccess.file_exists(String(paths["tmp"])), false, "no leftover .tmp file")

	var r1: Dictionary = sm_script.read_safe_json(test_dir, slot)
	_assert_eq(bool(r1["ok"]), true, "read_safe_json reads valid v1 file")
	_assert_eq(bool(r1["recovered_from_backup"]), false, "loaded directly from main .json")
	var loaded_d: Dictionary = r1["data"] as Dictionary
	_assert_eq(int(loaded_d["world"]["day"]), 4, "day preserved")
	_assert_eq(int(loaded_d["world"]["last_spawned_day"]), 4, "last_spawned_day preserved (no same-day reroll)")
	_assert_eq(int(loaded_d["world"]["balloon_tier"]), 2, "balloon_tier preserved")
	_assert_eq((loaded_d["world"]["unlock_flags"] as Array).size(), 2, "both bridge unlock_flags preserved")
	_assert_eq(int(loaded_d["inventory"]["coins"]), 325, "coins preserved")
	_assert_eq(int(loaded_d["inventory"]["tool_tiers"]["tool_pickaxe"]), 2, "tool_tiers preserved")

	var restored_anchored: IslandInstance = IslandInstance.from_dict(loaded_d["islands"]["day_003_special_anchorable_island"])
	_assert_eq(restored_anchored.state, IslandInstance.IslandState.ANCHORED, "anchored island state preserved")
	_assert_eq(bool(restored_anchored.node_states["Spawn01"]["depleted"]), true, "node_states preserved")

	# 3. Second write rotates previous .json -> .bak
	var payload_v2: Dictionary = payload_v1.duplicate(true)
	payload_v2["world"]["day"] = 5
	payload_v2["inventory"]["coins"] = 999
	var w2: Dictionary = sm_script.write_atomic_json(test_dir, slot, payload_v2)
	_assert_eq(bool(w2["ok"]), true, "second atomic write succeeds")
	_assert_eq(FileAccess.file_exists(String(paths["bak"])), true, "previous save rotated to .bak")

	# 4. Corrupt main .json -> read_safe_json recovers cleanly from .bak (Day 4, 325 coins)
	var f_corrupt: FileAccess = FileAccess.open(String(paths["main"]), FileAccess.WRITE)
	f_corrupt.store_string("{corrupted_json_!!!}")
	f_corrupt.close()

	var r_rec: Dictionary = sm_script.read_safe_json(test_dir, slot)
	_assert_eq(bool(r_rec["ok"]), true, "read_safe_json recovers from .bak when main .json is corrupted")
	_assert_eq(bool(r_rec["recovered_from_backup"]), true, "recovered_from_backup flag is true")
	_assert_eq(int((r_rec["data"] as Dictionary)["world"]["day"]), 4, "recovered day matches .bak (Day 4)")
	_assert_eq(int((r_rec["data"] as Dictionary)["inventory"]["coins"]), 325, "recovered coins match .bak (325)")

	# 5. Corrupt BOTH main and .bak -> fails cleanly without silently overwriting
	var f_corrupt_bak: FileAccess = FileAccess.open(String(paths["bak"]), FileAccess.WRITE)
	f_corrupt_bak.store_string("not json")
	f_corrupt_bak.close()

	var r_fail: Dictionary = sm_script.read_safe_json(test_dir, slot)
	_assert_eq(bool(r_fail["ok"]), false, "fails cleanly when both .json and .bak are corrupted")

	# Cleanup
	for k in ["main", "tmp", "bak"]:
		var p: String = String(paths[k])
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

	return { "passed": _passed, "failed": _failed, "errors": _errors }
