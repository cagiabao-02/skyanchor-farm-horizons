extends RefCounted
## Unit tests for P4.1 Economy: buying seeds, selling crops, and protected-item safety.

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
	inv.coins = 100

	# 1. Buyable items list contains all 4 starter seeds sorted by buy_price
	var buyables: Array = inv.get_buyable_items()
	_assert_eq(buyables.size(), 6, "6 items (4 seeds + fishing rod + wood sword) are buyable from shop")
	_assert_eq(buyables[0].item_id, &"seed_turnip", "cheapest buyable seed is seed_turnip")
	_assert_eq(buyables[0].buy_price, 12, "seed_turnip buy_price is 12")

	# 2. Buying seeds deducts coins and adds to bag
	var buy_ok: Dictionary = inv.buy_item(&"seed_turnip", 3)
	_assert_eq(bool(buy_ok["ok"]), true, "buy_item succeeds with enough coins")
	_assert_eq(inv.coins, 64, "coins deducted 100 - 36 = 64")
	_assert_eq(inv.count_item(&"seed_turnip"), 3, "bag receives 3 seed_turnip")

	# 3. Buying with insufficient coins fails cleanly without changing coins or bag
	var buy_poor: Dictionary = inv.buy_item(&"seed_pumpkin", 2)
	_assert_eq(bool(buy_poor["ok"]), false, "buy_item refuses when coins < total_cost")
	_assert_eq(inv.coins, 64, "coins unchanged on failed purchase")
	_assert_eq(inv.count_item(&"seed_pumpkin"), 0, "no pumpkin seeds added on failed purchase")

	# 4. Selling crops adds coins and removes items
	inv.add_item(&"crop_turnip", 4)
	var sell_res: Dictionary = inv.sell_from_bag(1, 2)
	_assert_eq(bool(sell_res["ok"]), true, "sell_from_bag succeeds on crop_turnip")
	_assert_eq(int(sell_res["earned"]), 50, "selling 2 turnips earns 50 coins")
	_assert_eq(inv.coins, 114, "coins increased 64 + 50 = 114")
	_assert_eq(inv.count_item(&"crop_turnip"), 2, "2 turnips remain in bag")

	# 5. Protected items (tools & rare amethyst crystal) cannot be sold accidentally
	inv.reset_bag()
	inv.coins = 50
	inv.add_item(&"tool_hoe", 1)
	inv.add_item(&"crystal_amethyst", 2)

	var sell_tool: Dictionary = inv.sell_from_bag(0, 1)
	_assert_eq(bool(sell_tool["ok"]), false, "tool_hoe is protected from selling")
	_assert_eq(inv.count_item(&"tool_hoe"), 1, "tool_hoe remains in bag")

	var sell_crystal: Dictionary = inv.sell_from_bag(1, 1)
	_assert_eq(bool(sell_crystal["ok"]), false, "crystal_amethyst is protected from selling")
	_assert_eq(inv.count_item(&"crystal_amethyst"), 2, "crystal_amethyst count unchanged")
	_assert_eq(inv.coins, 50, "coins unchanged after refused protected sales")

	# 6. Buying when bag is completely full refuses cleanly without charging coins
	inv.reset_bag()
	inv.coins = 200
	inv.add_item(&"tool_hoe", 20)
	var buy_full: Dictionary = inv.buy_item(&"seed_carrot", 1)
	_assert_eq(bool(buy_full["ok"]), false, "buy_item refuses when bag is full")
	_assert_eq(inv.coins, 200, "coins not charged when bag is full")

	inv.free()
	return { "passed": _passed, "failed": _failed, "errors": _errors }
