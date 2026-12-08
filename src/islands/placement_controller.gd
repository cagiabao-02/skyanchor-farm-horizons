class_name PlacementController
extends Node2D
## Manages placing, removing, and persisting functional buildings and basic decor
## into IslandInstance.buildings on HomeIsland and permanently ANCHORED islands.

signal chest_interacted()

const FENCE_TILESET_TEX: Texture2D = preload("res://assets/tilesets/fences.png")
## 4-bit autotile mask (N=1, E=2, S=4, W=8) -> atlas cell in fences.png (4x4 of 16x16)
const FENCE_MASK_TO_CELL: Dictionary = {
	0: Vector2i(0, 3),
	1: Vector2i(0, 2),
	2: Vector2i(1, 3),
	3: Vector2i(1, 2),
	4: Vector2i(0, 0),
	5: Vector2i(0, 1),
	6: Vector2i(1, 0),
	7: Vector2i(1, 1),
	8: Vector2i(3, 3),
	9: Vector2i(3, 2),
	10: Vector2i(2, 3),
	11: Vector2i(2, 2),
	12: Vector2i(3, 0),
	13: Vector2i(3, 1),
	14: Vector2i(2, 0),
	15: Vector2i(2, 1),
}

const PLACEABLE_SPECS: Dictionary = {
	&"placeable_chest": {
		"tex": "res://assets/sprites/resources/chests/chest_oak.png",
		"region": Rect2(0, 0, 32, 32),
		"offset": Vector2(0, -10),
		"solid": true,
		"col_size": Vector2(14, 12),
		"z_index": 0,
		"is_chest": true,
	},
	&"decor_fence": {
		"tex": "res://assets/tilesets/fences.png",
		"region": Rect2(0, 48, 16, 16),
		"offset": Vector2(0, 0),
		"solid": true,
		"col_size": Vector2(14, 12),
		"z_index": 0,
		"is_chest": false,
		"is_fence": true,
	},
	&"decor_path": {
		"tex": "res://assets/sprites/items/decor_path.png",
		"region": Rect2(),
		"offset": Vector2(0, 0),
		"solid": false,
		"col_size": Vector2.ZERO,
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_campfire": {
		"tex": "res://assets/sprites/items/decor_campfire.png",
		"region": Rect2(),
		"offset": Vector2(0, -2),
		"solid": true,
		"col_size": Vector2(12, 10),
		"z_index": 0,
		"is_chest": false,
		"station_type": RecipeData.StationType.CAMPFIRE,
		"glow_night": true,
		"glow_color": Color(1.0, 0.72, 0.34, 1.0),
		"glow_scale": 1.35,
		"glow_offset": Vector2(0, -3),
	},
	&"decor_lantern": {
		"tex": "res://assets/sprites/items/decor_lantern.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(10, 8),
		"z_index": 0,
		"is_chest": false,
		"glow_night": true,
		"glow_color": Color(1.0, 0.90, 0.54, 1.0),
		"glow_scale": 1.45,
		"glow_offset": Vector2(0, -8),
	},
	&"decor_bench": {
		"tex": "res://assets/sprites/items/decor_bench.png",
		"region": Rect2(),
		"offset": Vector2(0, -2),
		"solid": true,
		"col_size": Vector2(14, 10),
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_flower_pot": {
		"tex": "res://assets/sprites/items/decor_flower_pot.png",
		"region": Rect2(),
		"offset": Vector2(0, -2),
		"solid": true,
		"col_size": Vector2(10, 8),
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_signpost": {
		"tex": "res://assets/sprites/buildings/wooden_sign.png",
		"region": Rect2(),
		"offset": Vector2(0, -3),
		"solid": true,
		"col_size": Vector2(10, 8),
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_flower_bed": {
		"tex": "res://assets/sprites/items/decor_flower_bed.png",
		"region": Rect2(),
		"offset": Vector2(0, 0),
		"solid": false,
		"col_size": Vector2.ZERO,
		"z_index": 0,
		"is_chest": false,
	},
	&"station_workbench": {
		"tex": "res://assets/sprites/buildings/station_workbench.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(16, 12),
		"z_index": 0,
		"is_chest": false,
		"station_type": RecipeData.StationType.WORKBENCH,
	},
	&"station_furnace": {
		"tex": "res://assets/sprites/buildings/station_furnace.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(16, 12),
		"z_index": 0,
		"is_chest": false,
		"station_type": RecipeData.StationType.FURNACE,
	},
	&"station_upgrade_bench": {
		"tex": "res://assets/sprites/buildings/station_upgrade_bench.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(16, 12),
		"z_index": 0,
		"is_chest": false,
		"station_type": RecipeData.StationType.UPGRADE_BENCH,
	},
	&"station_cheese_press": {
		"tex": "res://assets/sprites/buildings/station_cheese_press.png",
		"region": Rect2(),
		"offset": Vector2(0, -5),
		"solid": true,
		"col_size": Vector2(14, 10),
		"z_index": 0,
		"is_chest": false,
		"artisan_input": &"animal_milk",
		"artisan_output": &"artisan_cheese",
		"artisan_minutes": 180,
	},
	&"station_mayo_maker": {
		"tex": "res://assets/sprites/buildings/station_mayo_maker.png",
		"region": Rect2(),
		"offset": Vector2(0, -5),
		"solid": true,
		"col_size": Vector2(14, 10),
		"z_index": 0,
		"is_chest": false,
		"artisan_input": &"animal_egg",
		"artisan_output": &"artisan_mayo",
		"artisan_minutes": 120,
	},
	&"decor_sky_trophy": {
		"tex": "res://assets/sprites/props/decor_sky_trophy.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(12, 8),
		"z_index": 0,
		"is_chest": false,
		"glow_night": true,
		"glow_color": Color(1.0, 0.90, 0.50, 1.0),
		"glow_scale": 1.15,
		"glow_offset": Vector2(0, -5),
	},
	&"decor_wind_lantern": {
		"tex": "res://assets/sprites/items/decor_wind_lantern.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(10, 8),
		"z_index": 0,
		"is_chest": false,
		"glow_night": true,
		"glow_color": Color(0.96, 0.84, 1.0, 1.0),
		"glow_scale": 1.65,
		"glow_offset": Vector2(0, -7),
	},
	&"decor_cloud_rug": {
		"tex": "res://assets/sprites/items/decor_cloud_rug.png",
		"region": Rect2(),
		"offset": Vector2(0, 0),
		"solid": false,
		"col_size": Vector2.ZERO,
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_tea_table": {
		"tex": "res://assets/sprites/items/decor_tea_table.png",
		"region": Rect2(),
		"offset": Vector2(0, -2),
		"solid": true,
		"col_size": Vector2(14, 10),
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_bookshelf": {
		"tex": "res://assets/sprites/items/decor_bookshelf.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(14, 10),
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_indoor_plant": {
		"tex": "res://assets/sprites/items/decor_indoor_plant.png",
		"region": Rect2(),
		"offset": Vector2(0, -3),
		"solid": true,
		"col_size": Vector2(10, 8),
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_display_shelf": {
		"tex": "res://assets/sprites/items/decor_display_shelf.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(12, 10),
		"z_index": 0,
		"is_chest": false,
		"glow_night": true,
		"glow_color": Color(0.96, 0.88, 0.56, 1.0),
		"glow_scale": 1.05,
		"glow_offset": Vector2(0, -6),
	},
	&"decor_cloud_painting": {
		"tex": "res://assets/sprites/items/decor_cloud_painting.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": false,
		"col_size": Vector2.ZERO,
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_aurora_tapestry": {
		"tex": "res://assets/sprites/items/decor_aurora_tapestry.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": false,
		"col_size": Vector2.ZERO,
		"z_index": 0,
		"is_chest": false,
		"glow_night": true,
		"glow_color": Color(0.62, 0.94, 0.86, 1.0),
		"glow_scale": 1.0,
		"glow_offset": Vector2(0, -4),
	},
	&"decor_sky_easel": {
		"tex": "res://assets/sprites/items/decor_sky_easel.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(10, 8),
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_keepsake_pip": {
		"tex": "res://assets/sprites/items/decor_keepsake_pip.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(10, 8),
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_keepsake_timay": {
		"tex": "res://assets/sprites/items/decor_keepsake_timay.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(10, 8),
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_keepsake_lumi": {
		"tex": "res://assets/sprites/items/decor_keepsake_lumi.png",
		"region": Rect2(),
		"offset": Vector2(0, -3),
		"solid": true,
		"col_size": Vector2(10, 8),
		"z_index": 0,
		"is_chest": false,
	},
	&"decor_keepsake_bram": {
		"tex": "res://assets/sprites/items/decor_keepsake_bram.png",
		"region": Rect2(),
		"offset": Vector2(0, -4),
		"solid": true,
		"col_size": Vector2(10, 8),
		"z_index": 0,
		"is_chest": false,
		"glow_night": true,
		"glow_color": Color(0.68, 0.92, 0.96, 1.0),
		"glow_scale": 1.0,
		"glow_offset": Vector2(0, -5),
	},
}

