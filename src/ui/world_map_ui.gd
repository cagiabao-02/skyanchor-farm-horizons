class_name WorldMapUI
extends Control
## Sky archipelago world map showing Home, Anchored, and Temporary islands with
## status tags, remaining time, travel validation reasons, and notification log.

signal travel_requested(instance_id: String)

const BTN_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const BTN_TEX_SELECTED: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const PANEL_TEX_INNER: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")

@onready var _dimmer: ColorRect = $Dimmer
@onready var _panel: PanelContainer = $Panel
@onready var _header_label: Label = $Panel/VBox/TopBar/HeaderLabel
@onready var _close_btn: Button = $Panel/VBox/TopBar/CloseButton
@onready var _island_list: VBoxContainer = $Panel/VBox/Body/LeftScroll/IslandList
@onready var _right_panel: PanelContainer = $Panel/VBox/Body/RightPanel
@onready var _log_panel: PanelContainer = $Panel/VBox/LogPanel
@onready var _detail_name: Label = $Panel/VBox/Body/RightPanel/RightScroll/DetailVBox/IslandName
@onready var _detail_meta: Label = $Panel/VBox/Body/RightPanel/RightScroll/DetailVBox/IslandMeta
@onready var _detail_desc: Label = $Panel/VBox/Body/RightPanel/RightScroll/DetailVBox/Description
@onready var _detail_resources: Label = $Panel/VBox/Body/RightPanel/RightScroll/DetailVBox/ResourcesLabel
@onready var _detail_timer: Label = $Panel/VBox/Body/RightPanel/RightScroll/DetailVBox/TimerLabel
@onready var _reason_label: Label = $Panel/VBox/Body/RightPanel/RightScroll/DetailVBox/ReasonLabel
@onready var _travel_btn: Button = $Panel/VBox/Body/RightPanel/RightScroll/DetailVBox/TravelButton
@onready var _log_label: Label = $Panel/VBox/LogPanel/LogLabel

var _opened_from_dock: bool = false
var _selected_instance_id: String = IslandManager.HOME_INSTANCE_ID
var _sb_row_normal: StyleBoxTexture = null
var _sb_row_selected: StyleBoxTexture = null


func _ready() -> void:
	visible = false
	_sb_row_normal = _make_tex_box(BTN_TEX_NORMAL, 6.0, 5.0)
	_sb_row_selected = _make_tex_box(BTN_TEX_SELECTED, 6.0, 5.0)
	var inner_box: StyleBoxTexture = _make_tex_box(PANEL_TEX_INNER, 5.0, 5.0)
	_right_panel.add_theme_stylebox_override("panel", inner_box)
	_log_panel.add_theme_stylebox_override("panel", inner_box)

	_close_btn.pressed.connect(func() -> void: close_map())
	gui_input.connect(_on_backdrop_gui_input)
	_dimmer.gui_input.connect(_on_backdrop_gui_input)
	_travel_btn.pressed.connect(_on_travel_button_pressed)

	IslandManager.island_spawned.connect(func(_inst: IslandInstance) -> void: _refresh_if_open())
	IslandManager.island_state_changed.connect(func(_id: String, _o: IslandInstance.IslandState, _n: IslandInstance.IslandState) -> void: _refresh_if_open())
	IslandManager.island_anchored.connect(func(_id: String) -> void: _refresh_if_open())
	IslandManager.notification_logged.connect(func(_e: Dictionary) -> void: _refresh_if_open())
	TimeManager.time_changed.connect(func(_d: int, _h: int, _m: int) -> void: _refresh_if_open())


func _make_tex_box(tex: Texture2D, margin_h: float, margin_v: float) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin_h
	sb.texture_margin_top = margin_v
	sb.texture_margin_right = margin_h
	sb.texture_margin_bottom = margin_v + 1.0
	sb.content_margin_left = 6.0
	sb.content_margin_top = 4.0
	sb.content_margin_right = 6.0
	sb.content_margin_bottom = 4.0
	return sb


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _panel.get_global_rect().has_point(mb.global_position):
			close_map()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_map"):
		if visible:
			close_map()
		else:
			open_map(false)
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("pause"):
		close_map()
		get_viewport().set_input_as_handled()


func open_map(from_dock: bool) -> void:
	_opened_from_dock = from_dock
	if not visible:
		visible = true
		GameManager.push_control_lock()
	_refresh()


func close_map() -> void:
	if not visible:
		return
	visible = false
	GameManager.pop_control_lock()


