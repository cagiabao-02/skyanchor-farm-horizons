class_name TouchControlsOverlay
extends Control
## Cozy Sprout Lands Pixel-Art Mobile Touch Controls Overlay:
## - Dynamic Floating Joystick on the left half (activates on drag so short taps interact directly)
## - Sprout Lands wooden pixel-icon buttons:
##     * Bag button below HpPanel (bottom-left)
##     * Map button at top-right corner
##     * Use & Context Interact buttons at bottom-right (pushed clear of Hotbar, draggable in Layout Edit Mode)
## - 2-finger Pinch-to-Zoom (0.85x .. 2.0x) persisted across islands

const SLOT_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const SLOT_TEX_ACTIVE: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")
const ICON_BAG: Texture2D = preload("res://assets/ui/icons/icon_touch_bag.png")
const ICON_MAP: Texture2D = preload("res://assets/ui/icons/icon_touch_map.png")
const ICON_INTERACT: Texture2D = preload("res://assets/ui/icons/icon_touch_interact.png")
const ICON_USE: Texture2D = preload("res://assets/ui/icons/icon_touch_use.png")

const JOYSTICK_RADIUS: float = 26.0
const KNOB_RADIUS: float = 11.0
const DEADZONE: float = 0.16
const JOY_ACTIVATE_DRAG_PX: float = 6.0
const MIN_CAMERA_ZOOM: float = 0.85
const MAX_CAMERA_ZOOM: float = 2.0

const USE_BTN_SIZE: Vector2 = Vector2(40.0, 40.0)
const INTERACT_BTN_SIZE: Vector2 = Vector2(36.0, 36.0)
const BAG_BTN_SIZE: Vector2 = Vector2(28.0, 28.0)
const MAP_BTN_SIZE: Vector2 = Vector2(30.0, 30.0)

static var active_instance: TouchControlsOverlay = null
static var active_move_vector: Vector2 = Vector2.ZERO
static var is_touch_aim_mode: bool = false
static var is_joystick_dragging: bool = false
static var is_pinching: bool = false
static var is_editing_layout: bool = false
static var has_context_interact: bool = false
static var last_touch_button_ms: int = 0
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

var _bag_btn: Button = null
var _map_btn: Button = null
var _use_btn: Button = null
var _inter_btn: Button = null
var _edit_banner: PanelContainer = null

var _sb_wood_normal: StyleBoxTexture = null
var _sb_wood_pressed: StyleBoxTexture = null
var _sb_wood_highlight: StyleBoxTexture = null
var _last_ctx_highlight: bool = false

# Layout edit drag state
var _drag_btn_id: String = "" # "use" or "interact"
var _drag_touch_idx: int = -1
var _drag_grab_offset: Vector2 = Vector2.ZERO
var _edit_use_offset: Vector2 = Vector2(-46.0, -46.0)
var _edit_interact_offset: Vector2 = Vector2(-88.0, -44.0)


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


static func is_point_on_touch_controls(screen_pos: Vector2) -> bool:
	if active_instance == null or not is_instance_valid(active_instance) or not active_instance.visible:
		return false
	for btn in [active_instance._use_btn, active_instance._inter_btn, active_instance._bag_btn, active_instance._map_btn]:
		if btn != null and btn.visible and btn.get_global_rect().grow(4.0).has_point(screen_pos):
			return true
	if active_instance._edit_banner != null and active_instance._edit_banner.visible:
		if active_instance._edit_banner.get_global_rect().has_point(screen_pos):
			return true
	return false


static func begin_layout_edit() -> void:
	if active_instance != null and is_instance_valid(active_instance):
		active_instance._start_layout_edit()


func _ready() -> void:
	active_instance = self
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_init_wooden_styles()
	_build_pixel_buttons()
	_build_edit_banner()
	if AudioManager != null and AudioManager.has_signal("settings_changed"):
		AudioManager.settings_changed.connect(_on_settings_changed)
	if GameManager != null and GameManager.has_signal("control_lock_changed"):
		GameManager.control_lock_changed.connect(func(_locked: bool) -> void: _refresh_visibility())
	_apply_saved_button_offsets()
	_refresh_visibility()


func _exit_tree() -> void:
	if active_instance == self:
		active_instance = null
	active_move_vector = Vector2.ZERO
	is_touch_aim_mode = false
	is_joystick_dragging = false
	is_pinching = false
	is_editing_layout = false
	has_context_interact = false


func _init_wooden_styles() -> void:
	_sb_wood_normal = _make_wood_style(SLOT_TEX_NORMAL, Color(1.0, 1.0, 1.0, 0.94))
	_sb_wood_pressed = _make_wood_style(SLOT_TEX_ACTIVE, Color(0.90, 0.86, 0.78, 0.98))
	_sb_wood_highlight = _make_wood_style(SLOT_TEX_ACTIVE, Color(1.06, 1.04, 0.88, 1.0))


