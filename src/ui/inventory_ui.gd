class_name InventoryUI
extends Control
## Compact 20-slot player bag overlay toggled with Tab / I (closed with Tab / I / Esc).

const SLOT_SIZE: Vector2 = Vector2(24, 24)
const BG_COLOR: Color = Color(0.24, 0.18, 0.16, 0.94)
const BORDER_COLOR: Color = Color(0.58, 0.45, 0.35, 1.0)

@onready var _grid: GridContainer = $Center/Panel/VBox/Grid
@onready var _info_label: Label = $Center/Panel/VBox/InfoLabel

var _slot_icons: Array[TextureRect] = []
var _slot_counts: Array[Label] = []


func _ready() -> void:
	visible = false
	_build_grid()
	InventoryManager.inventory_changed.connect(_refresh)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		toggle_open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("pause"):
		set_open(false)
		get_viewport().set_input_as_handled()


func toggle_open() -> void:
	set_open(not visible)


func set_open(open: bool) -> void:
	if visible == open:
		return
	visible = open
	if visible:
		GameManager.push_control_lock()
		_refresh()
	else:
		GameManager.pop_control_lock()


func _build_grid() -> void:
	for child in _grid.get_children():
		child.queue_free()
	_slot_icons.clear()
	_slot_counts.clear()

	for i in range(InventoryManager.BAG_SLOT_COUNT):
		var panel: PanelContainer = PanelContainer.new()
		panel.custom_minimum_size = SLOT_SIZE
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = BG_COLOR
		sb.border_color = BORDER_COLOR
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(2)
		panel.add_theme_stylebox_override("panel", sb)

		var box: Control = Control.new()
		box.custom_minimum_size = Vector2(20, 20)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(box)

		var icon: TextureRect = TextureRect.new()
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.position = Vector2(2, 2)
		icon.size = Vector2(16, 16)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)

		var cnt_lbl: Label = Label.new()
		cnt_lbl.position = Vector2(6, 10)
		cnt_lbl.size = Vector2(13, 10)
		cnt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt_lbl.add_theme_font_size_override("font_size", 7)
		cnt_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.88, 1.0))
		cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cnt_lbl)

		panel.mouse_entered.connect(_on_slot_hovered.bind(i))
		_grid.add_child(panel)
		_slot_icons.append(icon)
		_slot_counts.append(cnt_lbl)


func _on_slot_hovered(index: int) -> void:
	if index < 0 or index >= InventoryManager.bag_slots.size():
		return
	var slot: Dictionary = InventoryManager.bag_slots[index]
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
	if data != null:
		var cnt: int = int(slot.get("count", 0))
		_info_label.text = "%s (x%d) • Giá bán: %d xu" % [data.display_name, cnt, data.sell_price]
	else:
		_info_label.text = "Ô trống"


func _refresh() -> void:
	for i in range(_slot_icons.size()):
		var slot: Dictionary = InventoryManager.bag_slots[i] if i < InventoryManager.bag_slots.size() else {}
		var item_id: StringName = StringName(slot.get("item_id", ""))
		var cnt: int = int(slot.get("count", 0))
		var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
		_slot_icons[i].texture = data.icon if data != null else null
		_slot_counts[i].text = str(cnt) if cnt > 1 else ""
