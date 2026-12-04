class_name TileTargeter
extends Node2D
## Stardew-style mouse tile cursor and Left-Click tool/seed / Right-Click interact/harvest dispatcher.

signal hovered_prompt_changed(prompt_text: String)
signal seed_plant_requested(seed_item_id: StringName, slot_index: int, target_cell: Vector2i)
signal crop_harvest_requested(target_cell: Vector2i)
signal resource_interact_requested(node: ResourceNode)
signal place_item_requested(item_id: StringName, slot_index: int, target_cell: Vector2i)
signal placed_interact_requested(target_cell: Vector2i)
signal sky_anchor_use_requested(slot_index: int)
signal eat_food_requested(item_id: StringName, slot_index: int)
signal fishing_requested(target_cell: Vector2i)

const COLOR_DIRECT: Color = Color(1.0, 0.92, 0.55, 0.95)
const COLOR_INTERACT: Color = Color(0.55, 0.95, 0.72, 0.95)
const COLOR_CLAMPED: Color = Color(1.0, 1.0, 1.0, 0.45)
const COLOR_PLACE_OK: Color = Color(0.45, 0.95, 0.58, 0.95)
const COLOR_PLACE_BAD: Color = Color(0.95, 0.36, 0.36, 0.95)

@export var player_path: NodePath

var current_target_cell: Vector2i = Vector2i.ZERO
var is_in_direct_range: bool = false

var _player: PlayerController = null
var _farm_controller: FarmLayerController = null
var _placement_controller: PlacementController = null
var _hovered_interactable: InteractableProp = null
var _hovered_resource: ResourceNode = null
var _hovering_mature_crop: bool = false
var _hovering_placed: bool = false
var _preview_item_id: StringName = &""
var _preview_texture: Texture2D = null
var _preview_valid: bool = false
var _use_gamepad_aim: bool = false
var _last_prompt: String = ""
var _has_touch_world_cell: bool = false
var _last_touch_world_cell: Vector2i = Vector2i.ZERO


static func compute_target_cell(
	player_cell: Vector2i,
	mouse_cell: Vector2i,
	max_range: int = GridConstants.INTERACTION_RANGE_TILES
) -> Dictionary:
	var dist: int = GridConstants.chebyshev_distance(player_cell, mouse_cell)
	if dist <= max_range:
		return {
			"cell": mouse_cell,
			"in_direct_range": true,
		}
	var delta: Vector2i = mouse_cell - player_cell
	var clamped: Vector2i = Vector2i(
		clampi(delta.x, -max_range, max_range),
		clampi(delta.y, -max_range, max_range)
	)
	return {
		"cell": player_cell + clamped,
		"in_direct_range": false,
	}


func _ready() -> void:
	z_index = 20
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as PlayerController


func set_player(player: PlayerController) -> void:
	_player = player


func set_farm_controller(farm: FarmLayerController) -> void:
	_farm_controller = farm


func set_placement_controller(pc: PlacementController) -> void:
	_placement_controller = pc


