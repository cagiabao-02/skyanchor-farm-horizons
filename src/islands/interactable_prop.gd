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
	var half_w: int = int(footprint_size.x / 2)
	var half_h: int = int(footprint_size.y / 2)
	return (
		cell.x >= origin.x - half_w
		and cell.x <= origin.x + half_w
		and cell.y >= origin.y - half_h
		and cell.y <= origin.y + half_h
	)


func distance_to_cell(cell: Vector2i) -> int:
	return GridConstants.chebyshev_distance(get_origin_cell(), cell)
