class_name HomeIsland
extends Node2D
## Home Island scene: floating sky island TileMapLayer, perimeter collision,
## farmable meadow (FarmLayerController), cottage (sleep), balloon dock pier, and signpost.

signal prompt_changed(prompt_text: String)
signal feedback_emitted(message: String, item_ids: Array[StringName])
signal sleep_requested()
signal dock_map_requested()
signal storage_requested(chest_id: String)
signal shop_requested()
signal crafting_requested(station: RecipeData.StationType)
signal merchant_requested()
signal helper_interact_requested()
signal fishing_requested()
signal bridge_repair_requested(bridge_key: StringName, spec: Dictionary)
signal bridge_travel_requested(target_instance_id: String, dest_name: String)
signal skyheart_requested()
signal enter_cottage_requested()
signal cavern_entrance_requested()
signal visitor_interact_requested(npc_id: StringName)
signal scout_fleet_requested()
signal satellite_graft_requested()
signal night_market_requested()

const ISLAND_WIDTH: int = 28
const ISLAND_HEIGHT: int = 18
const FARMABLE_AREA: Rect2i = Rect2i(1, 1, ISLAND_WIDTH - 2, ISLAND_HEIGHT - 2)

const FLAG_WORKSHOP_BRIDGE: StringName = &"home_workshop_bridge"
const FLAG_GARDEN_BRIDGE: StringName = &"home_garden_bridge"

const BRIDGE_SPECS: Dictionary = {
	&"west_workshop": {
		"flag": FLAG_WORKSHOP_BRIDGE,
		"name": "Cầu Đảo Phía Tây",
		"dest_name": "Đảo Phía Tây",
		"target_instance_id": "home_west_workshop",
		"min_balloon_tier": 2,
		"ingredients": { &"material_wood": 35, &"material_stone": 25, &"bar_iron": 3 },
		"coins": 250,
		"world_pos": Vector2(-18.0, 144.0),
	},
	&"south_garden": {
		"flag": FLAG_GARDEN_BRIDGE,
		"name": "Cầu Đảo Phía Nam",
		"dest_name": "Đảo Phía Nam",
		"target_instance_id": "home_south_garden",
		"min_balloon_tier": 2,
		"ingredients": { &"material_wood": 135, &"material_stone": 90, &"bar_iron": 15 },
		"coins": 1050,
		"world_pos": Vector2(224.0, 288.0),
	},
}

const HILLS_TEXTURE: Texture2D = preload("res://assets/tilesets/hills.png")
const BRIDGE_TEXTURE: Texture2D = preload("res://assets/tilesets/wood_bridge.png")
const HOUSE_TEXTURE: Texture2D = preload("res://assets/sprites/buildings/small_house.png")
const SIGN_TEXTURE: Texture2D = preload("res://assets/sprites/buildings/wooden_sign.png")
const CHEST_TEXTURE: Texture2D = preload("res://assets/sprites/resources/chests/chest_oak.png")
const SHOP_HUT_TEXTURE: Texture2D = preload("res://assets/sprites/buildings/small_huts.png")
const WORKBENCH_TEXTURE: Texture2D = preload("res://assets/sprites/buildings/station_workbench.png")
const FURNACE_TEXTURE: Texture2D = preload("res://assets/sprites/buildings/station_furnace.png")
const UPGRADE_BENCH_TEXTURE: Texture2D = preload("res://assets/sprites/buildings/station_upgrade_bench.png")
const BALLOON_TEXTURE: Texture2D = preload("res://assets/sprites/balloon/hot_air_balloon.png")
const SCOUT_BALLOON_TEX: Texture2D = preload("res://assets/sprites/balloon/scout_balloon_mini.png")
const SCOUT_DOCK_POST_TEX: Texture2D = preload("res://assets/sprites/props/scout_dock_post.png")
const SCOUT_DOCK_CELL: Vector2i = Vector2i(23, 4)
const SAT_ANCHOR_POST_TEX: Texture2D = preload("res://assets/sprites/props/satellite_anchor_post.png")
const SAT_HOT_SPRING_TEX: Texture2D = preload("res://assets/sprites/props/satellite_hot_spring.png")
const SAT_PERMAFROST_TEX: Texture2D = preload("res://assets/sprites/props/satellite_permafrost.png")
const SAT_SAKURA_TEX: Texture2D = preload("res://assets/sprites/props/satellite_sakura.png")
const SAT_ANCHOR_CELL: Vector2i = Vector2i(16, 1)
const NIGHT_SHIP_TEX: Texture2D = preload("res://assets/sprites/balloon/night_market_ship.png")
const NIGHT_POST_TEX: Texture2D = preload("res://assets/sprites/props/night_market_post.png")
const NIGHT_MARKET_CELL: Vector2i = Vector2i(24, 13)
const MERCHANT_TEXTURE: Texture2D = preload("res://assets/sprites/npc/sky_merchant.png")
const LUMI_TEXTURE: Texture2D = preload("res://assets/sprites/npc/sky_painter_lumi.png")
const BRAM_TEXTURE: Texture2D = preload("res://assets/sprites/npc/sky_blacksmith_bram.png")
const PROPS_TEXTURE: Texture2D = preload("res://assets/sprites/resources/grass_biome_props.png")
const ROCK_STONE_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/rock_stone_1.png")
const LARGE_STONE_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/large_rock_stone.png")
const ORE_IRON_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_iron.png")
const ORE_COAL_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_coal.png")
const STARDUST_TEX: Texture2D = preload("res://assets/sprites/items/rare_stardust.png")
const SKYHEART_CORE_TEX: Texture2D = preload("res://assets/sprites/props/skyheart_core.png")
const CAVERN_ENTRANCE_TEX: Texture2D = preload("res://assets/sprites/buildings/cavern_entrance.png")
const SKYHEART_CORE_CELL: Vector2i = Vector2i(18, 4)
const CAVERN_ENTRANCE_CELL: Vector2i = Vector2i(23, 3)
const STARDUST_CELLS: Array[Vector2i] = [
	Vector2i(5, 13),
	Vector2i(13, 14),
	Vector2i(20, 12),
	Vector2i(10, 6),
]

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
var _placement_controller: PlacementController = null
var _balloon_sprite: Sprite2D = null
var _balloon_base_y: float = 0.0
var _balloon_time: float = 0.0
var _merchant_prop: InteractableProp = null
var _merchant_sprite: Sprite2D = null
var _lumi_prop: InteractableProp = null
var _lumi_sprite: Sprite2D = null
var _bram_prop: InteractableProp = null
var _bram_sprite: Sprite2D = null
var _helper_npc: WateringHelperNPC = null
var _skyheart_prop: InteractableProp = null
var _skyheart_sprite: Sprite2D = null
var _scout_dock_prop: InteractableProp = null
var _scout_balloon_sprites: Array[Sprite2D] = []
var _sat_anchor_prop: InteractableProp = null
var _sat_island_nodes: Dictionary = {} # StringName -> Node2D
var _night_market_post: InteractableProp = null
var _night_market_ship: Sprite2D = null
var _animal_nodes: Dictionary = {} # uid -> FarmAnimal
var _sky_creature_nodes: Dictionary = {} # uid -> SkyCreatureCompanion
var _nodes_by_cell: Dictionary = {} # Vector2i -> ResourceNode
var _bridge_visuals: Dictionary = {} # StringName -> Sprite2D
var _bridge_blockers: Dictionary = {} # StringName -> StaticBody2D
var _bridge_props: Dictionary = {} # StringName -> InteractableProp
var _stardust_props: Array[InteractableProp] = []
var _sakura_butterflies_root: Node2D = null
var _sakura_butterflies: Array[Dictionary] = []


func _ready() -> void:
	_build_sky_clouds()
	_build_island_tiles()
	_build_perimeter_walls()
	_build_farm_controller()
	_build_props_and_interactables()
	_build_placement_controller()
	_build_expansion_bridges()
	_build_sakura_butterflies()
	_sync_sky_creatures()
	_refresh_meteor_stardust()
	if not IslandManager.conduit_links_changed.is_connected(_refresh_sakura_butterflies_visibility):
		IslandManager.conduit_links_changed.connect(_refresh_sakura_butterflies_visibility)
	if not IslandManager.sky_creatures_changed.is_connected(_sync_sky_creatures):
		IslandManager.sky_creatures_changed.connect(_sync_sky_creatures)
	if not TimeManager.hour_changed.is_connected(_on_hour_changed_for_events):
		TimeManager.hour_changed.connect(_on_hour_changed_for_events)

	_player.global_position = _arrival_point.global_position
	_player.tool_action_triggered.connect(_on_player_tool_action)

	_tile_targeter.set_player(_player)
	_tile_targeter.set_farm_controller(_farm_controller)
	_tile_targeter.set_placement_controller(_placement_controller)
	_tile_targeter.hovered_prompt_changed.connect(func(text: String) -> void: prompt_changed.emit(text))
	_tile_targeter.seed_plant_requested.connect(_on_seed_plant_requested)
	_tile_targeter.crop_harvest_requested.connect(_on_crop_harvest_requested)
	_tile_targeter.place_item_requested.connect(_on_place_item_requested)
	_tile_targeter.placed_interact_requested.connect(_on_placed_interact_requested)
	_tile_targeter.sky_anchor_use_requested.connect(_on_sky_anchor_use_requested)
	_tile_targeter.eat_food_requested.connect(_on_eat_food_requested)
	_tile_targeter.fishing_requested.connect(_on_fishing_requested)
	_player.fishing_bite_ready.connect(func() -> void: fishing_requested.emit())
	_player.fishing_status_message.connect(func(msg: String) -> void: _emit_feedback(msg))


func move_player_to_arrival() -> void:
	_player.global_position = _arrival_point.global_position


