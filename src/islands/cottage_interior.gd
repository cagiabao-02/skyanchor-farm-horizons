class_name CottageInterior
extends Node2D
## Cozy interior of the Sky Cottage on Home Island (16x11 tiles):
## Bed (sleep), Cottage Kitchen (all Campfire + 2 specialty dishes),
## Wardrobe (4 player outfits/hats), Exit Door, and full PlacementController furniture support.

signal prompt_changed(prompt_text: String)
signal feedback_emitted(message: String, item_ids: Array[StringName])
signal sleep_requested()
signal crafting_requested(station: RecipeData.StationType)
signal wardrobe_requested()
signal storage_requested(chest_id: String)
signal exit_cottage_requested()

const ROOM_WIDTH: int = 16
const ROOM_HEIGHT: int = 11
const BUILDABLE_AREA: Rect2i = Rect2i(1, 3, ROOM_WIDTH - 2, ROOM_HEIGHT - 4)

@onready var _floor_root: Node2D = $FloorRoot
@onready var _entities: Node2D = $YSortEntities
@onready var _player: PlayerController = $YSortEntities/Player
@onready var _tile_targeter: TileTargeter = $TileTargeter

var _placement_controller: PlacementController = null
var _fixed_cells: Dictionary = {} # Vector2i -> true


func _ready() -> void:
	_build_room_visuals()
	_build_perimeter_walls()
	_build_fixed_furniture()
	_build_placement_controller()

	_player.global_position = GridConstants.cell_to_world_center(Vector2i(7, 8))
	_player.tool_action_triggered.connect(_on_player_tool_action)

	_tile_targeter.set_player(_player)
	_tile_targeter.set_placement_controller(_placement_controller)
	_tile_targeter.hovered_prompt_changed.connect(func(text: String) -> void: prompt_changed.emit(text))
	_tile_targeter.place_item_requested.connect(_on_place_item_requested)
	_tile_targeter.placed_interact_requested.connect(_on_placed_interact_requested)
	_tile_targeter.eat_food_requested.connect(_on_eat_food_requested)


func _build_room_visuals() -> void:
	var w: float = float(ROOM_WIDTH * GridConstants.TILE_SIZE)
	var h: float = float(ROOM_HEIGHT * GridConstants.TILE_SIZE)

	# Warm Sprout Lands wooden floorboards
	var floor_base: ColorRect = ColorRect.new()
	floor_base.position = Vector2(0.0, 32.0)
	floor_base.size = Vector2(w, h - 32.0)
	floor_base.color = Color(0.82, 0.67, 0.49, 1.0)
	floor_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_root.add_child(floor_base)

	for row in range(2, ROOM_HEIGHT):
		var stripe: ColorRect = ColorRect.new()
		stripe.position = Vector2(0.0, float(row * GridConstants.TILE_SIZE))
		stripe.size = Vector2(w, 1.0)
		stripe.color = Color(0.67, 0.47, 0.35, 0.45)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_floor_root.add_child(stripe)

	# Back wooden wall (top 2 tiles = 32px)
	var wall_bg: ColorRect = ColorRect.new()
	wall_bg.position = Vector2.ZERO
	wall_bg.size = Vector2(w, 32.0)
	wall_bg.color = Color(0.66, 0.48, 0.37, 1.0)
	wall_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_root.add_child(wall_bg)

	var trim: ColorRect = ColorRect.new()
	trim.position = Vector2(0.0, 30.0)
	trim.size = Vector2(w, 3.0)
	trim.color = Color(0.56, 0.38, 0.36, 1.0)
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_root.add_child(trim)

	# Two cozy sky windows on the back wall
	for wx in [74.0, 162.0]:
		var frame: ColorRect = ColorRect.new()
		frame.position = Vector2(wx, 6.0)
		frame.size = Vector2(24.0, 18.0)
		frame.color = Color(0.56, 0.38, 0.36, 1.0)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_floor_root.add_child(frame)
		var sky: ColorRect = ColorRect.new()
		sky.position = Vector2(wx + 2.0, 8.0)
		sky.size = Vector2(20.0, 14.0)
		sky.color = Color(0.60, 0.77, 0.87, 1.0)
		sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_floor_root.add_child(sky)
		var mullion_v: ColorRect = ColorRect.new()
		mullion_v.position = Vector2(wx + 11.0, 8.0)
		mullion_v.size = Vector2(2.0, 14.0)
		mullion_v.color = Color(0.86, 0.72, 0.54, 1.0)
		mullion_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_floor_root.add_child(mullion_v)

	# Warm exit welcome mat at bottom center
	var mat: ColorRect = ColorRect.new()
	mat.position = Vector2(float(7 * GridConstants.TILE_SIZE), float((ROOM_HEIGHT - 1) * GridConstants.TILE_SIZE) + 2.0)
	mat.size = Vector2(32.0, 12.0)
	mat.color = Color(0.74, 0.46, 0.49, 0.95)
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_root.add_child(mat)


