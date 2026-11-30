class_name HomeExpansionIsland
extends Node2D
## Dedicated 20x12 expansion island scene for Home Island bridges:
## - "home_west_workshop": spacious 20x12 workshop & decor yard (east bridge back to Home).
## - "home_south_garden": spacious 20x12 farm meadow (16x8 = 128 plots, north bridge back to Home).

signal prompt_changed(prompt_text: String)
signal feedback_emitted(message: String, item_ids: Array[StringName])
signal storage_requested()
signal crafting_requested(station: RecipeData.StationType)
signal bridge_travel_requested(target_instance_id: String, dest_name: String)

const ISLAND_WIDTH: int = 26
const ISLAND_HEIGHT: int = 16
const GARDEN_FARM_RECT: Rect2i = Rect2i(1, 1, ISLAND_WIDTH - 2, ISLAND_HEIGHT - 2)
const HILLS_TEXTURE: Texture2D = preload("res://assets/tilesets/hills.png")
const BRIDGE_TEXTURE: Texture2D = preload("res://assets/tilesets/wood_bridge.png")
const PROPS_TEXTURE: Texture2D = preload("res://assets/sprites/resources/grass_biome_props.png")
const ROCK_STONE_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/rock_stone_1.png")
const LARGE_STONE_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/large_rock_stone.png")
const ORE_IRON_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_iron.png")
const ORE_COAL_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_coal.png")
const MUSHROOM_TEX: Texture2D = preload("res://assets/sprites/items/forage_mushroom.png")

const TOOL_COLORS: Dictionary = {
	&"tool_hoe": Color(0.76, 0.56, 0.36),
	&"tool_watering_can": Color(0.45, 0.78, 0.96),
	&"tool_axe": Color(0.86, 0.68, 0.42),
	&"tool_pickaxe": Color(0.78, 0.84, 0.90),
}

var expansion_instance_id: String = "home_west_workshop"

@onready var _ground_layer: TileMapLayer = $GroundLayer
@onready var _soil_layer: TileMapLayer = $FarmSoilLayer
@onready var _entities: Node2D = $YSortEntities
@onready var _player: PlayerController = $YSortEntities/Player
@onready var _tile_targeter: TileTargeter = $TileTargeter
@onready var _clouds_layer: Node2D = $SkyBackdrop/Clouds

var _farm_controller: FarmLayerController = null
var _placement_controller: PlacementController = null
var _nodes_by_cell: Dictionary = {} # Vector2i -> ResourceNode


func configure(instance_id: String) -> void:
	expansion_instance_id = instance_id


func _is_garden_mode() -> bool:
	return expansion_instance_id == "home_south_garden"


func _ready() -> void:
	_build_sky_clouds()
	_build_island_tiles()
	_build_perimeter_walls()
	_build_return_bridge()
	if _is_garden_mode():
		_build_farm_controller()
	_build_placement_controller()
	_spawn_expansion_resources()

	var spawn_x: float = float(ISLAND_WIDTH * GridConstants.TILE_SIZE) * 0.5 if _is_garden_mode() else float(ISLAND_WIDTH * GridConstants.TILE_SIZE) - 28.0
	var spawn_y: float = 32.0 if _is_garden_mode() else float(ISLAND_HEIGHT * GridConstants.TILE_SIZE) * 0.5
	_player.global_position = Vector2(spawn_x, spawn_y)
	_player.tool_action_triggered.connect(_on_player_tool_action)

	_tile_targeter.set_player(_player)
	if _farm_controller != null:
		_tile_targeter.set_farm_controller(_farm_controller)
	_tile_targeter.set_placement_controller(_placement_controller)
	_tile_targeter.hovered_prompt_changed.connect(func(text: String) -> void: prompt_changed.emit(text))
	_tile_targeter.seed_plant_requested.connect(_on_seed_plant_requested)
	_tile_targeter.crop_harvest_requested.connect(_on_crop_harvest_requested)
	_tile_targeter.place_item_requested.connect(_on_place_item_requested)
	_tile_targeter.placed_interact_requested.connect(_on_placed_interact_requested)
	_tile_targeter.resource_interact_requested.connect(_on_resource_interact_requested)
	_tile_targeter.sky_anchor_use_requested.connect(_on_sky_anchor_use_requested)


