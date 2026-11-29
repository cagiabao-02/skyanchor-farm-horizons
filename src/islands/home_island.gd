class_name HomeIsland
extends Node2D
## Home Island scene: floating sky island TileMapLayer, perimeter collision,
## farmable meadow (FarmLayerController), cottage (sleep), balloon dock pier, and signpost.

signal prompt_changed(prompt_text: String)
signal feedback_emitted(message: String, item_ids: Array[StringName])
signal sleep_requested()
signal dock_map_requested()
signal storage_requested()

const ISLAND_WIDTH: int = 20
const ISLAND_HEIGHT: int = 12
const FARMABLE_AREA: Rect2i = Rect2i(6, 5, 8, 6)

const HILLS_TEXTURE: Texture2D = preload("res://assets/tilesets/hills.png")
const BRIDGE_TEXTURE: Texture2D = preload("res://assets/tilesets/wood_bridge.png")
const HOUSE_TEXTURE: Texture2D = preload("res://assets/sprites/buildings/small_house.png")
const SIGN_TEXTURE: Texture2D = preload("res://assets/sprites/buildings/wooden_sign.png")
const CHEST_TEXTURE: Texture2D = preload("res://assets/sprites/resources/chests/chest_oak.png")
const BALLOON_TEXTURE: Texture2D = preload("res://assets/sprites/balloon/hot_air_balloon.png")
const PROPS_TEXTURE: Texture2D = preload("res://assets/sprites/resources/grass_biome_props.png")

const TOOL_COLORS: Dictionary = {
	&"tool_hoe": Color(0.76, 0.56, 0.36),
	&"tool_watering_can": Color(0.45, 0.78, 0.96),
	&"tool_axe": Color(0.86, 0.68, 0.42),
	&"tool_pickaxe": Color(0.78, 0.84, 0.90),
}

@onready var _ground_layer: TileMapLayer = $GroundLayer
@onready var _soil_layer: TileMapLayer = $FarmSoilLayer
@onready var _entities: Node2D = $YSortEntities
@onready var _player: PlayerController = $YSortEntities/Player
@onready var _tile_targeter: TileTargeter = $TileTargeter
@onready var _arrival_point: Marker2D = $ArrivalPoint
@onready var _clouds_layer: Node2D = $SkyBackdrop/Clouds

var _farm_controller: FarmLayerController = null
var _balloon_sprite: Sprite2D = null
var _balloon_base_y: float = 0.0
var _balloon_time: float = 0.0
var _nodes_by_cell: Dictionary = {} # Vector2i -> ResourceNode


func _ready() -> void:
	_build_sky_clouds()
	_build_island_tiles()
	_build_perimeter_walls()
	_build_farm_controller()
	_build_props_and_interactables()

	_player.global_position = _arrival_point.global_position
	_player.tool_action_triggered.connect(_on_player_tool_action)

	_tile_targeter.set_player(_player)
	_tile_targeter.set_farm_controller(_farm_controller)
	_tile_targeter.hovered_prompt_changed.connect(func(text: String) -> void: prompt_changed.emit(text))
	_tile_targeter.seed_plant_requested.connect(_on_seed_plant_requested)
	_tile_targeter.crop_harvest_requested.connect(_on_crop_harvest_requested)


func move_player_to_arrival() -> void:
	_player.global_position = _arrival_point.global_position


func _process(delta: float) -> void:
	_balloon_time += delta
	if _balloon_sprite != null:
		_balloon_sprite.position.y = _balloon_base_y + sin(_balloon_time * 2.2) * 2.5
		_balloon_sprite.frame = int(_balloon_time * 4.0) % 2

	for i in range(_clouds_layer.get_child_count()):
		var cloud: Node2D = _clouds_layer.get_child(i) as Node2D
		if cloud != null:
			cloud.position.x += (4.0 + float(i % 3) * 2.5) * delta
			if cloud.position.x > 460.0:
				cloud.position.x = -120.0


