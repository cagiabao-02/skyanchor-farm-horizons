class_name HomeExpansionIsland
extends Node2D
## Dedicated 26x16 expansion island scene for Home Island bridges:
## - "home_west_workshop" (Đảo Phía Tây): full farming + building/decor yard (east bridge back to Home).
## - "home_south_garden" (Đảo Phía Nam): full farming + building/decor yard (north bridge back to Home).

signal prompt_changed(prompt_text: String)
signal feedback_emitted(message: String, item_ids: Array[StringName])
signal storage_requested(chest_id: String)
signal crafting_requested(station: RecipeData.StationType)
signal fishing_requested()
signal bridge_travel_requested(target_instance_id: String, dest_name: String)
signal cavern_entrance_requested()

const ISLAND_WIDTH: int = 26
const ISLAND_HEIGHT: int = 16
const GARDEN_FARM_RECT: Rect2i = Rect2i(1, 1, ISLAND_WIDTH - 2, ISLAND_HEIGHT - 2)
const HILLS_TEXTURE: Texture2D = preload("res://assets/tilesets/hills.png")
const BRIDGE_TEXTURE: Texture2D = preload("res://assets/tilesets/wood_bridge.png")
const SIGN_TEXTURE: Texture2D = preload("res://assets/sprites/buildings/wooden_sign.png")
const CAVERN_ENTRANCE_TEX: Texture2D = preload("res://assets/sprites/buildings/cavern_entrance.png")
const SOUTH_PORTAL_CELL: Vector2i = Vector2i(13, 12)
const PANEL_WOOD_TEX: Texture2D = preload("res://assets/ui/panels/panel_wood_main.png")
const PANEL_INNER_TEX: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")
const BTN_WOOD_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const BTN_WOOD_LIGHT_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const PENCIL_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_pencil.png")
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
var _name_sign_prop: InteractableProp = null
var _name_sign_cell: Vector2i = Vector2i.ZERO
var _rename_layer: CanvasLayer = null
var _rename_overlay: Control = null
var _rename_panel: PanelContainer = null
var _view_box: VBoxContainer = null
var _view_name_label: Label = null
var _edit_box: VBoxContainer = null
var _rename_input: LineEdit = null
var _rename_open: bool = false


func configure(instance_id: String) -> void:
	expansion_instance_id = instance_id


func _is_garden_mode() -> bool:
	return expansion_instance_id == "home_south_garden"


func _ready() -> void:
	_build_sky_clouds()
	_build_island_tiles()
	_build_perimeter_walls()
	_build_return_bridge()
	_build_name_sign()
	_build_south_sky_tower_portal()
	_build_rename_dialog()
	_build_farm_controller()
	_build_placement_controller()
	_spawn_expansion_resources()

	var spawn_x: float = float(ISLAND_WIDTH * GridConstants.TILE_SIZE) * 0.5 if _is_garden_mode() else float(ISLAND_WIDTH * GridConstants.TILE_SIZE) - 28.0
	var spawn_y: float = 32.0 if _is_garden_mode() else float(ISLAND_HEIGHT * GridConstants.TILE_SIZE) * 0.5
	_player.global_position = Vector2(spawn_x, spawn_y)
	_player.tool_action_triggered.connect(_on_player_tool_action)

	_tile_targeter.set_player(_player)
	_tile_targeter.set_farm_controller(_farm_controller)
	_tile_targeter.set_placement_controller(_placement_controller)
	_tile_targeter.hovered_prompt_changed.connect(func(text: String) -> void: prompt_changed.emit(text))
	_tile_targeter.seed_plant_requested.connect(_on_seed_plant_requested)
	_tile_targeter.crop_harvest_requested.connect(_on_crop_harvest_requested)
	_tile_targeter.place_item_requested.connect(_on_place_item_requested)
	_tile_targeter.placed_interact_requested.connect(_on_placed_interact_requested)
	_tile_targeter.resource_interact_requested.connect(_on_resource_interact_requested)
	_tile_targeter.sky_anchor_use_requested.connect(_on_sky_anchor_use_requested)
	_tile_targeter.eat_food_requested.connect(_on_eat_food_requested)
	_tile_targeter.fishing_requested.connect(func(cell: Vector2i) -> void:
		if FishingUI.is_valid_cloud_cast(_player.get_feet_cell(), cell, ISLAND_WIDTH, ISLAND_HEIGHT, int(_player.facing)):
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
		spr.position = Vector2(mid_x, -16.0)
		prop.position = Vector2(mid_x, -2.0)
		prop.footprint_size = Vector2i(2, 1)
	else:
		spr.region_rect = Rect2(32, 0, 48, 16)
		spr.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 18.0, mid_y)
		prop.position = Vector2(float(ISLAND_WIDTH * GridConstants.TILE_SIZE) + 6.0, mid_y)
		prop.footprint_size = Vector2i(1, 2)

	add_child(spr)
	var home_preview: Node = get_node_or_null("HomePreviewLayer")
	var target_idx: int = (home_preview.get_index() + 1) if home_preview != null else (_ground_layer.get_index() + 1)
	move_child(spr, target_idx)
	prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(prop)


