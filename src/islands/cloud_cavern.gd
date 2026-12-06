class_name CloudCavern
extends Node2D
## 10-Floor Ancient Sky Tower Terrace (Tháp Mây Cổ Đại):
## - Floating marble-stone sky terraces high above the clouds (NOT an underground dark cave!)
## - Sky atmosphere shifts by floor altitude: Sunlit Sky (F1-4) -> Golden Dusk (F5-7) -> Starlit Aurora (F8-10)
## - Seeded per (world_seed, day, floor_num) so reloading same day never rerolls
## - Break rocks/ores to reveal the Sky Ascent Portal to the next floor
## - Return Sky Portal always available at entrance for safe return to South Island anytime

signal prompt_changed(prompt_text: String)
signal feedback_emitted(message: String, item_ids: Array[StringName])
signal exit_cavern_requested()
signal descend_floor_requested(next_floor: int)

const HILLS_TEX: Texture2D = preload("res://assets/tilesets/hills.png")
const PORTAL_TEX: Texture2D = preload("res://assets/sprites/buildings/cavern_entrance.png")
const LADDER_TEX: Texture2D = preload("res://assets/sprites/props/cavern_ladder.png")
const CHEST_TEX: Texture2D = preload("res://assets/sprites/resources/chests/chest_oak.png")
const ROCK_STONE_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/rock_stone_1.png")
const ORE_COAL_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_coal.png")
const ORE_IRON_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_iron.png")
const ORE_GOLD_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_gold.png")
const CRYSTAL_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/node_crystal_amethyst.png")
const THUNDER_SHARD_TEX: Texture2D = preload("res://assets/sprites/items/ore_thunder_shard.png")
const CELESTIAL_JADE_TEX: Texture2D = preload("res://assets/sprites/items/ore_celestial_jade.png")

const ROOM_WIDTH: int = 18
const ROOM_HEIGHT: int = 13

@onready var _backdrop: ColorRect = $Backdrop
@onready var _floor_root: Node2D = $FloorRoot
@onready var _entities: Node2D = $YSortEntities
@onready var _player: PlayerController = $YSortEntities/Player
@onready var _tile_targeter: TileTargeter = $TileTargeter

var floor_number: int = 1
var _nodes_by_cell: Dictionary = {} # Vector2i -> ResourceNode
var _ladder_hidden_cell: Vector2i = Vector2i(-1, -1)
var _down_ladder_spawned: bool = false
var _milestone_chest_prop: InteractableProp = null
var _clouds_holder: Node2D = null


func configure_floor(target_floor: int) -> void:
	floor_number = clampi(target_floor, 1, IslandManager.CAVERN_MAX_FLOORS)


func _ready() -> void:
	IslandManager.record_cavern_floor_reached(floor_number)
	_build_sky_backdrop_and_clouds()
	_build_sky_terrace_tiles()
	_build_perimeter_walls()
	_build_exit_portal()
	_populate_floor_from_seed()

	_player.global_position = GridConstants.cell_to_world_center(Vector2i(3, 3))
	_player.tool_action_triggered.connect(_on_player_tool_action)
	# Note: SkyMonster joins group "enemy" and is damaged directly by PlayerController.play_sword_attack().

	_tile_targeter.set_player(_player)
	_tile_targeter.hovered_prompt_changed.connect(func(text: String) -> void: prompt_changed.emit(text))
	_tile_targeter.resource_interact_requested.connect(_on_resource_interact_requested)
	_tile_targeter.eat_food_requested.connect(_on_eat_food_requested)


func _process(delta: float) -> void:
	if _clouds_holder == null:
		return
	for i in range(_clouds_holder.get_child_count()):
		var cl: Node2D = _clouds_holder.get_child(i) as Node2D
		if cl != null:
			cl.position.x += (5.0 + float(i % 3) * 2.5) * delta
			if cl.position.x > 420.0:
				cl.position.x = -140.0


