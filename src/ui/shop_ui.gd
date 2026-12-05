class_name ShopUI
extends Control
## Cozy Shipping Bin & Seed Shop UI: buy seeds on the left, sell bag items on the right.
## Protects tools and rare/quest items (is_protected_from_sell) from accidental sale.

signal feedback_emitted(message: String, item_ids: Array[StringName])

const SLOT_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const SLOT_TEX_HOVER: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")
const TAB_TEX_ACTIVE: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const TAB_TEX_INACTIVE: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const SLOT_SIZE: Vector2 = Vector2(28, 28)

@onready var _dimmer: ColorRect = $Dimmer
@onready var _panel: PanelContainer = $Center/Panel
@onready var _confirm_panel: PanelContainer = $ConfirmOverlay/ConfirmCenter/ConfirmPanel
@onready var _header_label: Label = $Center/Panel/VBox/TopBar/Header
@onready var _close_btn: Button = $Center/Panel/VBox/TopBar/CloseButton
@onready var _tab_shop_btn: Button = $Center/Panel/VBox/Columns/BuyCol/BuyTabRow/TabShopBtn
@onready var _tab_ranch_btn: Button = $Center/Panel/VBox/Columns/BuyCol/BuyTabRow/TabRanchBtn
@onready var _buy_scroll: ScrollContainer = $Center/Panel/VBox/Columns/BuyCol/BuyScroll
@onready var _buy_list: VBoxContainer = $Center/Panel/VBox/Columns/BuyCol/BuyScroll/BuyList
@onready var _bag_grid: GridContainer = $Center/Panel/VBox/Columns/SellCol/BagGrid
@onready var _info_label: Label = $Center/Panel/VBox/InfoLabel
@onready var _confirm_overlay: ColorRect = $ConfirmOverlay
@onready var _confirm_icon: TextureRect = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ConfirmRow/ConfirmIcon
@onready var _confirm_label: Label = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ConfirmRow/ConfirmLabel
@onready var _confirm_sell_btn: Button = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ButtonsRow/ConfirmSellButton
@onready var _cancel_sell_btn: Button = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ButtonsRow/CancelSellButton

var _bag_panels: Array[PanelContainer] = []
var _bag_icons: Array[TextureRect] = []
var _bag_counts: Array[Label] = []
var _bag_locks: Array[Label] = []
var _sb_normal: StyleBoxTexture = null
var _sb_hover: StyleBoxTexture = null
var _sb_row: StyleBoxTexture = null
var _sb_tab_active: StyleBoxTexture = null
var _sb_tab_inactive: StyleBoxTexture = null
var _current_left_tab: int = 0 # 0 = Shop goods, 1 = Ranch / Livestock
var _pending_mode: String = "" # "sell", "buy", or "buy_animal"
var _pending_sell_index: int = -1
var _pending_buy_item_id: StringName = &""
var _pending_animal_species: String = ""
var _pending_qty: int = 0


class ShopBagSlotPanel extends PanelContainer:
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
		return { "from_shop_bag_index": slot_index }

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return data is Dictionary and (data as Dictionary).has("from_shop_bag_index")

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if data is Dictionary and (data as Dictionary).has("from_shop_bag_index"):
			var from_idx: int = int((data as Dictionary)["from_shop_bag_index"])
			if on_drop_callback.is_valid():
				on_drop_callback.call(from_idx, slot_index)


