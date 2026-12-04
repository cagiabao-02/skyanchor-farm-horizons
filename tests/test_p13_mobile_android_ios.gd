extends RefCounted
## Unit tests for Phase P13 (Mobile Touch Controls, Safe Area, Android APK & iOS Unsigned IPA):
## - AudioManager touch_controls_mode (0=Auto, 1=On, 2=Off) & is_touch_controls_enabled()
## - TouchControlsOverlay.compute_joystick_vector() deadzone & normalization
## - export_presets.cfg contains valid Android (preset.3) & iOS (preset.4) presets with bundle ID & Landscape lock
## - .github/workflows/release.yml contains Android APK & iOS unsigned IPA build jobs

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
	var am: Node = tree.root.get_node_or_null("AudioManager") if tree != null else null
	_assert(am != null, "AudioManager should be present")
	if am == null:
		return { "passed": passed, "failed": failed, "errors": errors }

	# 1. Touch controls mode override
	var orig_mode: int = int(am.get("touch_controls_mode"))
	am.call("set_touch_controls_mode", 1)
	_assert(bool(am.call("is_touch_controls_enabled")), "touch_controls_mode == 1 should force touch controls ON")
	am.call("set_touch_controls_mode", 2)
	_assert(not bool(am.call("is_touch_controls_enabled")), "touch_controls_mode == 2 should force touch controls OFF")
	am.call("set_touch_controls_mode", orig_mode)

	# 2. Virtual joystick vector math
	var touch_script: Script = load("res://src/ui/touch_controls_overlay.gd") as Script
	_assert(touch_script != null, "touch_controls_overlay.gd should load cleanly")
	if touch_script != null:
		var v_dead: Vector2 = touch_script.call("compute_joystick_vector", Vector2(2.0, 1.0)) as Vector2
		_assert(v_dead == Vector2.ZERO, "Small offset inside deadzone should return Vector2.ZERO")
		var v_right: Vector2 = touch_script.call("compute_joystick_vector", Vector2(50.0, 0.0)) as Vector2
		_assert(is_equal_approx(v_right.x, 1.0) and is_equal_approx(v_right.y, 0.0), "Full right push should clamp to (1, 0)")
		var v_diag: Vector2 = touch_script.call("compute_joystick_vector", Vector2(30.0, 30.0)) as Vector2
		_assert(is_equal_approx(v_diag.length(), 1.0), "Diagonal push should normalize to unit length 1.0")
		var z_in: float = float(touch_script.call("compute_pinch_zoom", 1.0, 100.0, 150.0))
		_assert(is_equal_approx(z_in, 1.5), "Pinch spread 100->150 should zoom 1.0 -> 1.5")
		var z_max: float = float(touch_script.call("compute_pinch_zoom", 1.5, 100.0, 300.0))
		_assert(is_equal_approx(z_max, 2.0), "Pinch zoom should clamp to max 2.0")
		var z_min: float = float(touch_script.call("compute_pinch_zoom", 1.0, 200.0, 50.0))
		_assert(is_equal_approx(z_min, 0.85), "Pinch zoom should clamp to min 0.85")

	# 2b. Mobile display orientation, expand aspect, and pixel HUD/touch icons
	_assert(int(ProjectSettings.get_setting("display/window/handheld/orientation", 0)) == 4, "Handheld orientation should be sensor_landscape (4)")
	_assert(String(ProjectSettings.get_setting("display/window/stretch/aspect", "")) == "expand", "Stretch aspect should be expand for full-screen mobile displays")
	_assert(ResourceLoader.exists("res://assets/ui/icons/icon_heart.png"), "Pixel heart icon asset should exist for HpPanel")
	_assert(ResourceLoader.exists("res://assets/ui/icons/icon_touch_bag.png"), "Pixel touch bag icon should exist")
	_assert(ResourceLoader.exists("res://assets/ui/icons/icon_touch_map.png"), "Pixel touch map icon should exist")
	_assert(ResourceLoader.exists("res://assets/ui/icons/icon_touch_interact.png"), "Pixel touch interact icon should exist")
	_assert(ResourceLoader.exists("res://assets/ui/icons/icon_touch_use.png"), "Pixel touch use icon should exist")

	# 2c. Customizable touch button offsets in AudioManager
	var orig_use_off: Vector2 = am.get("touch_use_offset") as Vector2
	var orig_int_off: Vector2 = am.get("touch_interact_offset") as Vector2
	am.call("set_touch_button_offsets", Vector2(-60.0, -55.0), Vector2(-110.0, -50.0))
	_assert((am.get("touch_use_offset") as Vector2) == Vector2(-60.0, -55.0), "Custom touch use button offset should save")
	_assert((am.get("touch_interact_offset") as Vector2) == Vector2(-110.0, -50.0), "Custom touch interact button offset should save")
	am.call("reset_touch_button_offsets")
	_assert((am.get("touch_use_offset") as Vector2) == Vector2(-46.0, -46.0), "Reset touch use button offset should restore default")
	am.call("set_touch_button_offsets", orig_use_off, orig_int_off)

	# 3. Android & iOS export presets in export_presets.cfg
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load("res://export_presets.cfg")
	_assert(err == OK, "export_presets.cfg should load cleanly")
	if err == OK:
		_assert(String(cfg.get_value("preset.3", "platform", "")) == "Android", "preset.3 should be Android")
		_assert(String(cfg.get_value("preset.3.options", "package/unique_name", "")) == "com.skyanchor.farmhorizons", "Android package name should match")
		_assert(bool(cfg.get_value("preset.3.options", "architectures/arm64-v8a", false)), "Android preset should enable arm64-v8a")
		_assert(String(cfg.get_value("preset.4", "platform", "")) == "iOS", "preset.4 should be iOS")
		_assert(String(cfg.get_value("preset.4.options", "application/bundle_identifier", "")) == "com.skyanchor.farmhorizons", "iOS bundle identifier should match")
		_assert(not String(cfg.get_value("preset.4.options", "application/app_store_team_id", "")).is_empty(), "iOS preset should have non-empty team ID placeholder for Xcode project export")
		_assert(bool(cfg.get_value("preset.4.options", "application/export_project_only", false)), "iOS preset should enable export_project_only for unsigned CI xcodebuild")
		_assert(bool(cfg.get_value("preset.4.options", "orientation/landscape_left", false)), "iOS preset should support Landscape")
		_assert(not bool(cfg.get_value("preset.4.options", "orientation/portrait", true)), "iOS preset should lock out Portrait")

	# 4. ProjectSettings enables ETC2/ASTC for Web mobile, Android & iOS exports
	_assert(bool(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc", false)), "import_etc2_astc must be enabled for Web mobile, Android & iOS exports")

	# 5. release.yml includes Android SDK editor settings, Android APK & iOS unsigned IPA targets
	var yml: String = FileAccess.get_file_as_string("res://.github/workflows/release.yml")
	_assert(yml.contains("export/android/android_sdk_path"), "release.yml should configure Android SDK path in Godot editor settings")
	_assert(yml.contains("SkyanchorFarmHorizons-android.apk"), "release.yml should publish Android APK")
	_assert(yml.contains("SkyanchorFarmHorizons-ios-unsigned.ipa"), "release.yml should publish iOS unsigned IPA")
	_assert(yml.contains("CODE_SIGNING_ALLOWED=NO"), "release.yml iOS job should build unsigned IPA cleanly")
	_assert(yml.contains("-scheme \"SkyanchorFarmHorizons\""), "release.yml iOS job should build Xcode scheme with -derivedDataPath")

	return { "passed": passed, "failed": failed, "errors": errors }
