class_name SkyheartTransitionOverlay
extends Control
## Full-screen visual sequence for raising / lowering the entire Home Island between Cloud Layers.
## Renders rushing vertical cloud puffs, vertical wind streaks, gentle camera momentum + rumble,
## and a live wooden altimeter readout (e.g. 2.500m -> 4.500m) right over the live island!

signal midpoint_reached()
signal sequence_finished()

const PANEL_TEX: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const DURATION_SEC: float = 2.35
const CLOUD_COUNT: int = 24
const STREAK_COUNT: int = 22

var _active: bool = false
var _elapsed: float = 0.0
var _midpoint_emitted: bool = false
var _direction: float = 1.0 # +1.0 = Ascending (clouds rush DOWN), -1.0 = Descending (clouds rush UP)
var _from_meters: int = 2500
var _to_meters: int = 4500
var _dest_name: String = ""
var _clouds: Array[Dictionary] = []
var _streaks: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _meter_panel: PanelContainer = null
var _meter_title: Label = null
var _meter_val: Label = null


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()
	_build_altimeter_badge()


func _build_altimeter_badge() -> void:
	_meter_panel = PanelContainer.new()
	_meter_panel.name = "AltimeterBadge"
	_meter_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_meter_panel.offset_left = -104.0
	_meter_panel.offset_top = 18.0
	_meter_panel.offset_right = 104.0
	_meter_panel.offset_bottom = 58.0
	_meter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = PANEL_TEX
	sb.texture_margin_left = 4.0
	sb.texture_margin_top = 4.0
	sb.texture_margin_right = 4.0
	sb.texture_margin_bottom = 5.0
	sb.content_margin_left = 8.0
	sb.content_margin_top = 4.0
	sb.content_margin_right = 8.0
	sb.content_margin_bottom = 4.0
	sb.modulate_color = Color(1.0, 0.98, 0.92, 0.96)
	_meter_panel.add_theme_stylebox_override("panel", sb)

	var v: VBoxContainer = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	_meter_panel.add_child(v)

	_meter_title = Label.new()
	_meter_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meter_title.add_theme_font_size_override("font_size", 9)
	_meter_title.add_theme_color_override("font_color", Color(0.42, 0.28, 0.20, 1.0))
	v.add_child(_meter_title)

	_meter_val = Label.new()
	_meter_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meter_val.add_theme_font_size_override("font_size", 13)
	_meter_val.add_theme_color_override("font_color", Color(0.22, 0.38, 0.56, 1.0))
	v.add_child(_meter_val)

	add_child(_meter_panel)


