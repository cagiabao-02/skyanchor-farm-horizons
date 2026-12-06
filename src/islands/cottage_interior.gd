class_name CottageInterior
extends Node2D
## Cozy interior of the Sky Cottage on Home Island (12x9 tiles) built with
## official Sprout Lands wooden_house.png tileset & basic_furniture.png sprites:
## Bed (sleep), Cottage Kitchen (all Campfire + 2 specialty dishes),
## Wardrobe (4 full-body player outfits), Exit Door, and PlacementController furniture.

signal prompt_changed(prompt_text: String)
signal feedback_emitted(message: String, item_ids: Array[StringName])
signal sleep_requested()
signal crafting_requested(station: RecipeData.StationType)
signal wardrobe_requested()
signal storage_requested(chest_id: String)
signal exit_cottage_requested()

const WOODEN_HOUSE_TEX: Texture2D = preload("res://assets/tilesets/wooden_house.png")
const BASIC_FURNITURE_TEX: Texture2D = preload("res://assets/sprites/buildings/basic_furniture.png")
const KITCHEN_TEX: Texture2D = preload("res://assets/sprites/buildings/cottage_kitchen.png")

const ROOM_WIDTH: int = 12
const ROOM_HEIGHT: int = 9
const BUILDABLE_AREA: Rect2i = Rect2i(1, 3, ROOM_WIDTH - 2, ROOM_HEIGHT - 4)

@onready var _floor_root: Node2D = $FloorRoot
@onready var _entities: Node2D = $YSortEntities
@onready var _player: PlayerController = $YSortEntities/Player
@onready var _tile_targeter: TileTargeter = $TileTargeter

var _placement_controller: PlacementController = null
var _fixed_cells: Dictionary = {} # Vector2i -> true


func _ready() -> void:
	_build_room_tiles()
	_build_perimeter_walls()
	_build_fixed_furniture()
	_build_placement_controller()

	_player.global_position = GridConstants.cell_to_world_center(Vector2i(5, 6))
	_player.tool_action_triggered.connect(_on_player_tool_action)

	_tile_targeter.set_player(_player)
	_tile_targeter.set_placement_controller(_placement_controller)
	_tile_targeter.hovered_prompt_changed.connect(func(text: String) -> void: prompt_changed.emit(text))
	_tile_targeter.place_item_requested.connect(_on_place_item_requested)
	_tile_targeter.placed_interact_requested.connect(_on_placed_interact_requested)
	_tile_targeter.eat_food_requested.connect(_on_eat_food_requested)


func _build_room_tiles() -> void:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	var src: TileSetAtlasSource = TileSetAtlasSource.new()
	src.texture = WOODEN_HOUSE_TEX
	src.texture_region_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	var coords: Array[Vector2i] = [
		Vector2i(1, 0), # Window on wooden wall
		Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), # Top border & wooden back wall
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), # Side borders & warm cream wood floor
		Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), # Bottom wood trim & corners
	]
	for coord in coords:
		src.create_tile(coord)
	ts.add_source(src, 0)

	var room_layer: TileMapLayer = TileMapLayer.new()
	room_layer.name = "CottageTileLayer"
	room_layer.tile_set = ts
	room_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_floor_root.add_child(room_layer)

	for y in range(ROOM_HEIGHT):
		for x in range(ROOM_WIDTH):
			var atlas: Vector2i = Vector2i(1, 2) # Uniform warm Sprout Lands cream wood floorboards
			if y == 0:
				if x == 0:
					atlas = Vector2i(0, 1)
				elif x == ROOM_WIDTH - 1:
					atlas = Vector2i(2, 1)
				else:
					atlas = Vector2i(1, 1)
			elif y == 1:
				if x == 0:
					atlas = Vector2i(0, 2)
				elif x == ROOM_WIDTH - 1:
					atlas = Vector2i(2, 2)
				elif x == 3 or x == 8:
					atlas = Vector2i(1, 0) # Official Sprout Lands wall window
				else:
					atlas = Vector2i(1, 1)
			elif y == ROOM_HEIGHT - 1:
				if x == 0:
					atlas = Vector2i(0, 3)
				elif x == ROOM_WIDTH - 1:
					atlas = Vector2i(2, 3)
				else:
					atlas = Vector2i(1, 3)
			elif x == 0:
				atlas = Vector2i(0, 2)
			elif x == ROOM_WIDTH - 1:
				atlas = Vector2i(2, 2)
			room_layer.set_cell(Vector2i(x, y), 0, atlas)

	# Cozy Sprout Lands wall art & clock (basic_furniture.png)
	_add_wall_decor(Rect2(16, 0, 16, 16), GridConstants.cell_to_world_center(Vector2i(1, 1)) + Vector2(2, -1)) # Sunny painting
	_add_wall_decor(Rect2(32, 0, 16, 16), GridConstants.cell_to_world_center(Vector2i(6, 1)) + Vector2(0, -1)) # Starry painting
	_add_wall_decor(Rect2(112, 48, 16, 16), GridConstants.cell_to_world_center(Vector2i(10, 1)) + Vector2(-2, -1)) # Wall clock

	# Cozy Sprout Lands woven exit rug (32x16 rose rug from basic_furniture.png)
	var mat: Sprite2D = Sprite2D.new()
	mat.name = "ExitRug"
	mat.texture = BASIC_FURNITURE_TEX
	mat.region_enabled = true
	mat.region_rect = Rect2(80, 80, 32, 16)
	mat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mat.position = Vector2(float(6 * GridConstants.TILE_SIZE), float((ROOM_HEIGHT - 2) * GridConstants.TILE_SIZE) + 10.0)
	_floor_root.add_child(mat)