var buildable_rect: Rect2i = Rect2i(1, 1, 18, 10)
var extra_buildable_rects: Array[Rect2i] = []
var _entities_parent: Node2D = null
var _floor_parent: Node2D = null
var _island_instance: IslandInstance = null
var _placed_nodes: Dictionary = {} # Vector2i -> Node2D
var _placed_sprites: Dictionary = {} # Vector2i -> Sprite2D
var _placed_ids: Dictionary = {} # Vector2i -> StringName
var _artisan_badges: Dictionary = {} # Vector2i -> Label
var _glow_entries: Array[Dictionary] = [] # { "sprite": Sprite2D, "color": Color, "base_scale": float, "phase": float }
var _glow_time: float = 0.0
var _blocked_checker: Callable

static var _shared_glow_tex: GradientTexture2D = null
static var _shared_add_mat: CanvasItemMaterial = null


static func compute_night_glow_alpha(minutes_in_day: int) -> float:
	# Smooth warm glow ramp: 17:00 (1020) -> 20:00 (1200) ramps 0.0 -> 1.0;
	# stays 1.0 through night (20:00..01:00); gentle dawn fade 06:00..07:00.
	if minutes_in_day >= 1200:
		return 1.0
	if minutes_in_day >= 1020:
		return clampf(float(minutes_in_day - 1020) / 180.0, 0.0, 1.0)
	if minutes_in_day <= 420:
		return clampf(float(420 - minutes_in_day) / 60.0, 0.0, 0.65)
	return 0.0


