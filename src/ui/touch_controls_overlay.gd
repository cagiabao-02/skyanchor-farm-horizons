class_name TouchControlsOverlay
extends Control
## Cozy mobile Touch Controls Overlay:
## - Dynamic Floating Joystick on the left half (activates on drag so short taps still interact with the world)
## - Finger-friendly right-side action buttons (Use / Context Interact / Map / Bag)
## - 2-finger Pinch-to-Zoom (0.85x .. 2.0x) persisted across islands

const JOYSTICK_RADIUS: float = 26.0
const KNOB_RADIUS: float = 11.0
const DEADZONE: float = 0.16
const JOY_ACTIVATE_DRAG_PX: float = 6.0
const MIN_CAMERA_ZOOM: float = 0.85
const MAX_CAMERA_ZOOM: float = 2.0

static var active_move_vector: Vector2 = Vector2.ZERO
static var is_touch_aim_mode: bool = false
static var is_joystick_dragging: bool = false
static var is_pinching: bool = false
static var has_context_interact: bool = false
static var camera_zoom_level: float = 1.0

var _joy_center: Vector2 = Vector2.ZERO
var _joy_knob_offset: Vector2 = Vector2.ZERO
var _joy_touch_idx: int = -1
var _joy_active: bool = false
var _joy_mouse_held: bool = false
var _joy_mouse_start: Vector2 = Vector2.ZERO

var _touches: Dictionary = {} # finger_index -> Vector2
var _pinch_prev_dist: float = 0.0
var _pinch_guard_timer: float = 0.0

var _buttons_root: Control = null
var _inter_btn: Button = null
var _inter_sb_normal: StyleBoxFlat = null
var _inter_sb_highlight: StyleBoxFlat = null
var _last_ctx_highlight: bool = false


static func compute_joystick_vector(offset: Vector2, max_radius: float = JOYSTICK_RADIUS, deadzone: float = DEADZONE) -> Vector2:
	if max_radius <= 0.0:
		return Vector2.ZERO
	var clamped: Vector2 = offset.limit_length(max_radius)
	var norm: Vector2 = clamped / max_radius
	if norm.length() < deadzone:
		return Vector2.ZERO
	return norm


static func compute_pinch_zoom(current_zoom: float, prev_dist: float, new_dist: float) -> float:
	if prev_dist <= 8.0 or new_dist <= 0.0:
		return clampf(current_zoom, MIN_CAMERA_ZOOM, MAX_CAMERA_ZOOM)
	var ratio: float = new_dist / prev_dist
	return clampf(current_zoom * ratio, MIN_CAMERA_ZOOM, MAX_CAMERA_ZOOM)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_action_buttons()
	if AudioManager != null and AudioManager.has_signal("settings_changed"):
		AudioManager.settings_changed.connect(_refresh_visibility)
	if GameManager != null and GameManager.has_signal("control_lock_changed"):
		GameManager.control_lock_changed.connect(func(_locked: bool) -> void: _refresh_visibility())
	_refresh_visibility()


func _exit_tree() -> void:
	active_move_vector = Vector2.ZERO
	is_touch_aim_mode = false
	is_joystick_dragging = false
	is_pinching = false
	has_context_interact = false


func _process(delta: float) -> void:
	if _pinch_guard_timer > 0.0:
		_pinch_guard_timer = maxf(0.0, _pinch_guard_timer - delta)
		if _pinch_guard_timer <= 0.0 and _touches.size() < 2:
			is_pinching = false

	# Keep active island Camera2D synced with persisted mobile pinch-zoom level
	if visible and not is_equal_approx(camera_zoom_level, 1.0):
		_apply_camera_zoom()

	# Highlight the Interact button when standing near an interactable (Bed, Workbench, Balloon Dock, etc.)
	if _inter_btn != null and _last_ctx_highlight != has_context_interact:
		_last_ctx_highlight = has_context_interact
		_inter_btn.add_theme_stylebox_override("normal", _inter_sb_highlight if has_context_interact else _inter_sb_normal)


func _refresh_visibility() -> void:
	var enabled: bool = AudioManager != null and AudioManager.is_touch_controls_enabled()
	var locked: bool = GameManager != null and GameManager.is_control_locked()
	visible = enabled and not locked
	if not visible:
		_release_joystick()
		_touches.clear()
		_pinch_prev_dist = 0.0
		is_pinching = false
	else:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_apply_camera_zoom()
	queue_redraw()


