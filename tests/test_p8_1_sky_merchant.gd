extends RefCounted
## Unit tests for P8.1 Visiting Sky Merchant Pip:
## - 3-day visit schedule (Day 1, 4, 7, 10...) & next visit calculation
## - Deterministic stock & orders (no same-day reroll)
## - Buying limited-stock rare goods (coins, bag space, stock decrement)
## - Fulfilling high-value Sky Orders (1.6x reward, completed flag)
## - SaveManager JSON v1 round-trip of merchant_state
## - MerchantUI scene & NPC sprite loading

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

	# 1. Schedule & next visit day (arrives starting Day 3: Day 3, 6, 7-Festival, 9, 12...)
	_assert(not bool(ism.call("is_merchant_present", 1)), "Merchant should not visit on Day 1")
	_assert(not bool(ism.call("is_merchant_present", 2)), "Merchant should not visit on Day 2")
	_assert(bool(ism.call("is_merchant_present", 3)), "Merchant should visit starting on Day 3")
	_assert(not bool(ism.call("is_merchant_present", 4)), "Merchant should not visit on Day 4")
	_assert(bool(ism.call("is_merchant_present", 6)), "Merchant should visit on Day 6")
	_assert(bool(ism.call("is_merchant_present", 7)), "Merchant should visit on Day 7 Festival")
	_assert(int(ism.call("get_next_merchant_day", 1)) == 3, "Next merchant day from Day 1 should be Day 3")
	_assert(int(ism.call("get_next_merchant_day", 2)) == 3, "Next merchant day from Day 2 should be Day 3")
	_assert(int(ism.call("get_next_merchant_day", 3)) == 6, "Next merchant day from Day 3 should be Day 6")
	_assert(int(ism.call("get_next_merchant_day", 6)) == 7, "Next merchant day from Day 6 should be Day 7 Festival")

	# 2. Deterministic stock & no reroll on same day
	ism.call("reset_world", 77777)
	ism.call("ensure_merchant_stock_for_day", 3)
	var offers_1: Array = (ism.get("merchant_offers") as Array).duplicate(true)
	var orders_1: Array = (ism.get("merchant_orders") as Array).duplicate(true)
	_assert(offers_1.size() == 4, "Merchant should generate 4 offers per visit")
	_assert(orders_1.size() == 3, "Merchant should generate 3 Sky Orders per visit")

	ism.call("ensure_merchant_stock_for_day", 3)
	_assert(ism.get("merchant_offers") == offers_1, "Calling ensure_merchant_stock_for_day again on same day must not reroll offers")
	_assert(ism.get("merchant_orders") == orders_1, "Calling ensure_merchant_stock_for_day again on same day must not reroll orders")

	# 3. Buying an offer decrements stock and coins, adds item to bag
	inv.call("reset_bag")
	inv.set("coins", 500)
	var first_offer: Dictionary = offers_1[0] as Dictionary
	var price_0: int = int(first_offer.get("price", 0))
	var stock_0: int = int(first_offer.get("stock", 0))
	var item_0: StringName = StringName(String(first_offer.get("item_id", "")))
	var buy_res: Dictionary = ism.call("buy_merchant_offer", 0) as Dictionary
	_assert(bool(buy_res.get("ok", false)), "Buying affordable offer should succeed")
	_assert(int(inv.get("coins")) == 500 - price_0, "Buying offer should deduct exact coin price")
	_assert(int(inv.call("count_item", item_0)) >= 1, "Bought item should be added to bag")
	var updated_offer: Dictionary = (ism.get("merchant_offers") as Array)[0] as Dictionary
	_assert(int(updated_offer.get("stock", -1)) == stock_0 - 1, "Offer stock should decrement by 1")

	# 4. Fulfilling a Sky Order deducts items, awards coins, marks completed
	var first_order: Dictionary = orders_1[0] as Dictionary
	var ord_item: StringName = StringName(String(first_order.get("item_id", "")))
	var ord_qty: int = int(first_order.get("quantity", 1))
	var ord_reward: int = int(first_order.get("reward_coins", 0))
	var coins_before: int = int(inv.get("coins"))
	inv.call("add_item", ord_item, ord_qty)
	var ord_res: Dictionary = ism.call("fulfill_merchant_order", 0) as Dictionary
	_assert(bool(ord_res.get("ok", false)), "Fulfilling order with sufficient items should succeed")
	_assert(int(inv.get("coins")) == coins_before + ord_reward, "Fulfilling order should add reward coins")
	var updated_order: Dictionary = (ism.get("merchant_orders") as Array)[0] as Dictionary
	_assert(bool(updated_order.get("completed", false)), "Completed order should be marked completed")
	var dup_res: Dictionary = ism.call("fulfill_merchant_order", 0) as Dictionary
	_assert(not bool(dup_res.get("ok", true)), "Fulfilling already-completed order should be rejected")

	# 5. Save/Load JSON v1 round-trip preserves merchant_state (stock & completed order)
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	var saved_stock: int = int(((ism.get("merchant_offers") as Array)[0] as Dictionary).get("stock", -1))
	ism.call("reset_world", 99999)
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert(int(ism.get("merchant_day")) == 3, "Restored merchant_day should be 3")
	_assert(int(((ism.get("merchant_offers") as Array)[0] as Dictionary).get("stock", -1)) == saved_stock, "Restored offer stock should match saved stock")
	_assert(bool(((ism.get("merchant_orders") as Array)[0] as Dictionary).get("completed", false)), "Restored order completion should match saved state")

	# 6. MerchantUI scene & NPC sprite asset integrity
	var ui_scene: PackedScene = load("res://scenes/ui/merchant_ui.tscn") as PackedScene
	_assert(ui_scene != null, "merchant_ui.tscn should load cleanly")
	if ui_scene != null:
		var ui_inst: Node = ui_scene.instantiate()
		_assert(ui_inst != null, "merchant_ui.tscn should instantiate cleanly")
		if ui_inst != null:
			ui_inst.free()
	var npc_tex: Texture2D = load("res://assets/sprites/npc/sky_merchant.png") as Texture2D
	_assert(npc_tex != null, "sky_merchant.png texture should load cleanly")

	# 7. Every single item_id in all Merchant pools must exist in InventoryManager with an icon
	for pool_name in ["MERCHANT_RARE_SEED_POOL", "MERCHANT_GOODS_POOL", "MERCHANT_ORDER_POOL"]:
		var pool: Array = ism.get(pool_name) as Array
		for entry in pool:
			var iid: StringName = StringName(String((entry as Dictionary)["item_id"]))
			var item_data: ItemData = inv.call("get_item_data", iid) as ItemData
			_assert(item_data != null and item_data.icon != null, "Merchant pool %s item %s must exist with icon" % [pool_name, String(iid)])

	# Clean reset for subsequent tests
	ism.call("reset_world")
	return { "passed": passed, "failed": failed, "errors": errors }
