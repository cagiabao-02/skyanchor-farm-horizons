class_name InteractableProp
extends StaticBody2D
## Base contextual interactable prop triggered via Right-Click (or E) in P0+.

signal interacted(prop_id: StringName, message: String)

@export var prop_id: StringName = &"prop"
@export var prompt_text: String = "[Chuột phải] Tương tác"
@export var feedback_message: String = ""
@export var footprint_size: Vector2i = Vector2i(1, 1)


func _ready() -> void:
	add_to_group("interactable")


func get_interact_prompt() -> String:
	return prompt_text


func interact(_player: PlayerController) -> void:
	interacted.emit(prop_id, feedback_message)


func get_origin_cell() -> Vector2i:
	return GridConstants.world_to_cell(global_position)


func covers_cell(cell: Vector2i) -> bool:
	var origin: Vector2i = get_origin_cell()
	var min_x: int = origin.x - int(footprint_size.x / 2)
	var max_x: int = min_x + maxi(1, footprint_size.x) - 1
	var min_y: int = origin.y - int(footprint_size.y / 2)
	var max_y: int = min_y + maxi(1, footprint_size.y) - 1
	return (
		cell.x >= min_x
		and cell.x <= max_x
		and cell.y >= min_y
		and cell.y <= max_y
	)


func distance_to_cell(cell: Vector2i) -> int:
	return GridConstants.chebyshev_distance(get_origin_cell(), cell)