func _apply_camera_zoom() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var cam: Camera2D = vp.get_camera_2d()
	if cam != null:
		cam.zoom = Vector2(camera_zoom_level, camera_zoom_level)


func _build_action_buttons() -> void:
	_buttons_root = Control.new()
	_buttons_root.name = "ActionButtons"
	_buttons_root.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_buttons_root.offset_left = -124.0
	_buttons_root.offset_top = -84.0
	_buttons_root.offset_right = -6.0
	_buttons_root.offset_bottom = -6.0
	_buttons_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buttons_root)

	# Primary Tool / Sword button (bottom-right, large thumb target)
	var use_btn: Button = _make_touch_btn("Dùng", Vector2(66, 34), Vector2(50, 42), Color(0.84, 0.54, 0.32, 0.90), 10)
	use_btn.button_down.connect(func() -> void:
		is_touch_aim_mode = true
		_emit_action_event(&"use_tool", true)
	)
	use_btn.button_up.connect(func() -> void:
		_emit_action_event(&"use_tool", false)
	)
	_buttons_root.add_child(use_btn)

	# Secondary Context Interact / Eat button (left of Use)
	_inter_btn = _make_touch_btn("Tương tác", Vector2(2, 40), Vector2(58, 36), Color(0.42, 0.70, 0.44, 0.90), 9)
	_inter_sb_normal = _inter_btn.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	_inter_sb_highlight = _inter_sb_normal.duplicate() as StyleBoxFlat
	_inter_sb_highlight.bg_color = Color(0.32, 0.78, 0.46, 0.98)
	_inter_sb_highlight.border_color = Color(1.0, 0.94, 0.62, 1.0)
	_inter_sb_highlight.set_border_width_all(2)
	_inter_btn.button_down.connect(func() -> void:
		is_touch_aim_mode = true
		_emit_action_event(&"interact", true)
	)
	_inter_btn.button_up.connect(func() -> void:
		_emit_action_event(&"interact", false)
	)
	_buttons_root.add_child(_inter_btn)

	# Quick Map & Bag buttons neatly above primary buttons
	var map_btn: Button = _make_touch_btn("Bản đồ", Vector2(10, 4), Vector2(50, 24), Color(0.46, 0.62, 0.82, 0.88), 9)
	map_btn.pressed.connect(func() -> void:
		_emit_action_event(&"toggle_map", true)
		_emit_action_event(&"toggle_map", false)
	)
	_buttons_root.add_child(map_btn)

	var bag_btn: Button = _make_touch_btn("Túi", Vector2(66, 4), Vector2(50, 24), Color(0.76, 0.60, 0.44, 0.88), 9)
	bag_btn.pressed.connect(func() -> void:
		_emit_action_event(&"toggle_inventory", true)
		_emit_action_event(&"toggle_inventory", false)
	)
	_buttons_root.add_child(bag_btn)


func _make_touch_btn(label_text: String, pos: Vector2, sz: Vector2, bg_col: Color, font_sz: int = 9) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.position = pos
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88, 1.0))
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(0.36, 0.22, 0.17, 0.92)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	btn.add_theme_stylebox_override("normal", sb)
	var sb_p: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = bg_col.darkened(0.18)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("hover", sb)
	return btn


func _emit_action_event(action: StringName, pressed: bool) -> void:
	var ev: InputEventAction = InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _is_in_joystick_zone(local_pos: Vector2) -> bool:
	var s: Vector2 = size
	if s.x <= 0.0 or s.y <= 0.0:
		s = get_viewport_rect().size
	# Left 45% of screen, excluding TopLeftBar, bottom-left HpPanel, and center Hotbar
	if local_pos.x > s.x * 0.45:
		return false
	if local_pos.y < 36.0:
		return false
	if local_pos.x < 40.0 and local_pos.y > s.y - 92.0:
		return false
	if local_pos.y > s.y - 46.0 and local_pos.x > s.x * 0.24:
		return false
	return true


func _is_over_action_buttons(local_pos: Vector2) -> bool:
	if _buttons_root == null:
		return false
	return _buttons_root.get_rect().has_point(local_pos)


func _release_joystick() -> void:
	_joy_touch_idx = -1
	_joy_active = false
	_joy_mouse_held = false
	_joy_knob_offset = Vector2.ZERO
	active_move_vector = Vector2.ZERO
	is_joystick_dragging = false
	queue_redraw()