func _build_sky_backdrop_and_clouds() -> void:
	# Altitude-themed open sky around the floating ancient terrace
	if _backdrop != null:
		if floor_number <= 4:
			_backdrop.color = Color(0.55, 0.80, 0.92, 1.0) # Bright sunlit cloud sky
		elif floor_number <= 7:
			_backdrop.color = Color(0.56, 0.48, 0.72, 1.0) # High-altitude violet dusk sky
		else:
			_backdrop.color = Color(0.24, 0.28, 0.48, 1.0) # Starlit Aurora summit sky

	_clouds_holder = Node2D.new()
	_clouds_holder.name = "TowerSkyClouds"
	_clouds_holder.z_index = -5
	add_child(_clouds_holder)

	var cloud_col: Color = Color(0.96, 0.98, 1.0, 0.78) if floor_number <= 4 else (
		Color(0.94, 0.84, 0.88, 0.65) if floor_number <= 7 else Color(0.76, 0.86, 0.96, 0.48)
	)
	var specs: Array[Dictionary] = [
		{ "pos": Vector2(-80, -34), "size": Vector2(86, 18) },
		{ "pos": Vector2(130, -42), "size": Vector2(104, 20) },
		{ "pos": Vector2(-70, 224), "size": Vector2(96, 20) },
		{ "pos": Vector2(180, 232), "size": Vector2(110, 22) },
	]
	for s in specs:
		var h: Node2D = Node2D.new()
		h.position = s["pos"] as Vector2
		var sz: Vector2 = s["size"] as Vector2
		var base: ColorRect = ColorRect.new()
		base.color = cloud_col
		base.size = sz
		base.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(base)
		var puff: ColorRect = ColorRect.new()
		puff.color = cloud_col.lightened(0.08)
		puff.position = Vector2(sz.x * 0.20, -sz.y * 0.35)
		puff.size = Vector2(sz.x * 0.56, sz.y * 0.65)
		puff.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(puff)
		_clouds_holder.add_child(h)


func _build_sky_terrace_tiles() -> void:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	var src: TileSetAtlasSource = TileSetAtlasSource.new()
	src.texture = HILLS_TEX
	src.texture_region_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	var coords: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
		Vector2i(0, 5), Vector2i(1, 5), Vector2i(5, 5),
	]
	for coord in coords:
		src.create_tile(coord)
	ts.add_source(src, 0)

	var layer: TileMapLayer = TileMapLayer.new()
	layer.name = "SkyTerraceLayer"
	layer.tile_set = ts
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Marble-sky stone tint matching floor altitude
	layer.modulate = Color(0.86, 0.94, 0.96, 1.0) if floor_number <= 4 else (
		Color(0.92, 0.86, 0.98, 1.0) if floor_number <= 7 else Color(0.78, 0.88, 1.02, 1.0)
	)
	_floor_root.add_child(layer)

	for y in range(ROOM_HEIGHT):
		for x in range(ROOM_WIDTH):
			var atlas: Vector2i = Vector2i(1, 1)
			if y == 0 and x == 0:
				atlas = Vector2i(0, 0)
			elif y == 0 and x == ROOM_WIDTH - 1:
				atlas = Vector2i(2, 0)
			elif y == 0:
				atlas = Vector2i(1, 0)
			elif y == ROOM_HEIGHT - 1 and x == 0:
				atlas = Vector2i(0, 2)
			elif y == ROOM_HEIGHT - 1 and x == ROOM_WIDTH - 1:
				atlas = Vector2i(2, 2)
			elif y == ROOM_HEIGHT - 1:
				atlas = Vector2i(1, 2)
			elif x == 0:
				atlas = Vector2i(0, 1)
			elif x == ROOM_WIDTH - 1:
				atlas = Vector2i(2, 1)
			else:
				var h: int = (x * 29 + y * 13 + floor_number * 7) % 17
				if h == 0:
					atlas = Vector2i(0, 5)
				elif h == 5:
					atlas = Vector2i(1, 5)
			layer.set_cell(Vector2i(x, y), 0, atlas)

	# Floating floor banner above the sky terrace
	var w: float = float(ROOM_WIDTH * GridConstants.TILE_SIZE)
	var plaque: Label = Label.new()
	plaque.text = "THÁP MÂY CỔ ĐẠI • TẦNG %d / %d" % [floor_number, IslandManager.CAVERN_MAX_FLOORS]
	plaque.position = Vector2(0.0, -18.0)
	plaque.size = Vector2(w, 14.0)
	plaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plaque.add_theme_font_size_override("font_size", 9)
	plaque.add_theme_color_override("font_color", Color(0.98, 0.96, 0.86, 0.96))
	plaque.add_theme_color_override("font_shadow_color", Color(0.18, 0.22, 0.34, 0.85))
	plaque.add_theme_constant_override("shadow_offset_x", 1)
	plaque.add_theme_constant_override("shadow_offset_y", 1)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_root.add_child(plaque)


