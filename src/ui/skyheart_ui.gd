class_name SkyheartUI
extends ColorRect
## Cozy Sprout Lands modal for awakening the Skyheart Core (Lõi Khinh Đảo)
## and choosing between the 3 Cloud Altitude Layers (Mist 1,000m / Sunwind 2,500m / Aurora 4,500m).

signal altitude_change_requested(target_layer: int)
signal feedback_message(msg: String)

const PANEL_TEX: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const CARD_ACTIVE_TEX: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")

var _panel: PanelContainer = null
var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _content_box: VBoxContainer = null
var _sb_panel: StyleBoxTexture = null
var _sb_card: StyleBoxTexture = null
var _sb_card_active: StyleBoxTexture = null


func _ready() -> void:
	visible = false
	color = Color(0.08, 0.10, 0.16, 0.56)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_sb_panel = _make_wood_box(PANEL_TEX, Color(1.0, 0.98, 0.92, 0.98), 8.0)
	_sb_card = _make_wood_box(PANEL_TEX, Color(0.98, 0.96, 0.90, 0.96), 5.0)
	_sb_card_active = _make_wood_box(CARD_ACTIVE_TEX, Color(1.02, 1.02, 0.94, 1.0), 5.0)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(316.0, 0.0)
	_panel.add_theme_stylebox_override("panel", _sb_panel)
	center.add_child(_panel)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 5)
	_panel.add_child(root_v)

	var top_row: HBoxContainer = HBoxContainer.new()
	root_v.add_child(top_row)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 12)
	_title_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
	top_row.add_child(_title_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "Đóng"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 9)
	close_btn.pressed.connect(close_panel)
	top_row.add_child(close_btn)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.add_theme_font_size_override("font_size", 8)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.46, 0.30, 0.22, 1.0))
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_v.add_child(_subtitle_lbl)

	_content_box = VBoxContainer.new()
	_content_box.add_theme_constant_override("separation", 4)
	root_v.add_child(_content_box)

	gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _panel.get_global_rect().has_point(mb.position):
				close_panel()
	)


func _make_wood_box(tex: Texture2D, tint: Color, pad: float) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 4.0
	sb.texture_margin_top = 4.0
	sb.texture_margin_right = 4.0
	sb.texture_margin_bottom = 5.0
	sb.content_margin_left = pad
	sb.content_margin_top = pad
	sb.content_margin_right = pad
	sb.content_margin_bottom = pad
	sb.modulate_color = tint
	return sb


func open_panel() -> void:
	_rebuild_content()
	visible = true
	GameManager.set_session_state(GameManager.SessionState.UI_OPEN)
	if AudioManager != null:
		AudioManager.play_sfx(&"ui_click")


func close_panel() -> void:
	if not visible:
		return
	visible = false
	GameManager.set_session_state(GameManager.SessionState.PLAYING)
	if AudioManager != null:
		AudioManager.play_sfx(&"ui_click")


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close_panel()
		get_viewport().set_input_as_handled()


func _rebuild_content() -> void:
	for c in _content_box.get_children():
		c.queue_free()

	if not IslandManager.skyheart_unlocked:
		_title_lbl.text = "Lõi Khinh Đảo (Đang ngủ say)"
		_subtitle_lbl.text = "Khảm đủ nguyên liệu để đánh thức cỗ máy cổ, cho phép nâng/hạ cả Đảo Nhà giữa 3 tầng mây:"

		for req in IslandManager.SKYHEART_REPAIR_COST:
			var iid: StringName = StringName(req["item_id"])
			var need: int = int(req["count"])
			var have: int = InventoryManager.count_item(iid)
			var data: ItemData = InventoryManager.get_item_data(iid)
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			if data != null and data.icon != null:
				var ic: TextureRect = TextureRect.new()
				ic.texture = data.icon
				ic.custom_minimum_size = Vector2(14, 14)
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				row.add_child(ic)
			var lbl: Label = Label.new()
			lbl.text = "%s: %d / %d" % [data.display_name if data != null else String(iid), have, need]
			lbl.add_theme_font_size_override("font_size", 9)
			lbl.add_theme_color_override("font_color", Color(0.20, 0.48, 0.24, 1.0) if have >= need else Color(0.72, 0.24, 0.24, 1.0))
			row.add_child(lbl)
			_content_box.add_child(row)

		var repair_btn: Button = Button.new()
		repair_btn.text = "Đánh thức Lõi Khinh Đảo"
		repair_btn.custom_minimum_size = Vector2(0, 24)
		repair_btn.focus_mode = Control.FOCUS_NONE
		repair_btn.add_theme_font_size_override("font_size", 10)
		var chk: Dictionary = IslandManager.can_repair_skyheart()
		repair_btn.disabled = not bool(chk.get("ok", false))
		repair_btn.pressed.connect(func() -> void:
			var res: Dictionary = IslandManager.repair_skyheart_core()
			if bool(res.get("ok", false)):
				if AudioManager != null:
					AudioManager.play_sfx(&"anchor")
				feedback_message.emit(String(res.get("message", "")))
				_rebuild_content()
			else:
				if AudioManager != null:
					AudioManager.play_sfx(&"error")
				feedback_message.emit(String(res.get("reason", "")))
		)
		_content_box.add_child(repair_btn)
		return

	var cur_layer: int = IslandManager.altitude_layer
	_title_lbl.text = "Lõi Khinh Đảo — Độ cao %dm" % IslandManager.get_altitude_meters(cur_layer)
	_subtitle_lbl.text = "Chọn tầng mây để nâng hoặc hạ toàn bộ Đảo Nhà (đổi khí hậu & phần thưởng bầu trời):"

	# Display from highest (Aurora 4500m) down to lowest (Mist 1000m)
	var order: Array[int] = [
		IslandManager.AltitudeLayer.AURORA,
		IslandManager.AltitudeLayer.SUNWIND,
		IslandManager.AltitudeLayer.MIST,
	]
	for layer_idx in order:
		var spec: Dictionary = IslandManager.get_altitude_spec(layer_idx)
		var is_cur: bool = (layer_idx == cur_layer)
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _sb_card_active if is_cur else _sb_card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 1)
		row.add_child(info_v)

		var nm_lbl: Label = Label.new()
		nm_lbl.text = "%s (%dm)" % [String(spec["name"]), int(spec["meters"])]
		nm_lbl.add_theme_font_size_override("font_size", 10)
		nm_lbl.add_theme_color_override("font_color", Color(0.24, 0.36, 0.56, 1.0) if layer_idx == 2 else (Color(0.22, 0.44, 0.38, 1.0) if layer_idx == 0 else Color(0.32, 0.20, 0.16, 1.0)))
		info_v.add_child(nm_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = String(spec["description"])
		desc_lbl.add_theme_font_size_override("font_size", 8)
		desc_lbl.add_theme_color_override("font_color", Color(0.42, 0.30, 0.24, 1.0))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_v.add_child(desc_lbl)

		var go_btn: Button = Button.new()
		go_btn.custom_minimum_size = Vector2(76, 26)
		go_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		go_btn.focus_mode = Control.FOCUS_NONE
		go_btn.add_theme_font_size_override("font_size", 9)
		if is_cur:
			go_btn.text = "Đang ở đây"
			go_btn.disabled = true
		elif layer_idx > cur_layer:
			go_btn.text = "▲ Nâng lên"
		else:
			go_btn.text = "▼ Hạ xuống"

		var target_idx: int = layer_idx
		go_btn.pressed.connect(func() -> void:
			close_panel()
			altitude_change_requested.emit(target_idx)
		)
		row.add_child(go_btn)
		_content_box.add_child(card)