func _ready() -> void:
	visible = false
	_sb_normal = _make_slot_style(SLOT_TEX_NORMAL)
	_sb_hover = _make_slot_style(SLOT_TEX_HOVER)
	_sb_row = _make_slot_style(SLOT_TEX_HOVER)
	_sb_row.content_margin_left = 5.0
	_sb_row.content_margin_right = 5.0
	_sb_row.content_margin_top = 3.0
	_sb_row.content_margin_bottom = 3.0
	_sb_tab_active = _make_slot_style(TAB_TEX_ACTIVE)
	_sb_tab_active.content_margin_top = 2.0
	_sb_tab_active.content_margin_bottom = 2.0
	_sb_tab_inactive = _make_slot_style(TAB_TEX_INACTIVE)
	_sb_tab_inactive.content_margin_top = 2.0
	_sb_tab_inactive.content_margin_bottom = 2.0

	_close_btn.pressed.connect(close_shop)
	_tab_shop_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_click")
		_select_left_tab(0)
	)
	_tab_ranch_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_click")
		_select_left_tab(1)
	)
	_apply_left_tab_styles()
	gui_input.connect(_on_backdrop_gui_input)
	_dimmer.gui_input.connect(_on_backdrop_gui_input)
	_confirm_overlay.gui_input.connect(_on_confirm_backdrop_gui_input)
	_confirm_sell_btn.pressed.connect(_on_confirm_sell_pressed)
	_cancel_sell_btn.pressed.connect(_close_confirm_dialog)
	_confirm_overlay.visible = false
	_build_bag_grid()

	InventoryManager.inventory_changed.connect(_refresh_if_open)
	InventoryManager.coins_changed.connect(func(_c: int) -> void: _refresh_if_open())
	IslandManager.animals_changed.connect(_refresh_if_open)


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
	if not visible or _confirm_overlay.visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _panel.get_global_rect().has_point(mb.global_position):
			close_shop()
			get_viewport().set_input_as_handled()


func _on_confirm_backdrop_gui_input(event: InputEvent) -> void:
	if not _confirm_overlay.visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _confirm_panel.get_global_rect().has_point(mb.global_position):
			_close_confirm_dialog()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _confirm_overlay.visible and event.is_action_pressed("pause"):
		_close_confirm_dialog()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("toggle_inventory"):
		close_shop()
		get_viewport().set_input_as_handled()


func open_shop() -> void:
	_close_confirm_dialog()
	if not visible:
		visible = true
		GameManager.push_control_lock()
	_info_label.text = "Mua hạt giống bên trái • Click trái bán x1, Click phải bán cả ô"
	_refresh()


func close_shop() -> void:
	_close_confirm_dialog()
	if not visible:
		return
	visible = false
	GameManager.pop_control_lock()


func _close_confirm_dialog() -> void:
	_pending_mode = ""
	_pending_sell_index = -1
	_pending_buy_item_id = &""
	_pending_animal_species = ""
	_pending_qty = 0
	if _confirm_overlay != null:
		_confirm_overlay.visible = false


func _refresh_if_open() -> void:
	if visible:
		_refresh()


func _build_bag_grid() -> void:
	for child in _bag_grid.get_children():
		child.queue_free()
	_bag_panels.clear()
	_bag_icons.clear()
	_bag_counts.clear()
	_bag_locks.clear()

	for i in range(InventoryManager.BAG_SLOT_COUNT):
		var panel: ShopBagSlotPanel = ShopBagSlotPanel.new()
		panel.slot_index = i
		panel.on_drop_callback = _on_bag_slot_dropped
		panel.custom_minimum_size = SLOT_SIZE
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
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

		var lock_lbl: Label = Label.new()
		lock_lbl.position = Vector2(0, -2)
		lock_lbl.size = Vector2(12, 10)
		lock_lbl.add_theme_font_size_override("font_size", 8)
		lock_lbl.add_theme_color_override("font_color", Color(0.75, 0.24, 0.22, 1.0))
		lock_lbl.add_theme_color_override("font_shadow_color", Color(1.0, 0.96, 0.86, 0.95))
		lock_lbl.add_theme_constant_override("shadow_offset_x", 1)
		lock_lbl.add_theme_constant_override("shadow_offset_y", 1)
		lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_lbl.text = ""
		box.add_child(lock_lbl)

		var cnt_lbl: Label = Label.new()
		cnt_lbl.position = Vector2(6, 11)
		cnt_lbl.size = Vector2(15, 11)
		cnt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt_lbl.add_theme_font_size_override("font_size", 10)
		cnt_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
		cnt_lbl.add_theme_color_override("font_shadow_color", Color(1.0, 0.96, 0.86, 0.9))
		cnt_lbl.add_theme_constant_override("shadow_offset_x", 1)
		cnt_lbl.add_theme_constant_override("shadow_offset_y", 1)
		cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cnt_lbl)

		panel.gui_input.connect(_on_bag_slot_clicked.bind(i))
		panel.mouse_entered.connect(_on_bag_slot_hovered.bind(i))
		panel.mouse_exited.connect(_on_bag_slot_exited.bind(i))

		_bag_grid.add_child(panel)
		_bag_panels.append(panel)
		_bag_icons.append(icon)
		_bag_counts.append(cnt_lbl)
		_bag_locks.append(lock_lbl)


