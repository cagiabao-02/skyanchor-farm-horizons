class_name WorldMapUI
extends Control
## Sky archipelago world map showing Home, Anchored, and Temporary islands with
## status tags, remaining time, travel validation reasons, and notification log.

signal travel_requested(instance_id: String)
signal conduit_feedback(message: String)

class ConduitMapCanvas extends Control:
	var anim_time: float = 0.0

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		anim_time += delta
		queue_redraw()

	func _draw() -> void:
		var sz: Vector2 = size
		if sz.x <= 4.0 or sz.y <= 4.0:
			return
		# Cozy twilight sky strip backdrop
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.16, 0.22, 0.34, 0.88), true)
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.56, 0.38, 0.36, 0.95), false, 1.0)

		var home_pos: Vector2 = Vector2(sz.x * 0.50, sz.y * 0.52)
		var node_specs: Array[Dictionary] = [
			{ "id": &"special_anchorable_island", "label": "Tinh Thể", "pos": Vector2(sz.x * 0.14, sz.y * 0.32) },
			{ "id": &"frost_spire_island", "label": "Băng Tinh", "pos": Vector2(sz.x * 0.14, sz.y * 0.76) },
			{ "id": &"sakura_sanctuary_island", "label": "Anh Đào", "pos": Vector2(sz.x * 0.86, sz.y * 0.32) },
			{ "id": &"ancient_ruins_island", "label": "Tàn Tích", "pos": Vector2(sz.x * 0.86, sz.y * 0.76) },
		]

		for ns in node_specs:
			var did: StringName = ns["id"] as StringName
			var p: Vector2 = ns["pos"] as Vector2
			var spec: Dictionary = IslandManager.get_conduit_synergy_spec(did)
			var col: Color = spec.get("color", Color(0.85, 0.85, 0.95, 1.0)) as Color
			var is_active: bool = IslandManager.has_active_synergy(did)
			var is_anchored: bool = false
			for inst in IslandManager.get_all_active_instances():
				if inst.data_id == did and inst.state == IslandInstance.IslandState.ANCHORED:
					is_anchored = true
					break

			if is_active:
				# Shimmering Wind-Conduit stream connecting anchored island to Home Island
				var glow_col: Color = Color(col.r, col.g, col.b, 0.34 + 0.16 * sin(anim_time * 3.5))
				draw_line(p, home_pos, glow_col, 4.0)
				draw_line(p, home_pos, Color(col.r, col.g, col.b, 0.92), 1.5)
				for k in range(3):
					var t: float = fmod(anim_time * 0.45 + float(k) / 3.0, 1.0)
					var spark: Vector2 = p.lerp(home_pos, t)
					draw_circle(spark, 1.8, Color(0.98, 0.98, 1.0, 0.95))
				draw_circle(p, 4.2, col)
				draw_circle(p, 2.0, Color(0.98, 0.98, 1.0, 0.95))
			elif is_anchored:
				draw_dashed_line(p, home_pos, Color(col.r, col.g, col.b, 0.42), 1.0, 3.0)
				draw_circle(p, 3.2, Color(col.r, col.g, col.b, 0.72))
			else:
				draw_line(p, home_pos, Color(0.55, 0.62, 0.74, 0.18), 1.0)
				draw_circle(p, 2.5, Color(0.58, 0.64, 0.76, 0.38))

		# Central Home Island beacon
		var pulse: float = 5.2 + sin(anim_time * 2.8) * 0.6
		draw_circle(home_pos, pulse, Color(0.98, 0.90, 0.56, 0.30))
		draw_circle(home_pos, 4.0, Color(0.95, 0.85, 0.46, 1.0))
		draw_circle(home_pos, 2.0, Color(1.0, 0.98, 0.88, 1.0))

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
var _conduit_canvas: ConduitMapCanvas = null
var _conduit_info_label: Label = null
var _conduit_btn: Button = null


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

	# P15: Archipelago Wind-Conduit visual sky strip & toggle button
	var vbox: VBoxContainer = $Panel/VBox as VBoxContainer
	if vbox != null:
		_conduit_canvas = ConduitMapCanvas.new()
		_conduit_canvas.name = "ConduitMapCanvas"
		_conduit_canvas.custom_minimum_size = Vector2(0, 34)
		_conduit_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(_conduit_canvas)
		vbox.move_child(_conduit_canvas, 1)

	var detail_vbox: VBoxContainer = $Panel/VBox/Body/RightPanel/RightScroll/DetailVBox as VBoxContainer
	if detail_vbox != null:
		_conduit_info_label = Label.new()
		_conduit_info_label.name = "ConduitInfoLabel"
		_conduit_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_conduit_info_label.add_theme_font_size_override("font_size", 10)
		_conduit_info_label.add_theme_color_override("font_color", Color(0.28, 0.22, 0.56, 1.0))
		_conduit_info_label.visible = false
		detail_vbox.add_child(_conduit_info_label)

		_conduit_btn = Button.new()
		_conduit_btn.name = "ConduitToggleButton"
		_conduit_btn.custom_minimum_size = Vector2(0, 20)
		_conduit_btn.add_theme_font_size_override("font_size", 10)
		_conduit_btn.visible = false
		_conduit_btn.pressed.connect(_on_conduit_button_pressed)
		detail_vbox.add_child(_conduit_btn)

	IslandManager.island_spawned.connect(func(_inst: IslandInstance) -> void: _refresh_if_open())
	IslandManager.island_state_changed.connect(func(_id: String, _o: IslandInstance.IslandState, _n: IslandInstance.IslandState) -> void: _refresh_if_open())
	IslandManager.island_anchored.connect(func(_id: String) -> void: _refresh_if_open())
	IslandManager.conduit_links_changed.connect(_refresh_if_open)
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
		var conduit_mark: String = " ✦" if IslandManager.is_conduit_linked(inst.instance_id) else ""

		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s %s %s%s" % [symbol, tag, name_str, conduit_mark]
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
	_refresh_conduit_controls(inst)