func _build_name_sign() -> void:
	_name_sign_cell = Vector2i(15, 1) if _is_garden_mode() else Vector2i(ISLAND_WIDTH - 2, 6)
	var sign_pos: Vector2 = GridConstants.cell_to_world_center(_name_sign_cell)

	var body: StaticBody2D = StaticBody2D.new()
	body.name = "IslandNameSignBody"
	body.position = sign_pos
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = SIGN_TEXTURE
	spr.offset = Vector2(0.0, -3.0)
	body.add_child(spr)
	var col: CollisionShape2D = CollisionShape2D.new()
	var shp: RectangleShape2D = RectangleShape2D.new()
	shp.size = Vector2(12.0, 10.0)
	col.shape = shp
	body.add_child(col)
	_entities.add_child(body)

	_name_sign_prop = InteractableProp.new()
	_name_sign_prop.name = "IslandNameSignProp"
	_name_sign_prop.prop_id = &"island_name_sign"
	_name_sign_prop.footprint_size = Vector2i(1, 1)
	_name_sign_prop.position = sign_pos
	_name_sign_prop.interacted.connect(_on_prop_interacted)
	_entities.add_child(_name_sign_prop)
	_refresh_name_sign_prompt()


func _refresh_name_sign_prompt() -> void:
	if _name_sign_prop == null:
		return
	var current_name: String = IslandManager.get_expansion_display_name(expansion_instance_id)
	_name_sign_prop.prompt_text = "[Chuột phải] Bảng tên: %s (Đổi tên đảo)" % current_name


func _make_ui_box(tex: Texture2D, margin: float, pad_h: float = 8.0, pad_v: float = 6.0) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin
	sb.texture_margin_top = margin
	sb.texture_margin_right = margin
	sb.texture_margin_bottom = margin + 1.0
	sb.content_margin_left = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_right = pad_h
	sb.content_margin_bottom = pad_v
	return sb