static func _get_glow_texture() -> GradientTexture2D:
	if _shared_glow_tex == null:
		var g: Gradient = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 0.78),
			Color(1.0, 0.92, 0.72, 0.30),
			Color(1.0, 0.85, 0.55, 0.0),
		])
		var gt: GradientTexture2D = GradientTexture2D.new()
		gt.gradient = g
		gt.width = 64
		gt.height = 64
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		_shared_glow_tex = gt
	return _shared_glow_tex


static func _get_add_material() -> CanvasItemMaterial:
	if _shared_add_mat == null:
		var m: CanvasItemMaterial = CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_shared_add_mat = m
	return _shared_add_mat


func _process(delta: float) -> void:
	_glow_time += delta
	var tm: Node = get_node_or_null("/root/TimeManager")
	var cur_day: int = int(tm.get("day")) if (tm != null and tm.get("day") != null) else 1
	var mins: int = int(tm.get("minutes_in_day")) if (tm != null and tm.get("minutes_in_day") != null) else 720
	if not _glow_entries.is_empty():
		var night_alpha: float = compute_night_glow_alpha(mins)
		var ism_glow: Node = get_node_or_null("/root/IslandManager")
		var crystal_synergy_on: bool = ism_glow != null and ism_glow.has_method("has_active_synergy") and bool(ism_glow.call("has_active_synergy", &"special_anchorable_island"))
		for i in range(_glow_entries.size() - 1, -1, -1):
			var entry: Dictionary = _glow_entries[i]
			var raw_spr: Variant = entry.get("sprite", null)
			if not is_instance_valid(raw_spr):
				_glow_entries.remove_at(i)
				continue
			var g_spr: Sprite2D = raw_spr as Sprite2D
			if g_spr == null:
				_glow_entries.remove_at(i)
				continue
			if bool(entry.get("requires_crystal_synergy", false)) and not crystal_synergy_on:
				g_spr.visible = false
				continue
			if night_alpha <= 0.01:
				g_spr.visible = false
				continue
			g_spr.visible = true
			var phase: float = float(entry["phase"])
			var flicker: float = 1.0 + sin(_glow_time * 5.2 + phase) * 0.06 + sin(_glow_time * 11.7 + phase * 1.7) * 0.03
			var base_s: float = float(entry["base_scale"])
			g_spr.scale = Vector2(base_s * flicker, base_s * flicker)
			var col: Color = entry["color"] as Color
			g_spr.modulate = Color(col.r, col.g, col.b, clampf(night_alpha * 0.68 * flicker, 0.0, 0.85))

	# Update Artisan Machine wobble & ready star badges
	for cell_v in _artisan_badges.keys().duplicate():
		var cell: Vector2i = cell_v as Vector2i
		var raw_badge: Variant = _artisan_badges.get(cell, null)
		if not is_instance_valid(raw_badge):
			_artisan_badges.erase(cell)
			continue
		var badge: Label = raw_badge as Label
		var raw_pspr: Variant = _placed_sprites.get(cell, null)
		var spr: Sprite2D = (raw_pspr as Sprite2D) if is_instance_valid(raw_pspr) else null
		if badge == null:
			continue
		var b_entry: Dictionary = _get_building_entry(cell)
		var proc: Variant = b_entry.get("processing", null)
		if not (proc is Dictionary) or (proc as Dictionary).is_empty():
			badge.visible = false
			if spr != null and is_instance_valid(spr):
				spr.scale = Vector2.ONE
		elif is_artisan_ready(cell, cur_day, mins):
			badge.text = "★"
			badge.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34, 1.0))
			badge.position.y = -24.0 + sin(_glow_time * 4.0) * 1.5
			badge.visible = true
			if spr != null and is_instance_valid(spr):
				spr.scale = Vector2.ONE
		else:
			badge.text = "…"
			badge.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82, 0.95))
			badge.position.y = -22.0
			badge.visible = true
			if spr != null and is_instance_valid(spr):
				var wob: float = sin(_glow_time * 9.0 + float(cell.x)) * 0.06
				spr.scale = Vector2(1.0 + wob, 1.0 - wob)


