extends RefCounted
## Unit tests for P4.2 Crafting, Smelting, and Tool/Balloon Upgrades.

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
	var inv_script: Script = load("res://src/autoload/inventory_manager.gd")
	var inv: Node = inv_script.new()
	inv.load_registries()
	inv.reset_bag()
	inv.coins = 500

	# 1. Station recipe lists are populated from res://data/recipes/
	var furnace_recipes: Array = inv.get_recipes_for_station(RecipeData.StationType.FURNACE)
	var wb_recipes: Array = inv.get_recipes_for_station(RecipeData.StationType.WORKBENCH)
	var up_recipes: Array = inv.get_recipes_for_station(RecipeData.StationType.UPGRADE_BENCH)
	_assert_eq(furnace_recipes.size(), 3, "furnace has 3 smelting recipes")
	_assert_eq(wb_recipes.size(), 23, "workbench has 23 crafting recipes")
	_assert_eq(up_recipes.size(), 6, "upgrade bench has 6 upgrade recipes")

	# 2. Smelting fails when missing ingredients
	var fail_smelt: Dictionary = inv.craft_recipe(&"smelt_iron_bar", 1)
	_assert_eq(bool(fail_smelt["ok"]), false, "smelt_iron_bar fails without iron/coal")

	# 3. Smelting succeeds when ingredients are present
	inv.add_item(&"ore_iron", 3)
	inv.add_item(&"ore_coal", 1)
	var ok_smelt: Dictionary = inv.craft_recipe(&"smelt_iron_bar", 1)
	_assert_eq(bool(ok_smelt["ok"]), true, "smelt_iron_bar succeeds with 3 iron + 1 coal")
	_assert_eq(inv.count_item(&"bar_iron"), 1, "player receives 1 bar_iron")
	_assert_eq(inv.count_item(&"ore_iron"), 0, "3 ore_iron consumed")
	_assert_eq(inv.count_item(&"ore_coal"), 0, "1 ore_coal consumed")

	# 4. Crafting Sky Anchor requires bars + crystals + wood + coins, and result is protected from sell
	inv.add_item(&"bar_iron", 5)
	inv.add_item(&"crystal_amethyst", 3)
	inv.add_item(&"material_wood", 10)
	var ok_anchor: Dictionary = inv.craft_recipe(&"craft_sky_anchor", 1)
	_assert_eq(bool(ok_anchor["ok"]), true, "craft_sky_anchor succeeds")
	_assert_eq(inv.count_item(&"sky_anchor"), 1, "bag contains 1 sky_anchor")
	_assert_eq(inv.coins, 350, "150 coins deducted for sky_anchor")
	var anchor_data: ItemData = inv.get_item_data(&"sky_anchor")
	_assert_eq(anchor_data.is_protected_from_sell, true, "sky_anchor is protected from accidental sale")

	# 5. Tool upgrade upgrades tool tier to 2 and refuses duplicate upgrade
	inv.add_item(&"bar_iron", 4)
	inv.add_item(&"material_wood", 5)
	_assert_eq(inv.get_tool_tier(&"tool_pickaxe"), 1, "pickaxe starts at tier 1")
	var ok_pick: Dictionary = inv.craft_recipe(&"upgrade_pickaxe_t2", 1)
	_assert_eq(bool(ok_pick["ok"]), true, "upgrade_pickaxe_t2 succeeds")
	_assert_eq(inv.get_tool_tier(&"tool_pickaxe"), 2, "pickaxe upgraded to tier 2")
	_assert_eq(inv.coins, 230, "120 coins deducted for pickaxe tier 2")

	inv.add_item(&"bar_iron", 4)
	inv.add_item(&"material_wood", 5)
	var dup_pick: Dictionary = inv.craft_recipe(&"upgrade_pickaxe_t2", 1)
	_assert_eq(bool(dup_pick["ok"]), false, "cannot upgrade pickaxe to tier 2 twice")

	# 6. Balloon upgrade returns upgrade_balloon_tier = 2 and refuses if already tier 2
	inv.add_item(&"bar_iron", 6)
	inv.add_item(&"material_stone", 10)
	inv.add_item(&"material_wood", 15)
	var ok_balloon: Dictionary = inv.craft_recipe(&"upgrade_balloon_t2", 1)
	_assert_eq(bool(ok_balloon["ok"]), true, "upgrade_balloon_t2 succeeds from tier 1")
	_assert_eq(int(ok_balloon["upgrade_balloon_tier"]), 2, "returns upgrade_balloon_tier = 2")
	var dup_balloon: Dictionary = inv.craft_recipe(&"upgrade_balloon_t2", 2)
	_assert_eq(bool(dup_balloon["ok"]), false, "refuses balloon upgrade when already tier 2")

	inv.free()
	return { "passed": _passed, "failed": _failed, "errors": _errors }