func _make_wood_style(tex: Texture2D, tint: Color) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 4.0
	sb.texture_margin_top = 4.0
	sb.texture_margin_right = 4.0
	sb.texture_margin_bottom = 5.0
	sb.content_margin_left = 3.0
	sb.content_margin_top = 3.0
	sb.content_margin_right = 3.0
	sb.content_margin_bottom = 3.0
	sb.modulate_color = tint
	return sb


func _build_pixel_buttons() -> void:
	# 1. Bag button: bottom-left right underneath HpPanel
	_bag_btn = _make_pixel_icon_btn("TouchBagBtn", ICON_BAG, BAG_BTN_SIZE, Color.WHITE)
	_bag_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bag_btn.offset_left = 6.0
	_bag_btn.offset_top = -34.0
	_bag_btn.offset_right = 6.0 + BAG_BTN_SIZE.x
	_bag_btn.offset_bottom = -6.0
	_bag_btn.pressed.connect(func() -> void:
		if is_editing_layout:
			return
		last_touch_button_ms = Time.get_ticks_msec()
		_emit_action_event(&"toggle_inventory", true)
		_emit_action_event(&"toggle_inventory", false)
	)
	add_child(_bag_btn)

	# 2. Map button: top-right corner
	_map_btn = _make_pixel_icon_btn("TouchMapBtn", ICON_MAP, MAP_BTN_SIZE, Color.WHITE)
	_map_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_map_btn.offset_left = -6.0 - MAP_BTN_SIZE.x
	_map_btn.offset_top = 6.0
	_map_btn.offset_right = -6.0
	_map_btn.offset_bottom = 6.0 + MAP_BTN_SIZE.y
	_map_btn.pressed.connect(func() -> void:
		if is_editing_layout:
			return
		last_touch_button_ms = Time.get_ticks_msec()
		_emit_action_event(&"toggle_map", true)
		_emit_action_event(&"toggle_map", false)
	)
	add_child(_map_btn)

	# 3. Primary Use button: bottom-right (customizable offset, clear of Hotbar)
	_use_btn = _make_pixel_icon_btn("TouchUseBtn", ICON_USE, USE_BTN_SIZE, Color.WHITE)
	_use_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_use_btn.button_down.connect(func() -> void:
		if is_editing_layout:
			return
		last_touch_button_ms = Time.get_ticks_msec()
		_emit_action_event(&"use_tool", true)
	)
	_use_btn.button_up.connect(func() -> void:
		if is_editing_layout:
			return
		last_touch_button_ms = Time.get_ticks_msec()
		_emit_action_event(&"use_tool", false)
	)
	add_child(_use_btn)

	# 4. Secondary Context Interact button: left of Use (customizable offset, clear of Hotbar)
	_inter_btn = _make_pixel_icon_btn("TouchInteractBtn", ICON_INTERACT, INTERACT_BTN_SIZE, Color.WHITE)
	_inter_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_inter_btn.button_down.connect(func() -> void:
		if is_editing_layout:
			return
		last_touch_button_ms = Time.get_ticks_msec()
		_emit_action_event(&"interact", true)
	)
	_inter_btn.button_up.connect(func() -> void:
		if is_editing_layout:
			return
		last_touch_button_ms = Time.get_ticks_msec()
		_emit_action_event(&"interact", false)
	)
	add_child(_inter_btn)


func _make_pixel_icon_btn(btn_name: String, icon_tex: Texture2D, sz: Vector2, icon_tint: Color) -> Button:
	var btn: Button = Button.new()
	btn.name = btn_name
	btn.custom_minimum_size = sz
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.add_theme_stylebox_override("normal", _sb_wood_normal)
	btn.add_theme_stylebox_override("hover", _sb_wood_normal)
	btn.add_theme_stylebox_override("pressed", _sb_wood_pressed)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.name = "PixelIcon"
	icon_rect.texture = icon_tex
	icon_rect.modulate = icon_tint
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_rect.offset_left = 5.0
	icon_rect.offset_top = 5.0
	icon_rect.offset_right = -5.0
	icon_rect.offset_bottom = -6.0
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon_rect)
	return btn


