extends RefCounted
## Unit tests for P10.2 End-of-Season Events & Ranch Upgrades:
## - rare_stardust item registered with RARE category, icon & sell price
## - Day 7 / 14 / 21 / 28 Cloud Market Festival (Pip guaranteed + 2.0x orders)
## - Meteor Shower active at 19:00+ on festival days; collect_stardust once per spot with Save/Load persistence
## - Coop Expansion (6 -> 10 animals, 450 coins) & animal renaming persisted via Save JSON v1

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
	var inv: Node = root.get_node_or_null("InventoryManager")
	var ism: Node = root.get_node_or_null("IslandManager")
	var tm: Node = root.get_node_or_null("TimeManager")
	var gm: Node = root.get_node_or_null("GameManager")
	var save_script: Script = load("res://src/autoload/save_manager.gd") as Script

	_assert(inv != null and ism != null and tm != null, "Core autoloads should be present")
	if inv == null or ism == null or tm == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	# 1. rare_stardust item registration
	var sd: ItemData = inv.call("get_item_data", &"rare_stardust") as ItemData
	_assert(sd != null, "rare_stardust item should be registered")
	if sd != null:
		_assert(sd.category == ItemData.ItemCategory.RARE, "rare_stardust should have RARE category")
		_assert(sd.sell_price == 180 and sd.icon != null, "rare_stardust should have sell_price 180 and icon")

	# 2. Festival day & Meteor shower schedule
	_assert(bool(ism.call("is_season_festival_day", 7)), "Day 7 should be a season festival day")
	_assert(bool(ism.call("is_season_festival_day", 14)), "Day 14 should be a season festival day")
	_assert(not bool(ism.call("is_season_festival_day", 6)), "Day 6 should not be a festival day")
	_assert(bool(ism.call("is_merchant_present", 14)), "Merchant Pip must be present on Day 14 festival")
	_assert(not bool(ism.call("is_meteor_shower_active", 7, 18)), "Meteor shower should not start at 18:00")
	_assert(bool(ism.call("is_meteor_shower_active", 7, 19)), "Meteor shower should be active at 19:00 on Day 7")

	# 3. Collecting Stardust once per spot (no duplicate farming)
	ism.call("reset_world", 20261204)
	inv.call("reset_bag")
	var c1: Dictionary = ism.call("collect_stardust", 7, 0) as Dictionary
	_assert(bool(c1.get("ok", false)), "First stardust pickup at spot 0 should succeed")
	_assert(int(inv.call("count_item", &"rare_stardust")) == 1, "Bag should contain 1 rare_stardust")
	var c2: Dictionary = ism.call("collect_stardust", 7, 0) as Dictionary
	_assert(not bool(c2.get("ok", true)), "Collecting same stardust spot twice should be blocked")

	# 4. Coop Expansion (6 -> 10 animals) & Animal Renaming
	_assert(int(ism.call("get_max_home_animals")) == 6, "Default animal capacity should be 6")
	inv.set("coins", 300)
	var exp_fail: Dictionary = ism.call("buy_coop_expansion") as Dictionary
	_assert(not bool(exp_fail.get("ok", true)), "Coop expansion with 300 coins should fail")

	inv.set("coins", 5000)
	var exp_ok: Dictionary = ism.call("buy_coop_expansion") as Dictionary
	_assert(bool(exp_ok.get("ok", false)), "Coop expansion with sufficient coins should succeed")
	_assert(int(ism.call("get_max_home_animals")) == 10, "Expanded animal capacity should be 10")

	for _i in range(7):
		ism.call("buy_animal", "chicken")
	_assert((ism.get("home_animals") as Array).size() == 7, "Expanded coop should allow 7+ animals")

	var first_uid: String = String(((ism.get("home_animals") as Array)[0] as Dictionary)["uid"])
	var bad_rn: Dictionary = ism.call("rename_animal", first_uid, "   ") as Dictionary
	_assert(not bool(bad_rn.get("ok", true)), "Blank animal name should be rejected")
	var good_rn: Dictionary = ism.call("rename_animal", first_uid, "Bông Mây") as Dictionary
	_assert(bool(good_rn.get("ok", false)), "Valid animal rename should succeed")
	_assert(String(((ism.get("home_animals") as Array)[0] as Dictionary)["name"]) == "Bông Mây", "Animal name should update to Bông Mây")

	# 5. Save/Load round-trip preserves coop expansion, stardust flags, and renamed animal
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	ism.call("reset_world")
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert(int(ism.call("get_max_home_animals")) == 10, "Restored save should preserve coop expansion (10)")
	_assert(bool(ism.call("is_stardust_collected", 7, 0)), "Restored save should preserve collected stardust spot")
	_assert(String(((ism.get("home_animals") as Array)[0] as Dictionary)["name"]) == "Bông Mây", "Restored save should preserve renamed animal")

	ism.call("reset_world")
	inv.call("reset_bag")
	return { "passed": passed, "failed": failed, "errors": errors }