func _build_sky_clouds() -> void:
	var cloud_specs: Array[Dictionary] = [
		{ "pos": Vector2(-40, -36), "size": Vector2(68, 16) },
		{ "pos": Vector2(140, -48), "size": Vector2(88, 18) },
		{ "pos": Vector2(310, -24), "size": Vector2(64, 14) },
		{ "pos": Vector2(-50, 224), "size": Vector2(92, 20) },
		{ "pos": Vector2(180, 240), "size": Vector2(110, 22) },
		{ "pos": Vector2(350, 218), "size": Vector2(74, 16) },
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
			elif not FARMABLE_AREA.has_point(Vector2i(x, y)):
				var h: int = (x * 31 + y * 17) % 19
				if h == 0:
					atlas = Vector2i(0, 5)
				elif h == 3:
					atlas = Vector2i(1, 5)
				elif h == 7:
					atlas = Vector2i(5, 5)
			_ground_layer.set_cell(Vector2i(x, y), 0, atlas)


func _build_farm_controller() -> void:
	_farm_controller = FarmLayerController.new()
	_farm_controller.name = "FarmLayerController"
	add_child(_farm_controller)
	_farm_controller.setup(_soil_layer, _entities, FARMABLE_AREA)

	var home_inst: IslandInstance = IslandManager.get_instance(IslandManager.HOME_INSTANCE_ID)
	if home_inst != null and not home_inst.farm_plots.is_empty():
		_farm_controller.import_plots_dict(home_inst.farm_plots)
	else:
		# Pre-till a starter 4-plot row on first load
		for fx in range(8, 12):
			_farm_controller.try_till(Vector2i(fx, 7))


func sync_farm_to_instance() -> void:
	if _farm_controller == null:
		return
	var home_inst: IslandInstance = IslandManager.get_instance(IslandManager.HOME_INSTANCE_ID)
	if home_inst != null:
		home_inst.farm_plots = _farm_controller.export_plots_dict()


func _build_perimeter_walls() -> void:
	var walls: StaticBody2D = StaticBody2D.new()
	walls.name = "IslandBorderWalls"
	add_child(walls)

	var w: float = float(ISLAND_WIDTH * GridConstants.TILE_SIZE)
	var h: float = float(ISLAND_HEIGHT * GridConstants.TILE_SIZE)
	var thickness: float = 16.0

	_add_wall_rect(walls, Vector2(w * 0.5, -thickness * 0.5 + 4.0), Vector2(w + 32.0, thickness))
	_add_wall_rect(walls, Vector2(w * 0.5, h + thickness * 0.5 - 12.0), Vector2(w + 32.0, thickness))
	_add_wall_rect(walls, Vector2(-thickness * 0.5 + 4.0, h * 0.5), Vector2(thickness, h + 32.0))
	_add_wall_rect(walls, Vector2(w + thickness * 0.5 - 4.0, 42.0), Vector2(thickness, 84.0))
	_add_wall_rect(walls, Vector2(w + thickness * 0.5 - 4.0, 150.0), Vector2(thickness, 84.0))
	_add_wall_rect(walls, Vector2(w + 48.0, 96.0), Vector2(thickness, 36.0))
	_add_wall_rect(walls, Vector2(w + 22.0, 82.0), Vector2(48.0, 10.0))
	_add_wall_rect(walls, Vector2(w + 22.0, 110.0), Vector2(48.0, 10.0))


func _add_wall_rect(parent: StaticBody2D, pos: Vector2, sz: Vector2) -> void:
	var col: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = sz
	col.shape = shape
	col.position = pos
	parent.add_child(col)


func _build_props_and_interactables() -> void:
	# 1. Cozy Wooden Cottage (Right-Click to sleep to next day!)
	var house: InteractableProp = InteractableProp.new()
	house.name = "Farmhouse"
	house.prop_id = &"farmhouse"
	house.prompt_text = "[Chuột phải] Ngủ qua ngày mới"
	house.feedback_message = ""
	house.footprint_size = Vector2i(4, 3)
	house.position = GridConstants.cell_to_world_center(Vector2i(4, 3))

	var house_sprite: Sprite2D = Sprite2D.new()
	house_sprite.texture = HOUSE_TEXTURE
	house_sprite.region_enabled = true
	house_sprite.region_rect = Rect2(64, 128, 64, 64)
	house_sprite.offset = Vector2(0, -16)
	house.add_child(house_sprite)

	var house_col: CollisionShape2D = CollisionShape2D.new()
	var house_shape: RectangleShape2D = RectangleShape2D.new()
	house_shape.size = Vector2(48, 28)
	house_col.shape = house_shape
	house_col.position = Vector2(0, -2)
	house.add_child(house_col)
	house.interacted.connect(_on_prop_interacted)
	_entities.add_child(house)

	# 1b. Home Storage Chest right beside the Farmhouse
	var chest: InteractableProp = InteractableProp.new()
	chest.name = "StorageChest"
	chest.prop_id = &"storage_chest"
	chest.prompt_text = "[Chuột phải] Mở Rương Kho Đảo Nhà"
	chest.footprint_size = Vector2i(1, 1)
	chest.position = GridConstants.cell_to_world_center(Vector2i(7, 3))
	var chest_spr: Sprite2D = Sprite2D.new()
	chest_spr.texture = CHEST_TEXTURE
	chest_spr.region_enabled = true
	chest_spr.region_rect = Rect2(0, 0, 32, 32)
	chest_spr.offset = Vector2(0, -4)
	chest.add_child(chest_spr)
	var chest_col: CollisionShape2D = CollisionShape2D.new()
	var chest_shp: RectangleShape2D = RectangleShape2D.new()
	chest_shp.size = Vector2(14, 10)
	chest_col.shape = chest_shp
	chest.add_child(chest_col)
	chest.interacted.connect(_on_prop_interacted)
	_entities.add_child(chest)

	# 2. East Balloon Dock Pier
	var pier_sprite: Sprite2D = Sprite2D.new()
	pier_sprite.name = "BalloonPier"
	pier_sprite.texture = BRIDGE_TEXTURE
	pier_sprite.region_enabled = true
	pier_sprite.region_rect = Rect2(32, 0, 48, 16)
	pier_sprite.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 20.0, 96.0)
	pier_sprite.z_index = -1
	add_child(pier_sprite)

	var dock: InteractableProp = InteractableProp.new()
	dock.name = "BalloonDock"
	dock.prop_id = &"balloon_dock"
	dock.prompt_text = "[Chuột phải] Bến khinh khí cầu — Mở Bản đồ đảo"
	dock.feedback_message = ""
	dock.footprint_size = Vector2i(3, 2)
	dock.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 28.0, 96.0)
	dock.interacted.connect(_on_prop_interacted)
	_entities.add_child(dock)

	var balloon_interact: InteractableProp = InteractableProp.new()
	balloon_interact.name = "BalloonInteractable"
	balloon_interact.prop_id = &"balloon_dock"
	balloon_interact.prompt_text = "[Chuột phải] Lên Khinh khí cầu — Mở Bản đồ đảo"
	balloon_interact.footprint_size = Vector2i(3, 4)
	balloon_interact.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 60.0, 88.0)
	balloon_interact.interacted.connect(_on_prop_interacted)
	_entities.add_child(balloon_interact)

	# Moored Hot Air Balloon floating gently off the east pier
	_balloon_sprite = Sprite2D.new()
	_balloon_sprite.name = "MooredBalloon"
	_balloon_sprite.texture = BALLOON_TEXTURE
	_balloon_sprite.hframes = 2
	_balloon_sprite.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 64.0, 74.0)
	_balloon_base_y = _balloon_sprite.position.y
	_entities.add_child(_balloon_sprite)

	# 3. Welcome Signpost
	var sign_prop: InteractableProp = InteractableProp.new()
	sign_prop.name = "WelcomeSign"
	sign_prop.prop_id = &"welcome_sign"
	sign_prop.prompt_text = "[Chuột phải] Đọc biển chỉ dẫn"
	sign_prop.feedback_message = "Cuốc(1) -> Gieo(5-8) -> Tưới(2) -> Ngủ ở nhà • Tab mở túi • M xem bản đồ đảo."
	sign_prop.footprint_size = Vector2i(1, 1)
	sign_prop.position = GridConstants.cell_to_world_center(Vector2i(14, 5))

	var sign_sprite: Sprite2D = Sprite2D.new()
	sign_sprite.texture = SIGN_TEXTURE
	sign_sprite.offset = Vector2(0, -4)
	sign_prop.add_child(sign_sprite)

	var sign_col: CollisionShape2D = CollisionShape2D.new()
	var sign_shape: RectangleShape2D = RectangleShape2D.new()
	sign_shape.size = Vector2(10, 8)
	sign_col.shape = sign_shape
	sign_prop.add_child(sign_col)
	sign_prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(sign_prop)

	# 4. Choppable Oak Trees (Tree -> Stump -> Depleted, persisted in home IslandInstance)
	var home_inst: IslandInstance = IslandManager.get_instance(IslandManager.HOME_INSTANCE_ID)
	var tree_cells: Array[Vector2i] = [
		Vector2i(2, 8),
		Vector2i(3, 10),
		Vector2i(16, 2),
		Vector2i(18, 3),
		Vector2i(16, 10),
	]
	for idx in range(tree_cells.size()):
		var cell: Vector2i = tree_cells[idx]
		var m_id: String = "home_tree_%02d" % (idx + 1)
		var saved: Variant = home_inst.node_states.get(m_id, null) if home_inst != null else null
		if saved is Dictionary and bool(saved.get("depleted", false)):
			continue

		var tree: ResourceNode = ResourceNode.new()
		tree.marker_id = m_id
		tree.node_kind = ResourceNode.NodeKind.TREE
		tree.display_name = "Cây sồi"
		tree.max_hp = 3
		tree.hp = 3
		tree.required_tool_id = &"tool_axe"
		tree.drop_item_id = &"material_wood"
		tree.drop_min = 2
		tree.drop_max = 4
		tree.hit_color = Color(0.84, 0.66, 0.42)
		tree.position = GridConstants.cell_to_world_center(cell)
		tree.setup_visual(PROPS_TEXTURE, Rect2(16, 0, 32, 32), Vector2(0, -12), Vector2(12, 8))
		if saved is Dictionary:
			if bool(saved.get("stump", false)):
				tree.convert_to_stump(int(saved.get("hp", 2)))
			elif saved.has("hp"):
				tree.hp = clampi(int(saved["hp"]), 1, tree.max_hp)
		tree.state_changed.connect(_on_home_tree_state_changed)
		tree.feedback_requested.connect(_on_home_tree_feedback)
		_entities.add_child(tree)
		_nodes_by_cell[cell] = tree