func _build_edit_banner() -> void:
	_edit_banner = PanelContainer.new()
	_edit_banner.name = "LayoutEditBanner"
	_edit_banner.visible = false
	_edit_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_edit_banner.offset_left = -150.0
	_edit_banner.offset_top = 8.0
	_edit_banner.offset_right = 150.0
	_edit_banner.offset_bottom = 38.0
	_edit_banner.add_theme_stylebox_override("panel", _sb_wood_normal)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	_edit_banner.add_child(row)

	var lbl: Label = Label.new()
	lbl.text = "Kéo nút Dùng / Tương tác"
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
	row.add_child(lbl)

	var reset_btn: Button = Button.new()
	reset_btn.text = "Mặc định"
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.add_theme_font_size_override("font_size", 8)
	reset_btn.pressed.connect(func() -> void:
		_edit_use_offset = Vector2(-46.0, -46.0)
		_edit_interact_offset = Vector2(-88.0, -44.0)
		_apply_button_offsets(_edit_use_offset, _edit_interact_offset)
		if AudioManager != null:
			AudioManager.play_sfx(&"ui_click")
	)
	row.add_child(reset_btn)

	var save_btn: Button = Button.new()
	save_btn.text = "Lưu"
	save_btn.focus_mode = Control.FOCUS_NONE
	save_btn.add_theme_font_size_override("font_size", 8)
	save_btn.pressed.connect(func() -> void:
		_finish_layout_edit()
	)
	row.add_child(save_btn)

	add_child(_edit_banner)


func _start_layout_edit() -> void:
	is_editing_layout = true
	_drag_btn_id = ""
	_drag_touch_idx = -1
	if AudioManager != null:
		_edit_use_offset = AudioManager.touch_use_offset
		_edit_interact_offset = AudioManager.touch_interact_offset
	visible = true
	if _edit_banner != null:
		_edit_banner.visible = true
	_release_joystick()
	queue_redraw()


func _finish_layout_edit() -> void:
	is_editing_layout = false
	_drag_btn_id = ""
	_drag_touch_idx = -1
	if _edit_banner != null:
		_edit_banner.visible = false
	if AudioManager != null:
		AudioManager.play_sfx(&"ui_click")
		AudioManager.set_touch_button_offsets(_edit_use_offset, _edit_interact_offset)
	_refresh_visibility()


func _apply_saved_button_offsets() -> void:
	var u_off: Vector2 = AudioManager.touch_use_offset if AudioManager != null else Vector2(-46.0, -46.0)
	var i_off: Vector2 = AudioManager.touch_interact_offset if AudioManager != null else Vector2(-88.0, -44.0)
	_edit_use_offset = u_off
	_edit_interact_offset = i_off
	_apply_button_offsets(u_off, i_off)


func _apply_button_offsets(use_off: Vector2, interact_off: Vector2) -> void:
	if _use_btn != null:
		_use_btn.offset_left = use_off.x
		_use_btn.offset_top = use_off.y
		_use_btn.offset_right = use_off.x + USE_BTN_SIZE.x
		_use_btn.offset_bottom = use_off.y + USE_BTN_SIZE.y
	if _inter_btn != null:
		_inter_btn.offset_left = interact_off.x
		_inter_btn.offset_top = interact_off.y
		_inter_btn.offset_right = interact_off.x + INTERACT_BTN_SIZE.x
		_inter_btn.offset_bottom = interact_off.y + INTERACT_BTN_SIZE.y


func _on_settings_changed() -> void:
	_apply_saved_button_offsets()
	_refresh_visibility()


func _process(delta: float) -> void:
	if _pinch_guard_timer > 0.0:
		_pinch_guard_timer = maxf(0.0, _pinch_guard_timer - delta)
		if _pinch_guard_timer <= 0.0 and _touches.size() < 2:
			is_pinching = false

	if visible and not is_equal_approx(camera_zoom_level, 1.0):
		_apply_camera_zoom()

	# Highlight Interact wooden frame when standing near an interactable (Bed, Workbench, Balloon Dock, etc.)
	if _inter_btn != null and _last_ctx_highlight != has_context_interact:
		_last_ctx_highlight = has_context_interact
		_inter_btn.add_theme_stylebox_override("normal", _sb_wood_highlight if has_context_interact else _sb_wood_normal)


func _refresh_visibility() -> void:
	if is_editing_layout:
		visible = true
		queue_redraw()
		return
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
		_apply_saved_button_offsets()
		_apply_camera_zoom()
	queue_redraw()


func _apply_camera_zoom() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var cam: Camera2D = vp.get_camera_2d()
	if cam != null:
		cam.zoom = Vector2(camera_zoom_level, camera_zoom_level)


func _emit_action_event(action: StringName, pressed: bool) -> void:
	var ev: InputEventAction = InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _is_in_joystick_zone(local_pos: Vector2) -> bool:
	var s: Vector2 = size
	if s.x <= 0.0 or s.y <= 0.0:
		s = get_viewport_rect().size
	# Left 45% of screen, excluding TopLeftBar, bottom-left HpPanel+Bag, and center Hotbar
	if local_pos.x > s.x * 0.45:
		return false
	if local_pos.y < 36.0:
		return false
	if local_pos.x < 40.0 and local_pos.y > s.y - 122.0:
		return false
	if local_pos.y > s.y - 48.0 and local_pos.x > s.x * 0.20:
		return false
	return true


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


