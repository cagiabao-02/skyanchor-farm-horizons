class_name TileTargeter
extends Node2D
## Stardew-style mouse tile cursor and Left-Click tool/seed / Right-Click interact/harvest dispatcher.

signal hovered_prompt_changed(prompt_text: String)
signal seed_plant_requested(seed_item_id: StringName, slot_index: int, target_cell: Vector2i)
signal crop_harvest_requested(target_cell: Vector2i)
signal resource_interact_requested(node: ResourceNode)

const COLOR_DIRECT: Color = Color(1.0, 0.92, 0.55, 0.95)
const COLOR_INTERACT: Color = Color(0.55, 0.95, 0.72, 0.95)
const COLOR_CLAMPED: Color = Color(1.0, 1.0, 1.0, 0.45)

@export var player_path: NodePath

var current_target_cell: Vector2i = Vector2i.ZERO
var is_in_direct_range: bool = false

var _player: PlayerController = null
var _farm_controller: FarmLayerController = null
var _hovered_interactable: InteractableProp = null
var _hovered_resource: ResourceNode = null
var _hovering_mature_crop: bool = false
var _last_prompt: String = ""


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


func _process(_delta: float) -> void:
	if _player == null or GameManager.is_control_locked():
		visible = false
		_emit_prompt_if_changed("")
		return

	visible = true
	var player_cell: Vector2i = _player.get_feet_cell()
	var mouse_cell: Vector2i = GridConstants.world_to_cell(get_global_mouse_position())
	var target_info: Dictionary = compute_target_cell(player_cell, mouse_cell)
	current_target_cell = target_info["cell"]
	is_in_direct_range = target_info["in_direct_range"]

	global_position = GridConstants.cell_to_world_center(current_target_cell)
	_hovered_interactable = _find_interactable_at(current_target_cell, player_cell)
	_hovered_resource = _find_resource_at(current_target_cell)
	_hovering_mature_crop = _farm_controller != null and _farm_controller.has_mature_crop(current_target_cell)

	var prompt: String = ""
	if _hovering_mature_crop:
		prompt = _farm_controller.get_cell_prompt(current_target_cell)
	elif _hovered_resource != null:
		prompt = _hovered_resource.get_hover_prompt()
	elif _hovered_interactable != null:
		prompt = _hovered_interactable.get_interact_prompt()
	elif _farm_controller != null:
		prompt = _farm_controller.get_cell_prompt(current_target_cell)

	_emit_prompt_if_changed(prompt)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _player == null or GameManager.is_control_locked():
		return

	if event.is_action_pressed("interact"):
		if _hovering_mature_crop:
			crop_harvest_requested.emit(current_target_cell)
			get_viewport().set_input_as_handled()
		elif _hovered_resource != null and _hovered_resource.node_kind == ResourceNode.NodeKind.CHEST:
			resource_interact_requested.emit(_hovered_resource)
			get_viewport().set_input_as_handled()
		elif _hovered_interactable != null:
			_hovered_interactable.interact(_player)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_tool"):
		var slot_idx: int = InventoryManager.selected_hotbar_index
		var slot: Dictionary = InventoryManager.get_active_slot()
		var item_id: StringName = StringName(slot.get("item_id", ""))
		if item_id == &"":
			return

		var item_data: ItemData = InventoryManager.get_item_data(item_id)
		if item_data != null and item_data.category == ItemData.ItemCategory.SEED:
			seed_plant_requested.emit(item_id, slot_idx, current_target_cell)
			get_viewport().set_input_as_handled()
		else:
			if _player.play_tool_action(item_id, current_target_cell):
				get_viewport().set_input_as_handled()


func _find_interactable_at(target_cell: Vector2i, player_cell: Vector2i) -> InteractableProp:
	var best: InteractableProp = null
	var best_dist: int = 999
	for node in get_tree().get_nodes_in_group("interactable"):
		var prop: InteractableProp = node as InteractableProp
		if prop == null:
			continue
		if prop.covers_cell(target_cell):
			return prop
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
	var is_highlight: bool = _hovering_mature_crop or _hovered_interactable != null or _hovered_resource != null
	var color: Color = COLOR_INTERACT if is_highlight else (
		COLOR_DIRECT if is_in_direct_range else COLOR_CLAMPED
	)
	var half: float = float(GridConstants.HALF_TILE_SIZE)
	var corner: float = 4.0

	draw_rect(Rect2(-half, -half, float(GridConstants.TILE_SIZE), float(GridConstants.TILE_SIZE)), Color(color.r, color.g, color.b, 0.14), true)

	draw_line(Vector2(-half, -half), Vector2(-half + corner, -half), color, 1.0)
	draw_line(Vector2(-half, -half), Vector2(-half, -half + corner), color, 1.0)
	draw_line(Vector2(half, -half), Vector2(half - corner, -half), color, 1.0)
	draw_line(Vector2(half, -half), Vector2(half, -half + corner), color, 1.0)
	draw_line(Vector2(-half, half), Vector2(-half + corner, half), color, 1.0)
	draw_line(Vector2(-half, half), Vector2(-half, half - corner), color, 1.0)
	draw_line(Vector2(half, half), Vector2(half - corner, half), color, 1.0)
	draw_line(Vector2(half, half), Vector2(half, half - corner), color, 1.0)