func _refresh() -> void:
	_header_label.text = "Cửa hàng Hạt giống & Giao thương • %d Xu" % InventoryManager.coins
	_refresh_buy_list()
	_refresh_bag_grid()


func _add_buy_section_header(title: String) -> void:
	var hdr: Label = Label.new()
	hdr.add_theme_font_size_override("font_size", 9)
	hdr.add_theme_color_override("font_color", Color(0.36, 0.22, 0.16, 1.0))
	hdr.text = title
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_buy_list.add_child(hdr)


func _add_buy_item_row(data: ItemData) -> void:
	var row_panel: PanelContainer = PanelContainer.new()
	row_panel.add_theme_stylebox_override("panel", _sb_row)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	row_panel.add_child(hbox)

	var icon: TextureRect = TextureRect.new()
	icon.texture = data.icon
	icon.custom_minimum_size = Vector2(16, 16)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(icon)

	var name_lbl: Label = Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 10)
	name_lbl.add_theme_color_override("font_color", Color(0.30, 0.19, 0.16, 1.0))
	name_lbl.text = "%s (%d Xu)" % [data.display_name, data.buy_price]
	name_lbl.clip_text = true
	hbox.add_child(name_lbl)

	var is_single: bool = data.category == ItemData.ItemCategory.TOOL or data.max_stack <= 1
	var btn_1: Button = Button.new()
	btn_1.custom_minimum_size = Vector2(40 if is_single else 28, 18)
	btn_1.add_theme_font_size_override("font_size", 10)
	btn_1.text = "Mua" if is_single else "x1"
	btn_1.disabled = InventoryManager.coins < data.buy_price
	btn_1.pressed.connect(_on_buy_pressed.bind(data.item_id, 1))
	hbox.add_child(btn_1)

	if not is_single:
		var btn_5: Button = Button.new()
		btn_5.custom_minimum_size = Vector2(28, 18)
		btn_5.add_theme_font_size_override("font_size", 10)
		btn_5.text = "x5"
		btn_5.disabled = InventoryManager.coins < (data.buy_price * 5)
		btn_5.pressed.connect(_on_buy_pressed.bind(data.item_id, 5))
		hbox.add_child(btn_5)

	_buy_list.add_child(row_panel)


func _select_left_tab(tab_idx: int) -> void:
	_current_left_tab = clampi(tab_idx, 0, 1)
	_apply_left_tab_styles()
	if _buy_scroll != null:
		_buy_scroll.scroll_vertical = 0
	_refresh_buy_list()


func _apply_left_tab_styles() -> void:
	var btns: Array[Button] = [_tab_shop_btn, _tab_ranch_btn]
	for i in range(btns.size()):
		var active: bool = (i == _current_left_tab)
		btns[i].button_pressed = active
		var sb: StyleBoxTexture = _sb_tab_active if active else _sb_tab_inactive
		btns[i].add_theme_stylebox_override("normal", sb)
		btns[i].add_theme_stylebox_override("hover", sb)
		btns[i].add_theme_stylebox_override("pressed", sb)
		btns[i].add_theme_stylebox_override("hover_pressed", sb)
		btns[i].modulate = Color.WHITE if active else Color(0.90, 0.86, 0.82, 1.0)