func _refresh_conduit_controls(inst: IslandInstance) -> void:
	if _conduit_info_label == null or _conduit_btn == null:
		return
	if inst == null or not inst.is_revealed():
		_conduit_info_label.visible = false
		_conduit_btn.visible = false
		return
	if inst.instance_id == IslandManager.HOME_INSTANCE_ID:
		var active_list: Array[Dictionary] = IslandManager.get_active_synergy_summaries()
		if active_list.is_empty():
			_conduit_info_label.text = "Dây Gió Cộng Hưởng: Chưa nối (Neo đảo đặc biệt rồi kích hoạt Dây Gió tại đây)."
		else:
			var tags: Array[String] = []
			for s in active_list:
				tags.append(String(s["short_tag"]))
			_conduit_info_label.text = "Dây Gió đang nối (%d/4): %s" % [active_list.size(), " • ".join(tags)]
		_conduit_info_label.visible = true
		_conduit_btn.visible = false
		return

	if not IslandManager.supports_conduit_synergy(inst.data_id):
		_conduit_info_label.visible = false
		_conduit_btn.visible = false
		return

	var spec: Dictionary = IslandManager.get_conduit_synergy_spec(inst.data_id)
	var syn_name: String = String(spec.get("name", "Cộng Hưởng"))
	var syn_desc: String = String(spec.get("description", ""))
	var linked: bool = IslandManager.is_conduit_linked(inst.instance_id)
	if inst.state == IslandInstance.IslandState.ANCHORED:
		var state_txt: String = "ĐANG KÍCH HOẠT" if linked else "Sẵn sàng nối"
		_conduit_info_label.text = "Dây Gió [%s] (%s): %s" % [syn_name, state_txt, syn_desc]
		_conduit_info_label.visible = true
		_conduit_btn.visible = true
		_conduit_btn.disabled = false
		_conduit_btn.text = "Ngắt Dây Gió Cộng Hưởng" if linked else "✦ Nối Dây Gió Cộng Hưởng về Đảo Nhà"
	else:
		_conduit_info_label.text = "Dây Gió [%s]: %s (Hãy Neo đảo bằng Neo Trời để kích hoạt)" % [syn_name, syn_desc]
		_conduit_info_label.visible = true
		_conduit_btn.visible = false


func _on_conduit_button_pressed() -> void:
	var res: Dictionary = IslandManager.toggle_conduit_link(_selected_instance_id)
	var msg: String = String(res.get("message", res.get("reason", "")))
	if not msg.is_empty():
		conduit_feedback.emit(msg)
	_refresh()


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