func play_altitude_shift(from_meters: int, to_meters: int, dest_name: String) -> void:
	_from_meters = from_meters
	_to_meters = to_meters
	_dest_name = dest_name
	_direction = 1.0 if to_meters >= from_meters else -1.0
	_elapsed = 0.0
	_midpoint_emitted = false
	_active = true
	visible = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(480.0, 270.0)

	_clouds.clear()
	for _i in range(CLOUD_COUNT):
		_clouds.append({
			"x": _rng.randf_range(-20.0, vp_sz.x + 20.0),
			"y": _rng.randf_range(-40.0, vp_sz.y + 40.0),
			"w": _rng.randf_range(38.0, 96.0),
			"h": _rng.randf_range(12.0, 26.0),
			"speed": _rng.randf_range(150.0, 320.0),
			"alpha": _rng.randf_range(0.28, 0.58),
		})

	_streaks.clear()
	for _i in range(STREAK_COUNT):
		_streaks.append({
			"x": _rng.randf_range(8.0, vp_sz.x - 8.0),
			"y": _rng.randf_range(-30.0, vp_sz.y + 30.0),
			"len": _rng.randf_range(16.0, 36.0),
			"speed": _rng.randf_range(280.0, 460.0),
			"alpha": _rng.randf_range(0.26, 0.56),
		})

	var arrow: String = "▲ Đang nâng Đảo Nhà" if _direction > 0.0 else "▼ Đang hạ Đảo Nhà"
	_meter_title.text = "%s → %s" % [arrow, _dest_name]
	_meter_val.text = "%dm" % _from_meters
	if AudioManager != null:
		AudioManager.play_sfx(&"anchor")
	queue_redraw()


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	var t: float = clampf(_elapsed / DURATION_SEC, 0.0, 1.0)
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(480.0, 270.0)

	# Smooth speed envelope: ramp up -> strong cloud rush -> gentle settle
	var surge: float = sin(t * PI)
	var speed_mult: float = 0.25 + surge * 1.35

	# Clouds & vertical wind streaks rush OPPOSITE to island movement
	for c in _clouds:
		var ny: float = float(c["y"]) + _direction * float(c["speed"]) * speed_mult * delta
		if _direction > 0.0 and ny > vp_sz.y + 42.0:
			ny = -42.0
			c["x"] = _rng.randf_range(-20.0, vp_sz.x + 20.0)
		elif _direction < 0.0 and ny < -42.0:
			ny = vp_sz.y + 42.0
			c["x"] = _rng.randf_range(-20.0, vp_sz.x + 20.0)
		c["y"] = ny

	for s in _streaks:
		var sy: float = float(s["y"]) + _direction * float(s["speed"]) * speed_mult * delta
		if _direction > 0.0 and sy > vp_sz.y + 40.0:
			sy = -40.0
			s["x"] = _rng.randf_range(8.0, vp_sz.x - 8.0)
		elif _direction < 0.0 and sy < -40.0:
			sy = vp_sz.y + 40.0
			s["x"] = _rng.randf_range(8.0, vp_sz.x - 8.0)
		s["y"] = sy

	# Physical island momentum feel on active Camera2D (dip -> lift/lower -> settle + subtle rumble)
	var cam: Camera2D = get_viewport().get_camera_2d() if get_viewport() != null else null
	if cam != null:
		var reduce_shake: bool = AudioManager != null and AudioManager.reduce_screen_shake
		var momentum_y: float = 0.0
		if t < 0.16:
			# Brief dip taking momentum
			momentum_y = _direction * sin((t / 0.16) * PI) * 3.5
		else:
			# Smooth lift/descent sway
			momentum_y = -_direction * sin(((t - 0.16) / 0.84) * PI) * 8.0
		var rumble_x: float = 0.0
		var rumble_y: float = 0.0
		if not reduce_shake:
			var r_amp: float = surge * 1.4
			rumble_x = sin(_elapsed * 46.0) * r_amp
			rumble_y = cos(_elapsed * 54.0) * r_amp * 0.7
		cam.offset = Vector2(rumble_x, momentum_y + rumble_y)

	# Smoothly interpolate altimeter readout
	var smooth_t: float = t * t * (3.0 - 2.0 * t)
	var cur_m: int = int(round(lerpf(float(_from_meters), float(_to_meters), smooth_t)))
	_meter_val.text = "%dm" % cur_m

	if not _midpoint_emitted and t >= 0.48:
		_midpoint_emitted = true
		midpoint_reached.emit()

	queue_redraw()

	if t >= 1.0:
		_active = false
		visible = false
		if cam != null:
			cam.offset = Vector2.ZERO
		if AudioManager != null:
			AudioManager.play_sfx(&"pickup")
		sequence_finished.emit()


func _draw() -> void:
	if not _active:
		return
	var t: float = clampf(_elapsed / DURATION_SEC, 0.0, 1.0)
	var fade: float = sin(t * PI)
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(480.0, 270.0)

	# Soft atmospheric cloud-veil tint during transition
	draw_rect(Rect2(Vector2.ZERO, vp_sz), Color(0.84, 0.93, 0.98, fade * 0.24), true)

	# Layered pixel clouds rushing past vertically
	for c in _clouds:
		var cx: float = float(c["x"])
		var cy: float = float(c["y"])
		var cw: float = float(c["w"])
		var ch: float = float(c["h"])
		var a: float = float(c["alpha"]) * fade
		draw_rect(Rect2(cx - cw * 0.5, cy, cw, ch * 0.55), Color(0.92, 0.96, 1.0, a), true)
		draw_rect(Rect2(cx - cw * 0.34, cy - ch * 0.35, cw * 0.68, ch * 0.55), Color(1.0, 1.0, 1.0, a * 1.1), true)

	# Crisp vertical wind streaks conveying ascent/descent speed
	for s in _streaks:
		var sx: float = float(s["x"])
		var sy: float = float(s["y"])
		var sl: float = float(s["len"])
		var sa: float = float(s["alpha"]) * fade
		draw_line(Vector2(sx, sy), Vector2(sx, sy + sl), Color(1.0, 1.0, 1.0, sa), 1.2)
