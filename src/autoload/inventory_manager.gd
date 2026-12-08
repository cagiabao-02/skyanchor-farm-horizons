extends Node
## Manages player bag (20 slots, max stack 99), home storage, coins, hotbar slot,
## and immutable ItemData / CropData registries loaded from res://data/.

const BAG_SLOT_COUNT: int = 20
const STORAGE_SLOT_COUNT: int = 20
const HOTBAR_SLOT_COUNT: int = 9
const DEFAULT_MAX_STACK: int = 99
const DEFAULT_CHEST_ID: String = "home_default"
const ITEMS_DIR: String = "res://data/items"
const CROPS_DIR: String = "res://data/crops"
const RECIPES_DIR: String = "res://data/recipes"

signal inventory_changed()
signal storage_changed()
signal hotbar_slot_changed(index: int)
signal coins_changed(amount: int)
signal inventory_full(item_id: StringName)
signal recipe_crafted(recipe_id: StringName)
signal tool_upgraded(tool_id: StringName, new_tier: int)
signal collection_updated()

var coins: int = 100
var selected_hotbar_index: int = 0
var bag_slots: Array[Dictionary] = []
var storage_slots: Array[Dictionary] = []
var chest_storages: Dictionary = {} # String (chest_id) -> Array[Dictionary]
var tool_tiers: Dictionary = {} # StringName -> int
var discovered_items: Dictionary = {} # StringName -> int (cumulative collected)
var crafted_recipes: Dictionary = {} # StringName -> int (times crafted)

var _item_registry: Dictionary = {}
var _crop_registry: Dictionary = {}
var _recipe_registry: Dictionary = {}


func _ready() -> void:
	load_registries()
	_init_empty_bag()
	_init_empty_storage()
	seed_starter_loadout()


func load_registries() -> void:
	_item_registry.clear()
	_crop_registry.clear()
	_recipe_registry.clear()
	_load_dir_into_registry(ITEMS_DIR, _item_registry, &"item_id")
	_load_dir_into_registry(CROPS_DIR, _crop_registry, &"crop_id")
	_load_dir_into_registry(RECIPES_DIR, _recipe_registry, &"recipe_id")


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


func get_recipe_data(recipe_id: StringName) -> RecipeData:
	return _recipe_registry.get(recipe_id, null) as RecipeData


func get_all_registered_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for res in _item_registry.values():
		var d: ItemData = res as ItemData
		if d != null:
			out.append(d)
	out.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		if int(a.category) != int(b.category):
			return int(a.category) < int(b.category)
		return a.display_name < b.display_name
	)
	return out


func get_all_registered_recipes() -> Array[RecipeData]:
	var out: Array[RecipeData] = []
	for res in _recipe_registry.values():
		var r: RecipeData = res as RecipeData
		if r != null:
			out.append(r)
	out.sort_custom(func(a: RecipeData, b: RecipeData) -> bool:
		if int(a.station) != int(b.station):
			return int(a.station) < int(b.station)
		return a.display_name < b.display_name
	)
	return out


func record_item_collected(item_id: StringName, count: int = 1) -> void:
	if item_id == &"" or count <= 0:
		return
	var prev: int = int(discovered_items.get(item_id, 0))
	discovered_items[item_id] = prev + count
	collection_updated.emit()


func record_recipe_crafted(recipe_id: StringName) -> void:
	if recipe_id == &"":
		return
	var prev: int = int(crafted_recipes.get(recipe_id, 0))
	crafted_recipes[recipe_id] = prev + 1
	collection_updated.emit()


func reset_collection() -> void:
	discovered_items.clear()
	crafted_recipes.clear()
	collection_updated.emit()


func get_recipes_for_station(station: RecipeData.StationType) -> Array[RecipeData]:
	var out: Array[RecipeData] = []
	for res in _recipe_registry.values():
		var r: RecipeData = res as RecipeData
		if r != null and (
			r.station == station
			or (station == RecipeData.StationType.KITCHEN and r.station == RecipeData.StationType.CAMPFIRE)
		):
			out.append(r)
	out.sort_custom(func(a: RecipeData, b: RecipeData) -> bool:
		if a.coin_cost != b.coin_cost:
			return a.coin_cost < b.coin_cost
		return a.display_name < b.display_name
	)
	return out