func sync_farm_to_instance() -> void:
	if _farm_controller == null:
		return
	var inst: IslandInstance = IslandManager.get_or_create_expansion_instance(expansion_instance_id)
	if inst != null:
		inst.farm_plots = _farm_controller.export_plots_dict()


func _process(delta: float) -> void:
	for i in range(_clouds_layer.get_child_count()):
		var cloud: Node2D = _clouds_layer.get_child(i) as Node2D
		if cloud != null:
			cloud.position.x += (3.5 + float(i % 3) * 2.0) * delta
			if cloud.position.x > 460.0:
				cloud.position.x = -120.0


func _build_sky_clouds() -> void:
	var cloud_specs: Array[Dictionary] = [
		{ "pos": Vector2(-40, -36), "size": Vector2(68, 16) },
		{ "pos": Vector2(140, -48), "size": Vector2(88, 18) },
		{ "pos": Vector2(310, -24), "size": Vector2(64, 14) },
		{ "pos": Vector2(-50, 224), "size": Vector2(92, 20) },
		{ "pos": Vector2(180, 240), "size": Vector2(110, 22) },
	]
	for spec in cloud_specs:
		var holder: Node2D = Node2D.new()
		holder.position = spec["pos"]
		var sz: Vector2 = spec["size"]
		var base: ColorRect = ColorRect.new()
		base.color = Color(0.96, 0.98, 1.0, 0.72)
		base.size = sz
		base.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(base)
		var puff: ColorRect = ColorRect.new()
		puff.color = Color(1.0, 1.0, 1.0, 0.85)
		puff.position = Vector2(sz.x * 0.18, -sz.y * 0.35)
		puff.size = Vector2(sz.x * 0.55, sz.y * 0.65)
		puff.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(puff)
		_clouds_layer.add_child(holder)


func _build_island_tiles() -> void:
	var ground_ts: TileSet = TileSet.new()
	ground_ts.tile_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	var hills_src: TileSetAtlasSource = TileSetAtlasSource.new()
	hills_src.texture = HILLS_TEXTURE
	hills_src.texture_region_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	var hills_coords: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
		Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(5, 5),
	]
	for coord in hills_coords:
		hills_src.create_tile(coord)
	ground_ts.add_source(hills_src, 0)
	_ground_layer.tile_set = ground_ts

	var skip_rect: Rect2i = GARDEN_FARM_RECT if _is_garden_mode() else Rect2i()
	for y in range(ISLAND_HEIGHT):
		for x in range(ISLAND_WIDTH):
			var atlas: Vector2i = Vector2i(1, 1)
			if y == 0 and x == 0:
				atlas = Vector2i(0, 0)
			elif y == 0 and x == ISLAND_WIDTH - 1:
				atlas = Vector2i(2, 0)
			elif y == 0:
				atlas = Vector2i(1, 0)
			elif y == ISLAND_HEIGHT - 1 and x == 0:
				atlas = Vector2i(0, 2)
			elif y == ISLAND_HEIGHT - 1 and x == ISLAND_WIDTH - 1:
				atlas = Vector2i(2, 2)
			elif y == ISLAND_HEIGHT - 1:
				atlas = Vector2i(1, 2)
			elif x == 0:
				atlas = Vector2i(0, 1)
			elif x == ISLAND_WIDTH - 1:
				atlas = Vector2i(2, 1)
			elif skip_rect.size == Vector2i.ZERO or not skip_rect.has_point(Vector2i(x, y)):
				var h: int = (x * 31 + y * 17) % 19
				if h == 0:
					atlas = Vector2i(0, 5)
				elif h == 3:
					atlas = Vector2i(1, 5)
				elif h == 7:
					atlas = Vector2i(5, 5)
			_ground_layer.set_cell(Vector2i(x, y), 0, atlas)

	# Symbolic Home Island shoreline across the return bridge
	var home_preview: TileMapLayer = TileMapLayer.new()
	home_preview.name = "HomePreviewLayer"
	home_preview.tile_set = ground_ts
	add_child(home_preview)
	move_child(home_preview, _ground_layer.get_index() + 1)
	if _is_garden_mode():
		# Home Island lies to the North across the vertical bridge (flush left-to-right)
		home_preview.position = Vector2(0.0, -8.0)
		_paint_preview_rect(home_preview, Rect2i(0, -6, ISLAND_WIDTH, 5))
	else:
		# Home Island lies to the East across the horizontal bridge (flush top-to-bottom)
		home_preview.position = Vector2(5.0, 0.0)
		_paint_preview_rect(home_preview, Rect2i(ISLAND_WIDTH + 2, 0, 6, ISLAND_HEIGHT))


