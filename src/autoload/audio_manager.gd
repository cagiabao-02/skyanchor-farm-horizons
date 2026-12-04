extends Node
## Manages cozy Day/Night acoustic BGM tracks, custom cozy SFX pool,
## separate Music/SFX volume sliders, and accessibility preferences (reduce_screen_shake).

const SETTINGS_PATH: String = "user://settings.cfg"
const SFX_POOL_SIZE: int = 6

const REBINDABLE_ACTIONS: Array[Dictionary] = [
	{ "action": &"move_up", "label": "Đi lên", "default_key": KEY_W },
	{ "action": &"move_down", "label": "Đi xuống", "default_key": KEY_S },
	{ "action": &"move_left", "label": "Sang trái", "default_key": KEY_A },
	{ "action": &"move_right", "label": "Sang phải", "default_key": KEY_D },
	{ "action": &"use_tool", "label": "Dùng công cụ", "default_key": KEY_SPACE },
	{ "action": &"interact", "label": "Tương tác / Ăn", "default_key": KEY_E },
	{ "action": &"toggle_inventory", "label": "Túi đồ", "default_key": KEY_TAB },
	{ "action": &"toggle_map", "label": "Bản đồ", "default_key": KEY_M },
	{ "action": &"hotbar_1", "label": "Hotbar 1", "default_key": KEY_1 },
	{ "action": &"hotbar_2", "label": "Hotbar 2", "default_key": KEY_2 },
	{ "action": &"hotbar_3", "label": "Hotbar 3", "default_key": KEY_3 },
	{ "action": &"hotbar_4", "label": "Hotbar 4", "default_key": KEY_4 },
	{ "action": &"hotbar_5", "label": "Hotbar 5", "default_key": KEY_5 },
	{ "action": &"hotbar_6", "label": "Hotbar 6", "default_key": KEY_6 },
	{ "action": &"hotbar_7", "label": "Hotbar 7", "default_key": KEY_7 },
	{ "action": &"hotbar_8", "label": "Hotbar 8", "default_key": KEY_8 },
	{ "action": &"hotbar_9", "label": "Hotbar 9", "default_key": KEY_9 },
]

signal music_changed(track_id: StringName)
signal settings_changed()

const BGM_TRACKS: Dictionary = {
	&"day": "res://assets/audio/bgm/bgm_main_theme.ogg",
	&"night": "res://assets/audio/bgm/bgm_main_theme.ogg",
}

const WEATHER_AMBIENCE: Dictionary = {
	&"rain": "res://assets/audio/sfx/amb_rain.wav",
	&"wind": "res://assets/audio/sfx/amb_wind.wav",
}

const SFX_BANK: Dictionary = {
	&"swing": [
		"res://assets/audio/sfx/sfx_swing.wav",
	],
	&"chop_wood": [
		"res://assets/audio/sfx/sfx_chop_wood_1.wav",
		"res://assets/audio/sfx/sfx_chop_wood_2.wav",
	],
	&"mine_stone": [
		"res://assets/audio/sfx/sfx_mine_stone_1.wav",
		"res://assets/audio/sfx/sfx_mine_stone_2.wav",
	],
	&"tool_hit": [
		"res://assets/audio/sfx/sfx_chop_wood_1.wav",
		"res://assets/audio/sfx/sfx_chop_wood_2.wav",
	],
	&"till": [
		"res://assets/audio/sfx/sfx_till_soil_1.wav",
		"res://assets/audio/sfx/sfx_till_soil_2.wav",
	],
	&"water": [
		"res://assets/audio/sfx/sfx_water_splash_1.wav",
		"res://assets/audio/sfx/sfx_water_splash_2.wav",
	],
	&"plant": [
		"res://assets/audio/sfx/sfx_plant_seed.wav",
	],
	&"pickup": [
		"res://assets/audio/sfx/sfx_pickup_pop.wav",
	],
	&"coin": [
		"res://assets/audio/sfx/sfx_coin_chime.wav",
	],
	&"craft": [
		"res://assets/audio/sfx/sfx_craft_wood.wav",
	],
	&"craft_wood": [
		"res://assets/audio/sfx/sfx_craft_wood.wav",
	],
	&"smelt_furnace": [
		"res://assets/audio/sfx/sfx_smelt_furnace.wav",
	],
	&"upgrade_anvil": [
		"res://assets/audio/sfx/sfx_upgrade_anvil.wav",
	],
	&"cook_campfire": [
		"res://assets/audio/sfx/sfx_cook_sizzle.wav",
	],
	&"eat": [
		"res://assets/audio/sfx/sfx_eat_crunch.wav",
	],
	&"anchor": [
		"res://assets/audio/sfx/sfx_anchor_chime.wav",
	],
	&"ui_click": [
		"res://assets/audio/sfx/sfx_ui_click.wav",
	],
	&"error": [
		"res://assets/audio/sfx/sfx_ui_error.wav",
	],
}

