class_name CloudCavern
extends Node2D
## 10-Floor Cloud Cavern Expedition (Hầm Mỏ Khí Quyển):
## - Seeded per (world_seed, day, floor_num) so reloading same day never rerolls
## - Break rocks/ores to reveal the Cloud Ladder down to the next floor
## - Escape rope ladder always available next to entrance for safe return anytime
## - Exclusive deep minerals (Thunder Shard, Celestial Jade) & Floor 5/10 milestone chests

signal prompt_changed(prompt_text: String)
signal feedback_emitted(message: String, item_ids: Array[StringName])
signal exit_cavern_requested()
signal descend_floor_requested(next_floor: int)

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

@onready var _floor_root: Node2D = $FloorRoot
@onready var _entities: Node2D = $YSortEntities
@onready var _player: PlayerController = $YSortEntities/Player
@onready var _tile_targeter: TileTargeter = $TileTargeter

var floor_number: int = 1
var _nodes_by_cell: Dictionary = {} # Vector2i -> ResourceNode
var _ladder_hidden_cell: Vector2i = Vector2i(-1, -1)
var _down_ladder_spawned: bool = false
var _milestone_chest_prop: InteractableProp = null


func configure_floor(target_floor: int) -> void:
	floor_number = clampi(target_floor, 1, IslandManager.CAVERN_MAX_FLOORS)


func _ready() -> void:
	IslandManager.record_cavern_floor_reached(floor_number)
	_build_cavern_room()
	_build_perimeter_walls()
	_build_exit_ladder()
	_populate_floor_from_seed()

	_player.global_position = GridConstants.cell_to_world_center(Vector2i(3, 3))
	_player.tool_action_triggered.connect(_on_player_tool_action)
	_player.sword_swing_hit.connect(_on_player_sword_swing_hit)
	_attach_warm_player_lantern()

	_tile_targeter.set_player(_player)
	_tile_targeter.hovered_prompt_changed.connect(func(text: String) -> void: prompt_changed.emit(text))
	_tile_targeter.resource_interact_requested.connect(_on_resource_interact_requested)
	_tile_targeter.eat_food_requested.connect(_on_eat_food_requested)


func _attach_warm_player_lantern() -> void:
	var g: Gradient = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([
		Color(1.0, 0.94, 0.76, 0.36),
		Color(0.88, 0.80, 0.62, 0.14),
		Color(0.65, 0.62, 0.72, 0.0),
	])
	var gt: GradientTexture2D = GradientTexture2D.new()
	gt.gradient = g
	gt.width = 96
	gt.height = 96
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var glow: Sprite2D = Sprite2D.new()
	glow.name = "CavernLanternGlow"
	glow.texture = gt
	var mat: CanvasItemMaterial = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	glow.z_index = 10
	glow.scale = Vector2(1.5, 1.5)
	_player.add_child(glow)


func _build_cavern_room() -> void:
	var w: float = float(ROOM_WIDTH * GridConstants.TILE_SIZE)
	var h: float = float(ROOM_HEIGHT * GridConstants.TILE_SIZE)

	# Soft Sprout Lands slate-stone cavern floor & deep walls
	var floor_tint: Color = Color(0.37, 0.40, 0.42, 1.0) if floor_number <= 4 else (
		Color(0.33, 0.35, 0.46, 1.0) if floor_number <= 7 else Color(0.28, 0.36, 0.44, 1.0)
	)
	var wall_col: Color = floor_tint.darkened(0.32)

	var outer: ColorRect = ColorRect.new()
	outer.position = Vector2.ZERO
	outer.size = Vector2(w, h)
	outer.color = wall_col
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_root.add_child(outer)

	var inner: ColorRect = ColorRect.new()
	inner.position = Vector2(16.0, 24.0)
	inner.size = Vector2(w - 32.0, h - 40.0)
	inner.color = floor_tint
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_root.add_child(inner)

	# Subtle stone floor tile texture variation (Sprout Lands palette)
	var tile_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	tile_rng.seed = IslandManager.get_cavern_floor_seed(TimeManager.day, floor_number) ^ 0x41F2
	for y in range(2, ROOM_HEIGHT - 1):
		for x in range(1, ROOM_WIDTH - 1):
			if tile_rng.randf() < 0.28:
				var speck: ColorRect = ColorRect.new()
				speck.position = Vector2(float(x * 16) + 2.0, float(y * 16) + 2.0)
				speck.size = Vector2(12.0, 12.0)
				speck.color = floor_tint.lightened(0.06) if tile_rng.randf() < 0.5 else floor_tint.darkened(0.06)
				speck.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_floor_root.add_child(speck)

	# Floor indicator plaque on top wall
	var plaque: Label = Label.new()
	plaque.text = "HẦM MỎ KHÍ QUYỂN • TẦNG %d / %d" % [floor_number, IslandManager.CAVERN_MAX_FLOORS]
	plaque.position = Vector2(16.0, 5.0)
	plaque.size = Vector2(w - 32.0, 14.0)
	plaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plaque.add_theme_font_size_override("font_size", 9)
	plaque.add_theme_color_override("font_color", Color(0.95, 0.90, 0.76, 0.92))
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_root.add_child(plaque)


