class_name StorageUI
extends Control
## Wooden 2-panel Home Storage Chest UI: click any slot to move items between Bag and Storage.

const SLOT_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const SLOT_TEX_HOVER: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")
const SLOT_SIZE: Vector2 = Vector2(26, 26)

@onready var _dimmer: ColorRect = $Dimmer
@onready var _panel: PanelContainer = $Center/Panel
@onready var _bag_grid: GridContainer = $Center/Panel/VBox/Columns/BagCol/BagGrid
@onready var _storage_grid: GridContainer = $Center/Panel/VBox/Columns/StorageCol/StorageGrid
@onready var _info_label: Label = $Center/Panel/VBox/InfoLabel
@onready var _close_btn: Button = $Center/Panel/VBox/TopBar/CloseButton
@onready var _sort_bag_btn: Button = $Center/Panel/VBox/ActionBar/SortBagButton
@onready var _quick_stack_btn: Button = $Center/Panel/VBox/ActionBar/QuickStackButton
@onready var _sort_storage_btn: Button = $Center/Panel/VBox/ActionBar/SortStorageButton

var _bag_icons: Array[TextureRect] = []
var _bag_counts: Array[Label] = []
var _storage_icons: Array[TextureRect] = []
var _storage_counts: Array[Label] = []
var _storage_panels: Array[StorageSlotPanel] = []
var _active_chest_id: String = InventoryManager.DEFAULT_CHEST_ID
var _sb_normal: StyleBoxTexture = null
var _sb_hover: StyleBoxTexture = null


class StorageSlotPanel extends PanelContainer:
	var slot_index: int = -1
	var is_bag: bool = true
	var chest_id: String = InventoryManager.DEFAULT_CHEST_ID
	var on_drop_callback: Callable

	func _get_drag_data(_at_position: Vector2) -> Variant:
		var arr: Array[Dictionary] = InventoryManager.bag_slots if is_bag else InventoryManager.get_chest_slots(chest_id)
		if slot_index < 0 or slot_index >= arr.size():
			return null
		var slot: Dictionary = arr[slot_index]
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
		return { "from_index": slot_index, "from_is_bag": is_bag }

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return data is Dictionary and (data as Dictionary).has("from_index") and (data as Dictionary).has("from_is_bag")

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if data is Dictionary and (data as Dictionary).has("from_index"):
			var d: Dictionary = data as Dictionary
			if on_drop_callback.is_valid():
				on_drop_callback.call(bool(d["from_is_bag"]), int(d["from_index"]), is_bag, slot_index)


func _ready() -> void:
	visible = false
	_sb_normal = _make_slot_style(SLOT_TEX_NORMAL)
	_sb_hover = _make_slot_style(SLOT_TEX_HOVER)
	_close_btn.pressed.connect(func() -> void: close_storage())
	_sort_bag_btn.pressed.connect(_on_sort_bag_pressed)
	_quick_stack_btn.pressed.connect(_on_quick_stack_pressed)
	_sort_storage_btn.pressed.connect(_on_sort_storage_pressed)
	gui_input.connect(_on_backdrop_gui_input)
	_dimmer.gui_input.connect(_on_backdrop_gui_input)
	_build_grid(_bag_grid, InventoryManager.BAG_SLOT_COUNT, _bag_icons, _bag_counts, true)
	_build_grid(_storage_grid, InventoryManager.STORAGE_SLOT_COUNT, _storage_icons, _storage_counts, false)
	InventoryManager.inventory_changed.connect(_refresh_if_open)
	InventoryManager.storage_changed.connect(_refresh_if_open)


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


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _panel.get_global_rect().has_point(mb.global_position):
			close_storage()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("toggle_inventory")):
		close_storage()
		get_viewport().set_input_as_handled()


func open_storage(chest_id: String = InventoryManager.DEFAULT_CHEST_ID) -> void:
	_active_chest_id = chest_id if not chest_id.is_empty() else InventoryManager.DEFAULT_CHEST_ID
	for p in _storage_panels:
		p.chest_id = _active_chest_id
	if not visible:
		visible = true
		GameManager.push_control_lock()
	_refresh()


func close_storage() -> void:
	if not visible:
		return
	visible = false
	GameManager.pop_control_lock()


func _refresh_if_open() -> void:
	if visible:
		_refresh()


func _on_sort_bag_pressed() -> void:
	if InventoryManager.sort_bag():
		AudioManager.play_sfx(&"ui_click")
		_info_label.text = "Đã gộp & sắp xếp gọn Túi đồ!"
	else:
		AudioManager.play_sfx(&"ui_click")
		_info_label.text = "Túi đồ đã gọn gàng sẵn rồi."


