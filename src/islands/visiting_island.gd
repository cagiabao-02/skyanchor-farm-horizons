class_name VisitingIsland
extends Node2D
## Hybrid visiting island scene: hand-crafted silhouette & SpawnMarkers hydrated
## deterministically from IslandInstance.seed, with IslandInstance.node_states overrides.

signal prompt_changed(prompt_text: String)
signal feedback_emitted(message: String, item_ids: Array[StringName])
signal dock_map_requested()
signal storage_requested(chest_id: String)
signal crafting_requested(station: RecipeData.StationType)
signal fishing_requested()

const HILLS_TEXTURE: Texture2D = preload("res://assets/tilesets/hills.png")
const BRIDGE_TEXTURE: Texture2D = preload("res://assets/tilesets/wood_bridge.png")
const BALLOON_TEXTURE: Texture2D = preload("res://assets/sprites/balloon/hot_air_balloon.png")
const PROPS_TEXTURE: Texture2D = preload("res://assets/sprites/resources/grass_biome_props.png")
const SIGN_TEXTURE: Texture2D = preload("res://assets/sprites/buildings/wooden_sign.png")
const CHEST_TEXTURE: Texture2D = preload("res://assets/sprites/resources/chests/chest_oak.png")
const ROCK_STONE_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/rock_stone_1.png")
const LARGE_STONE_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/large_rock_stone.png")
const ORE_COAL_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_coal.png")
const LARGE_COAL_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/large_ore_coal.png")
const ORE_IRON_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_iron.png")
const LARGE_IRON_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/large_ore_iron.png")
const ORE_GOLD_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_gold.png")
const LARGE_GOLD_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/large_ore_gold.png")
const CRYSTAL_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/node_crystal_amethyst.png")
const LARGE_CRYSTAL_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/large_crystal_amethyst.png")
const PEDESTAL_TEX: Texture2D = preload("res://assets/sprites/buildings/sky_anchor_pedestal.png")

const MUSHROOM_TEX: Texture2D = preload("res://assets/sprites/items/forage_mushroom.png")
const CHEST_LOOT_TABLE: Array[Dictionary] = [
	{ "item_id": &"seed_turnip", "min": 2, "max": 4, "coins_min": 15, "coins_max": 35 },
	{ "item_id": &"seed_carrot", "min": 2, "max": 3, "coins_min": 20, "coins_max": 45 },
	{ "item_id": &"seed_potato", "min": 1, "max": 3, "coins_min": 25, "coins_max": 50 },
	{ "item_id": &"seed_pumpkin", "min": 1, "max": 2, "coins_min": 30, "coins_max": 60 },
	{ "item_id": &"ore_iron", "min": 2, "max": 4, "coins_min": 15, "coins_max": 40 },
	{ "item_id": &"ore_coal", "min": 2, "max": 5, "coins_min": 20, "coins_max": 40 },
	{ "item_id": &"material_wood", "min": 4, "max": 8, "coins_min": 20, "coins_max": 45 },
]
const FERTILE_CHEST_LOOT_TABLE: Array[Dictionary] = [
	{ "item_id": &"seed_starfruit", "min": 1, "max": 2, "coins_min": 35, "coins_max": 70 },
	{ "item_id": &"seed_starfruit", "min": 1, "max": 2, "coins_min": 40, "coins_max": 80 },
	{ "item_id": &"seed_pumpkin", "min": 2, "max": 3, "coins_min": 30, "coins_max": 60 },
	{ "item_id": &"seed_potato", "min": 2, "max": 4, "coins_min": 25, "coins_max": 55 },
]
const GOLD_CHEST_LOOT_TABLE: Array[Dictionary] = [
	{ "item_id": &"ore_gold", "min": 2, "max": 4, "coins_min": 45, "coins_max": 90 },
	{ "item_id": &"bar_iron", "min": 1, "max": 3, "coins_min": 40, "coins_max": 80 },
	{ "item_id": &"seed_starfruit", "min": 1, "max": 1, "coins_min": 50, "coins_max": 100 },
]

@export var island_width: int = 26
@export var island_height: int = 18
@export var ground_tint: Color = Color.WHITE
@export var archetype_override: IslandData.IslandArchetype = IslandData.IslandArchetype.FOREST

var island_data: IslandData = null
var island_instance: IslandInstance = null

@onready var _ground_layer: TileMapLayer = $GroundLayer
@onready var _entities: Node2D = $YSortEntities
@onready var _player: PlayerController = $YSortEntities/Player
@onready var _tile_targeter: TileTargeter = $TileTargeter
@onready var _arrival_point: Marker2D = $ArrivalPoint
@onready var _spawn_markers_root: Node2D = $SpawnMarkers
@onready var _clouds_layer: Node2D = $SkyBackdrop/Clouds

var _balloon_sprite: Sprite2D = null
var _balloon_base_y: float = 0.0
var _balloon_time: float = 0.0
var _nodes_by_cell: Dictionary = {} # Vector2i -> ResourceNode
var _soil_layer: TileMapLayer = null
var _farm_controller: FarmLayerController = null
var _placement_controller: PlacementController = null
var _anchor_pedestal: InteractableProp = null
var _anchor_pedestal_sprite: Sprite2D = null
var _wild_creature: SkyCreatureCompanion = null


func hydrate(data: IslandData, instance: IslandInstance) -> void:
	island_data = data
	island_instance = instance
	if is_node_ready():
		_populate_from_instance()


