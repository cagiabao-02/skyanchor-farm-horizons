class_name TitleScreen
extends Control
## Cozy Sprout Lands-styled Title Screen with animated sky backdrop,
## Continue / Save Slots (1-3) / New Game / Settings / Quit actions,
## custom Farm Name creation, and safe slot deletion confirmation.

signal continue_requested(slot: String)
signal new_game_requested(slot: String, farm_name: String)
signal settings_requested()
signal quit_requested()

const PANEL_WOOD_TEX: Texture2D = preload("res://assets/ui/panels/panel_wood_main.png")
const SLOT_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const BACK_ARROW_ICON: Texture2D = preload("res://assets/ui/icons/icon_back_arrow.tres")
const COIN_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_coin.png")

@onready var _cloud_1: ColorRect = $SkyBackdrop/Cloud1
@onready var _cloud_2: ColorRect = $SkyBackdrop/Cloud2
@onready var _cloud_3: ColorRect = $SkyBackdrop/Cloud3
@onready var _cloud_4: ColorRect = $SkyBackdrop/Cloud4
@onready var _balloon_rect: TextureRect = $SkyBackdrop/FloatingBalloon

@onready var _main_view: VBoxContainer = $Center/MainView
@onready var _continue_btn: Button = $Center/MainView/ButtonsBox/ContinueButton
@onready var _slots_btn: Button = $Center/MainView/ButtonsBox/SlotsButton
@onready var _new_game_btn: Button = $Center/MainView/ButtonsBox/NewGameButton
@onready var _settings_btn: Button = $Center/MainView/ButtonsBox/SettingsButton
@onready var _quit_btn: Button = $Center/MainView/ButtonsBox/QuitButton
@onready var _continue_hint_label: Label = $Center/MainView/ContinueHintLabel

@onready var _slots_panel: PanelContainer = $Center/SlotsPanel
@onready var _slots_back_btn: Button = $Center/SlotsPanel/SlotsVBox/SlotsHeader/SlotsBackButton
@onready var _slots_list: VBoxContainer = $Center/SlotsPanel/SlotsVBox/SlotsList

@onready var _new_farm_overlay: ColorRect = $NewFarmOverlay
@onready var _new_farm_title: Label = $NewFarmOverlay/NewFarmCenter/NewFarmPanel/NewFarmVBox/NewFarmTitle
@onready var _farm_name_input: LineEdit = $NewFarmOverlay/NewFarmCenter/NewFarmPanel/NewFarmVBox/FarmNameInput
@onready var _new_farm_ok_btn: Button = $NewFarmOverlay/NewFarmCenter/NewFarmPanel/NewFarmVBox/NewFarmButtons/NewFarmOkButton
@onready var _new_farm_cancel_btn: Button = $NewFarmOverlay/NewFarmCenter/NewFarmPanel/NewFarmVBox/NewFarmButtons/NewFarmCancelButton

@onready var _delete_overlay: ColorRect = $DeleteOverlay
@onready var _delete_body: Label = $DeleteOverlay/DeleteCenter/DeletePanel/DeleteVBox/DeleteBody
@onready var _delete_ok_btn: Button = $DeleteOverlay/DeleteCenter/DeletePanel/DeleteVBox/DeleteButtons/DeleteOkButton
@onready var _delete_cancel_btn: Button = $DeleteOverlay/DeleteCenter/DeletePanel/DeleteVBox/DeleteButtons/DeleteCancelButton

var _anim_time: float = 0.0
var _balloon_base_y: float = 78.0
var _pending_new_slot: String = SaveManager.DEFAULT_SLOT
var _pending_delete_slot: String = ""
var _sb_slot_card: StyleBoxTexture = null