func _build_perimeter_walls() -> void:
	var walls: StaticBody2D = StaticBody2D.new()
	walls.name = "TerraceWalls"
	add_child(walls)
	var w: float = float(ROOM_WIDTH * GridConstants.TILE_SIZE)
	var h: float = float(ROOM_HEIGHT * GridConstants.TILE_SIZE)
	var cam: Camera2D = _player.get_node_or_null("Camera2D") as Camera2D
	if cam != null:
		cam.limit_left = -84
		cam.limit_top = -54
		cam.limit_right = int(w) + 84
		cam.limit_bottom = int(h) + 54
	_add_wall(walls, Vector2(w * 0.5, 4.0), Vector2(w + 16.0, 16.0))
	_add_wall(walls, Vector2(w * 0.5, h - 4.0), Vector2(w + 16.0, 16.0))
	_add_wall(walls, Vector2(4.0, h * 0.5), Vector2(16.0, h + 16.0))
	_add_wall(walls, Vector2(w - 4.0, h * 0.5), Vector2(16.0, h + 16.0))


func _add_wall(parent: StaticBody2D, pos: Vector2, sz: Vector2) -> void:
	var col: CollisionShape2D = CollisionShape2D.new()
	var shp: RectangleShape2D = RectangleShape2D.new()
	shp.size = sz
	col.shape = shp
	col.position = pos
	parent.add_child(col)


func _build_exit_portal() -> void:
	var exit_p: InteractableProp = InteractableProp.new()
	exit_p.name = "TowerReturnPortal"
	exit_p.prop_id = &"cavern_exit"
	exit_p.prompt_text = "[Chuột phải] Dịch chuyển trở về Đảo Phía Nam (An toàn)"
	exit_p.footprint_size = Vector2i(2, 2)
	exit_p.position = GridConstants.cell_to_world_center(Vector2i(2, 2))
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = PORTAL_TEX
	spr.scale = Vector2(0.75, 0.75)
	spr.offset = Vector2(0, -4)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	exit_p.add_child(spr)
	var exit_body: StaticBody2D = StaticBody2D.new()
	var exit_col: CollisionShape2D = CollisionShape2D.new()
	var exit_shp: RectangleShape2D = RectangleShape2D.new()
	exit_shp.size = Vector2(18.0, 14.0)
	exit_col.shape = exit_shp
	exit_col.position = Vector2(0.0, 1.0)
	exit_body.add_child(exit_col)
	exit_p.add_child(exit_body)
	exit_p.interacted.connect(_on_prop_interacted)
	_entities.add_child(exit_p)


