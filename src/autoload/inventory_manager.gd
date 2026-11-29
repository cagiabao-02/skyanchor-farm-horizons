extends Node
## Manages player bag (20 slots, max stack 99), home storage, coins, and active hotbar slot.

const BAG_SLOT_COUNT: int = 20
const HOTBAR_SLOT_COUNT: int = 9
const DEFAULT_MAX_STACK: int = 99

signal inventory_changed()
signal storage_changed()
signal hotbar_slot_changed(index: int)
signal coins_changed(amount: int)
signal inventory_full(item_id: StringName)

var coins: int = 0
var selected_hotbar_index: int = 0
var bag_slots: Array[Dictionary] = []
var storage_slots: Array[Dictionary] = []


func _ready() -> void:
	_init_empty_bag()


func _init_empty_bag() -> void:
	if bag_slots.size() == BAG_SLOT_COUNT:
		return
	bag_slots.clear()
	for _i in range(BAG_SLOT_COUNT):
		bag_slots.append({})


func select_hotbar_slot(index: int) -> void:
	var clamped: int = clampi(index, 0, HOTBAR_SLOT_COUNT - 1)
	if clamped != selected_hotbar_index:
		selected_hotbar_index = clamped
		hotbar_slot_changed.emit(selected_hotbar_index)
