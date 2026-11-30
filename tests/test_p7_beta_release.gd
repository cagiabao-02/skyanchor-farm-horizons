extends RefCounted
## Unit tests for P7 Beta & Release Pipeline:
## - P7.1 Multi-slot SaveManager (slot_1..slot_3, summaries, most-recent, delete, farm_name)
## - P7.1 TitleScreen scene integrity
## - P7.2 Keybinding rebind, label formatting, ESC rejection, and reset to defaults
## - P7.3 export_presets.cfg & .github/workflows/release.yml configuration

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
	_test_multi_slot_and_farm_name()
	_test_title_screen_scene()
	_test_keybindings()
	_test_export_and_release_files()
	return { "passed": passed, "failed": failed, "errors": errors }


func _test_multi_slot_and_farm_name() -> void:
	var save_script: Script = load("res://src/autoload/save_manager.gd") as Script
	var tmp_dir: String = ProjectSettings.globalize_path("res://.godot/test_p7_slots")
	for s in ["slot_1", "slot_2", "slot_3"]:
		save_script.delete_slot_in_dir(tmp_dir, s)

	_assert(not save_script.has_any_save_in_dir(tmp_dir), "Empty save dir should report no saves")
	_assert(save_script.get_most_recent_slot_in_dir(tmp_dir) == "", "Empty save dir should return empty most-recent slot")
	_assert(save_script.get_slot_display_name("slot_1") == "Ô lưu 1", "slot_1 display name should be Ô lưu 1")
	_assert(save_script.get_slot_display_name("slot_3") == "Ô lưu 3", "slot_3 display name should be Ô lưu 3")

	# Build two payloads with different farm names, days, coins, and timestamps
	var p1: Dictionary = {
		"schema_version": 1,
		"saved_at_unix": 1700000100,
		"world": {
			"farm_name": "Trang Trại Mây Trắng",
			"day": 3,
			"minutes_in_day": 540,
			"world_seed": 12345,
			"last_spawned_day": 3,
			"balloon_tier": 1,
			"current_island_id": "home",
		},
		"inventory": { "coins": 250, "bag_slots": [], "storage_slots": [] },
		"islands": {},
	}
	var p2: Dictionary = {
		"schema_version": 1,
		"saved_at_unix": 1700000500,
		"world": {
			"farm_name": "Nông Trại Ánh Sao",
			"day": 8,
			"minutes_in_day": 810,
			"world_seed": 67890,
			"last_spawned_day": 8,
			"balloon_tier": 2,
			"current_island_id": "home",
		},
		"inventory": { "coins": 980, "bag_slots": [], "storage_slots": [] },
		"islands": {},
	}

	var w1: Dictionary = save_script.write_atomic_json(tmp_dir, "slot_1", p1)
	var w2: Dictionary = save_script.write_atomic_json(tmp_dir, "slot_2", p2)
	_assert(bool(w1.get("ok", false)), "Writing slot_1 should succeed")
	_assert(bool(w2.get("ok", false)), "Writing slot_2 should succeed")
	_assert(save_script.has_any_save_in_dir(tmp_dir), "Save dir should report has_any_save = true")

	var s1: Dictionary = save_script.get_slot_summary_in_dir(tmp_dir, "slot_1")
	var s2: Dictionary = save_script.get_slot_summary_in_dir(tmp_dir, "slot_2")
	var s3: Dictionary = save_script.get_slot_summary_in_dir(tmp_dir, "slot_3")
	_assert(bool(s1.get("exists", false)) and String(s1.get("farm_name", "")) == "Trang Trại Mây Trắng", "slot_1 summary should include farm_name")
	_assert(int(s1.get("day", 0)) == 3 and int(s1.get("coins", 0)) == 250, "slot_1 summary should include day & coins")
	_assert(bool(s2.get("exists", false)) and String(s2.get("farm_name", "")) == "Nông Trại Ánh Sao", "slot_2 summary should include farm_name")
	_assert(not bool(s3.get("exists", true)), "slot_3 summary should report exists = false")
	_assert(save_script.get_most_recent_slot_in_dir(tmp_dir) == "slot_2", "Most recent slot should be slot_2 (higher saved_at_unix)")

	# Delete slot_2 -> most recent should fall back to slot_1
	var del_ok: bool = save_script.delete_slot_in_dir(tmp_dir, "slot_2")
	_assert(del_ok, "delete_slot_in_dir should return true when deleting existing slot")
	_assert(not save_script.has_save_in_dir(tmp_dir, "slot_2"), "slot_2 should no longer exist after deletion")
	_assert(save_script.get_most_recent_slot_in_dir(tmp_dir) == "slot_1", "Most recent slot should fall back to slot_1")

	# Verify farm_name roundtrip via build_snapshot_from_managers / apply_snapshot_to_managers
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null:
		var root: Window = tree.root
		var tm: Node = root.get_node_or_null("TimeManager")
		var im: Node = root.get_node_or_null("InventoryManager")
		var ism: Node = root.get_node_or_null("IslandManager")
		var gm: Node = root.get_node_or_null("GameManager")
		if tm != null and im != null and ism != null and gm != null:
			var orig_name: String = String(gm.get("farm_name"))
			gm.set("farm_name", "Đảo Mây Xanh")
			var snap: Dictionary = save_script.build_snapshot_from_managers(tm, im, ism, gm)
			_assert(String((snap["world"] as Dictionary).get("farm_name", "")) == "Đảo Mây Xanh", "Snapshot should store GameManager.farm_name")
			gm.set("farm_name", "TempName")
			save_script.apply_snapshot_to_managers(snap, tm, im, ism, gm)
			_assert(String(gm.get("farm_name")) == "Đảo Mây Xanh", "Applying snapshot should restore GameManager.farm_name")
			gm.set("farm_name", orig_name)

	# Cleanup temp files
	for s in ["slot_1", "slot_2", "slot_3"]:
		save_script.delete_slot_in_dir(tmp_dir, s)