func _populate_floor_from_seed() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = IslandManager.get_cavern_floor_seed(TimeManager.day, floor_number)

	# Milestone Treasure Chest on Floor 5 & Floor 10
	if (floor_number == 5 or floor_number == 10) and not IslandManager.is_cavern_chest_claimed(floor_number):
		var chest: InteractableProp = InteractableProp.new()
		chest.name = "CavernMilestoneChest"
		chest.prop_id = &"cavern_milestone_chest"
		chest.prompt_text = "[Chuột phải] Mở Rương Báu Tầng %d!" % floor_number
		chest.footprint_size = Vector2i(2, 2)
		chest.position = GridConstants.cell_to_world_center(Vector2i(9, 4))
		var cspr: Sprite2D = Sprite2D.new()
		cspr.texture = CHEST_TEX
		cspr.region_enabled = true
		cspr.region_rect = Rect2(0, 0, 32, 32)
		cspr.offset = Vector2(0, -8)
		cspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		chest.add_child(cspr)
		chest.interacted.connect(_on_prop_interacted)
		_entities.add_child(chest)
		_milestone_chest_prop = chest

	# Spawn seeded ore & crystal nodes across the floating terrace
	var spawned_cells: Array[Vector2i] = []
	for gy in range(2, ROOM_HEIGHT - 2, 2):
		for gx in range(2, ROOM_WIDTH - 2, 2):
			if rng.randf() > 0.62:
				continue
			var cx: int = clampi(gx + rng.randi_range(0, 1), 2, ROOM_WIDTH - 3)
			var cy: int = clampi(gy + rng.randi_range(0, 1), 2, ROOM_HEIGHT - 3)
			var cell: Vector2i = Vector2i(cx, cy)
			if cell.distance_to(Vector2i(3, 3)) < 2.4 or cell == Vector2i(9, 4):
				continue
			if _nodes_by_cell.has(cell):
				continue
			var node: ResourceNode = _create_cavern_ore_node(rng, cell)
			node.state_changed.connect(_on_ore_node_state_changed.bind(cell))
			node.feedback_requested.connect(_on_resource_feedback)
			_entities.add_child(node)
			_nodes_by_cell[cell] = node
			spawned_cells.append(cell)

	# Hide the Sky Ascent Portal to next floor under one deterministic rock (if floor < 10)
	if floor_number < IslandManager.CAVERN_MAX_FLOORS:
		if floor_number == 5:
			_spawn_down_ladder(Vector2i(14, 9))
		elif not spawned_cells.is_empty():
			var pick_idx: int = rng.randi_range(0, spawned_cells.size() - 1)
			_ladder_hidden_cell = spawned_cells[pick_idx]
		else:
			_spawn_down_ladder(Vector2i(14, 9))

	# Spawn seeded sky monsters
	var mon_count: int = 2 if floor_number <= 5 else 3
	var species: String = "cloud_slime" if floor_number <= 4 else ("stone_golem" if floor_number <= 7 else "crystal_wisp")
	var bounds: Rect2 = Rect2(24.0, 24.0, float(ROOM_WIDTH * 16) - 48.0, float(ROOM_HEIGHT * 16) - 48.0)
	for i in range(mon_count):
		var pos: Vector2 = Vector2(
			rng.randf_range(bounds.position.x + 64.0, bounds.end.x - 16.0),
			rng.randf_range(bounds.position.y + 16.0, bounds.end.y - 16.0)
		)
		var mon: SkyMonster = SkyMonster.new()
		mon.name = "TowerMonster_%02d" % i
		mon.setup("cavern_f%d_m%d" % [floor_number, i], species, pos, bounds, _player)
		mon.defeated.connect(func(_mid: String, _sp: String, drop_msg: String, drop_ids: Array[StringName]) -> void:
			feedback_emitted.emit(drop_msg, drop_ids)
		)
		_entities.add_child(mon)


