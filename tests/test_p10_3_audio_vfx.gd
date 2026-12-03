extends RefCounted
## Unit tests for P10.3 Seasonal/Night Audio Mood & Visual Polish:
## - AudioManager.compute_bgm_pitch returns distinct seasonal moods + softer night multiplier
## - WeatherOverlay.get_ambient_mode returns spring_petals, autumn_leaves, fireflies, and meteor_shower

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
	var audio_script: Script = load("res://src/autoload/audio_manager.gd") as Script
	var weather_script: Script = load("res://src/ui/weather_overlay.gd") as Script

	# 1. Seasonal & night BGM pitch calculations
	var p_spring: float = float(audio_script.call("compute_bgm_pitch", 0, false))
	var p_summer: float = float(audio_script.call("compute_bgm_pitch", 1, false))
	var p_autumn: float = float(audio_script.call("compute_bgm_pitch", 2, false))
	var p_winter: float = float(audio_script.call("compute_bgm_pitch", 3, false))
	var p_spring_night: float = float(audio_script.call("compute_bgm_pitch", 0, true))

	_assert(p_summer > p_spring, "Summer BGM pitch should be livelier than Spring")
	_assert(p_autumn < p_spring, "Autumn BGM pitch should be mellower than Spring")
	_assert(p_winter < p_autumn, "Winter BGM pitch should be calmer than Autumn")
	_assert(p_spring_night < p_spring, "Night BGM pitch should be softer than daytime")

	# 2. WeatherOverlay ambient visual modes
	_assert(weather_script.call("get_ambient_mode", 0, 0, 1, 10) == &"spring_petals", "Sunny Spring day should show spring_petals")
	_assert(weather_script.call("get_ambient_mode", 2, 0, 16, 11) == &"autumn_leaves", "Sunny Autumn day should show autumn_leaves")
	_assert(weather_script.call("get_ambient_mode", 1, 0, 9, 20) == &"fireflies", "Clear Summer evening should show fireflies")
	_assert(weather_script.call("get_ambient_mode", 0, 1, 2, 20) == &"none", "Rainy evening should not spawn fireflies")
	_assert(weather_script.call("get_ambient_mode", 0, 0, 7, 19) == &"meteor_shower", "Day 7 at 19:00 should trigger meteor_shower")
	_assert(weather_script.call("get_ambient_mode", 1, 0, 14, 21) == &"meteor_shower", "Day 14 at 21:00 should trigger meteor_shower")

	return { "passed": passed, "failed": failed, "errors": errors }
