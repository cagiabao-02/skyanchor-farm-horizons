extends RefCounted
## Unit tests for P6.4 Expanded Decor, Anchored Island Placement, and Night-Glow Lantern/Campfire.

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
	# 1. All 5 new decor items & recipes are registered and placeable
	var new_decors: Array[StringName] = [
		&"decor_lantern",
		&"decor_bench",
		&"decor_flower_pot",
		&"decor_signpost",
		&"decor_flower_bed",
	]
	for d_id in new_decors:
		var item: ItemData = InventoryManager.get_item_data(d_id)
		_assert_eq(item != null and item.icon != null, true, "%s ItemData & icon loaded" % String(d_id))
		_assert_eq(PlacementController.is_placeable_item(d_id), true, "%s registered in PlacementController" % String(d_id))

	# 2. Night-glow properties on lantern & campfire + compute_night_glow_alpha curve
	_assert_eq(bool(PlacementController.PLACEABLE_SPECS[&"decor_lantern"].get("glow_night", false)), true, "decor_lantern glows at night")
	_assert_eq(bool(PlacementController.PLACEABLE_SPECS[&"decor_campfire"].get("glow_night", false)), true, "decor_campfire glows at night")
	_assert_eq(bool(PlacementController.PLACEABLE_SPECS[&"decor_flower_bed"].get("solid", true)), false, "decor_flower_bed is walkable (non-solid)")

	_assert_eq(PlacementController.compute_night_glow_alpha(720), 0.0, "no glow at noon (12:00)")
	_assert_eq(PlacementController.compute_night_glow_alpha(1110) > 0.4 and PlacementController.compute_night_glow_alpha(1110) < 0.6, true, "smooth glow ramp at dusk (18:30)")
	_assert_eq(PlacementController.compute_night_glow_alpha(1260), 1.0, "full glow at night (21:00)")

	# 3. Crafting decor_lantern & decor_flower_bed (x2) works cleanly
	var inv_script: Script = load("res://src/autoload/inventory_manager.gd")
	var inv: Node = inv_script.new()
	inv.load_registries()
	inv.reset_bag()
	inv.add_item(&"material_wood", 10)
	inv.add_item(&"ore_coal", 2)
	inv.add_item(&"bar_iron", 2)
	inv.add_item(&"forage_mushroom", 2)

	var lan_res: Dictionary = inv.craft_recipe(&"craft_decor_lantern", 1)
	_assert_eq(bool(lan_res.get("ok", false)), true, "craft_decor_lantern succeeds")
	_assert_eq(inv.count_item(&"decor_lantern"), 1, "receives 1 decor_lantern")

	var bed_res: Dictionary = inv.craft_recipe(&"craft_decor_flower_bed", 1)
	_assert_eq(bool(bed_res.get("ok", false)), true, "craft_decor_flower_bed succeeds")
	_assert_eq(inv.count_item(&"decor_flower_bed"), 2, "receives 2 decor_flower_bed")

	# 4. Placement allowed on ANCHORED island, refused on un-anchored ACCESSIBLE island
	var pc: PlacementController = PlacementController.new()
	var temp_inst: IslandInstance = IslandInstance.new()
	temp_inst.instance_id = "day_002_forest"
	temp_inst.state = IslandInstance.IslandState.ACCESSIBLE
	pc.setup(null, null, Rect2i(1, 1, 16, 10), temp_inst)
	var temp_check: Dictionary = pc.can_place_at(Vector2i(5, 5), &"decor_lantern")
	_assert_eq(bool(temp_check.get("allowed", true)), false, "cannot place decor on temporary un-anchored island")

	var anc_inst: IslandInstance = IslandInstance.new()
	anc_inst.instance_id = "day_003_special_anchorable"
	anc_inst.state = IslandInstance.IslandState.ANCHORED
	pc.setup(null, null, Rect2i(1, 1, 16, 10), anc_inst)
	var anc_check: Dictionary = pc.can_place_at(Vector2i(5, 5), &"decor_lantern")
	_assert_eq(bool(anc_check.get("allowed", false)), true, "can place decor_lantern on ANCHORED island")

	pc.free()
	inv.free()
	return {
		"passed": _passed,
		"failed": _failed,
		"errors": _errors,
	}
