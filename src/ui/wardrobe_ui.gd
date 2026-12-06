class_name WardrobeUI
extends Control
## Cozy Sprout Lands Wardrobe overlay inside the Sky Cottage for switching
## between 4 full-body player outfits (persisted via SaveManager JSON v1).

signal feedback_message(message: String)

const PANEL_TEX: Texture2D = preload("res://assets/ui/panels/panel_wood_main.png")
const BTN_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const BTN_TEX_SELECTED: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const CLOSE_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_close_x.tres")
const CHECK_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_check_pixel.png")

var _dimmer: ColorRect = null
var _panel: PanelContainer = null
var _list_box: VBoxContainer = null
var _sb_normal: StyleBoxTexture = null
var _sb_selected: StyleBoxTexture = null


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_sb_normal = _make_box(BTN_TEX_NORMAL, 6.0, 5.0)
	_sb_selected = _make_box(BTN_TEX_SELECTED, 6.0, 5.0)
	_build_ui()


func _make_box(tex: Texture2D, mh: float, mv: float) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = mh
	sb.texture_margin_top = mv
	sb.texture_margin_right = mh
	sb.texture_margin_bottom = mv + 1.0
	sb.content_margin_left = 6.0
	sb.content_margin_top = 4.0
	sb.content_margin_right = 6.0
	sb.content_margin_bottom = 4.0
	return sb


func _build_ui() -> void:
	_dimmer = ColorRect.new()
	_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dimmer.color = Color(0.08, 0.06, 0.12, 0.55)
	_dimmer.gui_input.connect(_on_backdrop_input)
	add_child(_dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(280, 198)
	_panel.add_theme_stylebox_override("panel", _make_box(PANEL_TEX, 8.0, 8.0))
	center.add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	_panel.add_child(vbox)

	var top: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top)
	var title: Label = Label.new()
	title.text = "Tủ Trang Phục Nhà Trên Mây"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
	top.add_child(title)

	var close_btn: Button = Button.new()
	close_btn.icon = CLOSE_ICON_TEX
	close_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_btn.custom_minimum_size = Vector2(22, 22)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_color_override("icon_normal_color", Color(0.38, 0.18, 0.16, 1.0))
	close_btn.add_theme_color_override("icon_hover_color", Color(0.55, 0.16, 0.14, 1.0))
	close_btn.add_theme_color_override("icon_pressed_color", Color(0.45, 0.14, 0.12, 1.0))
	close_btn.pressed.connect(close_panel)
	top.add_child(close_btn)

	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 4)
	vbox.add_child(_list_box)


func _on_backdrop_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _panel.get_global_rect().has_point(mb.global_position):
			close_panel()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close_panel()
		get_viewport().set_input_as_handled()


func open_panel() -> void:
	if not visible:
		visible = true
		GameManager.push_control_lock()
	_refresh()


func close_panel() -> void:
	if not visible:
		return
	visible = false
	GameManager.pop_control_lock()


func _refresh() -> void:
	if _list_box == null:
		return
	for child in _list_box.get_children():
		child.queue_free()

	for oid in GameManager.get_all_outfit_ids():
		var spec: Dictionary = GameManager.get_outfit_spec(oid)
		var is_cur: bool = (oid == GameManager.player_outfit_id)
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(256, 34)
		var sb: StyleBoxTexture = _sb_selected if is_cur else _sb_normal
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", _sb_selected)
		btn.add_theme_stylebox_override("pressed", _sb_selected)

		var row: HBoxContainer = HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 6.0
		row.offset_right = -6.0
		row.offset_top = 3.0
		row.offset_bottom = -3.0
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(row)

		# Full-body character preview icon for this outfit
		var preview: TextureRect = TextureRect.new()
		preview.custom_minimum_size = Vector2(20, 24)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var walk_path: String = String(spec.get("walk_tex", ""))
		if not walk_path.is_empty():
			var wt: Texture2D = load(walk_path) as Texture2D
			if wt != null:
				var atlas: AtlasTexture = AtlasTexture.new()
				atlas.atlas = wt
				atlas.region = Rect2(14, 11, 20, 24)
				preview.texture = atlas
		row.add_child(preview)

		var text_col: VBoxContainer = VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.alignment = BoxContainer.ALIGNMENT_CENTER
		text_col.add_theme_constant_override("separation", 1)
		text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(text_col)

		var name_lbl: Label = Label.new()
		name_lbl.text = String(spec.get("name", oid))
		name_lbl.add_theme_font_size_override("font_size", 9)
		name_lbl.add_theme_color_override("font_color", Color(0.26, 0.16, 0.13, 1.0))
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_col.add_child(name_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = String(spec.get("description", ""))
		desc_lbl.add_theme_font_size_override("font_size", 7)
		desc_lbl.add_theme_color_override("font_color", Color(0.42, 0.28, 0.22, 1.0))
		desc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_col.add_child(desc_lbl)

		# Pixel-art Sprout Lands check mark icon when equipped
		var check_rect: TextureRect = TextureRect.new()
		check_rect.custom_minimum_size = Vector2(14, 14)
		check_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		check_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		check_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		check_rect.texture = CHECK_ICON_TEX if is_cur else null
		check_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(check_rect)

		btn.pressed.connect(func() -> void:
			GameManager.set_player_outfit(oid)
			AudioManager.play_sfx(&"ui_click")
			feedback_message.emit("Đã mặc %s!" % String(spec.get("name", oid)))
			_refresh()
		)
		_list_box.add_child(btn)
