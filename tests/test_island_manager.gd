extends RefCounted
## Unit tests for IslandManager (1 island/day, no reroll on reload, fallback,
## 1-day & 2-hour warnings, player protection on expired island, travel reasons, anchoring).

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
	var im_script: Script = load("res://src/autoload/island_manager.gd")
	var im: Node = im_script.new()
	im.load_island_registry()
	im.reset_world(12345)

	# 1. Exact 1 island per day & NO reroll when called again on same day
	var inst_d1: IslandInstance = im.try_spawn_daily_island(1)
	_assert_eq(inst_d1 != null, true, "day 1 spawns an island")
	_assert_eq(inst_d1.state, IslandInstance.IslandState.APPROACHING, "newly spawned island starts APPROACHING")

	var dup_d1: IslandInstance = im.try_spawn_daily_island(1)
	_assert_eq(dup_d1 == null, true, "same-day reload/call never rerolls or spawns a 2nd island")
	_assert_eq(im.active_instances.size(), 2, "only home + day 1 island exist")

	# 2. Travel blocked while APPROACHING with explicit reason
	var check_approaching: Dictionary = im.can_travel_to(inst_d1.instance_id, true)
	_assert_eq(check_approaching["allowed"], false, "cannot travel while APPROACHING")
	_assert_eq(String(check_approaching["reason"]).is_empty(), false, "APPROACHING provides explicit reason")

	# 3. Becomes ACCESSIBLE at 08:00
	im.update_lifecycles(1, 8, "home")
	_assert_eq(inst_d1.state, IslandInstance.IslandState.ACCESSIBLE, "transitions to ACCESSIBLE at 08:00")

	# 4. Non-dock peek blocks departure with explicit reason
	var check_peek: Dictionary = im.can_travel_to(inst_d1.instance_id, false)
	_assert_eq(check_peek["allowed"], false, "cannot depart when map opened via M away from dock")

	# 5. Balloon tier lock test using special_anchorable_island (tier 2)
	var special: IslandInstance = IslandInstance.new()
	special.instance_id = "test_special"
	special.data_id = &"special_anchorable_island"
	special.state = IslandInstance.IslandState.ACCESSIBLE
	special.depart_day = 10
	special.depart_hour = 18
	im.active_instances[special.instance_id] = special

	var check_tier1: Dictionary = im.can_travel_to(special.instance_id, true)
	_assert_eq(check_tier1["allowed"], false, "tier 1 balloon cannot travel to tier 2 special island")
	im.balloon_tier = 2
	var check_tier2: Dictionary = im.can_travel_to(special.instance_id, true)
	_assert_eq(check_tier2["allowed"], true, "tier 2 balloon can travel to special island")

	# 6. Anchoring rules: normal island rejected, anchorable island accepted
	var normal_id: String = inst_d1.instance_id
	if im.get_island_data(inst_d1.data_id).can_anchor == false:
		var anc_normal: Dictionary = im.anchor_island(normal_id)
		_assert_eq(anc_normal["ok"], false, "normal island cannot be anchored")
	var anc_special: Dictionary = im.anchor_island(special.instance_id)
	_assert_eq(anc_special["ok"], true, "special anchorable island anchors successfully")
	_assert_eq(special.state, IslandInstance.IslandState.ANCHORED, "anchored island state becomes ANCHORED")

	# 7. Player protection: expired island stays DEPARTING while player is on it, then departs after leaving
	var warnings: Array[String] = []
	im.island_warning.connect(func(_id: String, r: String) -> void: warnings.append(r))
	im.update_lifecycles(inst_d1.depart_day - 1, inst_d1.depart_hour, inst_d1.instance_id)
	_assert_eq(inst_d1.warned_one_day, true, "1-day warning fired")

	im.update_lifecycles(inst_d1.depart_day, inst_d1.depart_hour + 2, inst_d1.instance_id)
	_assert_eq(im.active_instances.has(inst_d1.instance_id), true, "expired island NOT removed while player is on it")
	_assert_eq(inst_d1.state, IslandInstance.IslandState.DEPARTING, "expired island stays DEPARTING while player is on it")

	im.finalize_departing_island_if_needed(inst_d1.instance_id, inst_d1.depart_day, inst_d1.depart_hour + 2)
	_assert_eq(im.active_instances.has(inst_d1.instance_id), false, "expired island removed safely after player leaves")

	# 8. IslandInstance serialization round-trip
	special.custom_name = "Đảo Pha Lê"
	var dict_copy: Dictionary = special.to_dict()
	var restored: IslandInstance = IslandInstance.from_dict(dict_copy)
	_assert_eq(restored.instance_id, special.instance_id, "restored instance_id matches")
	_assert_eq(restored.state, IslandInstance.IslandState.ANCHORED, "restored ANCHORED state preserved")
	_assert_eq(restored.custom_name, "Đảo Pha Lê", "restored custom_name preserved")

	# 9. Expansion island default names & custom renaming
	_assert_eq(im.get_expansion_display_name("home_west_workshop"), "Đảo Phía Tây", "default west island name")
	_assert_eq(im.get_expansion_display_name("home_south_garden"), "Đảo Phía Nam", "default south island name")
	var renamed: String = im.set_island_custom_name("home_west_workshop", "  Vườn Cà Rốt  ")
	_assert_eq(renamed, "Vườn Cà Rốt", "custom west island name trimmed & applied")
	_assert_eq(im.get_expansion_display_name("home_west_workshop"), "Vườn Cà Rốt", "expansion display name reflects custom name")
	var reset_name: String = im.set_island_custom_name("home_west_workshop", "")
	_assert_eq(reset_name, "Đảo Phía Tây", "empty custom name resets to default")

	# 10. Unloaded expansion island crops advance & auto-water on rainy mornings without error
	var west_inst: IslandInstance = IslandManager.get_or_create_expansion_instance("home_west_workshop")
	var sample_plot: FarmPlotData = FarmPlotData.new()
	sample_plot.tilled = true
	sample_plot.watered = true
	sample_plot.plant(&"turnip")
	west_inst.farm_plots["3,3"] = sample_plot.to_dict()
	var prev_weather: TimeManager.WeatherType = TimeManager.current_weather
	var prev_island: String = GameManager.current_island_id
	GameManager.current_island_id = IslandManager.HOME_INSTANCE_ID
	TimeManager.current_weather = TimeManager.WeatherType.RAIN
	IslandManager._advance_unloaded_island_crops()
	var updated_plot: FarmPlotData = FarmPlotData.from_dict(west_inst.farm_plots["3,3"] as Dictionary)
	_assert_eq(updated_plot.stage >= 1 or updated_plot.days_in_stage >= 1, true, "unloaded west island crop grows overnight")
	_assert_eq(updated_plot.watered, true, "unloaded west island crop auto-waters on rainy morning")
	west_inst.farm_plots.clear()
	TimeManager.current_weather = prev_weather
	GameManager.current_island_id = prev_island

	im.free()
	return { "passed": _passed, "failed": _failed, "errors": _errors }