func move_player_to_entry(entry_id: StringName) -> void:
	if _player == null:
		return
	var w: float = float(ISLAND_WIDTH * GridConstants.TILE_SIZE)
	var h: float = float(ISLAND_HEIGHT * GridConstants.TILE_SIZE)
	match entry_id:
		&"balloon_dock":
			_player.global_position = Vector2(w - 12.0, h * 0.5)
		&"west_bridge":
			_player.global_position = Vector2(20.0, h * 0.5)
		&"south_bridge":
			_player.global_position = Vector2(w * 0.5, h - 24.0)
		&"cottage_door":
			_player.global_position = GridConstants.cell_to_world_center(Vector2i(4, 5))
		&"cavern_entrance":
			_player.global_position = GridConstants.cell_to_world_center(Vector2i(23, 5))
		_:
			move_player_to_arrival()


func _process(delta: float) -> void:
	_balloon_time += delta
	if _balloon_sprite != null:
		_balloon_sprite.position.y = _balloon_base_y + sin(_balloon_time * 2.2) * 2.5
		_balloon_sprite.frame = int(_balloon_time * 4.0) % 2
	if _merchant_sprite != null and _merchant_prop != null and _merchant_prop.visible:
		_merchant_sprite.frame = int(_balloon_time * 2.0) % 2
	if _lumi_sprite != null and _lumi_prop != null and _lumi_prop.visible:
		_lumi_sprite.frame = int(_balloon_time * 2.0) % 2
	if _bram_sprite != null and _bram_prop != null and _bram_prop.visible:
		_bram_sprite.frame = int(_balloon_time * 2.0) % 2
	for si in range(_scout_balloon_sprites.size()):
		var sb_spr: Sprite2D = _scout_balloon_sprites[si]
		if sb_spr != null and sb_spr.visible:
			var is_ready: bool = IslandManager.is_scout_slot_ready(si)
			var bob_amp: float = 3.2 if is_ready else 1.8
			sb_spr.position.y = -24.0 + sin(_balloon_time * (3.6 if is_ready else 2.2) + float(si) * 1.4) * bob_amp
			sb_spr.frame = int(_balloon_time * 4.0 + float(si)) % 2
	var sat_i: int = 0
	for sk in _sat_island_nodes.keys():
		var snode: Node2D = _sat_island_nodes[sk] as Node2D
		if snode != null and snode.visible:
			snode.position.y = -26.0 + sin(_balloon_time * 1.6 + float(sat_i) * 1.8) * 2.4
		sat_i += 1
	if _night_market_ship != null and _night_market_ship.visible:
		var pier_y_nm: float = float(ISLAND_HEIGHT * GridConstants.TILE_SIZE) * 0.5
		_night_market_ship.position.y = (pier_y_nm + 52.0) + sin(_balloon_time * 1.9 + 0.8) * 3.5
		_night_market_ship.frame = int(_balloon_time * 3.0) % 2

	for i in range(_clouds_layer.get_child_count()):
		var cloud: Node2D = _clouds_layer.get_child(i) as Node2D
		if cloud != null:
			cloud.position.x += (4.0 + float(i % 3) * 2.5) * delta
			if cloud.position.x > 460.0:
				cloud.position.x = -120.0

	if _sakura_butterflies_root != null and _sakura_butterflies_root.visible:
		for bf in _sakura_butterflies:
			var node: Node2D = bf["node"] as Node2D
			if node == null or not is_instance_valid(node):
				continue
			var center: Vector2 = bf["center"] as Vector2
			var rad: Vector2 = bf["radius"] as Vector2
			var spd: float = float(bf["speed"])
			var ph: float = float(bf["phase"])
			node.position = center + Vector2(
				cos(_balloon_time * spd + ph) * rad.x,
				sin(_balloon_time * spd * 1.45 + ph) * rad.y
			)
			var flap: float = 0.55 + absf(sin(_balloon_time * 12.0 + ph)) * 0.55
			node.scale = Vector2(flap, 1.0)


func _build_sakura_butterflies() -> void:
	_sakura_butterflies_root = Node2D.new()
	_sakura_butterflies_root.name = "SakuraCloudButterflies"
	_sakura_butterflies_root.z_index = 14
	add_child(_sakura_butterflies_root)
	var specs: Array[Dictionary] = [
		{ "center": Vector2(118, 128), "radius": Vector2(28, 16), "speed": 0.9, "phase": 0.0 },
		{ "center": Vector2(196, 152), "radius": Vector2(34, 20), "speed": 0.75, "phase": 1.4 },
		{ "center": Vector2(276, 134), "radius": Vector2(30, 18), "speed": 1.05, "phase": 2.7 },
		{ "center": Vector2(154, 198), "radius": Vector2(26, 14), "speed": 0.85, "phase": 4.1 },
		{ "center": Vector2(248, 208), "radius": Vector2(32, 16), "speed": 0.95, "phase": 5.2 },
	]
	for s in specs:
		var holder: Node2D = Node2D.new()
		holder.position = s["center"] as Vector2
		var left_w: ColorRect = ColorRect.new()
		left_w.color = Color(0.98, 0.76, 0.84, 0.92)
		left_w.position = Vector2(-3, -1)
		left_w.size = Vector2(2, 2)
		left_w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(left_w)
		var right_w: ColorRect = ColorRect.new()
		right_w.color = Color(0.95, 0.68, 0.78, 0.92)
		right_w.position = Vector2(1, -1)
		right_w.size = Vector2(2, 2)
		right_w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(right_w)
		var core: ColorRect = ColorRect.new()
		core.color = Color(0.54, 0.29, 0.44, 0.95)
		core.position = Vector2(0, -1)
		core.size = Vector2(1, 2)
		core.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(core)
		_sakura_butterflies_root.add_child(holder)
		var entry: Dictionary = s.duplicate()
		entry["node"] = holder
		_sakura_butterflies.append(entry)
	_refresh_sakura_butterflies_visibility()


func _refresh_sakura_butterflies_visibility() -> void:
	if _sakura_butterflies_root != null and is_instance_valid(_sakura_butterflies_root):
		_sakura_butterflies_root.visible = IslandManager.has_active_synergy(&"sakura_sanctuary_island")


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

	_paint_island_rect(Rect2i(0, 0, ISLAND_WIDTH, ISLAND_HEIGHT), Rect2i())
	# Decorative neighboring expansion island edges so both ends of each bridge anchor symmetrically on the grass rim
	var west_preview: TileMapLayer = TileMapLayer.new()
	west_preview.name = "WestPreviewLayer"
	west_preview.tile_set = ground_ts
	west_preview.position = Vector2(-5.0, 0.0)
	add_child(west_preview)
	move_child(west_preview, _ground_layer.get_index() + 1)
	_paint_island_rect_on(west_preview, Rect2i(-8, 0, 6, ISLAND_HEIGHT), Rect2i())

	var south_preview: TileMapLayer = TileMapLayer.new()
	south_preview.name = "SouthPreviewLayer"
	south_preview.tile_set = ground_ts
	south_preview.position = Vector2(0.0, 8.0)
	add_child(south_preview)
	move_child(south_preview, _ground_layer.get_index() + 1)
	_paint_island_rect_on(south_preview, Rect2i(0, ISLAND_HEIGHT + 1, ISLAND_WIDTH, 6), Rect2i())


func _paint_island_rect(rect: Rect2i, skip_decor_rect: Rect2i) -> void:
	_paint_island_rect_on(_ground_layer, rect, skip_decor_rect)


func _paint_island_rect_on(target_layer: TileMapLayer, rect: Rect2i, skip_decor_rect: Rect2i) -> void:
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
			elif skip_decor_rect.size == Vector2i.ZERO or not skip_decor_rect.has_point(Vector2i(x, y)):
				var h: int = posmod(x * 31 + y * 17, 19)
				if h == 0:
					atlas = Vector2i(0, 5)
				elif h == 3:
					atlas = Vector2i(1, 5)
				elif h == 7:
					atlas = Vector2i(5, 5)
			target_layer.set_cell(Vector2i(x, y), 0, atlas)


func _build_farm_controller() -> void:
	_farm_controller = FarmLayerController.new()
	_farm_controller.name = "FarmLayerController"
	add_child(_farm_controller)
	_farm_controller.setup(_soil_layer, _entities, FARMABLE_AREA, _is_cell_blocked_for_tilling)

	var home_inst: IslandInstance = IslandManager.get_instance(IslandManager.HOME_INSTANCE_ID)
	if home_inst != null and not home_inst.farm_plots.is_empty():
		_farm_controller.import_plots_dict(home_inst.farm_plots)


func sync_farm_to_instance() -> void:
	if _farm_controller == null:
		return
	var home_inst: IslandInstance = IslandManager.get_instance(IslandManager.HOME_INSTANCE_ID)
	if home_inst != null:
		home_inst.farm_plots = _farm_controller.export_plots_dict()


func _build_placement_controller() -> void:
	_placement_controller = PlacementController.new()
	_placement_controller.name = "PlacementController"
	add_child(_placement_controller)
	var home_inst: IslandInstance = IslandManager.get_instance(IslandManager.HOME_INSTANCE_ID)
	if home_inst != null and not IslandManager.unlock_flags.has(&"starter_stations_seeded"):
		var starter_stations: Array[Dictionary] = [
			{ "item_id": "station_workbench", "x": 6, "y": 4 },
			{ "item_id": "station_furnace", "x": 7, "y": 4 },
			{ "item_id": "station_upgrade_bench", "x": 8, "y": 4 },
		]
		for st in starter_stations:
			home_inst.buildings.append(st)
		IslandManager.unlock_flags.append(&"starter_stations_seeded")
	var area: Rect2i = Rect2i(1, 1, ISLAND_WIDTH - 2, ISLAND_HEIGHT - 2)
	_placement_controller.setup(_entities, self, area, home_inst, _is_cell_blocked_for_placement)


func _has_resource_covering(cell: Vector2i) -> bool:
	if _nodes_by_cell.has(cell):
		return true
	for n_v in _nodes_by_cell.values():
		var rn: ResourceNode = n_v as ResourceNode
		if rn != null and is_instance_valid(rn) and rn.covers_cell(cell):
			return true
	return false


