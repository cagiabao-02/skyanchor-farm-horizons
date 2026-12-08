extends Node
## Handles JSON v1 snapshotting, atomic save writes (.tmp -> validate -> rotate .bak -> .json),
## automatic backup recovery, and safe loading without ever silently overwriting corrupted saves.

const SCHEMA_VERSION: int = 1
const SAVE_DIR: String = "user://saves"
const DEFAULT_SLOT: String = "slot_1"
const SAVE_SLOTS: Array[String] = ["slot_1", "slot_2", "slot_3"]

signal save_completed(slot: String)
signal save_failed(slot: String, error_msg: String)
signal load_completed(slot: String, recovered_from_backup: bool)
signal load_failed(slot: String, error_msg: String)
signal slot_deleted(slot: String)

var active_slot: String = DEFAULT_SLOT


static func validate_payload(data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var d: Dictionary = data as Dictionary
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return false
	if not (d.get("world", null) is Dictionary):
		return false
	if not (d.get("inventory", null) is Dictionary):
		return false
	if not (d.get("islands", null) is Dictionary):
		return false
	return true


static func get_slot_paths(save_dir: String, slot: String) -> Dictionary:
	var abs_dir: String = ProjectSettings.globalize_path(save_dir) if save_dir.begins_with("user://") or save_dir.begins_with("res://") else save_dir
	return {
		"dir": abs_dir,
		"main": abs_dir.path_join("%s.json" % slot),
		"tmp": abs_dir.path_join("%s.tmp" % slot),
		"bak": abs_dir.path_join("%s.bak" % slot),
	}


static func has_save_in_dir(save_dir: String, slot: String = DEFAULT_SLOT) -> bool:
	var paths: Dictionary = get_slot_paths(save_dir, slot)
	return FileAccess.file_exists(String(paths["main"])) or FileAccess.file_exists(String(paths["bak"]))


func has_save(slot: String = "") -> bool:
	var target: String = active_slot if slot.is_empty() else slot
	return has_save_in_dir(SAVE_DIR, target)


static func get_slot_display_name(slot: String) -> String:
	var idx: int = SAVE_SLOTS.find(slot)
	if idx >= 0:
		return "Ô lưu %d" % (idx + 1)
	return slot


static func has_any_save_in_dir(save_dir: String) -> bool:
	for s in SAVE_SLOTS:
		if has_save_in_dir(save_dir, s):
			return true
	return false


func has_any_save() -> bool:
	return has_any_save_in_dir(SAVE_DIR)


static func get_slot_summary_in_dir(save_dir: String, slot: String) -> Dictionary:
	if not has_save_in_dir(save_dir, slot):
		return {
			"slot": slot,
			"exists": false,
			"farm_name": "",
			"day": 0,
			"minutes_in_day": 0,
			"coins": 0,
			"saved_at_unix": 0,
		}
	var res: Dictionary = read_safe_json(save_dir, slot)
	if not bool(res.get("ok", false)):
		return {
			"slot": slot,
			"exists": true,
			"corrupted": true,
			"farm_name": "Dữ liệu lỗi",
			"day": 0,
			"minutes_in_day": 0,
			"coins": 0,
			"saved_at_unix": 0,
		}
	var data: Dictionary = res["data"] as Dictionary
	var world_d: Dictionary = data.get("world", {}) as Dictionary
	var inv_d: Dictionary = data.get("inventory", {}) as Dictionary
	var fn: String = String(world_d.get("farm_name", "Nông Trại Skyanchor")).strip_edges()
	if fn.is_empty():
		fn = "Nông Trại Skyanchor"
	return {
		"slot": slot,
		"exists": true,
		"corrupted": false,
		"farm_name": fn,
		"day": maxi(1, int(world_d.get("day", 1))),
		"minutes_in_day": int(world_d.get("minutes_in_day", 360)),
		"coins": maxi(0, int(inv_d.get("coins", 0))),
		"saved_at_unix": int(data.get("saved_at_unix", 0)),
	}


func get_slot_summary(slot: String) -> Dictionary:
	return get_slot_summary_in_dir(SAVE_DIR, slot)


static func get_most_recent_slot_in_dir(save_dir: String) -> String:
	var best_slot: String = ""
	var best_ts: int = -1
	for s in SAVE_SLOTS:
		var info: Dictionary = get_slot_summary_in_dir(save_dir, s)
		if bool(info.get("exists", false)) and not bool(info.get("corrupted", false)):
			var ts: int = int(info.get("saved_at_unix", 0))
			if best_slot.is_empty() or ts > best_ts:
				best_ts = ts
				best_slot = s
	return best_slot


func get_most_recent_slot() -> String:
	return get_most_recent_slot_in_dir(SAVE_DIR)


static func delete_slot_in_dir(save_dir: String, slot: String) -> bool:
	var paths: Dictionary = get_slot_paths(save_dir, slot)
	var removed_any: bool = false
	for key in ["main", "bak", "tmp"]:
		var p: String = String(paths[key])
		if FileAccess.file_exists(p):
			if DirAccess.remove_absolute(p) == OK:
				removed_any = true
	return removed_any


func delete_slot(slot: String) -> bool:
	var ok: bool = delete_slot_in_dir(SAVE_DIR, slot)
	if ok:
		slot_deleted.emit(slot)
	return ok


static func write_atomic_json(save_dir: String, slot: String, payload: Dictionary) -> Dictionary:
	if not validate_payload(payload):
		return { "ok": false, "error": "Payload schema v1 không hợp lệ." }

	var paths: Dictionary = get_slot_paths(save_dir, slot)
	var abs_dir: String = String(paths["dir"])
	var mk_err: Error = DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return { "ok": false, "error": "Không thể tạo thư mục lưu (%d)." % int(mk_err) }

	var main_path: String = String(paths["main"])
	var tmp_path: String = String(paths["tmp"])
	var bak_path: String = String(paths["bak"])

	var json_text: String = JSON.stringify(payload, "\t")
	var f_out: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f_out == null:
		return { "ok": false, "error": "Không thể mở file tạm để ghi." }
	f_out.store_string(json_text)
	f_out.flush()
	f_out.close()

	# Validate written .tmp before rotating backup or touching main .json
	var verify: Dictionary = _parse_and_validate_file(tmp_path)
	if not bool(verify.get("ok", false)):
		DirAccess.remove_absolute(tmp_path)
		return { "ok": false, "error": "Kiểm tra file tạm thất bại — giữ nguyên file lưu cũ." }

	# Rotate current .json -> .bak
	if FileAccess.file_exists(main_path):
		if FileAccess.file_exists(bak_path):
			DirAccess.remove_absolute(bak_path)
		var rot_err: Error = DirAccess.rename_absolute(main_path, bak_path)
		if rot_err != OK:
			DirAccess.remove_absolute(tmp_path)
			return { "ok": false, "error": "Không thể xoay vòng bản sao lưu (.bak)." }

	var ren_err: Error = DirAccess.rename_absolute(tmp_path, main_path)
	if ren_err != OK:
		return { "ok": false, "error": "Không thể đổi tên file tạm sang file chính." }

	return { "ok": true, "path": main_path }


static func read_safe_json(save_dir: String, slot: String) -> Dictionary:
	var paths: Dictionary = get_slot_paths(save_dir, slot)
	var main_path: String = String(paths["main"])
	var bak_path: String = String(paths["bak"])

	if FileAccess.file_exists(main_path):
		var main_res: Dictionary = _parse_and_validate_file(main_path)
		if bool(main_res.get("ok", false)):
			return {
				"ok": true,
				"recovered_from_backup": false,
				"data": main_res["data"],
				"message": "",
			}

	# Main file missing or corrupted -> try .bak fallback (never silently overwrite!)
	if FileAccess.file_exists(bak_path):
		var bak_res: Dictionary = _parse_and_validate_file(bak_path)
		if bool(bak_res.get("ok", false)):
			return {
				"ok": true,
				"recovered_from_backup": true,
				"data": bak_res["data"],
				"message": "File lưu chính bị lỗi — đã khôi phục an toàn từ bản sao lưu (.bak)!",
			}

	return {
		"ok": false,
		"recovered_from_backup": false,
		"error": "Không tìm thấy hoặc không thể đọc dữ liệu lưu hợp lệ.",
	}


static func _parse_and_validate_file(path: String) -> Dictionary:
	var f_in: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f_in == null:
		return { "ok": false, "error": "Không thể mở file." }
	var text: String = f_in.get_as_text()
	f_in.close()
	if text.strip_edges().is_empty():
		return { "ok": false, "error": "File lưu trống." }
	var parsed: Variant = JSON.parse_string(text)
	if not validate_payload(parsed):
		return { "ok": false, "error": "Dữ liệu JSON không đúng cấu trúc v1." }
	return { "ok": true, "data": parsed as Dictionary }


static func _export_quest_state(anchor_node: Node) -> Dictionary:
	var tree: SceneTree = anchor_node.get_tree() if (anchor_node != null and anchor_node.is_inside_tree()) else (Engine.get_main_loop() as SceneTree)
	var qm: Node = tree.root.get_node_or_null("QuestManager") if (tree != null and tree.root != null) else null
	if qm != null and qm.has_method("export_state"):
		return qm.call("export_state") as Dictionary
	return {}


static func _import_quest_state(anchor_node: Node, raw_state: Variant, fallback_day: int) -> void:
	var tree: SceneTree = anchor_node.get_tree() if (anchor_node != null and anchor_node.is_inside_tree()) else (Engine.get_main_loop() as SceneTree)
	var qm: Node = tree.root.get_node_or_null("QuestManager") if (tree != null and tree.root != null) else null
	if qm != null and qm.has_method("import_state"):
		var d: Dictionary = raw_state as Dictionary if raw_state is Dictionary else {}
		qm.call("import_state", d, fallback_day)


static func build_snapshot_from_managers(
	time_mgr: Node,
	inv_mgr: Node,
	island_mgr: Node,
	game_mgr: Node
) -> Dictionary:
	var unlock_arr: Array[String] = []
	for u in island_mgr.unlock_flags:
		unlock_arr.append(String(u))

	var discovered_islands_arr: Array[String] = []
	for di in island_mgr.discovered_island_ids:
		discovered_islands_arr.append(String(di))

	var recent_arr: Array[String] = []
	for r in island_mgr.recent_spawn_ids:
		recent_arr.append(String(r))

	var tool_tiers_out: Dictionary = {}
	for k in inv_mgr.tool_tiers.keys():
		tool_tiers_out[String(k)] = int(inv_mgr.tool_tiers[k])

	var discovered_items_out: Dictionary = {}
	for k in inv_mgr.discovered_items.keys():
		discovered_items_out[String(k)] = int(inv_mgr.discovered_items[k])

	var crafted_recipes_out: Dictionary = {}
	for k in inv_mgr.crafted_recipes.keys():
		crafted_recipes_out[String(k)] = int(inv_mgr.crafted_recipes[k])

	var conduit_arr: Array[String] = []
	if island_mgr.get("conduit_linked_islands") is Array:
		for cid in island_mgr.conduit_linked_islands:
			conduit_arr.append(String(cid))

	var disc_creatures_arr: Array[String] = []
	if island_mgr.get("discovered_sky_creatures") is Array:
		for dc in island_mgr.discovered_sky_creatures:
			disc_creatures_arr.append(String(dc))

	var islands_out: Dictionary = {}
	for inst_id in island_mgr.active_instances.keys():
		var inst: IslandInstance = island_mgr.active_instances[inst_id] as IslandInstance
		if inst != null:
			islands_out[String(inst_id)] = inst.to_dict()

	return {
		"schema_version": SCHEMA_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"world": {
			"farm_name": String(game_mgr.get("farm_name")) if (game_mgr != null and game_mgr.get("farm_name") != null and not String(game_mgr.get("farm_name")).strip_edges().is_empty()) else "Nông Trại Skyanchor",
			"player_outfit_id": String(game_mgr.get("player_outfit_id")) if (game_mgr != null and game_mgr.get("player_outfit_id") != null) else "default",
			"day": int(time_mgr.day),
			"minutes_in_day": int(time_mgr.minutes_in_day),
			"weather": int(time_mgr.get("current_weather")) if time_mgr.get("current_weather") != null else 0,
			"world_seed": int(island_mgr.world_seed),
			"last_spawned_day": int(island_mgr.last_spawned_day),
			"balloon_tier": int(island_mgr.balloon_tier),
			"current_island_id": String(game_mgr.current_island_id) if game_mgr != null else "home",
			"has_player_pos": bool(game_mgr.has_saved_player_pos) if game_mgr != null else false,
			"player_x": float(game_mgr.saved_player_pos.x) if game_mgr != null else 0.0,
			"player_y": float(game_mgr.saved_player_pos.y) if game_mgr != null else 0.0,
			"energy": int(game_mgr.get("energy")) if (game_mgr != null and game_mgr.get("energy") != null) else 100,
			"hp": int(game_mgr.get("hp")) if (game_mgr != null and game_mgr.get("hp") != null) else 100,
			"unlock_flags": unlock_arr,
			"discovered_island_ids": discovered_islands_arr,
			"recent_spawn_ids": recent_arr,
			"departed_history": island_mgr.departed_history.duplicate(true),
			"notification_log": island_mgr.notification_log.duplicate(true),
			"merchant_state": {
				"day": int(island_mgr.merchant_day) if island_mgr.get("merchant_day") != null else 0,
				"offers": (island_mgr.merchant_offers as Array).duplicate(true) if island_mgr.get("merchant_offers") is Array else [],
				"orders": (island_mgr.merchant_orders as Array).duplicate(true) if island_mgr.get("merchant_orders") is Array else [],
			},
			"home_animals": (island_mgr.home_animals as Array).duplicate(true) if island_mgr.get("home_animals") is Array else [],
			"watering_helper_state": (island_mgr.watering_helper_state as Dictionary).duplicate(true) if island_mgr.get("watering_helper_state") is Dictionary else { "hired": false, "paid_day": 0 },
			"altitude_layer": int(island_mgr.get("altitude_layer")) if island_mgr.get("altitude_layer") != null else 1,
			"skyheart_unlocked": bool(island_mgr.get("skyheart_unlocked")) if island_mgr.get("skyheart_unlocked") != null else false,
			"conduit_linked_islands": conduit_arr,
			"sky_creatures": (island_mgr.sky_creatures as Array).duplicate(true) if island_mgr.get("sky_creatures") is Array else [],
			"discovered_sky_creatures": disc_creatures_arr,
			"cavern_max_floor": int(island_mgr.get("cavern_max_floor")) if island_mgr.get("cavern_max_floor") != null else 0,
			"cavern_claimed_chests": (island_mgr.cavern_claimed_chests as Array).duplicate(true) if island_mgr.get("cavern_claimed_chests") is Array else [],
			"npc_friendships": (island_mgr.npc_friendships as Dictionary).duplicate(true) if island_mgr.get("npc_friendships") is Dictionary else {},
			"npc_gifted_today": (island_mgr.npc_gifted_today as Array).duplicate(true) if island_mgr.get("npc_gifted_today") is Array else [],
			"npc_keepsakes_claimed": (island_mgr.npc_keepsakes_claimed as Array).duplicate(true) if island_mgr.get("npc_keepsakes_claimed") is Array else [],
			"tool_enchantments": (island_mgr.tool_enchantments as Array).duplicate(true) if island_mgr.get("tool_enchantments") is Array else [],
			"scout_balloons_unlocked": int(island_mgr.get("scout_balloons_unlocked")) if island_mgr.get("scout_balloons_unlocked") != null else 0,
			"scout_missions": (island_mgr.scout_missions as Dictionary).duplicate(true) if island_mgr.get("scout_missions") is Dictionary else {},
			"grafted_satellites": (island_mgr.grafted_satellites as Array).duplicate(true) if island_mgr.get("grafted_satellites") is Array else [],
			"hot_spring_used_day": int(island_mgr.get("hot_spring_used_day")) if island_mgr.get("hot_spring_used_day") != null else 0,
			"lantern_wish_id": String(island_mgr.get("lantern_wish_id")) if island_mgr.get("lantern_wish_id") != null else "",
			"lantern_wish_color": String(island_mgr.get("lantern_wish_color")) if island_mgr.get("lantern_wish_color") != null else "gold",
			"lantern_wish_expire_day": int(island_mgr.get("lantern_wish_expire_day")) if island_mgr.get("lantern_wish_expire_day") != null else 0,
			"quest_state": _export_quest_state(island_mgr),
		},
		"inventory": {
			"coins": int(inv_mgr.coins),
			"selected_hotbar_index": int(inv_mgr.selected_hotbar_index),
			"bag_slots": inv_mgr.bag_slots.duplicate(true),
			"storage_slots": inv_mgr.storage_slots.duplicate(true),
			"chest_storages": inv_mgr.chest_storages.duplicate(true),
			"tool_tiers": tool_tiers_out,
			"discovered_items": discovered_items_out,
			"crafted_recipes": crafted_recipes_out,
		},
		"islands": islands_out,
	}


static func apply_snapshot_to_managers(
	data: Dictionary,
	time_mgr: Node,
	inv_mgr: Node,
	island_mgr: Node,
	game_mgr: Node
) -> bool:
	if not validate_payload(data):
		return false

	var world_d: Dictionary = data["world"] as Dictionary
	var inv_d: Dictionary = data["inventory"] as Dictionary
	var islands_d: Dictionary = data["islands"] as Dictionary

	# 1. Restore TimeManager
	time_mgr.day = maxi(1, int(world_d.get("day", 1)))
	time_mgr.minutes_in_day = int(world_d.get("minutes_in_day", time_mgr.START_MINUTES))
	time_mgr._accumulated_seconds = 0.0
	time_mgr.is_paused = false
	if time_mgr.get("current_weather") != null:
		var saved_weather: int = clampi(int(world_d.get("weather", 0)), 0, 3)
		time_mgr.set("current_weather", saved_weather)
		if time_mgr.has_signal("weather_changed"):
			time_mgr.weather_changed.emit(saved_weather)
	time_mgr.time_changed.emit(time_mgr.day, time_mgr.get_hour(), time_mgr.get_minute())

	# 2. Restore IslandManager (last_spawned_day prevents same-day reroll!)
	island_mgr.world_seed = int(world_d.get("world_seed", 20261129))
	island_mgr.last_spawned_day = int(world_d.get("last_spawned_day", 0))
	island_mgr.balloon_tier = maxi(1, int(world_d.get("balloon_tier", 1)))

	island_mgr.unlock_flags.clear()
	var raw_flags: Variant = world_d.get("unlock_flags", [])
	if raw_flags is Array:
		for f in raw_flags:
			island_mgr.unlock_flags.append(StringName(String(f)))

	island_mgr.discovered_island_ids.clear()
	var raw_disc_isl: Variant = world_d.get("discovered_island_ids", [])
	if raw_disc_isl is Array:
		for di in raw_disc_isl:
			island_mgr.record_island_type_discovered(StringName(String(di)))

	island_mgr.recent_spawn_ids.clear()
	var raw_recent: Variant = world_d.get("recent_spawn_ids", [])
	if raw_recent is Array:
		for r in raw_recent:
			island_mgr.recent_spawn_ids.append(StringName(String(r)))

	island_mgr.departed_history.clear()
	var raw_dep: Variant = world_d.get("departed_history", [])
	if raw_dep is Array:
		for dep in raw_dep:
			island_mgr.departed_history.append(String(dep))

	island_mgr.notification_log.clear()
	var raw_log: Variant = world_d.get("notification_log", [])
	if raw_log is Array:
		for entry in raw_log:
			if entry is Dictionary:
				island_mgr.notification_log.append(Dictionary(entry).duplicate(true))

	if island_mgr.get("merchant_offers") is Array and island_mgr.get("merchant_orders") is Array:
		island_mgr.merchant_day = 0
		island_mgr.merchant_offers.clear()
		island_mgr.merchant_orders.clear()
		var raw_merch: Variant = world_d.get("merchant_state", null)
		if raw_merch is Dictionary:
			var md: Dictionary = raw_merch as Dictionary
			island_mgr.merchant_day = int(md.get("day", 0))
			var raw_offers: Variant = md.get("offers", [])
			if raw_offers is Array:
				for o in raw_offers:
					if o is Dictionary:
						island_mgr.merchant_offers.append(Dictionary(o).duplicate(true))
			var raw_orders: Variant = md.get("orders", [])
			if raw_orders is Array:
				for ord_v in raw_orders:
					if ord_v is Dictionary:
						island_mgr.merchant_orders.append(Dictionary(ord_v).duplicate(true))
		if island_mgr.has_method("ensure_merchant_stock_for_day"):
			island_mgr.call("ensure_merchant_stock_for_day", time_mgr.day)

	if island_mgr.get("home_animals") is Array:
		island_mgr.home_animals.clear()
		var raw_animals: Variant = world_d.get("home_animals", [])
		if raw_animals is Array:
			for a in raw_animals:
				if a is Dictionary:
					island_mgr.home_animals.append(Dictionary(a).duplicate(true))
		if island_mgr.has_signal("animals_changed"):
			island_mgr.animals_changed.emit()

	if island_mgr.get("watering_helper_state") is Dictionary:
		var raw_helper: Variant = world_d.get("watering_helper_state", {})
		if raw_helper is Dictionary:
			var hd: Dictionary = raw_helper as Dictionary
			island_mgr.watering_helper_state = {
				"hired": bool(hd.get("hired", false)),
				"paid_day": int(hd.get("paid_day", 0)),
			}
		else:
			island_mgr.watering_helper_state = { "hired": false, "paid_day": 0 }
		if island_mgr.has_signal("watering_helper_changed"):
			island_mgr.watering_helper_changed.emit()

	if island_mgr.get("altitude_layer") != null:
		island_mgr.set("altitude_layer", clampi(int(world_d.get("altitude_layer", 1)), 0, 2))
	if island_mgr.get("skyheart_unlocked") != null:
		var unlocked_val: bool = bool(world_d.get("skyheart_unlocked", false))
		island_mgr.set("skyheart_unlocked", unlocked_val)
		if island_mgr.has_signal("skyheart_unlocked_changed"):
			island_mgr.skyheart_unlocked_changed.emit(unlocked_val)

	_import_quest_state(island_mgr, world_d.get("quest_state", {}), time_mgr.day)

	island_mgr.active_instances.clear()
	for k in islands_d.keys():
		var raw_inst: Variant = islands_d[k]
		if raw_inst is Dictionary:
			var inst: IslandInstance = IslandInstance.from_dict(raw_inst as Dictionary)
			island_mgr.active_instances[inst.instance_id] = inst
			if inst.discovered and inst.data_id != island_mgr.HOME_DATA_ID:
				island_mgr.record_island_type_discovered(inst.data_id)
	island_mgr._ensure_home_instance()

	if island_mgr.get("conduit_linked_islands") is Array:
		island_mgr.conduit_linked_islands.clear()
		var raw_conduits: Variant = world_d.get("conduit_linked_islands", [])
		if raw_conduits is Array:
			for c_id in raw_conduits:
				var cid_s: String = String(c_id)
				if not cid_s.is_empty() and not island_mgr.conduit_linked_islands.has(cid_s):
					island_mgr.conduit_linked_islands.append(cid_s)
		if island_mgr.has_signal("conduit_links_changed"):
			island_mgr.conduit_links_changed.emit()

	if island_mgr.get("sky_creatures") is Array:
		island_mgr.sky_creatures.clear()
		var raw_creatures: Variant = world_d.get("sky_creatures", [])
		if raw_creatures is Array:
			for c in raw_creatures:
				if c is Dictionary:
					island_mgr.sky_creatures.append(Dictionary(c).duplicate(true))
		if island_mgr.get("discovered_sky_creatures") is Array:
			island_mgr.discovered_sky_creatures.clear()
			var raw_dc: Variant = world_d.get("discovered_sky_creatures", [])
			if raw_dc is Array:
				for dc in raw_dc:
					island_mgr.record_sky_creature_discovered(String(dc))
			for c in island_mgr.sky_creatures:
				if c is Dictionary:
					island_mgr.record_sky_creature_discovered(String((c as Dictionary).get("species", "")))
		if island_mgr.has_signal("sky_creatures_changed"):
			island_mgr.sky_creatures_changed.emit()

	if island_mgr.get("cavern_max_floor") != null:
		island_mgr.set("cavern_max_floor", clampi(int(world_d.get("cavern_max_floor", 0)), 0, 10))
	if island_mgr.get("cavern_claimed_chests") is Array:
		island_mgr.cavern_claimed_chests.clear()
		var raw_cch: Variant = world_d.get("cavern_claimed_chests", [])
		if raw_cch is Array:
			for fl_v in raw_cch:
				var fl_i: int = int(fl_v)
				if not island_mgr.cavern_claimed_chests.has(fl_i):
					island_mgr.cavern_claimed_chests.append(fl_i)
		if island_mgr.has_signal("cavern_state_changed"):
			island_mgr.cavern_state_changed.emit()

	if island_mgr.get("npc_friendships") is Dictionary:
		island_mgr.npc_friendships.clear()
		var raw_fr: Variant = world_d.get("npc_friendships", {})
		if raw_fr is Dictionary:
			for nk in (raw_fr as Dictionary).keys():
				island_mgr.npc_friendships[String(nk)] = clampi(int((raw_fr as Dictionary)[nk]), 0, 5)
	if island_mgr.get("npc_gifted_today") is Array:
		island_mgr.npc_gifted_today.clear()
		var raw_gt: Variant = world_d.get("npc_gifted_today", [])
		if raw_gt is Array:
			for gv in raw_gt:
				var gs: String = String(gv)
				if not gs.is_empty() and not island_mgr.npc_gifted_today.has(gs):
					island_mgr.npc_gifted_today.append(gs)
	if island_mgr.get("npc_keepsakes_claimed") is Array:
		island_mgr.npc_keepsakes_claimed.clear()
		var raw_ks: Variant = world_d.get("npc_keepsakes_claimed", [])
		if raw_ks is Array:
			for kv in raw_ks:
				var kstr: String = String(kv)
				if not kstr.is_empty() and not island_mgr.npc_keepsakes_claimed.has(kstr):
					island_mgr.npc_keepsakes_claimed.append(kstr)
	if island_mgr.get("tool_enchantments") is Array:
		island_mgr.tool_enchantments.clear()
		var raw_enc: Variant = world_d.get("tool_enchantments", [])
		if raw_enc is Array:
			for ev in raw_enc:
				var es: String = String(ev)
				if not es.is_empty() and not island_mgr.tool_enchantments.has(es):
					island_mgr.tool_enchantments.append(es)
	if island_mgr.has_signal("visitor_state_changed"):
		island_mgr.visitor_state_changed.emit()
	if island_mgr.has_signal("tool_enchantments_changed"):
		island_mgr.tool_enchantments_changed.emit()

	if island_mgr.get("scout_balloons_unlocked") != null:
		island_mgr.set("scout_balloons_unlocked", clampi(int(world_d.get("scout_balloons_unlocked", 0)), 0, 3))
	if island_mgr.get("scout_missions") is Dictionary:
		island_mgr.scout_missions.clear()
		var raw_sm: Variant = world_d.get("scout_missions", {})
		if raw_sm is Dictionary:
			for sk in (raw_sm as Dictionary).keys():
				if (raw_sm as Dictionary)[sk] is Dictionary:
					island_mgr.scout_missions[String(sk)] = ((raw_sm as Dictionary)[sk] as Dictionary).duplicate(true)
	if island_mgr.has_signal("scout_fleet_changed"):
		island_mgr.scout_fleet_changed.emit()

	if island_mgr.get("grafted_satellites") is Array:
		island_mgr.grafted_satellites.clear()
		var raw_sat: Variant = world_d.get("grafted_satellites", [])
		if raw_sat is Array:
			for sv in raw_sat:
				var sstr: String = String(sv)
				if not sstr.is_empty() and not island_mgr.grafted_satellites.has(sstr):
					island_mgr.grafted_satellites.append(sstr)
	if island_mgr.get("hot_spring_used_day") != null:
		island_mgr.set("hot_spring_used_day", maxi(0, int(world_d.get("hot_spring_used_day", 0))))
	if island_mgr.has_signal("satellites_changed"):
		island_mgr.satellites_changed.emit()

	if island_mgr.get("lantern_wish_id") != null:
		island_mgr.set("lantern_wish_id", StringName(String(world_d.get("lantern_wish_id", ""))))
	if island_mgr.get("lantern_wish_color") != null:
		island_mgr.set("lantern_wish_color", String(world_d.get("lantern_wish_color", "gold")))
	if island_mgr.get("lantern_wish_expire_day") != null:
		island_mgr.set("lantern_wish_expire_day", maxi(0, int(world_d.get("lantern_wish_expire_day", 0))))
	if island_mgr.has_signal("night_market_changed"):
		island_mgr.night_market_changed.emit()

	# 3. Restore InventoryManager
	inv_mgr.coins = maxi(0, int(inv_d.get("coins", 100)))
	inv_mgr.selected_hotbar_index = clampi(int(inv_d.get("selected_hotbar_index", 0)), 0, inv_mgr.HOTBAR_SLOT_COUNT - 1)
	inv_mgr.tool_tiers.clear()
	var raw_tiers: Variant = inv_d.get("tool_tiers", {})
	if raw_tiers is Dictionary:
		for tk in (raw_tiers as Dictionary).keys():
			inv_mgr.tool_tiers[StringName(String(tk))] = int((raw_tiers as Dictionary)[tk])

	inv_mgr.bag_slots.clear()
	var raw_bag: Variant = inv_d.get("bag_slots", [])
	for i in range(inv_mgr.BAG_SLOT_COUNT):
		if raw_bag is Array and i < (raw_bag as Array).size() and (raw_bag as Array)[i] is Dictionary:
			inv_mgr.bag_slots.append(Dictionary((raw_bag as Array)[i]).duplicate(true))
		else:
			inv_mgr.bag_slots.append({})

	inv_mgr.storage_slots.clear()
	var raw_storage: Variant = inv_d.get("storage_slots", [])
	for i in range(inv_mgr.STORAGE_SLOT_COUNT):
		if raw_storage is Array and i < (raw_storage as Array).size() and (raw_storage as Array)[i] is Dictionary:
			inv_mgr.storage_slots.append(Dictionary((raw_storage as Array)[i]).duplicate(true))
		else:
			inv_mgr.storage_slots.append({})

	inv_mgr.chest_storages.clear()
	var raw_chests: Variant = inv_d.get("chest_storages", {})
	if raw_chests is Dictionary:
		for cid in (raw_chests as Dictionary).keys():
			var raw_arr: Variant = (raw_chests as Dictionary)[cid]
			var norm: Array[Dictionary] = []
			for i in range(inv_mgr.STORAGE_SLOT_COUNT):
				if raw_arr is Array and i < (raw_arr as Array).size() and (raw_arr as Array)[i] is Dictionary:
					norm.append(Dictionary((raw_arr as Array)[i]).duplicate(true))
				else:
					norm.append({})
			inv_mgr.chest_storages[String(cid)] = norm

	inv_mgr.discovered_items.clear()
	var raw_disc_items: Variant = inv_d.get("discovered_items", {})
	if raw_disc_items is Dictionary:
		for ik in (raw_disc_items as Dictionary).keys():
			inv_mgr.discovered_items[StringName(String(ik))] = int((raw_disc_items as Dictionary)[ik])
	# Backfill discovered items from existing bag/storage for older saves
	for slot in inv_mgr.bag_slots:
		var sid: StringName = StringName(slot.get("item_id", ""))
		if sid != &"" and not inv_mgr.discovered_items.has(sid):
			inv_mgr.discovered_items[sid] = maxi(1, int(slot.get("count", 1)))
	for slot in inv_mgr.storage_slots:
		var sid: StringName = StringName(slot.get("item_id", ""))
		if sid != &"" and not inv_mgr.discovered_items.has(sid):
			inv_mgr.discovered_items[sid] = maxi(1, int(slot.get("count", 1)))

	inv_mgr.crafted_recipes.clear()
	var raw_crafted: Variant = inv_d.get("crafted_recipes", {})
	if raw_crafted is Dictionary:
		for rk in (raw_crafted as Dictionary).keys():
			inv_mgr.crafted_recipes[StringName(String(rk))] = int((raw_crafted as Dictionary)[rk])

	inv_mgr.inventory_changed.emit()
	inv_mgr.storage_changed.emit()
	inv_mgr.collection_updated.emit()
	inv_mgr.coins_changed.emit(inv_mgr.coins)
	inv_mgr.hotbar_slot_changed.emit(inv_mgr.selected_hotbar_index)

	# 4. Restore GameManager current island, farm name & player position
	if game_mgr != null:
		if game_mgr.get("farm_name") != null:
			var saved_fn: String = String(world_d.get("farm_name", "Nông Trại Skyanchor")).strip_edges()
			game_mgr.set("farm_name", saved_fn if not saved_fn.is_empty() else "Nông Trại Skyanchor")
		if game_mgr.has_method("set_player_outfit"):
			var saved_outfit: StringName = StringName(String(world_d.get("player_outfit_id", "default")))
			if not bool(game_mgr.call("set_player_outfit", saved_outfit)):
				game_mgr.call("set_player_outfit", &"default")
		var saved_island: String = String(world_d.get("current_island_id", "home"))
		if island_mgr.get_instance(saved_island) != null:
			game_mgr.current_island_id = saved_island
		else:
			game_mgr.current_island_id = "home"
		if game_mgr.get("energy") != null:
			var saved_e: int = clampi(int(world_d.get("energy", 100)), 0, 100)
			game_mgr.set("energy", saved_e)
			if game_mgr.has_signal("energy_changed"):
				game_mgr.energy_changed.emit(saved_e, int(game_mgr.get("max_energy")))
		if game_mgr.get("hp") != null:
			var saved_hp: int = clampi(int(world_d.get("hp", 100)), 1, 100)
			game_mgr.set("hp", saved_hp)
			if game_mgr.has_signal("hp_changed"):
				game_mgr.hp_changed.emit(saved_hp, int(game_mgr.get("max_hp")))
		if bool(world_d.get("has_player_pos", false)):
			game_mgr.has_saved_player_pos = true
			game_mgr.saved_player_pos = Vector2(
				float(world_d.get("player_x", 0.0)),
				float(world_d.get("player_y", 0.0))
			)
		else:
			game_mgr.has_saved_player_pos = false

	return true


func save_game(slot: String = "") -> Dictionary:
	var target_slot: String = active_slot if slot.is_empty() else slot
	if SAVE_SLOTS.has(target_slot):
		active_slot = target_slot
	var time_mgr: Node = get_node_or_null("/root/TimeManager")
	var inv_mgr: Node = get_node_or_null("/root/InventoryManager")
	var island_mgr: Node = get_node_or_null("/root/IslandManager")
	var game_mgr: Node = get_node_or_null("/root/GameManager")
	if time_mgr == null or inv_mgr == null or island_mgr == null:
		return { "ok": false, "error": "Thiếu Autoload quản lý trạng thái." }

	var payload: Dictionary = build_snapshot_from_managers(time_mgr, inv_mgr, island_mgr, game_mgr)
	var res: Dictionary = write_atomic_json(SAVE_DIR, target_slot, payload)
	if bool(res.get("ok", false)):
		save_completed.emit(target_slot)
	else:
		save_failed.emit(target_slot, String(res.get("error", "Lỗi lưu game.")))
	return res


func load_game(slot: String = "") -> Dictionary:
	var target_slot: String = active_slot if slot.is_empty() else slot
	var time_mgr: Node = get_node_or_null("/root/TimeManager")
	var inv_mgr: Node = get_node_or_null("/root/InventoryManager")
	var island_mgr: Node = get_node_or_null("/root/IslandManager")
	var game_mgr: Node = get_node_or_null("/root/GameManager")
	if time_mgr == null or inv_mgr == null or island_mgr == null:
		return { "ok": false, "error": "Thiếu Autoload quản lý trạng thái." }

	var read_res: Dictionary = read_safe_json(SAVE_DIR, target_slot)
	if not bool(read_res.get("ok", false)):
		var err_msg: String = String(read_res.get("error", "Lỗi tải file lưu."))
		load_failed.emit(target_slot, err_msg)
		return read_res

	var applied: bool = apply_snapshot_to_managers(read_res["data"] as Dictionary, time_mgr, inv_mgr, island_mgr, game_mgr)
	if not applied:
		var err2: String = "Không thể áp dụng dữ liệu lưu."
		load_failed.emit(target_slot, err2)
		return { "ok": false, "error": err2 }

	if SAVE_SLOTS.has(target_slot):
		active_slot = target_slot
	var recovered: bool = bool(read_res.get("recovered_from_backup", false))
	load_completed.emit(target_slot, recovered)
	return {
		"ok": true,
		"slot": target_slot,
		"recovered_from_backup": recovered,
		"message": String(read_res.get("message", "")),
	}
