extends RefCounted
## Unit tests for P8.3 Sky Fishing:
## - Fishing rod item & workbench recipe registration
## - All 5 Sky Fish items registered with FISH category, sell price & energy_restore
## - FishingUI.roll_sky_fish seasonal/weather/time distribution & validity
## - FishingUI scene integrity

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
	var inv: Node = tree.root.get_node_or_null("InventoryManager") if tree != null else null
	_assert(inv != null, "InventoryManager autoload should be present")
	if inv == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	# 1. Fishing rod & recipe
	var rod: ItemData = inv.call("get_item_data", &"tool_fishing_rod") as ItemData
	_assert(rod != null, "tool_fishing_rod item should be registered")
	if rod != null:
		_assert(rod.tool_type == ItemData.ToolType.FISHING_ROD, "tool_fishing_rod should have FISHING_ROD tool_type")
		_assert(rod.is_protected_from_sell, "tool_fishing_rod should be protected from accidental sell")
		_assert(rod.icon != null, "tool_fishing_rod should have an icon texture")

	var recipe: RecipeData = inv.call("get_recipe_data", &"craft_fishing_rod") as RecipeData
	_assert(recipe != null, "craft_fishing_rod recipe should be registered")
	if recipe != null:
		_assert(recipe.output_item_id == &"tool_fishing_rod", "craft_fishing_rod should output tool_fishing_rod")

	# 2. All 5 Sky Fish items
	var expected_fish: Array[StringName] = [
		&"fish_cloud_minnow",
		&"fish_breeze_carp",
		&"fish_sun_koi",
		&"fish_mist_eel",
		&"fish_star_whale",
	]
	for fid in expected_fish:
		var fd: ItemData = inv.call("get_item_data", fid) as ItemData
		_assert(fd != null, "Sky fish %s should be registered" % String(fid))
		if fd != null:
			_assert(fd.category == ItemData.ItemCategory.FISH, "%s should have FISH category" % String(fid))
			_assert(fd.sell_price > 0 and fd.energy_restore > 0, "%s should have positive sell_price and energy_restore" % String(fid))
			_assert(fd.icon != null, "%s should have an icon texture" % String(fid))

	# 3. FishingUI.roll_sky_fish deterministic validity across 50 rolls
	var fishing_script: Script = load("res://src/ui/fishing_ui.gd") as Script
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261201
	var caught_types: Dictionary = {}
	for i in range(50):
		var fid: StringName = fishing_script.roll_sky_fish(i % 4, i % 4, (i * 3) % 24, rng)
		_assert(expected_fish.has(fid), "roll_sky_fish must return a valid Sky Fish ID")
		caught_types[fid] = true
	_assert(caught_types.size() >= 3, "50 rolls across seasons/weather/hours should produce multiple Sky Fish species")

	# 4. FishingUI scene loads & instantiates cleanly
	var scene: PackedScene = load("res://scenes/ui/fishing_ui.tscn") as PackedScene
	_assert(scene != null, "fishing_ui.tscn should load cleanly")
	if scene != null:
		var inst: Node = scene.instantiate()
		_assert(inst != null, "fishing_ui.tscn should instantiate cleanly")
		if inst != null:
			inst.free()

	# 5. FishingUI reel energy gain rolls strictly within 0..100%
	var g_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	g_rng.seed = 20261203
	var all_in_range: bool = true
	for _k in range(50):
		var g: int = int(fishing_script.call("roll_reel_gain", g_rng))
		if g < 0 or g > 100:
			all_in_range = false
	_assert(all_in_range, "roll_reel_gain should always return 0..100")

	return { "passed": passed, "failed": failed, "errors": errors }
