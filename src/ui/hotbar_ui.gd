class_name HotbarUI
extends Control
## Bottom hotbar displaying 9 wooden slots with icons & stack counts from InventoryManager.

const SLOT_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const SLOT_TEX_ACTIVE: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")
const SLOT_SIZE: Vector2 = Vector2(24, 24)

@onready var _slots_row: HBoxContainer = $VBox/Panel/SlotsRow
@onready var _active_label: Label = $VBox/ActiveToolLabel

var _slot_panels: Array[PanelContainer] = []
var _slot_icons: Array[TextureRect] = []
var _slot_counts: Array[Label] = []
var _sb_normal: StyleBoxTexture = null
var _sb_active: StyleBoxTexture = null


func _ready() -> void:
	_sb_normal = _make_slot_style(SLOT_TEX_NORMAL, Color.WHITE)
	_sb_active = _make_slot_style(SLOT_TEX_ACTIVE, Color(1.04, 1.02, 0.94, 1.0))
	_build_slot_widgets()
	InventoryManager.hotbar_slot_changed.connect(_on_hotbar_slot_changed)
	InventoryManager.inventory_changed.connect(_refresh_all_slots)
	_refresh_all_slots()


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


func _on_slot_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			InventoryManager.select_hotbar_slot(index)


func _on_hotbar_slot_changed(_index: int) -> void:
	_refresh_all_slots()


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
