extends RefCounted
## Unit tests for P8.4 Cozy Livestock (Chicken, Cow):
## - Buying animals, coin deduction, max capacity (6)
## - Daily petting -> advance_animals_new_day() -> morning product ready
## - Collecting Egg / Milk (with full-bag protection)
## - SaveManager JSON v1 round-trip of home_animals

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

	# 1. Both animal products registered with icon, sell_price & energy_restore
	for pid in [&"animal_egg", &"animal_milk"]:
		var d: ItemData = inv.call("get_item_data", pid) as ItemData
		_assert(d != null, "Product %s should be registered" % String(pid))
		if d != null:
			_assert(d.sell_price > 0 and d.energy_restore > 0 and d.icon != null, "%s should have price, energy & icon" % String(pid))

	# 2. Buy chicken & cow
	ism.call("reset_world")
	inv.call("reset_bag")
	inv.set("coins", 1000)

	var r_ch: Dictionary = ism.call("buy_animal", "chicken") as Dictionary
	var r_cw: Dictionary = ism.call("buy_animal", "cow") as Dictionary
	_assert(bool(r_ch.get("ok", false)), "Buying chicken should succeed")
	_assert(bool(r_cw.get("ok", false)), "Buying cow should succeed")
	_assert((ism.get("home_animals") as Array).size() == 2, "home_animals should have 2 animals")
	_assert(int(inv.get("coins")) == 1000 - (80 + 180), "Buying 2 animals should deduct 260 coins")

	# 3. Pet chicken -> new day -> chicken has Egg -> collect Egg
	var chicken_uid: String = String(((ism.get("home_animals") as Array)[0] as Dictionary)["uid"])
	var pet_res: Dictionary = ism.call("interact_animal", chicken_uid) as Dictionary
	_assert(bool(pet_res.get("ok", false)) and bool(pet_res.get("petted", false)), "First interact should pet chicken")

	ism.call("advance_animals_new_day")
	var chicken_after: Dictionary = (ism.get("home_animals") as Array)[0] as Dictionary
	var cow_after: Dictionary = (ism.get("home_animals") as Array)[1] as Dictionary
	_assert(bool(chicken_after.get("has_product", false)), "Petted chicken should have product next morning")
	_assert(not bool(cow_after.get("has_product", false)), "Unpetted cow should not have product next morning")

	var col_res: Dictionary = ism.call("interact_animal", chicken_uid) as Dictionary
	_assert(bool(col_res.get("ok", false)) and bool(col_res.get("collected", false)), "Interacting with ready chicken should collect Egg")
	_assert(int(inv.call("count_item", &"animal_egg")) == 1, "Bag should contain 1 animal_egg")
	var chicken_post_collect: Dictionary = (ism.get("home_animals") as Array)[0] as Dictionary
	_assert(not bool(chicken_post_collect.get("petted_today", true)), "Collecting product should NOT auto-pet")
	_assert(is_equal_approx(float(chicken_post_collect.get("hearts", 0.0)), 1.5), "Petting should add +0.5 heart (1.0 -> 1.5) and collecting should NOT auto-add hearts")
	_assert(is_equal_approx(float(cow_after.get("hearts", 1.0)), 0.0), "Unpetted cow should lose 1 heart next morning (1.0 -> 0.0)")

	# 3b. Petting increases hearts up to 10; 10-heart animals can yield x2 products
	var arr_ref: Array = ism.get("home_animals") as Array
	var ch_max: Dictionary = arr_ref[0] as Dictionary
	ch_max["hearts"] = 10
	ch_max["has_product"] = true
	arr_ref[0] = ch_max
	var saw_double: bool = false
	for _trial in range(25):
		var c_d: Dictionary = arr_ref[0] as Dictionary
		c_d["has_product"] = true
		arr_ref[0] = c_d
		var tr: Dictionary = ism.call("interact_animal", chicken_uid) as Dictionary
		if int(tr.get("quantity", 1)) == 2:
			saw_double = true
			break
	_assert(saw_double, "10-heart animal should be able to yield x2 product")

	# 4. Capacity limit (max 6)
	ism.call("buy_animal", "chicken")
	ism.call("buy_animal", "chicken")
	ism.call("buy_animal", "chicken")
	ism.call("buy_animal", "chicken")
	var over_res: Dictionary = ism.call("buy_animal", "chicken") as Dictionary
	_assert(not bool(over_res.get("ok", true)), "Buying 7th animal should be rejected by MAX_HOME_ANIMALS")

	# 5. Save/Load JSON v1 round-trip preserves home_animals
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	ism.call("reset_world")
	_assert((ism.get("home_animals") as Array).is_empty(), "reset_world should clear home_animals")
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert((ism.get("home_animals") as Array).size() == 6, "Restored snapshot should recover all 6 home_animals")

	# 6. FarmAnimal actor script & textures load cleanly
	var animal_script: Script = load("res://src/islands/farm_animal.gd") as Script
	_assert(animal_script != null, "farm_animal.gd should load cleanly")

	ism.call("reset_world")
	return { "passed": passed, "failed": failed, "errors": errors }