func get_tool_tier(tool_id: StringName) -> int:
	if tool_tiers.has(tool_id):
		return int(tool_tiers[tool_id])
	var data: ItemData = get_item_data(tool_id)
	return data.tool_tier if data != null else 1


func get_max_stack_for(item_id: StringName) -> int:
	var data: ItemData = get_item_data(item_id)
	if data != null:
		return maxi(1, data.max_stack)
	return DEFAULT_MAX_STACK


func _load_dir_into_registry(dir_path: String, target: Dictionary, key_prop: StringName) -> void:
	var seen: Dictionary = {}
	for raw_fn in ResourceLoader.list_directory(dir_path):
		var fn: String = String(raw_fn).trim_suffix(".remap")
		if seen.has(fn):
			continue
		if fn.ends_with(".tres") or fn.ends_with(".res"):
			seen[fn] = true
			var res: Resource = load(dir_path.path_join(fn))
			if res != null:
				var id_val: StringName = StringName(res.get(key_prop))
				if id_val != &"":
					target[id_val] = res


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
	chest_storages.clear()
	_init_empty_storage()
	storage_changed.emit()


func get_chest_slots(chest_id: String = DEFAULT_CHEST_ID) -> Array[Dictionary]:
	if chest_id.is_empty() or chest_id == DEFAULT_CHEST_ID:
		_init_empty_storage()
		return storage_slots
	if not chest_storages.has(chest_id):
		var fresh: Array[Dictionary] = []
		for _i in range(STORAGE_SLOT_COUNT):
			fresh.append({})
		chest_storages[chest_id] = fresh
	return chest_storages[chest_id] as Array[Dictionary]


func is_chest_empty(chest_id: String) -> bool:
	var slots: Array[Dictionary] = get_chest_slots(chest_id)
	for slot in slots:
		if not slot.is_empty() and int(slot.get("count", 0)) > 0:
			return false
	return true


func remove_chest_storage(chest_id: String) -> void:
	if chest_id != DEFAULT_CHEST_ID and chest_storages.has(chest_id):
		chest_storages.erase(chest_id)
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


func transfer_bag_to_storage(bag_index: int, chest_id: String = DEFAULT_CHEST_ID) -> bool:
	var target_storage: Array[Dictionary] = get_chest_slots(chest_id)
	if bag_index < 0 or bag_index >= bag_slots.size():
		return false
	var slot: Dictionary = bag_slots[bag_index]
	if slot.is_empty():
		return false
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var cnt: int = int(slot.get("count", 0))
	var leftover: int = _add_to_container(target_storage, item_id, cnt)
	if leftover == cnt:
		return false
	if leftover <= 0:
		bag_slots[bag_index] = {}
	else:
		slot["count"] = leftover
	inventory_changed.emit()
	storage_changed.emit()
	return true


func transfer_storage_to_bag(storage_index: int, chest_id: String = DEFAULT_CHEST_ID) -> bool:
	var target_storage: Array[Dictionary] = get_chest_slots(chest_id)
	if storage_index < 0 or storage_index >= target_storage.size():
		return false
	var slot: Dictionary = target_storage[storage_index]
	if slot.is_empty():
		return false
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var cnt: int = int(slot.get("count", 0))
	var leftover: int = _add_to_container(bag_slots, item_id, cnt)
	if leftover == cnt:
		inventory_full.emit(item_id)
		return false
	if leftover <= 0:
		target_storage[storage_index] = {}
	else:
		slot["count"] = leftover
	inventory_changed.emit()
	storage_changed.emit()
	return true