func _spawn_fx(cell: Vector2i, color: Color) -> void:
	var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
	fx.accent_color = color
	fx.global_position = GridConstants.cell_to_world_center(cell)
	add_child(fx)


func _emit_feedback(message: String, item_ids: Array[StringName] = []) -> void:
	if not message.is_empty():
		feedback_emitted.emit(message, item_ids)


func _on_prop_interacted(prop_id: StringName, message: String) -> void:
	if prop_id == &"farmhouse":
		sleep_requested.emit()
		return
	if prop_id == &"balloon_dock":
		dock_map_requested.emit()
		return
	if prop_id == &"storage_chest":
		storage_requested.emit()
		return
	_emit_feedback(message)


func _on_home_tree_state_changed(m_id: String, new_hp: int, depleted: bool, is_stump: bool) -> void:
	var home_inst: IslandInstance = IslandManager.get_instance(IslandManager.HOME_INSTANCE_ID)
	if home_inst != null:
		home_inst.node_states[m_id] = {
			"hp": new_hp,
			"depleted": depleted,
			"stump": is_stump,
		}
	if depleted:
		for cell in _nodes_by_cell.keys():
			var n: ResourceNode = _nodes_by_cell[cell] as ResourceNode
			if n != null and n.marker_id == m_id:
				_nodes_by_cell.erase(cell)
				break