func _test_title_screen_scene() -> void:
	var scene: PackedScene = load("res://scenes/ui/title_screen.tscn") as PackedScene
	_assert(scene != null, "title_screen.tscn should load cleanly")
	if scene != null:
		var inst: Node = scene.instantiate()
		_assert(inst != null, "title_screen.tscn should instantiate cleanly")
		if inst != null:
			_assert(inst.has_signal("continue_requested"), "TitleScreen should define continue_requested signal")
			_assert(inst.has_signal("new_game_requested"), "TitleScreen should define new_game_requested signal")
			_assert(inst.has_signal("settings_requested"), "TitleScreen should define settings_requested signal")
			_assert(inst.has_signal("quit_requested"), "TitleScreen should define quit_requested signal")
			inst.free()


func _test_keybindings() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var am: Node = tree.root.get_node_or_null("AudioManager")
	_assert(am != null, "AudioManager autoload should be present")
	if am == null:
		return

	var prev_key: int = int(am.call("get_action_key_code", &"toggle_map"))
	_assert(not bool(am.call("rebind_action_key", &"toggle_map", KEY_ESCAPE)), "Rebinding to ESC should be rejected")
	_assert(not bool(am.call("rebind_action_key", &"nonexistent_action", KEY_K)), "Rebinding unknown action should be rejected")

	var ok: bool = bool(am.call("rebind_action_key", &"toggle_map", KEY_N))
	_assert(ok, "Rebinding toggle_map to N should succeed")
	_assert(String(am.call("get_action_key_label", &"toggle_map")) == "N", "toggle_map label should be N after rebind")

	# Verify interact, use_tool, and hotbar_1 are rebindable while preserving mouse buttons
	_assert(bool(am.call("rebind_action_key", &"interact", KEY_F)), "Rebinding interact to F should succeed")
	_assert(bool(am.call("rebind_action_key", &"use_tool", KEY_G)), "Rebinding use_tool to G should succeed")
	_assert(bool(am.call("rebind_action_key", &"hotbar_1", KEY_Q)), "Rebinding hotbar_1 to Q should succeed")
	var interact_keeps_mouse: bool = false
	for ev in InputMap.action_get_events(&"interact"):
		if ev is InputEventMouseButton:
			interact_keeps_mouse = true
			break
	_assert(interact_keeps_mouse, "Rebinding interact keyboard key should preserve right-click mouse event")

	# Verify InputMap updated
	var has_n: bool = false
	for ev in InputMap.action_get_events(&"toggle_map"):
		if ev is InputEventKey and int((ev as InputEventKey).physical_keycode) == KEY_N:
			has_n = true
			break
	_assert(has_n, "InputMap toggle_map should contain KEY_N after rebind")

	# Verify each rebindable action has strictly 1 keyboard event (no hidden secondary keys)
	var move_up_key_count: int = 0
	for ev in InputMap.action_get_events(&"move_up"):
		if ev is InputEventKey:
			move_up_key_count += 1
	_assert(move_up_key_count == 1, "move_up should have strictly 1 keyboard key event")
	var use_tool_key_count: int = 0
	for ev in InputMap.action_get_events(&"use_tool"):
		if ev is InputEventKey:
			use_tool_key_count += 1
	_assert(use_tool_key_count == 1, "use_tool should have strictly 1 keyboard key event")

	# Verify swapping when rebinding to a key already bound to another action
	am.call("reset_default_keybindings")
	_assert(bool(am.call("rebind_action_key", &"interact", KEY_M)), "Rebinding interact to M should swap with toggle_map")
	_assert(int(am.call("get_action_key_code", &"interact")) == KEY_M, "interact should now be M")
	_assert(int(am.call("get_action_key_code", &"toggle_map")) == KEY_E, "toggle_map should have swapped to E")

	# Reset to defaults
	am.call("reset_default_keybindings")
	_assert(int(am.call("get_action_key_code", &"toggle_map")) == KEY_M, "Resetting keybindings should restore toggle_map to M")
	_assert(int(am.call("get_action_key_code", &"interact")) == KEY_E, "Resetting keybindings should restore interact to E")
	_assert(int(am.call("get_action_key_code", &"use_tool")) == KEY_SPACE, "Resetting keybindings should restore use_tool to Space")
	_assert(int(am.call("get_action_key_code", &"hotbar_1")) == KEY_1, "Resetting keybindings should restore hotbar_1 to 1")
	if prev_key != KEY_M and prev_key != KEY_NONE:
		am.call("rebind_action_key", &"toggle_map", prev_key)


