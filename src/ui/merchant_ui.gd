class_name MerchantUI
extends Control
## Cozy Sprout Lands UI for Visiting Sky Merchant Pip:
## Tab 0: Rare & specialty goods (limited stock per visit)
## Tab 1: Sky Orders (3 high-value delivery requests at 1.6x base sell price)

signal feedback_emitted(message: String)
signal gift_pip_requested()

const SLOT_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const TAB_TEX_ACTIVE: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const TAB_TEX_INACTIVE: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const MERCHANT_PORTRAIT_TEX: Texture2D = preload("res://assets/sprites/npc/sky_merchant_portrait.png")
const COIN_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_coin.png")

@onready var _dimmer: ColorRect = $Dimmer
@onready var _panel: PanelContainer = $Center/Panel
@onready var _portrait: TextureRect = $Center/Panel/VBox/Header/PortraitFrame/PortraitTex
@onready var _coins_label: Label = $Center/Panel/VBox/Header/CoinsRow/CoinsLabel
@onready var _close_btn: Button = $Center/Panel/VBox/Header/CloseButton
@onready var _greeting_label: Label = $Center/Panel/VBox/GreetingLabel
@onready var _tab_goods_btn: Button = $Center/Panel/VBox/TabRow/TabGoodsBtn
@onready var _tab_orders_btn: Button = $Center/Panel/VBox/TabRow/TabOrdersBtn
@onready var _list_box: VBoxContainer = $Center/Panel/VBox/Scroll/ListBox
@onready var _status_label: Label = $Center/Panel/VBox/StatusLabel

var _current_tab: int = 0
var _sb_card: StyleBoxTexture = null
var _sb_tab_active: StyleBoxTexture = null
var _sb_tab_inactive: StyleBoxTexture = null


func _ready() -> void:
	visible = false
	_sb_card = _make_box(SLOT_TEX_NORMAL, 4.0, 4.0, 5.0, 4.0)
	_sb_tab_active = _make_box(TAB_TEX_ACTIVE, 5.0, 5.0, 4.0, 3.0)
	_sb_tab_inactive = _make_box(TAB_TEX_INACTIVE, 5.0, 5.0, 5.0, 3.0)

	_portrait.texture = MERCHANT_PORTRAIT_TEX

	_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gui_input.connect(_on_backdrop_gui_input)

	_close_btn.pressed.connect(close_merchant)
	_tab_goods_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_click")
		_select_tab(0)
	)
	_tab_orders_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_click")
		_select_tab(1)
	)
	var tab_row: HBoxContainer = _tab_orders_btn.get_parent() as HBoxContainer
	if tab_row != null:
		var gift_btn: Button = Button.new()
		gift_btn.text = "Tình Bạn"
		gift_btn.custom_minimum_size = Vector2(78, 24)
		gift_btn.add_theme_font_size_override("font_size", 10)
		gift_btn.pressed.connect(func() -> void:
			close_merchant()
			gift_pip_requested.emit()
		)
		tab_row.add_child(gift_btn)

	InventoryManager.coins_changed.connect(func(_c: int) -> void:
		if visible:
			_refresh()
	)
	InventoryManager.inventory_changed.connect(func() -> void:
		if visible:
			_refresh()
	)
	IslandManager.merchant_state_changed.connect(func() -> void:
		if visible:
			_refresh()
	)


func _make_box(tex: Texture2D, mh: float, mt: float, mb: float, cm: float) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = mh
	sb.texture_margin_top = mt
	sb.texture_margin_right = mh
	sb.texture_margin_bottom = mb
	sb.content_margin_left = cm
	sb.content_margin_top = cm
	sb.content_margin_right = cm
	sb.content_margin_bottom = cm
	return sb


func open_merchant() -> void:
	if visible or GameManager.is_control_locked():
		return
	IslandManager.ensure_merchant_stock_for_day(TimeManager.day)
	visible = true
	GameManager.push_control_lock()
	_status_label.text = ""
	_select_tab(0)


func close_merchant() -> void:
	if not visible:
		return
	visible = false
	GameManager.pop_control_lock()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("toggle_inventory"):
		close_merchant()
		get_viewport().set_input_as_handled()


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if not _panel.get_global_rect().has_point(mb.global_position):
				close_merchant()
				get_viewport().set_input_as_handled()


func _select_tab(tab_idx: int) -> void:
	_current_tab = clampi(tab_idx, 0, 1)
	var btns: Array[Button] = [_tab_goods_btn, _tab_orders_btn]
	for i in range(btns.size()):
		var active: bool = (i == _current_tab)
		btns[i].button_pressed = active
		var sb: StyleBoxTexture = _sb_tab_active if active else _sb_tab_inactive
		btns[i].add_theme_stylebox_override("normal", sb)
		btns[i].add_theme_stylebox_override("hover", sb)
		btns[i].add_theme_stylebox_override("pressed", sb)
		btns[i].add_theme_stylebox_override("hover_pressed", sb)
	_refresh()