func _paint_preview_rect(target_layer: TileMapLayer, rect: Rect2i) -> void:
	for ly in range(rect.size.y):
		for lx in range(rect.size.x):
			var x: int = rect.position.x + lx
			var y: int = rect.position.y + ly
			var atlas: Vector2i = Vector2i(1, 1)
			if ly == 0 and lx == 0:
				atlas = Vector2i(0, 0)
			elif ly == 0 and lx == rect.size.x - 1:
				atlas = Vector2i(2, 0)
			elif ly == 0:
				atlas = Vector2i(1, 0)
			elif ly == rect.size.y - 1 and lx == 0:
				atlas = Vector2i(0, 2)
			elif ly == rect.size.y - 1 and lx == rect.size.x - 1:
				atlas = Vector2i(2, 2)
			elif ly == rect.size.y - 1:
				atlas = Vector2i(1, 2)
			elif lx == 0:
				atlas = Vector2i(0, 1)
			elif lx == rect.size.x - 1:
				atlas = Vector2i(2, 1)
			target_layer.set_cell(Vector2i(x, y), 0, atlas)


func _build_perimeter_walls() -> void:
	var walls: StaticBody2D = StaticBody2D.new()
	walls.name = "IslandBorderWalls"
	add_child(walls)
	var w: float = float(ISLAND_WIDTH * GridConstants.TILE_SIZE)
	var h: float = float(ISLAND_HEIGHT * GridConstants.TILE_SIZE)
	var cam: Camera2D = _player.get_node_or_null("Camera2D") as Camera2D
	if cam != null:
		cam.limit_left = -64
		cam.limit_top = -56
		cam.limit_right = int(w) + 88
		cam.limit_bottom = int(h) + 64
	var thickness: float = 16.0
	_add_wall_rect(walls, Vector2(w * 0.5, -thickness * 0.5 + 4.0), Vector2(w + 32.0, thickness))
	_add_wall_rect(walls, Vector2(w * 0.5, h + thickness * 0.5 - 12.0), Vector2(w + 32.0, thickness))
	_add_wall_rect(walls, Vector2(-thickness * 0.5 + 4.0, h * 0.5), Vector2(thickness, h + 32.0))
	_add_wall_rect(walls, Vector2(w + thickness * 0.5 - 4.0, h * 0.5), Vector2(thickness, h + 32.0))


func _add_wall_rect(parent: StaticBody2D, pos: Vector2, sz: Vector2) -> void:
	var col: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = sz
	col.shape = shape
	col.position = pos
	parent.add_child(col)