func _refresh_if_open() -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	var mode_text: String = "Bến khí cầu" if _opened_from_dock else "Xem nhanh"
	_header_label.text = "Bản đồ Quần Đảo (%s) • Ngày %d %s • Khí cầu Cấp %d" % [
		mode_text,
		TimeManager.day,
		TimeManager.format_time(),
		IslandManager.balloon_tier,
	]

	var instances: Array[IslandInstance] = IslandManager.get_all_active_instances()
	if IslandManager.get_instance(_selected_instance_id) == null and not instances.is_empty():
		_selected_instance_id = instances[0].instance_id

	for child in _island_list.get_children():
		child.queue_free()

	for inst in instances:
		var name_str: String = IslandManager.get_display_name_for_instance(inst)
		var symbol: String = _get_status_symbol(inst)
		var tag: String = "[ĐẢO CHÍNH]" if inst.instance_id == IslandManager.HOME_INSTANCE_ID else inst.get_state_tag()

		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s %s %s" % [symbol, tag, name_str]
		btn.add_theme_font_size_override("font_size", 8)
		btn.custom_minimum_size = Vector2(180, 20)

		var is_selected: bool = (inst.instance_id == _selected_instance_id)
		var sb: StyleBoxTexture = _sb_row_selected if is_selected else _sb_row_normal
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", _sb_row_selected)
		btn.add_theme_stylebox_override("pressed", _sb_row_selected)
		btn.pressed.connect(_on_island_selected.bind(inst.instance_id))
		_island_list.add_child(btn)

	_refresh_detail_panel()
	_refresh_notification_log()


func _get_status_symbol(inst: IslandInstance) -> String:
	if inst.instance_id == IslandManager.HOME_INSTANCE_ID:
		return "★"
	match inst.state:
		IslandInstance.IslandState.ANCHORED:
			return "⚓"
		IslandInstance.IslandState.ACCESSIBLE:
			return "●"
		IslandInstance.IslandState.APPROACHING:
			return "◔"
		IslandInstance.IslandState.DEPARTING:
			return "⚠"
		_:
			return "○"


func _on_island_selected(instance_id: String) -> void:
	_selected_instance_id = instance_id
	_refresh()


func _refresh_detail_panel() -> void:
	var inst: IslandInstance = IslandManager.get_instance(_selected_instance_id)
	if inst == null:
		_detail_name.text = "Chưa chọn đảo"
		_detail_meta.text = ""
		_detail_desc.text = ""
		_detail_resources.text = ""
		_detail_timer.text = ""
		_reason_label.text = ""
		_travel_btn.disabled = true
		return

	var data: IslandData = IslandManager.get_island_data(inst.data_id)
	if not inst.is_revealed():
		_detail_name.text = "Đảo Bí Ẩn"
		_detail_meta.text = "??? • Xuất hiện Ngày %d" % inst.spawn_day
		_detail_desc.text = "???"
		_detail_resources.text = "Tài nguyên: ???"
	else:
		var name_str: String = data.display_name if data != null else inst.instance_id
		var arch_str: String = data.get_archetype_label() if data != null else ""
		var anchor_str: String = "Có thể Neo trời" if (data != null and data.can_anchor) else "Đảo thường"
		if inst.state == IslandInstance.IslandState.ANCHORED:
			anchor_str = "Đã neo vĩnh viễn" if inst.instance_id != IslandManager.HOME_INSTANCE_ID else "Căn cứ chính"

		_detail_name.text = name_str
		var spawn_info: String = "" if inst.instance_id == IslandManager.HOME_INSTANCE_ID else " • Xuất hiện Ngày %d" % inst.spawn_day
		_detail_meta.text = "%s • %s%s" % [arch_str, anchor_str, spawn_info]
		_detail_desc.text = data.description if data != null else ""

		var res_list: Array[String] = data.preview_resources if data != null else []
		_detail_resources.text = "Tài nguyên: %s" % (", ".join(res_list) if not res_list.is_empty() else "Chưa rõ")

	if inst.state == IslandInstance.IslandState.ANCHORED:
		_detail_timer.text = "Thời hạn: Vĩnh viễn"
	else:
		var rem_h: int = maxi(0, inst.get_remaining_hours(TimeManager.day, TimeManager.get_hour()))
		_detail_timer.text = "Trạng thái: %s • Còn ~%d giờ (rời Ngày %d • %02d:00)" % [
			inst.get_state_tag(),
			rem_h,
			inst.depart_day,
			inst.depart_hour,
		]

	var check: Dictionary = IslandManager.can_travel_to(inst.instance_id, _opened_from_dock)
	var allowed: bool = bool(check.get("allowed", false))
	var reason: String = String(check.get("reason", ""))

	_travel_btn.disabled = not allowed
	_travel_btn.text = "Quay về Đảo Nhà (Miễn phí)" if inst.instance_id == IslandManager.HOME_INSTANCE_ID else "Khởi hành bằng Khinh khí cầu"
	_reason_label.text = "" if allowed else "Chưa thể đi: %s" % reason


func _refresh_notification_log() -> void:
	if IslandManager.notification_log.is_empty():
		_log_label.text = "Nhật ký bầu trời: Đảo phụ mới sẽ xuất hiện lúc 07:00 mỗi ngày."
		return
	var lines: Array[String] = []
	var count: int = mini(3, IslandManager.notification_log.size())
	for i in range(count):
		var e: Dictionary = IslandManager.notification_log[i]
		lines.append("[N%d %02d:00] %s" % [int(e["day"]), int(e["hour"]), String(e["text"])])
	_log_label.text = "\n".join(lines)


func _on_travel_button_pressed() -> void:
	var check: Dictionary = IslandManager.can_travel_to(_selected_instance_id, _opened_from_dock)
	if not bool(check.get("allowed", false)):
		_refresh_detail_panel()
		return
	close_map()
	travel_requested.emit(_selected_instance_id)