func _process(_delta: float) -> void:
	if _player == null or GameManager.is_control_locked():
		visible = false
		_emit_prompt_if_changed("")
		return

	visible = true
	var player_cell: Vector2i = _player.get_feet_cell()
	var is_touch_ui: bool = AudioManager != null and AudioManager.is_touch_controls_enabled()
	if is_touch_ui and TouchControlsOverlay.active_move_vector.length() > 0.05:
		_has_touch_world_cell = false
	var target_info: Dictionary
	if is_touch_ui:
		if _has_touch_world_cell and not TouchControlsOverlay.is_touch_aim_mode:
			target_info = compute_target_cell(player_cell, _last_touch_world_cell)
		else:
			var t_offset: Vector2i = _facing_to_cell_offset(int(_player.facing))
			target_info = { "cell": player_cell + t_offset, "in_direct_range": true }
	elif _use_gamepad_aim:
		var r_stick: Vector2 = Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		var offset: Vector2i = _facing_to_cell_offset(int(_player.facing))
		if r_stick.length() >= 0.35:
			offset = Vector2i(int(round(r_stick.x)), int(round(r_stick.y)))
		target_info = { "cell": player_cell + offset, "in_direct_range": true }
	else:
		var mouse_cell: Vector2i = GridConstants.world_to_cell(get_global_mouse_position())
		target_info = compute_target_cell(player_cell, mouse_cell)
	_apply_target_info(target_info, player_cell)

	# Update placement grid preview when holding a placeable item
	_preview_item_id = &""
	_preview_texture = null
	_preview_valid = false
	var active_slot: Dictionary = InventoryManager.get_active_slot()
	var active_id: StringName = StringName(active_slot.get("item_id", ""))
	if active_id != &"" and PlacementController.is_placeable_item(active_id) and _placement_controller != null:
		_preview_item_id = active_id
		var active_data: ItemData = InventoryManager.get_item_data(active_id)
		_preview_texture = active_data.icon if active_data != null else null
		var p_check: Dictionary = _placement_controller.can_place_at(current_target_cell, active_id, player_cell)
		_preview_valid = bool(p_check.get("allowed", false))

	var has_ctx_interact: bool = _hovering_mature_crop or (_hovered_resource != null and _hovered_resource.is_right_click_harvestable()) or _hovering_placed or _hovered_interactable != null
	TouchControlsOverlay.has_context_interact = has_ctx_interact

	var prompt: String = ""
	if _hovering_mature_crop:
		prompt = _farm_controller.get_cell_prompt(current_target_cell)
	elif _hovered_resource != null:
		prompt = _hovered_resource.get_hover_prompt()
	elif _hovering_placed:
		prompt = _placement_controller.get_cell_prompt(current_target_cell)
	elif _hovered_interactable != null:
		prompt = _hovered_interactable.get_interact_prompt()
	elif _preview_item_id != &"":
		var pd: ItemData = InventoryManager.get_item_data(_preview_item_id)
		var pname: String = pd.display_name if pd != null else String(_preview_item_id)
		var place_hint: String = "Chạm" if is_touch_ui else "Chuột trái"
		prompt = "[%s] Đặt %s" % [place_hint, pname] if _preview_valid else "Không thể đặt %s ở ô này" % pname
	elif active_id != &"" and InventoryManager.is_edible_item(active_id):
		var food_data: ItemData = InventoryManager.get_item_data(active_id)
		var eat_key: String = "Tương tác" if is_touch_ui else AudioManager.get_action_key_label(&"interact")
		prompt = "[%s] Ăn %s (+%d NL)" % [eat_key, food_data.display_name, food_data.energy_restore]
	elif active_id == &"tool_fishing_rod":
		var fish_hint: String = "Chạm / Dùng" if is_touch_ui else "Chuột trái"
		prompt = "[%s] Quăng cần câu mây (đứng gần rìa đảo)" % fish_hint
	elif _farm_controller != null:
		prompt = _farm_controller.get_cell_prompt(current_target_cell)

	if is_touch_ui and not prompt.is_empty():
		prompt = prompt.replace("[Chuột phải / E]", "[Chạm / Tương tác]")
		prompt = prompt.replace("[Chuột phải]", "[Chạm / Tương tác]")
		prompt = prompt.replace("[Chuột trái]", "[Chạm / Dùng]")
		prompt = prompt.replace("[E]", "[Chạm / Tương tác]")

	_emit_prompt_if_changed(prompt)
	queue_redraw()


func _apply_target_info(target_info: Dictionary, player_cell: Vector2i) -> void:
	current_target_cell = target_info["cell"]
	is_in_direct_range = target_info["in_direct_range"]
	global_position = GridConstants.cell_to_world_center(current_target_cell)
	_hovered_interactable = _find_interactable_at(current_target_cell, player_cell)
	_hovered_resource = _find_resource_at(current_target_cell)
	_hovering_mature_crop = _farm_controller != null and _farm_controller.has_mature_crop(current_target_cell)
	_hovering_placed = _placement_controller != null and _placement_controller.has_placed_at(current_target_cell)


func _refresh_target_from_world_pos(world_pos: Vector2) -> void:
	if _player == null:
		return
	var player_cell: Vector2i = _player.get_feet_cell()
	var clicked_cell: Vector2i = GridConstants.world_to_cell(world_pos)
	var target_info: Dictionary = compute_target_cell(player_cell, clicked_cell)
	_apply_target_info(target_info, player_cell)
	queue_redraw()


func _input(event: InputEvent) -> void:
	var is_touch_ui: bool = AudioManager != null and AudioManager.is_touch_controls_enabled()
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		if is_touch_ui:
			# On mobile, never let synthetic mouse events from Touch UI buttons hijack the aim cell
			var ev_pos: Vector2 = (event as InputEventMouse).position
			var recently_pressed_btn: bool = (Time.get_ticks_msec() - TouchControlsOverlay.last_touch_button_ms) < 280
			if recently_pressed_btn or TouchControlsOverlay.is_editing_layout or TouchControlsOverlay.is_point_on_touch_controls(ev_pos):
				return
		_use_gamepad_aim = false
		if not is_touch_ui:
			TouchControlsOverlay.is_touch_aim_mode = false
	elif event is InputEventJoypadButton:
		_use_gamepad_aim = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) >= 0.35:
		_use_gamepad_aim = true