func _refresh_buy_list() -> void:
	for child in _buy_list.get_children():
		child.queue_free()

	var max_animals: int = IslandManager.get_max_home_animals()
	_tab_ranch_btn.text = "Thú nuôi (%d/%d)" % [IslandManager.home_animals.size(), max_animals]

	if _current_left_tab == 0:
		var items: Array[ItemData] = InventoryManager.get_buyable_items()
		var seeds: Array[ItemData] = []
		var tools: Array[ItemData] = []
		var others: Array[ItemData] = []
		for data in items:
			if data.category == ItemData.ItemCategory.SEED:
				seeds.append(data)
			elif data.category == ItemData.ItemCategory.TOOL:
				tools.append(data)
			else:
				others.append(data)

		if not seeds.is_empty():
			_add_buy_section_header("— Hạt giống —")
			for data in seeds:
				_add_buy_item_row(data)

		if not tools.is_empty():
			_add_buy_section_header("— Công cụ —")
			for data in tools:
				_add_buy_item_row(data)

		if not others.is_empty():
			_add_buy_section_header("— Vật phẩm khác —")
			for data in others:
				_add_buy_item_row(data)
		return

	# Tab 1: Livestock section (Coop Expansion, Buy Chicken/Cow, Rename Owned Animals)
	_add_buy_section_header("— Chuồng Thú Đảo Nhà (%d/%d) —" % [IslandManager.home_animals.size(), max_animals])

	if not IslandManager.is_coop_expanded():
		var exp_card: PanelContainer = PanelContainer.new()
		exp_card.add_theme_stylebox_override("panel", _sb_row)
		var exp_row: HBoxContainer = HBoxContainer.new()
		exp_row.add_theme_constant_override("separation", 5)
		exp_card.add_child(exp_row)
		var exp_lbl: Label = Label.new()
		exp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		exp_lbl.add_theme_font_size_override("font_size", 9)
		exp_lbl.add_theme_color_override("font_color", Color(0.55, 0.34, 0.12, 1.0))
		exp_lbl.text = "★ Mở rộng Chuồng (6→10 bé) • %d Xu" % IslandManager.COOP_EXPANSION_COST
		exp_row.add_child(exp_lbl)
		var exp_btn: Button = Button.new()
		exp_btn.custom_minimum_size = Vector2(54, 18)
		exp_btn.focus_mode = Control.FOCUS_NONE
		exp_btn.add_theme_font_size_override("font_size", 8)
		exp_btn.text = "Nâng cấp"
		exp_btn.disabled = InventoryManager.coins < IslandManager.COOP_EXPANSION_COST
		exp_btn.pressed.connect(func() -> void:
			var res: Dictionary = IslandManager.buy_coop_expansion()
			_info_label.text = String(res.get("message", ""))
			AudioManager.play_sfx(&"coin" if bool(res.get("ok", false)) else &"error")
			_refresh()
		)
		exp_row.add_child(exp_btn)
		_buy_list.add_child(exp_card)

	var animal_icons: Dictionary = {
		"chicken": preload("res://assets/sprites/animals/animal_chicken.png"),
		"cow": preload("res://assets/sprites/animals/animal_cow.png"),
	}
	var animal_frame_sizes: Dictionary = {
		"chicken": Vector2(32, 32),
		"cow": Vector2(32, 32),
	}
	for sp in ["chicken", "cow"]:
		var spec: Dictionary = IslandManager.ANIMAL_SPECS[sp]
		var price: int = int(spec["price"])
		var full_animals: bool = IslandManager.home_animals.size() >= max_animals

		var a_card: PanelContainer = PanelContainer.new()
		a_card.add_theme_stylebox_override("panel", _sb_row)
		var a_row: HBoxContainer = HBoxContainer.new()
		a_row.add_theme_constant_override("separation", 5)
		a_card.add_child(a_row)

		var a_icon: TextureRect = TextureRect.new()
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = animal_icons[sp] as Texture2D
		var fsize: Vector2 = animal_frame_sizes[sp] as Vector2
		atlas.region = Rect2(Vector2.ZERO, fsize)
		a_icon.texture = atlas
		a_icon.custom_minimum_size = Vector2(18, 18)
		a_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		a_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		a_row.add_child(a_icon)

		var a_lbl: Label = Label.new()
		a_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a_lbl.add_theme_font_size_override("font_size", 9)
		a_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
		a_lbl.text = "%s (%d Xu)" % [String(spec["name"]), price]
		a_row.add_child(a_lbl)

		var a_btn: Button = Button.new()
		a_btn.custom_minimum_size = Vector2(44, 18)
		a_btn.focus_mode = Control.FOCUS_NONE
		a_btn.add_theme_font_size_override("font_size", 8)
		a_btn.text = "Đầy" if full_animals else "Mua"
		a_btn.disabled = full_animals or InventoryManager.coins < price
		var species_key: String = sp
		var confirm_atlas: AtlasTexture = atlas.duplicate() as AtlasTexture
		a_btn.pressed.connect(func() -> void:
			_on_buy_animal_pressed(species_key, confirm_atlas)
		)
		a_row.add_child(a_btn)
		_buy_list.add_child(a_card)

	if not IslandManager.home_animals.is_empty():
		_add_buy_section_header("— Đặt tên vật nuôi —")
		for a_v in IslandManager.home_animals:
			if not (a_v is Dictionary):
				continue
			var ad: Dictionary = a_v as Dictionary
			var a_uid: String = String(ad.get("uid", ""))
			var cur_nm: String = String(ad.get("name", ""))
			var h_val: float = float(ad.get("hearts", 1.0))
			var h_str: String = IslandManager._format_hearts(h_val)

			var r_card: PanelContainer = PanelContainer.new()
			r_card.add_theme_stylebox_override("panel", _sb_row)
			var r_row: HBoxContainer = HBoxContainer.new()
			r_row.add_theme_constant_override("separation", 4)
			r_card.add_child(r_row)

			var h_icon: TextureRect = TextureRect.new()
			h_icon.texture = load("res://assets/ui/icons/icon_heart.png") as Texture2D
			h_icon.custom_minimum_size = Vector2(10, 10)
			h_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			h_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			h_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			h_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			r_row.add_child(h_icon)

			var h_lbl: Label = Label.new()
			h_lbl.add_theme_font_size_override("font_size", 8)
			h_lbl.add_theme_color_override("font_color", Color(0.72, 0.25, 0.36, 1.0))
			h_lbl.text = h_str
			r_row.add_child(h_lbl)

			var name_edit: LineEdit = LineEdit.new()
			name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_edit.max_length = 18
			name_edit.text = cur_nm
			name_edit.add_theme_font_size_override("font_size", 8)
			name_edit.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
			name_edit.add_theme_color_override("caret_color", Color(0.32, 0.20, 0.16, 1.0))
			var edit_sb: StyleBoxFlat = StyleBoxFlat.new()
			edit_sb.bg_color = Color(0.95, 0.90, 0.76, 1.0)
			edit_sb.border_color = Color(0.56, 0.38, 0.36, 0.85)
			edit_sb.set_border_width_all(1)
			edit_sb.set_corner_radius_all(2)
			edit_sb.content_margin_left = 4.0
			edit_sb.content_margin_right = 4.0
			name_edit.add_theme_stylebox_override("normal", edit_sb)
			name_edit.add_theme_stylebox_override("focus", edit_sb)
			r_row.add_child(name_edit)

			var save_nm_btn: Button = Button.new()
			save_nm_btn.custom_minimum_size = Vector2(44, 18)
			save_nm_btn.focus_mode = Control.FOCUS_NONE
			save_nm_btn.add_theme_font_size_override("font_size", 8)
			save_nm_btn.text = "Lưu tên"
			save_nm_btn.pressed.connect(func() -> void:
				var rres: Dictionary = IslandManager.rename_animal(a_uid, name_edit.text)
				_info_label.text = String(rres.get("message", ""))
				AudioManager.play_sfx(&"ui_click" if bool(rres.get("ok", false)) else &"error")
			)
			r_row.add_child(save_nm_btn)
			_buy_list.add_child(r_card)