func _is_cell_blocked_for_tilling(cell: Vector2i) -> bool:
	if _has_resource_covering(cell):
		return true
	if _placement_controller != null and _placement_controller.has_placed_at(cell):
		return true
	for node in get_tree().get_nodes_in_group("interactable"):
		var prop: InteractableProp = node as InteractableProp
		if prop != null and prop.covers_cell(cell):
			# Bridges & balloon dock are edge triggers, not solid obstacles on grass
			if prop.prop_id in [&"broken_bridge_west", &"broken_bridge_south", &"balloon_dock"]:
				continue
			return true
	return false


func _is_cell_blocked_for_placement(cell: Vector2i) -> bool:
	if _has_resource_covering(cell):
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


func _build_perimeter_walls() -> void:
	var walls: StaticBody2D = StaticBody2D.new()
	walls.name = "IslandBorderWalls"
	add_child(walls)

	var w: float = float(ISLAND_WIDTH * GridConstants.TILE_SIZE)
	var h: float = float(ISLAND_HEIGHT * GridConstants.TILE_SIZE)
	var cam: Camera2D = _player.get_node_or_null("Camera2D") as Camera2D
	if cam != null:
		cam.limit_left = -76
		cam.limit_top = -56
		cam.limit_right = int(w) + 128
		cam.limit_bottom = int(h) + 72
	var thickness: float = 16.0

	# Main island perimeter walls (west & south stay solid; bridges are interacted with to travel)
	_add_wall_rect(walls, Vector2(w * 0.5, -thickness * 0.5 + 4.0), Vector2(w + 32.0, thickness))
	_add_wall_rect(walls, Vector2(w * 0.5, h + thickness * 0.5 - 12.0), Vector2(w + 32.0, thickness))
	_add_wall_rect(walls, Vector2(-thickness * 0.5 + 4.0, h * 0.5), Vector2(thickness, h + 32.0))
	# Main island east wall (gap centered on East Balloon Pier at pier_y)
	var pier_y: float = h * 0.5
	var top_wall_h: float = pier_y - 12.0
	var bot_wall_start: float = pier_y + 12.0
	var bot_wall_h: float = maxf(16.0, h - bot_wall_start + 16.0)
	_add_wall_rect(walls, Vector2(w + thickness * 0.5 - 4.0, top_wall_h * 0.5), Vector2(thickness, top_wall_h))
	_add_wall_rect(walls, Vector2(w + thickness * 0.5 - 4.0, bot_wall_start + bot_wall_h * 0.5), Vector2(thickness, bot_wall_h))
	# East Balloon Pier railings & end-cap
	_add_wall_rect(walls, Vector2(w + 48.0, pier_y), Vector2(thickness, 36.0))
	_add_wall_rect(walls, Vector2(w + 22.0, pier_y - 14.0), Vector2(48.0, 10.0))
	_add_wall_rect(walls, Vector2(w + 22.0, pier_y + 14.0), Vector2(48.0, 10.0))


func _add_wall_rect(parent: StaticBody2D, pos: Vector2, sz: Vector2) -> void:
	var col: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = sz
	col.shape = shape
	col.position = pos
	parent.add_child(col)


