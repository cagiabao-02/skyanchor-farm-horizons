extends RefCounted
## Unit tests for P20: Scout Balloon Fleet (unlock 1-3 mini balloons, 3 expedition routes,
## Sky-Creature companion +25% jackpot bonus, time/overnight completion, full-bag protection,
## Satellite Map Shard item, and SaveManager JSON v1 persistence).

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("    [FAIL] %s" % msg)


func run() -> Dictionary:
	_passed = 0
	_failed = 0

	IslandManager.reset_world(202020)
	InventoryManager.reset_bag()
	InventoryManager.coins = 100
	TimeManager.reset_for_new_game()

	# 1. Satellite Map Shard item resource
	var shard: ItemData = InventoryManager.get_item_data(&"rare_satellite_map_shard")
	_assert(shard != null, "rare_satellite_map_shard should be registered in InventoryManager")
	_assert(shard != null and shard.sell_price == 120, "Satellite Map Shard sell price should be 120")

	# 2. Unlocking Scout Balloons 1 -> 2 -> 3
	_assert(IslandManager.scout_balloons_unlocked == 0, "Should start with 0 unlocked scout balloons")
	var fail_u1: Dictionary = IslandManager.unlock_next_scout_balloon()
	_assert(not bool(fail_u1.get("ok", true)), "Unlocking #1 without materials/coins should fail")

	InventoryManager.coins = 3000
	InventoryManager.add_item(&"material_wood", 40)
	InventoryManager.add_item(&"bar_iron", 5)
	InventoryManager.add_item(&"bar_gold", 5)
	InventoryManager.add_item(&"rare_light_silk", 5)
	InventoryManager.add_item(&"ore_thunder_shard", 5)

	var u1: Dictionary = IslandManager.unlock_next_scout_balloon()
	_assert(bool(u1.get("ok", false)) and IslandManager.scout_balloons_unlocked == 1, "Unlock #1 should succeed")
	var u2: Dictionary = IslandManager.unlock_next_scout_balloon()
	_assert(bool(u2.get("ok", false)) and IslandManager.scout_balloons_unlocked == 2, "Unlock #2 should succeed")
	var u3: Dictionary = IslandManager.unlock_next_scout_balloon()
	_assert(bool(u3.get("ok", false)) and IslandManager.scout_balloons_unlocked == 3, "Unlock #3 should succeed")
	var u4: Dictionary = IslandManager.unlock_next_scout_balloon()
	_assert(not bool(u4.get("ok", true)), "Unlocking beyond MAX_SCOUT_BALLOONS (3) should fail")

	# 3. Dispatching missions & Sky-Creature companion double-assignment guard
	IslandManager.sky_creatures.append({ "uid": "sc_test_01", "species": "cloud_jelly", "name": "Sứa Mây" })
	var d0: Dictionary = IslandManager.dispatch_scout_balloon(0, &"cloud_treasure", "sc_test_01")
	_assert(bool(d0.get("ok", false)), "Dispatching slot 0 with Sky Creature should succeed")
	_assert(IslandManager.is_scout_slot_busy(0), "Slot 0 should now be busy")
	_assert(IslandManager.is_companion_on_scout_mission("sc_test_01"), "Companion should be marked on mission")

	var dup_slot: Dictionary = IslandManager.dispatch_scout_balloon(0, &"sky_trade", "")
	_assert(not bool(dup_slot.get("ok", true)), "Cannot dispatch already-busy slot 0")

	var dup_comp: Dictionary = IslandManager.dispatch_scout_balloon(1, &"deep_ore", "sc_test_01")
	_assert(not bool(dup_comp.get("ok", true)), "Cannot assign same companion to two simultaneous missions")

	var d1: Dictionary = IslandManager.dispatch_scout_balloon(1, &"deep_ore", "")
	var d2: Dictionary = IslandManager.dispatch_scout_balloon(2, &"sky_trade", "")
	_assert(bool(d1.get("ok", false)) and bool(d2.get("ok", false)), "Dispatching slots 1 and 2 should succeed")

	# 4. Time progression & readiness (not ready immediately; ready after duration or next day)
	_assert(not IslandManager.is_scout_slot_ready(0, TimeManager.day, TimeManager.minutes_in_day), "Slot 0 should not be ready immediately")
	_assert(IslandManager.get_scout_remaining_minutes(0, TimeManager.day, TimeManager.minutes_in_day) == 240, "Cloud Treasure should take 240 mins")
	var early_claim: Dictionary = IslandManager.claim_scout_mission(0, TimeManager.day, TimeManager.minutes_in_day + 60)
	_assert(not bool(early_claim.get("ok", true)), "Claiming before return time should fail")

	# Ready after 240 mins on same day
	_assert(IslandManager.is_scout_slot_ready(0, TimeManager.day, TimeManager.minutes_in_day + 240), "Slot 0 should be ready after 240 mins")
	# Ready overnight on Day 2
	_assert(IslandManager.is_scout_slot_ready(1, TimeManager.day + 1, TimeManager.START_HOUR * 60), "Slot 1 should be ready overnight on next day")
	_assert(IslandManager.get_ready_scout_count(TimeManager.day + 1, TimeManager.START_HOUR * 60) == 3, "All 3 slots should be ready on next day")

	# 5. SaveManager JSON v1 roundtrip BEFORE claiming
	var snap: Dictionary = SaveManager.build_snapshot_from_managers(TimeManager, InventoryManager, IslandManager, GameManager)
	IslandManager.reset_world(99999)
	_assert(IslandManager.scout_balloons_unlocked == 0 and IslandManager.scout_missions.is_empty(), "reset_world should clear scout fleet")
	var ok_load: bool = SaveManager.apply_snapshot_to_managers(snap, TimeManager, InventoryManager, IslandManager, GameManager)
	_assert(ok_load, "SaveManager should restore scout fleet snapshot")
	_assert(IslandManager.scout_balloons_unlocked == 3, "Should restore scout_balloons_unlocked=3")
	_assert(IslandManager.is_scout_slot_busy(0) and IslandManager.is_scout_slot_busy(1) and IslandManager.is_scout_slot_busy(2), "Should restore all 3 active missions")
	_assert(IslandManager.is_companion_on_scout_mission("sc_test_01"), "Should restore companion assignment")

	# 6. Claiming all 3 missions grants coins/items and frees slots
	var coins_before: int = InventoryManager.coins
	var c0: Dictionary = IslandManager.claim_scout_mission(0, TimeManager.day + 1, 360)
	var c1: Dictionary = IslandManager.claim_scout_mission(1, TimeManager.day + 1, 360)
	var c2: Dictionary = IslandManager.claim_scout_mission(2, TimeManager.day + 1, 360)
	_assert(bool(c0.get("ok", false)) and bool(c1.get("ok", false)) and bool(c2.get("ok", false)), "All 3 mission claims should succeed")
	_assert(InventoryManager.coins > coins_before, "Claiming treasure & trade missions should award coins")
	_assert(not IslandManager.is_scout_slot_busy(0) and not IslandManager.is_scout_slot_busy(1) and not IslandManager.is_scout_slot_busy(2), "All 3 slots should be idle after claiming")
	_assert(not IslandManager.is_companion_on_scout_mission("sc_test_01"), "Companion should be freed after mission claimed")

	# Clean up
	IslandManager.reset_world(20261129)
	InventoryManager.reset_bag()
	TimeManager.reset_for_new_game()

	return { "passed": _passed, "failed": _failed }