func _category_sort_rank(cat: ItemData.ItemCategory) -> int:
	match cat:
		ItemData.ItemCategory.TOOL:
			return 0
		ItemData.ItemCategory.ANCHOR:
			return 1
		ItemData.ItemCategory.SEED:
			return 2
		ItemData.ItemCategory.CROP:
			return 3
		ItemData.ItemCategory.FISH:
			return 4
		ItemData.ItemCategory.FOOD:
			return 5
		ItemData.ItemCategory.ORE:
			return 6
		ItemData.ItemCategory.BAR:
			return 7
		ItemData.ItemCategory.RARE:
			return 8
		ItemData.ItemCategory.MATERIAL:
			return 9
	return 10


func _sort_container(container: Array[Dictionary]) -> bool:
	var totals: Dictionary = {} # StringName -> int
	var before_snapshot: Array[Dictionary] = []
	for s in container:
		before_snapshot.append(s.duplicate(true))
		if s.is_empty():
			continue
		var iid: StringName = StringName(s.get("item_id", ""))
		var cnt: int = int(s.get("count", 0))
		if iid != &"" and cnt > 0:
			totals[iid] = int(totals.get(iid, 0)) + cnt

	var keys: Array[StringName] = []
	for k in totals.keys():
		keys.append(k as StringName)
	keys.sort_custom(func(a: StringName, b: StringName) -> bool:
		var da: ItemData = get_item_data(a)
		var db: ItemData = get_item_data(b)
		var ra: int = _category_sort_rank(da.category) if da != null else 99
		var rb: int = _category_sort_rank(db.category) if db != null else 99
		if ra != rb:
			return ra < rb
		var na: String = da.display_name if da != null else String(a)
		var nb: String = db.display_name if db != null else String(b)
		if na != nb:
			return na < nb
		return String(a) < String(b)
	)

	var packed: Array[Dictionary] = []
	for iid in keys:
		var rem: int = int(totals[iid])
		var ms: int = maxi(1, get_max_stack_for(iid))
		var id_str: String = String(iid)
		while rem > 0 and packed.size() < container.size():
			var take: int = mini(ms, rem)
			packed.append({ "item_id": id_str, "count": take })
			rem -= take

	while packed.size() < container.size():
		packed.append({})

	var changed: bool = false
	for i in range(container.size()):
		if container[i] != packed[i]:
			changed = true
		container[i] = packed[i]
	return changed


func sort_bag() -> bool:
	var changed: bool = _sort_container(bag_slots)
	if changed:
		inventory_changed.emit()
	return changed


func sort_storage(chest_id: String = DEFAULT_CHEST_ID) -> bool:
	var target_storage: Array[Dictionary] = get_chest_slots(chest_id)
	var changed: bool = _sort_container(target_storage)
	if changed:
		storage_changed.emit()
	return changed


func quick_stack_bag_to_storage(chest_id: String = DEFAULT_CHEST_ID) -> Dictionary:
	var target_storage: Array[Dictionary] = get_chest_slots(chest_id)
	var chest_item_ids: Dictionary = {} # StringName -> true
	for s in target_storage:
		if s.is_empty():
			continue
		var sid: StringName = StringName(s.get("item_id", ""))
		if sid != &"" and int(s.get("count", 0)) > 0:
			chest_item_ids[sid] = true

	if chest_item_ids.is_empty():
		return {
			"moved_count": 0,
			"moved_types": 0,
			"message": "Rương đang trống — hãy cất sẵn ít nhất 1 món làm mẫu trước khi Cất nhanh!",
		}

	var moved_count: int = 0
	var moved_types_set: Dictionary = {}
	for i in range(bag_slots.size()):
		var slot: Dictionary = bag_slots[i]
		if slot.is_empty():
			continue
		var iid: StringName = StringName(slot.get("item_id", ""))
		var cnt: int = int(slot.get("count", 0))
		if iid == &"" or cnt <= 0 or not chest_item_ids.has(iid):
			continue
		var d: ItemData = get_item_data(iid)
		if d != null and (d.category == ItemData.ItemCategory.TOOL or d.category == ItemData.ItemCategory.ANCHOR):
			continue
		var leftover: int = _add_to_container(target_storage, iid, cnt)
		var moved_here: int = cnt - leftover
		if moved_here > 0:
			moved_count += moved_here
			moved_types_set[iid] = true
			if leftover <= 0:
				bag_slots[i] = {}
			else:
				slot["count"] = leftover

	if moved_count > 0:
		inventory_changed.emit()
		storage_changed.emit()
		return {
			"moved_count": moved_count,
			"moved_types": moved_types_set.size(),
			"message": "Đã cất nhanh %d vật phẩm (%d loại) vào rương!" % [moved_count, moved_types_set.size()],
		}
	return {
		"moved_count": 0,
		"moved_types": 0,
		"message": "Không có vật phẩm nào trong túi khớp với đồ trong rương (hoặc rương đã đầy).",
	}