func _build_rename_dialog() -> void:
	_rename_layer = CanvasLayer.new()
	_rename_layer.name = "RenameIslandLayer"
	_rename_layer.layer = 35
	add_child(_rename_layer)

	_rename_overlay = Control.new()
	_rename_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rename_overlay.visible = false
	_rename_overlay.gui_input.connect(_on_rename_backdrop_input)
	_rename_layer.add_child(_rename_overlay)

	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.08, 0.06, 0.05, 0.45)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rename_overlay.add_child(dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rename_overlay.add_child(center)

	_rename_panel = PanelContainer.new()
	_rename_panel.custom_minimum_size = Vector2(212, 0)
	_rename_panel.add_theme_stylebox_override("panel", _make_ui_box(PANEL_WOOD_TEX, 8.0, 6.0, 6.0))
	center.add_child(_rename_panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 6)
	_rename_panel.add_child(root_vbox)

	var sb_btn: StyleBoxTexture = _make_ui_box(BTN_WOOD_TEX, 5.0, 8.0, 3.0)
	var sb_btn_hover: StyleBoxTexture = _make_ui_box(BTN_WOOD_LIGHT_TEX, 5.0, 8.0, 3.0)
	var sb_icon_btn: StyleBoxTexture = _make_ui_box(BTN_WOOD_TEX, 4.0, 2.0, 2.0)
	var sb_icon_btn_hover: StyleBoxTexture = _make_ui_box(BTN_WOOD_LIGHT_TEX, 4.0, 2.0, 2.0)
	var sb_plaque: StyleBoxTexture = _make_ui_box(PANEL_INNER_TEX, 5.0, 8.0, 5.0)

	# --- View Mode: single clean wooden nameplate with sign icon, island name, and compact pencil button ---
	_view_box = VBoxContainer.new()
	_view_box.add_theme_constant_override("separation", 0)
	root_vbox.add_child(_view_box)

	var plaque: PanelContainer = PanelContainer.new()
	plaque.add_theme_stylebox_override("panel", sb_plaque)
	_view_box.add_child(plaque)

	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_theme_constant_override("separation", 6)
	plaque.add_child(name_row)

	var sign_mini: TextureRect = TextureRect.new()
	sign_mini.texture = SIGN_TEXTURE
	sign_mini.custom_minimum_size = Vector2(14, 14)
	sign_mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sign_mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	name_row.add_child(sign_mini)

	_view_name_label = Label.new()
	_view_name_label.text = IslandManager.get_expansion_display_name(expansion_instance_id)
	_view_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_view_name_label.add_theme_font_size_override("font_size", 12)
	_view_name_label.add_theme_color_override("font_color", Color(0.28, 0.16, 0.12, 1.0))
	name_row.add_child(_view_name_label)

	var edit_icon_btn: Button = Button.new()
	edit_icon_btn.icon = PENCIL_ICON_TEX
	edit_icon_btn.custom_minimum_size = Vector2(18, 18)
	edit_icon_btn.expand_icon = true
	edit_icon_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit_icon_btn.add_theme_stylebox_override("normal", sb_icon_btn)
	edit_icon_btn.add_theme_stylebox_override("hover", sb_icon_btn_hover)
	edit_icon_btn.add_theme_stylebox_override("pressed", sb_icon_btn_hover)
	edit_icon_btn.pressed.connect(_enter_rename_edit_mode)
	name_row.add_child(edit_icon_btn)

	# --- Edit Mode: warm parchment input box + compact cozy buttons ---
	_edit_box = VBoxContainer.new()
	_edit_box.add_theme_constant_override("separation", 6)
	_edit_box.visible = false
	root_vbox.add_child(_edit_box)

	var edit_top: HBoxContainer = HBoxContainer.new()
	edit_top.add_theme_constant_override("separation", 4)
	_edit_box.add_child(edit_top)

	var title: Label = Label.new()
	title.text = "ĐỔI TÊN ĐẢO (TỐI ĐA 24 KÝ TỰ)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color(0.45, 0.28, 0.20, 1.0))
	edit_top.add_child(title)

	var edit_x_btn: Button = Button.new()
	edit_x_btn.text = "×"
	edit_x_btn.custom_minimum_size = Vector2(18, 16)
	edit_x_btn.add_theme_font_size_override("font_size", 10)
	edit_x_btn.add_theme_color_override("font_color", Color(0.36, 0.22, 0.16, 1.0))
	edit_x_btn.add_theme_color_override("font_hover_color", Color(0.24, 0.12, 0.08, 1.0))
	edit_x_btn.add_theme_stylebox_override("normal", sb_icon_btn)
	edit_x_btn.add_theme_stylebox_override("hover", sb_icon_btn_hover)
	edit_x_btn.add_theme_stylebox_override("pressed", sb_icon_btn_hover)
	edit_x_btn.pressed.connect(_close_rename_dialog)
	edit_top.add_child(edit_x_btn)

	var sb_input: StyleBoxTexture = _make_ui_box(PANEL_INNER_TEX, 5.0, 8.0, 5.0)
	_rename_input = LineEdit.new()
	_rename_input.max_length = 24
	_rename_input.placeholder_text = IslandManager.get_expansion_display_name(expansion_instance_id)
	_rename_input.add_theme_font_size_override("font_size", 11)
	_rename_input.add_theme_color_override("font_color", Color(0.25, 0.15, 0.11, 1.0))
	_rename_input.add_theme_color_override("font_placeholder_color", Color(0.58, 0.44, 0.34, 0.8))
	_rename_input.add_theme_color_override("caret_color", Color(0.45, 0.25, 0.18, 1.0))
	_rename_input.add_theme_color_override("selection_color", Color(0.84, 0.68, 0.46, 0.7))
	_rename_input.add_theme_stylebox_override("normal", sb_input)
	_rename_input.add_theme_stylebox_override("focus", sb_input)
	_rename_input.text_submitted.connect(func(_t: String) -> void: _confirm_rename())
	_edit_box.add_child(_rename_input)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 5)
	_edit_box.add_child(btn_row)

	var btn_specs: Array[Array] = [
		["Lưu", _confirm_rename],
		["Mặc định", _reset_default_name],
		["Hủy", _show_rename_view_mode],
	]
	for spec in btn_specs:
		var b: Button = Button.new()
		b.text = String(spec[0])
		b.custom_minimum_size = Vector2(56, 22)
		b.add_theme_font_size_override("font_size", 10)
		b.add_theme_color_override("font_color", Color(0.28, 0.17, 0.13, 1.0))
		b.add_theme_color_override("font_hover_color", Color(0.20, 0.11, 0.08, 1.0))
		b.add_theme_stylebox_override("normal", sb_btn)
		b.add_theme_stylebox_override("hover", sb_btn_hover)
		b.add_theme_stylebox_override("pressed", sb_btn_hover)
		b.pressed.connect(spec[1] as Callable)
		btn_row.add_child(b)


