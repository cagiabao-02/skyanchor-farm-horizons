class_name NightMarketUI
extends Control
## P22 Floating Night Market & Sky Lantern Release UI (368x230 centered Sprout Lands modal).
## Tab 0: Rare Night Market Goods • Tab 1: Sky Lantern Release Ceremony (choose color & 3-day wish buff).

signal closed()
signal feedback_emitted(message: String, item_ids: Array[StringName])
signal lantern_released(color_key: String)

const PANEL_WOOD_TEX: Texture2D = preload("res://assets/ui/panels/panel_wood_main.png")
const BTN_LIGHT_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const BTN_MED_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const CLOSE_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_close_x.tres")

var _tab_index: int = 0
var _selected_color: String = "gold"
var _selected_wish: StringName = &"harvest"
var _title_lbl: Label = null
var _tab_shop_btn: Button = null
var _tab_lantern_btn: Button = null
var _content_box: VBoxContainer = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.06, 0.08, 0.16, 0.58)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			close_menu()
	)
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(368, 232)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _make_tex_style(PANEL_WOOD_TEX, 8, 8))
	center.add_child(panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 5)
	panel.add_child(root_vb)

	# Header
	var header: HBoxContainer = HBoxContainer.new()
	root_vb.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 10)
	_title_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
	header.add_child(_title_lbl)

	var close_btn: Button = Button.new()
	close_btn.icon = CLOSE_ICON_TEX
	close_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_btn.custom_minimum_size = Vector2(22, 22)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_color_override("icon_normal_color", Color(0.38, 0.18, 0.16, 1.0))
	close_btn.add_theme_color_override("icon_hover_color", Color(0.55, 0.16, 0.14, 1.0))
	close_btn.add_theme_color_override("icon_pressed_color", Color(0.45, 0.14, 0.12, 1.0))
	close_btn.pressed.connect(close_menu)
	header.add_child(close_btn)

	# Tabs
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	root_vb.add_child(tab_row)

	_tab_shop_btn = Button.new()
	_tab_shop_btn.text = "Sạp Đồ Hiếm Đêm"
	_tab_shop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_shop_btn.custom_minimum_size = Vector2(0, 22)
	_style_button(_tab_shop_btn, 9)
	_tab_shop_btn.pressed.connect(func() -> void:
		_tab_index = 0
		AudioManager.play_sfx(&"ui_click")
		_refresh()
	)
	tab_row.add_child(_tab_shop_btn)

	_tab_lantern_btn = Button.new()
	_tab_lantern_btn.text = "Thả Đèn Trời (Buff 3 Ngày)"
	_tab_lantern_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_lantern_btn.custom_minimum_size = Vector2(0, 22)
	_style_button(_tab_lantern_btn, 9)
	_tab_lantern_btn.pressed.connect(func() -> void:
		_tab_index = 1
		AudioManager.play_sfx(&"ui_click")
		_refresh()
	)
	tab_row.add_child(_tab_lantern_btn)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 5)
	scroll.add_child(_content_box)


func open_menu(default_tab: int = 0) -> void:
	_tab_index = clampi(default_tab, 0, 1)
	_refresh()
	if not visible:
		visible = true
		GameManager.push_control_lock()
	AudioManager.play_sfx(&"ui_click")


func close_menu() -> void:
	if visible:
		visible = false
		GameManager.pop_control_lock()
		closed.emit()


func _refresh() -> void:
	_title_lbl.text = "Đoàn Tàu Bay Chợ Đêm • %d Xu" % InventoryManager.coins
	_tab_shop_btn.text = "[Sạp Đồ Hiếm Đêm]" if _tab_index == 0 else "Sạp Đồ Hiếm Đêm"
	_tab_lantern_btn.text = "[Thả Đèn Trời • Buff 3 Ngày]" if _tab_index == 1 else "Thả Đèn Trời • Buff 3 Ngày"

	for c in _content_box.get_children():
		c.queue_free()

	if _tab_index == 0:
		_populate_shop()
	else:
		_populate_lanterns()


func _populate_shop() -> void:
	for entry in IslandManager.NIGHT_MARKET_OFFERS:
		var item_id: StringName = StringName(entry["item_id"])
		var price: int = int(entry["price"])
		var data: ItemData = InventoryManager.get_item_data(item_id)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_content_box.add_child(row)

		var ico: TextureRect = TextureRect.new()
		ico.texture = data.icon if data != null else null
		ico.custom_minimum_size = Vector2(22, 22)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(ico)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(vb)

		var nm: Label = Label.new()
		nm.text = data.display_name if data != null else String(item_id)
		nm.add_theme_font_size_override("font_size", 9)
		nm.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
		vb.add_child(nm)

		var desc: Label = Label.new()
		desc.text = String(entry.get("desc", ""))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 8)
		desc.add_theme_color_override("font_color", Color(0.42, 0.28, 0.20, 1.0))
		vb.add_child(desc)

		var btn: Button = Button.new()
		btn.text = "%d Xu" % price
		btn.custom_minimum_size = Vector2(64, 22)
		btn.disabled = InventoryManager.coins < price
		_style_button(btn, 8)
		btn.pressed.connect(func() -> void:
			var res: Dictionary = IslandManager.buy_night_market_item(item_id)
			var ok: bool = bool(res.get("ok", false))
			AudioManager.play_sfx(&"coin" if ok else &"error")
			var ids: Array[StringName] = []
			if ok:
				ids.append(item_id)
			feedback_emitted.emit(String(res.get("message", "")), ids)
			_refresh()
		)
		row.add_child(btn)