func swap_or_merge_bag_slots(from_index: int, to_index: int) -> bool:
	if from_index < 0 or from_index >= bag_slots.size():
		return false
	if to_index < 0 or to_index >= bag_slots.size():
		return false
	if from_index == to_index:
		return false
	var src: Dictionary = bag_slots[from_index]
	if src.is_empty():
		return false

	var dst: Dictionary = bag_slots[to_index]
	var src_id: String = String(src.get("item_id", ""))
	var dst_id: String = String(dst.get("item_id", ""))
	if not dst.is_empty() and src_id == dst_id and not src_id.is_empty():
		var max_stack: int = get_max_stack_for(StringName(src_id))
		var dst_cnt: int = int(dst.get("count", 0))
		var src_cnt: int = int(src.get("count", 0))
		var space: int = maxi(0, max_stack - dst_cnt)
		if space > 0:
			var move_qty: int = mini(space, src_cnt)
			dst["count"] = dst_cnt + move_qty
			if src_cnt - move_qty <= 0:
				bag_slots[from_index] = {}
			else:
				src["count"] = src_cnt - move_qty
			inventory_changed.emit()
			return true

	bag_slots[to_index] = src
	bag_slots[from_index] = dst
	inventory_changed.emit()
	return true


func swap_or_merge_container_slots(
	from_is_bag: bool,
	from_index: int,
	to_is_bag: bool,
	to_index: int,
	chest_id: String = DEFAULT_CHEST_ID
) -> bool:
	var target_storage: Array[Dictionary] = get_chest_slots(chest_id)
	var src_arr: Array[Dictionary] = bag_slots if from_is_bag else target_storage
	var dst_arr: Array[Dictionary] = bag_slots if to_is_bag else target_storage
	if from_index < 0 or from_index >= src_arr.size():
		return false
	if to_index < 0 or to_index >= dst_arr.size():
		return false
	if from_is_bag == to_is_bag and from_index == to_index:
		return false
	var src: Dictionary = src_arr[from_index]
	if src.is_empty():
		return false

	var dst: Dictionary = dst_arr[to_index]
	var src_id: String = String(src.get("item_id", ""))
	var dst_id: String = String(dst.get("item_id", ""))
	if not dst.is_empty() and src_id == dst_id and not src_id.is_empty():
		var max_stack: int = get_max_stack_for(StringName(src_id))
		var dst_cnt: int = int(dst.get("count", 0))
		var src_cnt: int = int(src.get("count", 0))
		var space: int = maxi(0, max_stack - dst_cnt)
		if space > 0:
			var move_qty: int = mini(space, src_cnt)
			dst["count"] = dst_cnt + move_qty
			if src_cnt - move_qty <= 0:
				src_arr[from_index] = {}
			else:
				src["count"] = src_cnt - move_qty
			if from_is_bag or to_is_bag:
				inventory_changed.emit()
			if not from_is_bag or not to_is_bag:
				storage_changed.emit()
			return true

	dst_arr[to_index] = src
	src_arr[from_index] = dst
	if from_is_bag or to_is_bag:
		inventory_changed.emit()
	if not from_is_bag or not to_is_bag:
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


func get_selected_hotbar_item_id() -> StringName:
	var slot: Dictionary = get_active_slot()
	if slot.is_empty():
		return &""
	return StringName(String(slot.get("item_id", "")))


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
		record_item_collected(item_id, count - remaining)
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


