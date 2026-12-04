extends RefCounted
## Unit tests for Phase P12 (Endgame Combat Quests & Sky Trophy, Gamepad Support, Web HTML5 Export):
## - P12.1: decor_sky_trophy item & placeable glow spec, perm_sky_guardian & perm_relic_collector quests
## - P12.2: AudioManager.ensure_gamepad_bindings() registers Joypad buttons & axes on core actions
## - P12.3: export_presets.cfg has Web preset with PWA & mobile texture compression enabled

var passed: int = 0
var failed: int = 0
var errors: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		errors.append(msg)


func _has_joy_button(action: StringName, btn: JoyButton) -> bool:
	if not InputMap.has_action(action):
		return false
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == btn:
			return true
	return false


func run() -> Dictionary:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return { "passed": passed, "failed": failed, "errors": errors }
	var root: Window = tree.root
	var inv: Node = root.get_node_or_null("InventoryManager")
	var ism: Node = root.get_node_or_null("IslandManager")
	var qm: Node = root.get_node_or_null("QuestManager")
	var am: Node = root.get_node_or_null("AudioManager")
	_assert(inv != null and ism != null and qm != null and am != null, "Core autoloads should be present")
	if inv == null or ism == null or qm == null or am == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	# 1. P12.1 Sky Trophy item & placeable spec
	var trophy: ItemData = inv.call("get_item_data", &"decor_sky_trophy") as ItemData
	_assert(trophy != null, "decor_sky_trophy ItemData should be registered")
	if trophy != null:
		_assert(trophy.icon != null and trophy.is_protected_from_sell, "decor_sky_trophy should have icon & sell protection")
	_assert(PlacementController.is_placeable_item(&"decor_sky_trophy"), "decor_sky_trophy should be placeable in PlacementController")

	# 2. P12.1 Endgame combat & Tier-3 permanent quests
	qm.call("reset_quests")
	ism.call("reset_world")
	inv.call("reset_bag")
	var perms: Array = qm.call("get_quests_for_tier", QuestManager.QuestTier.PERMANENT) as Array
	var found_guardian: bool = false
	var found_relic: bool = false
	for q in perms:
		var qid: StringName = (q as Dictionary)["id"] as StringName
		if qid == &"perm_sky_guardian":
			found_guardian = true
		elif qid == &"perm_relic_collector":
			found_relic = true
	_assert(found_guardian and found_relic, "PERMANENT_QUESTS should include perm_sky_guardian and perm_relic_collector")

	# Complete perm_sky_guardian (10 monsters + 3 Tier-3 islands discovered) -> claim awards decor_sky_trophy
	qm.call("record_action", "monsters_defeated", 10)
	var disc_islands: Array = ism.get("discovered_island_ids") as Array
	for tid in [&"ancient_ruins_island", &"frost_spire_island", &"sakura_sanctuary_island"]:
		if not disc_islands.has(tid):
			disc_islands.append(tid)
	var claim_g: Dictionary = qm.call("claim_quest", &"perm_sky_guardian") as Dictionary
	_assert(bool(claim_g.get("ok", false)), "Claiming completed perm_sky_guardian should succeed")
	_assert(int(inv.call("count_item", &"decor_sky_trophy")) == 1, "Claiming perm_sky_guardian should award 1 decor_sky_trophy")

	# 3. P12.2 Gamepad bindings registered cleanly
	am.call("ensure_gamepad_bindings")
	_assert(_has_joy_button(&"use_tool", JOY_BUTTON_A), "Gamepad A button should be bound to use_tool")
	_assert(_has_joy_button(&"interact", JOY_BUTTON_B), "Gamepad B button should be bound to interact")
	_assert(_has_joy_button(&"toggle_map", JOY_BUTTON_X), "Gamepad X button should be bound to toggle_map")
	_assert(_has_joy_button(&"toggle_inventory", JOY_BUTTON_Y), "Gamepad Y button should be bound to toggle_inventory")
	_assert(_has_joy_button(&"hotbar_prev", JOY_BUTTON_LEFT_SHOULDER), "Gamepad LB should be bound to hotbar_prev")
	_assert(_has_joy_button(&"hotbar_next", JOY_BUTTON_RIGHT_SHOULDER), "Gamepad RB should be bound to hotbar_next")

	# 4. P12.3 Web HTML5 preset & PWA enabled in export_presets.cfg
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load("res://export_presets.cfg")
	_assert(err == OK, "export_presets.cfg should load cleanly")
	if err == OK:
		_assert(String(cfg.get_value("preset.2", "platform", "")) == "Web", "preset.2 should be Web platform")
		_assert(bool(cfg.get_value("preset.2.options", "progressive_web_app/enabled", false)), "Web preset should have PWA enabled")
		_assert(bool(cfg.get_value("preset.2.options", "vram_texture_compression/for_mobile", false)), "Web preset should enable mobile VRAM texture compression")

	qm.call("reset_quests")
	ism.call("reset_world")
	inv.call("reset_bag")
	return { "passed": passed, "failed": failed, "errors": errors }
