extends Node
## Manages player bag (20 slots, max stack 99), home storage, coins, hotbar slot,
## and immutable ItemData / CropData registries loaded from res://data/.

const BAG_SLOT_COUNT: int = 20
const STORAGE_SLOT_COUNT: int = 20
const HOTBAR_SLOT_COUNT: int = 9
const DEFAULT_MAX_STACK: int = 99
const ITEMS_DIR: String = "res://data/items"
const CROPS_DIR: String = "res://data/crops"

signal inventory_changed()
signal storage_changed()
signal hotbar_slot_changed(index: int)
signal coins_changed(amount: int)
signal inventory_full(item_id: StringName)

var coins: int = 100
var selected_hotbar_index: int = 0
var bag_slots: Array[Dictionary] = []
var storage_slots: Array[Dictionary] = []

var _item_registry: Dictionary = {}
var _crop_registry: Dictionary = {}


func _ready() -> void:
	load_registries()
	_init_empty_bag()
	_init_empty_storage()
	seed_starter_loadout()


func load_registries() -> void:
	_item_registry.clear()
	_crop_registry.clear()
	_load_dir_into_registry(ITEMS_DIR, _item_registry, &"item_id")
	_load_dir_into_registry(CROPS_DIR, _crop_registry, &"crop_id")


func register_item_data(data: ItemData) -> void:
	if data != null and data.item_id != &"":
		_item_registry[data.item_id] = data


func register_crop_data(data: CropData) -> void:
	if data != null and data.crop_id != &"":
		_crop_registry[data.crop_id] = data


func get_item_data(item_id: StringName) -> ItemData:
	return _item_registry.get(item_id, null) as ItemData


func get_crop_data(crop_id: StringName) -> CropData:
	return _crop_registry.get(crop_id, null) as CropData


func get_max_stack_for(item_id: StringName) -> int:
	var data: ItemData = get_item_data(item_id)
	if data != null:
		return maxi(1, data.max_stack)
	return DEFAULT_MAX_STACK


func _load_dir_into_registry(dir_path: String, target: Dictionary, key_prop: StringName) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fn: String = dir.get_next()
	while fn != "":
		if not dir.current_is_dir() and fn.ends_with(".tres"):
			var res: Resource = load(dir_path.path_join(fn))
			if res != null:
				var id_val: StringName = StringName(res.get(key_prop))
				if id_val != &"":
					target[id_val] = res
		fn = dir.get_next()
	dir.list_dir_end()


func _init_empty_bag() -> void:
	if bag_slots.size() == BAG_SLOT_COUNT:
		return
	bag_slots.clear()
	for _i in range(BAG_SLOT_COUNT):
		bag_slots.append({})


func _init_empty_storage() -> void:
	if storage_slots.size() == STORAGE_SLOT_COUNT:
		return
	storage_slots.clear()
	for _i in range(STORAGE_SLOT_COUNT):
		storage_slots.append({})


func reset_storage() -> void:
	storage_slots.clear()
	_init_empty_storage()
	storage_changed.emit()


func _add_to_container(container: Array[Dictionary], item_id: StringName, count: int) -> int:
	if count <= 0 or item_id == &"":
		return 0
	var max_stack: int = get_max_stack_for(item_id)
	var id_str: String = String(item_id)
	var remaining: int = count

	for i in range(container.size()):
		if remaining <= 0:
			break
		var slot: Dictionary = container[i]
		if slot.get("item_id", "") == id_str:
			var cur: int = int(slot.get("count", 0))
			var space: int = maxi(0, max_stack - cur)
			if space > 0:
				var to_add: int = mini(space, remaining)
				slot["count"] = cur + to_add
				remaining -= to_add

	for i in range(container.size()):
		if remaining <= 0:
			break
		if container[i].is_empty():
			var to_add: int = mini(max_stack, remaining)
			container[i] = { "item_id": id_str, "count": to_add }
			remaining -= to_add

	return remaining


func transfer_bag_to_storage(bag_index: int) -> bool:
	_init_empty_storage()
	if bag_index < 0 or bag_index >= bag_slots.size():
		return false
	var slot: Dictionary = bag_slots[bag_index]
	if slot.is_empty():
		return false
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var cnt: int = int(slot.get("count", 0))
	var leftover: int = _add_to_container(storage_slots, item_id, cnt)
	if leftover == cnt:
		return false
	if leftover <= 0:
		bag_slots[bag_index] = {}
	else:
		slot["count"] = leftover
	inventory_changed.emit()
	storage_changed.emit()
	return true


func transfer_storage_to_bag(storage_index: int) -> bool:
	_init_empty_storage()
	if storage_index < 0 or storage_index >= storage_slots.size():
		return false
	var slot: Dictionary = storage_slots[storage_index]
	if slot.is_empty():
		return false
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var cnt: int = int(slot.get("count", 0))
	var leftover: int = _add_to_container(bag_slots, item_id, cnt)
	if leftover == cnt:
		inventory_full.emit(item_id)
		return false
	if leftover <= 0:
		storage_slots[storage_index] = {}
	else:
		slot["count"] = leftover
	inventory_changed.emit()
	storage_changed.emit()
	return true


