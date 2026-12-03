class_name WateringHelperNPC
extends InteractableProp
## Hired Watering Helper NPC ("Tí Mây") on Home Island.
## Unlocks from Summer Day 1 (Day 8) when Balloon Tier >= 2.
## When hired:
## - On Sunny/Windy/Snow days: finds an unwatered tilled plot every 10-20 in-game minutes,
##   walks to it, and waters it automatically.
## - On Rainy days: still paid daily wage, stands smugly under an umbrella giggling ("hihi~")!

signal plot_watered(cell: Vector2i)

const TEX_HELPER: Texture2D = preload("res://assets/sprites/npc/watering_helper.png")
const TEX_SPEECH_BUBBLE: Texture2D = preload("res://assets/ui/panels/speech_bubble.png")
const HOME_POST: Vector2 = Vector2(376.0, 120.0) # Exact center of tile (23, 7), 1 tile left of Pip (25, 7)
const WALK_SPEED: float = 44.0
const MIN_WATER_INTERVAL_MIN: float = 10.0
const MAX_WATER_INTERVAL_MIN: float = 20.0
const REST_EVERY_PLOTS: int = 5
const REST_CHANCE: float = 0.30
const REST_DURATION_MIN: float = 30.0

var _farm_controller: FarmLayerController = null
var _sprite: Sprite2D = null
var _body_col: CollisionShape2D = null
var _emote_bubble: PanelContainer = null
var _emote_label: Label = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _anim_time: float = 0.0
var _minutes_until_water: float = 12.0
var _state: String = "idle" # "idle", "walking", "watering", "resting", "returning"
var _target_cell: Vector2i = Vector2i(-1, -1)
var _target_world: Vector2 = HOME_POST
var _water_timer: float = 0.0
var _plots_watered_since_rest: int = 0
var _rest_minutes_left: float = 0.0
var _rest_text: String = "Mệt quá ~"
var _chatter_cooldown: float = 6.0
var _chatter_show_timer: float = 0.0
var _chatter_text: String = ""


func setup_helper(farm_ctrl: FarmLayerController) -> void:
	_rng.randomize()
	_farm_controller = farm_ctrl
	name = "WateringHelperNPC"
	prop_id = &"watering_helper"
	footprint_size = Vector2i(1, 1)
	position = HOME_POST
	_minutes_until_water = _rng.randf_range(MIN_WATER_INTERVAL_MIN, MAX_WATER_INTERVAL_MIN)

	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture = TEX_HELPER
		_sprite.hframes = 4
		_sprite.vframes = 2
		_sprite.position = Vector2(0.0, -8.0)
		add_child(_sprite)

	if _body_col == null:
		var body: StaticBody2D = StaticBody2D.new()
		body.name = "HelperBody"
		_body_col = CollisionShape2D.new()
		_body_col.name = "HelperCollision"
		var shp: RectangleShape2D = RectangleShape2D.new()
		shp.size = Vector2(12.0, 8.0)
		_body_col.shape = shp
		_body_col.position = Vector2(0.0, 2.0)
		body.add_child(_body_col)
		add_child(body)

	if _emote_bubble == null:
		_emote_bubble = PanelContainer.new()
		_emote_bubble.name = "SpeechBubble"
		_emote_bubble.z_index = 20
		_emote_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb: StyleBoxTexture = StyleBoxTexture.new()
		sb.texture = TEX_SPEECH_BUBBLE
		sb.texture_margin_left = 10.0
		sb.texture_margin_top = 8.0
		sb.texture_margin_right = 6.0
		sb.texture_margin_bottom = 8.0
		sb.content_margin_left = 8.0
		sb.content_margin_top = 3.0
		sb.content_margin_right = 5.0
		sb.content_margin_bottom = 4.0
		_emote_bubble.add_theme_stylebox_override("panel", sb)
		_emote_bubble.position = Vector2(8.0, -22.0)
		_emote_bubble.visible = false

		_emote_label = Label.new()
		_emote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_emote_label.add_theme_font_size_override("font_size", 8)
		_emote_label.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
		_emote_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_emote_bubble.add_child(_emote_label)
		add_child(_emote_bubble)

	refresh_presence()