static func is_placeable_item(item_id: StringName) -> bool:
	return PLACEABLE_SPECS.has(item_id)


func setup(
	entities_parent: Node2D,
	floor_parent: Node2D,
	area: Rect2i,
	instance: IslandInstance,
	blocked_checker: Callable = Callable()
) -> void:
	_entities_parent = entities_parent
	_floor_parent = floor_parent
	buildable_rect = area
	_island_instance = instance
	_blocked_checker = blocked_checker
	load_from_instance(instance)


func is_island_buildable() -> bool:
	if _island_instance == null:
		return false
	return _island_instance.state == IslandInstance.IslandState.ANCHORED


func has_placed_at(cell: Vector2i) -> bool:
	return _placed_ids.has(cell)


func get_placed_item_id(cell: Vector2i) -> StringName:
	return _placed_ids.get(cell, &"") as StringName


func is_placed_chest_at(cell: Vector2i) -> bool:
	var item_id: StringName = get_placed_item_id(cell)
	if item_id == &"" or not PLACEABLE_SPECS.has(item_id):
		return false
	return bool(PLACEABLE_SPECS[item_id].get("is_chest", false))


func get_chest_id_at(cell: Vector2i) -> String:
	var prefix: String = _island_instance.instance_id if _island_instance != null else "chest"
	return "%s:%d,%d" % [prefix, cell.x, cell.y]


func get_placed_station_type(cell: Vector2i) -> int:
	var item_id: StringName = get_placed_item_id(cell)
	if item_id == &"" or not PLACEABLE_SPECS.has(item_id):
		return -1
	var spec: Dictionary = PLACEABLE_SPECS[item_id]
	if spec.has("station_type"):
		return int(spec["station_type"])
	return -1


func is_artisan_machine_at(cell: Vector2i) -> bool:
	var item_id: StringName = get_placed_item_id(cell)
	if item_id == &"" or not PLACEABLE_SPECS.has(item_id):
		return false
	return PLACEABLE_SPECS[item_id].has("artisan_input")


func _get_building_entry(cell: Vector2i) -> Dictionary:
	if _island_instance == null:
		return {}
	for b in _island_instance.buildings:
		if b is Dictionary and int((b as Dictionary).get("x", -9999)) == cell.x and int((b as Dictionary).get("y", -9999)) == cell.y:
			return b as Dictionary
	return {}


func is_artisan_ready(cell: Vector2i, day: int = -1, mins: int = -1) -> bool:
	var b: Dictionary = _get_building_entry(cell)
	var proc: Variant = b.get("processing", null)
	if not (proc is Dictionary) or (proc as Dictionary).is_empty():
		return false
	var pd: Dictionary = proc as Dictionary
	var d: int = day if day > 0 else TimeManager.day
	var m: int = mins if mins >= 0 else TimeManager.minutes_in_day
	var r_day: int = int(pd.get("ready_day", 1))
	var r_min: int = int(pd.get("ready_minute", 0))
	return d > r_day or (d == r_day and m >= r_min)