func _open_rename_dialog() -> void:
	if _rename_open or _rename_overlay == null:
		return
	_rename_open = true
	_rename_overlay.visible = true
	GameManager.push_control_lock()
	_show_rename_view_mode()
	AudioManager.play_sfx(&"ui_click")


func _show_rename_view_mode() -> void:
	if _view_name_label != null:
		_view_name_label.text = IslandManager.get_expansion_display_name(expansion_instance_id)
	if _view_box != null:
		_view_box.visible = true
	if _edit_box != null:
		_edit_box.visible = false


func _enter_rename_edit_mode() -> void:
	if _view_box != null:
		_view_box.visible = false
	if _edit_box != null:
		_edit_box.visible = true
	if _rename_input != null:
		_rename_input.text = IslandManager.get_expansion_display_name(expansion_instance_id)
		_rename_input.grab_focus()
		_rename_input.select_all()
	AudioManager.play_sfx(&"ui_click")


func _close_rename_dialog() -> void:
	if not _rename_open:
		return
	_rename_open = false
	if _rename_overlay != null:
		_rename_overlay.visible = false
	GameManager.pop_control_lock()


func _confirm_rename() -> void:
	if not _rename_open:
		return
	var saved_name: String = IslandManager.set_island_custom_name(expansion_instance_id, _rename_input.text)
	_refresh_name_sign_prompt()
	_close_rename_dialog()
	AudioManager.play_sfx(&"ui_click")
	_emit_feedback("Đã đổi tên đảo thành: %s!" % saved_name)


func _reset_default_name() -> void:
	if not _rename_open:
		return
	var default_name: String = IslandManager.set_island_custom_name(expansion_instance_id, "")
	_refresh_name_sign_prompt()
	_close_rename_dialog()
	AudioManager.play_sfx(&"ui_click")
	_emit_feedback("Đã đặt lại tên mặc định: %s!" % default_name)