func _ready() -> void:
	_build_sky_clouds()
	_build_island_tiles()
	_build_perimeter_walls()
	_build_return_dock_and_landmarks()

	_player.global_position = _arrival_point.global_position
	_player.tool_action_triggered.connect(_on_player_tool_action)

	_placement_controller = PlacementController.new()
	_placement_controller.name = "PlacementController"
	add_child(_placement_controller)

	_soil_layer = TileMapLayer.new()
	_soil_layer.name = "FarmSoilLayer"
	add_child(_soil_layer)
	move_child(_soil_layer, _ground_layer.get_index() + 1)

	_farm_controller = FarmLayerController.new()
	_farm_controller.name = "FarmLayerController"
	add_child(_farm_controller)
	_farm_controller.setup(_soil_layer, _entities, Rect2i(1, 1, island_width - 2, island_height - 2))

	_tile_targeter.set_player(_player)
	_tile_targeter.set_placement_controller(_placement_controller)
	_tile_targeter.hovered_prompt_changed.connect(func(text: String) -> void: prompt_changed.emit(text))
	_tile_targeter.seed_plant_requested.connect(_on_seed_plant_requested)
	_tile_targeter.crop_harvest_requested.connect(_on_crop_harvest_requested)
	_tile_targeter.resource_interact_requested.connect(_on_resource_interact_requested)
	_tile_targeter.place_item_requested.connect(_on_place_item_requested)
	_tile_targeter.placed_interact_requested.connect(_on_placed_interact_requested)
	_tile_targeter.sky_anchor_use_requested.connect(_on_sky_anchor_use_requested)
	_tile_targeter.eat_food_requested.connect(_on_eat_food_requested)
	_tile_targeter.fishing_requested.connect(func(cell: Vector2i) -> void:
		if FishingUI.is_valid_cloud_cast(_player.get_feet_cell(), cell, island_width, island_height, int(_player.facing)):
			_player.start_fishing_cast(cell)
		else:
			var empty_ids: Array[StringName] = []
			feedback_emitted.emit("Hãy đứng sát rìa đảo và hướng cần câu ra ngoài biển mây!", empty_ids)
	)
	_player.fishing_bite_ready.connect(func() -> void: fishing_requested.emit())
	_player.fishing_status_message.connect(func(msg: String) -> void:
		var empty_ids: Array[StringName] = []
		feedback_emitted.emit(msg, empty_ids)
	)

	if island_instance != null:
		_populate_from_instance()


func _process(delta: float) -> void:
	_balloon_time += delta
	if _balloon_sprite != null:
		_balloon_sprite.position.y = _balloon_base_y + sin(_balloon_time * 2.2) * 2.5
		_balloon_sprite.frame = int(_balloon_time * 4.0) % 2

	for i in range(_clouds_layer.get_child_count()):
		var cloud: Node2D = _clouds_layer.get_child(i) as Node2D
		if cloud != null:
			cloud.position.x += (3.5 + float(i % 3) * 2.0) * delta
			if cloud.position.x > 460.0:
				cloud.position.x = -120.0