func _build_perimeter_walls() -> void:
	var walls: StaticBody2D = StaticBody2D.new()
	walls.name = "CavernWalls"
	add_child(walls)
	var w: float = float(ROOM_WIDTH * GridConstants.TILE_SIZE)
	var h: float = float(ROOM_HEIGHT * GridConstants.TILE_SIZE)
	var cam: Camera2D = _player.get_node_or_null("Camera2D") as Camera2D
	if cam != null:
		cam.limit_left = -96
		cam.limit_top = -54
		cam.limit_right = int(w) + 96
		cam.limit_bottom = int(h) + 54
	_add_wall(walls, Vector2(w * 0.5, 16.0), Vector2(w + 16.0, 16.0))
	_add_wall(walls, Vector2(w * 0.5, h - 8.0), Vector2(w + 16.0, 16.0))
	_add_wall(walls, Vector2(8.0, h * 0.5), Vector2(16.0, h + 16.0))
	_add_wall(walls, Vector2(w - 8.0, h * 0.5), Vector2(16.0, h + 16.0))


func _add_wall(parent: StaticBody2D, pos: Vector2, sz: Vector2) -> void:
	var col: CollisionShape2D = CollisionShape2D.new()
	var shp: RectangleShape2D = RectangleShape2D.new()
	shp.size = sz
	col.shape = shp
	col.position = pos
	parent.add_child(col)