func _ready() -> void:
	_balloon_base_y = _balloon_rect.position.y
	_sb_slot_card = _make_box(SLOT_TEX_NORMAL, 4.0, 4.0, 5.0, 4.0)

	_slots_back_btn.icon = BACK_ARROW_ICON
	_quit_btn.visible = not OS.has_feature("web")

	_continue_btn.pressed.connect(_on_continue_pressed)
	_slots_btn.pressed.connect(_on_slots_pressed)
	_new_game_btn.pressed.connect(_on_new_game_pressed)
	_settings_btn.pressed.connect(_on_settings_pressed)
	_quit_btn.pressed.connect(_on_quit_pressed)
	_slots_back_btn.pressed.connect(_show_main_view)

	_new_farm_ok_btn.pressed.connect(_on_new_farm_confirm)
	_new_farm_cancel_btn.pressed.connect(_close_new_farm_dialog)
	_farm_name_input.text_submitted.connect(func(_t: String) -> void: _on_new_farm_confirm())

	_delete_ok_btn.pressed.connect(_on_delete_confirm)
	_delete_cancel_btn.pressed.connect(_close_delete_dialog)

	_new_farm_overlay.visible = false
	_delete_overlay.visible = false
	_show_main_view()
	refresh_slots()


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta
	_balloon_rect.position.y = _balloon_base_y + sin(_anim_time * 1.7) * 5.0
	_drift_cloud(_cloud_1, 8.0 * delta)
	_drift_cloud(_cloud_2, 5.5 * delta)
	_drift_cloud(_cloud_3, 11.0 * delta)
	_drift_cloud(_cloud_4, 7.0 * delta)


func _drift_cloud(cloud: ColorRect, dx: float) -> void:
	cloud.position.x += dx
	if cloud.position.x > 500.0:
		cloud.position.x = -cloud.size.x - 16.0


func _make_box(tex: Texture2D, mh: float, mt: float, mb: float, cm: float) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = mh
	sb.texture_margin_top = mt
	sb.texture_margin_right = mh
	sb.texture_margin_bottom = mb
	sb.content_margin_left = cm
	sb.content_margin_top = cm
	sb.content_margin_right = cm
	sb.content_margin_bottom = cm
	return sb


func open_title_screen() -> void:
	visible = true
	_new_farm_overlay.visible = false
	_delete_overlay.visible = false
	_show_main_view()
	refresh_slots()


func close_title_screen() -> void:
	visible = false
	_new_farm_overlay.visible = false
	_delete_overlay.visible = false


func _show_main_view() -> void:
	_main_view.visible = true
	_slots_panel.visible = false
	refresh_slots()


func _show_slots_view() -> void:
	_main_view.visible = false
	_slots_panel.visible = true
	refresh_slots()


func refresh_slots() -> void:
	var recent_slot: String = SaveManager.get_most_recent_slot()
	var has_recent: bool = not recent_slot.is_empty()
	_continue_btn.disabled = not has_recent
	if has_recent:
		var summary: Dictionary = SaveManager.get_slot_summary(recent_slot)
		var mins: int = int(summary.get("minutes_in_day", 360))
		var hh: int = int(floor(float(mins) / 60.0)) % 24
		var mm: int = mins % 60
		_continue_hint_label.text = "Gần nhất: %s — %s (Ngày %d • %02d:%02d)" % [
			SaveManager.get_slot_display_name(recent_slot),
			String(summary.get("farm_name", GameManager.DEFAULT_FARM_NAME)),
			int(summary.get("day", 1)),
			hh,
			mm,
		]
	else:
		_continue_hint_label.text = "Chưa có bản lưu — Nhấn Chơi mới để bắt đầu!"

	for child in _slots_list.get_children():
		child.queue_free()

	for slot in SaveManager.SAVE_SLOTS:
		var info: Dictionary = SaveManager.get_slot_summary(slot)
		_slots_list.add_child(_build_slot_card(slot, info))


