class_name SatelliteGraftUI
extends Control
## P21 Satellite Island Grafting UI (368x226 centered Sprout Lands modal).
## Graft up to 3 floating satellite micro-biomes (Hot Spring, Permafrost Garden, Sakura Glade)
## to the northern edge of Home Island, and soak in the Cloud Hot Spring once per day.

signal closed()
signal feedback_emitted(message: String, item_ids: Array[StringName])

const PANEL_WOOD_TEX: Texture2D = preload("res://assets/ui/panels/panel_wood_main.png")
const BTN_LIGHT_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const BTN_MED_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const CLOSE_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_close_x.tres")
const CHECK_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_check_pixel.png")

var _title_lbl: Label = null
var _list_box: VBoxContainer = null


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

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(368, 226)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _make_tex_style(PANEL_WOOD_TEX, 8, 8))
	center.add_child(panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 5)
	panel.add_child(root_vb)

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

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Dùng Mảnh Bản Đồ Vệ Tinh (từ Hạm Đội Trinh Sát) để kéo đảo vệ tinh neo sát Đảo Nhà."
	sub_lbl.add_theme_font_size_override("font_size", 8)
	sub_lbl.add_theme_color_override("font_color", Color(0.44, 0.28, 0.20, 1.0))
	root_vb.add_child(sub_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 5)
	scroll.add_child(_list_box)


func open_menu() -> void:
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
	_title_lbl.text = "Ghép Mảnh Đảo Vệ Tinh (%d/3) • %d Xu" % [
		IslandManager.grafted_satellites.size(),
		InventoryManager.coins,
	]
	for c in _list_box.get_children():
		c.queue_free()

	for sat_id in [&"hot_spring", &"permafrost", &"sakura_glade"]:
		_add_satellite_card(sat_id)


func _add_satellite_card(sat_id: StringName) -> void:
	var spec: Dictionary = IslandManager.SATELLITE_SPECS[sat_id] as Dictionary
	var grafted: bool = IslandManager.has_satellite(sat_id)

	var card: PanelContainer = PanelContainer.new()
	var card_sb: StyleBoxFlat = StyleBoxFlat.new()
	card_sb.bg_color = Color(0.95, 0.89, 0.77, 0.82)
	card_sb.set_border_width_all(1)
	card_sb.border_color = Color(0.62, 0.45, 0.36, 0.9)
	card_sb.set_corner_radius_all(3)
	card_sb.content_margin_left = 6
	card_sb.content_margin_right = 6
	card_sb.content_margin_top = 4
	card_sb.content_margin_bottom = 4
	card.add_theme_stylebox_override("panel", card_sb)
	_list_box.add_child(card)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	card.add_child(row)

	var ico: TextureRect = TextureRect.new()
	var tpath: String = String(spec.get("tex", ""))
	if not tpath.is_empty() and ResourceLoader.exists(tpath):
		ico.texture = load(tpath) as Texture2D
	ico.custom_minimum_size = Vector2(36, 28)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ico.modulate = Color.WHITE if grafted else Color(0.75, 0.72, 0.68, 0.78)
	row.add_child(ico)

	var txt_vb: VBoxContainer = VBoxContainer.new()
	txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(txt_vb)

	var nm_lbl: Label = Label.new()
	nm_lbl.text = String(spec.get("name", String(sat_id)))
	nm_lbl.add_theme_font_size_override("font_size", 9)
	nm_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
	txt_vb.add_child(nm_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 8)
	desc_lbl.add_theme_color_override("font_color", Color(0.42, 0.28, 0.20, 1.0))
	if grafted:
		desc_lbl.text = String(spec.get("desc", ""))
	else:
		var parts: Array[String] = ["%d Xu" % int(spec.get("coins", 0))]
		for m in (spec.get("materials", []) as Array):
			var mid: StringName = StringName(m["item_id"])
			var need: int = int(m["count"])
			var have: int = InventoryManager.count_item(mid)
			var md: ItemData = InventoryManager.get_item_data(mid)
			parts.append("%s %d/%d" % [md.display_name if md != null else String(mid), have, need])
		desc_lbl.text = "%s\nYêu cầu: %s" % [String(spec.get("desc", "")), " • ".join(parts)]
	txt_vb.add_child(desc_lbl)

	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(86, 24)
	_style_button(btn, 8)
	if grafted:
		if sat_id == &"hot_spring":
			var can_soak: bool = IslandManager.can_use_hot_spring()
			btn.text = "Ngâm Suối!" if can_soak else "Đã ngâm"
			btn.disabled = not can_soak
			btn.pressed.connect(_on_hot_spring_pressed)
		else:
			btn.text = "Đã Neo"
			btn.icon = CHECK_ICON_TEX
			btn.disabled = true
	else:
		var chk: Dictionary = IslandManager.can_graft_satellite(sat_id)
		btn.text = "Kéo & Neo"
		btn.disabled = not bool(chk.get("ok", false))
		btn.pressed.connect(func() -> void: _on_graft_pressed(sat_id))
	row.add_child(btn)


func _on_graft_pressed(sat_id: StringName) -> void:
	var res: Dictionary = IslandManager.graft_satellite(sat_id)
	var ok: bool = bool(res.get("ok", false))
	AudioManager.play_sfx(&"coin" if ok else &"error")
	var empty_ids: Array[StringName] = []
	feedback_emitted.emit(String(res.get("message", "")), empty_ids)
	_refresh()


func _on_hot_spring_pressed() -> void:
	var res: Dictionary = IslandManager.use_hot_spring()
	var ok: bool = bool(res.get("ok", false))
	AudioManager.play_sfx(&"pickup" if ok else &"error")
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


func _style_button(btn: Button, font_sz: int) -> void:
	btn.add_theme_stylebox_override("normal", _make_tex_style(BTN_LIGHT_TEX, 5, 3))
	btn.add_theme_stylebox_override("hover", _make_tex_style(BTN_LIGHT_TEX, 5, 3))
	btn.add_theme_stylebox_override("pressed", _make_tex_style(BTN_MED_TEX, 5, 3))
	btn.add_theme_stylebox_override("disabled", _make_tex_style(BTN_MED_TEX, 5, 3))
	btn.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(0.18, 0.10, 0.06, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.48, 0.38, 0.32, 0.85))
	btn.add_theme_font_size_override("font_size", font_sz)