func discard_bag_slot(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= bag_slots.size():
		return { "ok": false, "message": "Ô túi đồ không hợp lệ." }
	var slot: Dictionary = bag_slots[slot_index]
	if slot.is_empty():
		return { "ok": false, "message": "Ô trống." }
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var cnt: int = int(slot.get("count", 0))
	var data: ItemData = get_item_data(item_id)
	if data != null and (
		data.is_protected_from_sell
		or data.category == ItemData.ItemCategory.TOOL
		or data.category == ItemData.ItemCategory.ANCHOR
	):
		return {
			"ok": false,
			"protected": true,
			"message": "Không thể vứt bỏ %s!" % data.display_name,
		}
	bag_slots[slot_index] = {}
	inventory_changed.emit()
	var label: String = data.display_name if data != null else String(item_id)
	return {
		"ok": true,
		"item_id": item_id,
		"count": cnt,
		"message": "Đã vứt bỏ %s (x%d)!" % [label, cnt],
	}


func add_coins(delta: int) -> void:
	coins = maxi(0, coins + delta)
	coins_changed.emit(coins)


func get_buyable_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for res in _item_registry.values():
		var data: ItemData = res as ItemData
		if data != null and data.buy_price > 0:
			out.append(data)
	out.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		if a.buy_price != b.buy_price:
			return a.buy_price < b.buy_price
		return a.display_name < b.display_name
	)
	return out


