class_name CavernElevatorUI
extends Control
## Cozy Sprout Lands Elevator UI when interacting with the Cloud Cavern Entrance
## on Home Island: choose Floor 1, or permanently unlocked Floor 5 / Floor 10 elevators.

signal floor_selected(floor_num: int)
signal feedback_message(message: String)

const PANEL_TEX: Texture2D = preload("res://assets/ui/panels/panel_wood_main.png")
const BTN_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const BTN_TEX_SELECTED: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const CLOSE_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_close_x.tres")

var _dimmer: ColorRect = null
var _panel: PanelContainer = null
var _status_label: Label = null
var _floors_box: VBoxContainer = null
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
	_dimmer.color = Color(0.06, 0.08, 0.14, 0.58)
	_dimmer.gui_input.connect(_on_backdrop_input)
	add_child(_dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(268, 174)
	_panel.add_theme_stylebox_override("panel", _make_box(PANEL_TEX, 8.0, 8.0))
	center.add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	_panel.add_child(vbox)

	var top: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top)
	var title: Label = Label.new()
	title.text = "Tháp Mây Cổ Đại (10 Tầng)"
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

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 8)
	_status_label.add_theme_color_override("font_color", Color(0.38, 0.26, 0.20, 1.0))
	vbox.add_child(_status_label)

	_floors_box = VBoxContainer.new()
	_floors_box.add_theme_constant_override("separation", 4)
	vbox.add_child(_floors_box)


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
	if _floors_box == null:
		return
	for child in _floors_box.get_children():
		child.queue_free()

	var max_f: int = IslandManager.cavern_max_floor
	_status_label.text = "Độ cao đã chinh phục: Tầng %d / %d • Dịch chuyển về Đảo Nhà bất cứ lúc nào (giữ 100%% vật phẩm)." % [
		max_f,
		IslandManager.CAVERN_MAX_FLOORS,
	]

	var specs: Array[Dictionary] = [
		{ "floor": 1, "label": "Tầng 1 — Sảnh Đá Mây & Quặng Sắt (Cổng vào)" },
		{ "floor": 5, "label": "Tầng 5 — Cổng Dịch Chuyển (Tinh Thể Sấm & Rương Báu)" },
		{ "floor": 10, "label": "Tầng 10 — Cổng Dịch Chuyển (Ngọc Thiên Thanh & Rương Báu)" },
	]
	for sp in specs:
		var fl: int = int(sp["floor"])
		var chk: Dictionary = IslandManager.can_enter_cavern_floor(fl, false)
		var unlocked: bool = bool(chk.get("ok", false))
		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(244, 26)
		btn.add_theme_font_size_override("font_size", 9)
		btn.disabled = not unlocked
		btn.text = String(sp["label"]) if unlocked else "[Khóa] %s (chinh phục tới Tầng %d)" % [String(sp["label"]), fl]
		var sb: StyleBoxTexture = _sb_selected if unlocked else _sb_normal
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", _sb_selected)
		btn.add_theme_stylebox_override("pressed", _sb_normal)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			close_panel()
			floor_selected.emit(fl)
		)
		_floors_box.add_child(btn)