func _refresh_bag_grid() -> void:
	for i in range(_bag_icons.size()):
		var slot: Dictionary = InventoryManager.bag_slots[i] if i < InventoryManager.bag_slots.size() else {}
		var item_id: StringName = StringName(slot.get("item_id", ""))
		var cnt: int = int(slot.get("count", 0))
		var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
		_bag_icons[i].texture = data.icon if data != null else null
		_bag_counts[i].text = str(cnt) if cnt > 1 else ""
		if data != null:
			var check: Dictionary = InventoryManager.can_sell_slot(i)
			var is_protected: bool = not bool(check.get("allowed", false))
			_bag_locks[i].text = "!" if is_protected else ""
			_bag_icons[i].modulate = Color(0.78, 0.78, 0.82, 0.85) if is_protected else Color.WHITE
		else:
			_bag_locks[i].text = ""
			_bag_icons[i].modulate = Color.WHITE


func _on_buy_pressed(item_id: StringName, count: int) -> void:
	var data: ItemData = InventoryManager.get_item_data(item_id)
	if data == null or data.buy_price <= 0:
		return
	var total_cost: int = data.buy_price * count
	if InventoryManager.coins < total_cost:
		var poor_msg: String = "Không đủ Xu! Cần %d Xu (hiện có %d Xu)." % [total_cost, InventoryManager.coins]
		_info_label.text = poor_msg
		var no_items: Array[StringName] = []
		feedback_emitted.emit(poor_msg, no_items)
		return
	if not InventoryManager.can_add_item(item_id, count):
		var full_msg: String = "Túi đồ đã đầy! Hãy cất bớt đồ trước khi mua."
		_info_label.text = full_msg
		var no_items: Array[StringName] = []
		feedback_emitted.emit(full_msg, no_items)
		return

	_pending_mode = "buy"
	_pending_buy_item_id = item_id
	_pending_qty = count
	_confirm_icon.texture = data.icon
	_confirm_label.text = "Mua x%d %s với giá %d Xu?" % [count, data.display_name, total_cost]
	_confirm_sell_btn.text = "Xác nhận mua"
	_confirm_overlay.visible = true