func _refresh() -> void:
	_coins_label.text = "%d" % InventoryManager.coins
	var next_day: int = IslandManager.get_next_merchant_day(TimeManager.day)
	if IslandManager.is_season_festival_day(TimeManager.day):
		_greeting_label.text = "\"★ PHIÊN CHỢ MÂY CUỐI MÙA! Đơn hàng hôm nay thưởng x2.0 Xu — tối 19:00 nhớ ngắm Mưa Sao Băng nhé!\""
	else:
		_greeting_label.text = "\"Chào cháu! Bác vừa chở hàng hiếm từ mây xa về đây — chuyến sau bác ghé vào Ngày %d!\"" % next_day

	for child in _list_box.get_children():
		child.queue_free()

	if _current_tab == 0:
		_build_goods_list()
	else:
		_build_orders_list()


func _build_goods_list() -> void:
	for i in range(IslandManager.merchant_offers.size()):
		var offer: Dictionary = IslandManager.merchant_offers[i]
		var item_id: StringName = StringName(String(offer.get("item_id", "")))
		var data: ItemData = InventoryManager.get_item_data(item_id)
		var price: int = int(offer.get("price", 0))
		var stock: int = int(offer.get("stock", 0))
		var max_stock: int = int(offer.get("max_stock", 1))
		var tag: String = String(offer.get("tag", "Hàng hiếm"))

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _sb_card)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var icon: TextureRect = TextureRect.new()
		icon.texture = data.icon if data != null else null
		icon.custom_minimum_size = Vector2(18, 18)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		var info_col: VBoxContainer = VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 1)
		row.add_child(info_col)

		var name_lbl: Label = Label.new()
		name_lbl.add_theme_font_size_override("font_size", 10)
		name_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
		name_lbl.text = data.display_name if data != null else String(item_id)
		info_col.add_child(name_lbl)

		var sub_lbl: Label = Label.new()
		sub_lbl.add_theme_font_size_override("font_size", 8)
		sub_lbl.add_theme_color_override("font_color", Color(0.45, 0.30, 0.22, 1.0))
		sub_lbl.text = "%s • Còn: %d/%d" % [tag, stock, max_stock]
		info_col.add_child(sub_lbl)

		var buy_btn: Button = Button.new()
		buy_btn.custom_minimum_size = Vector2(68, 22)
		buy_btn.focus_mode = Control.FOCUS_NONE
		buy_btn.add_theme_font_size_override("font_size", 9)
		if stock <= 0:
			buy_btn.text = "Hết hàng"
			buy_btn.disabled = true
		else:
			buy_btn.text = "%d Xu" % price
			buy_btn.disabled = InventoryManager.coins < price
		var offer_idx: int = i
		buy_btn.pressed.connect(func() -> void:
			var res: Dictionary = IslandManager.buy_merchant_offer(offer_idx)
			var msg: String = String(res.get("message", ""))
			_status_label.text = msg
			if bool(res.get("ok", false)):
				AudioManager.play_sfx(&"coin")
				feedback_emitted.emit(msg)
			else:
				AudioManager.play_sfx(&"error")
			_refresh()
		)
		row.add_child(buy_btn)
		_list_box.add_child(card)


func _build_orders_list() -> void:
	for i in range(IslandManager.merchant_orders.size()):
		var order: Dictionary = IslandManager.merchant_orders[i]
		var item_id: StringName = StringName(String(order.get("item_id", "")))
		var data: ItemData = InventoryManager.get_item_data(item_id)
		var qty: int = int(order.get("quantity", 1))
		var reward: int = int(order.get("reward_coins", 25))
		var completed: bool = bool(order.get("completed", false))
		var have: int = InventoryManager.count_item(item_id)

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _sb_card)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var icon: TextureRect = TextureRect.new()
		icon.texture = data.icon if data != null else null
		icon.custom_minimum_size = Vector2(18, 18)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		var info_col: VBoxContainer = VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 1)
		row.add_child(info_col)

		var name_lbl: Label = Label.new()
		name_lbl.add_theme_font_size_override("font_size", 10)
		name_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
		var nm: String = data.display_name if data != null else String(item_id)
		name_lbl.text = "Giao %s x%d" % [nm, qty]
		info_col.add_child(name_lbl)

		var sub_lbl: Label = Label.new()
		sub_lbl.add_theme_font_size_override("font_size", 8)
		sub_lbl.add_theme_color_override("font_color", Color(0.20, 0.48, 0.24, 1.0) if (completed or have >= qty) else Color(0.58, 0.30, 0.22, 1.0))
		sub_lbl.text = "Hoàn thành! (+%d Xu)" % reward if completed else "Trong túi: %d / %d • Thưởng: +%d Xu" % [have, qty, reward]
		info_col.add_child(sub_lbl)

		var deliver_btn: Button = Button.new()
		deliver_btn.custom_minimum_size = Vector2(68, 22)
		deliver_btn.focus_mode = Control.FOCUS_NONE
		deliver_btn.add_theme_font_size_override("font_size", 9)
		if completed:
			deliver_btn.text = "Đã giao"
			deliver_btn.disabled = true
		else:
			deliver_btn.text = "Giao hàng"
			deliver_btn.disabled = have < qty
		var order_idx: int = i
		deliver_btn.pressed.connect(func() -> void:
			var res: Dictionary = IslandManager.fulfill_merchant_order(order_idx)
			var msg: String = String(res.get("message", ""))
			_status_label.text = msg
			if bool(res.get("ok", false)):
				AudioManager.play_sfx(&"coin")
				feedback_emitted.emit(msg)
			else:
				AudioManager.play_sfx(&"error")
			_refresh()
		)
		row.add_child(deliver_btn)
		_list_box.add_child(card)