func _build_slot_card(slot: String, info: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _sb_slot_card)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	card.add_child(row)

	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 1)
	row.add_child(text_col)

	var slot_label: String = SaveManager.get_slot_display_name(slot)
	var exists: bool = bool(info.get("exists", false))
	var corrupted: bool = bool(info.get("corrupted", false))

	var title_lbl: Label = Label.new()
	title_lbl.add_theme_font_size_override("font_size", 10)
	title_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
	if exists and not corrupted:
		title_lbl.text = "%s: %s" % [slot_label, String(info.get("farm_name", GameManager.DEFAULT_FARM_NAME))]
	elif corrupted:
		title_lbl.text = "%s: Dữ liệu lỗi" % slot_label
	else:
		title_lbl.text = "%s: Trống" % slot_label
	text_col.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.add_theme_font_size_override("font_size", 9)
	sub_lbl.add_theme_color_override("font_color", Color(0.45, 0.30, 0.22, 1.0))
	if exists and not corrupted:
		var mins: int = int(info.get("minutes_in_day", 360))
		var hh: int = int(floor(float(mins) / 60.0)) % 24
		var mm: int = mins % 60
		sub_lbl.text = "Ngày %d • %02d:%02d • %d Xu" % [
			int(info.get("day", 1)),
			hh,
			mm,
			int(info.get("coins", 0)),
		]
	elif corrupted:
		sub_lbl.text = "Không thể đọc file lưu này"
	else:
		sub_lbl.text = "Sẵn sàng cho hành trình mới"
	text_col.add_child(sub_lbl)

	if exists and not corrupted:
		var play_btn: Button = Button.new()
		play_btn.custom_minimum_size = Vector2(46, 22)
		play_btn.focus_mode = Control.FOCUS_NONE
		play_btn.add_theme_font_size_override("font_size", 10)
		play_btn.text = "Chơi"
		play_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			continue_requested.emit(slot)
		)
		row.add_child(play_btn)

		var del_btn: Button = Button.new()
		del_btn.custom_minimum_size = Vector2(36, 22)
		del_btn.focus_mode = Control.FOCUS_NONE
		del_btn.add_theme_font_size_override("font_size", 10)
		del_btn.text = "Xóa"
		del_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			_open_delete_dialog(slot, String(info.get("farm_name", slot_label)))
		)
		row.add_child(del_btn)
	else:
		var create_btn: Button = Button.new()
		create_btn.custom_minimum_size = Vector2(64, 22)
		create_btn.focus_mode = Control.FOCUS_NONE
		create_btn.add_theme_font_size_override("font_size", 10)
		create_btn.text = "Tạo mới"
		create_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			_open_new_farm_dialog(slot)
		)
		row.add_child(create_btn)

		if corrupted:
			var del_corrupt_btn: Button = Button.new()
			del_corrupt_btn.custom_minimum_size = Vector2(36, 22)
			del_corrupt_btn.focus_mode = Control.FOCUS_NONE
			del_corrupt_btn.add_theme_font_size_override("font_size", 10)
			del_corrupt_btn.text = "Xóa"
			del_corrupt_btn.pressed.connect(func() -> void:
				AudioManager.play_sfx(&"ui_click")
				_open_delete_dialog(slot, slot_label)
			)
			row.add_child(del_corrupt_btn)

	return card


func _on_continue_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	var recent: String = SaveManager.get_most_recent_slot()
	if not recent.is_empty():
		continue_requested.emit(recent)


func _on_slots_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	_show_slots_view()


func _on_new_game_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	var target_slot: String = SaveManager.DEFAULT_SLOT
	for s in SaveManager.SAVE_SLOTS:
		if not SaveManager.has_save(s):
			target_slot = s
			break
	_open_new_farm_dialog(target_slot)


func _on_settings_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	settings_requested.emit()


func _on_quit_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	quit_requested.emit()


func _open_new_farm_dialog(slot: String) -> void:
	_pending_new_slot = slot
	var slot_name: String = SaveManager.get_slot_display_name(slot)
	var overwrite_note: String = " (ghi đè ô cũ)" if SaveManager.has_save(slot) else ""
	_new_farm_title.text = "Tạo nông trại mới • %s%s" % [slot_name, overwrite_note]
	_farm_name_input.text = GameManager.DEFAULT_FARM_NAME
	_new_farm_overlay.visible = true
	_farm_name_input.grab_focus()
	_farm_name_input.select_all()


func _close_new_farm_dialog() -> void:
	_new_farm_overlay.visible = false


func _on_new_farm_confirm() -> void:
	AudioManager.play_sfx(&"ui_click")
	var chosen_name: String = _farm_name_input.text.strip_edges()
	if chosen_name.is_empty():
		chosen_name = GameManager.DEFAULT_FARM_NAME
	var slot: String = _pending_new_slot
	_new_farm_overlay.visible = false
	new_game_requested.emit(slot, chosen_name)


func _open_delete_dialog(slot: String, display_label: String) -> void:
	_pending_delete_slot = slot
	_delete_body.text = "Xóa vĩnh viễn %s (%s)?\nHành động này không thể hoàn tác." % [
		SaveManager.get_slot_display_name(slot),
		display_label,
	]
	_delete_overlay.visible = true


func _close_delete_dialog() -> void:
	_pending_delete_slot = ""
	_delete_overlay.visible = false


func _on_delete_confirm() -> void:
	AudioManager.play_sfx(&"ui_click")
	var slot: String = _pending_delete_slot
	_close_delete_dialog()
	if not slot.is_empty():
		SaveManager.delete_slot(slot)
		refresh_slots()