func interact_artisan(cell: Vector2i, day: int = -1, mins: int = -1) -> Dictionary:
	if not is_artisan_machine_at(cell):
		return { "ok": false, "message": "" }
	var item_id: StringName = get_placed_item_id(cell)
	var spec: Dictionary = PLACEABLE_SPECS[item_id]
	var in_id: StringName = spec["artisan_input"] as StringName
	var out_id: StringName = spec["artisan_output"] as StringName
	var dur_mins: int = int(spec.get("artisan_minutes", 120))
	var ism_art: Node = get_node_or_null("/root/IslandManager") if is_inside_tree() else null
	var speed_mult: float = float(ism_art.call("get_artisan_speed_multiplier")) if (ism_art != null and ism_art.has_method("get_artisan_speed_multiplier")) else 1.0
	if speed_mult > 1.0:
		dur_mins = maxi(15, int(round(float(dur_mins) / speed_mult)))
	var machine_data: ItemData = InventoryManager.get_item_data(item_id)
	var in_data: ItemData = InventoryManager.get_item_data(in_id)
	var out_data: ItemData = InventoryManager.get_item_data(out_id)
	var machine_name: String = machine_data.display_name if machine_data != null else String(item_id)
	var in_name: String = in_data.display_name if in_data != null else String(in_id)
	var out_name: String = out_data.display_name if out_data != null else String(out_id)

	var d: int = day if day > 0 else TimeManager.day
	var m: int = mins if mins >= 0 else TimeManager.minutes_in_day
	var b: Dictionary = _get_building_entry(cell)
	if b.is_empty():
		return { "ok": false, "message": "" }

	var proc: Variant = b.get("processing", null)
	if proc is Dictionary and not (proc as Dictionary).is_empty():
		var pd: Dictionary = proc as Dictionary
		if is_artisan_ready(cell, d, m):
			var ready_out: StringName = StringName(pd.get("output_id", String(out_id)))
			if not InventoryManager.can_add_item(ready_out, 1):
				InventoryManager.inventory_full.emit(ready_out)
				return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước khi thu %s." % out_name }
			InventoryManager.add_item(ready_out, 1)
			b.erase("processing")
			if is_inside_tree():
				var qm_art: Node = get_node_or_null("/root/QuestManager")
				if qm_art != null:
					qm_art.call("record_action", "artisan_collected", 1)
			return { "ok": true, "collected": true, "item_id": ready_out, "message": "Thu được +1 %s!" % out_name }
		var rem_mins: int = maxi(5, int(pd.get("ready_minute", m)) - m)
		if int(pd.get("ready_day", d)) > d:
			return { "ok": true, "busy": true, "message": "%s đang ủ %s (xong vào sáng mai)..." % [machine_name, out_name] }
		return { "ok": true, "busy": true, "message": "%s đang ủ %s (còn ~%d phút)..." % [machine_name, out_name, rem_mins] }

	var held_idx: int = InventoryManager.selected_hotbar_index
	var held_slot: Dictionary = (
		InventoryManager.bag_slots[held_idx]
		if (held_idx >= 0 and held_idx < InventoryManager.bag_slots.size())
		else {}
	)
	var held_id: StringName = StringName(held_slot.get("item_id", ""))
	var held_count: int = int(held_slot.get("count", 0))
	if held_id != in_id or held_count < 1:
		return { "ok": false, "message": "Hãy cầm %s trên tay để cho vào %s." % [in_name, machine_name] }

	if not InventoryManager.consume_from_slot(held_idx, 1):
		return { "ok": false, "message": "Hãy cầm %s trên tay để cho vào %s." % [in_name, machine_name] }
	var ready_day: int = d
	var ready_min: int = m + dur_mins
	if ready_min >= TimeManager.DAY_LIMIT_MINUTES:
		ready_day = d + 1
		ready_min = TimeManager.START_MINUTES
	b["processing"] = {
		"output_id": String(out_id),
		"ready_day": ready_day,
		"ready_minute": ready_min,
	}
	var hrs_text: String = "%d giờ" % maxi(1, int(dur_mins / 60)) if dur_mins >= 60 else "%d phút" % dur_mins
	var speed_tag: String = " (Cộng hưởng Tinh Thể x2!)" if speed_mult > 1.0 else ""
	return {
		"ok": true,
		"started": true,
		"item_id": in_id,
		"duration_minutes": dur_mins,
		"message": "Đã cho %s vào %s! Xong sau %s.%s" % [in_name, machine_name, hrs_text, speed_tag],
	}


