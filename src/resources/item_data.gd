class_name ItemData
extends Resource
## Immutable item definition stored as .tres in res://data/items/.

enum ItemCategory {
	TOOL,
	SEED,
	CROP,
	MATERIAL,
	ORE,
	BAR,
	RARE,
	ANCHOR,
	FOOD,
	FISH,
}

enum ToolType {
	NONE,
	HOE,
	WATERING_CAN,
	AXE,
	PICKAXE,
	FISHING_ROD,
	SWORD,
}

@export var item_id: StringName = &""
@export var display_name: String = ""
@export var category: ItemCategory = ItemCategory.MATERIAL
@export var icon: Texture2D = null
@export var max_stack: int = 99
@export var sell_price: int = 0
@export var buy_price: int = 0
@export var is_protected_from_sell: bool = false
@export var tool_type: ToolType = ToolType.NONE
@export var tool_tier: int = 1
@export var crop_id: StringName = &""
@export var energy_restore: int = 0
@export var attack_damage: int = 0
@export var knockback_force: float = 0.0
@export var attack_range: float = 28.0