func _on_home_tree_feedback(message: String, world_pos: Vector2, accent_color: Color, item_ids: Array[StringName]) -> void:
	var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
	fx.accent_color = accent_color
	fx.global_position = world_pos
	add_child(fx)
	_emit_feedback(message, item_ids)


func _on_player_tool_action(tool_id: StringName, target_cell: Vector2i) -> void:
	var node: ResourceNode = _nodes_by_cell.get(target_cell, null) as ResourceNode
	if node != null and is_instance_valid(node):
		var item_data: ItemData = InventoryManager.get_item_data(tool_id)
		var tier: int = item_data.tool_tier if item_data != null else 1
		var res: Dictionary = node.hit_by_tool(tool_id, tier)
		_emit_feedback(String(res.get("message", "")))
		return

	var fx_color: Color = TOOL_COLORS.get(tool_id, Color.WHITE)
	if tool_id == &"tool_hoe":
		var res: Dictionary = _farm_controller.try_till(target_cell)
		if res["ok"]:
			_spawn_fx(target_cell, fx_color)
		_emit_feedback(String(res["message"]))
	elif tool_id == &"tool_watering_can":
		var res: Dictionary = _farm_controller.try_water(target_cell)
		if res["ok"]:
			_spawn_fx(target_cell, fx_color)
		_emit_feedback(String(res["message"]))
	else:
		_spawn_fx(target_cell, fx_color)
		var item_data: ItemData = InventoryManager.get_item_data(tool_id)
		var tool_name: String = item_data.display_name if item_data != null else String(tool_id)
		_emit_feedback("%s tại ô (%d, %d)" % [tool_name, target_cell.x, target_cell.y])


func _on_seed_plant_requested(seed_item_id: StringName, slot_index: int, target_cell: Vector2i) -> void:
	var res: Dictionary = _farm_controller.try_plant(target_cell, seed_item_id, slot_index)
	if res["ok"]:
		_spawn_fx(target_cell, Color(0.62, 0.90, 0.48))
	_emit_feedback(String(res["message"]))


func _on_crop_harvest_requested(target_cell: Vector2i) -> void:
	var res: Dictionary = _farm_controller.try_harvest(target_cell)
	if res["ok"]:
		_spawn_fx(target_cell, Color(1.0, 0.88, 0.42))
	var items: Array[StringName] = []
	var harvested_id: StringName = StringName(res.get("item_id", &""))
	if harvested_id != &"":
		items.append(harvested_id)
	_emit_feedback(String(res["message"]), items)