func _add_wall_decor(region: Rect2, pos: Vector2) -> void:
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = BASIC_FURNITURE_TEX
	spr.region_enabled = true
	spr.region_rect = region
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	_floor_root.add_child(spr)


func _build_perimeter_walls() -> void:
	var walls: StaticBody2D = StaticBody2D.new()
	walls.name = "RoomWalls"
	add_child(walls)
	var w: float = float(ROOM_WIDTH * GridConstants.TILE_SIZE)
	var h: float = float(ROOM_HEIGHT * GridConstants.TILE_SIZE)
	var cam: Camera2D = _player.get_node_or_null("Camera2D") as Camera2D
	if cam != null:
		cam.limit_left = -128
		cam.limit_top = -64
		cam.limit_right = int(w) + 128
		cam.limit_bottom = int(h) + 64
	_add_wall(walls, Vector2(w * 0.5, 28.0), Vector2(w + 16.0, 16.0))
	_add_wall(walls, Vector2(w * 0.5, h - 4.0), Vector2(w + 16.0, 16.0))
	_add_wall(walls, Vector2(8.0, h * 0.5), Vector2(16.0, h + 16.0))
	_add_wall(walls, Vector2(w - 8.0, h * 0.5), Vector2(16.0, h + 16.0))


func _add_wall(parent: StaticBody2D, pos: Vector2, sz: Vector2) -> void:
	var col: CollisionShape2D = CollisionShape2D.new()
	var shp: RectangleShape2D = RectangleShape2D.new()
	shp.size = sz
	col.shape = shp
	col.position = pos
	parent.add_child(col)


func _build_fixed_furniture() -> void:
	# 1. Official Sprout Lands Cozy Rose Bed (exact bounds Rect2(32, 25, 16, 23))
	_make_sprite_prop(
		"CottageBed",
		&"cottage_bed",
		Vector2i(1, 2),
		Vector2i(2, 2),
		"[Chuột phải] Ngủ trên giường (sang ngày mới)",
		BASIC_FURNITURE_TEX,
		Rect2(32, 25, 16, 23),
		Vector2(4.0, 2.0),
		Vector2(14.0, 18.0)
	)
	# Bedside lamp & indoor potted flower
	_add_cosmetic_prop(Vector2i(2, 2), Rect2(80, 16, 16, 16), Vector2(4.0, -2.0))
	_add_cosmetic_prop(Vector2i(10, 2), Rect2(48, 0, 16, 16), Vector2(-2.0, -2.0))

	# 2. Sprout Lands Cottage Kitchen counter & stove (32x24)
	_make_sprite_prop(
		"CottageKitchen",
		&"cottage_kitchen",
		Vector2i(5, 2),
		Vector2i(3, 2),
		"[Chuột phải] Mở Bếp Nhà Trên Mây (Nấu ăn & Đặc sản)",
		KITCHEN_TEX,
		Rect2(),
		Vector2(8.0, -2.0),
		Vector2(28.0, 14.0)
	)

	# 3. Official Sprout Lands Wooden Wardrobe / Dresser (16x16 from basic_furniture.png)
	_make_sprite_prop(
		"CottageWardrobe",
		&"cottage_wardrobe",
		Vector2i(9, 2),
		Vector2i(2, 2),
		"[Chuột phải] Mở Tủ Trang Phục (Đổi bộ quần áo)",
		BASIC_FURNITURE_TEX,
		Rect2(48, 32, 16, 16),
		Vector2(0.0, -2.0),
		Vector2(14.0, 12.0)
	)

	# 4. Exit Door Mat (bottom-center) -> Return to Home Island yard
	var exit_prop: InteractableProp = InteractableProp.new()
	exit_prop.name = "CottageExitDoor"
	exit_prop.prop_id = &"cottage_exit"
	exit_prop.prompt_text = "[Chuột phải] Ra sân Đảo Nhà"
	exit_prop.footprint_size = Vector2i(2, 1)
	exit_prop.position = Vector2(float(6 * GridConstants.TILE_SIZE), float((ROOM_HEIGHT - 2) * GridConstants.TILE_SIZE) + 10.0)
	exit_prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(exit_prop)
	_fixed_cells[Vector2i(5, ROOM_HEIGHT - 2)] = true
	_fixed_cells[Vector2i(6, ROOM_HEIGHT - 2)] = true


