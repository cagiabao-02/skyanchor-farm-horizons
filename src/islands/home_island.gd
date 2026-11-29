class_name HomeIsland
extends Node2D
## P0 Home Island scene: floating sky island TileMapLayer, perimeter collision,
## cozy farm clearing, cottage, balloon dock pier, and contextual interactables.

signal prompt_changed(prompt_text: String)
signal feedback_emitted(message: String)

const ISLAND_WIDTH: int = 20
const ISLAND_HEIGHT: int = 12
const CLIFF_ROW: int = ISLAND_HEIGHT

const HILLS_TEXTURE: Texture2D = preload("res://assets/tilesets/hills.png")
const DIRT_TEXTURE: Texture2D = preload("res://assets/tilesets/tilled_dirt.png")
const BRIDGE_TEXTURE: Texture2D = preload("res://assets/tilesets/wood_bridge.png")
const HOUSE_TEXTURE: Texture2D = preload("res://assets/sprites/buildings/small_house.png")
const PROPS_TEXTURE: Texture2D = preload("res://assets/sprites/resources/grass_biome_props.png")

const TOOL_FEEDBACK: Dictionary = {
	&"tool_hoe": { "label": "Cuốc đất", "color": Color(0.76, 0.56, 0.36) },
	&"tool_watering_can": { "label": "Tưới nước", "color": Color(0.45, 0.78, 0.96) },
	&"tool_axe": { "label": "Chặt bằng rìu", "color": Color(0.86, 0.68, 0.42) },
	&"tool_pickaxe": { "label": "Đào bằng cuốc chim", "color": Color(0.78, 0.84, 0.90) },
}

@onready var _ground_layer: TileMapLayer = $GroundLayer
@onready var _soil_layer: TileMapLayer = $FarmSoilLayer
@onready var _entities: Node2D = $YSortEntities
@onready var _player: PlayerController = $YSortEntities/Player
@onready var _tile_targeter: TileTargeter = $TileTargeter
@onready var _arrival_point: Marker2D = $ArrivalPoint
@onready var _clouds_layer: Node2D = $SkyBackdrop/Clouds

var _cloud_time: float = 0.0


func _ready() -> void:
	_build_sky_clouds()
	_build_island_tiles()
	_build_perimeter_walls()
	_build_props_and_interactables()

	_player.global_position = _arrival_point.global_position
	_player.tool_action_triggered.connect(_on_player_tool_action)

	_tile_targeter.set_player(_player)
	_tile_targeter.hovered_prompt_changed.connect(func(text: String) -> void: prompt_changed.emit(text))


func _process(delta: float) -> void:
	_cloud_time += delta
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
		holder.add_child(base)

		var puff: ColorRect = ColorRect.new()
		puff.color = Color(1.0, 1.0, 1.0, 0.85)
		puff.position = Vector2(sz.x * 0.18, -sz.y * 0.35)
		puff.size = Vector2(sz.x * 0.55, sz.y * 0.65)
		holder.add_child(puff)

		_clouds_layer.add_child(holder)