func add_buildable_rect(rect: Rect2i) -> void:
	if not extra_buildable_rects.has(rect):
		extra_buildable_rects.append(rect)


func is_cell_in_buildable_area(cell: Vector2i) -> bool:
	if buildable_rect.has_point(cell):
		return true
	for r in extra_buildable_rects:
		if r.has_point(cell):
			return true
	return false


func can_place_at(cell: Vector2i, item_id: StringName, player_cell: Vector2i = Vector2i(-999, -999)) -> Dictionary:
	if not is_placeable_item(item_id):
		return { "allowed": false, "reason": "Vật phẩm này không thể đặt xuống đất." }
	if not is_island_buildable():
		return { "allowed": false, "reason": "Chỉ có thể đặt công trình/trang trí trên Đảo Nhà hoặc Đảo đã Neo!" }
	if not is_cell_in_buildable_area(cell):
		return { "allowed": false, "reason": "Ô này nằm ngoài phạm vi đất có thể đặt." }
	if _placed_ids.has(cell):
		return { "allowed": false, "reason": "Ô này đã có công trình/trang trí rồi." }
	var spec: Dictionary = PLACEABLE_SPECS[item_id]
	if bool(spec.get("solid", true)) and cell == player_cell:
		return { "allowed": false, "reason": "Không thể đặt đè lên vị trí nhân vật đang đứng." }
	if _blocked_checker.is_valid() and bool(_blocked_checker.call(cell)):
		return { "allowed": false, "reason": "Ô này đang bị vướng vật cản hoặc đất trồng." }
	return { "allowed": true, "reason": "" }


func try_place(cell: Vector2i, item_id: StringName, slot_index: int, player_cell: Vector2i = Vector2i(-999, -999)) -> Dictionary:
	var check: Dictionary = can_place_at(cell, item_id, player_cell)
	if not bool(check.get("allowed", false)):
		return { "ok": false, "message": String(check.get("reason", "Không thể đặt ở đây.")) }

	if not InventoryManager.consume_from_slot(slot_index, 1):
		return { "ok": false, "message": "Không còn vật phẩm để đặt." }

	_spawn_placed_node(cell, item_id)
	_sync_cell_to_instance(cell, item_id)
	var data: ItemData = InventoryManager.get_item_data(item_id)
	var label: String = data.display_name if data != null else String(item_id)
	return { "ok": true, "message": "Đã đặt %s!" % label, "item_id": item_id }


func try_remove(cell: Vector2i) -> Dictionary:
	if not _placed_ids.has(cell):
		return { "ok": false, "message": "" }
	var item_id: StringName = _placed_ids[cell] as StringName
	var removing_chest: bool = is_placed_chest_at(cell)
	var chest_id: String = get_chest_id_at(cell) if removing_chest else ""
	if removing_chest and not InventoryManager.is_chest_empty(chest_id):
		return { "ok": false, "message": "Rương vẫn còn vật phẩm bên trong! Hãy lấy hết đồ ra trước khi thu hồi." }
	if is_artisan_machine_at(cell):
		var b_chk: Dictionary = _get_building_entry(cell)
		var p_chk: Variant = b_chk.get("processing", null)
		if p_chk is Dictionary and not (p_chk as Dictionary).is_empty():
			return { "ok": false, "message": "Máy đang chế biến hoặc còn thành phẩm! Hãy thu hoạch xong trước khi thu hồi." }
	if not InventoryManager.can_add_item(item_id, 1):
		InventoryManager.inventory_full.emit(item_id)
		return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước khi thu hồi." }

	InventoryManager.add_item(item_id, 1)
	if removing_chest:
		InventoryManager.remove_chest_storage(chest_id)
	_despawn_placed_node(cell)
	_erase_cell_from_instance(cell)
	var data: ItemData = InventoryManager.get_item_data(item_id)
	var label: String = data.display_name if data != null else String(item_id)
	return { "ok": true, "message": "Đã thu hồi %s về túi!" % label, "item_id": item_id }


