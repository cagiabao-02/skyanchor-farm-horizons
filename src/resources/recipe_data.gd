class_name RecipeData
extends Resource
## Immutable crafting / smelting / upgrade recipe stored as .tres in res://data/recipes/.

enum StationType {
	WORKBENCH,
	FURNACE,
	UPGRADE_BENCH,
	CAMPFIRE,
	KITCHEN,
}

enum RecipeEffect {
	ITEM,
	UPGRADE_TOOL,
	UPGRADE_BALLOON,
}

@export var recipe_id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var station: StationType = StationType.WORKBENCH
@export var effect_type: RecipeEffect = RecipeEffect.ITEM
@export var ingredients: Dictionary = {} # StringName -> int
@export var coin_cost: int = 0
@export var output_item_id: StringName = &""
@export var output_count: int = 1
@export var target_tool_id: StringName = &""
@export var target_tier: int = 2
@export var required_synergy_island_id: StringName = &""
@export var icon: Texture2D = null


func get_station_label() -> String:
	match station:
		StationType.WORKBENCH:
			return "Bàn chế tạo"
		StationType.FURNACE:
			return "Lò nung"
		StationType.UPGRADE_BENCH:
			return "Bàn nâng cấp"
		StationType.CAMPFIRE:
			return "Lửa trại"
		StationType.KITCHEN:
			return "Bếp Nhà Trên Mây"
		_:
			return "Xưởng"