func _on_buy_animal_pressed(species_key: String, icon_tex: Texture2D) -> void:
	if not IslandManager.ANIMAL_SPECS.has(species_key):
		return
	var spec: Dictionary = IslandManager.ANIMAL_SPECS[species_key]
	var price: int = int(spec["price"])
	var max_animals: int = IslandManager.get_max_home_animals()
	if IslandManager.home_animals.size() >= max_animals:
		var full_msg: String = "Đảo Nhà đã đủ %d vật nuôi rồi!" % max_animals
		_info_label.text = full_msg
		var no_items: Array[StringName] = []
		feedback_emitted.emit(full_msg, no_items)
		return
	if InventoryManager.coins < price:
		var poor_msg: String = "Không đủ Xu! Cần %d Xu (hiện có %d Xu)." % [price, InventoryManager.coins]
		_info_label.text = poor_msg
		var no_items: Array[StringName] = []
		feedback_emitted.emit(poor_msg, no_items)
		return

	_pending_mode = "buy_animal"
	_pending_animal_species = species_key
	_pending_qty = 1
	_confirm_icon.texture = icon_tex
	_confirm_label.text = "Mua %s với giá %d Xu?" % [String(spec["name"]), price]
	_confirm_sell_btn.text = "Xác nhận mua"
	_confirm_overlay.visible = true


func _on_bag_slot_dropped(from_idx: int, to_idx: int) -> void:
	if InventoryManager.swap_or_merge_bag_slots(from_idx, to_idx):
		AudioManager.play_sfx(&"ui_click")
		_refresh_bag_grid()


