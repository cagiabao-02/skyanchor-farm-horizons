class_name InventoryUI
extends Control
## Cozy 20-slot wooden player bag overlay toggled with Tab / I (closed with Tab / I / Esc).
## Supports drag-and-drop rearranging (including into Hotbar slots 1-9) and stack merging.

const SLOT_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const SLOT_TEX_HOVER: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")
const SLOT_SIZE: Vector2 = Vector2(28, 28)

@onready var _dimmer: ColorRect = $Dimmer
@onready var _panel: PanelContainer = $Center/Panel
@onready var _grid: GridContainer = $Center/Panel/VBox/Grid
@onready var _info_label: Label = $Center/Panel/VBox/InfoLabel
@onready var _close_btn: Button = $Center/Panel/VBox/TopBar/CloseButton

var _slot_panels: Array[PanelContainer] = []
var _slot_icons: Array[TextureRect] = []
var _slot_counts: Array[Label] = []
var _sb_normal: StyleBoxTexture = null
var _sb_hover: StyleBoxTexture = null


class BagSlotPanel extends PanelContainer:
	var slot_index: int = -1
	var on_drop_callback: Callable

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if slot_index < 0 or slot_index >= InventoryManager.bag_slots.size():
			return null
		var slot: Dictionary = InventoryManager.bag_slots[slot_index]
		if slot.is_empty():
			return null
		var item_id: StringName = StringName(slot.get("item_id", ""))
		var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
		if data != null and data.icon != null:
			var preview: TextureRect = TextureRect.new()
			preview.texture = data.icon
			preview.custom_minimum_size = Vector2(18, 18)
			preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
			set_drag_preview(preview)
		return { "from_bag_index": slot_index }

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return data is Dictionary and (data as Dictionary).has("from_bag_index")

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if data is Dictionary and (data as Dictionary).has("from_bag_index"):
			var from_idx: int = int((data as Dictionary)["from_bag_index"])
			if on_drop_callback.is_valid():
				on_drop_callback.call(from_idx, slot_index)


func _ready() -> void:
	visible = false
	_sb_normal = _make_slot_style(SLOT_TEX_NORMAL)
	_sb_hover = _make_slot_style(SLOT_TEX_HOVER)
	_close_btn.pressed.connect(func() -> void: set_open(false))
	gui_input.connect(_on_dimmer_gui_input)
	_dimmer.gui_input.connect(_on_dimmer_gui_input)
	_build_grid()
	InventoryManager.inventory_changed.connect(_refresh)
	_refresh()


func _make_slot_style(tex: Texture2D) -> StyleBoxTexture:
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
	return sb


func _on_dimmer_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _panel.get_global_rect().has_point(mb.global_position):
			set_open(false)
			get_viewport().set_input_as_handled()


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
	if open and GameManager.is_control_locked():
		return
	visible = open
	if visible:
		GameManager.push_control_lock()
		_info_label.text = "Kéo thả để sắp xếp • Ô 1–9 là thanh Hotbar"
		_refresh()
	else:
		GameManager.pop_control_lock()


func _build_grid() -> void:
	for child in _grid.get_children():
		child.queue_free()
	_slot_panels.clear()
	_slot_icons.clear()
	_slot_counts.clear()

	for i in range(InventoryManager.BAG_SLOT_COUNT):
		var panel: BagSlotPanel = BagSlotPanel.new()
		panel.slot_index = i
		panel.on_drop_callback = _on_slot_dropped
		panel.custom_minimum_size = SLOT_SIZE
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.add_theme_stylebox_override("panel", _sb_normal)

		var box: Control = Control.new()
		box.custom_minimum_size = Vector2(22, 22)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(box)

		if i < InventoryManager.HOTBAR_SLOT_COUNT:
			var key_lbl: Label = Label.new()
			key_lbl.position = Vector2(0, -2)
			key_lbl.size = Vector2(10, 9)
			key_lbl.add_theme_font_size_override("font_size", 7)
			key_lbl.add_theme_color_override("font_color", Color(0.54, 0.36, 0.28, 0.85))
			key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			key_lbl.text = str(i + 1)
			box.add_child(key_lbl)

		var icon: TextureRect = TextureRect.new()
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.position = Vector2(3, 3)
		icon.size = Vector2(16, 16)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)

		var cnt_lbl: Label = Label.new()
		cnt_lbl.position = Vector2(6, 10)
		cnt_lbl.size = Vector2(15, 11)
		cnt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt_lbl.add_theme_font_size_override("font_size", 10)
		cnt_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
		cnt_lbl.add_theme_color_override("font_shadow_color", Color(1.0, 0.96, 0.86, 0.9))
		cnt_lbl.add_theme_constant_override("shadow_offset_x", 1)
		cnt_lbl.add_theme_constant_override("shadow_offset_y", 1)
		cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cnt_lbl)

		panel.mouse_entered.connect(_on_slot_hovered.bind(i))
		panel.mouse_exited.connect(_on_slot_exited.bind(i))
		_grid.add_child(panel)
		_slot_panels.append(panel)
		_slot_icons.append(icon)
		_slot_counts.append(cnt_lbl)


func _on_slot_dropped(from_index: int, to_index: int) -> void:
	if InventoryManager.swap_or_merge_bag_slots(from_index, to_index):
		_refresh()
		_on_slot_hovered(to_index)


func _on_slot_hovered(index: int) -> void:
	if index < 0 or index >= InventoryManager.bag_slots.size():
		return
	_slot_panels[index].add_theme_stylebox_override("panel", _sb_hover)
	var slot: Dictionary = InventoryManager.bag_slots[index]
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
	if data != null:
		var cnt: int = int(slot.get("count", 0))
		_info_label.text = "%s (x%d) • Giá bán: %d Xu • Kéo để đổi ô" % [data.display_name, cnt, data.sell_price]
	else:
		_info_label.text = "Ô trống • Kéo vật phẩm vào đây"


func _on_slot_exited(index: int) -> void:
	if index >= 0 and index < _slot_panels.size():
		_slot_panels[index].add_theme_stylebox_override("panel", _sb_normal)


func _refresh() -> void:
	for i in range(_slot_icons.size()):
		var slot: Dictionary = InventoryManager.bag_slots[i] if i < InventoryManager.bag_slots.size() else {}
		var item_id: StringName = StringName(slot.get("item_id", ""))
		var cnt: int = int(slot.get("count", 0))
		var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
		_slot_icons[i].texture = data.icon if data != null else null
		_slot_counts[i].text = str(cnt) if cnt > 1 else ""
