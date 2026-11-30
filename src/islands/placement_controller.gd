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
}

var buildable_rect: Rect2i = Rect2i(1, 1, 18, 10)
var extra_buildable_rects: Array[Rect2i] = []
var _entities_parent: Node2D = null
var _floor_parent: Node2D = null
var _island_instance: IslandInstance = null
var _placed_nodes: Dictionary = {} # Vector2i -> Node2D
var _placed_sprites: Dictionary = {} # Vector2i -> Sprite2D
var _placed_ids: Dictionary = {} # Vector2i -> StringName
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
	if _glow_entries.is_empty():
		return
	_glow_time += delta
	var tm: Node = get_node_or_null("/root/TimeManager")
	var mins: int = int(tm.get("minutes_in_day")) if (tm != null and tm.get("minutes_in_day") != null) else 720
	var night_alpha: float = compute_night_glow_alpha(mins)
	for i in range(_glow_entries.size() - 1, -1, -1):
		var entry: Dictionary = _glow_entries[i]
		var g_spr: Sprite2D = entry["sprite"] as Sprite2D
		if g_spr == null or not is_instance_valid(g_spr):
			_glow_entries.remove_at(i)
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