func _add_cosmetic_prop(cell: Vector2i, region: Rect2, off: Vector2) -> void:
	var n: Node2D = Node2D.new()
	n.position = GridConstants.cell_to_world_center(cell)
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = BASIC_FURNITURE_TEX
	spr.region_enabled = true
	spr.region_rect = region
	spr.offset = off
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.add_child(spr)
	_entities.add_child(n)
	_fixed_cells[cell] = true


func _make_sprite_prop(
	node_name: String,
	pid: StringName,
	cell: Vector2i,
	fp: Vector2i,
	prompt: String,
	tex: Texture2D,
	region: Rect2,
	spr_offset: Vector2,
	col_size: Vector2
) -> void:
	var prop: InteractableProp = InteractableProp.new()
	prop.name = node_name
	prop.prop_id = pid
	prop.prompt_text = prompt
	prop.footprint_size = fp
	prop.position = GridConstants.cell_to_world_center(cell)

	var spr: Sprite2D = Sprite2D.new()
	spr.texture = tex
	if region.size != Vector2.ZERO:
		spr.region_enabled = true
		spr.region_rect = region
	spr.offset = spr_offset
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prop.add_child(spr)

	var sb: StaticBody2D = StaticBody2D.new()
	var cs: CollisionShape2D = CollisionShape2D.new()
	var shp: RectangleShape2D = RectangleShape2D.new()
	shp.size = col_size
	cs.shape = shp
	cs.position = Vector2(spr_offset.x, 0.0)
	sb.add_child(cs)
	prop.add_child(sb)

	prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(prop)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			_fixed_cells[cell + Vector2i(dx, dy)] = true


func _build_placement_controller() -> void:
	_placement_controller = PlacementController.new()
	_placement_controller.name = "PlacementController"
	add_child(_placement_controller)
	var cottage_inst: IslandInstance = IslandManager.get_or_create_cottage_instance()
	_placement_controller.setup(_entities, _floor_root, BUILDABLE_AREA, cottage_inst, _is_cell_blocked)


func _is_cell_blocked(cell: Vector2i) -> bool:
	return _fixed_cells.has(cell)


func _on_prop_interacted(prop_id: StringName, message: String) -> void:
	match prop_id:
		&"cottage_bed":
			sleep_requested.emit()
		&"cottage_kitchen":
			crafting_requested.emit(RecipeData.StationType.KITCHEN)
		&"cottage_wardrobe":
			wardrobe_requested.emit()
		&"cottage_exit":
			exit_cottage_requested.emit()
		_:
			var empty_ids: Array[StringName] = []
			feedback_emitted.emit(message, empty_ids)


func _on_player_tool_action(tool_id: StringName, target_cell: Vector2i) -> void:
	if _placement_controller != null and _placement_controller.has_placed_at(target_cell):
		if tool_id == &"tool_axe" or tool_id == &"tool_pickaxe":
			var rem: Dictionary = _placement_controller.try_remove(target_cell)
			var ids: Array[StringName] = []
			var rid: StringName = StringName(rem.get("item_id", &""))
			if rid != &"":
				ids.append(rid)
			AudioManager.play_sfx(&"pickup" if bool(rem.get("ok", false)) else &"error")
			feedback_emitted.emit(String(rem.get("message", "")), ids)


func _on_place_item_requested(item_id: StringName, slot_index: int, target_cell: Vector2i) -> void:
	if _placement_controller == null:
		return
	var res: Dictionary = _placement_controller.try_place(target_cell, item_id, slot_index, _player.get_feet_cell())
	var ids: Array[StringName] = [item_id] if bool(res.get("ok", false)) else []
	AudioManager.play_sfx(&"plant" if bool(res.get("ok", false)) else &"error")
	feedback_emitted.emit(String(res.get("message", "")), ids)


func _on_placed_interact_requested(target_cell: Vector2i) -> void:
	if _placement_controller == null or not _placement_controller.has_placed_at(target_cell):
		return
	if _placement_controller.is_placed_chest_at(target_cell):
		storage_requested.emit(_placement_controller.get_chest_id_at(target_cell))
		return
	var st: int = _placement_controller.get_placed_station_type(target_cell)
	if st >= 0:
		crafting_requested.emit(st as RecipeData.StationType)
		return
	var rem: Dictionary = _placement_controller.try_remove(target_cell)
	var ids: Array[StringName] = []
	var rid: StringName = StringName(rem.get("item_id", &""))
	if rid != &"":
		ids.append(rid)
	AudioManager.play_sfx(&"pickup" if bool(rem.get("ok", false)) else &"error")
	feedback_emitted.emit(String(rem.get("message", "")), ids)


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
