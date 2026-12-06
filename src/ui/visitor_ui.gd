class_name VisitorUI
extends Control
## P19 Sky Port Visitor UI for Lumi (Cloud Painter), Bram (Sky Blacksmith),
## and Friendship / Gifting (0-5 Hearts) for Pip, Tí Mây, Lumi, and Bram.

signal closed()
signal feedback_emitted(message: String, item_ids: Array[StringName])

const PANEL_WOOD_TEX: Texture2D = preload("res://assets/ui/panels/panel_wood_main.png")
const BTN_CREAM_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const BTN_CREAM_PRESSED_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const ICON_HEART_TEX: Texture2D = preload("res://assets/ui/icons/icon_heart.png")
const ICON_CHECK_TEX: Texture2D = preload("res://assets/ui/icons/icon_check_pixel.png")
const CLOSE_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_close_x.tres")

var _npc_id: StringName = &"lumi"
var _portrait_rect: TextureRect = null
var _title_lbl: Label = null
var _hearts_box: HBoxContainer = null
var _hearts_text_lbl: Label = null
var _dialogue_lbl: Label = null
var _gift_btn: Button = null
var _keepsake_btn: Button = null
var _service_box: VBoxContainer = null
var _service_title_lbl: Label = null
var _panel: PanelContainer = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.08, 0.10, 0.16, 0.52)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			close_menu()
	)
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(340, 215)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _make_tex_style(PANEL_WOOD_TEX, 8, 8))
	center.add_child(_panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 5)
	_panel.add_child(root_vb)

	# Header Row: Portrait + Name/Hearts + Close Button
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root_vb.add_child(header)

	_portrait_rect = TextureRect.new()
	_portrait_rect.custom_minimum_size = Vector2(32, 32)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	header.add_child(_portrait_rect)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 2)
	header.add_child(info_vb)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 11)
	_title_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
	info_vb.add_child(_title_lbl)

	var heart_row: HBoxContainer = HBoxContainer.new()
	heart_row.add_theme_constant_override("separation", 3)
	info_vb.add_child(heart_row)

	_hearts_box = HBoxContainer.new()
	_hearts_box.add_theme_constant_override("separation", 1)
	heart_row.add_child(_hearts_box)

	_hearts_text_lbl = Label.new()
	_hearts_text_lbl.add_theme_font_size_override("font_size", 8)
	_hearts_text_lbl.add_theme_color_override("font_color", Color(0.42, 0.25, 0.18, 1.0))
	heart_row.add_child(_hearts_text_lbl)

	var close_btn: Button = Button.new()
	close_btn.icon = CLOSE_ICON_TEX
	close_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_btn.custom_minimum_size = Vector2(22, 22)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close_btn.add_theme_color_override("icon_normal_color", Color(0.38, 0.18, 0.16, 1.0))
	close_btn.add_theme_color_override("icon_hover_color", Color(0.55, 0.16, 0.14, 1.0))
	close_btn.add_theme_color_override("icon_pressed_color", Color(0.45, 0.14, 0.12, 1.0))
	close_btn.pressed.connect(close_menu)
	header.add_child(close_btn)

	# Dialogue Box
	_dialogue_lbl = Label.new()
	_dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_lbl.custom_minimum_size = Vector2(316, 0)
	_dialogue_lbl.add_theme_font_size_override("font_size", 9)
	_dialogue_lbl.add_theme_color_override("font_color", Color(0.32, 0.20, 0.14, 1.0))
	root_vb.add_child(_dialogue_lbl)

	# Gift & Keepsake Row
	var gift_row: HBoxContainer = HBoxContainer.new()
	gift_row.add_theme_constant_override("separation", 6)
	root_vb.add_child(gift_row)

	_gift_btn = Button.new()
	_gift_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gift_btn.custom_minimum_size = Vector2(0, 22)
	_style_button(_gift_btn)
	_gift_btn.pressed.connect(_on_gift_pressed)
	gift_row.add_child(_gift_btn)

	_keepsake_btn = Button.new()
	_keepsake_btn.text = "Nhận Quà 5 Tim!"
	_keepsake_btn.custom_minimum_size = Vector2(96, 22)
	_keepsake_btn.visible = false
	_style_button(_keepsake_btn)
	_keepsake_btn.pressed.connect(_on_keepsake_pressed)
	gift_row.add_child(_keepsake_btn)

	# Service Title + Scroll List
	_service_title_lbl = Label.new()
	_service_title_lbl.add_theme_font_size_override("font_size", 9)
	_service_title_lbl.add_theme_color_override("font_color", Color(0.30, 0.18, 0.12, 1.0))
	root_vb.add_child(_service_title_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	_service_box = VBoxContainer.new()
	_service_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_service_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_service_box)


