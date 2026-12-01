class_name CropData
extends Resource
## Immutable crop definition stored as .tres in res://data/crops/.

@export var crop_id: StringName = &""
@export var display_name: String = ""
@export var seed_item_id: StringName = &""
@export var harvest_item_id: StringName = &""
@export var harvest_min: int = 1
@export var harvest_max: int = 1
## Number of watered days required to advance from each non-mature stage to the next.
## Example: [1, 1, 1] => 4 visual stages (0, 1, 2, 3), mature at stage 3 (after 3 watered days).
@export var days_per_stage: Array[int] = [1, 1]
## Row index in assets/sprites/crops/farming_plants_v2.png (16x16 tiles).
@export var sheet_row: int = 10
## Column indices in farming_plants_v2.png for each stage (length == days_per_stage.size() + 1).
@export var stage_columns: Array[int] = [1, 3, 5]
## Favored season index (-1 = all seasons, 0 = Spring, 1 = Summer, 2 = Autumn, 3 = Winter).
## Harvesting during the favored season grants +1 cozy bonus yield without ever withering crops.
@export var favored_season: int = -1


func get_max_stage() -> int:
	return days_per_stage.size()


func get_column_for_stage(stage: int) -> int:
	if stage_columns.is_empty():
		return 1
	var clamped: int = clampi(stage, 0, stage_columns.size() - 1)
	return stage_columns[clamped]