func reset_bag() -> void:
	bag_slots.clear()
	_init_empty_bag()
	selected_hotbar_index = 0
	inventory_changed.emit()
	hotbar_slot_changed.emit(selected_hotbar_index)


func seed_starter_loadout() -> void:
	for slot in bag_slots:
		if not slot.is_empty():
			return
	var starters: Array[Array] = [
		[&"tool_hoe", 1],
		[&"tool_watering_can", 1],
		[&"tool_axe", 1],
		[&"tool_pickaxe", 1],
		[&"seed_turnip", 6],
		[&"seed_carrot", 4],
		[&"seed_potato", 4],
		[&"seed_pumpkin", 2],
	]
	for i in range(starters.size()):
		bag_slots[i] = {
			"item_id": String(starters[i][0]),
			"count": int(starters[i][1]),
		}
	inventory_changed.emit()


func select_hotbar_slot(index: int) -> void:
	var clamped: int = clampi(index, 0, HOTBAR_SLOT_COUNT - 1)
	if clamped != selected_hotbar_index:
		selected_hotbar_index = clamped
		hotbar_slot_changed.emit(selected_hotbar_index)


func get_active_slot() -> Dictionary:
	if selected_hotbar_index >= 0 and selected_hotbar_index < bag_slots.size():
		return bag_slots[selected_hotbar_index]
	return {}


func can_add_item(item_id: StringName, count: int) -> bool:
	if count <= 0:
		return true
	var max_stack: int = get_max_stack_for(item_id)
	var capacity: int = 0
	var id_str: String = String(item_id)
	for slot in bag_slots:
		if slot.is_empty():
			capacity += max_stack
		elif slot.get("item_id", "") == id_str:
			capacity += maxi(0, max_stack - int(slot.get("count", 0)))
		if capacity >= count:
			return true
	return false


## Adds up to `count` of `item_id` into bag_slots.
## Returns leftover count that could not fit (0 means all added). Never deletes overflow items.
func add_item(item_id: StringName, count: int) -> int:
	if count <= 0 or item_id == &"":
		return 0

	var max_stack: int = get_max_stack_for(item_id)
	var id_str: String = String(item_id)
	var remaining: int = count

	# 1. Fill existing partial stacks
	for i in range(bag_slots.size()):
		if remaining <= 0:
			break
		var slot: Dictionary = bag_slots[i]
		if slot.get("item_id", "") == id_str:
			var cur: int = int(slot.get("count", 0))
			var space: int = maxi(0, max_stack - cur)
			if space > 0:
				var to_add: int = mini(space, remaining)
				slot["count"] = cur + to_add
				remaining -= to_add

	# 2. Fill empty slots
	for i in range(bag_slots.size()):
		if remaining <= 0:
			break
		if bag_slots[i].is_empty():
			var to_add: int = mini(max_stack, remaining)
			bag_slots[i] = {
				"item_id": id_str,
				"count": to_add,
			}
			remaining -= to_add

	if remaining < count:
		inventory_changed.emit()
	if remaining > 0:
		inventory_full.emit(item_id)
	return remaining


func count_item(item_id: StringName) -> int:
	var id_str: String = String(item_id)
	var total: int = 0
	for slot in bag_slots:
		if slot.get("item_id", "") == id_str:
			total += int(slot.get("count", 0))
	return total


func remove_item(item_id: StringName, count: int) -> bool:
	if count <= 0:
		return true
	if count_item(item_id) < count:
		return false

	var id_str: String = String(item_id)
	var remaining: int = count
	for i in range(bag_slots.size() - 1, -1, -1):
		if remaining <= 0:
			break
		var slot: Dictionary = bag_slots[i]
		if slot.get("item_id", "") == id_str:
			var cur: int = int(slot.get("count", 0))
			var take: int = mini(cur, remaining)
			cur -= take
			remaining -= take
			if cur <= 0:
				bag_slots[i] = {}
			else:
				slot["count"] = cur

	inventory_changed.emit()
	return true


func consume_from_slot(slot_index: int, count: int = 1) -> bool:
	if slot_index < 0 or slot_index >= bag_slots.size() or count <= 0:
		return false
	var slot: Dictionary = bag_slots[slot_index]
	if slot.is_empty():
		return false
	var cur: int = int(slot.get("count", 0))
	if cur < count:
		return false
	cur -= count
	if cur <= 0:
		bag_slots[slot_index] = {}
	else:
		slot["count"] = cur
	inventory_changed.emit()
	return true


func add_coins(delta: int) -> void:
	coins = maxi(0, coins + delta)
	coins_changed.emit(coins)
