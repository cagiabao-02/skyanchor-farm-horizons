class_name TouchControlsOverlay
extends Control
## Cozy mobile Touch Controls Overlay (Virtual Joystick + Tool / Interact / Map / Menu buttons).
## Auto-enables on touchscreen / Android / iOS devices, or when forced on in Settings for PC testing.

const JOYSTICK_RADIUS: float = 24.0
const KNOB_RADIUS: float = 10.0
const DEADZONE: float = 0.18

static var active_move_vector: Vector2 = Vector2.ZERO
static var is_touch_aim_mode: bool = false

var _joy_center: Vector2 = Vector2(72.0, 224.0)
var _joy_knob_offset: Vector2 = Vector2.ZERO
var _joy_touch_idx: int = -1
var _joy_mouse_held: bool = false
var _buttons_root: Control = null


static func compute_joystick_vector(offset: Vector2, max_radius: float = JOYSTICK_RADIUS, deadzone: float = DEADZONE) -> Vector2:
	if max_radius <= 0.0:
		return Vector2.ZERO
	var clamped: Vector2 = offset.limit_length(max_radius)
	var norm: Vector2 = clamped / max_radius
	if norm.length() < deadzone:
		return Vector2.ZERO
	return norm


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_action_buttons()
	if AudioManager != null and AudioManager.has_signal("settings_changed"):
		AudioManager.settings_changed.connect(_refresh_visibility)
	if GameManager != null and GameManager.has_signal("control_lock_changed"):
		GameManager.control_lock_changed.connect(func(_locked: bool) -> void: _refresh_visibility())
	_refresh_visibility()


func _exit_tree() -> void:
	active_move_vector = Vector2.ZERO
	is_touch_aim_mode = false


func _refresh_visibility() -> void:
	var enabled: bool = AudioManager != null and AudioManager.is_touch_controls_enabled()
	var locked: bool = GameManager != null and GameManager.is_control_locked()
	visible = enabled and not locked
	if not visible:
		_release_joystick()
	queue_redraw()


func _build_action_buttons() -> void:
	_buttons_root = Control.new()
	_buttons_root.name = "ActionButtons"
	_buttons_root.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_buttons_root.offset_left = -114.0
	_buttons_root.offset_top = -92.0
	_buttons_root.offset_right = -6.0
	_buttons_root.offset_bottom = -6.0
	_buttons_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buttons_root)

	# Primary Tool / Sword button (bottom-right)
	var use_btn: Button = _make_touch_btn("Dùng", Vector2(58, 46), Vector2(46, 36), Color(0.84, 0.56, 0.34, 0.88))
	use_btn.button_down.connect(func() -> void:
		is_touch_aim_mode = true
		_emit_action_event(&"use_tool", true)
	)
	use_btn.button_up.connect(func() -> void:
		_emit_action_event(&"use_tool", false)
	)
	_buttons_root.add_child(use_btn)

	# Secondary Interact / Eat button (left of Use)
	var inter_btn: Button = _make_touch_btn("Tương tác", Vector2(4, 52), Vector2(50, 30), Color(0.46, 0.72, 0.44, 0.88))
	inter_btn.button_down.connect(func() -> void:
		is_touch_aim_mode = true
		_emit_action_event(&"interact", true)
	)
	inter_btn.button_up.connect(func() -> void:
		_emit_action_event(&"interact", false)
	)
	_buttons_root.add_child(inter_btn)

	# Compact Map & Menu buttons above primary buttons
	var map_btn: Button = _make_touch_btn("Bản đồ", Vector2(18, 16), Vector2(40, 22), Color(0.52, 0.64, 0.82, 0.84))
	map_btn.pressed.connect(func() -> void:
		_emit_action_event(&"toggle_map", true)
		_emit_action_event(&"toggle_map", false)
	)
	_buttons_root.add_child(map_btn)

	var bag_btn: Button = _make_touch_btn("Túi", Vector2(64, 16), Vector2(40, 22), Color(0.76, 0.62, 0.46, 0.84))
	bag_btn.pressed.connect(func() -> void:
		_emit_action_event(&"toggle_inventory", true)
		_emit_action_event(&"toggle_inventory", false)
	)
	_buttons_root.add_child(bag_btn)


func _make_touch_btn(label_text: String, pos: Vector2, sz: Vector2, bg_col: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.position = pos
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 8)
	btn.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88, 1.0))
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(0.36, 0.22, 0.17, 0.90)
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


func _release_joystick() -> void:
	_joy_touch_idx = -1
	_joy_mouse_held = false
	_joy_knob_offset = Vector2.ZERO
	active_move_vector = Vector2.ZERO
	queue_redraw()


func _update_joystick_pos(local_pos: Vector2) -> void:
	var raw: Vector2 = local_pos - _joy_center
	_joy_knob_offset = raw.limit_length(JOYSTICK_RADIUS)
	active_move_vector = compute_joystick_vector(raw)
	is_touch_aim_mode = true
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var vp_size: Vector2 = get_viewport_rect().size
	_joy_center = Vector2(72.0, vp_size.y - 46.0)

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			if _joy_touch_idx == -1 and st.position.distance_to(_joy_center) <= JOYSTICK_RADIUS * 1.65:
				_joy_touch_idx = st.index
				_update_joystick_pos(st.position)
				get_viewport().set_input_as_handled()
		elif st.index == _joy_touch_idx:
			_release_joystick()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _joy_touch_idx:
			_update_joystick_pos(sd.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and mb.position.distance_to(_joy_center) <= JOYSTICK_RADIUS * 1.35:
				_joy_mouse_held = true
				_update_joystick_pos(mb.position)
				get_viewport().set_input_as_handled()
			elif not mb.pressed and _joy_mouse_held:
				_release_joystick()
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _joy_mouse_held:
		_update_joystick_pos((event as InputEventMouseMotion).position)
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not visible:
		return
	var vp_size: Vector2 = get_viewport_rect().size
	_joy_center = Vector2(72.0, vp_size.y - 46.0)
	# Outer Sprout Lands wooden ring
	draw_circle(_joy_center, JOYSTICK_RADIUS, Color(0.56, 0.38, 0.36, 0.32))
	draw_arc(_joy_center, JOYSTICK_RADIUS, 0.0, TAU, 24, Color(0.95, 0.90, 0.76, 0.70), 1.5)
	# Inner movable thumb knob
	var knob_pos: Vector2 = _joy_center + _joy_knob_offset
	draw_circle(knob_pos, KNOB_RADIUS, Color(0.86, 0.72, 0.54, 0.82))
	draw_arc(knob_pos, KNOB_RADIUS, 0.0, TAU, 18, Color(0.56, 0.38, 0.36, 0.90), 1.5)