func _build_return_bridge() -> void:
	var spr: Sprite2D = Sprite2D.new()
	spr.name = "ReturnBridgeSprite"
	spr.texture = BRIDGE_TEXTURE
	spr.region_enabled = true
	spr.z_index = 0

	var prop: InteractableProp = InteractableProp.new()
	prop.name = "ReturnBridgeProp"
	prop.prop_id = &"return_home_bridge"
	prop.prompt_text = "[Chuột phải] Qua cầu quay về Đảo Nhà"
	prop.footprint_size = Vector2i(2, 2)

	var mid_x: float = float(ISLAND_WIDTH * GridConstants.TILE_SIZE) * 0.5
	var mid_y: float = float(ISLAND_HEIGHT * GridConstants.TILE_SIZE) * 0.5
	if _is_garden_mode():
		spr.region_rect = Rect2(0, 0, 16, 48)
		spr.position = Vector2(mid_x, -8.0)
		prop.position = Vector2(mid_x, -2.0)
		prop.footprint_size = Vector2i(2, 1)
	else:
		spr.region_rect = Rect2(32, 0, 48, 16)
		spr.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 18.0, mid_y)
		prop.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 6.0, mid_y)
		prop.footprint_size = Vector2i(1, 2)

	add_child(spr)
	move_child(spr, _ground_layer.get_index() + 1)
	prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(prop)


func _build_farm_controller() -> void:
	_farm_controller = FarmLayerController.new()
	_farm_controller.name = "FarmLayerController"
	add_child(_farm_controller)
	_farm_controller.setup(_soil_layer, _entities, GARDEN_FARM_RECT, _is_cell_blocked_for_tilling)
	var inst: IslandInstance = IslandManager.get_or_create_expansion_instance(expansion_instance_id)
	if inst != null and not inst.farm_plots.is_empty():
		_farm_controller.import_plots_dict(inst.farm_plots)


func _is_cell_blocked_for_tilling(cell: Vector2i) -> bool:
	if _nodes_by_cell.has(cell):
		return true
	if _placement_controller != null and _placement_controller.has_placed_at(cell):
		return true
	for node in get_tree().get_nodes_in_group("interactable"):
		var prop: InteractableProp = node as InteractableProp
		if prop != null and prop.covers_cell(cell):
			if prop.prop_id == &"return_home_bridge":
				continue
			return true
	return false


func _build_placement_controller() -> void:
	_placement_controller = PlacementController.new()
	_placement_controller.name = "PlacementController"
	add_child(_placement_controller)
	var inst: IslandInstance = IslandManager.get_or_create_expansion_instance(expansion_instance_id)
	var area: Rect2i = Rect2i(1, 1, ISLAND_WIDTH - 2, ISLAND_HEIGHT - 2)
	_placement_controller.setup(_entities, self, area, inst, _is_cell_blocked_for_placement)


func _is_cell_blocked_for_placement(cell: Vector2i) -> bool:
	if _nodes_by_cell.has(cell):
		return true
	if _farm_controller != null:
		var plot: FarmPlotData = _farm_controller.get_plot(cell)
		if plot != null and plot.tilled:
			return true
	for node in get_tree().get_nodes_in_group("interactable"):
		var prop: InteractableProp = node as InteractableProp
		if prop != null and prop.covers_cell(cell):
			return true
	return false