func _build_perimeter_walls() -> void:
	var walls: StaticBody2D = StaticBody2D.new()
	walls.name = "RoomWalls"
	add_child(walls)
	var w: float = float(ROOM_WIDTH * GridConstants.TILE_SIZE)
	var h: float = float(ROOM_HEIGHT * GridConstants.TILE_SIZE)
	var cam: Camera2D = _player.get_node_or_null("Camera2D") as Camera2D
	if cam != null:
		cam.limit_left = -96
		cam.limit_top = -54
		cam.limit_right = int(w) + 96
		cam.limit_bottom = int(h) + 54
	_add_wall(walls, Vector2(w * 0.5, 24.0), Vector2(w + 16.0, 16.0))
	_add_wall(walls, Vector2(w * 0.5, h + 6.0), Vector2(w + 16.0, 16.0))
	_add_wall(walls, Vector2(-6.0, h * 0.5), Vector2(16.0, h + 16.0))
	_add_wall(walls, Vector2(w + 6.0, h * 0.5), Vector2(16.0, h + 16.0))


func _add_wall(parent: StaticBody2D, pos: Vector2, sz: Vector2) -> void:
	var col: CollisionShape2D = CollisionShape2D.new()
	var shp: RectangleShape2D = RectangleShape2D.new()
	shp.size = sz
	col.shape = shp
	col.position = pos
	parent.add_child(col)


func _build_fixed_furniture() -> void:
	# 1. Cozy Bed (top-left) -> Sleep to next day
	_make_fixed_prop(
		"CottageBed",
		&"cottage_bed",
		Vector2i(2, 2),
		Vector2i(2, 2),
		"[Chuột phải] Ngủ trên giường (sang ngày mới)",
		Color(0.84, 0.52, 0.56, 1.0),
		Color(0.95, 0.90, 0.76, 1.0),
		"Giường"
	)

	# 2. Cottage Kitchen (top-center) -> Full Campfire + Kitchen specialty dishes
	_make_fixed_prop(
		"CottageKitchen",
		&"cottage_kitchen",
		Vector2i(7, 2),
		Vector2i(2, 2),
		"[Chuột phải] Mở Bếp Nhà Trên Mây (Nấu ăn & Đặc sản)",
		Color(0.62, 0.66, 0.60, 1.0),
		Color(0.92, 0.78, 0.52, 1.0),
		"Bếp"
	)

	# 3. Wardrobe (top-right) -> Change player outfit / hat
	_make_fixed_prop(
		"CottageWardrobe",
		&"cottage_wardrobe",
		Vector2i(13, 2),
		Vector2i(2, 2),
		"[Chuột phải] Mở Tủ Đồ (Đổi trang phục & mũ)",
		Color(0.68, 0.48, 0.36, 1.0),
		Color(0.86, 0.72, 0.54, 1.0),
		"Tủ Đồ"
	)

	# 4. Exit Door (bottom-center) -> Return to Home Island yard
	var exit_prop: InteractableProp = InteractableProp.new()
	exit_prop.name = "CottageExitDoor"
	exit_prop.prop_id = &"cottage_exit"
	exit_prop.prompt_text = "[Chuột phải] Ra sân Đảo Nhà"
	exit_prop.footprint_size = Vector2i(2, 1)
	exit_prop.position = Vector2(float(8 * GridConstants.TILE_SIZE), float((ROOM_HEIGHT - 1) * GridConstants.TILE_SIZE) + 8.0)
	exit_prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(exit_prop)
	_fixed_cells[Vector2i(7, ROOM_HEIGHT - 1)] = true
	_fixed_cells[Vector2i(8, ROOM_HEIGHT - 1)] = true
	_fixed_cells[Vector2i(7, ROOM_HEIGHT - 2)] = true


func _make_fixed_prop(
	node_name: String,
	pid: StringName,
	cell: Vector2i,
	fp: Vector2i,
	prompt: String,
	body_col: Color,
	top_col: Color,
	tag: String
) -> void:
	var prop: InteractableProp = InteractableProp.new()
	prop.name = node_name
	prop.prop_id = pid
	prop.prompt_text = prompt
	prop.footprint_size = fp
	prop.position = GridConstants.cell_to_world_center(cell)

	var outline: ColorRect = ColorRect.new()
	outline.position = Vector2(-13.0, -13.0)
	outline.size = Vector2(26.0, 22.0)
	outline.color = Color(0.56, 0.38, 0.36, 1.0)
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prop.add_child(outline)

	var body: ColorRect = ColorRect.new()
	body.position = Vector2(-12.0, -12.0)
	body.size = Vector2(24.0, 20.0)
	body.color = body_col
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prop.add_child(body)

	var top: ColorRect = ColorRect.new()
	top.position = Vector2(-11.0, -11.0)
	top.size = Vector2(22.0, 7.0)
	top.color = top_col
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prop.add_child(top)

	var lbl: Label = Label.new()
	lbl.text = tag
	lbl.position = Vector2(-16.0, -22.0)
	lbl.size = Vector2(32.0, 10.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 7)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.76, 1.0))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prop.add_child(lbl)

	var sb: StaticBody2D = StaticBody2D.new()
	var cs: CollisionShape2D = CollisionShape2D.new()
	var shp: RectangleShape2D = RectangleShape2D.new()
	shp.size = Vector2(24.0, 14.0)
	cs.shape = shp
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


func _on_eat_food_requested(slot_index: int) -> void:
	var res: Dictionary = InventoryManager.try_eat_from_slot(slot_index)
	var ids: Array[StringName] = []
	var eid: StringName = StringName(res.get("item_id", &""))
	if eid != &"":
		ids.append(eid)
	AudioManager.play_sfx(&"pickup" if bool(res.get("ok", false)) else &"error")
	feedback_emitted.emit(String(res.get("message", "")), ids)