func refresh_presence() -> void:
	var unlocked: bool = IslandManager.is_watering_helper_unlocked(TimeManager.day)
	visible = unlocked
	if _body_col != null:
		_body_col.set_deferred("disabled", not unlocked)
	if unlocked:
		if not is_in_group("interactable"):
			add_to_group("interactable")
	else:
		if is_in_group("interactable"):
			remove_from_group("interactable")

	var hired: bool = IslandManager.is_watering_helper_hired()
	var wage: int = IslandManager.get_watering_helper_daily_wage(TimeManager.current_weather)
	var is_rain: bool = TimeManager.current_weather == TimeManager.WeatherType.RAIN
	var is_snow: bool = TimeManager.current_weather == TimeManager.WeatherType.SNOW
	if not hired:
		# If dismissed mid-watering, mid-walk, or resting, cancel work immediately and return to HOME_POST
		_target_cell = Vector2i(-1, -1)
		_water_timer = 0.0
		_rest_minutes_left = 0.0
		if position.distance_to(HOME_POST) > 3.0:
			_state = "returning"
		else:
			_state = "idle"
		var snow_tag: String = " • Tuyết" if is_snow else ""
		prompt_text = "[Chuột phải] Thuê Tí Mây tưới cây (%d Xu/ngày%s)" % [wage, snow_tag]
	elif is_rain:
		prompt_text = "[Chuột phải] Tí Mây (Đang che ô cười thầm • %d Xu/ngày)" % wage
	else:
		prompt_text = "[Chuột phải] Tí Mây (Đang tưới vườn • %d Xu/ngày)" % wage


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta
	var hired: bool = IslandManager.is_watering_helper_hired()
	var is_rain: bool = TimeManager.current_weather == TimeManager.WeatherType.RAIN

	# Rainy day while hired: stand still under umbrella & giggle smugly!
	if hired and is_rain:
		_state = "idle"
		if _sprite != null:
			_sprite.flip_h = false
			_sprite.frame = 4 + (int(_anim_time * 3.2) % 2)
		var show_giggle: bool = fmod(_anim_time, 4.2) < 2.4
		if show_giggle:
			var rain_txt: String = "hihi~" if int(_anim_time * 1.5) % 2 == 0 else "☔ Mưa vẫn có lương~"
			_show_bubble(rain_txt, -24.0 + sin(_anim_time * 4.5) * 1.0)
		else:
			_hide_bubble()
		return

	if not hired:
		if position.distance_to(HOME_POST) > 3.0:
			if not GameManager.is_control_locked():
				_step_toward(HOME_POST, delta)
			_hide_bubble()
		else:
			_state = "idle"
			if _sprite != null:
				_sprite.flip_h = false
				_apply_idle_frame()
			_update_ambient_chatter(delta, false)
		return

	if GameManager.is_control_locked():
		return

	match _state:
		"idle":
			if _sprite != null:
				_apply_idle_frame()
			_update_ambient_chatter(delta, true)
			var mins_per_sec: float = float(TimeManager.minutes_per_tick) / maxf(0.05, TimeManager.seconds_per_tick)
			var mins_elapsed: float = delta * mins_per_sec
			_minutes_until_water -= mins_elapsed
			if _minutes_until_water <= 0.0:
				var next_cell: Vector2i = _find_nearest_unwatered_cell()
				if next_cell != Vector2i(-1, -1):
					_target_cell = next_cell
					_target_world = GridConstants.cell_to_world_center(next_cell) + Vector2(-12.0, 2.0)
					_state = "walking"
				else:
					if position.distance_to(HOME_POST) > 4.0:
						_state = "returning"
					_minutes_until_water = _rng.randf_range(MIN_WATER_INTERVAL_MIN, MAX_WATER_INTERVAL_MIN)
		"walking":
			_update_ambient_chatter(delta, true)
			if _step_toward(_target_world, delta):
				_state = "watering"
				_water_timer = 0.60
				if _sprite != null:
					_sprite.flip_h = GridConstants.cell_to_world_center(_target_cell).x < position.x
					_sprite.frame = 3
				_show_bubble("💧 Tưới nào~", -22.0)
		"watering":
			_water_timer -= delta
			if _sprite != null:
				_sprite.frame = 3
			_show_bubble("💧 Tưới nào~", -22.0 + sin(_anim_time * 6.0) * 1.0)
			if _water_timer <= 0.0:
				_hide_bubble()
				_perform_water_on_target()
				_minutes_until_water = _rng.randf_range(MIN_WATER_INTERVAL_MIN, MAX_WATER_INTERVAL_MIN)
				_plots_watered_since_rest += 1
				if _plots_watered_since_rest >= REST_EVERY_PLOTS:
					_plots_watered_since_rest = 0
					if _rng.randf() < REST_CHANCE:
						_rest_minutes_left = REST_DURATION_MIN
						var rest_lines: Array[String] = [
							"Mệt quá ~",
							"Nghỉ tí đã nào...",
							"Đau lưng ghê~",
							"Thở xíu rồi tưới tiếp!",
						]
						_rest_text = rest_lines[_rng.randi_range(0, rest_lines.size() - 1)]
						_state = "resting"
						return
				if _find_nearest_unwatered_cell() == Vector2i(-1, -1) and position.distance_to(HOME_POST) > 4.0:
					_state = "returning"
				else:
					_state = "idle"
		"resting":
			if _sprite != null:
				_apply_idle_frame()
			_show_bubble(_rest_text, -22.0 + sin(_anim_time * 2.5) * 1.0)
			var r_mins_per_sec: float = float(TimeManager.minutes_per_tick) / maxf(0.05, TimeManager.seconds_per_tick)
			_rest_minutes_left -= delta * r_mins_per_sec
			if _rest_minutes_left <= 0.0:
				_hide_bubble()
				if _find_nearest_unwatered_cell() == Vector2i(-1, -1) and position.distance_to(HOME_POST) > 4.0:
					_state = "returning"
				else:
					_state = "idle"
		"returning":
			_update_ambient_chatter(delta, true)
			if _step_toward(HOME_POST, delta):
				_state = "idle"
				if _sprite != null:
					_sprite.flip_h = false
					_sprite.frame = 0