func _build_props_and_interactables() -> void:
	# 1. Cozy Wooden Cottage (Right-Click to enter interior: Bed, Kitchen, Wardrobe & Decor!)
	var house: InteractableProp = InteractableProp.new()
	house.name = "Farmhouse"
	house.prop_id = &"farmhouse"
	house.prompt_text = "[Chuột phải] Vào Ngôi Nhà (Ngủ, Bếp, Tủ đồ & Trang trí)"
	house.feedback_message = ""
	house.footprint_size = Vector2i(3, 2)
	house.position = GridConstants.cell_to_world_center(Vector2i(4, 3))

	var house_sprite: Sprite2D = Sprite2D.new()
	house_sprite.texture = HOUSE_TEXTURE
	house_sprite.region_enabled = true
	house_sprite.region_rect = Rect2(64, 128, 64, 64)
	house_sprite.offset = Vector2(0, -16)
	house.add_child(house_sprite)

	var house_col: CollisionShape2D = CollisionShape2D.new()
	var house_shape: RectangleShape2D = RectangleShape2D.new()
	house_shape.size = Vector2(44, 24)
	house_col.shape = house_shape
	house_col.position = Vector2(0, -2)
	house.add_child(house_col)
	house.interacted.connect(_on_prop_interacted)
	_entities.add_child(house)

	# 1b. Cozy Wooden Seed & Trade Shop Hut above the farm meadow
	var shop_hut: InteractableProp = InteractableProp.new()
	shop_hut.name = "SeedShop"
	shop_hut.prop_id = &"seed_shop"
	shop_hut.prompt_text = "[Chuột phải] Mở Cửa hàng (Mua hạt giống & Bán đồ)"
	shop_hut.footprint_size = Vector2i(3, 2)
	shop_hut.position = GridConstants.cell_to_world_center(Vector2i(13, 3))
	var shop_spr: Sprite2D = Sprite2D.new()
	shop_spr.texture = SHOP_HUT_TEXTURE
	shop_spr.region_enabled = true
	shop_spr.region_rect = Rect2(128, 0, 64, 64)
	shop_spr.offset = Vector2(0, -16)
	shop_hut.add_child(shop_spr)
	var shop_col: CollisionShape2D = CollisionShape2D.new()
	var shop_shp: RectangleShape2D = RectangleShape2D.new()
	shop_shp.size = Vector2(44, 24)
	shop_col.shape = shop_shp
	shop_col.position = Vector2(0, -2)
	shop_hut.add_child(shop_col)
	shop_hut.interacted.connect(_on_prop_interacted)
	_entities.add_child(shop_hut)

	# 2. East Balloon Dock Pier
	var pier_y: float = float(ISLAND_HEIGHT * GridConstants.TILE_SIZE) * 0.5
	var pier_sprite: Sprite2D = Sprite2D.new()
	pier_sprite.name = "BalloonPier"
	pier_sprite.texture = BRIDGE_TEXTURE
	pier_sprite.region_enabled = true
	pier_sprite.region_rect = Rect2(32, 0, 48, 16)
	pier_sprite.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 20.0, pier_y)
	pier_sprite.z_index = -1
	add_child(pier_sprite)

	var dock: InteractableProp = InteractableProp.new()
	dock.name = "BalloonDock"
	dock.prop_id = &"balloon_dock"
	dock.prompt_text = "[Chuột phải] Bến khinh khí cầu — Mở Bản đồ đảo"
	dock.feedback_message = ""
	dock.footprint_size = Vector2i(3, 2)
	dock.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 28.0, pier_y)
	dock.interacted.connect(_on_prop_interacted)
	_entities.add_child(dock)

	var balloon_interact: InteractableProp = InteractableProp.new()
	balloon_interact.name = "BalloonInteractable"
	balloon_interact.prop_id = &"balloon_dock"
	balloon_interact.prompt_text = "[Chuột phải] Lên Khinh khí cầu — Mở Bản đồ đảo"
	balloon_interact.footprint_size = Vector2i(3, 4)
	balloon_interact.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 60.0, pier_y - 8.0)
	balloon_interact.interacted.connect(_on_prop_interacted)
	_entities.add_child(balloon_interact)

	# Moored Hot Air Balloon floating gently off the east pier
	_balloon_sprite = Sprite2D.new()
	_balloon_sprite.name = "MooredBalloon"
	_balloon_sprite.texture = BALLOON_TEXTURE
	_balloon_sprite.hframes = 2
	_balloon_sprite.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 64.0, pier_y - 22.0)
	_balloon_base_y = _balloon_sprite.position.y
	_entities.add_child(_balloon_sprite)

	# 2b. Visiting Sky Merchant Pip (appears every 3 days near East Balloon Dock)
	_merchant_prop = InteractableProp.new()
	_merchant_prop.name = "SkyMerchantPip"
	_merchant_prop.prop_id = &"sky_merchant"
	_merchant_prop.prompt_text = "[Chuột phải] Nói chuyện với Thương nhân Khinh khí cầu Pip"
	_merchant_prop.footprint_size = Vector2i(1, 1)
	_merchant_prop.position = Vector2(float((ISLAND_WIDTH - 3) * GridConstants.TILE_SIZE) + 8.0, pier_y - 24.0)
	_merchant_prop.interacted.connect(_on_prop_interacted)
	_merchant_sprite = Sprite2D.new()
	_merchant_sprite.texture = MERCHANT_TEXTURE
	_merchant_sprite.hframes = 2
	_merchant_sprite.position = Vector2(0.0, -8.0)
	_merchant_prop.add_child(_merchant_sprite)
	var merchant_body: StaticBody2D = StaticBody2D.new()
	merchant_body.name = "MerchantBody"
	var merchant_col: CollisionShape2D = CollisionShape2D.new()
	merchant_col.name = "MerchantCollision"
	var merchant_shp: RectangleShape2D = RectangleShape2D.new()
	merchant_shp.size = Vector2(12.0, 8.0)
	merchant_col.shape = merchant_shp
	merchant_col.position = Vector2(0.0, 2.0)
	merchant_body.add_child(merchant_col)
	_merchant_prop.add_child(merchant_body)
	_entities.add_child(_merchant_prop)
	_refresh_merchant_presence()
	if not IslandManager.merchant_state_changed.is_connected(_refresh_merchant_presence):
		IslandManager.merchant_state_changed.connect(_refresh_merchant_presence)

	# 2b2. P19 Sky Port Visitors lined up horizontally with Tí Mây (23,7) & Pip (25,7) on row y=7
	_lumi_prop = _create_visitor_prop(
		"SkyPainterLumi",
		&"visitor_lumi",
		"[Chuột phải] Nói chuyện với Lumi — Họa Sĩ Mây",
		GridConstants.cell_to_world_center(Vector2i(21, 7)),
		LUMI_TEXTURE
	)
	_lumi_sprite = _lumi_prop.get_node_or_null("VisitorSprite") as Sprite2D
	_entities.add_child(_lumi_prop)

	_bram_prop = _create_visitor_prop(
		"SkyBlacksmithBram",
		&"visitor_bram",
		"[Chuột phải] Nói chuyện với Bram — Thợ Rèn Bầu Trời",
		GridConstants.cell_to_world_center(Vector2i(19, 7)),
		BRAM_TEXTURE
	)
	_bram_sprite = _bram_prop.get_node_or_null("VisitorSprite") as Sprite2D
	_entities.add_child(_bram_prop)
	_refresh_visitors_presence()
	if not IslandManager.visitor_state_changed.is_connected(_refresh_visitors_presence):
		IslandManager.visitor_state_changed.connect(_refresh_visitors_presence)
	_sync_home_animals()
	if not IslandManager.animals_changed.is_connected(_sync_home_animals):
		IslandManager.animals_changed.connect(_sync_home_animals)

	# 2c. Hired Watering Helper NPC ("Tí Mây", unlocks Summer Day 1 + Balloon Tier 2)
	_helper_npc = WateringHelperNPC.new()
	_helper_npc.setup_helper(_farm_controller)
	_helper_npc.interacted.connect(_on_prop_interacted)
	_helper_npc.plot_watered.connect(func(_cell: Vector2i) -> void:
		var inst: IslandInstance = IslandManager.get_instance(IslandManager.HOME_INSTANCE_ID)
		if inst != null and _farm_controller != null:
			inst.farm_plots = _farm_controller.export_plots_dict()
	)
	_entities.add_child(_helper_npc)
	if not IslandManager.watering_helper_changed.is_connected(_refresh_helper_presence):
		IslandManager.watering_helper_changed.connect(_refresh_helper_presence)
	if not TimeManager.weather_changed.is_connected(_on_weather_changed_for_helper):
		TimeManager.weather_changed.connect(_on_weather_changed_for_helper)
	if not TimeManager.day_started.is_connected(_on_day_started_for_helper):
		TimeManager.day_started.connect(_on_day_started_for_helper)

	# 2d. P14 Ancient Skyheart Core (Lõi Khinh Đảo) at open northern meadow (18, 4)
	_skyheart_prop = InteractableProp.new()
	_skyheart_prop.name = "SkyheartCore"
	_skyheart_prop.prop_id = &"skyheart_core"
	_skyheart_prop.footprint_size = Vector2i(2, 2)
	_skyheart_prop.position = GridConstants.cell_to_world_center(SKYHEART_CORE_CELL)
	_skyheart_sprite = Sprite2D.new()
	_skyheart_sprite.texture = SKYHEART_CORE_TEX
	_skyheart_sprite.hframes = 2
	_skyheart_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_skyheart_sprite.position = Vector2(0.0, -14.0)
	_skyheart_prop.add_child(_skyheart_sprite)
	var sh_body: StaticBody2D = StaticBody2D.new()
	var sh_col: CollisionShape2D = CollisionShape2D.new()
	var sh_rect: RectangleShape2D = RectangleShape2D.new()
	sh_rect.size = Vector2(20.0, 14.0)
	sh_col.shape = sh_rect
	sh_col.position = Vector2(0.0, 2.0)
	sh_body.add_child(sh_col)
	_skyheart_prop.add_child(sh_body)
	_skyheart_prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(_skyheart_prop)
	_refresh_skyheart_visual()
	if not IslandManager.skyheart_unlocked_changed.is_connected(_on_skyheart_unlocked_changed):
		IslandManager.skyheart_unlocked_changed.connect(_on_skyheart_unlocked_changed)
	if not IslandManager.altitude_changed.is_connected(_on_altitude_changed_for_home):
		IslandManager.altitude_changed.connect(_on_altitude_changed_for_home)

	# 2e. P20 Scout Balloon Fleet Dock at north-east meadow (23, 4)
	_scout_dock_prop = InteractableProp.new()
	_scout_dock_prop.name = "ScoutBalloonDock"
	_scout_dock_prop.prop_id = &"scout_fleet_dock"
	_scout_dock_prop.footprint_size = Vector2i(2, 2)
	_scout_dock_prop.position = GridConstants.cell_to_world_center(SCOUT_DOCK_CELL)
	var sd_spr: Sprite2D = Sprite2D.new()
	sd_spr.texture = SCOUT_DOCK_POST_TEX
	sd_spr.position = Vector2(0.0, -8.0)
	sd_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_scout_dock_prop.add_child(sd_spr)
	var sd_body: StaticBody2D = StaticBody2D.new()
	var sd_col: CollisionShape2D = CollisionShape2D.new()
	var sd_shp: RectangleShape2D = RectangleShape2D.new()
	sd_shp.size = Vector2(14.0, 10.0)
	sd_col.shape = sd_shp
	sd_col.position = Vector2(0.0, 2.0)
	sd_body.add_child(sd_col)
	_scout_dock_prop.add_child(sd_body)
	_scout_balloon_sprites.clear()
	var scout_offsets: Array[Vector2] = [Vector2(-18.0, -24.0), Vector2(0.0, -28.0), Vector2(18.0, -24.0)]
	for si in range(IslandManager.MAX_SCOUT_BALLOONS):
		var mspr: Sprite2D = Sprite2D.new()
		mspr.texture = SCOUT_BALLOON_TEX
		mspr.hframes = 2
		mspr.position = scout_offsets[si]
		mspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mspr.z_index = 2
		_scout_dock_prop.add_child(mspr)
		_scout_balloon_sprites.append(mspr)
	_scout_dock_prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(_scout_dock_prop)
	_refresh_scout_dock_visual()
	if not IslandManager.scout_fleet_changed.is_connected(_refresh_scout_dock_visual):
		IslandManager.scout_fleet_changed.connect(_refresh_scout_dock_visual)
	if not TimeManager.hour_changed.is_connected(_on_hour_changed_for_scout):
		TimeManager.hour_changed.connect(_on_hour_changed_for_scout)

	# 2f. P21 Satellite Island Anchor Winch at north rim (10, 2) + 3 floating northern satellites
	_sat_anchor_prop = InteractableProp.new()
	_sat_anchor_prop.name = "SatelliteAnchorPost"
	_sat_anchor_prop.prop_id = &"satellite_anchor_post"
	_sat_anchor_prop.footprint_size = Vector2i(2, 2)
	_sat_anchor_prop.position = GridConstants.cell_to_world_center(SAT_ANCHOR_CELL)
	var sa_spr: Sprite2D = Sprite2D.new()
	sa_spr.texture = SAT_ANCHOR_POST_TEX
	sa_spr.position = Vector2(0.0, -6.0)
	sa_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sat_anchor_prop.add_child(sa_spr)
	var sa_body: StaticBody2D = StaticBody2D.new()
	var sa_col: CollisionShape2D = CollisionShape2D.new()
	var sa_shp: RectangleShape2D = RectangleShape2D.new()
	sa_shp.size = Vector2(14.0, 10.0)
	sa_col.shape = sa_shp
	sa_col.position = Vector2(0.0, 2.0)
	sa_body.add_child(sa_col)
	_sat_anchor_prop.add_child(sa_body)
	_sat_anchor_prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(_sat_anchor_prop)

	_sat_island_nodes.clear()
	var sat_visual_specs: Array[Dictionary] = [
		{ "id": &"hot_spring", "x": 152.0, "tex": SAT_HOT_SPRING_TEX },
		{ "id": &"permafrost", "x": 236.0, "tex": SAT_PERMAFROST_TEX },
		{ "id": &"sakura_glade", "x": 320.0, "tex": SAT_SAKURA_TEX },
	]
	for sv in sat_visual_specs:
		var holder: Node2D = Node2D.new()
		holder.name = "Satellite_%s" % String(sv["id"])
		holder.position = Vector2(float(sv["x"]), -26.0)
		holder.z_index = -1
		var chain: Line2D = Line2D.new()
		chain.width = 2.0
		chain.default_color = Color(0.56, 0.42, 0.34, 0.92)
		chain.add_point(Vector2(0.0, 10.0))
		chain.add_point(Vector2(0.0, 30.0))
		holder.add_child(chain)
		var sspr: Sprite2D = Sprite2D.new()
		sspr.texture = sv["tex"] as Texture2D
		sspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		holder.add_child(sspr)
		add_child(holder)
		_sat_island_nodes[sv["id"]] = holder

	_refresh_satellites_visual()
	if not IslandManager.satellites_changed.is_connected(_refresh_satellites_visual):
		IslandManager.satellites_changed.connect(_refresh_satellites_visual)

	# 2g. P22 Floating Night Market Lantern Stand at south-east (24, 13) + moored Night Market Airship
	_night_market_post = InteractableProp.new()
	_night_market_post.name = "NightMarketPost"
	_night_market_post.prop_id = &"night_market_post"
	_night_market_post.footprint_size = Vector2i(2, 2)
	_night_market_post.position = GridConstants.cell_to_world_center(NIGHT_MARKET_CELL)
	var nm_spr: Sprite2D = Sprite2D.new()
	nm_spr.texture = NIGHT_POST_TEX
	nm_spr.position = Vector2(0.0, -8.0)
	nm_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_night_market_post.add_child(nm_spr)
	var nm_body: StaticBody2D = StaticBody2D.new()
	var nm_col: CollisionShape2D = CollisionShape2D.new()
	var nm_shp: RectangleShape2D = RectangleShape2D.new()
	nm_shp.size = Vector2(12.0, 8.0)
	nm_col.shape = nm_shp
	nm_col.position = Vector2(0.0, 2.0)
	nm_body.add_child(nm_col)
	_night_market_post.add_child(nm_body)
	_night_market_post.interacted.connect(_on_prop_interacted)
	_entities.add_child(_night_market_post)

	_night_market_ship = Sprite2D.new()
	_night_market_ship.name = "NightMarketShip"
	_night_market_ship.texture = NIGHT_SHIP_TEX
	_night_market_ship.hframes = 2
	_night_market_ship.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_night_market_ship.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 46.0, pier_y + 52.0)
	_night_market_ship.z_index = 1
	_entities.add_child(_night_market_ship)
	_refresh_night_market_visual()
	if not IslandManager.night_market_changed.is_connected(_refresh_night_market_visual):
		IslandManager.night_market_changed.connect(_refresh_night_market_visual)
	if not TimeManager.hour_changed.is_connected(_on_hour_changed_for_night_market):
		TimeManager.hour_changed.connect(_on_hour_changed_for_night_market)

	# 3. Choppable Oak Trees (Tree -> Stump -> Depleted, persisted in home IslandInstance)
	var home_inst: IslandInstance = IslandManager.get_instance(IslandManager.HOME_INSTANCE_ID)
	var tree_cells: Array[Vector2i] = [
		Vector2i(2, 6),
		Vector2i(5, 8),
		Vector2i(9, 6),
		Vector2i(13, 8),
		Vector2i(16, 6),
		Vector2i(2, 11),
		Vector2i(4, 14),
		Vector2i(7, 15),
		Vector2i(11, 15),
		Vector2i(15, 15),
		Vector2i(19, 15),
		Vector2i(17, 2),
		Vector2i(20, 2),
		Vector2i(22, 3),
		Vector2i(25, 2),
		Vector2i(25, 5),
		Vector2i(21, 5),
		Vector2i(25, 11),
		Vector2i(23, 13),
		Vector2i(25, 15),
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

	# 4. Starter Rocks, Iron Ore, and Coal Ore on Home Island (persisted in home IslandInstance)
	var mineral_specs: Array[Dictionary] = [
		{ "id": "home_stone_01", "cell": Vector2i(3, 7), "kind": ResourceNode.NodeKind.STONE },
		{ "id": "home_stone_02", "cell": Vector2i(7, 7), "kind": ResourceNode.NodeKind.STONE },
		{ "id": "home_stone_03", "cell": Vector2i(11, 9), "kind": ResourceNode.NodeKind.STONE },
		{ "id": "home_stone_04", "cell": Vector2i(17, 8), "kind": ResourceNode.NodeKind.STONE },
		{ "id": "home_stone_05", "cell": Vector2i(15, 6), "kind": ResourceNode.NodeKind.STONE },
		{ "id": "home_stone_06", "cell": Vector2i(9, 15), "kind": ResourceNode.NodeKind.STONE },
		{ "id": "home_stone_07", "cell": Vector2i(5, 12), "kind": ResourceNode.NodeKind.STONE },
		{ "id": "home_stone_08", "cell": Vector2i(17, 13), "kind": ResourceNode.NodeKind.STONE },
		{ "id": "home_lstone_01", "cell": Vector2i(24, 9), "kind": ResourceNode.NodeKind.LARGE_STONE },
		{ "id": "home_lstone_02", "cell": Vector2i(21, 14), "kind": ResourceNode.NodeKind.LARGE_STONE },
		{ "id": "home_lstone_03", "cell": Vector2i(13, 14), "kind": ResourceNode.NodeKind.LARGE_STONE },
		{ "id": "home_lstone_04", "cell": Vector2i(19, 10), "kind": ResourceNode.NodeKind.LARGE_STONE },
		{ "id": "home_lstone_05", "cell": Vector2i(8, 11), "kind": ResourceNode.NodeKind.LARGE_STONE },
		{ "id": "home_iron_01", "cell": Vector2i(15, 10), "kind": ResourceNode.NodeKind.IRON_ORE },
		{ "id": "home_iron_02", "cell": Vector2i(21, 8), "kind": ResourceNode.NodeKind.IRON_ORE },
		{ "id": "home_iron_03", "cell": Vector2i(25, 13), "kind": ResourceNode.NodeKind.IRON_ORE },
		{ "id": "home_iron_04", "cell": Vector2i(23, 4), "kind": ResourceNode.NodeKind.IRON_ORE },
		{ "id": "home_iron_05", "cell": Vector2i(16, 15), "kind": ResourceNode.NodeKind.IRON_ORE },
		{ "id": "home_coal_01", "cell": Vector2i(10, 12), "kind": ResourceNode.NodeKind.COAL_ORE },
		{ "id": "home_coal_02", "cell": Vector2i(22, 11), "kind": ResourceNode.NodeKind.COAL_ORE },
		{ "id": "home_coal_03", "cell": Vector2i(24, 14), "kind": ResourceNode.NodeKind.COAL_ORE },
		{ "id": "home_coal_04", "cell": Vector2i(19, 7), "kind": ResourceNode.NodeKind.COAL_ORE },
	]
	for spec in mineral_specs:
		var m_id: String = String(spec["id"])
		var saved: Variant = home_inst.node_states.get(m_id, null) if home_inst != null else null
		if saved is Dictionary and bool(saved.get("depleted", false)):
			continue
		var cell: Vector2i = spec["cell"] as Vector2i
		var kind: ResourceNode.NodeKind = spec["kind"] as ResourceNode.NodeKind
		var rock: ResourceNode = ResourceNode.new()
		rock.marker_id = m_id
		rock.node_kind = kind
		rock.required_tool_id = &"tool_pickaxe"
		rock.position = GridConstants.cell_to_world_center(cell)
		match kind:
			ResourceNode.NodeKind.STONE:
				rock.display_name = "Đá tảng"
				rock.max_hp = 3
				rock.hp = 3
				rock.drop_item_id = &"material_stone"
				rock.drop_min = 2
				rock.drop_max = 3
				rock.hit_color = Color(0.80, 0.82, 0.85)
				rock.setup_visual(ROCK_STONE_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
			ResourceNode.NodeKind.LARGE_STONE:
				rock.display_name = "Tảng đá lớn"
				rock.max_hp = 5
				rock.hp = 5
				rock.drop_item_id = &"material_stone"
				rock.drop_min = 3
				rock.drop_max = 5
				rock.hit_color = Color(0.82, 0.84, 0.86)
				rock.setup_visual(LARGE_STONE_TEX, Rect2(), Vector2(0, -4), Vector2(16, 12))
			ResourceNode.NodeKind.IRON_ORE:
				rock.display_name = "Mạch quặng sắt"
				rock.max_hp = 4
				rock.hp = 4
				rock.drop_item_id = &"ore_iron"
				rock.drop_min = 1
				rock.drop_max = 3
				rock.hit_color = Color(0.84, 0.72, 0.60)
				rock.setup_visual(ORE_IRON_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
			ResourceNode.NodeKind.COAL_ORE:
				rock.display_name = "Mỏ than"
				rock.max_hp = 3
				rock.hp = 3
				rock.drop_item_id = &"ore_coal"
				rock.drop_min = 1
				rock.drop_max = 3
				rock.hit_color = Color(0.50, 0.52, 0.58)
				rock.setup_visual(ORE_COAL_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
		if saved is Dictionary:
			if bool(saved.get("stump", false)):
				rock.convert_to_stump(int(saved.get("hp", 2)))
			elif saved.has("hp"):
				rock.hp = clampi(int(saved["hp"]), 1, rock.max_hp)
		rock.state_changed.connect(_on_home_tree_state_changed)
		rock.feedback_requested.connect(_on_home_tree_feedback)
		_entities.add_child(rock)
		_nodes_by_cell[cell] = rock

	# 5. Dense deterministic wild scatter across Home Island (~3x total resources)
	_spawn_home_wild_scatter(home_inst)


func _spawn_home_wild_scatter(home_inst: IslandInstance) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = IslandManager.world_seed ^ 0x484F4D45
	var arrival_cell: Vector2i = GridConstants.world_to_cell(_arrival_point.global_position)
	var building_cells: Dictionary = {}
	if home_inst != null:
		for b in home_inst.buildings:
			if b is Dictionary:
				building_cells[Vector2i(int((b as Dictionary).get("x", -99)), int((b as Dictionary).get("y", -99)))] = true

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
			# Keep Farmhouse (2..6, 1..5), SeedShop (11..15, 1..5), starter stations (6..8, 4), and Arrival clear
			if cx >= 2 and cx <= 8 and cy >= 1 and cy <= 5:
				continue
			if cx >= 11 and cx <= 15 and cy >= 1 and cy <= 5:
				continue
			if cx >= 17 and cx <= 20 and cy >= 2 and cy <= 5:
				continue
			# Keep East Sky Port NPC row (Bram 19,7 / Lumi 21,7 / Ti May 23,7 / Pip 25,7) clear of trees/rocks
			if cx >= 18 and cx <= 26 and cy >= 6 and cy <= 9:
				continue
			# Keep P20 Scout Dock (23, 4) clear of trees/rocks
			if cx >= 22 and cx <= 25 and cy >= 3 and cy <= 5:
				continue
			# Keep P21 Satellite Anchor Post (16, 1) clear
			if cx >= 15 and cx <= 17 and cy >= 1 and cy <= 2:
				continue
			# Keep P22 Night Market Lantern Stand (24, 13) clear
			if cx >= 23 and cx <= 25 and cy >= 12 and cy <= 14:
				continue
			if cell.distance_to(arrival_cell) < 2.2:
				continue
			# Keep East pier & West/South bridge walkways clear
			if cx >= ISLAND_WIDTH - 2 and abs(cy - int(ISLAND_HEIGHT / 2)) <= 1:
				continue
			if cx <= 1 and abs(cy - int(ISLAND_HEIGHT / 2)) <= 1:
				continue
			if cy >= ISLAND_HEIGHT - 2 and abs(cx - int(ISLAND_WIDTH / 2)) <= 1:
				continue
			if home_inst != null and home_inst.farm_plots.has("%d,%d" % [cx, cy]):
				continue

			var roll: int = rng.randi_range(1, 100)
			var is_tree_roll: bool = (roll <= 42)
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
			var m_id: String = "home_wild_%03d" % placed
			var saved: Variant = home_inst.node_states.get(m_id, null) if home_inst != null else null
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
			elif roll <= 68:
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
			elif roll <= 80:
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
			elif roll <= 91:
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
			else:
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

			if saved is Dictionary:
				if bool(saved.get("stump", false)):
					node.convert_to_stump(int(saved.get("hp", 2)))
				elif saved.has("hp"):
					node.hp = clampi(int(saved["hp"]), 1, node.max_hp)
			node.state_changed.connect(_on_home_tree_state_changed)
			node.feedback_requested.connect(_on_home_tree_feedback)
			_entities.add_child(node)
			_nodes_by_cell[cell] = node


func _spawn_fx(cell: Vector2i, color: Color) -> void:
	var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
	fx.accent_color = color
	fx.global_position = GridConstants.cell_to_world_center(cell)
	add_child(fx)


func _sync_home_animals() -> void:
	var active_uids: Dictionary = {}
	for raw in IslandManager.home_animals:
		if not (raw is Dictionary):
			continue
		var data: Dictionary = raw as Dictionary
		var uid: String = String(data.get("uid", ""))
		if uid.is_empty():
			continue
		active_uids[uid] = true
		if _animal_nodes.has(uid) and is_instance_valid(_animal_nodes[uid]):
			(_animal_nodes[uid] as FarmAnimal).update_from_data(data)
		else:
			var actor: FarmAnimal = FarmAnimal.new()
			actor.name = "Animal_%s" % uid
			actor.setup_animal(data)
			actor.interacted.connect(func(_pid: StringName, _msg: String) -> void:
				_on_animal_interacted(uid)
			)
			_entities.add_child(actor)
			_animal_nodes[uid] = actor

	for existing_uid in _animal_nodes.keys().duplicate():
		if not active_uids.has(existing_uid):
			var node: Node = _animal_nodes[existing_uid] as Node
			if node != null and is_instance_valid(node):
				node.queue_free()
			_animal_nodes.erase(existing_uid)


func _on_animal_interacted(uid: String) -> void:
	var res: Dictionary = IslandManager.interact_animal(uid)
	var msg: String = String(res.get("message", ""))
	if bool(res.get("ok", false)):
		if bool(res.get("collected", false)):
			AudioManager.play_sfx(&"pickup")
			var item_id: StringName = StringName(res.get("item_id", &""))
			var ids: Array[StringName] = []
			if item_id != &"":
				ids.append(item_id)
			_emit_feedback(msg, ids)
		else:
			AudioManager.play_sfx(&"ui_click")
			_emit_feedback(msg)
	else:
		AudioManager.play_sfx(&"error")
		_emit_feedback(msg)


func _sync_sky_creatures() -> void:
	var active_uids: Dictionary = {}
	for raw in IslandManager.sky_creatures:
		if not (raw is Dictionary):
			continue
		var data: Dictionary = raw as Dictionary
		var uid: String = String(data.get("uid", ""))
		if uid.is_empty():
			continue
		active_uids[uid] = true
		if _sky_creature_nodes.has(uid) and is_instance_valid(_sky_creature_nodes[uid]):
			(_sky_creature_nodes[uid] as SkyCreatureCompanion).update_from_data(data)
		else:
			var comp: SkyCreatureCompanion = SkyCreatureCompanion.new()
			comp.name = "SkyCreature_%s" % uid
			comp.setup_companion(data)
			comp.interacted.connect(func(_pid: StringName, _msg: String) -> void:
				_on_sky_creature_interacted(uid)
			)
			_entities.add_child(comp)
			_sky_creature_nodes[uid] = comp

	for existing_uid in _sky_creature_nodes.keys().duplicate():
		if not active_uids.has(existing_uid):
			var node: Node = _sky_creature_nodes[existing_uid] as Node
			if node != null and is_instance_valid(node):
				node.queue_free()
			_sky_creature_nodes.erase(existing_uid)


func _on_sky_creature_interacted(uid: String) -> void:
	var held_idx: int = InventoryManager.selected_hotbar_index
	var held_id: StringName = InventoryManager.get_selected_hotbar_item_id()
	var res: Dictionary = IslandManager.interact_sky_creature(uid, held_id, held_idx)
	var msg: String = String(res.get("message", ""))
	if bool(res.get("ok", false)):
		if int(res.get("watered_plots", 0)) > 0:
			var home_inst: IslandInstance = IslandManager.get_instance(IslandManager.HOME_INSTANCE_ID)
			if _farm_controller != null and home_inst != null:
				_farm_controller.load_from_dict(home_inst.farm_plots)
			AudioManager.play_sfx(&"water")
			_emit_feedback(msg)
		elif bool(res.get("collected", false)) or bool(res.get("harvested", false)):
			AudioManager.play_sfx(&"pickup")
			var out_id: StringName = StringName(res.get("item_id", &""))
			var ids: Array[StringName] = []
			if out_id != &"":
				ids.append(out_id)
			_emit_feedback(msg, ids)
		elif bool(res.get("planted", false)):
			AudioManager.play_sfx(&"plant")
			_emit_feedback(msg)
		else:
			AudioManager.play_sfx(&"ui_click")
			_emit_feedback(msg)
	else:
		AudioManager.play_sfx(&"error")
		_emit_feedback(msg)


func _on_fishing_requested(target_cell: Vector2i) -> void:
	if FishingUI.is_valid_cloud_cast(_player.get_feet_cell(), target_cell, ISLAND_WIDTH, ISLAND_HEIGHT, int(_player.facing)):
		_player.start_fishing_cast(target_cell)
	else:
		_emit_feedback("Hãy đứng sát rìa đảo và hướng cần câu ra ngoài biển mây!")


func _refresh_merchant_presence() -> void:
	if _merchant_prop == null or not is_instance_valid(_merchant_prop):
		return
	var present: bool = IslandManager.is_merchant_present(TimeManager.day)
	_merchant_prop.visible = present
	var col: CollisionShape2D = _merchant_prop.get_node_or_null("MerchantBody/MerchantCollision") as CollisionShape2D
	if col != null:
		col.set_deferred("disabled", not present)
	if present:
		if not _merchant_prop.is_in_group("interactable"):
			_merchant_prop.add_to_group("interactable")
	else:
		if _merchant_prop.is_in_group("interactable"):
			_merchant_prop.remove_from_group("interactable")


func _create_visitor_prop(node_name: String, prop_id: StringName, prompt: String, pos: Vector2, tex: Texture2D) -> InteractableProp:
	var vp: InteractableProp = InteractableProp.new()
	vp.name = node_name
	vp.prop_id = prop_id
	vp.prompt_text = prompt
	vp.footprint_size = Vector2i(1, 1)
	vp.position = pos
	vp.interacted.connect(_on_prop_interacted)
	var spr: Sprite2D = Sprite2D.new()
	spr.name = "VisitorSprite"
	spr.texture = tex
	spr.hframes = 2
	spr.position = Vector2(0.0, -8.0)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vp.add_child(spr)
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "VisitorBody"
	var col: CollisionShape2D = CollisionShape2D.new()
	col.name = "VisitorCollision"
	var shp: RectangleShape2D = RectangleShape2D.new()
	shp.size = Vector2(12.0, 8.0)
	col.shape = shp
	col.position = Vector2(0.0, 2.0)
	body.add_child(col)
	vp.add_child(body)
	return vp


func _refresh_visitors_presence() -> void:
	_set_visitor_visible(_lumi_prop, IslandManager.is_lumi_present(TimeManager.day))
	_set_visitor_visible(_bram_prop, IslandManager.is_bram_present(TimeManager.day))


func _set_visitor_visible(vp: InteractableProp, present: bool) -> void:
	if vp == null or not is_instance_valid(vp):
		return
	vp.visible = present
	var col: CollisionShape2D = vp.get_node_or_null("VisitorBody/VisitorCollision") as CollisionShape2D
	if col != null:
		col.set_deferred("disabled", not present)
	if present:
		if not vp.is_in_group("interactable"):
			vp.add_to_group("interactable")
	else:
		if vp.is_in_group("interactable"):
			vp.remove_from_group("interactable")


func _refresh_helper_presence() -> void:
	if _helper_npc != null and is_instance_valid(_helper_npc):
		_helper_npc.refresh_presence()


func _on_weather_changed_for_helper(_w: int) -> void:
	_refresh_helper_presence()


func _on_day_started_for_helper(_d: int) -> void:
	_refresh_helper_presence()
	_refresh_meteor_stardust()


func _on_hour_changed_for_events(day: int, hour: int) -> void:
	if IslandManager.is_season_festival_day(day) and hour == IslandManager.METEOR_SHOWER_START_HOUR:
		_refresh_meteor_stardust()
		_emit_feedback("★ Mưa Sao Băng đang rơi! Hãy đi nhặt Bụi Sao Băng lấp lánh trên bãi cỏ Đảo Nhà!")


func _refresh_meteor_stardust() -> void:
	for p in _stardust_props:
		if is_instance_valid(p):
			p.queue_free()
	_stardust_props.clear()

	var cur_day: int = TimeManager.day
	var cur_hour: int = TimeManager.get_hour()
	var aurora_night: bool = IslandManager.altitude_layer == IslandManager.AltitudeLayer.AURORA and (cur_hour >= 19 or cur_hour < 5)
	if not IslandManager.is_meteor_shower_active(cur_day, cur_hour) and not aurora_night:
		return

	for i in range(STARDUST_CELLS.size()):
		if IslandManager.is_stardust_collected(cur_day, i):
			continue
		var cell: Vector2i = STARDUST_CELLS[i]
		var prop: InteractableProp = InteractableProp.new()
		prop.name = "Stardust_%d_%d" % [cur_day, i]
		prop.prop_id = StringName("stardust_%d_%d" % [cur_day, i])
		prop.position = GridConstants.cell_to_world_center(cell)
		prop.prompt_text = "[Chuột phải] Nhặt Bụi Sao Băng ★"
		prop.footprint_size = Vector2i(1, 1)
		var spr: Sprite2D = Sprite2D.new()
		spr.texture = STARDUST_TEX
		spr.z_index = 2
		prop.add_child(spr)
		var sd_idx: int = i
		prop.interacted.connect(func(_pid: StringName, _msg: String) -> void:
			var res: Dictionary = IslandManager.collect_stardust(cur_day, sd_idx)
			var msg: String = String(res.get("message", ""))
			if bool(res.get("ok", false)):
				AudioManager.play_sfx(&"pickup")
				_spawn_fx(cell, Color(1.0, 0.92, 0.48))
				var ids: Array[StringName] = [&"rare_stardust"]
				_emit_feedback(msg, ids)
				if is_instance_valid(prop):
					prop.queue_free()
			else:
				AudioManager.play_sfx(&"error")
				_emit_feedback(msg)
		)
		_entities.add_child(prop)
		_stardust_props.append(prop)


func _emit_feedback(message: String, item_ids: Array[StringName] = []) -> void:
	if not message.is_empty():
		feedback_emitted.emit(message, item_ids)


func _on_prop_interacted(prop_id: StringName, message: String) -> void:
	if prop_id == &"farmhouse":
		enter_cottage_requested.emit()
		return
	if prop_id == &"skyheart_core":
		skyheart_requested.emit()
		return
	if prop_id == &"scout_fleet_dock":
		scout_fleet_requested.emit()
		return
	if prop_id == &"satellite_anchor_post":
		satellite_graft_requested.emit()
		return
	if prop_id == &"night_market_post":
		if IslandManager.is_night_market_open():
			night_market_requested.emit()
		else:
			_emit_feedback("Chợ Đêm Đèn Lồng mở từ 19:00–00:30 vào Ngày 5 & 7 mỗi mùa (hoặc mỗi đêm ở Tầng Cực Quang 4.500m)!")
		return
	if prop_id == &"cavern_entrance":
		cavern_entrance_requested.emit()
		return
	if prop_id == &"balloon_dock":
		dock_map_requested.emit()
		return
	if prop_id == &"storage_chest":
		storage_requested.emit(InventoryManager.DEFAULT_CHEST_ID)
		return
	if prop_id == &"seed_shop":
		shop_requested.emit()
		return
	if prop_id == &"workbench":
		crafting_requested.emit(RecipeData.StationType.WORKBENCH)
		return
	if prop_id == &"furnace":
		crafting_requested.emit(RecipeData.StationType.FURNACE)
		return
	if prop_id == &"upgrade_bench":
		crafting_requested.emit(RecipeData.StationType.UPGRADE_BENCH)
		return
	if prop_id == &"sky_merchant":
		merchant_requested.emit()
		return
	if prop_id == &"visitor_lumi":
		visitor_interact_requested.emit(&"lumi")
		return
	if prop_id == &"visitor_bram":
		visitor_interact_requested.emit(&"bram")
		return
	if prop_id == &"watering_helper":
		helper_interact_requested.emit()
		return
	if prop_id == &"broken_bridge_west":
		_request_bridge_repair(&"west_workshop")
		return
	if prop_id == &"broken_bridge_south":
		_request_bridge_repair(&"south_garden")
		return
	_emit_feedback(message)


func _build_expansion_bridges() -> void:
	var mid_x: float = float(ISLAND_WIDTH * GridConstants.TILE_SIZE) * 0.5
	var mid_y: float = float(ISLAND_HEIGHT * GridConstants.TILE_SIZE) * 0.5
	var bottom_y: float = float(ISLAND_HEIGHT * GridConstants.TILE_SIZE)
	# West bridge trigger sits tightly on the bridge head (does not extend into inner grass tiles)
	_setup_single_bridge(
		&"west_workshop",
		&"broken_bridge_west",
		Vector2(-18.0, mid_y),
		Rect2(32, 0, 48, 16),
		Vector2(-6.0, mid_y),
		Vector2i(1, 2)
	)
	# South bridge trigger sits tightly on the bridge head/planks at the cliff rim
	_setup_single_bridge(
		&"south_garden",
		&"broken_bridge_south",
		Vector2(mid_x, bottom_y + 8.0),
		Rect2(0, 0, 16, 48),
		Vector2(mid_x, bottom_y + 2.0),
		Vector2i(2, 1)
	)


func _setup_single_bridge(
	bridge_key: StringName,
	prop_id: StringName,
	sprite_pos: Vector2,
	sprite_region: Rect2,
	prop_pos: Vector2,
	prop_footprint: Vector2i
) -> void:
	var spec: Dictionary = BRIDGE_SPECS[bridge_key]
	var flag: StringName = spec["flag"] as StringName
	var is_unlocked: bool = IslandManager.unlock_flags.has(flag)

	var spr: Sprite2D = Sprite2D.new()
	spr.name = "BridgeSprite_%s" % String(bridge_key)
	spr.texture = BRIDGE_TEXTURE
	spr.region_enabled = true
	spr.region_rect = sprite_region
	spr.position = sprite_pos
	spr.z_index = 0
	spr.modulate = Color.WHITE if is_unlocked else Color(0.55, 0.44, 0.40, 0.65)
	add_child(spr)
	move_child(spr, _entities.get_index())
	_bridge_visuals[bridge_key] = spr

	var prop: InteractableProp = InteractableProp.new()
	prop.name = "BridgeProp_%s" % String(bridge_key)
	prop.prop_id = prop_id
	prop.footprint_size = prop_footprint
	prop.position = prop_pos
	prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(prop)
	_bridge_props[bridge_key] = prop
	_refresh_bridge_prompt(bridge_key)


func _refresh_bridge_prompt(bridge_key: StringName) -> void:
	var prop: InteractableProp = _bridge_props.get(bridge_key, null) as InteractableProp
	if prop == null or not BRIDGE_SPECS.has(bridge_key):
		return
	var spec: Dictionary = BRIDGE_SPECS[bridge_key]
	var flag: StringName = spec["flag"] as StringName
	var live_dest: String = IslandManager.get_expansion_display_name(String(spec["target_instance_id"]))
	if IslandManager.unlock_flags.has(flag):
		prop.prompt_text = "[Chuột phải] Qua %s → %s" % [String(spec["name"]), live_dest]
	else:
		prop.prompt_text = "[Chuột phải] Sửa %s (%s)" % [String(spec["name"]), _format_bridge_cost(spec)]


func _format_bridge_cost(spec: Dictionary) -> String:
	var parts: Array[String] = []
	var req_tier: int = int(spec.get("min_balloon_tier", 1))
	if req_tier > 1:
		parts.append("KKC Cấp %d" % req_tier)
	var ings: Dictionary = spec["ingredients"] as Dictionary
	for k in ings.keys():
		var item_data: ItemData = InventoryManager.get_item_data(StringName(k))
		var nm: String = item_data.display_name if item_data != null else String(k)
		parts.append("%d %s" % [int(ings[k]), nm])
	var c: int = int(spec.get("coins", 0))
	if c > 0:
		parts.append("%d Xu" % c)
	return ", ".join(parts)


func can_repair_bridge(bridge_key: StringName) -> Dictionary:
	if not BRIDGE_SPECS.has(bridge_key):
		return { "allowed": false, "reason": "Không tìm thấy cầu." }
	var spec: Dictionary = BRIDGE_SPECS[bridge_key]
	var flag: StringName = spec["flag"] as StringName
	if IslandManager.unlock_flags.has(flag):
		return { "allowed": false, "reason": "Cầu này đã được sửa rồi!" }
	var req_tier: int = int(spec.get("min_balloon_tier", 1))
	if IslandManager.balloon_tier < req_tier:
		return { "allowed": false, "reason": "Cần Khinh khí cầu Cấp %d trở lên (hiện tại: Cấp %d)." % [req_tier, IslandManager.balloon_tier] }
	var ings: Dictionary = spec["ingredients"] as Dictionary
	for k in ings.keys():
		var ing_id: StringName = StringName(k)
		var need: int = int(ings[k])
		var have: int = InventoryManager.count_item(ing_id)
		if have < need:
			var d: ItemData = InventoryManager.get_item_data(ing_id)
			var nm: String = d.display_name if d != null else String(ing_id)
			return { "allowed": false, "reason": "Thiếu %s (%d/%d) để sửa %s." % [nm, have, need, String(spec["name"])] }
	var coin_need: int = int(spec.get("coins", 0))
	if InventoryManager.coins < coin_need:
		return { "allowed": false, "reason": "Không đủ Xu (%d/%d) để sửa %s." % [InventoryManager.coins, coin_need, String(spec["name"])] }
	return { "allowed": true, "reason": "" }


func _request_bridge_repair(bridge_key: StringName) -> void:
	if not BRIDGE_SPECS.has(bridge_key):
		return
	var spec: Dictionary = BRIDGE_SPECS[bridge_key].duplicate(true)
	var flag: StringName = spec["flag"] as StringName
	var live_dest: String = IslandManager.get_expansion_display_name(String(spec["target_instance_id"]))
	if IslandManager.unlock_flags.has(flag):
		bridge_travel_requested.emit(String(spec["target_instance_id"]), live_dest)
		return
	spec["cost_text"] = _format_bridge_cost(spec)
	bridge_repair_requested.emit(bridge_key, spec)


func complete_bridge_repair(bridge_key: StringName) -> Dictionary:
	var check: Dictionary = can_repair_bridge(bridge_key)
	if not bool(check.get("allowed", false)):
		return { "ok": false, "message": String(check.get("reason", "Không thể sửa cầu.")) }

	var spec: Dictionary = BRIDGE_SPECS[bridge_key]
	var ings: Dictionary = spec["ingredients"] as Dictionary
	for k in ings.keys():
		InventoryManager.remove_item(StringName(k), int(ings[k]))
	var coin_need: int = int(spec.get("coins", 0))
	if coin_need > 0:
		InventoryManager.add_coins(-coin_need)

	var flag: StringName = spec["flag"] as StringName
	if not IslandManager.unlock_flags.has(flag):
		IslandManager.unlock_flags.append(flag)

	if _bridge_visuals.has(bridge_key):
		var spr: Sprite2D = _bridge_visuals[bridge_key] as Sprite2D
		if is_instance_valid(spr):
			spr.modulate = Color.WHITE
	_refresh_bridge_prompt(bridge_key)

	var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
	fx.accent_color = Color(0.95, 0.85, 0.45)
	fx.global_position = spec["world_pos"] as Vector2
	add_child(fx)
	return { "ok": true, "message": "Đã sửa xong %s! Nhấn vào cầu để qua %s." % [String(spec["name"]), String(spec["dest_name"])] }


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

	var node: ResourceNode = _nodes_by_cell.get(target_cell, null) as ResourceNode
	if node != null and is_instance_valid(node):
		var tier: int = InventoryManager.get_tool_tier(tool_id)
		var res: Dictionary = node.hit_by_tool(tool_id, tier)
		_emit_feedback(String(res.get("message", "")))
		return

	if _placement_controller != null and _placement_controller.has_placed_at(target_cell) and (tool_id == &"tool_pickaxe" or tool_id == &"tool_axe"):
		var rem: Dictionary = _placement_controller.try_remove(target_cell)
		if bool(rem.get("ok", false)):
			_spawn_fx(target_cell, Color(0.92, 0.82, 0.62))
			AudioManager.play_sfx(&"pickup")
			var rem_id: StringName = StringName(rem.get("item_id", &""))
			var items: Array[StringName] = []
			if rem_id != &"":
				items.append(rem_id)
			_emit_feedback(String(rem["message"]), items)
		else:
			_emit_feedback(String(rem.get("message", "")))
		return

	var fx_color: Color = TOOL_COLORS.get(tool_id, Color.WHITE)
	if tool_id == &"tool_hoe":
		var res: Dictionary = _farm_controller.try_till(target_cell)
		if res["ok"]:
			_spawn_fx(target_cell, fx_color)
			AudioManager.play_sfx(&"till")
		_emit_feedback(String(res["message"]))
	elif tool_id == &"tool_watering_can":
		var res: Dictionary = _farm_controller.try_water(target_cell)
		if res["ok"]:
			_spawn_fx(target_cell, fx_color)
		_emit_feedback(String(res["message"]))
	elif tool_id == &"tool_pickaxe" or tool_id == &"tool_axe":
		var unt_res: Dictionary = _farm_controller.try_untill(target_cell)
		if bool(unt_res.get("ok", false)):
			_spawn_fx(target_cell, Color(0.76, 0.56, 0.36))
			AudioManager.play_sfx(&"till")
			_emit_feedback(String(unt_res.get("message", "")))
		else:
			_spawn_fx(target_cell, fx_color)
	else:
		_spawn_fx(target_cell, fx_color)


func _on_seed_plant_requested(seed_item_id: StringName, slot_index: int, target_cell: Vector2i) -> void:
	var res: Dictionary = _farm_controller.try_plant(target_cell, seed_item_id, slot_index)
	if res["ok"]:
		_spawn_fx(target_cell, Color(0.62, 0.90, 0.48))
		AudioManager.play_sfx(&"plant")
	_emit_feedback(String(res["message"]))


func _on_crop_harvest_requested(target_cell: Vector2i) -> void:
	var res: Dictionary = _farm_controller.try_harvest(target_cell)
	var items: Array[StringName] = []
	var harvested_id: StringName = StringName(res.get("item_id", &""))
	if harvested_id != &"":
		items.append(harvested_id)
	var feedback_msg: String = String(res["message"])
	if res["ok"]:
		_spawn_fx(target_cell, Color(1.0, 0.88, 0.42))
		AudioManager.play_sfx(&"pickup")
		# P14: Aurora Layer (4,500m) 35% Astral Dew mutation bonus on harvest
		var astral_chance: float = IslandManager.get_aurora_astral_harvest_chance()
		if astral_chance > 0.0 and randf() < astral_chance and InventoryManager.can_add_item(&"astral_dew", 1):
			InventoryManager.add_item(&"astral_dew", 1)
			items.append(&"astral_dew")
			_spawn_fx(target_cell, Color(0.76, 0.66, 0.98))
			feedback_msg += " +1 Sương Tinh Tú!"
		# P15: Sakura Sanctuary Wind-Conduit Synergy (35% cloud butterfly pollination bonus +1 crop)
		var sakura_chance: float = IslandManager.get_sakura_bonus_harvest_chance()
		if sakura_chance > 0.0 and harvested_id != &"" and randf() < sakura_chance and InventoryManager.can_add_item(harvested_id, 1):
			InventoryManager.add_item(harvested_id, 1)
			_spawn_fx(target_cell, Color(0.98, 0.72, 0.82))
			feedback_msg += " +1 (Bướm Mây thụ phấn!)"
	_emit_feedback(feedback_msg, items)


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
		storage_requested.emit(_placement_controller.get_chest_id_at(target_cell))
		return
	if _placement_controller.is_artisan_machine_at(target_cell):
		var a_res: Dictionary = _placement_controller.interact_artisan(target_cell)
		var a_msg: String = String(a_res.get("message", ""))
		if bool(a_res.get("collected", false)):
			AudioManager.play_sfx(&"pickup")
			_spawn_fx(target_cell, Color(1.0, 0.90, 0.44))
			var out_id: StringName = StringName(a_res.get("item_id", &""))
			var ids: Array[StringName] = []
			if out_id != &"":
				ids.append(out_id)
			_emit_feedback(a_msg, ids)
		elif bool(a_res.get("started", false)):
			AudioManager.play_sfx(&"ui_click")
			_spawn_fx(target_cell, Color(0.86, 0.94, 0.68))
			_emit_feedback(a_msg)
		else:
			if not bool(a_res.get("ok", false)):
				AudioManager.play_sfx(&"error")
			_emit_feedback(a_msg)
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
	_emit_feedback("Đảo Nhà đã là căn cứ chính vĩnh viễn! Hãy mang Neo Trời lên Đảo Lõi Tinh Thể để neo.")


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
		var items: Array[StringName] = []
		if eaten_id != &"":
			items.append(eaten_id)
		_emit_feedback(String(res["message"]), items)
	else:
		AudioManager.play_sfx(&"error")
		_emit_feedback(String(res.get("message", "")))


func _refresh_skyheart_visual() -> void:
	if _skyheart_prop == null or not is_instance_valid(_skyheart_prop):
		return
	var unlocked: bool = IslandManager.skyheart_unlocked
	if _skyheart_sprite != null and is_instance_valid(_skyheart_sprite):
		_skyheart_sprite.frame = 1 if unlocked else 0
	if unlocked:
		_skyheart_prop.prompt_text = "[Chuột phải] Lõi Khinh Đảo (%s • %dm)" % [IslandManager.get_altitude_name(), IslandManager.get_altitude_meters()]
	else:
		_skyheart_prop.prompt_text = "[Chuột phải] Sửa Lõi Khinh Đảo (Mở khóa 3 Tầng Mây)"


func _on_skyheart_unlocked_changed(_unlocked: bool) -> void:
	if not is_instance_valid(self):
		return
	_refresh_skyheart_visual()


func _on_altitude_changed_for_home(_old_layer: int, _new_layer: int) -> void:
	if not is_instance_valid(self):
		return
	_refresh_skyheart_visual()
	_refresh_meteor_stardust()


func _on_hour_changed_for_scout(_d: int, _h: int) -> void:
	if not is_instance_valid(self):
		return
	_refresh_scout_dock_visual()


func _refresh_scout_dock_visual() -> void:
	if _scout_dock_prop == null or not is_instance_valid(_scout_dock_prop):
		return
	var unlocked: int = IslandManager.scout_balloons_unlocked
	var ready_cnt: int = IslandManager.get_ready_scout_count()
	if unlocked <= 0:
		_scout_dock_prop.prompt_text = "[Chuột phải] Bến Khinh Khí Cầu Trinh Sát (Đóng hạm đội mini)"
	elif ready_cnt > 0:
		_scout_dock_prop.prompt_text = "[Chuột phải] ★ %d Khinh Khí Cầu Trinh Sát đã về — Nhận thưởng!" % ready_cnt
	else:
		_scout_dock_prop.prompt_text = "[Chuột phải] Hạm Đội Trinh Sát (%d/%d KKC Mini)" % [unlocked, IslandManager.MAX_SCOUT_BALLOONS]
	for si in range(_scout_balloon_sprites.size()):
		var spr: Sprite2D = _scout_balloon_sprites[si]
		if spr == null or not is_instance_valid(spr):
			continue
		if si >= unlocked:
			spr.visible = false
		else:
			var busy: bool = IslandManager.is_scout_slot_busy(si)
			var ready: bool = IslandManager.is_scout_slot_ready(si)
			spr.visible = (not busy) or ready
			spr.modulate = Color(1.08, 1.04, 0.86, 1.0) if ready else Color.WHITE


func _refresh_satellites_visual() -> void:
	if _sat_anchor_prop != null and is_instance_valid(_sat_anchor_prop):
		var cnt: int = IslandManager.grafted_satellites.size()
		if cnt == 0:
			_sat_anchor_prop.prompt_text = "[Chuột phải] Tời Neo Đảo Vệ Tinh (Kéo & ghép 3 mảnh vi khí hậu)"
		elif IslandManager.can_use_hot_spring():
			_sat_anchor_prop.prompt_text = "[Chuột phải] Đảo Vệ Tinh (%d/3) • Suối Nóng Mây sẵn sàng!" % cnt
		else:
			_sat_anchor_prop.prompt_text = "[Chuột phải] Đảo Vệ Tinh Đã Neo (%d/3)" % cnt
	for sk in _sat_island_nodes.keys():
		var snode: Node2D = _sat_island_nodes[sk] as Node2D
		if snode != null and is_instance_valid(snode):
			snode.visible = IslandManager.has_satellite(sk as StringName)


func _on_hour_changed_for_night_market(_d: int, _h: int) -> void:
	if not is_instance_valid(self):
		return
	_refresh_night_market_visual()


func _refresh_night_market_visual() -> void:
	var is_open: bool = IslandManager.is_night_market_open()
	if _night_market_ship != null and is_instance_valid(_night_market_ship):
		_night_market_ship.visible = is_open
	if _night_market_post != null and is_instance_valid(_night_market_post):
		if is_open:
			_night_market_post.prompt_text = "[Chuột phải] ★ Đoàn Tàu Bay Chợ Đêm & Thả Đèn Trời (Đang mở!)"
		else:
			_night_market_post.prompt_text = "[Chuột phải] Cổng Đèn Chợ Đêm (Mở 19:00 Ngày 5 & 7 hoặc Tầng Cực Quang)"
