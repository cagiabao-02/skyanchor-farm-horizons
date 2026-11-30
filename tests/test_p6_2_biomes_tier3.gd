extends RefCounted
## Unit tests for P6.2 Gold Island, Fertile Island, Starfruit crop, Tier 3 progression, and 2nd layout variants.

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failed += 1
		_errors.append("%s: expected <%s>, got <%s>" % [label, str(expected), str(actual)])


func run() -> Dictionary:
	# 1. New IslandData entries & 2nd layout variants exist and point to valid scenes
	var gold_data: IslandData = IslandManager.get_island_data(&"gold_island")
	var fertile_data: IslandData = IslandManager.get_island_data(&"fertile_island")
	var forest_data: IslandData = IslandManager.get_island_data(&"forest_island")
	var stone_data: IslandData = IslandManager.get_island_data(&"stone_iron_island")

	_assert_eq(gold_data != null, true, "gold_island data loaded")
	_assert_eq(gold_data.archetype, IslandData.IslandArchetype.GOLD, "gold_island archetype is GOLD")
	_assert_eq(gold_data.required_balloon_tier, 2, "gold_island requires balloon tier 2")
	_assert_eq(ResourceLoader.exists(gold_data.scene_paths[0]), true, "gold_01.tscn exists")

	_assert_eq(fertile_data != null, true, "fertile_island data loaded")
	_assert_eq(fertile_data.archetype, IslandData.IslandArchetype.FERTILE, "fertile_island archetype is FERTILE")
	_assert_eq(fertile_data.required_balloon_tier, 2, "fertile_island requires balloon tier 2")
	_assert_eq(ResourceLoader.exists(fertile_data.scene_paths[0]), true, "fertile_01.tscn exists")

	_assert_eq(forest_data.scene_paths.size(), 2, "forest_island has 2 layout variants")
	_assert_eq(ResourceLoader.exists(forest_data.scene_paths[1]), true, "forest_02.tscn exists")
	_assert_eq(stone_data.scene_paths.size(), 2, "stone_iron_island has 2 layout variants")
	_assert_eq(ResourceLoader.exists(stone_data.scene_paths[1]), true, "stone_iron_02.tscn exists")

	# 2. New items & Starfruit crop loaded cleanly
	var ore_gold: ItemData = InventoryManager.get_item_data(&"ore_gold")
	var bar_gold: ItemData = InventoryManager.get_item_data(&"bar_gold")
	var seed_star: ItemData = InventoryManager.get_item_data(&"seed_starfruit")
	var crop_star: ItemData = InventoryManager.get_item_data(&"crop_starfruit")
	var star_crop: CropData = InventoryManager.get_crop_data(&"starfruit")

	_assert_eq(ore_gold != null and ore_gold.sell_price == 45, true, "ore_gold loaded with sell_price 45")
	_assert_eq(bar_gold != null and bar_gold.sell_price == 110, true, "bar_gold loaded with sell_price 110")
	_assert_eq(seed_star != null and seed_star.crop_id == &"starfruit", true, "seed_starfruit links to starfruit crop")
	_assert_eq(crop_star != null and crop_star.sell_price == 220 and crop_star.energy_restore == 65, true, "crop_starfruit sell_price 220 & energy_restore 65")
	_assert_eq(star_crop != null and star_crop.sheet_row == 13, true, "starfruit CropData uses sheet_row 13")

	# 3. Smelting Gold Bar & Tier 3 Tool / Balloon Upgrade gating
	var inv_script: Script = load("res://src/autoload/inventory_manager.gd")
	var inv: Node = inv_script.new()
	inv.load_registries()
	inv.reset_bag()
	inv.coins = 1500

	inv.add_item(&"ore_gold", 3)
	inv.add_item(&"ore_coal", 1)
	var smelt_gold: Dictionary = inv.craft_recipe(&"smelt_gold_bar", 2)
	_assert_eq(bool(smelt_gold.get("ok", false)), true, "smelt_gold_bar succeeds")
	_assert_eq(inv.count_item(&"bar_gold"), 1, "receives 1 bar_gold")

	# Tier 3 pickaxe refuses when pickaxe is still Tier 1
	inv.add_item(&"bar_gold", 10)
	inv.add_item(&"crystal_amethyst", 8)
	inv.add_item(&"bar_iron", 12)
	inv.add_item(&"material_wood", 10)
	var skip_t3: Dictionary = inv.craft_recipe(&"upgrade_pickaxe_t3", 2)
	_assert_eq(bool(skip_t3.get("ok", false)), false, "upgrade_pickaxe_t3 refuses when pickaxe is still tier 1")

	# Upgrade to Tier 2, then Tier 3 succeeds
	var ok_t2: Dictionary = inv.craft_recipe(&"upgrade_pickaxe_t2", 2)
	_assert_eq(bool(ok_t2.get("ok", false)), true, "upgrade_pickaxe_t2 succeeds")
	var ok_t3: Dictionary = inv.craft_recipe(&"upgrade_pickaxe_t3", 2)
	_assert_eq(bool(ok_t3.get("ok", false)), true, "upgrade_pickaxe_t3 succeeds after tier 2")
	_assert_eq(inv.get_tool_tier(&"tool_pickaxe"), 3, "pickaxe is now tier 3")

	# Balloon Tier 3 refuses at Tier 1, succeeds at Tier 2
	var skip_bal_t3: Dictionary = inv.craft_recipe(&"upgrade_balloon_t3", 1)
	_assert_eq(bool(skip_bal_t3.get("ok", false)), false, "upgrade_balloon_t3 refuses at balloon tier 1")
	var ok_bal_t3: Dictionary = inv.craft_recipe(&"upgrade_balloon_t3", 2)
	_assert_eq(bool(ok_bal_t3.get("ok", false)), true, "upgrade_balloon_t3 succeeds at balloon tier 2")
	_assert_eq(int(ok_bal_t3.get("upgrade_balloon_tier", 0)), 3, "balloon tier upgrades to 3")

	# 4. Deterministic archetype rolls produce Gold Ore on GOLD and Chest/Mushroom on FERTILE
	var saw_gold: bool = false
	var saw_fertile_chest_or_mush: bool = false
	for i in range(40):
		var gk: ResourceNode.NodeKind = VisitingIsland.roll_kind_deterministic(9911, i, IslandData.IslandArchetype.GOLD)
		if gk == ResourceNode.NodeKind.GOLD_ORE or gk == ResourceNode.NodeKind.LARGE_GOLD_ORE:
			saw_gold = true
		var fk: ResourceNode.NodeKind = VisitingIsland.roll_kind_deterministic(9911, i, IslandData.IslandArchetype.FERTILE)
		if fk == ResourceNode.NodeKind.CHEST or fk == ResourceNode.NodeKind.MUSHROOM:
			saw_fertile_chest_or_mush = true
	_assert_eq(saw_gold, true, "GOLD archetype spawns gold ore nodes")
	_assert_eq(saw_fertile_chest_or_mush, true, "FERTILE archetype spawns chests/mushrooms")

	inv.free()
	return {
		"passed": _passed,
		"failed": _failed,
		"errors": _errors,
	}