func _apply_idle_frame() -> void:
	if _sprite == null:
		return
	const IDLE_SEQ: Array[int] = [0, 0, 6, 6, 0, 7, 6, 0]
	_sprite.frame = IDLE_SEQ[int(_anim_time * 2.4) % IDLE_SEQ.size()]


func _step_toward(dest: Vector2, delta: float) -> bool:
	var to_dest: Vector2 = dest - position
	if to_dest.length() <= 3.0:
		position = dest
		return true
	var step_dir: Vector2 = to_dest.normalized()
	position += step_dir * WALK_SPEED * delta
	if _sprite != null:
		if absf(step_dir.x) > 0.1:
			_sprite.flip_h = step_dir.x < 0.0
		_sprite.frame = 1 + (int(_anim_time * 6.0) % 2)
	return false


func _show_bubble(msg: String, pos_y: float) -> void:
	if _emote_bubble == null or _emote_label == null:
		return
	if _emote_label.text != msg:
		_emote_label.text = msg
		_emote_bubble.reset_size()
	_emote_bubble.position = Vector2(8.0, pos_y)
	_emote_bubble.visible = true


func _hide_bubble() -> void:
	if _emote_bubble != null:
		_emote_bubble.visible = false


func _update_ambient_chatter(delta: float, hired: bool) -> void:
	if _emote_bubble == null:
		return
	if _chatter_show_timer > 0.0:
		_chatter_show_timer -= delta
		_show_bubble(_chatter_text, -22.0 + sin(_anim_time * 3.5) * 1.0)
		if _chatter_show_timer <= 0.0:
			_hide_bubble()
		return
	_hide_bubble()
	_chatter_cooldown -= delta
	if _chatter_cooldown <= 0.0:
		_chatter_text = _pick_chatter_line(hired)
		_chatter_show_timer = 2.8
		_chatter_cooldown = _rng.randf_range(8.0, 15.0)


func _pick_chatter_line(hired: bool) -> String:
	if not hired:
		var idle_lines: Array[String] = [
			"Cần người tưới không?",
			"Thuê mình đi mà~",
			"Gió trên mây mát ghê!",
		]
		return idle_lines[_rng.randi_range(0, idle_lines.size() - 1)]
	match TimeManager.current_weather:
		TimeManager.WeatherType.SNOW:
			var snow_lines: Array[String] = [
				"Lạnh run cả tay...",
				"350 Xu xứng đáng nha!",
				"Tuyết rơi đẹp quá~",
			]
			return snow_lines[_rng.randi_range(0, snow_lines.size() - 1)]
		TimeManager.WeatherType.WINDY:
			var wind_lines: Array[String] = [
				"Gió mát quá đi~",
				"Giữ mũ kẻo bay!",
				"Tưới lẹ kẻo đất khô!",
			]
			return wind_lines[_rng.randi_range(0, wind_lines.size() - 1)]
		_:
			var sunny_lines: Array[String] = [
				"Tưới đều tay nào~",
				"Cây mau lớn nhé!",
				"Nắng đẹp quá đi ♪",
				"Vườn xanh mướt luôn!",
			]
			return sunny_lines[_rng.randi_range(0, sunny_lines.size() - 1)]


func _find_nearest_unwatered_cell() -> Vector2i:
	if _farm_controller == null:
		return Vector2i(-1, -1)
	var best_cell: Vector2i = Vector2i(-1, -1)
	var best_dist_sq: float = INF
	for cell_v in _farm_controller.plots.keys():
		var cell: Vector2i = cell_v as Vector2i
		var plot: FarmPlotData = _farm_controller.plots[cell] as FarmPlotData
		if plot == null or not plot.tilled or plot.watered:
			continue
		var d_sq: float = position.distance_squared_to(GridConstants.cell_to_world_center(cell))
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best_cell = cell
	return best_cell


func _perform_water_on_target() -> void:
	if _farm_controller == null or _target_cell == Vector2i(-1, -1):
		return
	var res: Dictionary = _farm_controller.try_water(_target_cell)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx(&"water")
		var fx: ToolFeedbackEffect = ToolFeedbackEffect.new()
		fx.accent_color = Color(0.45, 0.78, 0.96)
		fx.global_position = GridConstants.cell_to_world_center(_target_cell)
		if get_parent() != null:
			get_parent().add_child(fx)
		plot_watered.emit(_target_cell)
	_target_cell = Vector2i(-1, -1)
