class_name HotbarUI
extends Control
## Bottom hotbar displaying 9 wooden slots with icons & stack counts from InventoryManager.

const SLOT_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const SLOT_TEX_ACTIVE: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")
const SELECTOR_TEX: Texture2D = preload("res://assets/ui/panels/hotbar_selector.png")
const SLOT_SIZE: Vector2 = Vector2(24, 24)
const SLOT_SIZE_MOBILE: Vector2 = Vector2(28, 28)
const SELECTOR_SIZE: Vector2 = Vector2(28, 28)
const SELECTOR_SIZE_MOBILE: Vector2 = Vector2(32, 32)

@onready var _slots_row: HBoxContainer = $VBox/Panel/SlotsRow
@onready var _active_label: Label = $VBox/ActiveToolLabel

var _slot_panels: Array[PanelContainer] = []
var _slot_icons: Array[TextureRect] = []
var _slot_counts: Array[Label] = []
var _slot_key_labels: Array[Label] = []
var _sb_normal: StyleBoxTexture = null
var _sb_active: StyleBoxTexture = null
var _selector_frame: TextureRect = null
var _selector_tween: Tween = null
var _selector_initialized: bool = false


func _ready() -> void:
	_sb_normal = _make_slot_style(SLOT_TEX_NORMAL, Color.WHITE)
	_sb_active = _make_slot_style(SLOT_TEX_ACTIVE, Color(1.04, 1.02, 0.94, 1.0))
	_build_slot_widgets()
	_build_selector_frame()
	_slots_row.sort_children.connect(func() -> void:
		if is_visible_in_tree():
			call_deferred("_snap_selector_to_active", false)
	)
	InventoryManager.hotbar_slot_changed.connect(_on_hotbar_slot_changed)
	InventoryManager.inventory_changed.connect(_refresh_all_slots)
	AudioManager.settings_changed.connect(_on_audio_settings_changed)
	_apply_touch_sizing()
	_refresh_all_slots()
	_refresh_key_labels()
	call_deferred("_snap_selector_to_active", false)


func _on_audio_settings_changed() -> void:
	_apply_touch_sizing()
	_refresh_key_labels()
	call_deferred("_snap_selector_to_active", false)


func _get_active_selector_size() -> Vector2:
	var is_touch: bool = AudioManager != null and AudioManager.is_touch_controls_enabled()
	return SELECTOR_SIZE_MOBILE if is_touch else SELECTOR_SIZE


func _apply_touch_sizing() -> void:
	var is_touch: bool = AudioManager != null and AudioManager.is_touch_controls_enabled()
	var slot_sz: Vector2 = SLOT_SIZE_MOBILE if is_touch else SLOT_SIZE
	var sel_sz: Vector2 = _get_active_selector_size()
	var box_sz: Vector2 = Vector2(22, 22) if is_touch else Vector2(18, 18)
	var icon_sz: Vector2 = Vector2(20, 20) if is_touch else Vector2(16, 16)
	for i in range(_slot_panels.size()):
		_slot_panels[i].custom_minimum_size = slot_sz
		var box: Control = _slot_panels[i].get_child(0) as Control
		if box != null:
			box.custom_minimum_size = box_sz
		if i < _slot_icons.size():
			_slot_icons[i].size = icon_sz
		if i < _slot_counts.size():
			_slot_counts[i].position = Vector2(8, 12) if is_touch else Vector2(5, 9)
		if i < _slot_key_labels.size():
			_slot_key_labels[i].visible = not is_touch
	if _selector_frame != null:
		_selector_frame.custom_minimum_size = sel_sz
		_selector_frame.size = sel_sz
		_selector_frame.pivot_offset = sel_sz * 0.5


func _notification(what: int) -> void:
	if (what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED) and is_visible_in_tree():
		call_deferred("_snap_selector_to_active", false)


func _build_selector_frame() -> void:
	_selector_frame = TextureRect.new()
	_selector_frame.name = "HotbarSelectorFrame"
	_selector_frame.texture = SELECTOR_TEX
	_selector_frame.custom_minimum_size = SELECTOR_SIZE
	_selector_frame.size = SELECTOR_SIZE
	_selector_frame.pivot_offset = SELECTOR_SIZE * 0.5
	_selector_frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_selector_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_selector_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selector_frame.top_level = false
	_selector_frame.z_index = 0
	add_child(_selector_frame)


func _get_selector_target_pos(idx: int) -> Vector2:
	if idx < 0 or idx >= _slot_panels.size():
		return Vector2.ZERO
	var slot_panel: PanelContainer = _slot_panels[idx]
	var slot_center: Vector2 = slot_panel.get_global_rect().get_center()
	return (slot_center - global_position) - (_get_active_selector_size() * 0.5)


