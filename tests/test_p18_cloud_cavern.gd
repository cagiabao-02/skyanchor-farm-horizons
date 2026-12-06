extends RefCounted
## Unit tests for Phase P18 — Cloud Cavern Expedition (Hầm Mỏ Khí Quyển 10 Tầng):
## - Deterministic daily floor seed (never rerolls same day, changes across floors/days)
## - Elevator unlock milestones at Floor 5 and Floor 10 via cavern_max_floor
## - Milestone treasure chests on Floor 5 & Floor 10 grant Thunder Shard, Celestial Jade, Gold Bar, Coins (once per floor)
## - SaveManager JSON v1 round-trip of cavern_max_floor & cavern_claimed_chests
## - Scene, UI, mineral items, and 4 Sprout Lands sprites exist & load cleanly

var passed: int = 0
var failed: int = 0
var errors: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		errors.append(msg)


func run() -> Dictionary:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return { "passed": passed, "failed": failed, "errors": errors }
	var root: Window = tree.root
	var ism: Node = root.get_node_or_null("IslandManager")
	var inv: Node = root.get_node_or_null("InventoryManager")
	var tm: Node = root.get_node_or_null("TimeManager")
	var gm: Node = root.get_node_or_null("GameManager")
	var save_script: Script = load("res://src/autoload/save_manager.gd") as Script

	_assert(ism != null and inv != null and tm != null, "Core autoloads should be present")
	if ism == null or inv == null or tm == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	ism.call("reset_world", 181818)
	inv.call("reset_bag")
	inv.set("coins", 100)

	# 1. Deterministic floor seed (no same-day reroll)
	var s1a: int = int(ism.call("get_cavern_floor_seed", 3, 1))
	var s1b: int = int(ism.call("get_cavern_floor_seed", 3, 1))
	var s2: int = int(ism.call("get_cavern_floor_seed", 3, 2))
	var s_next_day: int = int(ism.call("get_cavern_floor_seed", 4, 1))
	_assert(s1a == s1b, "Cavern floor seed must be deterministic for same day & floor")
	_assert(s1a != s2, "Different cavern floors should have different seeds")
	_assert(s1a != s_next_day, "Different days should produce fresh cavern seeds")

	# 2. Initial elevator state: only Floor 1 unlocked; Floor 5 & 10 locked
	var elev0: Array = ism.call("get_unlocked_elevator_floors") as Array
	_assert(elev0.size() == 1 and int(elev0[0]) == 1, "Only Floor 1 elevator should be unlocked initially")
	_assert(bool((ism.call("can_enter_cavern_floor", 1, false) as Dictionary).get("ok", false)), "Floor 1 should be enterable")
	_assert(not bool((ism.call("can_enter_cavern_floor", 5, false) as Dictionary).get("ok", true)), "Floor 5 elevator should be locked initially")
	_assert(not bool((ism.call("can_enter_cavern_floor", 10, false) as Dictionary).get("ok", true)), "Floor 10 elevator should be locked initially")

	# 3. Reaching Floor 5 & Floor 10 unlocks permanent elevators
	ism.call("record_cavern_floor_reached", 5)
	_assert(int(ism.get("cavern_max_floor")) == 5, "cavern_max_floor should update to 5")
	_assert(bool((ism.call("can_enter_cavern_floor", 5, false) as Dictionary).get("ok", false)), "Floor 5 elevator should unlock after reaching Floor 5")
	_assert((ism.call("get_unlocked_elevator_floors") as Array).size() == 2, "2 elevator floors (1, 5) should be unlocked")

	ism.call("record_cavern_floor_reached", 10)
	_assert(int(ism.get("cavern_max_floor")) == 10, "cavern_max_floor should update to 10")
	_assert(bool((ism.call("can_enter_cavern_floor", 10, false) as Dictionary).get("ok", false)), "Floor 10 elevator should unlock after reaching Floor 10")
	_assert((ism.call("get_unlocked_elevator_floors") as Array).size() == 3, "All 3 elevator floors (1, 5, 10) should be unlocked")

	# 4. Milestone Treasure Chests on Floor 5 & Floor 10 (once per floor)
	var c5: Dictionary = ism.call("claim_cavern_milestone_chest", 5) as Dictionary
	_assert(bool(c5.get("ok", false)), "Claiming Floor 5 chest should succeed")
	_assert(int(inv.call("count_item", &"ore_thunder_shard")) == 3, "Floor 5 chest should grant 3 Thunder Shards")
	_assert(int(inv.call("count_item", &"bar_gold")) == 2, "Floor 5 chest should grant 2 Gold Bars")
	_assert(int(inv.get("coins")) == 350, "Floor 5 chest should grant +250 Xu")

	var c5_dup: Dictionary = ism.call("claim_cavern_milestone_chest", 5) as Dictionary
	_assert(not bool(c5_dup.get("ok", true)), "Floor 5 chest cannot be claimed twice")

	var c10: Dictionary = ism.call("claim_cavern_milestone_chest", 10) as Dictionary
	_assert(bool(c10.get("ok", false)), "Claiming Floor 10 chest should succeed")
	_assert(int(inv.call("count_item", &"ore_celestial_jade")) == 3, "Floor 10 chest should grant 3 Celestial Jade")
	_assert(int(inv.call("count_item", &"ore_thunder_shard")) == 5, "Floor 10 chest should add 2 more Thunder Shards (total 5)")
	_assert(int(inv.get("coins")) == 950, "Floor 10 chest should grant +600 Xu")

	# 5. SaveManager JSON v1 round-trip
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	ism.call("reset_world", 99999)
	_assert(int(ism.get("cavern_max_floor")) == 0, "reset_world should reset cavern_max_floor to 0")
	_assert((ism.get("cavern_claimed_chests") as Array).is_empty(), "reset_world should clear cavern_claimed_chests")
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert(int(ism.get("cavern_max_floor")) == 10, "Save/Load should restore cavern_max_floor=10")
	_assert(bool(ism.call("is_cavern_chest_claimed", 5)) and bool(ism.call("is_cavern_chest_claimed", 10)), "Save/Load should restore claimed chests for Floor 5 & 10")

	# 6. Mineral ItemData, Scene, UI, and 4 sprite assets
	var ts_item: ItemData = inv.call("get_item_data", &"ore_thunder_shard") as ItemData
	var cj_item: ItemData = inv.call("get_item_data", &"ore_celestial_jade") as ItemData
	_assert(ts_item != null and ts_item.icon != null and ts_item.sell_price == 165, "ore_thunder_shard should register with icon and 165 Xu")
	_assert(cj_item != null and cj_item.icon != null and cj_item.sell_price == 230, "ore_celestial_jade should register with icon and 230 Xu")
	_assert(ResourceLoader.exists("res://scenes/islands/cloud_cavern.tscn"), "cloud_cavern.tscn should exist")
	_assert(load("res://src/ui/cavern_elevator_ui.gd") != null, "cavern_elevator_ui.gd should load cleanly")
	for p in [
		"res://assets/sprites/items/ore_thunder_shard.png",
		"res://assets/sprites/items/ore_celestial_jade.png",
		"res://assets/sprites/props/cavern_ladder.png",
		"res://assets/sprites/buildings/cavern_entrance.png",
	]:
		_assert(ResourceLoader.exists(p), "Asset %s should exist" % p)

	# Clean reset
	ism.call("reset_world", 20261129)
	inv.call("reset_bag")

	return { "passed": passed, "failed": failed, "errors": errors }
