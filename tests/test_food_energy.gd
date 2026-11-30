extends RefCounted
## Unit tests for P6.1 Food, Campfire Cooking, and Energy Recovery.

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
	# 1. Edible ItemData energy_restore values loaded from res://data/items/
	var turnip: ItemData = InventoryManager.get_item_data(&"crop_turnip")
	var carrot: ItemData = InventoryManager.get_item_data(&"crop_carrot")
	var potato: ItemData = InventoryManager.get_item_data(&"crop_potato")
	var pumpkin: ItemData = InventoryManager.get_item_data(&"crop_pumpkin")
	var mushroom: ItemData = InventoryManager.get_item_data(&"forage_mushroom")
	var roasted_mush: ItemData = InventoryManager.get_item_data(&"food_roasted_mushroom")
	var skewer: ItemData = InventoryManager.get_item_data(&"food_veggie_skewer")
	var soup: ItemData = InventoryManager.get_item_data(&"food_pumpkin_soup")

	_assert_eq(turnip != null and turnip.energy_restore == 15, true, "crop_turnip restores 15 energy")
	_assert_eq(carrot != null and carrot.energy_restore == 20, true, "crop_carrot restores 20 energy")
	_assert_eq(potato != null and potato.energy_restore == 25, true, "crop_potato restores 25 energy")
	_assert_eq(pumpkin != null and pumpkin.energy_restore == 35, true, "crop_pumpkin restores 35 energy")
	_assert_eq(mushroom != null and mushroom.energy_restore == 18, true, "forage_mushroom restores 18 energy")
	_assert_eq(roasted_mush != null and roasted_mush.energy_restore == 42, true, "food_roasted_mushroom restores 42 energy")
	_assert_eq(skewer != null and skewer.energy_restore == 55, true, "food_veggie_skewer restores 55 energy")
	_assert_eq(soup != null and soup.energy_restore == 85, true, "food_pumpkin_soup restores 85 energy")

	# 2. Campfire station has 3 cooking recipes and is mapped in PlacementController
	var campfire_recipes: Array[RecipeData] = InventoryManager.get_recipes_for_station(RecipeData.StationType.CAMPFIRE)
	_assert_eq(campfire_recipes.size(), 3, "campfire station has 3 cooking recipes")
	var campfire_spec: Dictionary = PlacementController.PLACEABLE_SPECS.get(&"decor_campfire", {})
	_assert_eq(int(campfire_spec.get("station_type", -1)), int(RecipeData.StationType.CAMPFIRE), "decor_campfire is a CAMPFIRE station")

	# 3. Cooking at Campfire consumes ingredients and produces cooked dish
	InventoryManager.reset_bag()
	InventoryManager.add_item(&"forage_mushroom", 2)
	InventoryManager.add_item(&"material_wood", 1)
	var cook_res: Dictionary = InventoryManager.craft_recipe(&"cook_roasted_mushroom", 1)
	_assert_eq(bool(cook_res.get("ok", false)), true, "cook_roasted_mushroom succeeds with 2 mushroom + 1 wood")
	_assert_eq(InventoryManager.count_item(&"food_roasted_mushroom"), 1, "bag receives 1 roasted mushroom")
	_assert_eq(InventoryManager.count_item(&"forage_mushroom"), 0, "mushrooms consumed by cooking")

	# 4. Eating when energy is full does NOT consume food
	GameManager.restore_energy_full()
	var full_eat: Dictionary = InventoryManager.try_eat_from_slot(0)
	_assert_eq(bool(full_eat.get("ok", false)), false, "eating fails when energy is already full")
	_assert_eq(bool(full_eat.get("full", false)), true, "full energy flag is true")
	_assert_eq(InventoryManager.count_item(&"food_roasted_mushroom"), 1, "food is not wasted when energy is full")

	# 5. Eating restores energy and consumes 1 item
	GameManager.energy = 40
	var eat_res: Dictionary = InventoryManager.try_eat_from_slot(0)
	_assert_eq(bool(eat_res.get("ok", false)), true, "eating roasted mushroom succeeds when tired")
	_assert_eq(int(eat_res.get("restored", 0)), 42, "restored amount matches 42")
	_assert_eq(GameManager.energy, 82, "GameManager.energy updated from 40 to 82")
	_assert_eq(InventoryManager.count_item(&"food_roasted_mushroom"), 0, "1 roasted mushroom consumed")

	# 6. Eating clamps energy to max_energy (100)
	InventoryManager.add_item(&"food_pumpkin_soup", 1)
	var soup_eat: Dictionary = InventoryManager.try_eat_from_slot(0)
	_assert_eq(bool(soup_eat.get("ok", false)), true, "eating pumpkin soup succeeds at 82/100")
	_assert_eq(GameManager.energy, GameManager.max_energy, "energy clamps to max_energy (100)")
	_assert_eq(int(soup_eat.get("restored", 0)), 18, "gained energy reports actual clamped delta (18)")

	# 7. Non-edible item cannot be eaten
	InventoryManager.add_item(&"material_wood", 2)
	var wood_eat: Dictionary = InventoryManager.try_eat_from_slot(0)
	_assert_eq(bool(wood_eat.get("ok", false)), false, "wood cannot be eaten")
	_assert_eq(InventoryManager.count_item(&"material_wood"), 2, "non-edible item count unchanged")

	# Cleanup shared Autoload state
	GameManager.restore_energy_full()
	InventoryManager.reset_bag()
	InventoryManager.seed_starter_loadout()

	return {
		"passed": _passed,
		"failed": _failed,
		"errors": _errors,
	}