func _snap_selector_to_active(animate: bool) -> void:
	if _selector_frame == null or _slot_panels.is_empty() or not is_visible_in_tree():
		return
	var idx: int = clampi(InventoryManager.selected_hotbar_index, 0, _slot_panels.size() - 1)
	var target_pos: Vector2 = _get_selector_target_pos(idx)
	_selector_initialized = true
	if _selector_tween != null and _selector_tween.is_running():
		_selector_tween.kill()
	if not animate:
		_selector_frame.position = target_pos
		_selector_frame.scale = Vector2.ONE
		return
	_selector_tween = create_tween()
	_selector_tween.set_parallel(true)
	_selector_tween.tween_property(_selector_frame, "position", target_pos, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_selector_frame.scale = Vector2(1.16, 1.16)
	_selector_tween.tween_property(_selector_frame, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Subtle icon bounce on the newly selected slot
	if idx >= 0 and idx < _slot_icons.size():
		var icon: TextureRect = _slot_icons[idx]
		icon.pivot_offset = icon.size * 0.5
		var icon_tw: Tween = create_tween()
		icon.scale = Vector2(1.18, 0.88)
		icon_tw.tween_property(icon, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _make_slot_style(tex: Texture2D, tint: Color) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 4.0
	sb.texture_margin_top = 4.0
	sb.texture_margin_right = 4.0
	sb.texture_margin_bottom = 5.0
	sb.content_margin_left = 2.0
	sb.content_margin_top = 2.0
	sb.content_margin_right = 2.0
	sb.content_margin_bottom = 2.0
	sb.modulate_color = tint
	return sb


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_control_locked():
		return

	for i in range(InventoryManager.HOTBAR_SLOT_COUNT):
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			InventoryManager.select_hotbar_slot(i)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("hotbar_next"):
		var next_idx: int = (InventoryManager.selected_hotbar_index + 1) % InventoryManager.HOTBAR_SLOT_COUNT
		InventoryManager.select_hotbar_slot(next_idx)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("hotbar_prev"):
		var prev_idx: int = (InventoryManager.selected_hotbar_index - 1 + InventoryManager.HOTBAR_SLOT_COUNT) % InventoryManager.HOTBAR_SLOT_COUNT
		InventoryManager.select_hotbar_slot(prev_idx)
		get_viewport().set_input_as_handled()


func _build_slot_widgets() -> void:
	for child in _slots_row.get_children():
		child.queue_free()
	_slot_panels.clear()
	_slot_icons.clear()
	_slot_counts.clear()
	_slot_key_labels.clear()

	for i in range(InventoryManager.HOTBAR_SLOT_COUNT):
		var panel: PanelContainer = PanelContainer.new()
		panel.custom_minimum_size = SLOT_SIZE
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.gui_input.connect(_on_slot_gui_input.bind(i))

		var box: Control = Control.new()
		box.custom_minimum_size = Vector2(18, 18)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(box)

		var icon: TextureRect = TextureRect.new()
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.position = Vector2(1, 1)
		icon.size = Vector2(16, 16)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)

		var num_lbl: Label = Label.new()
		num_lbl.text = str(i + 1)
		num_lbl.position = Vector2(1, -1)
		num_lbl.add_theme_font_size_override("font_size", 6)
		num_lbl.add_theme_color_override("font_color", Color(0.45, 0.30, 0.24, 0.85))
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(num_lbl)

		var count_lbl: Label = Label.new()
		count_lbl.text = ""
		count_lbl.position = Vector2(5, 9)
		count_lbl.size = Vector2(13, 10)
		count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_lbl.add_theme_font_size_override("font_size", 7)
		count_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
		count_lbl.add_theme_color_override("font_shadow_color", Color(1.0, 0.96, 0.86, 0.9))
		count_lbl.add_theme_constant_override("shadow_offset_x", 1)
		count_lbl.add_theme_constant_override("shadow_offset_y", 1)
		count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(count_lbl)

		_slots_row.add_child(panel)
		_slot_panels.append(panel)
		_slot_icons.append(icon)
		_slot_counts.append(count_lbl)
		_slot_key_labels.append(num_lbl)


func _refresh_key_labels() -> void:
	for i in range(_slot_key_labels.size()):
		_slot_key_labels[i].text = AudioManager.get_action_key_label(StringName("hotbar_%d" % (i + 1)))


func _on_slot_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			InventoryManager.select_hotbar_slot(index)
			accept_event()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			InventoryManager.select_hotbar_slot(index)
			accept_event()


func _on_hotbar_slot_changed(_index: int) -> void:
	_refresh_all_slots()
	_snap_selector_to_active(true)


func _refresh_all_slots() -> void:
	var active_idx: int = InventoryManager.selected_hotbar_index
	for i in range(_slot_panels.size()):
		var is_active: bool = (i == active_idx)
		_slot_panels[i].add_theme_stylebox_override("panel", _sb_active if is_active else _sb_normal)

		var slot: Dictionary = InventoryManager.bag_slots[i] if i < InventoryManager.bag_slots.size() else {}
		var item_id: StringName = StringName(slot.get("item_id", ""))
		var cnt: int = int(slot.get("count", 0))
		var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null

		_slot_icons[i].texture = data.icon if data != null else null
		_slot_counts[i].text = str(cnt) if cnt > 1 else ""

	var active_slot: Dictionary = InventoryManager.get_active_slot()
	var active_id: StringName = StringName(active_slot.get("item_id", ""))
	var active_data: ItemData = InventoryManager.get_item_data(active_id) if active_id != &"" else null
	if active_data != null:
		var cnt: int = int(active_slot.get("count", 0))
		_active_label.text = "%s (x%d)" % [active_data.display_name, cnt] if cnt > 1 else active_data.display_name
	else:
		_active_label.text = "Trống"