func _spawn_expansion_resources() -> void:
	var inst: IslandInstance = IslandManager.get_or_create_expansion_instance(expansion_instance_id)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = IslandManager.world_seed ^ expansion_instance_id.hash()

	var building_cells: Dictionary = {}
	if inst != null:
		for b in inst.buildings:
			if b is Dictionary:
				building_cells[Vector2i(int((b as Dictionary).get("x", -99)), int((b as Dictionary).get("y", -99)))] = true

	var spawn_cell: Vector2i = Vector2i(int(ISLAND_WIDTH / 2), 2) if _is_garden_mode() else Vector2i(ISLAND_WIDTH - 2, int(ISLAND_HEIGHT / 2))
	var placed: int = 0
	var step_x: int = 3
	var step_y: int = 2
	for gy in range(1, ISLAND_HEIGHT - 1, step_y):
		for gx in range(1, ISLAND_WIDTH - 1, step_x):
			var cx: int = clampi(gx + rng.randi_range(0, step_x - 1), 1, ISLAND_WIDTH - 2)
			var cy: int = clampi(gy + rng.randi_range(0, step_y - 1), 1, ISLAND_HEIGHT - 2)
			var cell: Vector2i = Vector2i(cx, cy)
			if _nodes_by_cell.has(cell) or building_cells.has(cell):
				continue
			if cell.distance_to(spawn_cell) < 2.5:
				continue
			if inst != null and inst.farm_plots.has("%d,%d" % [cx, cy]):
				continue

			var roll: int = rng.randi_range(1, 100)
			var is_tree_roll: bool = (roll <= 38)
			var too_close: bool = false
			for existing_cell in _nodes_by_cell.keys():
				var ec: Vector2i = existing_cell as Vector2i
				var en: ResourceNode = _nodes_by_cell[ec] as ResourceNode
				var req_d: float = 2.3 if (is_tree_roll and en != null and en.node_kind == ResourceNode.NodeKind.TREE) else 1.4
				if ec.distance_to(cell) < req_d:
					too_close = true
					break
			if too_close:
				continue

			placed += 1
			var m_id: String = "%s_res_%03d" % [expansion_instance_id, placed]
			var saved: Variant = inst.node_states.get(m_id, null) if inst != null else null
			if saved is Dictionary and bool(saved.get("depleted", false)):
				continue

			var node: ResourceNode = ResourceNode.new()
			node.marker_id = m_id
			node.position = GridConstants.cell_to_world_center(cell)
			if is_tree_roll:
				node.node_kind = ResourceNode.NodeKind.TREE
				node.display_name = "Cây sồi"
				node.max_hp = 3
				node.hp = 3
				node.required_tool_id = &"tool_axe"
				node.drop_item_id = &"material_wood"
				node.drop_min = 2
				node.drop_max = 4
				node.hit_color = Color(0.84, 0.66, 0.42)
				node.setup_visual(PROPS_TEXTURE, Rect2(16, 0, 32, 32), Vector2(0, -12), Vector2(12, 8))
			elif roll <= 56:
				node.node_kind = ResourceNode.NodeKind.STONE
				node.display_name = "Đá tảng"
				node.max_hp = 3
				node.hp = 3
				node.required_tool_id = &"tool_pickaxe"
				node.drop_item_id = &"material_stone"
				node.drop_min = 2
				node.drop_max = 3
				node.hit_color = Color(0.80, 0.82, 0.85)
				node.setup_visual(ROCK_STONE_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
			elif roll <= 68:
				node.node_kind = ResourceNode.NodeKind.LARGE_STONE
				node.display_name = "Tảng đá lớn"
				node.max_hp = 5
				node.hp = 5
				node.required_tool_id = &"tool_pickaxe"
				node.drop_item_id = &"material_stone"
				node.drop_min = 3
				node.drop_max = 5
				node.hit_color = Color(0.82, 0.84, 0.86)
				node.setup_visual(LARGE_STONE_TEX, Rect2(), Vector2(0, -4), Vector2(16, 12))
			elif roll <= 80:
				node.node_kind = ResourceNode.NodeKind.IRON_ORE
				node.display_name = "Mạch quặng sắt"
				node.max_hp = 4
				node.hp = 4
				node.required_tool_id = &"tool_pickaxe"
				node.drop_item_id = &"ore_iron"
				node.drop_min = 1
				node.drop_max = 3
				node.hit_color = Color(0.84, 0.72, 0.60)
				node.setup_visual(ORE_IRON_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
			elif roll <= 90:
				node.node_kind = ResourceNode.NodeKind.COAL_ORE
				node.display_name = "Mỏ than"
				node.max_hp = 3
				node.hp = 3
				node.required_tool_id = &"tool_pickaxe"
				node.drop_item_id = &"ore_coal"
				node.drop_min = 1
				node.drop_max = 3
				node.hit_color = Color(0.50, 0.52, 0.58)
				node.setup_visual(ORE_COAL_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
			else:
				node.node_kind = ResourceNode.NodeKind.MUSHROOM
				node.display_name = "Nấm phát sáng"
				node.max_hp = 1
				node.hp = 1
				node.drop_item_id = &"forage_mushroom"
				node.drop_min = 1
				node.drop_max = 2
				node.hit_color = Color(0.62, 0.94, 0.78)
				node.setup_visual(MUSHROOM_TEX, Rect2(), Vector2(0, -2), Vector2(10, 8))

			if saved is Dictionary:
				if bool(saved.get("stump", false)):
					node.convert_to_stump(int(saved.get("hp", 2)))
				elif saved.has("hp"):
					node.hp = clampi(int(saved["hp"]), 1, node.max_hp)
			node.state_changed.connect(_on_expansion_node_state_changed)
			node.feedback_requested.connect(_on_expansion_node_feedback)
			_entities.add_child(node)
			_nodes_by_cell[cell] = node


func _on_expansion_node_state_changed(m_id: String, new_hp: int, is_depleted: bool, is_stump: bool) -> void:
	var inst: IslandInstance = IslandManager.get_or_create_expansion_instance(expansion_instance_id)
	if inst != null:
		inst.node_states[m_id] = { "hp": new_hp, "depleted": is_depleted, "stump": is_stump }
	if is_depleted:
		for cell in _nodes_by_cell.keys():
			var n: ResourceNode = _nodes_by_cell[cell] as ResourceNode
			if n != null and n.marker_id == m_id:
				_nodes_by_cell.erase(cell)
				break


func _on_expansion_node_feedback(message: String, world_pos: Vector2, accent_color: Color, item_ids: Array[StringName]) -> void:
	var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
	fx.accent_color = accent_color
	fx.global_position = world_pos
	add_child(fx)
	_emit_feedback(message, item_ids)


func _on_resource_interact_requested(node: ResourceNode) -> void:
	if node == null or not is_instance_valid(node):
		return
	var res: Dictionary = node.open_chest()
	if not bool(res.get("ok", false)):
		_emit_feedback(String(res.get("message", "")))


func _emit_feedback(message: String, item_ids: Array[StringName] = []) -> void:
	if not message.is_empty():
		feedback_emitted.emit(message, item_ids)


func _spawn_fx(cell: Vector2i, color: Color) -> void:
	var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
	fx.accent_color = color
	fx.global_position = GridConstants.cell_to_world_center(cell)
	add_child(fx)


func _on_prop_interacted(prop_id: StringName, message: String) -> void:
	if prop_id == &"return_home_bridge":
		bridge_travel_requested.emit(IslandManager.HOME_INSTANCE_ID, "Đảo Nhà Skyanchor")
		return
	_emit_feedback(message)


func _on_player_tool_action(tool_id: StringName, target_cell: Vector2i) -> void:
	var res_node: ResourceNode = _nodes_by_cell.get(target_cell, null) as ResourceNode
	if res_node != null and is_instance_valid(res_node):
		var tier: int = InventoryManager.get_tool_tier(tool_id)
		var res_hit: Dictionary = res_node.hit_by_tool(tool_id, tier)
		_emit_feedback(String(res_hit.get("message", "")))
		return

	if (tool_id == &"tool_pickaxe" or tool_id == &"tool_axe") and _placement_controller != null and _placement_controller.has_placed_at(target_cell):
		var rem: Dictionary = _placement_controller.try_remove(target_cell)
		if bool(rem.get("ok", false)):
			_spawn_fx(target_cell, Color(0.92, 0.82, 0.62))
			var rem_id: StringName = StringName(rem.get("item_id", &""))
			var items: Array[StringName] = []
			if rem_id != &"":
				items.append(rem_id)
			_emit_feedback(String(rem["message"]), items)
		else:
			_emit_feedback(String(rem.get("message", "")))
		return

	if _farm_controller != null:
		var fx_color: Color = TOOL_COLORS.get(tool_id, Color.WHITE)
		if tool_id == &"tool_hoe":
			var res: Dictionary = _farm_controller.try_till(target_cell)
			if res["ok"]:
				_spawn_fx(target_cell, fx_color)
				AudioManager.play_sfx(&"till")
			_emit_feedback(String(res["message"]))
			return
		if tool_id == &"tool_watering_can":
			var res: Dictionary = _farm_controller.try_water(target_cell)
			if res["ok"]:
				_spawn_fx(target_cell, fx_color)
			_emit_feedback(String(res["message"]))
			return
		if tool_id == &"tool_pickaxe" or tool_id == &"tool_axe":
			var unt_res: Dictionary = _farm_controller.try_untill(target_cell)
			if bool(unt_res.get("ok", false)):
				_spawn_fx(target_cell, Color(0.76, 0.56, 0.36))
				AudioManager.play_sfx(&"till")
				_emit_feedback(String(unt_res.get("message", "")))
				return

	_spawn_fx(target_cell, TOOL_COLORS.get(tool_id, Color.WHITE))


func _on_seed_plant_requested(seed_item_id: StringName, slot_index: int, target_cell: Vector2i) -> void:
	if _farm_controller == null:
		_emit_feedback("Khu Xưởng Tây không có đất trồng — hãy sang Khu Vườn Mở Rộng!")
		return
	var res: Dictionary = _farm_controller.try_plant(target_cell, seed_item_id, slot_index)
	if res["ok"]:
		_spawn_fx(target_cell, Color(0.62, 0.90, 0.48))
		AudioManager.play_sfx(&"plant")
	_emit_feedback(String(res["message"]))


func _on_crop_harvest_requested(target_cell: Vector2i) -> void:
	if _farm_controller == null:
		return
	var res: Dictionary = _farm_controller.try_harvest(target_cell)
	if res["ok"]:
		_spawn_fx(target_cell, Color(1.0, 0.88, 0.42))
		AudioManager.play_sfx(&"pickup")
	var items: Array[StringName] = []
	var harvested_id: StringName = StringName(res.get("item_id", &""))
	if harvested_id != &"":
		items.append(harvested_id)
	_emit_feedback(String(res["message"]), items)


func _on_place_item_requested(item_id: StringName, slot_index: int, target_cell: Vector2i) -> void:
	if _placement_controller == null:
		return
	var res: Dictionary = _placement_controller.try_place(target_cell, item_id, slot_index, _player.get_feet_cell())
	if bool(res.get("ok", false)):
		_spawn_fx(target_cell, Color(0.86, 0.94, 0.68))
		var items: Array[StringName] = [item_id]
		_emit_feedback(String(res["message"]), items)
	else:
		_emit_feedback(String(res.get("message", "")))


func _on_placed_interact_requested(target_cell: Vector2i) -> void:
	if _placement_controller == null or not _placement_controller.has_placed_at(target_cell):
		return
	if _placement_controller.is_placed_chest_at(target_cell):
		storage_requested.emit()
		return
	var st_type: int = _placement_controller.get_placed_station_type(target_cell)
	if st_type >= 0:
		crafting_requested.emit(st_type as RecipeData.StationType)
		return
	var rem: Dictionary = _placement_controller.try_remove(target_cell)
	if bool(rem.get("ok", false)):
		_spawn_fx(target_cell, Color(0.92, 0.82, 0.62))
		var rem_id: StringName = StringName(rem.get("item_id", &""))
		var items: Array[StringName] = []
		if rem_id != &"":
			items.append(rem_id)
		_emit_feedback(String(rem["message"]), items)
	else:
		_emit_feedback(String(rem.get("message", "")))


func _on_sky_anchor_use_requested(_slot_index: int) -> void:
	_emit_feedback("Khu mở rộng thuộc Đảo Nhà đã neo vĩnh viễn rồi!")
