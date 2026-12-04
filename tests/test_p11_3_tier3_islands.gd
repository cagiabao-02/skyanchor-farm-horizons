extends RefCounted
## Unit tests for P11.3 Tier-3 Balloon Sky Islands & Rare Relics:
## - 3 new Tier-3 islands registered: ancient_ruins_island, frost_spire_island, sakura_sanctuary_island
## - All 3 require balloon_tier == 3 (travel blocked on Tier 1/2, allowed on Tier 3)
## - sakura_sanctuary_island has can_anchor == true
## - All 3 rare items (rare_ancient_relic, rare_frost_gem, rare_sakura_blossom) registered with icons & prices
## - All 3 island scenes load & instantiate cleanly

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
	_assert(inv != null and ism != null, "InventoryManager & IslandManager should be present")
	if inv == null or ism == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	# 1. All 3 Tier-3 rare items registered
	for iid in [&"rare_ancient_relic", &"rare_frost_gem", &"rare_sakura_blossom"]:
		var d: ItemData = inv.call("get_item_data", iid) as ItemData
		_assert(d != null, "Item %s should be registered" % String(iid))
		if d != null:
			_assert(d.category == ItemData.ItemCategory.RARE, "%s should have RARE category" % String(iid))
			_assert(d.sell_price >= 240 and d.icon != null, "%s should have high sell_price and icon" % String(iid))

	# 2. All 3 Tier-3 IslandData resources registered with required_balloon_tier == 3
	for is_id in [&"ancient_ruins_island", &"frost_spire_island", &"sakura_sanctuary_island"]:
		var idata: IslandData = ism.call("get_island_data", is_id) as IslandData
		_assert(idata != null, "IslandData %s should be registered" % String(is_id))
		if idata != null:
			_assert(idata.required_balloon_tier == 3, "%s must require Balloon Tier 3" % String(is_id))
			_assert(not idata.scene_paths.is_empty(), "%s must have a scene path" % String(is_id))
			var sc: PackedScene = load(idata.scene_paths[0]) as PackedScene
			_assert(sc != null, "Scene %s should load cleanly" % idata.scene_paths[0])

	var sakura: IslandData = ism.call("get_island_data", &"sakura_sanctuary_island") as IslandData
	_assert(sakura != null and sakura.can_anchor, "sakura_sanctuary_island must be anchorable (can_anchor == true)")

	# 3. Travel gate: Balloon Tier 2 blocked, Balloon Tier 3 allowed
	ism.call("reset_world", 20261204)
	var test_inst: IslandInstance = IslandInstance.new()
	test_inst.instance_id = "test_ruins"
	test_inst.data_id = &"ancient_ruins_island"
	test_inst.state = IslandInstance.IslandState.ACCESSIBLE
	(ism.get("active_instances") as Dictionary)[test_inst.instance_id] = test_inst

	ism.set("balloon_tier", 2)
	var chk_t2: Dictionary = ism.call("can_travel_to", "test_ruins") as Dictionary
	_assert(not bool(chk_t2.get("allowed", true)), "Balloon Tier 2 must be blocked from Tier 3 island")

	ism.set("balloon_tier", 3)
	var chk_t3: Dictionary = ism.call("can_travel_to", "test_ruins") as Dictionary
	_assert(bool(chk_t3.get("allowed", false)), "Balloon Tier 3 should be allowed to travel to Tier 3 island")

	ism.call("reset_world")
	return { "passed": passed, "failed": failed, "errors": errors }
