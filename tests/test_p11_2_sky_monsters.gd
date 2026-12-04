extends RefCounted
## Unit tests for P11.2 Sky Island Monsters:
## - All 3 monster species (cloud_slime, stone_golem, crystal_wisp) have valid specs & spritesheets
## - Deterministic island -> species mapping
## - SkyMonster.take_damage() reduces HP, triggers defeat signal, awards coins & drops
## - Defeated monster state saved in IslandInstance.node_states persists across Save/Load JSON v1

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
	var mon_script: Script = load("res://src/islands/sky_monster.gd") as Script

	_assert(inv != null and ism != null and tm != null and mon_script != null, "Core autoloads & SkyMonster script should load")
	if inv == null or ism == null or tm == null or mon_script == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	# 1. All 3 monster species registered with valid spritesheets and positive combat stats
	for sp in ["cloud_slime", "stone_golem", "crystal_wisp"]:
		_assert(SkyMonster.MONSTER_SPECS.has(sp), "MONSTER_SPECS should contain %s" % sp)
		var spec: Dictionary = SkyMonster.MONSTER_SPECS[sp]
		_assert(int(spec["max_hp"]) > 0 and int(spec["damage"]) > 0, "%s should have positive HP and damage" % sp)
		var tex: Texture2D = load(String(spec["tex"])) as Texture2D
		_assert(tex != null, "%s spritesheet texture should load cleanly" % sp)

	# 2. Biome -> species mapping
	_assert(SkyMonster.get_species_for_island(&"forest_island") == "cloud_slime", "forest_island should spawn cloud_slime")
	_assert(SkyMonster.get_species_for_island(&"stone_iron_island") == "stone_golem", "stone_iron_island should spawn stone_golem")
	_assert(SkyMonster.get_species_for_island(&"special_anchorable") == "crystal_wisp", "special_anchorable should spawn crystal_wisp")

	# 3. SkyMonster damage -> defeat -> coins & item drop
	inv.call("reset_bag")
	inv.set("coins", 100)
	var m: SkyMonster = SkyMonster.new()
	m.setup("monster_00", "cloud_slime", Vector2(120, 120), Rect2(0, 0, 320, 240), null)
	var defeated_flag: Array[bool] = [false]
	m.defeated.connect(func(_id: String, _sp: String, _msg: String, _drops: Array[StringName]) -> void:
		defeated_flag[0] = true
	)
	var died_first: bool = m.take_damage(12, Vector2(60, 0))
	_assert(not died_first and m.hp == 16, "First 12-dmg hit on 28-HP Cloud Slime should leave 16 HP")
	var died_second: bool = m.take_damage(20, Vector2(60, 0))
	_assert(died_second and defeated_flag[0], "Lethal hit should defeat monster and emit defeated signal")
	_assert(int(inv.get("coins")) == 115, "Defeating Cloud Slime should grant +15 coins")
	_assert(int(inv.call("count_item", &"forage_mushroom")) == 1, "Defeating Cloud Slime should drop +1 forage_mushroom")
	m.free()

	# 4. Defeated monster state in IslandInstance.node_states persists across Save/Load JSON v1
	ism.call("reset_world", 20261204)
	var inst: IslandInstance = ism.call("try_spawn_daily_island", 1) as IslandInstance
	_assert(inst != null, "Daily visiting island should spawn")
	if inst != null:
		inst.node_states["monster_00"] = { "depleted": true, "day": 1 }
		var snap: Dictionary = save_script.build_snapshot_from_managers(tm, inv, ism, gm)
		ism.call("reset_world")
		save_script.apply_snapshot_to_managers(snap, tm, inv, ism, gm)
		var restored: IslandInstance = ism.call("get_instance", inst.instance_id) as IslandInstance
		var saved_m: Variant = restored.node_states.get("monster_00", {}) if restored != null else {}
		_assert(saved_m is Dictionary and bool((saved_m as Dictionary).get("depleted", false)), "Defeated monster state should persist across Save/Load")

	ism.call("reset_world")
	inv.call("reset_bag")
	return { "passed": passed, "failed": failed, "errors": errors }