func _on_rename_backdrop_input(event: InputEvent) -> void:
	if not _rename_open:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _rename_panel.get_global_rect().has_point(mb.global_position):
			_close_rename_dialog()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _rename_open and event.is_action_pressed("pause"):
		_close_rename_dialog()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if _rename_open:
		_close_rename_dialog()


func _build_farm_controller() -> void:
	_farm_controller = FarmLayerController.new()
	_farm_controller.name = "FarmLayerController"
	add_child(_farm_controller)
	_farm_controller.setup(_soil_layer, _entities, GARDEN_FARM_RECT, _is_cell_blocked_for_tilling)
	var inst: IslandInstance = IslandManager.get_or_create_expansion_instance(expansion_instance_id)
	if inst != null and not inst.farm_plots.is_empty():
		_farm_controller.import_plots_dict(inst.farm_plots)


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


func move_player_to_portal_entry() -> void:
	if _player != null:
		_player.global_position = GridConstants.cell_to_world_center(SOUTH_PORTAL_CELL + Vector2i(0, -2))


func _build_south_sky_tower_portal() -> void:
	if not _is_garden_mode():
		return
	var portal: InteractableProp = InteractableProp.new()
	portal.name = "SkyTowerPortal"
	portal.prop_id = &"cavern_entrance"
	portal.prompt_text = "[Chuột phải] Bước vào Cổng Tháp Mây Cổ (10 Tầng)"
	portal.footprint_size = Vector2i(2, 2)
	portal.position = GridConstants.cell_to_world_center(SOUTH_PORTAL_CELL)
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = CAVERN_ENTRANCE_TEX
	spr.offset = Vector2(0, -6)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portal.add_child(spr)
	var col: CollisionShape2D = CollisionShape2D.new()
	var shp: RectangleShape2D = RectangleShape2D.new()
	shp.size = Vector2(26, 16)
	col.shape = shp
	col.position = Vector2(0, -2)
	portal.add_child(col)
	portal.interacted.connect(_on_prop_interacted)
	_entities.add_child(portal)


func _spawn_expansion_resources() -> void:
	var inst: IslandInstance = IslandManager.get_or_create_expansion_instance(expansion_instance_id)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = IslandManager.world_seed ^ expansion_instance_id.hash()

	var building_cells: Dictionary = {}
	if inst != null:
		for b in inst.buildings:
			if b is Dictionary:
				building_cells[Vector2i(int((b as Dictionary).get("x", -99)), int((b as Dictionary).get("y", -99)))] = true

	var spawn_cell: Vector2i = Vector2i(ISLAND_WIDTH >> 1, 2) if _is_garden_mode() else Vector2i(ISLAND_WIDTH - 2, ISLAND_HEIGHT >> 1)
	var placed: int = 0
	var step_x: int = 3
	var step_y: int = 2
	for gy in range(1, ISLAND_HEIGHT - 1, step_y):
		for gx in range(1, ISLAND_WIDTH - 1, step_x):
			var cx: int = clampi(gx + rng.randi_range(0, step_x - 1), 1, ISLAND_WIDTH - 2)
			var cy: int = clampi(gy + rng.randi_range(0, step_y - 1), 1, ISLAND_HEIGHT - 2)
			var cell: Vector2i = Vector2i(cx, cy)
			if _nodes_by_cell.has(cell) or building_cells.has(cell) or cell == _name_sign_cell:
				continue
			if cell.distance_to(spawn_cell) < 2.5:
				continue
			if _is_garden_mode() and cell.distance_to(SOUTH_PORTAL_CELL) < 2.8:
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
	if prop_id == &"cavern_entrance":
		cavern_entrance_requested.emit()
		return
	if prop_id == &"island_name_sign":
		_open_rename_dialog()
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
	_emit_feedback("Khu mở rộng thuộc Đảo Nhà đã neo vĩnh viễn rồi!")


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