func open_for_npc(npc_id: StringName) -> void:
	_npc_id = npc_id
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
	var spec: Dictionary = IslandManager.get_npc_spec(_npc_id)
	_title_lbl.text = String(spec.get("name", String(_npc_id)))
	var p_path: String = String(spec.get("portrait", ""))
	if not p_path.is_empty() and ResourceLoader.exists(p_path):
		_portrait_rect.texture = load(p_path) as Texture2D
	else:
		_portrait_rect.texture = null

	# Hearts bar (0..5)
	for c in _hearts_box.get_children():
		c.queue_free()
	var hearts: int = IslandManager.get_npc_hearts(_npc_id)
	for i in range(IslandManager.MAX_FRIENDSHIP_HEARTS):
		var hr: TextureRect = TextureRect.new()
		hr.texture = ICON_HEART_TEX
		hr.custom_minimum_size = Vector2(10, 10)
		hr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hr.modulate = Color(1.0, 1.0, 1.0, 1.0) if i < hearts else Color(0.55, 0.45, 0.42, 0.45)
		_hearts_box.add_child(hr)

	var perk_str: String = " • Giảm giá 15%!" if IslandManager.has_npc_discount(_npc_id) else " (3 Tim: -15% giá • 5 Tim: Quà Kỷ Niệm)"
	_hearts_text_lbl.text = "%d/%d Tim%s" % [hearts, IslandManager.MAX_FRIENDSHIP_HEARTS, perk_str]
	_dialogue_lbl.text = "\"%s\"" % IslandManager.get_npc_dialogue(_npc_id)

	# Gift button state
	var gifted: bool = IslandManager.has_gifted_npc_today(_npc_id)
	var sel_id: StringName = InventoryManager.get_selected_hotbar_item_id()
	var sel_data: ItemData = InventoryManager.get_item_data(sel_id) if sel_id != &"" else null
	var can_gift_sel: bool = (
		not gifted
		and sel_data != null
		and sel_data.category != ItemData.ItemCategory.TOOL
		and not sel_data.is_protected_from_sell
	)
	if gifted:
		_gift_btn.text = "Đã tặng quà hôm nay (1 món/ngày)"
		_gift_btn.disabled = true
	elif can_gift_sel:
		_gift_btn.text = "Tặng Quà đang cầm: %s" % sel_data.display_name
		_gift_btn.disabled = false
	else:
		_gift_btn.text = "Cầm nông sản/khoáng sản trên Hotbar để tặng quà"
		_gift_btn.disabled = true

	_keepsake_btn.visible = hearts >= IslandManager.MAX_FRIENDSHIP_HEARTS and not IslandManager.is_keepsake_claimed(_npc_id)

	# Service content
	for c in _service_box.get_children():
		c.queue_free()

	if _npc_id == &"lumi":
		_service_title_lbl.text = "Tranh & Nội Thất Độc Quyền Của Lumi (Xu hiện có: %d)" % InventoryManager.coins
		_populate_lumi_shop()
	elif _npc_id == &"bram":
		_service_title_lbl.text = "Khảm Bùa Công Cụ Cổ Ngữ (Xu hiện có: %d)" % InventoryManager.coins
		_populate_bram_enchants()
	else:
		_service_title_lbl.text = "Quyền lợi Tình Bạn (0–5 Tim)"
		_populate_friendship_info()


