extends RefCounted
## Unit tests for P10.1 QoL:
## - InventoryManager.sort_bag() merges partial stacks and orders tools -> seeds -> crops -> materials
## - InventoryManager.sort_storage() merges and orders storage chest slots cleanly
## - InventoryManager.quick_stack_bag_to_storage() moves matching items only and protects tools/anchors
## - QuestManager.pin_quest() / get_pinned_quest() / auto-unpin on claim / Save JSON v1 round-trip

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
	var qm: Node = root.get_node_or_null("QuestManager")
	var save_script: Script = load("res://src/autoload/save_manager.gd") as Script

	_assert(inv != null and qm != null, "InventoryManager & QuestManager should be present")
	if inv == null or qm == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	# 1. Sort bag: merges split stacks and orders TOOL before SEED before CROP before MATERIAL
	inv.call("reset_bag")
	inv.call("reset_storage")
	var bag: Array = inv.get("bag_slots") as Array
	for i in range(bag.size()):
		bag[i] = {}
	bag[0] = { "item_id": "material_wood", "count": 5 }
	bag[3] = { "item_id": "crop_turnip", "count": 2 }
	bag[6] = { "item_id": "material_wood", "count": 7 }
	bag[9] = { "item_id": "tool_hoe", "count": 1 }
	bag[12] = { "item_id": "seed_turnip", "count": 4 }

	var sorted_ok: bool = bool(inv.call("sort_bag"))
	_assert(sorted_ok, "sort_bag should return true when order/stacks changed")
	_assert(String((bag[0] as Dictionary).get("item_id", "")) == "tool_hoe", "Slot 0 should be TOOL after sort")
	_assert(String((bag[1] as Dictionary).get("item_id", "")) == "seed_turnip", "Slot 1 should be SEED after sort")
	_assert(String((bag[2] as Dictionary).get("item_id", "")) == "crop_turnip", "Slot 2 should be CROP after sort")
	_assert(String((bag[3] as Dictionary).get("item_id", "")) == "material_wood", "Slot 3 should be MATERIAL after sort")
	_assert(int((bag[3] as Dictionary).get("count", 0)) == 12, "Split wood stacks (5+7) should merge to 12")
	_assert((bag[4] as Dictionary).is_empty(), "Remaining slots should be empty after compaction")

	# 2. Sort storage chest
	var chest: Array = inv.call("get_chest_slots", InventoryManager.DEFAULT_CHEST_ID) as Array
	chest[2] = { "item_id": "material_wood", "count": 3 }
	chest[7] = { "item_id": "material_wood", "count": 4 }
	chest[11] = { "item_id": "crop_turnip", "count": 1 }
	_assert(bool(inv.call("sort_storage", InventoryManager.DEFAULT_CHEST_ID)), "sort_storage should compact and sort chest")
	_assert(String((chest[0] as Dictionary).get("item_id", "")) == "crop_turnip", "Chest slot 0 should be crop_turnip")
	_assert(String((chest[1] as Dictionary).get("item_id", "")) == "material_wood" and int((chest[1] as Dictionary).get("count", 0)) == 7, "Chest wood stacks should merge to 7")

	# 3. Quick Stack: moves matching items (crop_turnip + material_wood), keeps tools & non-matching seeds
	chest[5] = { "item_id": "tool_hoe", "count": 1 }
	var qs: Dictionary = inv.call("quick_stack_bag_to_storage", InventoryManager.DEFAULT_CHEST_ID) as Dictionary
	_assert(int(qs.get("moved_count", 0)) == 14, "Quick stack should move 2 turnips + 12 wood = 14 items")
	_assert(int(qs.get("moved_types", 0)) == 2, "Quick stack should report 2 item types moved")
	_assert(int(inv.call("count_item", &"tool_hoe")) == 1, "Quick stack must NEVER move protected tools out of bag")
	_assert(int(inv.call("count_item", &"seed_turnip")) == 4, "Quick stack must leave non-matching seeds in bag")
	_assert(int(inv.call("count_item", &"material_wood")) == 0, "Matching wood should be moved out of bag")

	# 4. Quest pinning + Save/Load round-trip + auto-unpin on claim
	qm.call("reset_quests")
	_assert((qm.call("get_pinned_quest") as Dictionary).is_empty(), "No quest should be pinned initially")
	qm.call("pin_quest", &"story_first_harvest")
	var pq: Dictionary = qm.call("get_pinned_quest") as Dictionary
	_assert(not pq.is_empty() and StringName(pq.get("id", &"")) == &"story_first_harvest", "pin_quest should pin story_first_harvest")

	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	qm.call("reset_quests")
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert(StringName(qm.get("pinned_quest_id")) == &"story_first_harvest", "Save/Load should preserve pinned_quest_id")

	# Toggle unpin works
	qm.call("pin_quest", &"story_first_harvest")
	_assert(StringName(qm.get("pinned_quest_id")) == &"", "Calling pin_quest on already-pinned quest should toggle it off")

	# Auto-unpin when claimed
	qm.call("pin_quest", &"story_first_harvest")
	qm.call("record_action", "harvested", 4)
	var claim_res: Dictionary = qm.call("claim_quest", &"story_first_harvest") as Dictionary
	_assert(bool(claim_res.get("ok", false)), "Claiming completed pinned quest should succeed")
	_assert(StringName(qm.get("pinned_quest_id")) == &"", "Claiming pinned quest should auto-unpin it")

	qm.call("reset_quests")
	inv.call("reset_bag")
	inv.call("reset_storage")
	return { "passed": passed, "failed": failed, "errors": errors }
