extends RefCounted
## Unit tests for P19: Sky Port Visitors (Lumi & Bram), Friendship (0-5 Hearts),
## Keepsakes, Tool Enchantments, and SaveManager JSON v1 persistence.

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

	IslandManager.reset_world(191919)
	InventoryManager.reset_bag()
	InventoryManager.coins = 100
	GameManager.energy = GameManager.max_energy

	# 1. Visitor periodic schedule (Lumi every 4 days from Day 2; Bram every 5 days from Day 3)
	_assert(not IslandManager.is_lumi_present(1), "Lumi should not be present on Day 1")
	_assert(IslandManager.is_lumi_present(2), "Lumi should visit on Day 2")
	_assert(not IslandManager.is_lumi_present(3), "Lumi should not be present on Day 3")
	_assert(IslandManager.is_lumi_present(6), "Lumi should visit on Day 6 (every 4 days)")
	_assert(IslandManager.is_lumi_present(10), "Lumi should visit on Day 10")
	_assert(IslandManager.get_next_lumi_day(2) == 6, "Next Lumi day after Day 2 should be 6")

	_assert(not IslandManager.is_bram_present(1), "Bram should not be present on Day 1")
	_assert(IslandManager.is_bram_present(3), "Bram should visit on Day 3")
	_assert(not IslandManager.is_bram_present(4), "Bram should not be present on Day 4")
	_assert(IslandManager.is_bram_present(8), "Bram should visit on Day 8 (every 5 days)")
	_assert(IslandManager.is_bram_present(13), "Bram should visit on Day 13")
	_assert(IslandManager.get_next_bram_day(3) == 7 or IslandManager.get_next_bram_day(3) == 8, "Next Bram day after Day 3 should be festival 7 or 8")

	# 2. P19 Decor & Keepsake ItemData resources + PlacementController registration
	for id_str in [
		"decor_cloud_painting", "decor_aurora_tapestry", "decor_sky_easel",
		"decor_keepsake_pip", "decor_keepsake_timay", "decor_keepsake_lumi", "decor_keepsake_bram"
	]:
		var sid: StringName = StringName(id_str)
		var item_d: ItemData = InventoryManager.get_item_data(sid)
		_assert(item_d != null, "P19 item %s should be registered in InventoryManager" % id_str)
		_assert(PlacementController.PLACEABLE_SPECS.has(sid), "P19 item %s should be placeable in PlacementController" % id_str)

	# 3. Friendship gifting (0-5 hearts, max 1/day, favorite +2, normal +1, tool rejected)
	InventoryManager.add_item(&"crop_carrot", 3)
	InventoryManager.add_item(&"rare_light_silk", 5)

	var tool_gift: Dictionary = IslandManager.give_gift_to_npc(&"lumi", &"tool_hoe")
	_assert(not bool(tool_gift.get("ok", true)), "Gifting a tool should be rejected")

	var fav_gift: Dictionary = IslandManager.give_gift_to_npc(&"lumi", &"rare_light_silk")
	_assert(bool(fav_gift.get("ok", false)), "Favorite gift to Lumi should succeed")
	_assert(bool(fav_gift.get("is_favorite", false)), "Light Silk should be Lumi's favorite")
	_assert(IslandManager.get_npc_hearts(&"lumi") == 2, "Favorite gift should grant +2 hearts")
	_assert(IslandManager.has_gifted_npc_today(&"lumi"), "Lumi should be marked gifted today")

	var dup_gift: Dictionary = IslandManager.give_gift_to_npc(&"lumi", &"crop_carrot")
	_assert(not bool(dup_gift.get("ok", true)), "Second gift on same day to Lumi should be blocked")

	# Advance day -> resets daily gift flag
	IslandManager.npc_gifted_today.clear()
	var norm_gift: Dictionary = IslandManager.give_gift_to_npc(&"lumi", &"crop_carrot")
	_assert(bool(norm_gift.get("ok", false)), "Normal gift next day should succeed")
	_assert(IslandManager.get_npc_hearts(&"lumi") == 3, "Normal gift should bring Lumi to 3 hearts")
	_assert(IslandManager.has_npc_discount(&"lumi"), "3 hearts should unlock 15% discount")

	# 4. Lumi Shop with 15% discount at 3+ hearts (260 * 0.85 = 221)
	InventoryManager.coins = 500
	var disc_price: int = IslandManager.get_discounted_price(&"lumi", 260)
	_assert(disc_price == 221, "15%% discount on 260 should be 221, got %d" % disc_price)
	var buy_res: Dictionary = IslandManager.buy_lumi_decor(&"decor_cloud_painting")
	_assert(bool(buy_res.get("ok", false)), "Buying Cloud Painting from Lumi should succeed")
	_assert(InventoryManager.coins == 500 - 221, "Coins should be deducted by discounted price 221")
	_assert(InventoryManager.count_item(&"decor_cloud_painting") == 1, "Cloud Painting should be in inventory")

	# 5. Reach 5 hearts -> Keepsake granted
	IslandManager.npc_gifted_today.clear()
	var max_gift: Dictionary = IslandManager.give_gift_to_npc(&"lumi", &"rare_light_silk")
	_assert(bool(max_gift.get("ok", false)), "Reaching 5 hearts with Lumi should succeed")
	_assert(IslandManager.get_npc_hearts(&"lumi") == 5, "Lumi should now be at 5/5 hearts")
	_assert(IslandManager.is_keepsake_claimed(&"lumi"), "Lumi keepsake should be marked claimed")
	_assert(InventoryManager.count_item(&"decor_keepsake_lumi") == 1, "Player should receive Lumi keepsake")

	# 6. Bram Tool Enchantments (durable, bountiful, swift) & real gameplay multipliers
	_assert(is_equal_approx(IslandManager.get_energy_cost_multiplier(), 1.0), "Default energy mult should be 1.0")
	_assert(is_equal_approx(IslandManager.get_bountiful_bonus_chance(), 0.0), "Default bountiful chance should be 0.0")
	_assert(is_equal_approx(IslandManager.get_move_speed_multiplier(), 1.0), "Default move speed mult should be 1.0")

	InventoryManager.coins = 2500
	InventoryManager.add_item(&"ore_thunder_shard", 5)
	InventoryManager.add_item(&"ore_celestial_jade", 5)
	InventoryManager.add_item(&"rare_light_silk", 5)

	var enc_dur: Dictionary = IslandManager.enchant_tools(&"durable")
	_assert(bool(enc_dur.get("ok", false)), "Enchanting Durable should succeed")
	_assert(IslandManager.has_tool_enchantment(&"durable"), "Durable enchantment should be active")
	_assert(is_equal_approx(IslandManager.get_energy_cost_multiplier(), 0.75), "Durable should give 0.75 energy mult")

	# Verify GameManager.consume_energy uses 0.75 multiplier (4 * 0.75 = 3)
	GameManager.energy = GameManager.max_energy
	var start_e: int = GameManager.energy
	GameManager.consume_energy(4)
	_assert(GameManager.energy == start_e - 3, "Durable should reduce 4 energy cost to 3 (got %d)" % (start_e - GameManager.energy))

	# Duplicate enchant blocked
	var enc_dup: Dictionary = IslandManager.enchant_tools(&"durable")
	_assert(not bool(enc_dup.get("ok", true)), "Duplicate enchantment should be rejected")

	var enc_bnt: Dictionary = IslandManager.enchant_tools(&"bountiful")
	var enc_swf: Dictionary = IslandManager.enchant_tools(&"swift")
	_assert(bool(enc_bnt.get("ok", false)) and is_equal_approx(IslandManager.get_bountiful_bonus_chance(), 0.20), "Bountiful should give +20% bonus drop chance")
	_assert(bool(enc_swf.get("ok", false)) and is_equal_approx(IslandManager.get_move_speed_multiplier(), 1.12), "Swift should give +12% move speed")

	# 7. SaveManager JSON v1 persistence roundtrip
	var payload: Dictionary = SaveManager.build_snapshot_from_managers(TimeManager, InventoryManager, IslandManager, GameManager)
	IslandManager.reset_world(99999)
	_assert(IslandManager.get_npc_hearts(&"lumi") == 0, "Reset should clear npc_friendships")
	_assert(not IslandManager.has_tool_enchantment(&"durable"), "Reset should clear tool_enchantments")

	var applied: bool = SaveManager.apply_snapshot_to_managers(payload, TimeManager, InventoryManager, IslandManager, GameManager)
	_assert(applied, "SaveManager.apply_snapshot_to_managers should succeed")
	_assert(IslandManager.get_npc_hearts(&"lumi") == 5, "Lumi 5 hearts should persist across save/load")
	_assert(IslandManager.has_gifted_npc_today(&"lumi"), "npc_gifted_today should persist across save/load")
	_assert(IslandManager.is_keepsake_claimed(&"lumi"), "npc_keepsakes_claimed should persist across save/load")
	_assert(IslandManager.has_tool_enchantment(&"durable") and IslandManager.has_tool_enchantment(&"bountiful") and IslandManager.has_tool_enchantment(&"swift"), "All 3 tool enchantments should persist across save/load")

	# Clean up
	IslandManager.reset_world(20261129)
	InventoryManager.reset_bag()
	GameManager.energy = GameManager.max_energy

	return { "passed": _passed, "failed": _failed }