const SEASON_BGM_PITCH: Dictionary = {
	0: 1.00, # Spring: bright & breezy
	1: 1.04, # Summer: lively & warm
	2: 0.95, # Autumn: cozy & mellow
	3: 0.91, # Winter: crystalline & calm
}
const NIGHT_BGM_PITCH_MULT: float = 0.92

var current_track_id: StringName = &"day"
var current_bgm_season: int = 0
var music_volume: float = 0.55
var sfx_volume: float = 0.80
var weather_volume: float = 0.70
var reduce_screen_shake: bool = false
var touch_controls_mode: int = 0 # 0 = Auto, 1 = Always On, 2 = Always Off
var touch_use_offset: Vector2 = Vector2(-46.0, -46.0)
var touch_interact_offset: Vector2 = Vector2(-88.0, -44.0)
var keybindings: Dictionary = {}

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _sfx_cache: Dictionary = {}
var _bgm_cache: Dictionary = {}
var _amb_cache: Dictionary = {}
var _bgm_player: AudioStreamPlayer = null
var _amb_player: AudioStreamPlayer = null
var _amb_gain: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_init_default_keybindings()
	load_settings()
	apply_keybindings()
	ensure_gamepad_bindings()

	for i in range(SFX_POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		add_child(p)
		_sfx_players.append(p)

	# Preload SFX streams safely
	for key in SFX_BANK.keys():
		var loaded_list: Array[AudioStream] = []
		for path in SFX_BANK[key]:
			if ResourceLoader.exists(String(path)):
				var s: AudioStream = load(String(path)) as AudioStream
				if s != null:
					loaded_list.append(s)
		_sfx_cache[key] = loaded_list

	# Preload looping BGM track(s)
	for key in BGM_TRACKS.keys():
		var path: String = String(BGM_TRACKS[key])
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			if stream is AudioStreamOggVorbis:
				var ogg: AudioStreamOggVorbis = (stream as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
				ogg.loop = true
				_bgm_cache[key] = ogg
			elif stream is AudioStreamWAV:
				var wav: AudioStreamWAV = (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
				_bgm_cache[key] = wav
			elif stream != null:
				_bgm_cache[key] = stream

	# Preload looping weather ambience tracks
	for key in WEATHER_AMBIENCE.keys():
		var path: String = String(WEATHER_AMBIENCE[key])
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			if stream is AudioStreamWAV:
				var wav: AudioStreamWAV = (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
				_amb_cache[key] = wav
			elif stream != null:
				_amb_cache[key] = stream

	_setup_cozy_bgm()
	_setup_weather_ambience()

	var tm: Node = get_node_or_null("/root/TimeManager")
	if tm != null:
		if tm.has_signal("hour_changed"):
			tm.hour_changed.connect(_on_hour_changed)
		if tm.has_signal("weather_changed"):
			tm.weather_changed.connect(_on_weather_changed)
		if tm.has_signal("season_changed"):
			tm.season_changed.connect(_on_season_changed)
		if tm.get("current_weather") != null:
			_on_weather_changed(int(tm.get("current_weather")))
		if tm.has_method("get_season") and tm.has_method("get_hour"):
			apply_seasonal_bgm_mood(int(tm.call("get_season")), int(tm.call("get_hour")))


func _setup_cozy_bgm() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "CozyBgmPlayer"
	add_child(_bgm_player)
	_bgm_player.finished.connect(_on_bgm_finished)
	_play_track(current_track_id)


func _setup_weather_ambience() -> void:
	_amb_player = AudioStreamPlayer.new()
	_amb_player.name = "WeatherAmbPlayer"
	add_child(_amb_player)
	_amb_player.finished.connect(func() -> void:
		if _amb_player != null and _amb_player.stream != null and _amb_gain > 0.0:
			_amb_player.play()
	)


func _on_weather_changed(weather: int) -> void:
	if _amb_player == null:
		return
	match weather:
		1: # RAIN
			var rain_s: AudioStream = _amb_cache.get(&"rain", null) as AudioStream
			if rain_s != null:
				_amb_gain = 0.42
				_amb_player.pitch_scale = 1.0
				if _amb_player.stream != rain_s or not _amb_player.playing:
					_amb_player.stream = rain_s
					_amb_player.play()
				_apply_volumes()
		2: # WINDY
			var wind_s: AudioStream = _amb_cache.get(&"wind", null) as AudioStream
			if wind_s != null:
				_amb_gain = 0.40
				_amb_player.pitch_scale = 1.05
				if _amb_player.stream != wind_s or not _amb_player.playing:
					_amb_player.stream = wind_s
					_amb_player.play()
				_apply_volumes()
		3: # SNOW
			var snow_s: AudioStream = _amb_cache.get(&"wind", null) as AudioStream
			if snow_s != null:
				_amb_gain = 0.20
				_amb_player.pitch_scale = 0.80
				if _amb_player.stream != snow_s or not _amb_player.playing:
					_amb_player.stream = snow_s
					_amb_player.play()
				_apply_volumes()
		_: # SUNNY
			_amb_gain = 0.0
			_amb_player.stop()


func _play_track(track_id: StringName) -> void:
	if _bgm_player == null:
		return
	var stream: AudioStream = _bgm_cache.get(track_id, null) as AudioStream
	if stream == null:
		return
	_bgm_player.stream = stream
	_apply_volumes()
	_bgm_player.play()


func _on_bgm_finished() -> void:
	if _bgm_player != null and _bgm_player.stream != null:
		_bgm_player.play()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or (what == NOTIFICATION_APPLICATION_FOCUS_IN and (OS.has_feature("ios") or OS.has_feature("android"))):
		if _bgm_player != null and _bgm_player.stream != null and music_volume > 0.0 and not _bgm_player.playing:
			_bgm_player.play()
		if _amb_player != null and _amb_player.stream != null and _amb_gain > 0.0 and weather_volume > 0.0 and not _amb_player.playing:
			_amb_player.play()


static func compute_bgm_pitch(season: int, is_night: bool) -> float:
	var base: float = float(SEASON_BGM_PITCH.get(season, 1.0))
	return base * (NIGHT_BGM_PITCH_MULT if is_night else 1.0)


func apply_seasonal_bgm_mood(season: int = -1, hour: int = -1) -> void:
	var tm: Node = get_node_or_null("/root/TimeManager") if is_inside_tree() else null
	var s: int = season if season >= 0 else (int(tm.call("get_season")) if (tm != null and tm.has_method("get_season")) else current_bgm_season)
	var h: int = hour if hour >= 0 else (int(tm.call("get_hour")) if (tm != null and tm.has_method("get_hour")) else 8)
	current_bgm_season = s
	var is_night: bool = (h >= 19 or h < 6)
	var target_pitch: float = compute_bgm_pitch(s, is_night)
	if _bgm_player != null:
		_bgm_player.pitch_scale = target_pitch


func _on_season_changed(new_season: int) -> void:
	apply_seasonal_bgm_mood(new_season, -1)


func _on_hour_changed(_day: int, hour: int) -> void:
	var target: StringName = &"night" if (hour >= 19 or hour < 6) else &"day"
	if target != current_track_id:
		var prev_path: String = String(BGM_TRACKS.get(current_track_id, ""))
		var next_path: String = String(BGM_TRACKS.get(target, ""))
		current_track_id = target
		if prev_path != next_path:
			_play_track(current_track_id)
		music_changed.emit(current_track_id)
	apply_seasonal_bgm_mood(-1, hour)


func play_sfx(sfx_id: StringName, pitch_jitter: float = 0.05) -> void:
	if sfx_volume <= 0.01 or _sfx_players.is_empty():
		return
	var list: Variant = _sfx_cache.get(sfx_id, null)
	if not (list is Array) or (list as Array).is_empty():
		return
	var arr: Array = list as Array
	var stream: AudioStream = arr[_rng.randi_range(0, arr.size() - 1)] as AudioStream
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = linear_to_db(clampf(sfx_volume, 0.001, 1.0))
	player.pitch_scale = _rng.randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()
	save_settings()
	settings_changed.emit()


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()
	save_settings()
	settings_changed.emit()


func set_weather_volume(val: float) -> void:
	weather_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()
	save_settings()
	settings_changed.emit()


func set_reduce_screen_shake(enabled: bool) -> void:
	reduce_screen_shake = enabled
	save_settings()
	settings_changed.emit()


func is_touch_controls_enabled() -> bool:
	if touch_controls_mode == 1:
		return true
	if touch_controls_mode == 2:
		return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("android") or OS.has_feature("ios")


func set_touch_controls_mode(mode: int) -> void:
	touch_controls_mode = clampi(mode, 0, 2)
	save_settings()
	settings_changed.emit()


func _apply_volumes() -> void:
	if _bgm_player != null:
		_bgm_player.volume_db = -80.0 if music_volume <= 0.01 else linear_to_db(music_volume * 0.52)
	if _amb_player != null:
		if weather_volume <= 0.01 or _amb_gain <= 0.0:
			_amb_player.volume_db = -80.0
		else:
			_amb_player.volume_db = linear_to_db(weather_volume * _amb_gain)


func _init_default_keybindings() -> void:
	for entry in REBINDABLE_ACTIONS:
		var act: StringName = StringName(entry["action"])
		keybindings[act] = int(entry["default_key"])


func get_action_key_code(action: StringName) -> int:
	if keybindings.has(action):
		return int(keybindings[action])
	for entry in REBINDABLE_ACTIONS:
		if StringName(entry["action"]) == action:
			return int(entry["default_key"])
	return KEY_NONE


func get_action_key_label(action: StringName) -> String:
	var code: int = get_action_key_code(action)
	if code == KEY_NONE:
		return "---"
	var text: String = OS.get_keycode_string(code as Key)
	return text if not text.is_empty() else str(code)


func apply_keybindings() -> void:
	for entry in REBINDABLE_ACTIONS:
		var act: StringName = StringName(entry["action"])
		if not InputMap.has_action(act):
			continue
		var primary_code: int = get_action_key_code(act)
		var kept_non_keys: Array[InputEvent] = []
		for ev in InputMap.action_get_events(act):
			if not (ev is InputEventKey):
				kept_non_keys.append(ev)
		InputMap.action_erase_events(act)
		if primary_code != KEY_NONE:
			var primary_ev: InputEventKey = InputEventKey.new()
			primary_ev.physical_keycode = primary_code as Key
			InputMap.action_add_event(act, primary_ev)
		for non_key in kept_non_keys:
			InputMap.action_add_event(act, non_key)


## Registers standard Xbox / PlayStation / Switch Pro / Steam Deck gamepad bindings
## without disturbing any keyboard or mouse mappings.
func ensure_gamepad_bindings() -> void:
	_add_joy_axis_if_missing(&"move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis_if_missing(&"move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis_if_missing(&"move_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis_if_missing(&"move_down", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_button_if_missing(&"move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_button_if_missing(&"move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_button_if_missing(&"move_up", JOY_BUTTON_DPAD_UP)
	_add_joy_button_if_missing(&"move_down", JOY_BUTTON_DPAD_DOWN)
	_add_joy_button_if_missing(&"use_tool", JOY_BUTTON_A)
	_add_joy_button_if_missing(&"interact", JOY_BUTTON_B)
	_add_joy_button_if_missing(&"toggle_map", JOY_BUTTON_X)
	_add_joy_button_if_missing(&"toggle_inventory", JOY_BUTTON_Y)
	_add_joy_button_if_missing(&"pause", JOY_BUTTON_START)
	_add_joy_button_if_missing(&"hotbar_prev", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_button_if_missing(&"hotbar_next", JOY_BUTTON_RIGHT_SHOULDER)


func _add_joy_button_if_missing(action: StringName, btn: JoyButton) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == btn:
			return
	var jb: InputEventJoypadButton = InputEventJoypadButton.new()
	jb.button_index = btn
	jb.device = -1
	InputMap.action_add_event(action, jb)


func _add_joy_axis_if_missing(action: StringName, axis: JoyAxis, axis_val: float) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadMotion:
			var jm: InputEventJoypadMotion = ev as InputEventJoypadMotion
			if jm.axis == axis and signf(jm.axis_value) == signf(axis_val):
				return
	var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
	m.axis = axis
	m.axis_value = axis_val
	m.device = -1
	InputMap.action_add_event(action, m)


func rebind_action_key(action: StringName, physical_keycode: int) -> bool:
	if physical_keycode == KEY_NONE or physical_keycode == KEY_ESCAPE:
		return false
	var valid: bool = false
	for entry in REBINDABLE_ACTIONS:
		if StringName(entry["action"]) == action:
			valid = true
			break
	if not valid:
		return false
	var old_code: int = get_action_key_code(action)
	# Swap if another rebindable action already uses this key so no two actions collide
	for entry in REBINDABLE_ACTIONS:
		var other_act: StringName = StringName(entry["action"])
		if other_act != action and get_action_key_code(other_act) == physical_keycode:
			keybindings[other_act] = old_code
	keybindings[action] = physical_keycode
	apply_keybindings()
	save_settings()
	settings_changed.emit()
	return true


func reset_default_keybindings() -> void:
	_init_default_keybindings()
	apply_keybindings()
	save_settings()
	settings_changed.emit()


func set_touch_button_offsets(use_off: Vector2, interact_off: Vector2) -> void:
	touch_use_offset = use_off
	touch_interact_offset = interact_off
	save_settings()
	settings_changed.emit()


func reset_touch_button_offsets() -> void:
	touch_use_offset = Vector2(-46.0, -46.0)
	touch_interact_offset = Vector2(-88.0, -44.0)
	save_settings()
	settings_changed.emit()


func save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "weather_volume", weather_volume)
	cfg.set_value("accessibility", "reduce_screen_shake", reduce_screen_shake)
	cfg.set_value("accessibility", "touch_controls_mode", touch_controls_mode)
	cfg.set_value("accessibility", "touch_use_offset_x", touch_use_offset.x)
	cfg.set_value("accessibility", "touch_use_offset_y", touch_use_offset.y)
	cfg.set_value("accessibility", "touch_interact_offset_x", touch_interact_offset.x)
	cfg.set_value("accessibility", "touch_interact_offset_y", touch_interact_offset.y)
	for entry in REBINDABLE_ACTIONS:
		var act: StringName = StringName(entry["action"])
		cfg.set_value("keybindings", String(act), get_action_key_code(act))
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", 0.55)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.80)), 0.0, 1.0)
	weather_volume = clampf(float(cfg.get_value("audio", "weather_volume", 0.70)), 0.0, 1.0)
	reduce_screen_shake = bool(cfg.get_value("accessibility", "reduce_screen_shake", false))
	touch_controls_mode = clampi(int(cfg.get_value("accessibility", "touch_controls_mode", 0)), 0, 2)
	touch_use_offset = Vector2(
		float(cfg.get_value("accessibility", "touch_use_offset_x", -46.0)),
		float(cfg.get_value("accessibility", "touch_use_offset_y", -46.0))
	)
	touch_interact_offset = Vector2(
		float(cfg.get_value("accessibility", "touch_interact_offset_x", -88.0)),
		float(cfg.get_value("accessibility", "touch_interact_offset_y", -44.0))
	)
	for entry in REBINDABLE_ACTIONS:
		var act: StringName = StringName(entry["action"])
		var def_key: int = int(entry["default_key"])
		var loaded_key: int = int(cfg.get_value("keybindings", String(act), def_key))
		keybindings[act] = loaded_key if loaded_key != KEY_NONE else def_key