static func _facing_to_cell_offset(facing_val: int) -> Vector2i:
	match facing_val:
		0: # DOWN
			return Vector2i(0, 1)
		1: # UP
			return Vector2i(0, -1)
		2: # LEFT
			return Vector2i(-1, 0)
		3: # RIGHT
			return Vector2i(1, 0)
	return Vector2i(0, 1)


func _unhandled_input(event: InputEvent) -> void:
	if _player == null or GameManager.is_control_locked():
		return

	# Never trigger world taps/clicks while pinching, dragging joystick, editing button layout, or pressing touch UI
	if TouchControlsOverlay.is_editing_layout:
		return
	if event is InputEventMouseButton and (TouchControlsOverlay.is_pinching or TouchControlsOverlay.is_joystick_dragging):
		return

	# Synchronously refresh target cell from the exact clicked/tapped world position
	# (fixes touchscreen tap-without-prior-hover hitting the stale previous cell)
	var is_pointer_click: bool = event is InputEventMouseButton
	var is_touch_ui: bool = AudioManager != null and AudioManager.is_touch_controls_enabled()
	if is_pointer_click:
		var mb_ev: InputEventMouseButton = event as InputEventMouseButton
		if is_touch_ui and (TouchControlsOverlay.is_point_on_touch_controls(mb_ev.position) or (Time.get_ticks_msec() - TouchControlsOverlay.last_touch_button_ms) < 280):
			return
		var world_pos: Vector2 = get_global_mouse_position()
		if is_touch_ui:
			_last_touch_world_cell = GridConstants.world_to_cell(world_pos)
			_has_touch_world_cell = true
			TouchControlsOverlay.is_touch_aim_mode = false
		_refresh_target_from_world_pos(world_pos)

	# Mobile smart tap: tapping directly on an in-range interactable (Bed, Workbench, Balloon Dock,
	# Chest, Merchant, Mature Crop, etc.) triggers interact immediately instead of swinging a tool.
	if is_touch_ui and is_pointer_click and event.is_action_pressed("use_tool"):
		if is_in_direct_range:
			if _try_dispatch_interact(false):
				get_viewport().set_input_as_handled()
				return
		else:
			# On mobile, tapping far outside reach should not waste stamina on a clamped tile
			# (except Sword / Fishing Rod where tapping sets aim direction)
			var far_slot: Dictionary = InventoryManager.get_active_slot()
			var far_id: StringName = StringName(far_slot.get("item_id", ""))
			var far_data: ItemData = InventoryManager.get_item_data(far_id) if far_id != &"" else null
			var allow_far: bool = far_data != null and (far_data.tool_type == ItemData.ToolType.SWORD or far_data.tool_type == ItemData.ToolType.FISHING_ROD or far_data.category == ItemData.ItemCategory.ANCHOR)
			if not allow_far:
				get_viewport().set_input_as_handled()
				return

	if event.is_action_pressed("interact"):
		var allow_eat: bool = event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction
		if _try_dispatch_interact(allow_eat):
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_tool"):
		var slot_idx: int = InventoryManager.selected_hotbar_index
		var slot: Dictionary = InventoryManager.get_active_slot()
		var item_id: StringName = StringName(slot.get("item_id", ""))
		if item_id == &"":
			return

		var item_data: ItemData = InventoryManager.get_item_data(item_id)
		if item_data != null and item_data.tool_type == ItemData.ToolType.SWORD:
			var aim_pos: Vector2 = GridConstants.cell_to_world_center(current_target_cell) if (_use_gamepad_aim or TouchControlsOverlay.is_touch_aim_mode) else get_global_mouse_position()
			if _player.play_sword_attack(item_data, aim_pos):
				get_viewport().set_input_as_handled()
		elif item_data != null and item_data.tool_type == ItemData.ToolType.FISHING_ROD:
			fishing_requested.emit(current_target_cell)
			get_viewport().set_input_as_handled()
		elif item_data != null and item_data.category == ItemData.ItemCategory.SEED:
			seed_plant_requested.emit(item_id, slot_idx, current_target_cell)
			get_viewport().set_input_as_handled()
		elif item_data != null and item_data.category == ItemData.ItemCategory.ANCHOR:
			sky_anchor_use_requested.emit(slot_idx)
			get_viewport().set_input_as_handled()
		elif PlacementController.is_placeable_item(item_id):
			place_item_requested.emit(item_id, slot_idx, current_target_cell)
			get_viewport().set_input_as_handled()
		else:
			if _player.play_tool_action(item_id, current_target_cell):
				get_viewport().set_input_as_handled()