func _on_bag_slot_clicked(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	var is_left_click: bool = not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	var is_right_click: bool = mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT
	if not is_left_click and not is_right_click:
		return
	if index < 0 or index >= InventoryManager.bag_slots.size():
		return
	var slot: Dictionary = InventoryManager.bag_slots[index]
	if slot.is_empty():
		return

	var check: Dictionary = InventoryManager.can_sell_slot(index)
	if not bool(check.get("allowed", false)):
		var reason: String = String(check.get("reason", "Không thể bán."))
		_info_label.text = reason
		var no_items: Array[StringName] = []
		feedback_emitted.emit(reason, no_items)
		return

	var data: ItemData = check["data"] as ItemData
	var sell_qty: int = int(slot.get("count", 1)) if mb.button_index == MOUSE_BUTTON_RIGHT else 1
	var total_earn: int = sell_qty * data.sell_price
	_pending_mode = "sell"
	_pending_sell_index = index
	_pending_qty = sell_qty
	_confirm_icon.texture = data.icon
	_confirm_label.text = "Bán x%d %s với giá +%d Xu?" % [sell_qty, data.display_name, total_earn]
	_confirm_sell_btn.text = "Xác nhận bán"
	_confirm_overlay.visible = true


func _on_confirm_sell_pressed() -> void:
	var mode: String = _pending_mode
	var idx: int = _pending_sell_index
	var buy_id: StringName = _pending_buy_item_id
	var animal_sp: String = _pending_animal_species
	var qty: int = _pending_qty
	_close_confirm_dialog()
	if qty <= 0:
		return

	if mode == "buy_animal":
		if animal_sp.is_empty():
			return
		var a_res: Dictionary = IslandManager.buy_animal(animal_sp)
		var a_msg: String = String(a_res.get("message", ""))
		_info_label.text = a_msg
		if bool(a_res.get("ok", false)):
			AudioManager.play_sfx(&"coin")
		else:
			AudioManager.play_sfx(&"error")
		var empty_ids: Array[StringName] = []
		feedback_emitted.emit(a_msg, empty_ids)
		_refresh()
		return

	if mode == "buy":
		if buy_id == &"":
			return
		var buy_res: Dictionary = InventoryManager.buy_item(buy_id, qty)
		var buy_msg: String = String(buy_res.get("message", ""))
		_info_label.text = buy_msg
		if bool(buy_res.get("ok", false)):
			AudioManager.play_sfx(&"coin")
			var gained: Array[StringName] = [buy_id]
			feedback_emitted.emit(buy_msg, gained)
		else:
			AudioManager.play_sfx(&"error")
			var no_items: Array[StringName] = []
			feedback_emitted.emit(buy_msg, no_items)
		_refresh()
		return

	if mode == "sell" and idx >= 0:
		var res: Dictionary = InventoryManager.sell_from_bag(idx, qty)
		var msg: String = String(res.get("message", ""))
		_info_label.text = msg
		if bool(res.get("ok", false)):
			AudioManager.play_sfx(&"coin")
			var sold_id: StringName = StringName(res.get("item_id", &""))
			var items: Array[StringName] = []
			if sold_id != &"":
				items.append(sold_id)
			feedback_emitted.emit(msg, items)
		else:
			AudioManager.play_sfx(&"error")
			var no_items: Array[StringName] = []
			feedback_emitted.emit(msg, no_items)
		_refresh()


func _on_bag_slot_hovered(index: int) -> void:
	if index < 0 or index >= InventoryManager.bag_slots.size():
		return
	_bag_panels[index].add_theme_stylebox_override("panel", _sb_hover)
	var slot: Dictionary = InventoryManager.bag_slots[index]
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
	if data == null:
		_info_label.text = "Ô trống"
		return
	var check: Dictionary = InventoryManager.can_sell_slot(index)
	if not bool(check.get("allowed", false)):
		_info_label.text = "%s • %s" % [data.display_name, String(check.get("reason", "Không thể bán"))]
		return
	var cnt: int = int(slot.get("count", 0))
	_info_label.text = "%s (x%d) • Bán: %d Xu/cái (Trái: x1, Phải: +%d Xu)" % [
		data.display_name,
		cnt,
		data.sell_price,
		data.sell_price * cnt,
	]


func _on_bag_slot_exited(index: int) -> void:
	if index >= 0 and index < _bag_panels.size():
		_bag_panels[index].add_theme_stylebox_override("panel", _sb_normal)