func _build_island_tiles() -> void:
	# Ground TileSet from Sprout Lands hills.png (16x16 floating island edges & cliff wall)
	var ground_ts: TileSet = TileSet.new()
	ground_ts.tile_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	var hills_src: TileSetAtlasSource = TileSetAtlasSource.new()
	hills_src.texture = HILLS_TEXTURE
	hills_src.texture_region_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	var hills_coords: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
		Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3),
		Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(5, 5),
	]
	for coord in hills_coords:
		hills_src.create_tile(coord)
	ground_ts.add_source(hills_src, 0)
	_ground_layer.tile_set = ground_ts

	# Paint 20x12 walkable grass top + 1 cliff wall row underneath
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
			else:
				var h: int = (x * 31 + y * 17) % 19
				if h == 0:
					atlas = Vector2i(0, 5)
				elif h == 3:
					atlas = Vector2i(1, 5)
				elif h == 7:
					atlas = Vector2i(5, 5)
			_ground_layer.set_cell(Vector2i(x, y), 0, atlas)

	# Floating cliff underside row
	for x in range(ISLAND_WIDTH):
		var cliff_atlas: Vector2i = Vector2i(1, 3)
		if x == 0:
			cliff_atlas = Vector2i(0, 3)
		elif x == ISLAND_WIDTH - 1:
			cliff_atlas = Vector2i(2, 3)
		_ground_layer.set_cell(Vector2i(x, CLIFF_ROW), 0, cliff_atlas)

	# Farm clearing preview patch (ready for P1 farming plots)
	var dirt_ts: TileSet = TileSet.new()
	dirt_ts.tile_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	var dirt_src: TileSetAtlasSource = TileSetAtlasSource.new()
	dirt_src.texture = DIRT_TEXTURE
	dirt_src.texture_region_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	for dy in range(3):
		for dx in range(3):
			dirt_src.create_tile(Vector2i(dx, dy))
	dirt_ts.add_source(dirt_src, 0)
	_soil_layer.tile_set = dirt_ts

	# 6x4 farm plot clearing at (7..12, 6..9)
	for fy in range(6, 10):
		for fx in range(7, 13):
			var ax: int = 0 if fx == 7 else (2 if fx == 12 else 1)
			var ay: int = 0 if fy == 6 else (2 if fy == 9 else 1)
			_soil_layer.set_cell(Vector2i(fx, fy), 0, Vector2i(ax, ay))


func _build_perimeter_walls() -> void:
	var walls: StaticBody2D = StaticBody2D.new()
	walls.name = "IslandBorderWalls"
	add_child(walls)

	var w: float = float(ISLAND_WIDTH * GridConstants.TILE_SIZE)
	var h: float = float(ISLAND_HEIGHT * GridConstants.TILE_SIZE)
	var thickness: float = 16.0

	# Top, Bottom, Left, Right borders (keeping player safely inside the grass top)
	_add_wall_rect(walls, Vector2(w * 0.5, -thickness * 0.5 + 4.0), Vector2(w + 32.0, thickness))
	_add_wall_rect(walls, Vector2(w * 0.5, h + thickness * 0.5 - 4.0), Vector2(w + 32.0, thickness))
	_add_wall_rect(walls, Vector2(-thickness * 0.5 + 4.0, h * 0.5), Vector2(thickness, h + 32.0))
	# East side leaves a 2-tile walkway onto the Balloon Dock pier (rows 5..6)
	_add_wall_rect(walls, Vector2(w + thickness * 0.5 - 4.0, 40.0), Vector2(thickness, 80.0))
	_add_wall_rect(walls, Vector2(w + thickness * 0.5 - 4.0, 152.0), Vector2(thickness, 80.0))
	# Pier end-cap and side railings
	_add_wall_rect(walls, Vector2(w + 48.0, 96.0), Vector2(thickness, 48.0))
	_add_wall_rect(walls, Vector2(w + 20.0, 74.0), Vector2(48.0, 12.0))
	_add_wall_rect(walls, Vector2(w + 20.0, 118.0), Vector2(48.0, 12.0))


func _add_wall_rect(parent: StaticBody2D, pos: Vector2, sz: Vector2) -> void:
	var col: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = sz
	col.shape = shape
	col.position = pos
	parent.add_child(col)