func _try_dispatch_interact(allow_eat_food: bool) -> bool:
	if _hovering_mature_crop:
		crop_harvest_requested.emit(current_target_cell)
		return true
	if _hovered_resource != null and _hovered_resource.is_right_click_harvestable():
		resource_interact_requested.emit(_hovered_resource)
		return true
	if _hovering_placed:
		placed_interact_requested.emit(current_target_cell)
		return true
	if _hovered_interactable != null:
		_hovered_interactable.interact(_player)
		return true
	if allow_eat_food:
		var r_slot_idx: int = InventoryManager.selected_hotbar_index
		var r_slot: Dictionary = InventoryManager.get_active_slot()
		var r_item_id: StringName = StringName(r_slot.get("item_id", ""))
		if r_item_id != &"" and InventoryManager.is_edible_item(r_item_id):
			eat_food_requested.emit(r_item_id, r_slot_idx)
			return true
	return false


func _find_interactable_at(target_cell: Vector2i, player_cell: Vector2i) -> InteractableProp:
	var best: InteractableProp = null
	var best_dist: int = 999
	for node in get_tree().get_nodes_in_group("interactable"):
		var prop: InteractableProp = node as InteractableProp
		if prop == null:
			continue
		if prop.covers_cell(target_cell):
			return prop
		# Small 1x1 props (like wooden signs) must be hovered directly so they don't hijack adjacent tiles
		if prop.footprint_size.x <= 1 and prop.footprint_size.y <= 1:
			continue
		var d: int = prop.distance_to_cell(player_cell)
		if d <= GridConstants.INTERACTION_RANGE_TILES and d < best_dist and prop.distance_to_cell(target_cell) <= 1:
			best = prop
			best_dist = d
	return best


func _find_resource_at(target_cell: Vector2i) -> ResourceNode:
	for node in get_tree().get_nodes_in_group("resource_node"):
		var res_node: ResourceNode = node as ResourceNode
		if res_node != null and is_instance_valid(res_node) and res_node.get_cell() == target_cell:
			return res_node
	return null


func _emit_prompt_if_changed(prompt: String) -> void:
	if prompt != _last_prompt:
		_last_prompt = prompt
		hovered_prompt_changed.emit(prompt)


func _draw() -> void:
	var half: float = float(GridConstants.HALF_TILE_SIZE)
	var corner: float = 4.0
	var color: Color
	if _preview_item_id != &"":
		color = COLOR_PLACE_OK if _preview_valid else COLOR_PLACE_BAD
		if _preview_texture != null:
			var tint: Color = Color(0.85, 1.0, 0.88, 0.72) if _preview_valid else Color(1.0, 0.55, 0.55, 0.65)
			draw_texture_rect(_preview_texture, Rect2(-half, -half, float(GridConstants.TILE_SIZE), float(GridConstants.TILE_SIZE)), false, tint)
	else:
		var is_highlight: bool = _hovering_mature_crop or _hovering_placed or _hovered_interactable != null or _hovered_resource != null
		color = COLOR_INTERACT if is_highlight else (
			COLOR_DIRECT if is_in_direct_range else COLOR_CLAMPED
		)

	draw_rect(Rect2(-half, -half, float(GridConstants.TILE_SIZE), float(GridConstants.TILE_SIZE)), Color(color.r, color.g, color.b, 0.16), true)

	draw_line(Vector2(-half, -half), Vector2(-half + corner, -half), color, 1.0)
	draw_line(Vector2(-half, -half), Vector2(-half, -half + corner), color, 1.0)
	draw_line(Vector2(half, -half), Vector2(half - corner, -half), color, 1.0)
	draw_line(Vector2(half, -half), Vector2(half, -half + corner), color, 1.0)
	draw_line(Vector2(-half, half), Vector2(-half + corner, half), color, 1.0)
	draw_line(Vector2(-half, half), Vector2(-half, half - corner), color, 1.0)
	draw_line(Vector2(half, half), Vector2(half - corner, half), color, 1.0)
	draw_line(Vector2(half, half), Vector2(half, half - corner), color, 1.0)