func _build_sky_clouds() -> void:
	var cloud_specs: Array[Dictionary] = [
		{ "pos": Vector2(-50, -40), "size": Vector2(72, 16) },
		{ "pos": Vector2(150, -44), "size": Vector2(88, 18) },
		{ "pos": Vector2(-40, 214), "size": Vector2(90, 20) },
		{ "pos": Vector2(210, 224), "size": Vector2(96, 18) },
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
	_ground_layer.modulate = ground_tint

	for y in range(island_height):
		for x in range(island_width):
			var atlas: Vector2i = Vector2i(1, 1)
			if y == 0 and x == 0:
				atlas = Vector2i(0, 0)
			elif y == 0 and x == island_width - 1:
				atlas = Vector2i(2, 0)
			elif y == 0:
				atlas = Vector2i(1, 0)
			elif y == island_height - 1 and x == 0:
				atlas = Vector2i(0, 2)
			elif y == island_height - 1 and x == island_width - 1:
				atlas = Vector2i(2, 2)
			elif y == island_height - 1:
				atlas = Vector2i(1, 2)
			elif x == 0:
				atlas = Vector2i(0, 1)
			elif x == island_width - 1:
				atlas = Vector2i(2, 1)
			else:
				var h: int = (x * 29 + y * 13) % 17
				if h == 0:
					atlas = Vector2i(0, 5)
				elif h == 4:
					atlas = Vector2i(1, 5)
				elif h == 9:
					atlas = Vector2i(5, 5)
			_ground_layer.set_cell(Vector2i(x, y), 0, atlas)


func _build_perimeter_walls() -> void:
	var walls: StaticBody2D = StaticBody2D.new()
	walls.name = "IslandBorderWalls"
	add_child(walls)

	var w: float = float(island_width * GridConstants.TILE_SIZE)
	var h: float = float(island_height * GridConstants.TILE_SIZE)
	var cam: Camera2D = _player.get_node_or_null("Camera2D") as Camera2D
	if cam != null:
		cam.limit_left = -84
		cam.limit_top = -56
		cam.limit_right = int(w) + 84
		cam.limit_bottom = int(h) + 64
	var thickness: float = 16.0

	_add_wall_rect(walls, Vector2(w * 0.5, -thickness * 0.5 + 4.0), Vector2(w + 32.0, thickness))
	_add_wall_rect(walls, Vector2(w * 0.5, h + thickness * 0.5 - 12.0), Vector2(w + 32.0, thickness))
	_add_wall_rect(walls, Vector2(w + thickness * 0.5 - 4.0, h * 0.5), Vector2(thickness, h + 32.0))
	# West side leaves a walkway onto the return Balloon Dock pier (around y = 96)
	var pier_y: float = 96.0
	var top_wall_h: float = pier_y - 12.0
	var bot_wall_start: float = pier_y + 12.0
	var bot_wall_h: float = maxf(16.0, h - bot_wall_start + 16.0)
	_add_wall_rect(walls, Vector2(-thickness * 0.5 + 4.0, top_wall_h * 0.5), Vector2(thickness, top_wall_h))
	_add_wall_rect(walls, Vector2(-thickness * 0.5 + 4.0, bot_wall_start + bot_wall_h * 0.5), Vector2(thickness, bot_wall_h))
	# West pier end-cap and side railings
	_add_wall_rect(walls, Vector2(-48.0, pier_y), Vector2(thickness, 36.0))
	_add_wall_rect(walls, Vector2(-22.0, pier_y - 14.0), Vector2(48.0, 10.0))
	_add_wall_rect(walls, Vector2(-22.0, pier_y + 14.0), Vector2(48.0, 10.0))


func _add_wall_rect(parent: StaticBody2D, pos: Vector2, sz: Vector2) -> void:
	var col: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = sz
	col.shape = shape
	col.position = pos
	parent.add_child(col)


func _build_return_dock_and_landmarks() -> void:
	# West return Balloon Dock Pier
	var pier_sprite: Sprite2D = Sprite2D.new()
	pier_sprite.name = "ReturnPier"
	pier_sprite.texture = BRIDGE_TEXTURE
	pier_sprite.region_enabled = true
	pier_sprite.region_rect = Rect2(32, 0, 48, 16)
	pier_sprite.position = Vector2(-20.0, 96.0)
	pier_sprite.z_index = -1
	add_child(pier_sprite)

	var dock: InteractableProp = InteractableProp.new()
	dock.name = "ReturnBalloonDock"
	dock.prop_id = &"balloon_dock"
	dock.prompt_text = "[Chuột phải] Bến khinh khí cầu — Mở Bản đồ / Về Đảo Nhà (Miễn phí)"
	dock.footprint_size = Vector2i(3, 2)
	dock.position = Vector2(-28.0, 96.0)
	dock.interacted.connect(_on_prop_interacted)
	_entities.add_child(dock)

	var balloon_interact: InteractableProp = InteractableProp.new()
	balloon_interact.name = "BalloonInteractable"
	balloon_interact.prop_id = &"balloon_dock"
	balloon_interact.prompt_text = "[Chuột phải] Lên Khinh khí cầu — Mở Bản đồ / Về Đảo Nhà"
	balloon_interact.footprint_size = Vector2i(3, 4)
	balloon_interact.position = Vector2(-60.0, 88.0)
	balloon_interact.interacted.connect(_on_prop_interacted)
	_entities.add_child(balloon_interact)

	_balloon_sprite = Sprite2D.new()
	_balloon_sprite.name = "MooredBalloon"
	_balloon_sprite.texture = BALLOON_TEXTURE
	_balloon_sprite.hframes = 2
	_balloon_sprite.position = Vector2(-62.0, 74.0)
	_balloon_base_y = _balloon_sprite.position.y
	_entities.add_child(_balloon_sprite)

	if archetype_override == IslandData.IslandArchetype.WILD:
		var note_sign: InteractableProp = InteractableProp.new()
		note_sign.name = "AncientSkyNote"
		note_sign.prop_id = &"sky_note"
		note_sign.prompt_text = "[Chuột phải] Đọc bia gỗ cũ"
		note_sign.feedback_message = "Ghi chú cổ: 'Những hòn đảo mây đi qua rồi lại đi xa — hãy trân trọng mỗi chuyến ghé thăm!'"
		note_sign.footprint_size = Vector2i(1, 1)
		note_sign.position = GridConstants.cell_to_world_center(Vector2i(8, 4))
		var spr: Sprite2D = Sprite2D.new()
		spr.texture = SIGN_TEXTURE
		spr.offset = Vector2(0, -4)
		note_sign.add_child(spr)
		var col: CollisionShape2D = CollisionShape2D.new()
		var shp: RectangleShape2D = RectangleShape2D.new()
		shp.size = Vector2(10, 8)
		col.shape = shp
		note_sign.add_child(col)
		note_sign.interacted.connect(_on_prop_interacted)
		_entities.add_child(note_sign)
	elif archetype_override == IslandData.IslandArchetype.SPECIAL_ANCHORABLE:
		_ensure_anchor_pedestal()


func _ensure_anchor_pedestal() -> void:
	if _anchor_pedestal != null:
		return
	var pedestal: InteractableProp = InteractableProp.new()
	pedestal.name = "SkyAnchorPedestal"
	pedestal.prop_id = &"sky_anchor_pedestal"
	pedestal.prompt_text = "[Chuột phải] Kích hoạt Bệ Neo Trời (cần Neo Trời)"
	pedestal.feedback_message = ""
	pedestal.footprint_size = Vector2i(2, 2)
	pedestal.position = GridConstants.cell_to_world_center(Vector2i(9, 6))
	var pspr: Sprite2D = Sprite2D.new()
	pspr.texture = PEDESTAL_TEX
	pspr.hframes = 2
	pspr.frame = 0
	pspr.offset = Vector2(0, -4)
	pedestal.add_child(pspr)
	_anchor_pedestal_sprite = pspr
	var pcol: CollisionShape2D = CollisionShape2D.new()
	var pshp: RectangleShape2D = RectangleShape2D.new()
	pshp.size = Vector2(16, 12)
	pcol.shape = pshp
	pedestal.add_child(pcol)
	pedestal.interacted.connect(_on_prop_interacted)
	_entities.add_child(pedestal)
	_anchor_pedestal = pedestal


func _populate_from_instance() -> void:
	for node in _nodes_by_cell.values():
		if is_instance_valid(node):
			node.queue_free()
	_nodes_by_cell.clear()

	if island_instance == null:
		return
	if island_data != null and island_data.can_anchor:
		_ensure_anchor_pedestal()

	var markers: Array[Marker2D] = []
	for child in _spawn_markers_root.get_children():
		if child is Marker2D:
			markers.append(child as Marker2D)
	markers.sort_custom(func(a: Marker2D, b: Marker2D) -> bool: return a.name < b.name)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = island_instance.seed
	var max_chests: int = 3 if (archetype_override == IslandData.IslandArchetype.WILD or archetype_override == IslandData.IslandArchetype.FERTILE) else 2
	var spawned_chests: int = 0

	for marker in markers:
		var m_id: String = String(marker.name)
		var kind: ResourceNode.NodeKind = _roll_kind_for_archetype(rng, archetype_override)
		if kind == ResourceNode.NodeKind.CHEST:
			if spawned_chests >= max_chests:
				kind = _chest_fallback_kind(archetype_override)
			else:
				spawned_chests += 1

		var saved: Variant = island_instance.node_states.get(m_id, null)
		if saved is Dictionary and bool(saved.get("depleted", false)):
			continue

		var node: ResourceNode = _create_resource_node(m_id, kind, marker.global_position)
		if saved is Dictionary:
			if bool(saved.get("stump", false)):
				node.convert_to_stump(int(saved.get("hp", 2)))
			elif saved.has("hp"):
				node.hp = clampi(int(saved["hp"]), 1, node.max_hp)
		node.state_changed.connect(_on_resource_node_state_changed)
		node.feedback_requested.connect(_on_resource_feedback)
		_entities.add_child(node)
		_nodes_by_cell[node.get_cell()] = node

	# Even stratified scatter across the expanded island (no clumped trees, no big bare patches)
	var scatter_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	scatter_rng.seed = island_instance.seed ^ 0x5A3C19
	var arrival_cell: Vector2i = GridConstants.world_to_cell(_arrival_point.global_position)
	var pedestal_cell: Vector2i = GridConstants.world_to_cell(_anchor_pedestal.global_position) if _anchor_pedestal != null else Vector2i(-99, -99)
	var extra_placed: int = 0
	var step_x: int = 3
	var step_y: int = 2
	for gy in range(1, island_height - 1, step_y):
		for gx in range(1, island_width - 1, step_x):
			var cx: int = clampi(gx + scatter_rng.randi_range(0, step_x - 1), 1, island_width - 2)
			var cy: int = clampi(gy + scatter_rng.randi_range(0, step_y - 1), 1, island_height - 2)
			var cell: Vector2i = Vector2i(cx, cy)
			if cell.distance_to(arrival_cell) < 2.2 or cell.distance_to(pedestal_cell) < 2.2:
				continue
			if cx <= 1 and abs(cy - 6) <= 1:
				continue
			var kind: ResourceNode.NodeKind = _roll_kind_for_archetype(scatter_rng, archetype_override)
			if kind == ResourceNode.NodeKind.CHEST:
				if spawned_chests >= max_chests:
					kind = _chest_fallback_kind(archetype_override)
				else:
					spawned_chests += 1
			var min_dist: float = 2.1 if kind == ResourceNode.NodeKind.TREE else 1.4
			var too_close: bool = false
			for existing_cell in _nodes_by_cell.keys():
				var ec: Vector2i = existing_cell as Vector2i
				var existing_node: ResourceNode = _nodes_by_cell[ec] as ResourceNode
				var req_d: float = min_dist
				if existing_node != null and existing_node.node_kind == ResourceNode.NodeKind.TREE and kind == ResourceNode.NodeKind.TREE:
					req_d = 2.3
				if ec.distance_to(cell) < req_d:
					too_close = true
					break
			if too_close:
				continue
			extra_placed += 1
			var m_id: String = "extra_%02d" % extra_placed
			var saved: Variant = island_instance.node_states.get(m_id, null)
			if saved is Dictionary and bool(saved.get("depleted", false)):
				continue
			var node: ResourceNode = _create_resource_node(m_id, kind, GridConstants.cell_to_world_center(cell))
			if saved is Dictionary:
				if bool(saved.get("stump", false)):
					node.convert_to_stump(int(saved.get("hp", 2)))
				elif saved.has("hp"):
					node.hp = clampi(int(saved["hp"]), 1, node.max_hp)
			node.state_changed.connect(_on_resource_node_state_changed)
			node.feedback_requested.connect(_on_resource_feedback)
			_entities.add_child(node)
			_nodes_by_cell[cell] = node

	if _placement_controller != null:
		var area: Rect2i = Rect2i(1, 1, island_width - 2, island_height - 2)
		_placement_controller.setup(_entities, self, area, island_instance, _is_cell_blocked_for_placement)
	_sync_anchored_farming()
	_refresh_pedestal_prompt()
	_spawn_seeded_monsters()
	_spawn_wild_sky_creature()


func _spawn_wild_sky_creature() -> void:
	if _wild_creature != null and is_instance_valid(_wild_creature):
		_wild_creature.queue_free()
		_wild_creature = null
	if island_instance == null or island_data == null:
		return
	# Wild sky creatures visit Tier 2+ islands or any permanently ANCHORED island
	if island_data.required_balloon_tier < 2 and not _is_anchored():
		return
	var sp: String = IslandManager.get_wild_creature_species_for_island(island_data.island_id)
	if sp.is_empty() or IslandManager.has_sky_creature_species(sp):
		return
	IslandManager.record_sky_creature_discovered(sp)
	var pos: Vector2 = GridConstants.cell_to_world_center(Vector2i(island_width - 5, 5))
	var wild: SkyCreatureCompanion = SkyCreatureCompanion.new()
	wild.name = "WildSkyCreature_%s" % sp
	wild.setup_wild(sp, pos)
	wild.interacted.connect(func(_pid: StringName, _msg: String) -> void:
		_on_wild_sky_creature_interacted(sp)
	)
	_entities.add_child(wild)
	_wild_creature = wild


func _on_wild_sky_creature_interacted(sp: String) -> void:
	var held_id: StringName = InventoryManager.get_selected_hotbar_item_id()
	if held_id != &"item_wind_chime" and InventoryManager.count_item(&"item_wind_chime") < 1:
		AudioManager.play_sfx(&"error")
		_emit_feedback("Cần chế tạo và mang theo Chuông Gió Mây để dụ sinh vật mây này về Đảo Nhà!")
		return
	var res: Dictionary = IslandManager.lure_sky_creature(sp)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx(&"pickup")
		if _wild_creature != null and is_instance_valid(_wild_creature):
			_wild_creature.queue_free()
			_wild_creature = null
		_emit_feedback(String(res.get("message", "")))
	else:
		AudioManager.play_sfx(&"error")
		_emit_feedback(String(res.get("reason", "")))


func _spawn_seeded_monsters() -> void:
	if island_instance == null or island_data == null:
		return
	# Anchored islands become peaceful safe farms with no hostile monsters
	if _is_anchored():
		return

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(island_instance.seed) ^ 0x4D4F4E
	var count: int = rng.randi_range(2, 3)
	var species: String = SkyMonster.get_species_for_island(island_data.island_id)
	var bounds: Rect2 = Rect2(
		24.0,
		24.0,
		float(island_width * GridConstants.TILE_SIZE) - 48.0,
		float(island_height * GridConstants.TILE_SIZE) - 48.0
	)
	var cur_day: int = TimeManager.day if TimeManager != null else 1
	var arrival_pos: Vector2 = _arrival_point.global_position if _arrival_point != null else Vector2(48.0, 48.0)

	for i in range(count):
		var m_id: String = "monster_%02d" % i
		var saved: Variant = island_instance.node_states.get(m_id, null)
		if saved is Dictionary and bool(saved.get("depleted", false)) and int(saved.get("day", cur_day)) == cur_day:
			# Advance RNG deterministically so later monsters keep exact positions
			rng.randf()
			rng.randf()
			continue

		var pos: Vector2 = Vector2(
			rng.randf_range(bounds.position.x + 24.0, bounds.end.x - 24.0),
			rng.randf_range(bounds.position.y + 16.0, bounds.end.y - 16.0)
		)
		# Keep spawn safely away from the Balloon Dock arrival point so players never get spawn-hit
		if pos.distance_to(arrival_pos) < 64.0:
			pos.x = clampf(bounds.end.x - 42.0, bounds.position.x, bounds.end.x)

		var mon: SkyMonster = SkyMonster.new()
		mon.name = "SkyMonster_%02d" % i
		mon.setup(m_id, species, pos, bounds, _player)
		mon.defeated.connect(_on_monster_defeated)
		_entities.add_child(mon)


func _on_monster_defeated(monster_node_id: String, _species: String, drop_msg: String, drop_ids: Array[StringName]) -> void:
	if island_instance != null and not monster_node_id.is_empty():
		var cur_day: int = TimeManager.day if TimeManager != null else 1
		island_instance.node_states[monster_node_id] = { "depleted": true, "day": cur_day }
	_emit_feedback(drop_msg, drop_ids)


func _is_anchored() -> bool:
	return island_instance != null and island_instance.state == IslandInstance.IslandState.ANCHORED


func _sync_anchored_farming() -> void:
	if _farm_controller == null:
		return
	if _is_anchored():
		_farm_controller.import_plots_dict(island_instance.farm_plots)
		# Clean up any legacy tilled plots inside the 3x3 sanctuary zone around the Sky Anchor
		if _anchor_pedestal != null and is_instance_valid(_anchor_pedestal):
			var ped_cell: Vector2i = GridConstants.world_to_cell(_anchor_pedestal.position)
			var cleaned: bool = false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var c: Vector2i = ped_cell + Vector2i(dx, dy)
					if _farm_controller.get_plot(c) != null:
						_farm_controller.try_untill(c)
						cleaned = true
			if cleaned:
				island_instance.farm_plots = _farm_controller.export_plots_dict()
		if TimeManager.current_weather == TimeManager.WeatherType.RAIN:
			_farm_controller.water_all_tilled_plots()
			island_instance.farm_plots = _farm_controller.export_plots_dict()
		_tile_targeter.set_farm_controller(_farm_controller)
	else:
		_tile_targeter.set_farm_controller(null)


func _save_farm_plots() -> void:
	if island_instance != null and _farm_controller != null:
		island_instance.farm_plots = _farm_controller.export_plots_dict()


func _refresh_pedestal_prompt() -> void:
	if _anchor_pedestal == null or island_instance == null:
		return
	var is_anchored: bool = island_instance.state == IslandInstance.IslandState.ANCHORED
	if is_anchored:
		_anchor_pedestal.prompt_text = "[Chuột phải] Bệ Neo Trời (Đã neo vĩnh viễn!)"
	else:
		_anchor_pedestal.prompt_text = "[Chuột phải] Kích hoạt Bệ Neo Trời (cần Neo Trời)"
	if _anchor_pedestal_sprite != null:
		_anchor_pedestal_sprite.frame = 1 if is_anchored else 0


func _is_cell_blocked_for_placement(cell: Vector2i) -> bool:
	if _is_cell_blocked_by_resource_or_prop(cell):
		return true
	if _farm_controller != null:
		var plot: FarmPlotData = _farm_controller.get_plot(cell)
		if plot != null and plot.tilled:
			return true
	return false


func _is_cell_blocked_by_resource_or_prop(cell: Vector2i) -> bool:
	if _anchor_pedestal != null and is_instance_valid(_anchor_pedestal):
		var ped_cell: Vector2i = GridConstants.world_to_cell(_anchor_pedestal.position)
		if absi(cell.x - ped_cell.x) <= 1 and absi(cell.y - ped_cell.y) <= 1:
			return true
	for raw_node in _nodes_by_cell.values():
		var rn: ResourceNode = raw_node as ResourceNode
		if rn != null and is_instance_valid(rn) and rn.covers_cell(cell):
			return true
	for node in get_tree().get_nodes_in_group("interactable"):
		var prop: InteractableProp = node as InteractableProp
		if prop != null and prop.covers_cell(cell):
			return true
	return false


static func roll_kind_deterministic(seed_val: int, marker_index: int, arch: IslandData.IslandArchetype) -> ResourceNode.NodeKind:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val
	var last_kind: ResourceNode.NodeKind = ResourceNode.NodeKind.TREE
	for _i in range(marker_index + 1):
		last_kind = _roll_kind_for_archetype(rng, arch)
	return last_kind


static func _chest_fallback_kind(arch: IslandData.IslandArchetype) -> ResourceNode.NodeKind:
	match arch:
		IslandData.IslandArchetype.FOREST, IslandData.IslandArchetype.FERTILE, IslandData.IslandArchetype.WILD:
			return ResourceNode.NodeKind.MUSHROOM
		IslandData.IslandArchetype.GOLD:
			return ResourceNode.NodeKind.GOLD_ORE
		_:
			return ResourceNode.NodeKind.STONE


static func _roll_kind_for_archetype(rng: RandomNumberGenerator, arch: IslandData.IslandArchetype) -> ResourceNode.NodeKind:
	var r: int = rng.randi_range(1, 100)
	match arch:
		IslandData.IslandArchetype.FOREST:
			if r <= 58:
				return ResourceNode.NodeKind.TREE
			if r <= 85:
				return ResourceNode.NodeKind.MUSHROOM
			if r <= 97:
				return ResourceNode.NodeKind.STONE
			return ResourceNode.NodeKind.CHEST
		IslandData.IslandArchetype.STONE_IRON:
			if r <= 21:
				return ResourceNode.NodeKind.STONE
			if r <= 39:
				return ResourceNode.NodeKind.LARGE_STONE
			if r <= 60:
				return ResourceNode.NodeKind.IRON_ORE
			if r <= 78:
				return ResourceNode.NodeKind.LARGE_IRON_ORE
			if r <= 88:
				return ResourceNode.NodeKind.COAL_ORE
			if r <= 97:
				return ResourceNode.NodeKind.LARGE_COAL_ORE
			return ResourceNode.NodeKind.CHEST
		IslandData.IslandArchetype.FERTILE:
			if r <= 6:
				return ResourceNode.NodeKind.CHEST
			if r <= 52:
				return ResourceNode.NodeKind.MUSHROOM
			if r <= 88:
				return ResourceNode.NodeKind.TREE
			return ResourceNode.NodeKind.STONE
		IslandData.IslandArchetype.GOLD:
			if r <= 30:
				return ResourceNode.NodeKind.GOLD_ORE
			if r <= 52:
				return ResourceNode.NodeKind.LARGE_GOLD_ORE
			if r <= 70:
				return ResourceNode.NodeKind.IRON_ORE
			if r <= 84:
				return ResourceNode.NodeKind.COAL_ORE
			if r <= 96:
				return ResourceNode.NodeKind.STONE
			return ResourceNode.NodeKind.CHEST
		IslandData.IslandArchetype.WILD:
			if r <= 7:
				return ResourceNode.NodeKind.CHEST
			if r <= 52:
				return ResourceNode.NodeKind.TREE
			if r <= 78:
				return ResourceNode.NodeKind.MUSHROOM
			if r <= 92:
				return ResourceNode.NodeKind.STONE
			return ResourceNode.NodeKind.COAL_ORE
		IslandData.IslandArchetype.SPECIAL_ANCHORABLE:
			if r <= 15:
				return ResourceNode.NodeKind.CRYSTAL
			if r <= 24:
				return ResourceNode.NodeKind.LARGE_CRYSTAL
			if r <= 46:
				return ResourceNode.NodeKind.TREE
			if r <= 64:
				return ResourceNode.NodeKind.STONE
			if r <= 78:
				return ResourceNode.NodeKind.IRON_ORE
			if r <= 90:
				return ResourceNode.NodeKind.COAL_ORE
			if r <= 97:
				return ResourceNode.NodeKind.MUSHROOM
			return ResourceNode.NodeKind.CHEST
		_:
			return ResourceNode.NodeKind.TREE


func _create_resource_node(m_id: String, kind: ResourceNode.NodeKind, world_pos: Vector2) -> ResourceNode:
	var node: ResourceNode = ResourceNode.new()
	node.marker_id = m_id
	node.node_kind = kind
	node.position = GridConstants.cell_to_world_center(GridConstants.world_to_cell(world_pos))

	match kind:
		ResourceNode.NodeKind.TREE:
			node.display_name = "Cây sồi"
			node.max_hp = 3
			node.hp = 3
			node.required_tool_id = &"tool_axe"
			node.drop_item_id = &"material_wood"
			node.drop_min = 2
			node.drop_max = 4
			node.hit_color = Color(0.84, 0.66, 0.42)
			node.setup_visual(PROPS_TEXTURE, Rect2(16, 0, 32, 32), Vector2(0, -12), Vector2(12, 8))
		ResourceNode.NodeKind.STONE:
			node.display_name = "Đá tảng"
			node.max_hp = 3
			node.hp = 3
			node.required_tool_id = &"tool_pickaxe"
			node.drop_item_id = &"material_stone"
			node.drop_min = 2
			node.drop_max = 3
			node.hit_color = Color(0.80, 0.82, 0.85)
			node.setup_visual(ROCK_STONE_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
		ResourceNode.NodeKind.LARGE_STONE:
			node.display_name = "Tảng đá lớn"
			node.max_hp = 5
			node.hp = 5
			node.required_tool_id = &"tool_pickaxe"
			node.drop_item_id = &"material_stone"
			node.drop_min = 3
			node.drop_max = 5
			node.hit_color = Color(0.82, 0.84, 0.86)
			node.setup_visual(LARGE_STONE_TEX, Rect2(), Vector2(0, -4), Vector2(16, 12))
		ResourceNode.NodeKind.COAL_ORE:
			node.display_name = "Mỏ than"
			node.max_hp = 3
			node.hp = 3
			node.required_tool_id = &"tool_pickaxe"
			node.drop_item_id = &"ore_coal"
			node.drop_min = 1
			node.drop_max = 3
			node.hit_color = Color(0.50, 0.52, 0.58)
			node.setup_visual(ORE_COAL_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
		ResourceNode.NodeKind.LARGE_COAL_ORE:
			node.display_name = "Khối than lớn"
			node.max_hp = 5
			node.hp = 5
			node.required_tool_id = &"tool_pickaxe"
			node.drop_item_id = &"ore_coal"
			node.drop_min = 2
			node.drop_max = 4
			node.hit_color = Color(0.46, 0.48, 0.54)
			node.setup_visual(LARGE_COAL_TEX, Rect2(), Vector2(0, -4), Vector2(16, 12))
		ResourceNode.NodeKind.IRON_ORE:
			node.display_name = "Mạch quặng sắt"
			node.max_hp = 4
			node.hp = 4
			node.required_tool_id = &"tool_pickaxe"
			node.drop_item_id = &"ore_iron"
			node.drop_min = 1
			node.drop_max = 3
			node.hit_color = Color(0.84, 0.72, 0.60)
			node.setup_visual(ORE_IRON_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
		ResourceNode.NodeKind.LARGE_IRON_ORE:
			node.display_name = "Mỏ sắt lớn"
			node.max_hp = 6
			node.hp = 6
			node.required_tool_id = &"tool_pickaxe"
			node.drop_item_id = &"ore_iron"
			node.drop_min = 3
			node.drop_max = 5
			node.hit_color = Color(0.88, 0.74, 0.56)
			node.setup_visual(LARGE_IRON_TEX, Rect2(), Vector2(0, -4), Vector2(16, 12))
		ResourceNode.NodeKind.GOLD_ORE:
			node.display_name = "Mạch quặng vàng"
			node.max_hp = 5
			node.hp = 5
			node.required_tool_id = &"tool_pickaxe"
			node.required_tool_tier = 2
			node.drop_item_id = &"ore_gold"
			node.drop_min = 2
			node.drop_max = 2
			node.hit_color = Color(0.98, 0.84, 0.36)
			node.setup_visual(ORE_GOLD_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
		ResourceNode.NodeKind.LARGE_GOLD_ORE:
			node.display_name = "Mỏ vàng lớn"
			node.max_hp = 8
			node.hp = 8
			node.required_tool_id = &"tool_pickaxe"
			node.required_tool_tier = 2
			node.drop_item_id = &"ore_gold"
			node.drop_min = 4
			node.drop_max = 4
			node.hit_color = Color(1.0, 0.88, 0.42)
			node.setup_visual(LARGE_GOLD_TEX, Rect2(), Vector2(0, -4), Vector2(16, 12))
		ResourceNode.NodeKind.CRYSTAL:
			node.display_name = "Cụm Tinh Thể Tím"
			node.max_hp = 4
			node.hp = 4
			node.required_tool_id = &"tool_pickaxe"
			node.drop_item_id = &"crystal_amethyst"
			node.drop_min = 1
			node.drop_max = 2
			node.hit_color = Color(0.76, 0.58, 0.96)
			node.setup_visual(CRYSTAL_TEX, Rect2(), Vector2(0, -3), Vector2(12, 10))
		ResourceNode.NodeKind.LARGE_CRYSTAL:
			node.display_name = "Khối Tinh Thể Tím Lớn"
			node.max_hp = 6
			node.hp = 6
			node.required_tool_id = &"tool_pickaxe"
			node.drop_item_id = &"crystal_amethyst"
			node.drop_min = 2
			node.drop_max = 4
			node.hit_color = Color(0.80, 0.62, 0.98)
			node.setup_visual(LARGE_CRYSTAL_TEX, Rect2(), Vector2(0, -4), Vector2(16, 12))
		ResourceNode.NodeKind.MUSHROOM:
			node.display_name = "Nấm rừng"
			node.max_hp = 1
			node.hp = 1
			node.drop_item_id = &"forage_mushroom"
			node.drop_min = 1
			node.drop_max = 2
			node.hit_color = Color(0.84, 0.56, 0.54)
			var m_rng: RandomNumberGenerator = RandomNumberGenerator.new()
			m_rng.seed = (island_instance.seed if island_instance != null else 1) ^ m_id.hash()
			if archetype_override == IslandData.IslandArchetype.FERTILE:
				var f_roll: int = m_rng.randi_range(1, 100)
				if f_roll <= 22:
					node.bonus_item_id = &"seed_starfruit"
					node.bonus_count = 1
				elif f_roll <= 62:
					var fertile_seeds: Array[StringName] = [&"seed_pumpkin", &"seed_potato", &"seed_carrot"]
					node.bonus_item_id = fertile_seeds[m_rng.randi_range(0, fertile_seeds.size() - 1)]
					node.bonus_count = 1
			elif m_rng.randi_range(1, 100) <= 45:
				var wild_seeds: Array[StringName] = [&"seed_turnip", &"seed_carrot", &"seed_potato"]
				node.bonus_item_id = wild_seeds[m_rng.randi_range(0, wild_seeds.size() - 1)]
				node.bonus_count = 1
			node.setup_visual(MUSHROOM_TEX, Rect2(), Vector2(0, -2), Vector2(10, 8))
		ResourceNode.NodeKind.CHEST:
			node.display_name = "Rương kho báu nhỏ"
			node.max_hp = 1
			node.hp = 1
			var c_rng: RandomNumberGenerator = RandomNumberGenerator.new()
			c_rng.seed = (island_instance.seed if island_instance != null else 1) ^ m_id.hash()
			var loot_table: Array[Dictionary] = CHEST_LOOT_TABLE
			var cur_island_id: StringName = island_data.island_id if island_data != null else &""
			if cur_island_id == &"ancient_ruins_island":
				loot_table = [
					{ "item_id": &"rare_ancient_relic", "min": 1, "max": 1, "coins_min": 55, "coins_max": 95 },
					{ "item_id": &"ore_gold", "min": 2, "max": 4, "coins_min": 45, "coins_max": 80 },
				]
			elif cur_island_id == &"frost_spire_island":
				loot_table = [
					{ "item_id": &"rare_frost_gem", "min": 1, "max": 1, "coins_min": 60, "coins_max": 100 },
					{ "item_id": &"crystal_amethyst", "min": 2, "max": 3, "coins_min": 45, "coins_max": 85 },
				]
			elif cur_island_id == &"sakura_sanctuary_island":
				loot_table = [
					{ "item_id": &"rare_sakura_blossom", "min": 1, "max": 2, "coins_min": 50, "coins_max": 90 },
					{ "item_id": &"seed_starfruit", "min": 1, "max": 2, "coins_min": 40, "coins_max": 75 },
				]
			elif archetype_override == IslandData.IslandArchetype.FERTILE:
				loot_table = FERTILE_CHEST_LOOT_TABLE
			elif archetype_override == IslandData.IslandArchetype.GOLD:
				loot_table = GOLD_CHEST_LOOT_TABLE
			var entry: Dictionary = loot_table[c_rng.randi_range(0, loot_table.size() - 1)]
			node.drop_item_id = entry["item_id"]
			node.drop_min = int(entry["min"])
			node.drop_max = int(entry["max"])
			node.loot_coins = c_rng.randi_range(int(entry["coins_min"]), int(entry["coins_max"]))
			node.hit_color = Color(1.0, 0.88, 0.44)
			node.setup_visual(CHEST_TEXTURE, Rect2(0, 0, 32, 32), Vector2(0, -10), Vector2(14, 12))

	return node


func _on_resource_node_state_changed(m_id: String, new_hp: int, depleted: bool, is_stump: bool) -> void:
	if island_instance == null:
		return
	if island_data != null and island_data.can_anchor:
		_ensure_anchor_pedestal()
	island_instance.node_states[m_id] = {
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


func _emit_feedback(message: String, item_ids: Array[StringName] = []) -> void:
	if not message.is_empty():
		feedback_emitted.emit(message, item_ids)


func _on_resource_feedback(message: String, world_pos: Vector2, accent_color: Color, item_ids: Array[StringName]) -> void:
	var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
	fx.accent_color = accent_color
	fx.global_position = world_pos
	add_child(fx)
	_emit_feedback(message, item_ids)


func _on_prop_interacted(prop_id: StringName, message: String) -> void:
	if prop_id == &"balloon_dock":
		dock_map_requested.emit()
		return
	if prop_id == &"sky_anchor_pedestal":
		_try_activate_sky_anchor()
		return
	_emit_feedback(message)


func _try_activate_sky_anchor() -> void:
	if island_instance == null:
		return
	if island_data != null and island_data.can_anchor:
		_ensure_anchor_pedestal()
	if island_instance.state == IslandInstance.IslandState.ANCHORED:
		_emit_feedback("Hòn đảo này đã được Neo Trời vĩnh viễn! Bạn có thể trồng trọt, đặt công trình & trang trí tại đây.")
		return
	if island_data == null or not island_data.can_anchor:
		_emit_feedback("Đảo thường không hỗ trợ Neo trời.")
		return
	if InventoryManager.count_item(&"sky_anchor") <= 0:
		_emit_feedback("Cần có Neo Trời trong túi đồ (chế tạo tại Bàn chế tạo) để neo đảo này!")
		return

	var res: Dictionary = IslandManager.anchor_island(island_instance.instance_id)
	if not bool(res.get("ok", false)):
		_emit_feedback(String(res.get("reason", "Không thể neo đảo.")))
		return

	InventoryManager.remove_item(&"sky_anchor", 1)
	AudioManager.play_sfx(&"anchor")
	_sync_anchored_farming()
	_refresh_pedestal_prompt()
	for node in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(node):
			node.queue_free()
	var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
	fx.accent_color = Color(0.84, 0.64, 1.0)
	fx.global_position = _anchor_pedestal.global_position if _anchor_pedestal != null else _player.global_position
	add_child(fx)
	var items: Array[StringName] = [&"sky_anchor"]
	_emit_feedback("Đã kích hoạt Neo Trời! %s giờ đã neo vĩnh viễn — có thể trồng trọt, xây dựng & trang trí!" % island_data.display_name, items)


func _on_player_tool_action(tool_id: StringName, target_cell: Vector2i) -> void:
	if (tool_id == &"tool_pickaxe" or tool_id == &"tool_axe") and _placement_controller != null and _placement_controller.has_placed_at(target_cell):
		var rem: Dictionary = _placement_controller.try_remove(target_cell)
		if bool(rem.get("ok", false)):
			AudioManager.play_sfx(&"pickup")
			var fx_rem: ToolFeedbackEffect = ToolFeedbackEffect.new()
			fx_rem.accent_color = Color(0.92, 0.82, 0.62)
			fx_rem.global_position = GridConstants.cell_to_world_center(target_cell)
			add_child(fx_rem)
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

	if _is_anchored() and _farm_controller != null:
		if tool_id == &"tool_hoe":
			if _is_cell_blocked_by_resource_or_prop(target_cell) or (_placement_controller != null and _placement_controller.has_placed_at(target_cell)):
				_emit_feedback("Ô này đang có vật cản, không thể cuốc đất.")
				return
			var till_res: Dictionary = _farm_controller.try_till(target_cell)
			if bool(till_res.get("ok", false)):
				if TimeManager.current_weather == TimeManager.WeatherType.RAIN:
					_farm_controller.try_water(target_cell)
				_save_farm_plots()
				var fx_t: ToolFeedbackEffect = ToolFeedbackEffect.new()
				fx_t.accent_color = Color(0.76, 0.56, 0.36)
				fx_t.global_position = GridConstants.cell_to_world_center(target_cell)
				add_child(fx_t)
			_emit_feedback(String(till_res.get("message", "")))
			return
		elif tool_id == &"tool_watering_can":
			var w_res: Dictionary = _farm_controller.try_water(target_cell)
			if bool(w_res.get("ok", false)):
				_save_farm_plots()
				var fx_w: ToolFeedbackEffect = ToolFeedbackEffect.new()
				fx_w.accent_color = Color(0.45, 0.78, 0.96)
				fx_w.global_position = GridConstants.cell_to_world_center(target_cell)
				add_child(fx_w)
			_emit_feedback(String(w_res.get("message", "")))
			return
		elif tool_id == &"tool_pickaxe":
			var u_res: Dictionary = _farm_controller.try_untill(target_cell)
			if bool(u_res.get("ok", false)):
				_save_farm_plots()
				var fx_u: ToolFeedbackEffect = ToolFeedbackEffect.new()
				fx_u.accent_color = Color(0.78, 0.84, 0.90)
				fx_u.global_position = GridConstants.cell_to_world_center(target_cell)
				add_child(fx_u)
				_emit_feedback(String(u_res.get("message", "")))
				return

	var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
	fx.global_position = GridConstants.cell_to_world_center(target_cell)
	add_child(fx)


func _on_seed_plant_requested(seed_item_id: StringName, slot_index: int, target_cell: Vector2i) -> void:
	if not _is_anchored() or _farm_controller == null:
		_emit_feedback("Cần Neo Trời hòn đảo này trước khi trồng trọt!")
		return
	var res: Dictionary = _farm_controller.try_plant(target_cell, seed_item_id, slot_index)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx(&"plant")
		_save_farm_plots()
		var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
		fx.accent_color = Color(0.54, 0.86, 0.44)
		fx.global_position = GridConstants.cell_to_world_center(target_cell)
		add_child(fx)
		var items: Array[StringName] = [seed_item_id]
		_emit_feedback(String(res["message"]), items)
	else:
		_emit_feedback(String(res.get("message", "")))


func _on_crop_harvest_requested(target_cell: Vector2i) -> void:
	if not _is_anchored() or _farm_controller == null:
		return
	var res: Dictionary = _farm_controller.try_harvest(target_cell)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx(&"harvest")
		_save_farm_plots()
		var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
		fx.accent_color = Color(0.98, 0.84, 0.36)
		fx.global_position = GridConstants.cell_to_world_center(target_cell)
		add_child(fx)
		var out_id: StringName = StringName(res.get("item_id", &""))
		var items: Array[StringName] = []
		if out_id != &"":
			items.append(out_id)
		_emit_feedback(String(res["message"]), items)
	else:
		_emit_feedback(String(res.get("message", "")))


func _on_resource_interact_requested(node: ResourceNode) -> void:
	if node == null or not is_instance_valid(node):
		return
	var res: Dictionary = node.open_chest()
	if not bool(res.get("ok", false)):
		_emit_feedback(String(res.get("message", "")))


func _on_place_item_requested(item_id: StringName, slot_index: int, target_cell: Vector2i) -> void:
	if _placement_controller == null:
		return
	var res: Dictionary = _placement_controller.try_place(target_cell, item_id, slot_index, _player.get_feet_cell())
	if bool(res.get("ok", false)):
		var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
		fx.accent_color = Color(0.86, 0.94, 0.68)
		fx.global_position = GridConstants.cell_to_world_center(target_cell)
		add_child(fx)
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
			var fx_a: ToolFeedbackEffect = ToolFeedbackEffect.new()
			fx_a.accent_color = Color(1.0, 0.90, 0.44)
			fx_a.global_position = GridConstants.cell_to_world_center(target_cell)
			add_child(fx_a)
			var out_id: StringName = StringName(a_res.get("item_id", &""))
			var ids: Array[StringName] = []
			if out_id != &"":
				ids.append(out_id)
			_emit_feedback(a_msg, ids)
		elif bool(a_res.get("started", false)):
			AudioManager.play_sfx(&"ui_click")
			var fx_s: ToolFeedbackEffect = ToolFeedbackEffect.new()
			fx_s.accent_color = Color(0.86, 0.94, 0.68)
			fx_s.global_position = GridConstants.cell_to_world_center(target_cell)
			add_child(fx_s)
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
		var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
		fx.accent_color = Color(0.92, 0.82, 0.62)
		fx.global_position = GridConstants.cell_to_world_center(target_cell)
		add_child(fx)
		var rem_id: StringName = StringName(rem.get("item_id", &""))
		var items: Array[StringName] = []
		if rem_id != &"":
			items.append(rem_id)
		_emit_feedback(String(rem["message"]), items)
	else:
		_emit_feedback(String(rem.get("message", "")))


func _on_sky_anchor_use_requested(_slot_index: int) -> void:
	_try_activate_sky_anchor()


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
