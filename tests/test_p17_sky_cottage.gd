extends RefCounted
## Unit tests for Phase P17 — Sky Cottage Interior & Wardrobe (Nội Thất Nhà Trên Mây & Tủ Đồ):
## - Cottage instance creation & hidden from World Map active island list
## - Cottage Kitchen includes all Campfire recipes + 2 specialty dishes (Starfruit Tart, Four-Season Hotpot)
## - All 5 new indoor furniture items are craftable & placeable in PlacementController
## - Wardrobe supports 4 player outfits with validation & SaveManager JSON v1 round-trip
## - CottageInterior scene, WardrobeUI script, and all 10 new pixel-art sprites exist cleanly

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

	_assert(ism != null and inv != null and tm != null and gm != null, "Core autoloads should be present")
	if ism == null or inv == null or tm == null or gm == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	ism.call("reset_world", 171717)
	inv.call("reset_bag")
	gm.call("set_player_outfit", &"default")

	# 1. Cottage instance is ANCHORED and excluded from WorldMap active list
	var cottage: IslandInstance = ism.call("get_or_create_cottage_instance") as IslandInstance
	_assert(cottage != null and cottage.instance_id == "home_cottage", "Cottage instance should be created with id home_cottage")
	_assert(cottage != null and cottage.state == IslandInstance.IslandState.ANCHORED, "Cottage instance should be ANCHORED (buildable)")
	var map_list: Array = ism.call("get_all_active_instances") as Array
	var found_cottage_in_map: bool = false
	for inst in map_list:
		if (inst as IslandInstance).instance_id == "home_cottage":
			found_cottage_in_map = true
	_assert(not found_cottage_in_map, "home_cottage should not appear in WorldMap active island list")

	# 2. Cottage Kitchen includes all 8 Campfire recipes + 2 Kitchen specialty recipes = 10 total
	var kitchen_recipes: Array = inv.call("get_recipes_for_station", RecipeData.StationType.KITCHEN) as Array
	_assert(kitchen_recipes.size() == 10, "Cottage Kitchen should offer 10 recipes (8 Campfire + 2 Kitchen, got %d)" % kitchen_recipes.size())

	inv.call("add_item", &"crop_starfruit", 1)
	inv.call("add_item", &"animal_egg", 1)
	inv.call("add_item", &"animal_milk", 1)
	var tart_res: Dictionary = inv.call("craft_recipe", &"cook_starfruit_tart", 1) as Dictionary
	_assert(bool(tart_res.get("ok", false)), "Cooking Starfruit Tart should succeed")
	var tart_item: ItemData = inv.call("get_item_data", &"food_starfruit_tart") as ItemData
	_assert(tart_item != null and tart_item.energy_restore == 100 and tart_item.sell_price == 260, "Starfruit Tart restores 100 NL and sells for 260 Xu")

	inv.call("add_item", &"crop_turnip", 1)
	inv.call("add_item", &"crop_carrot", 1)
	inv.call("add_item", &"crop_potato", 1)
	inv.call("add_item", &"forage_mushroom", 2)
	var hotpot_res: Dictionary = inv.call("craft_recipe", &"cook_four_season_hotpot", 1) as Dictionary
	_assert(bool(hotpot_res.get("ok", false)), "Cooking Four-Season Hotpot should succeed")
	var hotpot_item: ItemData = inv.call("get_item_data", &"food_four_season_hotpot") as ItemData
	_assert(hotpot_item != null and hotpot_item.energy_restore == 100 and hotpot_item.sell_price == 320, "Four-Season Hotpot restores 100 NL and sells for 320 Xu")

	# 3. All 5 new indoor furniture items are registered & placeable
	var furn_ids: Array[StringName] = [
		&"decor_cloud_rug",
		&"decor_tea_table",
		&"decor_bookshelf",
		&"decor_indoor_plant",
		&"decor_display_shelf",
	]
	for fid in furn_ids:
		var fd: ItemData = inv.call("get_item_data", fid) as ItemData
		_assert(fd != null and fd.icon != null, "Furniture item %s should be registered with icon" % String(fid))
		_assert(PlacementController.is_placeable_item(fid), "Furniture item %s should be placeable" % String(fid))

	# 4. Wardrobe 4 outfits + SaveManager JSON v1 round-trip (outfit + cottage furniture)
	var outfits: Array = gm.call("get_all_outfit_ids") as Array
	_assert(outfits.size() == 4, "Wardrobe should offer 4 outfits")
	_assert(not bool(gm.call("set_player_outfit", &"nonexistent_outfit")), "Invalid outfit id should be rejected")
	_assert(bool(gm.call("set_player_outfit", &"aurora_cloak")), "Switching to aurora_cloak should succeed")
	_assert(gm.get("player_outfit_id") == &"aurora_cloak", "GameManager.player_outfit_id should be aurora_cloak")

	cottage.buildings.append({ "item_id": "decor_tea_table", "x": 6, "y": 6 })
	var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
	gm.call("set_player_outfit", &"default")
	ism.call("reset_world", 99999)
	save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
	_assert(gm.get("player_outfit_id") == &"aurora_cloak", "Save/Load should restore player_outfit_id=aurora_cloak")
	var restored_cottage: IslandInstance = ism.call("get_or_create_cottage_instance") as IslandInstance
	_assert(restored_cottage.buildings.size() == 1 and String(restored_cottage.buildings[0].get("item_id", "")) == "decor_tea_table", "Save/Load should restore cottage furniture")

	# 5. Scene, UI script, and all 10 new sprite assets exist
	_assert(ResourceLoader.exists("res://scenes/islands/cottage_interior.tscn"), "cottage_interior.tscn should exist")
	_assert(load("res://src/ui/wardrobe_ui.gd") != null, "wardrobe_ui.gd should load cleanly")
	for p in [
		"res://assets/sprites/items/food_starfruit_tart.png",
		"res://assets/sprites/items/food_four_season_hotpot.png",
		"res://assets/sprites/items/decor_cloud_rug.png",
		"res://assets/sprites/items/decor_tea_table.png",
		"res://assets/sprites/items/decor_bookshelf.png",
		"res://assets/sprites/items/decor_indoor_plant.png",
		"res://assets/sprites/items/decor_display_shelf.png",
		"res://assets/sprites/player/hat_sun_straw.png",
		"res://assets/sprites/player/hat_aurora_hood.png",
		"res://assets/sprites/player/hat_sakura_blossom.png",
	]:
		_assert(ResourceLoader.exists(p), "Asset %s should exist" % p)

	# Clean reset
	gm.call("set_player_outfit", &"default")
	ism.call("reset_world", 20261129)
	inv.call("reset_bag")

	return { "passed": passed, "failed": failed, "errors": errors }