func _test_export_and_release_files() -> void:
	var presets_path: String = ProjectSettings.globalize_path("res://export_presets.cfg")
	_assert(FileAccess.file_exists(presets_path), "export_presets.cfg should exist at project root")
	if FileAccess.file_exists(presets_path):
		var f: FileAccess = FileAccess.open(presets_path, FileAccess.READ)
		var txt: String = f.get_as_text() if f != null else ""
		if f != null:
			f.close()
		_assert(txt.contains("Windows Desktop"), "export_presets.cfg should include Windows Desktop preset")
		_assert(txt.contains("Linux"), "export_presets.cfg should include Linux preset")
		_assert(txt.contains("Web"), "export_presets.cfg should include Web preset")

	var release_path: String = ProjectSettings.globalize_path("res://.github/workflows/release.yml")
	_assert(FileAccess.file_exists(release_path), ".github/workflows/release.yml should exist")
	if FileAccess.file_exists(release_path):
		var rf: FileAccess = FileAccess.open(release_path, FileAccess.READ)
		var rtxt: String = rf.get_as_text() if rf != null else ""
		if rf != null:
			rf.close()
		_assert(rtxt.contains("v*.*.*"), "release.yml should trigger on semver tags v*.*.*")
		_assert(rtxt.contains("--export-release"), "release.yml should run godot --export-release")