func _create_cavern_ore_node(rng: RandomNumberGenerator, cell: Vector2i) -> ResourceNode:
	var node: ResourceNode = ResourceNode.new()
	node.marker_id = "cavern_%d_%d_%d" % [floor_number, cell.x, cell.y]
	node.position = GridConstants.cell_to_world_center(cell)
	node.required_tool_id = &"tool_pickaxe"
	node.required_tool_tier = 1
	var roll: float = rng.randf()

	if floor_number >= 8 and roll < 0.24:
		node.node_kind = ResourceNode.NodeKind.CRYSTAL
		node.display_name = "Mạch Ngọc Thiên Thanh"
		node.max_hp = 5
		node.hp = 5
		node.drop_item_id = &"ore_celestial_jade"
		node.drop_min = 1
		node.drop_max = 1
		node.hit_color = Color(0.58, 0.88, 0.86)
		node.setup_visual(CELESTIAL_JADE_TEX, Rect2(), Vector2(0, -2), Vector2(12, 10))
	elif floor_number >= 4 and roll < 0.44:
		node.node_kind = ResourceNode.NodeKind.CRYSTAL
		node.display_name = "Mạch Tinh Thể Sấm"
		node.max_hp = 4
		node.hp = 4
		node.drop_item_id = &"ore_thunder_shard"
		node.drop_min = 1
		node.drop_max = 2
		node.hit_color = Color(0.76, 0.68, 0.96)
		node.setup_visual(THUNDER_SHARD_TEX, Rect2(), Vector2(0, -2), Vector2(12, 10))
	elif floor_number >= 5 and roll < 0.62:
		node.node_kind = ResourceNode.NodeKind.GOLD_ORE
		node.display_name = "Mỏ quặng vàng"
		node.max_hp = 4
		node.hp = 4
		node.drop_item_id = &"ore_gold"
		node.drop_min = 1
		node.drop_max = 2
		node.hit_color = Color(0.95, 0.82, 0.40)
		node.setup_visual(ORE_GOLD_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
	elif roll < 0.72:
		node.node_kind = ResourceNode.NodeKind.IRON_ORE
		node.display_name = "Mỏ quặng sắt"
		node.max_hp = 3
		node.hp = 3
		node.drop_item_id = &"ore_iron"
		node.drop_min = 1
		node.drop_max = 2
		node.hit_color = Color(0.78, 0.82, 0.88)
		node.setup_visual(ORE_IRON_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
	elif roll < 0.86:
		node.node_kind = ResourceNode.NodeKind.COAL_ORE
		node.display_name = "Mỏ than đá"
		node.max_hp = 3
		node.hp = 3
		node.drop_item_id = &"ore_coal"
		node.drop_min = 1
		node.drop_max = 2
		node.hit_color = Color(0.55, 0.58, 0.62)
		node.setup_visual(ORE_COAL_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
	else:
		node.node_kind = ResourceNode.NodeKind.STONE
		node.display_name = "Đá mây cổ"
		node.max_hp = 2
		node.hp = 2
		node.drop_item_id = &"material_stone"
		node.drop_min = 1
		node.drop_max = 3
		node.hit_color = Color(0.74, 0.78, 0.80)
		node.setup_visual(ROCK_STONE_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
	return node


func _spawn_down_ladder(cell: Vector2i) -> void:
	if _down_ladder_spawned or floor_number >= IslandManager.CAVERN_MAX_FLOORS:
		return
	_down_ladder_spawned = true
	var next_p: InteractableProp = InteractableProp.new()
	next_p.name = "TowerAscentPortal"
	next_p.prop_id = &"cavern_descend"
	next_p.prompt_text = "[Chuột phải] Lên Cổng Dịch Chuyển tới Tầng %d!" % (floor_number + 1)
	next_p.footprint_size = Vector2i(1, 1)
	next_p.position = GridConstants.cell_to_world_center(cell)
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = PORTAL_TEX
	spr.scale = Vector2(0.62, 0.62)
	spr.modulate = Color(0.86, 1.0, 0.96, 1.0)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	next_p.add_child(spr)
	var next_body: StaticBody2D = StaticBody2D.new()
	var next_col: CollisionShape2D = CollisionShape2D.new()
	var next_shp: RectangleShape2D = RectangleShape2D.new()
	next_shp.size = Vector2(14.0, 12.0)
	next_col.shape = next_shp
	next_col.position = Vector2(0.0, 1.0)
	next_body.add_child(next_col)
	next_p.add_child(next_body)
	next_p.interacted.connect(_on_prop_interacted)
	_entities.add_child(next_p)


func _on_ore_node_state_changed(_marker_id: String, _hp: int, depleted: bool, _is_stump: bool, cell: Vector2i) -> void:
	if not depleted:
		return
	_nodes_by_cell.erase(cell)
	if not _down_ladder_spawned and floor_number < IslandManager.CAVERN_MAX_FLOORS:
		if cell == _ladder_hidden_cell or _nodes_by_cell.size() <= 2:
			_spawn_down_ladder(cell)
			AudioManager.play_sfx(&"pickup")
			var empty_ids: Array[StringName] = []
			feedback_emitted.emit("Cổng Dịch Chuyển lên Tầng %d đã hiện ra!" % (floor_number + 1), empty_ids)


func _on_resource_feedback(message: String, _world_pos: Vector2, _accent_color: Color, item_ids: Array[StringName]) -> void:
	feedback_emitted.emit(message, item_ids)


func _on_prop_interacted(prop_id: StringName, message: String) -> void:
	if prop_id == &"cavern_exit":
		exit_cavern_requested.emit()
		return
	if prop_id == &"cavern_descend":
		descend_floor_requested.emit(floor_number + 1)
		return
	if prop_id == &"cavern_milestone_chest":
		var res: Dictionary = IslandManager.claim_cavern_milestone_chest(floor_number)
		var ids: Array[StringName] = res.get("item_ids", []) as Array[StringName]
		AudioManager.play_sfx(&"pickup" if bool(res.get("ok", false)) else &"error")
		if bool(res.get("ok", false)) and _milestone_chest_prop != null and is_instance_valid(_milestone_chest_prop):
			_milestone_chest_prop.queue_free()
			_milestone_chest_prop = null
		feedback_emitted.emit(String(res.get("message", "")), ids)
		return
	var empty_ids: Array[StringName] = []
	feedback_emitted.emit(message, empty_ids)


func _on_player_tool_action(tool_id: StringName, target_cell: Vector2i) -> void:
	var node: ResourceNode = _nodes_by_cell.get(target_cell, null) as ResourceNode
	if node == null or not is_instance_valid(node):
		return
	var tier: int = InventoryManager.get_tool_tier(tool_id)
	var res: Dictionary = node.hit_by_tool(tool_id, tier)
	var msg: String = String(res.get("message", ""))
	if not msg.is_empty():
		var empty_ids: Array[StringName] = []
		feedback_emitted.emit(msg, empty_ids)


func _on_resource_interact_requested(target_cell: Vector2i) -> void:
	var node: ResourceNode = _nodes_by_cell.get(target_cell, null) as ResourceNode
	if node != null and is_instance_valid(node) and node.is_right_click_harvestable():
		node.open_chest()


func _on_eat_food_requested(_item_id: StringName, slot_index: int) -> void:
	if _player.is_performing_action():
		return
	var res: Dictionary = InventoryManager.try_eat_from_slot(slot_index)
	if bool(res.get("ok", false)):
		var eaten_id: StringName = StringName(res.get("item_id", &""))
		var food_data: ItemData = InventoryManager.get_item_data(eaten_id) if eaten_id != &"" else null
		var food_icon: Texture2D = food_data.icon if food_data != null else null
		_player.play_eat_animation(food_icon, int(res.get("restored", 0)))
		var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
		fx.accent_color = Color(0.62, 0.94, 0.48)
		fx.global_position = _player.global_position + Vector2(0, -10)
		add_child(fx)
		var ids: Array[StringName] = []
		if eaten_id != &"":
			ids.append(eaten_id)
		feedback_emitted.emit(String(res.get("message", "")), ids)
	else:
		AudioManager.play_sfx(&"error")
		var empty_ids: Array[StringName] = []
		feedback_emitted.emit(String(res.get("message", "")), empty_ids)