func _populate_lanterns() -> void:
	var active_wish: StringName = IslandManager.get_active_lantern_wish()
	if active_wish != &"":
		var aspec: Dictionary = IslandManager.LANTERN_WISH_SPECS.get(active_wish, {}) as Dictionary
		var active_lbl: Label = Label.new()
		active_lbl.text = "★ Đang có Chúc Phúc: %s (còn %d ngày)" % [
			String(aspec.get("name", String(active_wish))),
			IslandManager.get_lantern_wish_days_left(),
		]
		active_lbl.add_theme_font_size_override("font_size", 9)
		active_lbl.add_theme_color_override("font_color", Color(0.18, 0.46, 0.26, 1.0))
		_content_box.add_child(active_lbl)

	# Color selector row
	var col_lbl: Label = Label.new()
	col_lbl.text = "1. Chọn màu Đèn Trời:"
	col_lbl.add_theme_font_size_override("font_size", 9)
	col_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
	_content_box.add_child(col_lbl)

	var col_row: HBoxContainer = HBoxContainer.new()
	col_row.add_theme_constant_override("separation", 6)
	_content_box.add_child(col_row)

	for ck in ["gold", "sakura", "aurora"]:
		var cspec: Dictionary = IslandManager.LANTERN_COLOR_SPECS[ck] as Dictionary
		var cbtn: Button = Button.new()
		var cname: String = String(cspec.get("name", ck))
		cbtn.text = ("[%s]" % cname) if ck == _selected_color else cname
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.custom_minimum_size = Vector2(0, 20)
		_style_button(cbtn, 8)
		cbtn.pressed.connect(func() -> void:
			_selected_color = ck
			AudioManager.play_sfx(&"ui_click")
			_refresh()
		)
		col_row.add_child(cbtn)

	# Wish selector
	var wish_lbl: Label = Label.new()
	wish_lbl.text = "2. Chọn Điều Ước Chúc Phúc (hiệu lực 3 ngày):"
	wish_lbl.add_theme_font_size_override("font_size", 9)
	wish_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
	_content_box.add_child(wish_lbl)

	for wk in [&"harvest", &"fortune", &"treasure"]:
		var wspec: Dictionary = IslandManager.LANTERN_WISH_SPECS[wk] as Dictionary
		var wbtn: Button = Button.new()
		var wname: String = String(wspec.get("name", String(wk)))
		var prefix: String = "★ " if wk == _selected_wish else "○ "
		wbtn.text = "%s%s — %s" % [prefix, wname, String(wspec.get("desc", ""))]
		wbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		wbtn.custom_minimum_size = Vector2(0, 22)
		_style_button(wbtn, 8)
		wbtn.pressed.connect(func() -> void:
			_selected_wish = wk
			AudioManager.play_sfx(&"ui_click")
			_refresh()
		)
		_content_box.add_child(wbtn)

	# Release button
	var rel_btn: Button = Button.new()
	rel_btn.text = "★ Thả Đèn Trời Lên Bầu Trời Sao! (-%d Xu)" % IslandManager.LANTERN_RELEASE_COST
	rel_btn.custom_minimum_size = Vector2(0, 26)
	rel_btn.disabled = InventoryManager.coins < IslandManager.LANTERN_RELEASE_COST
	_style_button(rel_btn, 9)
	rel_btn.pressed.connect(_on_release_pressed)
	_content_box.add_child(rel_btn)


func _on_release_pressed() -> void:
	var res: Dictionary = IslandManager.release_sky_lantern(_selected_wish, _selected_color)
	var ok: bool = bool(res.get("ok", false))
	AudioManager.play_sfx(&"pickup" if ok else &"error")
	var empty_ids: Array[StringName] = []
	feedback_emitted.emit(String(res.get("message", "")), empty_ids)
	if ok:
		var chosen_col: String = String(res.get("color_key", _selected_color))
		close_menu()
		lantern_released.emit(chosen_col)
	else:
		_refresh()


func _make_tex_style(tex: Texture2D, margin: int, pad: int) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _style_button(btn: Button, font_sz: int) -> void:
	btn.add_theme_stylebox_override("normal", _make_tex_style(BTN_LIGHT_TEX, 5, 3))
	btn.add_theme_stylebox_override("hover", _make_tex_style(BTN_LIGHT_TEX, 5, 3))
	btn.add_theme_stylebox_override("pressed", _make_tex_style(BTN_MED_TEX, 5, 3))
	btn.add_theme_stylebox_override("disabled", _make_tex_style(BTN_MED_TEX, 5, 3))
	btn.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(0.18, 0.10, 0.06, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.48, 0.38, 0.32, 0.85))
	btn.add_theme_font_size_override("font_size", font_sz)
