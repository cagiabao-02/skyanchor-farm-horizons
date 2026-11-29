class_name TileTargeter
extends Node2D
## Stardew-style mouse tile cursor and Left-Click tool / Right-Click interact dispatcher.

signal hovered_prompt_changed(prompt_text: String)
signal action_feedback_requested(message: String, world_pos: Vector2, accent_color: Color)

const COLOR_DIRECT: Color = Color(1.0, 0.92, 0.55, 0.95)
const COLOR_INTERACT: Color = Color(0.55, 0.95, 0.72, 0.95)
const COLOR_CLAMPED: Color = Color(1.0, 1.0, 1.0, 0.45)

@export var player_path: NodePath

var current_target_cell: Vector2i = Vector2i.ZERO
var is_in_direct_range: bool = false

var _player: PlayerController = null
var _hovered_interactable: InteractableProp = null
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

	if _hovered_interactable != null:
		_emit_prompt_if_changed(_hovered_interactable.get_interact_prompt())
	else:
		_emit_prompt_if_changed("")

	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _player == null or GameManager.is_control_locked():
		return

	if event.is_action_pressed("interact"):
		if _hovered_interactable != null:
			_hovered_interactable.interact(_player)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_tool"):
		var slot: Dictionary = _get_active_hotbar_slot()
		var item_id: StringName = StringName(slot.get("item_id", ""))
		if item_id != &"":
			if _player.play_tool_action(item_id, current_target_cell):
				get_viewport().set_input_as_handled()


func _get_active_hotbar_slot() -> Dictionary:
	var idx: int = InventoryManager.selected_hotbar_index
	if idx >= 0 and idx < InventoryManager.bag_slots.size():
		return InventoryManager.bag_slots[idx]
	return {}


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


func _emit_prompt_if_changed(prompt: String) -> void:
	if prompt != _last_prompt:
		_last_prompt = prompt
		hovered_prompt_changed.emit(prompt)


func _draw() -> void:
	var color: Color = COLOR_INTERACT if _hovered_interactable != null else (
		COLOR_DIRECT if is_in_direct_range else COLOR_CLAMPED
	)
	var half: float = float(GridConstants.HALF_TILE_SIZE)
	var corner: float = 4.0

	# Soft translucent tile fill
	draw_rect(Rect2(-half, -half, float(GridConstants.TILE_SIZE), float(GridConstants.TILE_SIZE)), Color(color.r, color.g, color.b, 0.14), true)

	# Crisp pixel corner brackets
	# Top-left
	draw_line(Vector2(-half, -half), Vector2(-half + corner, -half), color, 1.0)
	draw_line(Vector2(-half, -half), Vector2(-half, -half + corner), color, 1.0)
	# Top-right
	draw_line(Vector2(half, -half), Vector2(half - corner, -half), color, 1.0)
	draw_line(Vector2(half, -half), Vector2(half, -half + corner), color, 1.0)
	# Bottom-left
	draw_line(Vector2(-half, half), Vector2(-half + corner, half), color, 1.0)
	draw_line(Vector2(-half, half), Vector2(-half, half - corner), color, 1.0)
	# Bottom-right
	draw_line(Vector2(half, half), Vector2(half - corner, half), color, 1.0)
	draw_line(Vector2(half, half), Vector2(half, half - corner), color, 1.0)
