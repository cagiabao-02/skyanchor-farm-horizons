class_name HotbarUI
extends Control
## P0 bottom hotbar displaying 9 slots with 1-9 key & mouse-wheel selection.

const ITEM_META: Dictionary = {
	&"tool_hoe": {
		"name": "Cuốc đất",
		"icon": preload("res://assets/sprites/items/tool_hoe.png"),
	},
	&"tool_watering_can": {
		"name": "Bình tưới",
		"icon": preload("res://assets/sprites/items/tool_watering_can.png"),
	},
	&"tool_axe": {
		"name": "Rìu",
		"icon": preload("res://assets/sprites/items/tool_axe.png"),
	},
	&"tool_pickaxe": {
		"name": "Cuốc chim",
		"icon": preload("res://assets/sprites/items/tool_pickaxe.png"),
	},
}

const SLOT_SIZE: Vector2 = Vector2(22, 22)
const STYLE_BG_NORMAL: Color = Color(0.24, 0.18, 0.16, 0.88)
const STYLE_BORDER_NORMAL: Color = Color(0.55, 0.42, 0.34, 1.0)
const STYLE_BG_ACTIVE: Color = Color(0.36, 0.27, 0.20, 0.96)
const STYLE_BORDER_ACTIVE: Color = Color(0.98, 0.85, 0.42, 1.0)

@onready var _slots_row: HBoxContainer = $VBox/Panel/SlotsRow
@onready var _active_label: Label = $VBox/ActiveToolLabel

var _slot_panels: Array[PanelContainer] = []
var _slot_icons: Array[TextureRect] = []


func _ready() -> void:
	_seed_starter_tools_if_empty()
	_build_slot_widgets()
	InventoryManager.hotbar_slot_changed.connect(_on_hotbar_slot_changed)
	InventoryManager.inventory_changed.connect(_refresh_all_slots)
	_refresh_all_slots()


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


func _seed_starter_tools_if_empty() -> void:
	var has_any: bool = false
	for slot in InventoryManager.bag_slots:
		if not slot.is_empty():
			has_any = true
			break
	if has_any:
		return

	var starter_ids: Array[StringName] = [
		&"tool_hoe",
		&"tool_watering_can",
		&"tool_axe",
		&"tool_pickaxe",
	]
	for i in range(starter_ids.size()):
		InventoryManager.bag_slots[i] = {
			"item_id": String(starter_ids[i]),
			"count": 1,
		}


func _build_slot_widgets() -> void:
	for child in _slots_row.get_children():
		child.queue_free()
	_slot_panels.clear()
	_slot_icons.clear()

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
		icon.custom_minimum_size = Vector2(16, 16)
		icon.position = Vector2(1, 1)
		icon.size = Vector2(16, 16)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)

		var num_lbl: Label = Label.new()
		num_lbl.text = str(i + 1)
		num_lbl.position = Vector2(1, -1)
		num_lbl.add_theme_font_size_override("font_size", 7)
		num_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85, 0.75))
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(num_lbl)

		_slots_row.add_child(panel)
		_slot_panels.append(panel)
		_slot_icons.append(icon)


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
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = STYLE_BG_ACTIVE if is_active else STYLE_BG_NORMAL
		sb.border_color = STYLE_BORDER_ACTIVE if is_active else STYLE_BORDER_NORMAL
		sb.set_border_width_all(2 if is_active else 1)
		sb.set_corner_radius_all(2)
		_slot_panels[i].add_theme_stylebox_override("panel", sb)

		var slot: Dictionary = InventoryManager.bag_slots[i] if i < InventoryManager.bag_slots.size() else {}
		var item_id: StringName = StringName(slot.get("item_id", ""))
		if ITEM_META.has(item_id):
			_slot_icons[i].texture = ITEM_META[item_id]["icon"]
		else:
			_slot_icons[i].texture = null

	var active_slot: Dictionary = InventoryManager.bag_slots[active_idx] if active_idx < InventoryManager.bag_slots.size() else {}
	var active_id: StringName = StringName(active_slot.get("item_id", ""))
	if ITEM_META.has(active_id):
		_active_label.text = ITEM_META[active_id]["name"]
	else:
		_active_label.text = "Trống"