func _update_joystick_pos(local_pos: Vector2) -> void:
	var raw: Vector2 = local_pos - _joy_center
	_joy_knob_offset = raw.limit_length(JOYSTICK_RADIUS)
	active_move_vector = compute_joystick_vector(raw)
	is_touch_aim_mode = true
	is_joystick_dragging = true
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var local_pos: Vector2 = make_input_local(st).position
		if st.pressed:
			if not _is_over_action_buttons(local_pos):
				_touches[st.index] = local_pos
			# Enter 2-finger Pinch-to-Zoom immediately when 2+ fingers are down
			if _touches.size() >= 2:
				_release_joystick()
				is_pinching = true
				var keys: Array = _touches.keys()
				var p0: Vector2 = _touches[keys[0]]
				var p1: Vector2 = _touches[keys[1]]
				_pinch_prev_dist = p0.distance_to(p1)
				get_viewport().set_input_as_handled()
				return
			# Otherwise arm floating joystick if touch starts in the left movement zone
			if _joy_touch_idx == -1 and _is_in_joystick_zone(local_pos):
				_joy_touch_idx = st.index
				_joy_center = local_pos
				_joy_active = false
				_joy_knob_offset = Vector2.ZERO
		else:
			_touches.erase(st.index)
			if _touches.size() < 2 and is_pinching:
				_pinch_prev_dist = 0.0
				_pinch_guard_timer = 0.16
				get_viewport().set_input_as_handled()
			if st.index == _joy_touch_idx:
				var was_active: bool = _joy_active
				_release_joystick()
				if was_active:
					get_viewport().set_input_as_handled()

	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		var local_pos: Vector2 = make_input_local(sd).position
		if _touches.has(sd.index):
			_touches[sd.index] = local_pos
		# 2-finger Pinch-to-Zoom update
		if _touches.size() >= 2:
			is_pinching = true
			var keys: Array = _touches.keys()
			var p0: Vector2 = _touches[keys[0]]
			var p1: Vector2 = _touches[keys[1]]
			var new_dist: float = p0.distance_to(p1)
			if _pinch_prev_dist > 8.0:
				camera_zoom_level = compute_pinch_zoom(camera_zoom_level, _pinch_prev_dist, new_dist)
				_apply_camera_zoom()
			_pinch_prev_dist = new_dist
			get_viewport().set_input_as_handled()
			return
		# Single-finger dynamic floating joystick drag
		if sd.index == _joy_touch_idx:
			if not _joy_active and local_pos.distance_to(_joy_center) >= JOY_ACTIVATE_DRAG_PX:
				_joy_active = true
			if _joy_active:
				_update_joystick_pos(local_pos)
				get_viewport().set_input_as_handled()

	# PC mouse fallback only when Touch Controls are explicitly forced ON in Settings (mode == 1)
	elif AudioManager != null and AudioManager.touch_controls_mode == 1:
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			var local_pos: Vector2 = make_input_local(mb).position
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed and _is_in_joystick_zone(local_pos) and not _is_over_action_buttons(local_pos):
					_joy_mouse_held = true
					_joy_mouse_start = local_pos
					_joy_center = local_pos
					_joy_active = false
				elif not mb.pressed and _joy_mouse_held:
					var was_active: bool = _joy_active
					_release_joystick()
					if was_active:
						get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion and _joy_mouse_held:
			var local_pos: Vector2 = make_input_local(event as InputEventMouseMotion).position
			if not _joy_active and local_pos.distance_to(_joy_mouse_start) >= JOY_ACTIVATE_DRAG_PX:
				_joy_active = true
			if _joy_active:
				_update_joystick_pos(local_pos)
				get_viewport().set_input_as_handled()


func _draw() -> void:
	if not visible or not _joy_active:
		return
	# Floating Sprout Lands wooden ring drawn right where the player's thumb started
	draw_circle(_joy_center, JOYSTICK_RADIUS, Color(0.56, 0.38, 0.36, 0.34))
	draw_arc(_joy_center, JOYSTICK_RADIUS, 0.0, TAU, 28, Color(0.95, 0.90, 0.76, 0.75), 1.6)
	var knob_pos: Vector2 = _joy_center + _joy_knob_offset
	draw_circle(knob_pos, KNOB_RADIUS, Color(0.86, 0.72, 0.54, 0.86))
	draw_arc(knob_pos, KNOB_RADIUS, 0.0, TAU, 20, Color(0.56, 0.38, 0.36, 0.92), 1.6)
