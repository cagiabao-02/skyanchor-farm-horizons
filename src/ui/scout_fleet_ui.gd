class_name ScoutFleetUI
extends Control
## P20 Scout Balloon Fleet UI (360x224 centered Sprout Lands modal).
## Manage up to 3 miniature Scout Balloons, assign Sky-Creature companions (+25% Jackpot),
## dispatch 3 expedition routes, and claim returned treasure chests.

signal closed()
signal feedback_emitted(message: String, item_ids: Array[StringName])

const PANEL_WOOD_TEX: Texture2D = preload("res://assets/ui/panels/panel_wood_main.png")
const BTN_LIGHT_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const BTN_MED_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const CLOSE_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_close_x.tres")
const SCOUT_BALLOON_TEX: Texture2D = preload("res://assets/sprites/balloon/scout_balloon_mini.png")

var _title_lbl: Label = null
var _list_box: VBoxContainer = null
var _selected_missions: Dictionary = { 0: &"cloud_treasure", 1: &"deep_ore", 2: &"sky_trade" }
var _selected_companions: Dictionary = { 0: "", 1: "", 2: "" }
var _balloon_icon: AtlasTexture = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_balloon_icon = AtlasTexture.new()
	_balloon_icon.atlas = SCOUT_BALLOON_TEX
	_balloon_icon.region = Rect2(0.0, 0.0, 32.0, 32.0)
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

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Phái Khinh Khí Cầu Mini đi thám hiểm • Gửi kèm Sinh Vật Mây (+25% Thưởng Lớn)."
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
	_title_lbl.text = "Hạm Đội Khinh Khí Cầu Trinh Sát (%d/%d) • %d Xu" % [
		IslandManager.scout_balloons_unlocked,
		IslandManager.MAX_SCOUT_BALLOONS,
		InventoryManager.coins,
	]
	for c in _list_box.get_children():
		c.queue_free()

	for slot_idx in range(IslandManager.MAX_SCOUT_BALLOONS):
		_add_slot_card(slot_idx)


func _add_slot_card(slot_idx: int) -> void:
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

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	card.add_child(vb)

	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 5)
	vb.add_child(top)

	var ico: TextureRect = TextureRect.new()
	ico.texture = _balloon_icon
	ico.custom_minimum_size = Vector2(20, 20)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ico.modulate = Color.WHITE if slot_idx < IslandManager.scout_balloons_unlocked else Color(0.5, 0.45, 0.42, 0.55)
	top.add_child(ico)

	var name_lbl: Label = Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 9)
	name_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
	top.add_child(name_lbl)

	# Case 1: Locked slot
	if slot_idx >= IslandManager.scout_balloons_unlocked:
		var cost_spec: Dictionary = IslandManager.get_scout_unlock_cost(slot_idx)
		name_lbl.text = "%s [Chưa mở khóa]" % String(cost_spec.get("name", "Khinh Khí Cầu #%d" % (slot_idx + 1)))
		var parts: Array[String] = ["%d Xu" % int(cost_spec.get("coins", 0))]
		for m in (cost_spec.get("materials", []) as Array):
			var mid: StringName = StringName(m["item_id"])
			var need: int = int(m["count"])
			var have: int = InventoryManager.count_item(mid)
			var md: ItemData = InventoryManager.get_item_data(mid)
			parts.append("%s %d/%d" % [md.display_name if md != null else String(mid), have, need])
		var req_lbl: Label = Label.new()
		req_lbl.text = "Yêu cầu: " + " • ".join(parts)
		req_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		req_lbl.add_theme_font_size_override("font_size", 8)
		req_lbl.add_theme_color_override("font_color", Color(0.42, 0.28, 0.20, 1.0))
		vb.add_child(req_lbl)

		if slot_idx == IslandManager.scout_balloons_unlocked:
			var chk: Dictionary = IslandManager.can_unlock_next_scout_balloon()
			var build_btn: Button = Button.new()
			build_btn.text = "Đóng Khinh Khí Cầu #%d" % (slot_idx + 1)
			build_btn.custom_minimum_size = Vector2(128, 20)
			build_btn.disabled = not bool(chk.get("ok", false))
			_style_button(build_btn, 8)
			build_btn.pressed.connect(_on_unlock_pressed)
			top.add_child(build_btn)
		return

	# Case 2: Busy / Ready slot
	var m: Dictionary = IslandManager.get_scout_mission(slot_idx)
	if not m.is_empty():
		var mid: StringName = StringName(String(m.get("mission_id", "")))
		var mspec: Dictionary = IslandManager.SCOUT_MISSION_SPECS.get(mid, {}) as Dictionary
		var ready: bool = IslandManager.is_scout_slot_ready(slot_idx)
		var comp_uid: String = String(m.get("companion_uid", ""))
		var comp_str: String = " • Có Sinh Vật Mây (+25%)" if not comp_uid.is_empty() else ""
		name_lbl.text = "Khinh Khí Cầu #%d — %s" % [slot_idx + 1, String(mspec.get("name", String(mid)))]
		var st_lbl: Label = Label.new()
		st_lbl.add_theme_font_size_override("font_size", 8)
		if ready:
			st_lbl.text = "★ Đã trở về bến an toàn!%s" % comp_str
			st_lbl.add_theme_color_override("font_color", Color(0.18, 0.48, 0.24, 1.0))
			var claim_btn: Button = Button.new()
			claim_btn.text = "Nhận Thưởng!"
			claim_btn.custom_minimum_size = Vector2(86, 22)
			_style_button(claim_btn, 8)
			claim_btn.pressed.connect(func() -> void: _on_claim_pressed(slot_idx))
			top.add_child(claim_btn)
		else:
			var rem: int = IslandManager.get_scout_remaining_minutes(slot_idx)
			st_lbl.text = "Đang bay • Còn %dg %dp%s" % [int(rem / 60), rem % 60, comp_str]
			st_lbl.add_theme_color_override("font_color", Color(0.36, 0.26, 0.20, 1.0))
		vb.add_child(st_lbl)
		return

	# Case 3: Idle slot -> pick mission + optional companion + Dispatch
	name_lbl.text = "Khinh Khí Cầu #%d [Sẵn sàng cất cánh]" % (slot_idx + 1)
	var sel_mid: StringName = _selected_missions.get(slot_idx, &"cloud_treasure") as StringName
	var sel_spec: Dictionary = IslandManager.SCOUT_MISSION_SPECS.get(sel_mid, {}) as Dictionary
	var fee: int = int(sel_spec.get("fee_coins", 30))

	var dispatch_btn: Button = Button.new()
	dispatch_btn.text = "Cất Cánh (-%d Xu)" % fee
	dispatch_btn.custom_minimum_size = Vector2(96, 20)
	dispatch_btn.disabled = InventoryManager.coins < fee
	_style_button(dispatch_btn, 8)
	dispatch_btn.pressed.connect(func() -> void: _on_dispatch_pressed(slot_idx))
	top.add_child(dispatch_btn)

	var route_row: HBoxContainer = HBoxContainer.new()
	route_row.add_theme_constant_override("separation", 4)
	vb.add_child(route_row)

	for rk in [&"cloud_treasure", &"deep_ore", &"sky_trade"]:
		var rspec: Dictionary = IslandManager.SCOUT_MISSION_SPECS[rk] as Dictionary
		var rbtn: Button = Button.new()
		var short_nm: String = "Kho Báu" if rk == &"cloud_treasure" else ("Quặng Sâu" if rk == &"deep_ore" else "Giao Thương")
		rbtn.text = ("[%s]" % short_nm) if rk == sel_mid else short_nm
		rbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rbtn.custom_minimum_size = Vector2(0, 18)
		_style_button(rbtn, 8)
		rbtn.pressed.connect(func() -> void:
			_selected_missions[slot_idx] = rk
			AudioManager.play_sfx(&"ui_click")
			_refresh()
		)
		route_row.add_child(rbtn)

	# Companion cycle button
	var comp_uid: String = String(_selected_companions.get(slot_idx, ""))
	if not comp_uid.is_empty() and IslandManager.is_companion_on_scout_mission(comp_uid):
		comp_uid = ""
		_selected_companions[slot_idx] = ""
	var comp_btn: Button = Button.new()
	comp_btn.custom_minimum_size = Vector2(0, 18)
	comp_btn.text = "Sinh Vật Mây: %s" % _get_companion_label(comp_uid)
	_style_button(comp_btn, 8)
	comp_btn.pressed.connect(func() -> void:
		_cycle_companion(slot_idx)
		AudioManager.play_sfx(&"ui_click")
		_refresh()
	)
	vb.add_child(comp_btn)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = String(sel_spec.get("desc", ""))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 8)
	desc_lbl.add_theme_color_override("font_color", Color(0.42, 0.28, 0.20, 1.0))
	vb.add_child(desc_lbl)


