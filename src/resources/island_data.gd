class_name IslandData
extends Resource
## Immutable island template stored as .tres in res://data/islands/.

enum IslandArchetype {
	HOME,
	FOREST,
	STONE_IRON,
	FERTILE,
	WILD,
	GOLD,
	CRYSTAL,
	SPECIAL_ANCHORABLE,
}

@export var island_id: StringName = &""
@export var display_name: String = ""
@export var archetype: IslandArchetype = IslandArchetype.FOREST
@export_multiline var description: String = ""
@export var scene_paths: Array[String] = []
@export var spawn_weight: int = 10
@export var required_balloon_tier: int = 1
@export var unlock_flag: StringName = &""
@export var can_anchor: bool = false
@export var accessible_duration_days: int = 2
@export var preview_resources: Array[String] = []
@export var badge_color: Color = Color(0.55, 0.80, 0.52, 1.0)


func get_archetype_label() -> String:
	match archetype:
		IslandArchetype.HOME:
			return "Đảo chính"
		IslandArchetype.FOREST:
			return "Đảo Rừng"
		IslandArchetype.STONE_IRON:
			return "Đảo Đá & Sắt"
		IslandArchetype.FERTILE:
			return "Đảo Đất Màu Mỡ"
		IslandArchetype.WILD:
			return "Đảo Hoang"
		IslandArchetype.GOLD:
			return "Đảo Vàng"
		IslandArchetype.CRYSTAL:
			return "Đảo Tinh Thể"
		IslandArchetype.SPECIAL_ANCHORABLE:
			return "Đảo Đặc Biệt (Neo được)"
		_:
			return "Đảo"