func can_sell_slot(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= bag_slots.size():
		return { "allowed": false, "reason": "Ô túi đồ không hợp lệ." }
	var slot: Dictionary = bag_slots[slot_index]
	if slot.is_empty():
		return { "allowed": false, "reason": "Ô trống." }
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var data: ItemData = get_item_data(item_id)
	if data == null:
		return { "allowed": false, "reason": "Không tìm thấy thông tin vật phẩm." }
	if data.is_protected_from_sell or data.category == ItemData.ItemCategory.TOOL or data.category == ItemData.ItemCategory.ANCHOR:
		return {
			"allowed": false,
			"reason": "%s được bảo vệ — không thể bán nhầm!" % data.display_name,
		}
	if data.sell_price <= 0:
		return {
			"allowed": false,
			"reason": "%s không thể bán." % data.display_name,
		}
	return {
		"allowed": true,
		"reason": "",
		"unit_price": data.sell_price,
		"data": data,
	}


func sell_from_bag(slot_index: int, count: int = 1) -> Dictionary:
	var check: Dictionary = can_sell_slot(slot_index)
	if not bool(check.get("allowed", false)):
		return {
			"ok": false,
			"earned": 0,
			"sold": 0,
			"message": String(check.get("reason", "Không thể bán.")),
		}
	var slot: Dictionary = bag_slots[slot_index]
	var cur_count: int = int(slot.get("count", 0))
	var qty: int = clampi(count, 1, cur_count)
	var data: ItemData = check["data"] as ItemData
	if not consume_from_slot(slot_index, qty):
		return { "ok": false, "earned": 0, "sold": 0, "message": "Không thể trừ vật phẩm." }
	var earned: int = qty * data.sell_price
	var im_sell: Node = get_node_or_null("/root/IslandManager") if is_inside_tree() else null
	if im_sell != null and im_sell.has_method("get_lantern_sell_price_multiplier"):
		var sell_mult: float = float(im_sell.call("get_lantern_sell_price_multiplier"))
		if sell_mult > 1.001:
			earned = int(round(float(earned) * sell_mult))
	add_coins(earned)
	return {
		"ok": true,
		"earned": earned,
		"sold": qty,
		"item_id": data.item_id,
		"message": "Đã bán x%d %s (+%d Xu)!" % [qty, data.display_name, earned],
	}


func buy_item(item_id: StringName, count: int = 1) -> Dictionary:
	if count <= 0:
		return { "ok": false, "spent": 0, "bought": 0, "message": "Số lượng không hợp lệ." }
	var data: ItemData = get_item_data(item_id)
	if data == null or data.buy_price <= 0:
		return { "ok": false, "spent": 0, "bought": 0, "message": "Vật phẩm này không được bán." }
	var total_cost: int = data.buy_price * count
	if coins < total_cost:
		return {
			"ok": false,
			"spent": 0,
			"bought": 0,
			"message": "Không đủ Xu! Cần %d Xu (hiện có %d Xu)." % [total_cost, coins],
		}
	if not can_add_item(item_id, count):
		inventory_full.emit(item_id)
		return {
			"ok": false,
			"spent": 0,
			"bought": 0,
			"message": "Túi đồ đã đầy! Hãy cất bớt đồ trước khi mua.",
		}
	add_coins(-total_cost)
	add_item(item_id, count)
	return {
		"ok": true,
		"spent": total_cost,
		"bought": count,
		"item_id": item_id,
		"message": "Đã mua +%d %s (-%d Xu)!" % [count, data.display_name, total_cost],
	}


func can_craft_recipe(recipe: RecipeData, current_balloon_tier: int = 1) -> Dictionary:
	if recipe == null:
		return { "allowed": false, "reason": "Không tìm thấy công thức." }

	if recipe.required_synergy_island_id != &"":
		var ism: Node = get_node_or_null("/root/IslandManager") if is_inside_tree() else null
		var has_syn: bool = ism != null and ism.has_method("has_active_synergy") and bool(ism.call("has_active_synergy", recipe.required_synergy_island_id))
		if not has_syn:
			var syn_island_name: String = String(recipe.required_synergy_island_id)
			if ism != null and ism.has_method("get_conduit_synergy_spec"):
				var spec: Dictionary = ism.call("get_conduit_synergy_spec", recipe.required_synergy_island_id) as Dictionary
				syn_island_name = String(spec.get("island_name", syn_island_name))
			return {
				"allowed": false,
				"reason": "Cần nối Dây Gió Cộng Hưởng với %s!" % syn_island_name,
			}

	if recipe.effect_type == RecipeData.RecipeEffect.UPGRADE_TOOL:
		var cur_t: int = get_tool_tier(recipe.target_tool_id)
		if cur_t >= recipe.target_tier:
			return { "allowed": false, "reason": "Công cụ này đã đạt Cấp %d!" % recipe.target_tier }
		if recipe.target_tier > 2 and cur_t < recipe.target_tier - 1:
			return { "allowed": false, "reason": "Cần nâng cấp công cụ lên Cấp %d trước!" % (recipe.target_tier - 1) }
	elif recipe.effect_type == RecipeData.RecipeEffect.UPGRADE_BALLOON:
		if current_balloon_tier >= recipe.target_tier:
			return { "allowed": false, "reason": "Khinh khí cầu đã đạt Cấp %d!" % recipe.target_tier }
		if recipe.target_tier > 2 and current_balloon_tier < recipe.target_tier - 1:
			return { "allowed": false, "reason": "Cần nâng cấp Khinh khí cầu lên Cấp %d trước!" % (recipe.target_tier - 1) }

	for ing_key in recipe.ingredients.keys():
		var ing_id: StringName = StringName(ing_key)
		var need: int = int(recipe.ingredients[ing_key])
		var have: int = count_item(ing_id)
		if have < need:
			var ing_data: ItemData = get_item_data(ing_id)
			var ing_name: String = ing_data.display_name if ing_data != null else String(ing_id)
			return { "allowed": false, "reason": "Thiếu %s (%d/%d)." % [ing_name, have, need] }

	if recipe.coin_cost > 0 and coins < recipe.coin_cost:
		return {
			"allowed": false,
			"reason": "Không đủ Xu! Cần %d Xu (hiện có %d Xu)." % [recipe.coin_cost, coins],
		}

	if recipe.effect_type == RecipeData.RecipeEffect.ITEM:
		if recipe.output_item_id == &"" or not can_add_item(recipe.output_item_id, recipe.output_count):
			return { "allowed": false, "reason": "Túi đồ đã đầy! Hãy cất bớt đồ trước khi chế tạo." }

	return { "allowed": true, "reason": "" }


func craft_recipe(recipe_id: StringName, current_balloon_tier: int = 1) -> Dictionary:
	var recipe: RecipeData = get_recipe_data(recipe_id)
	var check: Dictionary = can_craft_recipe(recipe, current_balloon_tier)
	if not bool(check.get("allowed", false)):
		return { "ok": false, "message": String(check.get("reason", "Không thể chế tạo.")) }

	for ing_key in recipe.ingredients.keys():
		var ing_id: StringName = StringName(ing_key)
		var need: int = int(recipe.ingredients[ing_key])
		remove_item(ing_id, need)

	if recipe.coin_cost > 0:
		add_coins(-recipe.coin_cost)

	var out_item_id: StringName = &""
	var upgrade_balloon_tier: int = 0
	var msg: String = ""

	match recipe.effect_type:
		RecipeData.RecipeEffect.ITEM:
			add_item(recipe.output_item_id, recipe.output_count)
			out_item_id = recipe.output_item_id
			var out_data: ItemData = get_item_data(out_item_id)
			var out_name: String = out_data.display_name if out_data != null else recipe.display_name
			msg = "Chế tạo thành công +%d %s!" % [recipe.output_count, out_name]
		RecipeData.RecipeEffect.UPGRADE_TOOL:
			tool_tiers[recipe.target_tool_id] = recipe.target_tier
			out_item_id = recipe.target_tool_id
			tool_upgraded.emit(recipe.target_tool_id, recipe.target_tier)
			msg = "Đã nâng cấp %s!" % recipe.display_name
		RecipeData.RecipeEffect.UPGRADE_BALLOON:
			upgrade_balloon_tier = recipe.target_tier
			if recipe.target_tier == 2:
				msg = "Khinh khí cầu đã nâng lên Cấp 2 — mở tuyến Thánh Địa Tinh Thể, Đỉnh Vàng & Thảo Nguyên Màu Mỡ!"
			else:
				msg = "Khinh khí cầu đã nâng lên Cấp %d — chinh phục tầng mây cao nhất!" % recipe.target_tier

	record_recipe_crafted(recipe_id)
	recipe_crafted.emit(recipe_id)
	if is_inside_tree():
		var qm_cr: Node = get_node_or_null("/root/QuestManager")
		if qm_cr != null:
			qm_cr.call("record_action", "crafted", 1)
	return {
		"ok": true,
		"message": msg,
		"output_item_id": out_item_id,
		"upgrade_balloon_tier": upgrade_balloon_tier,
	}


func is_edible_item(item_id: StringName) -> bool:
	if item_id == &"":
		return false
	var data: ItemData = get_item_data(item_id)
	return data != null and data.energy_restore > 0


func try_eat_from_slot(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= bag_slots.size():
		return { "ok": false, "message": "Ô túi đồ không hợp lệ." }
	var slot: Dictionary = bag_slots[slot_index]
	if slot.is_empty():
		return { "ok": false, "message": "Không có vật phẩm để ăn." }
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var data: ItemData = get_item_data(item_id)
	if data == null or data.energy_restore <= 0:
		return { "ok": false, "message": "Vật phẩm này không thể ăn." }
	if GameManager.energy >= GameManager.max_energy and GameManager.hp >= GameManager.max_hp:
		return {
			"ok": false,
			"full": true,
			"message": "Năng lượng & HP đều đã đầy rồi!",
		}
	if not consume_from_slot(slot_index, 1):
		return { "ok": false, "message": "Không thể dùng vật phẩm này." }
	var before: int = GameManager.energy
	GameManager.add_energy(data.energy_restore)
	GameManager.heal_hp(maxi(5, int(round(float(data.energy_restore) * 0.5))))
	var gained: int = GameManager.energy - before
	return {
		"ok": true,
		"item_id": item_id,
		"restored": gained,
		"energy_restore": data.energy_restore,
		"message": "Đã ăn %s (+%d Năng lượng)!" % [data.display_name, gained],
	}