func _populate_lumi_shop() -> void:
	for entry in IslandManager.LUMI_SHOP_OFFERS:
		var item_id: StringName = StringName(entry["item_id"])
		var base_price: int = int(entry["base_price"])
		var price: int = IslandManager.get_discounted_price(&"lumi", base_price)
		var data: ItemData = InventoryManager.get_item_data(item_id)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_service_box.add_child(row)

		var ico: TextureRect = TextureRect.new()
		ico.texture = data.icon if data != null else null
		ico.custom_minimum_size = Vector2(20, 20)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(ico)

		var txt_vb: VBoxContainer = VBoxContainer.new()
		txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(txt_vb)

		var nm_lbl: Label = Label.new()
		nm_lbl.text = data.display_name if data != null else String(item_id)
		nm_lbl.add_theme_font_size_override("font_size", 9)
		nm_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
		txt_vb.add_child(nm_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = String(entry.get("desc", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 8)
		desc_lbl.add_theme_color_override("font_color", Color(0.42, 0.28, 0.20, 1.0))
		txt_vb.add_child(desc_lbl)

		var buy_btn: Button = Button.new()
		buy_btn.text = "%d Xu" % price
		buy_btn.custom_minimum_size = Vector2(62, 22)
		buy_btn.disabled = InventoryManager.coins < price
		_style_button(buy_btn)
		buy_btn.pressed.connect(func() -> void: _on_buy_lumi_item(item_id))
		row.add_child(buy_btn)


func _populate_bram_enchants() -> void:
	for enc_key in [&"durable", &"bountiful", &"swift"]:
		var spec: Dictionary = IslandManager.TOOL_ENCHANTMENT_SPECS[enc_key] as Dictionary
		var owned: bool = IslandManager.has_tool_enchantment(enc_key)
		var chk: Dictionary = IslandManager.can_enchant_tools(enc_key)
		var coin_cost: int = IslandManager.get_discounted_price(&"bram", int(spec.get("coins", 0)))

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_service_box.add_child(row)

		var txt_vb: VBoxContainer = VBoxContainer.new()
		txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(txt_vb)

		var nm_lbl: Label = Label.new()
		nm_lbl.text = String(spec.get("name", String(enc_key)))
		nm_lbl.add_theme_font_size_override("font_size", 9)
		nm_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
		txt_vb.add_child(nm_lbl)

		var mat_parts: Array[String] = ["%d Xu" % coin_cost]
		var mats: Array = spec.get("materials", []) as Array
		for m in mats:
			var mid: StringName = StringName(m["item_id"])
			var need: int = int(m["count"])
			var have: int = InventoryManager.count_item(mid)
			var md: ItemData = InventoryManager.get_item_data(mid)
			var mnm: String = md.display_name if md != null else String(mid)
			mat_parts.append("%s %d/%d" % [mnm, have, need])

		var desc_lbl: Label = Label.new()
		desc_lbl.text = "%s\nNguyên liệu: %s" % [String(spec.get("desc", "")), " • ".join(mat_parts)]
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 8)
		desc_lbl.add_theme_color_override("font_color", Color(0.42, 0.28, 0.20, 1.0))
		txt_vb.add_child(desc_lbl)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(74, 24)
		_style_button(btn)
		if owned:
			btn.text = "Đã Khảm"
			btn.icon = ICON_CHECK_TEX
			btn.disabled = true
		else:
			btn.text = "Khảm Bùa"
			btn.disabled = not bool(chk.get("ok", false))
			btn.pressed.connect(func() -> void: _on_enchant_pressed(enc_key))
		row.add_child(btn)


func _populate_friendship_info() -> void:
	var spec: Dictionary = IslandManager.get_npc_spec(_npc_id)
	var fav_names: Array[String] = []
	var favs: Array = spec.get("favorite_items", []) as Array
	for f in favs:
		var fd: ItemData = InventoryManager.get_item_data(StringName(f))
		if fd != null:
			fav_names.append(fd.display_name)
	var lbl: Label = Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", Color(0.34, 0.22, 0.15, 1.0))
	lbl.text = (
		"• Mốc 3 Tim: Giảm giá 15% & mở khóa lời thoại thân thiết.\n"
		+ "• Mốc 5 Tim: Nhận Quà Kỷ Niệm độc quyền trưng bày trong Nhà Trên Mây.\n"
		+ "• Món yêu thích (+2 Tim): %s." % (", ".join(fav_names) if not fav_names.is_empty() else "Nông sản & đặc sản mây")
	)
	_service_box.add_child(lbl)


func _on_gift_pressed() -> void:
	var sel_id: StringName = InventoryManager.get_selected_hotbar_item_id()
	var res: Dictionary = IslandManager.give_gift_to_npc(_npc_id, sel_id)
	var ok: bool = bool(res.get("ok", false))
	AudioManager.play_sfx(&"pickup" if ok else &"error")
	var ids: Array[StringName] = res.get("item_ids", []) as Array[StringName]
	feedback_emitted.emit(String(res.get("message", "")), ids)
	_refresh()


func _on_keepsake_pressed() -> void:
	var res: Dictionary = IslandManager.try_claim_npc_keepsake(_npc_id)
	var ok: bool = bool(res.get("ok", false))
	AudioManager.play_sfx(&"pickup" if ok else &"error")
	var ids: Array[StringName] = []
	var kid: StringName = res.get("item_id", &"") as StringName
	if kid != &"":
		ids.append(kid)
	feedback_emitted.emit(String(res.get("message", "")), ids)
	_refresh()


func _on_buy_lumi_item(item_id: StringName) -> void:
	var res: Dictionary = IslandManager.buy_lumi_decor(item_id)
	var ok: bool = bool(res.get("ok", false))
	AudioManager.play_sfx(&"coin" if ok else &"error")
	var ids: Array[StringName] = []
	if ok:
		ids.append(item_id)
	feedback_emitted.emit(String(res.get("message", "")), ids)
	_refresh()


func _on_enchant_pressed(enchant_id: StringName) -> void:
	var res: Dictionary = IslandManager.enchant_tools(enchant_id)
	var ok: bool = bool(res.get("ok", false))
	AudioManager.play_sfx(&"coin" if ok else &"error")
	var empty_ids: Array[StringName] = []
	feedback_emitted.emit(String(res.get("message", "")), empty_ids)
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


func _style_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _make_tex_style(BTN_CREAM_TEX, 6, 4))
	btn.add_theme_stylebox_override("hover", _make_tex_style(BTN_CREAM_TEX, 6, 4))
	btn.add_theme_stylebox_override("pressed", _make_tex_style(BTN_CREAM_PRESSED_TEX, 6, 4))
	btn.add_theme_stylebox_override("disabled", _make_tex_style(BTN_CREAM_PRESSED_TEX, 6, 4))
	btn.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(0.18, 0.10, 0.06, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.48, 0.38, 0.32, 0.85))
	btn.add_theme_font_size_override("font_size", 9)