func _handle_layout_edit_input(event: InputEvent) -> void:
	var s: Vector2 = size
	if s.x <= 0.0 or s.y <= 0.0:
		s = get_viewport_rect().size
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var lp: Vector2 = make_input_local(st).position
		if st.pressed:
			if _edit_banner != null and _edit_banner.get_rect().has_point(lp):
				return
			if _use_btn != null and _use_btn.get_rect().has_point(lp):
				_drag_btn_id = "use"
				_drag_touch_idx = st.index
				_drag_grab_offset = lp - _use_btn.position
				get_viewport().set_input_as_handled()
			elif _inter_btn != null and _inter_btn.get_rect().has_point(lp):
				_drag_btn_id = "interact"
				_drag_touch_idx = st.index
				_drag_grab_offset = lp - _inter_btn.position
				get_viewport().set_input_as_handled()
		elif st.index == _drag_touch_idx:
			_drag_btn_id = ""
			_drag_touch_idx = -1
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _drag_touch_idx and not _drag_btn_id.is_empty():
			var lp: Vector2 = make_input_local(sd).position
			_move_dragged_button(lp - _drag_grab_offset, s)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		var lp: Vector2 = make_input_local(mb).position
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _edit_banner != null and _edit_banner.get_rect().has_point(lp):
					return
				if _use_btn != null and _use_btn.get_rect().has_point(lp):
					_drag_btn_id = "use"
					_drag_grab_offset = lp - _use_btn.position
					get_viewport().set_input_as_handled()
				elif _inter_btn != null and _inter_btn.get_rect().has_point(lp):
					_drag_btn_id = "interact"
					_drag_grab_offset = lp - _inter_btn.position
					get_viewport().set_input_as_handled()
			elif not _drag_btn_id.is_empty():
				_drag_btn_id = ""
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and not _drag_btn_id.is_empty():
		var lp: Vector2 = make_input_local(event as InputEventMouseMotion).position
		_move_dragged_button(lp - _drag_grab_offset, s)
		get_viewport().set_input_as_handled()


func _move_dragged_button(new_pos: Vector2, bounds: Vector2) -> void:
	if _drag_btn_id == "use":
		var clamped: Vector2 = Vector2(
			clampf(new_pos.x, 4.0, bounds.x - USE_BTN_SIZE.x - 4.0),
			clampf(new_pos.y, 40.0, bounds.y - USE_BTN_SIZE.y - 4.0)
		)
		_edit_use_offset = clamped - bounds
		_apply_button_offsets(_edit_use_offset, _edit_interact_offset)
		queue_redraw()
	elif _drag_btn_id == "interact":
		var clamped: Vector2 = Vector2(
			clampf(new_pos.x, 4.0, bounds.x - INTERACT_BTN_SIZE.x - 4.0),
			clampf(new_pos.y, 40.0, bounds.y - INTERACT_BTN_SIZE.y - 4.0)
		)
		_edit_interact_offset = clamped - bounds
		_apply_button_offsets(_edit_use_offset, _edit_interact_offset)
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if is_editing_layout:
		_handle_layout_edit_input(event)
		return

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var local_pos: Vector2 = make_input_local(st).position
		if st.pressed:
			if not is_point_on_touch_controls(st.position):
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
			if _joy_touch_idx == -1 and not is_point_on_touch_controls(st.position) and _is_in_joystick_zone(local_pos):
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
				if mb.pressed and _is_in_joystick_zone(local_pos) and not is_point_on_touch_controls(mb.position):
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
	if not visible:
		return
	if is_editing_layout:
		# Highlight draggable Use & Interact buttons in edit mode
		for btn in [_use_btn, _inter_btn]:
			if btn != null:
				draw_rect(btn.get_rect().grow(2.0), Color(1.0, 0.92, 0.45, 0.95), false, 1.5)
		return
	if not _joy_active:
		return
	draw_circle(_joy_center, JOYSTICK_RADIUS, Color(0.56, 0.38, 0.36, 0.34))
	draw_arc(_joy_center, JOYSTICK_RADIUS, 0.0, TAU, 28, Color(0.95, 0.90, 0.76, 0.75), 1.6)
	var knob_pos: Vector2 = _joy_center + _joy_knob_offset
	draw_circle(knob_pos, KNOB_RADIUS, Color(0.86, 0.72, 0.54, 0.86))
	draw_arc(knob_pos, KNOB_RADIUS, 0.0, TAU, 20, Color(0.56, 0.38, 0.36, 0.92), 1.6)
