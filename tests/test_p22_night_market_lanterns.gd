extends RefCounted
## Unit tests for P22: Floating Night Market & Sky Lantern Release Ceremony
## (Night schedule Day 5 & 7 / Aurora Layer 19:00-00:30, Night Market rare shop,
## 3-day Sky Lantern Wish buffs for Harvest/Fortune/Treasure, and SaveManager JSON v1 persistence).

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

	IslandManager.reset_world(222222)
	InventoryManager.reset_bag()
	InventoryManager.coins = 100
	TimeManager.reset_for_new_game()

	# 1. Night Market schedule (Day 5 & Day 7 from 19:00-00:30, or any night at Aurora 4500m)
	_assert(not IslandManager.is_night_market_open(5, 14), "Night Market should be closed at 14:00 on Day 5")
	_assert(IslandManager.is_night_market_open(5, 19), "Night Market should open at 19:00 on Day 5")
	_assert(IslandManager.is_night_market_open(7, 22), "Night Market should open at 22:00 on Day 7")
	_assert(IslandManager.is_night_market_open(7, 0), "Night Market should stay open at 00:00 on Day 7")
	_assert(not IslandManager.is_night_market_open(2, 20), "Night Market should be closed on Day 2 night at Sunwind")

	# Unlock Aurora altitude -> open ANY night at 19:00+
	IslandManager.skyheart_unlocked = true
	IslandManager.altitude_layer = IslandManager.AltitudeLayer.AURORA
	_assert(IslandManager.is_night_market_open(2, 20), "Night Market should open any night at Aurora Layer (4500m)")
	_assert(not IslandManager.is_night_market_open(2, 12), "Night Market should stay closed during daytime at Aurora")

	# 2. Buying Night Market rare offers
	InventoryManager.coins = 500
	var buy_res: Dictionary = IslandManager.buy_night_market_item(&"rare_satellite_map_shard")
	_assert(bool(buy_res.get("ok", false)), "Buying Satellite Map Shard from Night Market should succeed")
	_assert(InventoryManager.count_item(&"rare_satellite_map_shard") == 1, "Inventory should contain purchased shard")
	_assert(InventoryManager.coins == 220, "Coins should deduct 280 Xu (500 -> 220)")

	# 3. Sky Lantern Release & 3-day Wish Buffs
	var rel_h: Dictionary = IslandManager.release_sky_lantern(&"harvest", "sakura", 5)
	_assert(bool(rel_h.get("ok", false)), "Releasing Harvest Sky Lantern should succeed")
	_assert(IslandManager.get_active_lantern_wish(5) == &"harvest", "Harvest wish should be active on Day 5")
	_assert(IslandManager.get_active_lantern_wish(7) == &"harvest", "Harvest wish should still be active on Day 7 (3 days: 5,6,7)")
	_assert(IslandManager.get_active_lantern_wish(8) == &"", "Harvest wish should expire on Day 8")
	_assert(is_equal_approx(IslandManager.get_lantern_harvest_bonus_chance(5), 0.25), "Harvest wish should grant +25% bonus harvest chance")
	_assert(IslandManager.get_lantern_wish_days_left(5) == 3, "Should show 3 days remaining on Day 5")

	# Fortune wish (+20% sell price applied in InventoryManager.sell_from_bag)
	InventoryManager.coins = 200
	var rel_f: Dictionary = IslandManager.release_sky_lantern(&"fortune", "gold", 1)
	_assert(bool(rel_f.get("ok", false)), "Releasing Fortune Sky Lantern should succeed")
	_assert(is_equal_approx(IslandManager.get_lantern_sell_price_multiplier(1), 1.20), "Fortune wish should give 1.20x sell multiplier")
	InventoryManager.add_item(&"crop_carrot", 1)
	var carrot_slot: int = -1
	for i in range(InventoryManager.bag_slots.size()):
		if StringName(InventoryManager.bag_slots[i].get("item_id", &"")) == &"crop_carrot":
			carrot_slot = i
			break
	_assert(carrot_slot >= 0, "Should find carrot slot in bag")
	var carrot_base: int = InventoryManager.get_item_data(&"crop_carrot").sell_price
	var sell_res: Dictionary = InventoryManager.sell_from_bag(carrot_slot, 1)
	_assert(bool(sell_res.get("ok", false)), "Selling carrot should succeed")
	var expected_earned: int = int(round(float(carrot_base) * 1.20))
	_assert(int(sell_res.get("earned", 0)) == expected_earned, "Fortune wish should boost carrot sell price to %d (got %d)" % [expected_earned, int(sell_res.get("earned", 0))])

	# Treasure wish (+25% Scout Fleet jackpot bonus)
	InventoryManager.coins = 200
	var rel_t: Dictionary = IslandManager.release_sky_lantern(&"treasure", "aurora", 5)
	_assert(bool(rel_t.get("ok", false)), "Releasing Treasure Sky Lantern should succeed")
	_assert(is_equal_approx(IslandManager.get_lantern_scout_jackpot_bonus(5), 0.25), "Treasure wish should grant +25% scout jackpot bonus")

	# 4. SaveManager JSON v1 roundtrip
	var snap: Dictionary = SaveManager.build_snapshot_from_managers(TimeManager, InventoryManager, IslandManager, GameManager)
	IslandManager.reset_world(99999)
	_assert(IslandManager.lantern_wish_id == &"" and IslandManager.lantern_wish_expire_day == 0, "reset_world should clear lantern wish")
	var ok_load: bool = SaveManager.apply_snapshot_to_managers(snap, TimeManager, InventoryManager, IslandManager, GameManager)
	_assert(ok_load, "SaveManager should restore lantern wish snapshot")
	_assert(IslandManager.lantern_wish_id == &"treasure", "Should restore lantern_wish_id=treasure")
	_assert(IslandManager.lantern_wish_color == "aurora", "Should restore lantern_wish_color=aurora")
	_assert(IslandManager.lantern_wish_expire_day == 7, "Should restore lantern_wish_expire_day=7")

	# Clean up
	IslandManager.reset_world(20261129)
	InventoryManager.reset_bag()
	TimeManager.reset_for_new_game()

	return { "passed": _passed, "failed": _failed }
