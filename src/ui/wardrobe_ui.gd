class_name WardrobeUI
extends Control
## Cozy Sprout Lands Wardrobe overlay inside the Sky Cottage for switching
## between 4 player outfits/hats (persisted via SaveManager JSON v1).

signal feedback_message(message: String)

const PANEL_TEX: Texture2D = preload("res://assets/ui/panels/panel_wood_main.png")
const BTN_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const BTN_TEX_SELECTED: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")

var _dimmer: ColorRect = null
var _panel: PanelContainer = null
var _list_box: VBoxContainer = null
var _sb_normal: StyleBoxTexture = null
var _sb_selected: StyleBoxTexture = null


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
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
	_dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dimmer.color = Color(0.08, 0.06, 0.12, 0.55)
	_dimmer.gui_input.connect(_on_backdrop_input)
	add_child(_dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(260, 178)
	_panel.add_theme_stylebox_override("panel", _make_box(PANEL_TEX, 8.0, 8.0))
	center.add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	_panel.add_child(vbox)

	var top: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top)
	var title: Label = Label.new()
	title.text = "Tủ Đồ Nhà Trên Mây"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
	top.add_child(title)

	var close_btn: Button = Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(20, 18)
	close_btn.add_theme_font_size_override("font_size", 9)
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
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(236, 28)
		btn.add_theme_font_size_override("font_size", 9)
		var mark: String = "✓ " if is_cur else ""
		btn.text = "%s%s — %s" % [mark, String(spec.get("name", oid)), String(spec.get("description", ""))]
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var hat_path: String = String(spec.get("hat_tex", ""))
		if not hat_path.is_empty():
			btn.icon = load(hat_path) as Texture2D
		var sb: StyleBoxTexture = _sb_selected if is_cur else _sb_normal
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", _sb_selected)
		btn.add_theme_stylebox_override("pressed", _sb_selected)
		btn.pressed.connect(func() -> void:
			GameManager.set_player_outfit(oid)
			AudioManager.play_sfx(&"ui_click")
			feedback_message.emit("Đã thay trang phục: %s!" % String(spec.get("name", oid)))
			_refresh()
		)
		_list_box.add_child(btn)
