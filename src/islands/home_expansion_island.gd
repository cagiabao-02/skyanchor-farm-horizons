class_name HomeExpansionIsland
extends Node2D
## Dedicated 20x12 expansion island scene for Home Island bridges:
## - "home_west_workshop": spacious 20x12 workshop & decor yard (east bridge back to Home).
## - "home_south_garden": spacious 20x12 farm meadow (16x8 = 128 plots, north bridge back to Home).

signal prompt_changed(prompt_text: String)
signal feedback_emitted(message: String, item_ids: Array[StringName])
signal storage_requested()
signal bridge_travel_requested(target_instance_id: String, dest_name: String)

const ISLAND_WIDTH: int = 20
const ISLAND_HEIGHT: int = 12
const GARDEN_FARM_RECT: Rect2i = Rect2i(2, 2, 16, 8)
const HILLS_TEXTURE: Texture2D = preload("res://assets/tilesets/hills.png")
const BRIDGE_TEXTURE: Texture2D = preload("res://assets/tilesets/wood_bridge.png")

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

	_player.global_position = Vector2(160.0, 32.0) if _is_garden_mode() else Vector2(292.0, 96.0)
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

	if _is_garden_mode():
		spr.region_rect = Rect2(0, 0, 16, 48)
		spr.position = Vector2(160.0, -8.0)
		prop.position = Vector2(160.0, 12.0)
	else:
		spr.region_rect = Rect2(32, 0, 48, 16)
		spr.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 18.0, 96.0)
		prop.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) - 4.0, 96.0)

	add_child(spr)
	move_child(spr, _ground_layer.get_index() + 1)
	prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(prop)


func _build_farm_controller() -> void:
	_farm_controller = FarmLayerController.new()
	_farm_controller.name = "FarmLayerController"
	add_child(_farm_controller)
	_farm_controller.setup(_soil_layer, _entities, GARDEN_FARM_RECT)
	var inst: IslandInstance = IslandManager.get_or_create_expansion_instance(expansion_instance_id)
	if inst != null and not inst.farm_plots.is_empty():
		_farm_controller.import_plots_dict(inst.farm_plots)


func _build_placement_controller() -> void:
	_placement_controller = PlacementController.new()
	_placement_controller.name = "PlacementController"
	add_child(_placement_controller)
	var inst: IslandInstance = IslandManager.get_or_create_expansion_instance(expansion_instance_id)
	var area: Rect2i = Rect2i(1, 1, ISLAND_WIDTH - 2, ISLAND_HEIGHT - 2)
	_placement_controller.setup(_entities, self, area, inst, _is_cell_blocked_for_placement)


func _is_cell_blocked_for_placement(cell: Vector2i) -> bool:
	if _farm_controller != null:
		var plot: FarmPlotData = _farm_controller.get_plot(cell)
		if plot != null and plot.tilled:
			return true
	for node in get_tree().get_nodes_in_group("interactable"):
		var prop: InteractableProp = node as InteractableProp
		if prop != null and prop.covers_cell(cell):
			return true
	return false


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
			_emit_feedback(String(res["message"]))
			return
		if tool_id == &"tool_watering_can":
			var res: Dictionary = _farm_controller.try_water(target_cell)
			if res["ok"]:
				_spawn_fx(target_cell, fx_color)
			_emit_feedback(String(res["message"]))
			return

	_spawn_fx(target_cell, TOOL_COLORS.get(tool_id, Color.WHITE))


func _on_seed_plant_requested(seed_item_id: StringName, slot_index: int, target_cell: Vector2i) -> void:
	if _farm_controller == null:
		_emit_feedback("Khu Xưởng Tây không có đất trồng — hãy sang Khu Vườn Mở Rộng!")
		return
	var res: Dictionary = _farm_controller.try_plant(target_cell, seed_item_id, slot_index)
	if res["ok"]:
		_spawn_fx(target_cell, Color(0.62, 0.90, 0.48))
	_emit_feedback(String(res["message"]))


func _on_crop_harvest_requested(target_cell: Vector2i) -> void:
	if _farm_controller == null:
		return
	var res: Dictionary = _farm_controller.try_harvest(target_cell)
	if res["ok"]:
		_spawn_fx(target_cell, Color(1.0, 0.88, 0.42))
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
