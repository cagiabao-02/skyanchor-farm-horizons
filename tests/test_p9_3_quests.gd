extends RefCounted
## Unit tests for P9.3 3-Tier Quest System (QuestManager):
## - Daily quests: deterministic 2/day, never rerolled on same-day reload
## - Story quests (10 progressive milestones) & Permanent quests (8 multi-condition challenges)
## - Action tracking -> completion -> claim_quest (grants coins + reward items, blocks double-claim)
## - SaveManager JSON v1 round-trip of world.quest_state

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
	var qm: Node = root.get_node_or_null("QuestManager")
	var inv: Node = root.get_node_or_null("InventoryManager")
	var ism: Node = root.get_node_or_null("IslandManager")
	var tm: Node = root.get_node_or_null("TimeManager")
	var gm: Node = root.get_node_or_null("GameManager")
	var save_script: Script = load("res://src/autoload/save_manager.gd") as Script

	_assert(qm != null and inv != null and ism != null and tm != null, "QuestManager and core autoloads should be present")
	if qm == null or inv == null or ism == null or tm == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	ism.call("reset_world")
	inv.call("reset_bag")
	inv.set("coins", 100)
	tm.set("day", 1)
	qm.call("reset_quests")

	# 1. All 3 tiers return expected counts
	var daily_list: Array = qm.call("get_quests_for_tier", QuestManager.QuestTier.DAILY) as Array
	var story_list: Array = qm.call("get_quests_for_tier", QuestManager.QuestTier.STORY) as Array
	var perm_list: Array = qm.call("get_quests_for_tier", QuestManager.QuestTier.PERMANENT) as Array
	_assert(daily_list.size() == 2, "Daily tier should have exactly 2 quests")
	_assert(story_list.size() == 10, "Story tier should have 10 progressive quests")
	_assert(perm_list.size() == 10, "Permanent tier should have 10 endgame challenges")

	# 2. Deterministic daily quests (no reroll on same day)
	var first_ids: Array[StringName] = [daily_list[0]["id"], daily_list[1]["id"]]
	qm.call("ensure_daily_quests_for_day", 1)
	var daily_again: Array = qm.call("get_quests_for_tier", QuestManager.QuestTier.DAILY) as Array
	_assert(daily_again[0]["id"] == first_ids[0] and daily_again[1]["id"] == first_ids[1], "Same day should never reroll daily quests")

	# 3. Story quest progression & claiming (story_first_harvest: 4 harvests -> +80 Xu, +2 seed_carrot)
	var early_claim: Dictionary = qm.call("claim_quest", &"story_first_harvest") as Dictionary
	_assert(not bool(early_claim.get("ok", true)), "Incomplete quest cannot be claimed")

	qm.call("record_action", "harvested", 4)
	var coins_before: int = int(inv.get("coins"))
	var carrots_before: int = int(inv.call("count_item", &"seed_carrot"))
	var claim_res: Dictionary = qm.call("claim_quest", &"story_first_harvest") as Dictionary
	_assert(bool(claim_res.get("ok", false)), "Completed story_first_harvest should claim cleanly")
	_assert(int(inv.get("coins")) == coins_before + 80, "Claiming story_first_harvest grants +80 Xu")
	_assert(int(inv.call("count_item", &"seed_carrot")) == carrots_before + 2, "Claiming story_first_harvest grants +2 seed_carrot")

	var dup_claim: Dictionary = qm.call("claim_quest", &"story_first_harvest") as Dictionary
	_assert(not bool(dup_claim.get("ok", true)), "Double-claiming the same quest should be rejected")

	# 4. Multi-condition permanent quest (perm_helper_patron: helper hired + day >= 15)
	ism.set("balloon_tier", 2)
	inv.set("coins", 1000)
	tm.set("day", 15)
	ism.call("hire_watering_helper", 15, TimeManager.WeatherType.SUNNY)
	var perm_claim: Dictionary = qm.call("claim_quest", &"perm_helper_patron") as Dictionary
	_assert(bool(perm_claim.get("ok", false)), "Permanent multi-condition quest should claim once all conditions met")

	# 5. Save/Load JSON v1 round-trip preserves quest_state (claimed_ids, stats, daily_ids)
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	qm.call("reset_quests")
	_assert(not (qm.get("claimed_ids") as Array).has(&"story_first_harvest"), "reset_quests clears claimed_ids")
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert((qm.get("claimed_ids") as Array).has(&"story_first_harvest"), "Restored snapshot recovers story_first_harvest claim")
	_assert((qm.get("claimed_ids") as Array).has(&"perm_helper_patron"), "Restored snapshot recovers perm_helper_patron claim")
	_assert(int((qm.get("stats") as Dictionary).get("harvested", 0)) >= 4, "Restored snapshot recovers harvested stat")

	# 6. Quest tab icon loads cleanly
	var q_icon: Texture2D = load("res://assets/ui/icons/icon_tab_quests.png") as Texture2D
	_assert(q_icon != null, "icon_tab_quests.png should load cleanly")

	ism.call("reset_world")
	tm.set("day", 1)
	qm.call("reset_quests")
	return { "passed": passed, "failed": failed, "errors": errors }