func _build_exit_ladder() -> void:
	var exit_l: InteractableProp = InteractableProp.new()
	exit_l.name = "CavernExitLadder"
	exit_l.prop_id = &"cavern_exit"
	exit_l.prompt_text = "[Chuột phải] Leo Thang Dây về Đảo Nhà (An toàn)"
	exit_l.footprint_size = Vector2i(1, 1)
	exit_l.position = GridConstants.cell_to_world_center(Vector2i(2, 2))
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = LADDER_TEX
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	exit_l.add_child(spr)
	exit_l.interacted.connect(_on_prop_interacted)
	_entities.add_child(exit_l)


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

	# Spawn seeded ore & rock nodes across the cavern
	var spawned_cells: Array[Vector2i] = []
	for gy in range(3, ROOM_HEIGHT - 2, 2):
		for gx in range(2, ROOM_WIDTH - 2, 2):
			if rng.randf() > 0.62:
				continue
			var cx: int = clampi(gx + rng.randi_range(0, 1), 2, ROOM_WIDTH - 3)
			var cy: int = clampi(gy + rng.randi_range(0, 1), 2, ROOM_HEIGHT - 3)
			var cell: Vector2i = Vector2i(cx, cy)
			if cell.distance_to(Vector2i(3, 3)) < 2.2 or cell == Vector2i(9, 4):
				continue
			if _nodes_by_cell.has(cell):
				continue
			var node: ResourceNode = _create_cavern_ore_node(rng, cell)
			node.state_changed.connect(_on_ore_node_state_changed.bind(cell))
			node.feedback_requested.connect(_on_resource_feedback)
			_entities.add_child(node)
			_nodes_by_cell[cell] = node
			spawned_cells.append(cell)

	# Hide the Cloud Ladder down to next floor under one deterministic rock (if floor < 10)
	if floor_number < IslandManager.CAVERN_MAX_FLOORS:
		if floor_number == 5:
			_spawn_down_ladder(Vector2i(14, 9))
		elif not spawned_cells.is_empty():
			var pick_idx: int = rng.randi_range(0, spawned_cells.size() - 1)
			_ladder_hidden_cell = spawned_cells[pick_idx]
		else:
			_spawn_down_ladder(Vector2i(14, 9))

	# Spawn seeded cavern monsters (gentle count: 2 on early floors, 3 on deeper floors)
	var mon_count: int = 2 if floor_number <= 5 else 3
	var species: String = "cloud_slime" if floor_number <= 4 else ("stone_golem" if floor_number <= 7 else "crystal_wisp")
	var bounds: Rect2 = Rect2(24.0, 36.0, float(ROOM_WIDTH * 16) - 48.0, float(ROOM_HEIGHT * 16) - 56.0)
	for i in range(mon_count):
		var pos: Vector2 = Vector2(
			rng.randf_range(bounds.position.x + 64.0, bounds.end.x - 16.0),
			rng.randf_range(bounds.position.y + 16.0, bounds.end.y - 16.0)
		)
		var mon: SkyMonster = SkyMonster.new()
		mon.name = "CavernMonster_%02d" % i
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
		node.display_name = "Đá hầm mỏ"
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
	var down_l: InteractableProp = InteractableProp.new()
	down_l.name = "CavernDownLadder"
	down_l.prop_id = &"cavern_descend"
	down_l.prompt_text = "[Chuột phải] Xuống Cầu Thang Mây tới Tầng %d!" % (floor_number + 1)
	down_l.footprint_size = Vector2i(1, 1)
	down_l.position = GridConstants.cell_to_world_center(cell)
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = LADDER_TEX
	spr.modulate = Color(0.84, 0.98, 1.0, 1.0)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	down_l.add_child(spr)
	down_l.interacted.connect(_on_prop_interacted)
	_entities.add_child(down_l)


func _on_ore_node_state_changed(_marker_id: String, _hp: int, depleted: bool, _is_stump: bool, cell: Vector2i) -> void:
	if not depleted:
		return
	_nodes_by_cell.erase(cell)
	if not _down_ladder_spawned and floor_number < IslandManager.CAVERN_MAX_FLOORS:
		if cell == _ladder_hidden_cell or _nodes_by_cell.size() <= 2:
			_spawn_down_ladder(cell)
			AudioManager.play_sfx(&"pickup")
			var empty_ids: Array[StringName] = []
			feedback_emitted.emit("Phát hiện Cầu Thang Mây dẫn xuống Tầng %d!" % (floor_number + 1), empty_ids)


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


func _on_player_sword_swing_hit(origin: Vector2, aim_dir: Vector2, damage: int, knockback: float, reach: float) -> void:
	for child in _entities.get_children():
		if child is SkyMonster:
			var mon: SkyMonster = child as SkyMonster
			var to_mon: Vector2 = mon.global_position - origin
			var dist: float = to_mon.length()
			if dist <= reach + 10.0:
				var dot_val: float = aim_dir.dot(to_mon.normalized()) if dist > 0.01 else 1.0
				if dot_val >= 0.2:
					mon.take_hit(damage, aim_dir * knockback)


func _on_resource_interact_requested(target_cell: Vector2i) -> void:
	var node: ResourceNode = _nodes_by_cell.get(target_cell, null) as ResourceNode
	if node != null and is_instance_valid(node) and node.is_right_click_harvestable():
		node.open_chest()


func _on_eat_food_requested(slot_index: int) -> void:
	var res: Dictionary = InventoryManager.try_eat_from_slot(slot_index)
	var ids: Array[StringName] = []
	var eid: StringName = StringName(res.get("item_id", &""))
	if eid != &"":
		ids.append(eid)
	AudioManager.play_sfx(&"pickup" if bool(res.get("ok", false)) else &"error")
	feedback_emitted.emit(String(res.get("message", "")), ids)