func get_cell_prompt(cell: Vector2i) -> String:
	if not _placed_ids.has(cell):
		return ""
	var item_id: StringName = _placed_ids[cell] as StringName
	var data: ItemData = InventoryManager.get_item_data(item_id)
	var label: String = data.display_name if data != null else String(item_id)
	if is_artisan_machine_at(cell):
		var spec: Dictionary = PLACEABLE_SPECS[item_id]
		var in_d: ItemData = InventoryManager.get_item_data(spec["artisan_input"] as StringName)
		var out_d: ItemData = InventoryManager.get_item_data(spec["artisan_output"] as StringName)
		var in_nm: String = in_d.display_name if in_d != null else String(spec["artisan_input"])
		var out_nm: String = out_d.display_name if out_d != null else String(spec["artisan_output"])
		var b: Dictionary = _get_building_entry(cell)
		var proc: Variant = b.get("processing", null)
		if proc is Dictionary and not (proc as Dictionary).is_empty():
			if is_artisan_ready(cell):
				return "[Chuột phải] Thu %s từ %s!" % [out_nm, label]
			return "%s đang ủ %s..." % [label, out_nm]
		return "[Cầm %s + Chuột phải] Cho vào %s • [Rìu/Cuốc chim] Thu hồi" % [in_nm, label]
	if is_placed_chest_at(cell) or get_placed_station_type(cell) >= 0:
		return "[Chuột phải] Mở %s • [Rìu/Cuốc chim] Thu hồi" % label
	return "[Chuột phải] Thu hồi %s" % label


func load_from_instance(instance: IslandInstance) -> void:
	for cell in _placed_nodes.keys():
		var n: Node = _placed_nodes[cell] as Node
		if is_instance_valid(n):
			n.queue_free()
	_placed_nodes.clear()
	_placed_sprites.clear()
	_placed_ids.clear()
	_artisan_badges.clear()
	_glow_entries.clear()

	_island_instance = instance
	if instance == null:
		return
	for entry in instance.buildings:
		var cell: Vector2i = Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0)))
		var item_id: StringName = StringName(entry.get("item_id", ""))
		if is_placeable_item(item_id):
			_spawn_placed_node(cell, item_id)
	for cell in _placed_ids.keys():
		if _placed_ids[cell] == &"decor_fence":
			_update_single_fence_sprite(cell as Vector2i)


func _spawn_placed_node(cell: Vector2i, item_id: StringName) -> void:
	if _placed_nodes.has(cell):
		_despawn_placed_node(cell)

	var spec: Dictionary = PLACEABLE_SPECS[item_id]
	var tex: Texture2D = load(String(spec["tex"])) as Texture2D
	var is_solid: bool = bool(spec.get("solid", true))
	var node: Node2D = StaticBody2D.new() if is_solid else Node2D.new()
	node.name = "Placed_%s_%d_%d" % [String(item_id), cell.x, cell.y]
	node.position = GridConstants.cell_to_world_center(cell)
	node.z_index = int(spec.get("z_index", 0))

	var spr: Sprite2D = Sprite2D.new()
	spr.texture = tex
	var reg: Rect2 = spec.get("region", Rect2()) as Rect2
	if reg.size != Vector2.ZERO:
		spr.region_enabled = true
		spr.region_rect = reg
	spr.offset = spec.get("offset", Vector2.ZERO) as Vector2
	node.add_child(spr)

	if bool(spec.get("glow_night", false)):
		var glow_spr: Sprite2D = Sprite2D.new()
		glow_spr.name = "NightGlow"
		glow_spr.texture = _get_glow_texture()
		glow_spr.material = _get_add_material()
		glow_spr.position = spec.get("glow_offset", Vector2.ZERO) as Vector2
		glow_spr.z_index = 12
		glow_spr.visible = false
		node.add_child(glow_spr)
		_glow_entries.append({
			"sprite": glow_spr,
			"color": spec.get("glow_color", Color(1.0, 0.88, 0.52, 1.0)) as Color,
			"base_scale": float(spec.get("glow_scale", 1.3)),
			"phase": float(cell.x * 1.37 + cell.y * 2.19),
		})

	if spec.has("artisan_input"):
		var syn_glow: Sprite2D = Sprite2D.new()
		syn_glow.name = "CrystalSynergyGlow"
		syn_glow.texture = _get_glow_texture()
		syn_glow.material = _get_add_material()
		syn_glow.position = Vector2(0, -6)
		syn_glow.z_index = 12
		syn_glow.visible = false
		node.add_child(syn_glow)
		_glow_entries.append({
			"sprite": syn_glow,
			"color": Color(0.76, 0.60, 0.96, 1.0),
			"base_scale": 1.15,
			"phase": float(cell.x * 1.91 + cell.y * 1.43),
			"requires_crystal_synergy": true,
		})

		var badge: Label = Label.new()
		badge.name = "ArtisanBadge"
		badge.position = Vector2(-10.0, -24.0)
		badge.size = Vector2(20.0, 12.0)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 10)
		badge.add_theme_color_override("font_shadow_color", Color(0.15, 0.10, 0.10, 0.9))
		badge.add_theme_constant_override("shadow_offset_x", 1)
		badge.add_theme_constant_override("shadow_offset_y", 1)
		badge.visible = false
		node.add_child(badge)
		_artisan_badges[cell] = badge

	if is_solid:
		var col: CollisionShape2D = CollisionShape2D.new()
		var shp: RectangleShape2D = RectangleShape2D.new()
		shp.size = spec.get("col_size", Vector2(14, 10)) as Vector2
		col.shape = shp
		node.add_child(col)

	var parent: Node2D = _entities_parent if is_solid else (_floor_parent if _floor_parent != null else _entities_parent)
	if parent != null:
		parent.add_child(node)
		if not is_solid and _entities_parent != null and _entities_parent.get_parent() == parent:
			parent.move_child(node, _entities_parent.get_index())
	_placed_nodes[cell] = node
	_placed_sprites[cell] = spr
	_placed_ids[cell] = item_id
	if item_id == &"decor_fence":
		_refresh_fence_and_neighbors(cell)


