extends RefCounted
## Unit tests for P8.2 Lightweight Seasons (Spring / Summer / Autumn / Winter):
## - 7-day season cycle, day-in-season calculation, Vietnamese season names
## - Seasonal daylight tint differentiation
## - Seasonal weather probabilities (Winter has Snow / no Rain; Spring/Summer/Autumn have no Snow)
## - Crop favored_season metadata on crop .tres files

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
	var tm_script: Script = load("res://src/autoload/time_manager.gd") as Script
	var tm: Node = tm_script.new()

	# 1. 7-day cycle across all 4 seasons
	_assert(int(tm.call("get_season", 1)) == 0, "Day 1 should be SPRING")
	_assert(int(tm.call("get_day_in_season", 1)) == 1, "Day 1 should be day 1 of season")
	_assert(int(tm.call("get_season", 7)) == 0, "Day 7 should still be SPRING")
	_assert(int(tm.call("get_day_in_season", 7)) == 7, "Day 7 should be day 7 of season")
	_assert(int(tm.call("get_season", 8)) == 1, "Day 8 should be SUMMER")
	_assert(int(tm.call("get_day_in_season", 8)) == 1, "Day 8 should be day 1 of SUMMER")
	_assert(int(tm.call("get_season", 15)) == 2, "Day 15 should be AUTUMN")
	_assert(int(tm.call("get_season", 22)) == 3, "Day 22 should be WINTER")
	_assert(int(tm.call("get_season", 29)) == 0, "Day 29 should cycle back to SPRING")

	# 2. Season names & tints
	_assert(String(tm.call("get_season_name", 0)) == "Xuân", "SPRING name should be Xuân")
	_assert(String(tm.call("get_season_name", 1)) == "Hạ", "SUMMER name should be Hạ")
	_assert(String(tm.call("get_season_name", 2)) == "Thu", "AUTUMN name should be Thu")
	_assert(String(tm.call("get_season_name", 3)) == "Đông", "WINTER name should be Đông")
	var autumn_tint: Color = tm.call("get_season_tint", 2) as Color
	var winter_tint: Color = tm.call("get_season_tint", 3) as Color
	_assert(autumn_tint.r > autumn_tint.b, "Autumn tint should be warmer than blue")
	_assert(winter_tint.b > winter_tint.r, "Winter tint should be cooler than red")

	# 3. Seasonal weather constraints over 40 rolls
	var summer_snow: int = 0
	var winter_rain: int = 0
	var winter_snow: int = 0
	for _i in range(40):
		var sw: int = int(tm.call("roll_daily_weather", 10)) # Summer
		if sw == 3:
			summer_snow += 1
		var ww: int = int(tm.call("roll_daily_weather", 24)) # Winter
		if ww == 1:
			winter_rain += 1
		if ww == 3:
			winter_snow += 1
	_assert(summer_snow == 0, "Summer should never roll SNOW")
	_assert(winter_rain == 0, "Winter should never roll RAIN")
	_assert(winter_snow > 0, "Winter should roll SNOW across 40 days")

	# 4. Crop favored_season metadata
	var turnip: CropData = load("res://data/crops/turnip.tres") as CropData
	var starfruit: CropData = load("res://data/crops/starfruit.tres") as CropData
	var pumpkin: CropData = load("res://data/crops/pumpkin.tres") as CropData
	var potato: CropData = load("res://data/crops/potato.tres") as CropData
	_assert(turnip != null and turnip.favored_season == 0, "Turnip should favor SPRING (0)")
	_assert(starfruit != null and starfruit.favored_season == 1, "Starfruit should favor SUMMER (1)")
	_assert(pumpkin != null and pumpkin.favored_season == 2, "Pumpkin should favor AUTUMN (2)")
	_assert(potato != null and potato.favored_season == 3, "Potato should favor WINTER (3)")

	tm.free()
	return { "passed": passed, "failed": failed, "errors": errors }