func _get_companion_label(uid: String) -> String:
	if uid.is_empty():
		return "Không chọn (Bấm để chọn +25%)"
	for c in IslandManager.sky_creatures:
		var d: Dictionary = c as Dictionary
		if String(d.get("uid", "")) == uid:
			var sp: String = String(d.get("species", ""))
			var spec: Dictionary = IslandManager.SKY_CREATURE_SPECS.get(sp, {}) as Dictionary
			return "%s (+25%% Thưởng Lớn!)" % String(spec.get("name", sp))
	return "Không chọn"


func _cycle_companion(slot_idx: int) -> void:
	var choices: Array[String] = [""]
	for c in IslandManager.sky_creatures:
		var uid: String = String((c as Dictionary).get("uid", ""))
		if not uid.is_empty() and not IslandManager.is_companion_on_scout_mission(uid):
			choices.append(uid)
	var cur: String = String(_selected_companions.get(slot_idx, ""))
	var idx: int = choices.find(cur)
	var next_idx: int = (idx + 1) % choices.size()
	_selected_companions[slot_idx] = choices[next_idx]


func _on_unlock_pressed() -> void:
	var res: Dictionary = IslandManager.unlock_next_scout_balloon()
	var ok: bool = bool(res.get("ok", false))
	AudioManager.play_sfx(&"coin" if ok else &"error")
	var empty_ids: Array[StringName] = []
	feedback_emitted.emit(String(res.get("message", "")), empty_ids)
	_refresh()


func _on_dispatch_pressed(slot_idx: int) -> void:
	var mid: StringName = _selected_missions.get(slot_idx, &"cloud_treasure") as StringName
	var comp_uid: String = String(_selected_companions.get(slot_idx, ""))
	var res: Dictionary = IslandManager.dispatch_scout_balloon(slot_idx, mid, comp_uid)
	var ok: bool = bool(res.get("ok", false))
	AudioManager.play_sfx(&"ui_click" if ok else &"error")
	if ok:
		_selected_companions[slot_idx] = ""
	var empty_ids: Array[StringName] = []
	feedback_emitted.emit(String(res.get("message", "")), empty_ids)
	_refresh()


func _on_claim_pressed(slot_idx: int) -> void:
	var res: Dictionary = IslandManager.claim_scout_mission(slot_idx)
	var ok: bool = bool(res.get("ok", false))
	AudioManager.play_sfx(&"pickup" if ok else &"error")
	var ids: Array[StringName] = res.get("item_ids", []) as Array[StringName]
	feedback_emitted.emit(String(res.get("message", "")), ids)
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