func _build_props_and_interactables() -> void:
	# 1. Cozy Wooden Cottage (top-left of island)
	var house: InteractableProp = InteractableProp.new()
	house.name = "Farmhouse"
	house.prop_id = &"farmhouse"
	house.prompt_text = "[Chuột phải] Nhà nông trại (Ngủ qua ngày - mở ở P1)"
	house.feedback_message = "Ngôi nhà ấm cúng! Cơ chế ngủ qua ngày sẽ mở ở mốc P1."
	house.footprint_size = Vector2i(4, 3)
	house.position = GridConstants.cell_to_world_center(Vector2i(4, 3))

	var house_sprite: Sprite2D = Sprite2D.new()
	house_sprite.texture = HOUSE_TEXTURE
	house_sprite.region_enabled = true
	house_sprite.region_rect = Rect2(64, 128, 64, 64) # Sky-blue roof wooden cottage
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

	# 2. East Balloon Dock Pier (extends past east cliff)
	var pier_sprite: Sprite2D = Sprite2D.new()
	pier_sprite.name = "BalloonPier"
	pier_sprite.texture = BRIDGE_TEXTURE
	pier_sprite.region_enabled = true
	pier_sprite.region_rect = Rect2(32, 0, 48, 24)
	pier_sprite.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 18.0, 96.0)
	pier_sprite.z_index = -1
	add_child(pier_sprite)

	var dock: InteractableProp = InteractableProp.new()
	dock.name = "BalloonDock"
	dock.prop_id = &"balloon_dock"
	dock.prompt_text = "[Chuột phải] Bến khinh khí cầu (Bản đồ đảo - mở ở P2/P3)"
	dock.feedback_message = "Bến khinh khí cầu sẵn sàng! Bản đồ và chuyến bay sẽ mở ở P2/P3."
	dock.footprint_size = Vector2i(2, 2)
	dock.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 28.0, 96.0)
	dock.interacted.connect(_on_prop_interacted)
	_entities.add_child(dock)

	# 3. Welcome Signpost near the farm clearing
	var sign_prop: InteractableProp = InteractableProp.new()
	sign_prop.name = "WelcomeSign"
	sign_prop.prop_id = &"welcome_sign"
	sign_prop.prompt_text = "[Chuột phải] Đọc biển chỉ dẫn"
	sign_prop.feedback_message = "Skyanchor Farm: WASD đi 8 hướng • Chuột trái dùng công cụ • 1-4 hoặc cuộn chuột đổi đồ."
	sign_prop.footprint_size = Vector2i(1, 1)
	sign_prop.position = GridConstants.cell_to_world_center(Vector2i(14, 5))

	var sign_sprite: Sprite2D = Sprite2D.new()
	sign_sprite.texture = PROPS_TEXTURE
	sign_sprite.region_enabled = true
	sign_sprite.region_rect = Rect2(64, 32, 16, 16) # Wooden stump/post marker
	sign_sprite.offset = Vector2(0, -4)
	sign_prop.add_child(sign_sprite)

	var sign_col: CollisionShape2D = CollisionShape2D.new()
	var sign_shape: RectangleShape2D = RectangleShape2D.new()
	sign_shape.size = Vector2(10, 8)
	sign_col.shape = sign_shape
	sign_prop.add_child(sign_col)
	sign_prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(sign_prop)

	# 4. Decorative Oak Trees around the edges (with Y-sort and trunk collision)
	var tree_cells: Array[Vector2i] = [
		Vector2i(2, 8),
		Vector2i(3, 10),
		Vector2i(16, 2),
		Vector2i(18, 3),
		Vector2i(16, 10),
	]
	for cell in tree_cells:
		var tree: StaticBody2D = StaticBody2D.new()
		tree.position = GridConstants.cell_to_world_center(cell)

		var spr: Sprite2D = Sprite2D.new()
		spr.texture = PROPS_TEXTURE
		spr.region_enabled = true
		spr.region_rect = Rect2(16, 0, 32, 32)
		spr.offset = Vector2(0, -12)
		tree.add_child(spr)

		var col: CollisionShape2D = CollisionShape2D.new()
		var shp: RectangleShape2D = RectangleShape2D.new()
		shp.size = Vector2(12, 8)
		col.shape = shp
		col.position = Vector2(0, -2)
		tree.add_child(col)
		_entities.add_child(tree)


func _on_prop_interacted(_prop_id: StringName, message: String) -> void:
	feedback_emitted.emit(message)


func _on_player_tool_action(tool_id: StringName, target_cell: Vector2i) -> void:
	var info: Dictionary = TOOL_FEEDBACK.get(tool_id, { "label": str(tool_id), "color": Color.WHITE })
	var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
	fx.accent_color = info["color"]
	fx.global_position = GridConstants.cell_to_world_center(target_cell)
	add_child(fx)
	feedback_emitted.emit("%s tại ô (%d, %d)" % [info["label"], target_cell.x, target_cell.y])