func _despawn_placed_node(cell: Vector2i) -> void:
	var was_fence: bool = (_placed_ids.get(cell, &"") == &"decor_fence")
	if _placed_nodes.has(cell):
		var n: Node = _placed_nodes[cell] as Node
		if is_instance_valid(n):
			n.queue_free()
		_placed_nodes.erase(cell)
	_placed_sprites.erase(cell)
	_placed_ids.erase(cell)
	_artisan_badges.erase(cell)
	if was_fence:
		_refresh_fence_and_neighbors(cell)


func _refresh_fence_and_neighbors(center: Vector2i) -> void:
	var cells: Array[Vector2i] = [
		center,
		center + Vector2i(0, -1),
		center + Vector2i(1, 0),
		center + Vector2i(0, 1),
		center + Vector2i(-1, 0),
	]
	for c in cells:
		if _placed_ids.get(c, &"") == &"decor_fence":
			_update_single_fence_sprite(c)


func _update_single_fence_sprite(cell: Vector2i) -> void:
	var spr: Sprite2D = _placed_sprites.get(cell, null) as Sprite2D
	if spr == null or not is_instance_valid(spr):
		return
	var mask: int = 0
	if _placed_ids.get(cell + Vector2i(0, -1), &"") == &"decor_fence":
		mask |= 1
	if _placed_ids.get(cell + Vector2i(1, 0), &"") == &"decor_fence":
		mask |= 2
	if _placed_ids.get(cell + Vector2i(0, 1), &"") == &"decor_fence":
		mask |= 4
	if _placed_ids.get(cell + Vector2i(-1, 0), &"") == &"decor_fence":
		mask |= 8
	var atlas_cell: Vector2i = FENCE_MASK_TO_CELL.get(mask, Vector2i(0, 3)) as Vector2i
	spr.texture = FENCE_TILESET_TEX
	spr.region_enabled = true
	spr.region_rect = Rect2(
		float(atlas_cell.x * GridConstants.TILE_SIZE),
		float(atlas_cell.y * GridConstants.TILE_SIZE),
		float(GridConstants.TILE_SIZE),
		float(GridConstants.TILE_SIZE)
	)


func _sync_cell_to_instance(cell: Vector2i, item_id: StringName) -> void:
	if _island_instance == null:
		return
	_erase_cell_from_instance(cell)
	_island_instance.buildings.append({
		"item_id": String(item_id),
		"x": cell.x,
		"y": cell.y,
	})


func _erase_cell_from_instance(cell: Vector2i) -> void:
	if _island_instance == null:
		return
	for i in range(_island_instance.buildings.size() - 1, -1, -1):
		var b: Dictionary = _island_instance.buildings[i]
		if int(b.get("x", -9999)) == cell.x and int(b.get("y", -9999)) == cell.y:
			_island_instance.buildings.remove_at(i)