func _on_sort_storage_pressed() -> void:
	if InventoryManager.sort_storage(_active_chest_id):
		AudioManager.play_sfx(&"ui_click")
		_info_label.text = "Đã gộp & sắp xếp gọn Rương gỗ!"
	else:
		AudioManager.play_sfx(&"ui_click")
		_info_label.text = "Rương gỗ đã gọn gàng sẵn rồi."


func _on_quick_stack_pressed() -> void:
	var res: Dictionary = InventoryManager.quick_stack_bag_to_storage(_active_chest_id)
	_info_label.text = String(res.get("message", ""))
	if int(res.get("moved_count", 0)) > 0:
		AudioManager.play_sfx(&"pickup")
	else:
		AudioManager.play_sfx(&"error")


func _build_grid(
	grid: GridContainer,
	count: int,
	icons_out: Array[TextureRect],
	counts_out: Array[Label],
	is_bag: bool
) -> void:
	for child in grid.get_children():
		child.queue_free()
	icons_out.clear()
	counts_out.clear()

	for i in range(count):
		var panel: StorageSlotPanel = StorageSlotPanel.new()
		panel.slot_index = i
		panel.is_bag = is_bag
		panel.on_drop_callback = _on_slot_dropped
		panel.custom_minimum_size = SLOT_SIZE
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.add_theme_stylebox_override("panel", _sb_normal)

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
		cnt_lbl.position = Vector2(5, 10)
		cnt_lbl.size = Vector2(14, 10)
		cnt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt_lbl.add_theme_font_size_override("font_size", 10)
		cnt_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
		cnt_lbl.add_theme_color_override("font_shadow_color", Color(1.0, 0.96, 0.86, 0.9))
		cnt_lbl.add_theme_constant_override("shadow_offset_x", 1)
		cnt_lbl.add_theme_constant_override("shadow_offset_y", 1)
		cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cnt_lbl)

		panel.gui_input.connect(_on_slot_clicked.bind(i, is_bag))
		panel.mouse_entered.connect(_on_slot_hovered.bind(panel, i, is_bag))
		panel.mouse_exited.connect(func() -> void: panel.add_theme_stylebox_override("panel", _sb_normal))

		grid.add_child(panel)
		if not is_bag:
			_storage_panels.append(panel)
		icons_out.append(icon)
		counts_out.append(cnt_lbl)


func _on_slot_dropped(from_is_bag: bool, from_index: int, to_is_bag: bool, to_index: int) -> void:
	if InventoryManager.swap_or_merge_container_slots(from_is_bag, from_index, to_is_bag, to_index, _active_chest_id):
		AudioManager.play_sfx(&"ui_click")
		_refresh()


func _on_slot_clicked(event: InputEvent, index: int, is_bag: bool) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		var is_quick_click: bool = (not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT) or (mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT)
		if is_quick_click:
			if is_bag:
				if InventoryManager.transfer_bag_to_storage(index, _active_chest_id):
					AudioManager.play_sfx(&"ui_click")
				else:
					_info_label.text = "Rương đã đầy hoặc ô trống!"
			else:
				if InventoryManager.transfer_storage_to_bag(index, _active_chest_id):
					AudioManager.play_sfx(&"ui_click")
				else:
					_info_label.text = "Túi đồ đã đầy hoặc ô trống!"


func _on_slot_hovered(panel: PanelContainer, index: int, is_bag: bool) -> void:
	panel.add_theme_stylebox_override("panel", _sb_hover)
	var arr: Array[Dictionary] = InventoryManager.bag_slots if is_bag else InventoryManager.get_chest_slots(_active_chest_id)
	if index < 0 or index >= arr.size():
		return
	var slot: Dictionary = arr[index]
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
	if data != null:
		var action_hint: String = "Click để cất vào Rương" if is_bag else "Click để lấy ra Túi"
		_info_label.text = "%s (x%d) • %s" % [data.display_name, int(slot.get("count", 0)), action_hint]
	else:
		_info_label.text = "Ô trống"


func _refresh() -> void:
	_refresh_container(InventoryManager.bag_slots, _bag_icons, _bag_counts)
	_refresh_container(InventoryManager.get_chest_slots(_active_chest_id), _storage_icons, _storage_counts)


func _refresh_container(arr: Array[Dictionary], icons: Array[TextureRect], counts: Array[Label]) -> void:
	for i in range(icons.size()):
		var slot: Dictionary = arr[i] if i < arr.size() else {}
		var item_id: StringName = StringName(slot.get("item_id", ""))
		var cnt: int = int(slot.get("count", 0))
		var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
		icons[i].texture = data.icon if data != null else null
		counts[i].text = str(cnt) if cnt > 1 else ""
