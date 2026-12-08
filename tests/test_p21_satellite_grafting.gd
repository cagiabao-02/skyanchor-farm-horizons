extends RefCounted
## Unit tests for P21: Satellite Island Grafting (Hot Spring once/day full Energy+HP restore,
## Permafrost Garden year-round Winter crop bonus, Sakura Glade 2x pet hearts + Spring crop bonus,
## and SaveManager JSON v1 persistence).

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("    [FAIL] %s" % msg)


func run() -> Dictionary:
	_passed = 0
	_failed = 0

	IslandManager.reset_world(212121)
	InventoryManager.reset_bag()
	InventoryManager.coins = 100
	TimeManager.reset_for_new_game()

	# 1. Initially no satellites grafted
	_assert(IslandManager.grafted_satellites.is_empty(), "Should start with 0 grafted satellites")
	_assert(not IslandManager.can_use_hot_spring(), "Hot spring should not be usable before grafting")
	_assert(not IslandManager.is_season_crop_favored_by_satellite(3), "Winter crop should not be satellite-favored before Permafrost")
	_assert(not IslandManager.is_season_crop_favored_by_satellite(0), "Spring crop should not be satellite-favored before Sakura")

	var fail_graft: Dictionary = IslandManager.graft_satellite(&"hot_spring")
	_assert(not bool(fail_graft.get("ok", true)), "Grafting without Satellite Map Shard/materials should fail")

	# 2. Provide materials and graft all 3 satellites
	InventoryManager.coins = 2500
	InventoryManager.add_item(&"rare_satellite_map_shard", 3)
	InventoryManager.add_item(&"material_stone", 15)
	InventoryManager.add_item(&"material_wood", 25)
	InventoryManager.add_item(&"bar_iron", 4)
	InventoryManager.add_item(&"crystal_amethyst", 4)
	InventoryManager.add_item(&"rare_light_silk", 2)

	var g1: Dictionary = IslandManager.graft_satellite(&"hot_spring")
	_assert(bool(g1.get("ok", false)) and IslandManager.has_satellite(&"hot_spring"), "Grafting Hot Spring should succeed")
	var g1_dup: Dictionary = IslandManager.graft_satellite(&"hot_spring")
	_assert(not bool(g1_dup.get("ok", true)), "Duplicate Hot Spring graft should be rejected")

	# 3. Hot Spring restores 100% Energy & 100% HP once per day
	GameManager.energy = 15
	GameManager.hp = 30
	_assert(IslandManager.can_use_hot_spring(1), "Hot Spring should be usable on Day 1")
	var soak1: Dictionary = IslandManager.use_hot_spring(1)
	_assert(bool(soak1.get("ok", false)), "Using Hot Spring should succeed")
	_assert(GameManager.energy == GameManager.max_energy, "Hot Spring should restore full energy")
	_assert(GameManager.hp == GameManager.max_hp, "Hot Spring should restore full HP")
	_assert(not IslandManager.can_use_hot_spring(1), "Hot Spring should not be usable twice on Day 1")
	var soak_dup: Dictionary = IslandManager.use_hot_spring(1)
	_assert(not bool(soak_dup.get("ok", true)), "Second Hot Spring use on same day should fail")
	_assert(IslandManager.can_use_hot_spring(2), "Hot Spring should reset on Day 2")

	# 4. Permafrost Garden & Sakura Glade micro-biome buffs
	var g2: Dictionary = IslandManager.graft_satellite(&"permafrost")
	var g3: Dictionary = IslandManager.graft_satellite(&"sakura_glade")
	_assert(bool(g2.get("ok", false)) and bool(g3.get("ok", false)), "Grafting Permafrost & Sakura should succeed")
	_assert(IslandManager.is_season_crop_favored_by_satellite(3), "Permafrost should favor Winter crops year-round")
	_assert(IslandManager.is_season_crop_favored_by_satellite(0), "Sakura Glade should favor Spring crops year-round")

	# Verify Sakura Glade doubles animal petting heart gain (+1.0 instead of +0.5)
	IslandManager.home_animals.clear()
	IslandManager.home_animals.append({ "uid": "pet_sakura_01", "species": "chicken", "name": "Gà Mây", "hearts": 1.0, "petted_today": false, "has_product": false })
	var pet_res: Dictionary = IslandManager.interact_animal("pet_sakura_01")
	_assert(bool(pet_res.get("ok", false)), "Petting animal should succeed")
	var updated_hearts: float = float((IslandManager.home_animals[0] as Dictionary).get("hearts", 0.0))
	_assert(is_equal_approx(updated_hearts, 2.0), "Sakura Glade should double pet heart gain (1.0 -> 2.0, got %.2f)" % updated_hearts)

	# 5. SaveManager JSON v1 roundtrip
	var snap: Dictionary = SaveManager.build_snapshot_from_managers(TimeManager, InventoryManager, IslandManager, GameManager)
	IslandManager.reset_world(99999)
	_assert(IslandManager.grafted_satellites.is_empty() and IslandManager.hot_spring_used_day == 0, "reset_world should clear satellites")
	var ok_load: bool = SaveManager.apply_snapshot_to_managers(snap, TimeManager, InventoryManager, IslandManager, GameManager)
	_assert(ok_load, "SaveManager should restore satellite snapshot")
	_assert(IslandManager.has_satellite(&"hot_spring") and IslandManager.has_satellite(&"permafrost") and IslandManager.has_satellite(&"sakura_glade"), "All 3 grafted satellites should persist")
	_assert(IslandManager.hot_spring_used_day == 1, "hot_spring_used_day=1 should persist")

	# Clean up
	IslandManager.reset_world(20261129)
	InventoryManager.reset_bag()
	TimeManager.reset_for_new_game()
	GameManager.restore_energy_full()
	GameManager.restore_hp_full()

	return { "passed": _passed, "failed": _failed }
