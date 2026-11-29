class_name InventoryUI
extends Control
## Cozy 20-slot wooden player bag overlay toggled with Tab / I (closed with Tab / I / Esc).

const SLOT_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const SLOT_TEX_HOVER: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")
const SLOT_SIZE: Vector2 = Vector2(28, 28)

@onready var _grid: GridContainer = $Center/Panel/VBox/Grid
@onready var _info_label: Label = $Center/Panel/VBox/InfoLabel
@onready var _close_btn: Button = $Center/Panel/VBox/TopBar/CloseButton

var _slot_panels: Array[PanelContainer] = []
var _slot_icons: Array[TextureRect] = []
var _slot_counts: Array[Label] = []
var _sb_normal: StyleBoxTexture = null
var _sb_hover: StyleBoxTexture = null


func _ready() -> void:
	visible = false
	_sb_normal = _make_slot_style(SLOT_TEX_NORMAL)
	_sb_hover = _make_slot_style(SLOT_TEX_HOVER)
	_close_btn.pressed.connect(func() -> void: set_open(false))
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
	_slot_panels.clear()
	_slot_icons.clear()
	_slot_counts.clear()

	for i in range(InventoryManager.BAG_SLOT_COUNT):
		var panel: PanelContainer = PanelContainer.new()
		panel.custom_minimum_size = SLOT_SIZE
		panel.add_theme_stylebox_override("panel", _sb_normal)

		var box: Control = Control.new()
		box.custom_minimum_size = Vector2(22, 22)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(box)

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


func _on_slot_hovered(index: int) -> void:
	if index < 0 or index >= InventoryManager.bag_slots.size():
		return
	_slot_panels[index].add_theme_stylebox_override("panel", _sb_hover)
	var slot: Dictionary = InventoryManager.bag_slots[index]
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
	if data != null:
		var cnt: int = int(slot.get("count", 0))
		_info_label.text = "%s (x%d) • Giá bán: %d Xu" % [data.display_name, cnt, data.sell_price]
	else:
		_info_label.text = "Ô trống"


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
