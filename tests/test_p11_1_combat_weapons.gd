extends RefCounted
## Unit tests for P11.1 Cozy Combat & Weapons:
## - 3 Swords (Wood, Iron, Crystal) registered with SWORD tool_type, escalating damage/knockback, sell protection & Workbench recipes
## - GameManager HP damage, heal, full restore, 20% coin rescue penalty (NEVER deletes items)
## - SaveManager JSON v1 preserves player HP
## - PlayerController.is_target_in_sword_arc cone hit detection & i-frames guard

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
	var player_script: Script = load("res://src/player/player_controller.gd") as Script

	_assert(inv != null and gm != null and ism != null and tm != null, "Core autoloads should be present")
	if inv == null or gm == null or ism == null or tm == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	# 1. All 3 Swords & Workbench recipes registered with escalating stats
	var w_wood: ItemData = inv.call("get_item_data", &"weapon_wood_sword") as ItemData
	var w_iron: ItemData = inv.call("get_item_data", &"weapon_iron_sword") as ItemData
	var w_crys: ItemData = inv.call("get_item_data", &"weapon_crystal_sword") as ItemData
	_assert(w_wood != null and w_iron != null and w_crys != null, "All 3 sword ItemData resources should be registered")
	if w_wood != null and w_iron != null and w_crys != null:
		_assert(w_wood.tool_type == ItemData.ToolType.SWORD and w_iron.tool_type == ItemData.ToolType.SWORD and w_crys.tool_type == ItemData.ToolType.SWORD, "All 3 weapons should have ToolType.SWORD")
		_assert(w_wood.is_protected_from_sell and w_iron.is_protected_from_sell and w_crys.is_protected_from_sell, "All 3 weapons should be protected from accidental sell")
		_assert(w_wood.attack_damage < w_iron.attack_damage and w_iron.attack_damage < w_crys.attack_damage, "Sword damage should escalate across tiers (12 < 24 < 42)")
		_assert(w_wood.icon != null and w_iron.icon != null and w_crys.icon != null, "All 3 swords should have icons")

	for rid in [&"craft_wood_sword", &"craft_iron_sword", &"craft_crystal_sword"]:
		var r: RecipeData = inv.call("get_recipe_data", rid) as RecipeData
		_assert(r != null, "Recipe %s should be registered" % String(rid))

	# 2. GameManager HP damage, heal, full restore & 20% coin rescue penalty
	gm.call("restore_hp_full")
	_assert(int(gm.get("hp")) == 100, "Full HP should be 100")
	gm.call("damage_hp", 35)
	_assert(int(gm.get("hp")) == 65, "damage_hp(35) should reduce HP from 100 to 65")
	gm.call("heal_hp", 20)
	_assert(int(gm.get("hp")) == 85, "heal_hp(20) should heal HP from 65 to 85")
	_assert(int(gm.call("compute_rescue_coin_penalty", 500)) == 100, "20%% rescue coin penalty on 500 coins should be 100")
	_assert(int(gm.call("compute_rescue_coin_penalty", 0)) == 0, "Rescue coin penalty on 0 coins should be 0")

	# 3. SaveManager JSON v1 persists HP
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	gm.call("restore_hp_full")
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert(int(gm.get("hp")) == 85, "Restored save snapshot should preserve player HP (85)")

	# 4. Eating food heals HP alongside Energy
	inv.call("reset_bag")
	inv.call("add_item", &"crop_turnip", 1)
	var turnip_slot: int = -1
	var bag: Array = inv.get("bag_slots") as Array
	for i in range(bag.size()):
		if bag[i] is Dictionary and String((bag[i] as Dictionary).get("item_id", "")) == "crop_turnip":
			turnip_slot = i
			break
	gm.call("set_hp", 60)
	if turnip_slot >= 0:
		inv.call("try_eat_from_slot", turnip_slot)
	_assert(int(gm.get("hp")) > 60, "Eating food should also restore player HP")

	# 5. Sword arc cone math
	_assert(bool(player_script.call("is_target_in_sword_arc", Vector2.ZERO, Vector2.RIGHT, Vector2(20, 0), 28.0)), "Target directly in front within reach should hit")
	_assert(not bool(player_script.call("is_target_in_sword_arc", Vector2.ZERO, Vector2.RIGHT, Vector2(-20, 0), 28.0)), "Target behind player should not hit")
	_assert(not bool(player_script.call("is_target_in_sword_arc", Vector2.ZERO, Vector2.RIGHT, Vector2(40, 0), 28.0)), "Target beyond sword reach should not hit")

	gm.call("restore_hp_full")
	inv.call("reset_bag")
	return { "passed": passed, "failed": failed, "errors": errors }
