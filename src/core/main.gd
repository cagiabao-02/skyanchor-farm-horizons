class_name Main
extends Node
## Root game scene matching ARCHITECTURE.md Scene Tree.
## Orchestrates HomeIsland & Hybrid VisitingIsland loading, automated Balloon travel,
## safe 01:00 return, sleep transitions, and UI overlays.

const HOME_ISLAND_SCENE: PackedScene = preload("res://scenes/islands/home_island.tscn")
const HOME_EXPANSION_SCENE: PackedScene = preload("res://scenes/islands/home_expansion_island.tscn")
const FALLBACK_VISITING_SCENE: PackedScene = preload("res://scenes/islands/forest_01.tscn")
const COIN_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_coin.png")
const TOAST_DURATION_SEC: float = 3.0

@onready var _island_container: Node2D = $WorldRoot/IslandContainer
@onready var _daylight_modulate: CanvasModulate = $WorldRoot/DaylightModulate
@onready var _clock_label: Label = $UI/HUD/StatusPanel/StatusRow/ClockLabel
@onready var _coins_label: Label = $UI/HUD/StatusPanel/StatusRow/CoinRow/CoinsLabel
@onready var _prompt_label: Label = $UI/HUD/PromptLabel
@onready var _toast_row: HBoxContainer = $UI/HUD/ToastRow
@onready var _toast_icons: HBoxContainer = $UI/HUD/ToastRow/ToastIcons
@onready var _toast_label: Label = $UI/HUD/ToastRow/ToastLabel
@onready var _world_map_ui: WorldMapUI = $UI/WorldMapUI
@onready var _storage_ui: StorageUI = $UI/StorageUI
@onready var _shop_ui: ShopUI = $UI/ShopUI
@onready var _crafting_ui: CraftingUI = $UI/CraftingUI
@onready var _bridge_confirm_overlay: ColorRect = $UI/BridgeConfirmOverlay
@onready var _bridge_confirm_label: Label = $UI/BridgeConfirmOverlay/BridgeConfirmCenter/BridgeConfirmPanel/BridgeConfirmVBox/BridgeConfirmLabel
@onready var _bridge_cost_box: VBoxContainer = $UI/BridgeConfirmOverlay/BridgeConfirmCenter/BridgeConfirmPanel/BridgeConfirmVBox/BridgeCostBox
@onready var _bridge_confirm_ok_btn: Button = $UI/BridgeConfirmOverlay/BridgeConfirmCenter/BridgeConfirmPanel/BridgeConfirmVBox/BridgeButtonsRow/ConfirmBridgeButton
@onready var _bridge_confirm_cancel_btn: Button = $UI/BridgeConfirmOverlay/BridgeConfirmCenter/BridgeConfirmPanel/BridgeConfirmVBox/BridgeButtonsRow/CancelBridgeButton
@onready var _pause_overlay: ColorRect = $UI/PauseOverlay
@onready var _resume_btn: Button = $UI/PauseOverlay/PauseCenter/PausePanel/PauseVBox/ResumeButton
@onready var _save_btn: Button = $UI/PauseOverlay/PauseCenter/PausePanel/PauseVBox/SaveButton
@onready var _load_btn: Button = $UI/PauseOverlay/PauseCenter/PausePanel/PauseVBox/LoadButton
@onready var _new_game_btn: Button = $UI/PauseOverlay/PauseCenter/PausePanel/PauseVBox/NewGameButton
@onready var _flight_overlay: ColorRect = $UI/BalloonFlightOverlay
@onready var _flight_balloon: TextureRect = $UI/BalloonFlightOverlay/FlightBalloon
@onready var _flight_label: Label = $UI/BalloonFlightOverlay/FlightLabel
@onready var _fade_overlay: ColorRect = $UI/FadeOverlay

var _current_island_node: Node2D = null
var _toast_timer: float = 0.0
var _is_sleeping: bool = false
var _is_traveling: bool = false
var _pending_bridge_key: StringName = &""
var _pending_bridge_travel_id: String = ""
var _pending_bridge_travel_name: String = ""


func _ready() -> void:
	_prompt_label.text = ""
	_clear_toast()
	_fade_overlay.color = Color(0.05, 0.06, 0.12, 0.0)
	_flight_overlay.visible = false
	_flight_overlay.modulate.a = 0.0

	TimeManager.time_changed.connect(_on_time_changed)
	TimeManager.day_limit_reached.connect(_on_day_limit_reached)
	InventoryManager.coins_changed.connect(_on_coins_changed)
	IslandManager.island_spawned.connect(_on_island_spawned)
	IslandManager.island_warning.connect(_on_island_warning)
	IslandManager.island_anchored.connect(_on_island_anchored)
	_world_map_ui.travel_requested.connect(_on_travel_requested)
	_shop_ui.feedback_emitted.connect(_on_feedback_emitted)
	_crafting_ui.feedback_emitted.connect(_on_feedback_emitted)
	_bridge_confirm_overlay.visible = false
	_bridge_confirm_ok_btn.pressed.connect(_on_bridge_confirm_ok)
	_bridge_confirm_cancel_btn.pressed.connect(_close_bridge_confirm)
	_pause_overlay.visible = false
	_resume_btn.pressed.connect(_close_pause_menu)
	_save_btn.pressed.connect(_on_manual_save_pressed)
	_load_btn.pressed.connect(_on_manual_load_pressed)
	_new_game_btn.pressed.connect(_on_new_game_pressed)

	var startup_island: String = IslandManager.HOME_INSTANCE_ID
	if SaveManager.has_save():
		var load_res: Dictionary = SaveManager.load_game()
		if bool(load_res.get("ok", false)):
			startup_island = GameManager.current_island_id
			if bool(load_res.get("recovered_from_backup", false)):
				_on_feedback_emitted(String(load_res.get("message", "Đã khôi phục từ bản sao lưu (.bak)!")))
			else:
				_on_feedback_emitted("Đã tải tiến độ Ngày %d • %s!" % [TimeManager.day, TimeManager.format_time()])
		else:
			_on_feedback_emitted("Cảnh báo: %s" % String(load_res.get("error", "Không thể đọc file lưu.")))

	_load_island_instance(startup_island, true)
	_refresh_status_hud()
	_update_daylight()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_perform_autosave()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_clear_toast()


func _load_island_instance(instance_id: String, restore_saved_pos: bool = false) -> void:
	# Persist HomeIsland / HomeExpansionIsland farm plots before unloading
	if _current_island_node is HomeIsland:
		(_current_island_node as HomeIsland).sync_farm_to_instance()
	elif _current_island_node is HomeExpansionIsland:
		(_current_island_node as HomeExpansionIsland).sync_farm_to_instance()

	for child in _island_container.get_children():
		child.queue_free()
	_current_island_node = null
	_prompt_label.text = ""

	if instance_id == IslandManager.HOME_INSTANCE_ID:
		var home: HomeIsland = HOME_ISLAND_SCENE.instantiate() as HomeIsland
		_island_container.add_child(home)
		home.prompt_changed.connect(_on_prompt_changed)
		home.feedback_emitted.connect(_on_feedback_emitted)
		home.sleep_requested.connect(_on_sleep_requested)
		home.dock_map_requested.connect(func() -> void: _world_map_ui.open_map(true))
		home.storage_requested.connect(func() -> void: _storage_ui.open_storage())
		home.shop_requested.connect(func() -> void: _shop_ui.open_shop())
		home.crafting_requested.connect(func(st: RecipeData.StationType) -> void: _crafting_ui.open_station(st))
		home.bridge_repair_requested.connect(_on_bridge_repair_requested)
		home.bridge_travel_requested.connect(_on_bridge_travel_requested)
		_current_island_node = home
		GameManager.current_island_id = IslandManager.HOME_INSTANCE_ID
		_apply_restored_player_pos_if_needed(restore_saved_pos)
		return

	if IslandManager.is_home_expansion_id(instance_id):
		var exp: HomeExpansionIsland = HOME_EXPANSION_SCENE.instantiate() as HomeExpansionIsland
		exp.configure(instance_id)
		_island_container.add_child(exp)
		exp.prompt_changed.connect(_on_prompt_changed)
		exp.feedback_emitted.connect(_on_feedback_emitted)
		exp.storage_requested.connect(func() -> void: _storage_ui.open_storage())
		exp.bridge_travel_requested.connect(_on_bridge_travel_requested)
		_current_island_node = exp
		GameManager.current_island_id = instance_id
		_apply_restored_player_pos_if_needed(restore_saved_pos)
		return

	var inst: IslandInstance = IslandManager.get_instance(instance_id)
	var data: IslandData = IslandManager.get_island_data(inst.data_id) if inst != null else null
	var scene_res: PackedScene = FALLBACK_VISITING_SCENE
	if data != null and not data.scene_paths.is_empty():
		var idx: int = clampi(inst.scene_variant_index, 0, data.scene_paths.size() - 1)
		var loaded: Resource = load(data.scene_paths[idx])
		if loaded is PackedScene:
			scene_res = loaded as PackedScene

	var visit: VisitingIsland = scene_res.instantiate() as VisitingIsland
	visit.hydrate(data, inst)
	_island_container.add_child(visit)
	visit.prompt_changed.connect(_on_prompt_changed)
	visit.feedback_emitted.connect(_on_feedback_emitted)
	visit.dock_map_requested.connect(func() -> void: _world_map_ui.open_map(true))
	visit.storage_requested.connect(func() -> void: _storage_ui.open_storage())
	_current_island_node = visit
	GameManager.current_island_id = instance_id
	_apply_restored_player_pos_if_needed(restore_saved_pos)


func _apply_restored_player_pos_if_needed(restore_saved_pos: bool) -> void:
	if not restore_saved_pos or not GameManager.has_saved_player_pos or _current_island_node == null:
		return
	var player: Node2D = _current_island_node.get_node_or_null("YSortEntities/Player") as Node2D
	if player != null:
		player.global_position = GameManager.saved_player_pos


func _refresh_status_hud() -> void:
	_clock_label.text = "Ngày %d • %s" % [TimeManager.day, TimeManager.format_time()]
	_coins_label.text = "%d" % InventoryManager.coins


func _update_daylight() -> void:
	if _daylight_modulate != null:
		_daylight_modulate.color = TimeManager.get_daylight_tint()


func _on_time_changed(_day: int, _hour: int, _minute: int) -> void:
	_refresh_status_hud()
	_update_daylight()


func _on_coins_changed(_amount: int) -> void:
	_refresh_status_hud()


func _on_day_limit_reached(_ended_day: int) -> void:
	var prev_id: String = GameManager.current_island_id
	if prev_id != IslandManager.HOME_INSTANCE_ID:
		_load_island_instance(IslandManager.HOME_INSTANCE_ID)
		IslandManager.finalize_departing_island_if_needed(prev_id, TimeManager.day, TimeManager.get_hour())
	elif _current_island_node is HomeIsland:
		(_current_island_node as HomeIsland).move_player_to_arrival()
	_on_feedback_emitted("Đã quá khuya (01:00)! Bạn trở về Đảo Nhà an toàn không mất đồ — Ngày %d bắt đầu." % TimeManager.day)
	_perform_autosave()


func _on_sleep_requested() -> void:
	if _is_sleeping or _is_traveling:
		return
	_is_sleeping = true
	GameManager.push_control_lock()

	var tween_out: Tween = create_tween()
	tween_out.tween_property(_fade_overlay, "color:a", 1.0, 0.35)
	await tween_out.finished

	TimeManager.sleep_to_next_day()
	_refresh_status_hud()
	_update_daylight()
	_perform_autosave()

	var tween_in: Tween = create_tween()
	tween_in.tween_property(_fade_overlay, "color:a", 0.0, 0.4)
	await tween_in.finished

	GameManager.pop_control_lock()
	_is_sleeping = false
	_on_feedback_emitted("Chào buổi sáng! Ngày %d bắt đầu — hãy kiểm tra luống cây và bản đồ đảo." % TimeManager.day)


func _on_travel_requested(target_instance_id: String) -> void:
	if _is_traveling or _is_sleeping:
		return
	var check: Dictionary = IslandManager.can_travel_to(target_instance_id, true)
	if not bool(check.get("allowed", false)):
		_on_feedback_emitted(String(check.get("reason", "Không thể khởi hành.")))
		return

	_is_traveling = true
	var from_id: String = GameManager.current_island_id
	GameManager.set_session_state(GameManager.SessionState.TRAVELING)
	GameManager.travel_started.emit(from_id, target_instance_id)

	var target_inst: IslandInstance = IslandManager.get_instance(target_instance_id)
	var target_data: IslandData = IslandManager.get_island_data(target_inst.data_id) if target_inst != null else null
	var dest_name: String = target_data.display_name if target_data != null else target_instance_id

	# Cozy automated Balloon flight animation
	_flight_label.text = "Khinh khí cầu đang bay tới %s..." % dest_name
	_flight_balloon.position = Vector2(216.0, 124.0)
	_flight_overlay.visible = true
	_flight_overlay.modulate.a = 0.0

	var tween_in: Tween = create_tween()
	tween_in.set_parallel(true)
	tween_in.tween_property(_flight_overlay, "modulate:a", 1.0, 0.28)
	tween_in.tween_property(_flight_balloon, "position:y", 86.0, 0.85).set_trans(Tween.TRANS_SINE)
	await tween_in.finished

	_load_island_instance(target_instance_id)
	IslandManager.finalize_departing_island_if_needed(from_id, TimeManager.day, TimeManager.get_hour())

	var tween_out: Tween = create_tween()
	tween_out.tween_property(_flight_overlay, "modulate:a", 0.0, 0.3)
	await tween_out.finished
	_flight_overlay.visible = false

	GameManager.set_session_state(GameManager.SessionState.PLAYING)
	GameManager.travel_completed.emit(target_instance_id)
	_is_traveling = false
	_on_feedback_emitted("Đã đáp xuống %s!" % dest_name)
	_perform_autosave()


func _on_prompt_changed(prompt_text: String) -> void:
	_prompt_label.text = prompt_text


func _clear_toast() -> void:
	_toast_label.text = ""
	for child in _toast_icons.get_children():
		child.queue_free()
	_toast_icons.visible = false
	_toast_row.visible = false


func _on_feedback_emitted(message: String, item_ids: Array[StringName] = []) -> void:
	if message.is_empty():
		return
	for child in _toast_icons.get_children():
		child.queue_free()

	var shown_ids: Dictionary = {}
	var icon_count: int = 0
	for item_id in item_ids:
		if item_id == &"" or shown_ids.has(item_id):
			continue
		var data: ItemData = InventoryManager.get_item_data(item_id)
		if data == null or data.icon == null:
			continue
		shown_ids[item_id] = true
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.texture = data.icon
		icon_rect.custom_minimum_size = Vector2(16, 16)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_icons.add_child(icon_rect)
		icon_count += 1

	_toast_icons.visible = icon_count > 0
	_toast_label.text = message
	_toast_row.visible = true
	_toast_timer = TOAST_DURATION_SEC


func _on_island_spawned(instance: IslandInstance) -> void:
	var data: IslandData = IslandManager.get_island_data(instance.data_id)
	var name_str: String = data.display_name if data != null else instance.instance_id
	_on_feedback_emitted("Đảo mới xuất hiện: %s (nhấn M để xem bản đồ)!" % name_str)
	_perform_autosave()


func _on_island_anchored(_instance_id: String) -> void:
	_perform_autosave()


func _on_island_warning(_instance_id: String, reason: String) -> void:
	_on_feedback_emitted(reason)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if _bridge_confirm_overlay.visible:
		_close_bridge_confirm()
		get_viewport().set_input_as_handled()
		return
	if _pause_overlay.visible:
		_close_pause_menu()
		get_viewport().set_input_as_handled()
		return
	if not GameManager.is_control_locked() and not _is_sleeping and not _is_traveling:
		_open_pause_menu()
		get_viewport().set_input_as_handled()


func _sync_active_island_state() -> void:
	if _current_island_node is HomeIsland:
		(_current_island_node as HomeIsland).sync_farm_to_instance()
	elif _current_island_node is HomeExpansionIsland:
		(_current_island_node as HomeExpansionIsland).sync_farm_to_instance()
	if _current_island_node != null:
		var player: Node2D = _current_island_node.get_node_or_null("YSortEntities/Player") as Node2D
		if player != null:
			GameManager.saved_player_pos = player.global_position
			GameManager.has_saved_player_pos = true


func _perform_autosave() -> void:
	_sync_active_island_state()
	SaveManager.save_game()


func _open_pause_menu() -> void:
	if _pause_overlay.visible:
		return
	_load_btn.disabled = not SaveManager.has_save()
	_pause_overlay.visible = true
	GameManager.push_control_lock()


func _close_pause_menu() -> void:
	if not _pause_overlay.visible:
		return
	_pause_overlay.visible = false
	GameManager.pop_control_lock()


func _on_manual_save_pressed() -> void:
	_sync_active_island_state()
	var res: Dictionary = SaveManager.save_game()
	_close_pause_menu()
	if bool(res.get("ok", false)):
		_on_feedback_emitted("Đã lưu game thành công (Ngày %d • %s)!" % [TimeManager.day, TimeManager.format_time()])
	else:
		_on_feedback_emitted("Lỗi lưu game: %s" % String(res.get("error", "")))


func _on_manual_load_pressed() -> void:
	_close_pause_menu()
	var res: Dictionary = SaveManager.load_game()
	if bool(res.get("ok", false)):
		_load_island_instance(GameManager.current_island_id, true)
		_refresh_status_hud()
		_update_daylight()
		if bool(res.get("recovered_from_backup", false)):
			_on_feedback_emitted(String(res.get("message", "Đã khôi phục từ bản sao lưu (.bak)!")))
		else:
			_on_feedback_emitted("Đã tải lại bản lưu Ngày %d • %s!" % [TimeManager.day, TimeManager.format_time()])
	else:
		_on_feedback_emitted("Không thể tải bản lưu: %s" % String(res.get("error", "")))


func _on_new_game_pressed() -> void:
	_close_pause_menu()
	TimeManager.reset_for_new_game()
	IslandManager.reset_world()
	InventoryManager.reset_bag()
	InventoryManager.reset_storage()
	InventoryManager.tool_tiers.clear()
	InventoryManager.coins = 100
	InventoryManager.seed_starter_loadout()
	InventoryManager.coins_changed.emit(InventoryManager.coins)
	_load_island_instance(IslandManager.HOME_INSTANCE_ID)
	_refresh_status_hud()
	_update_daylight()
	_on_feedback_emitted("Đã bắt đầu lượt chơi mới từ Ngày 1!")


func _on_bridge_repair_requested(bridge_key: StringName, spec: Dictionary) -> void:
	if _bridge_confirm_overlay.visible:
		return
	_pending_bridge_key = bridge_key
	_pending_bridge_travel_id = ""
	_pending_bridge_travel_name = ""
	_bridge_confirm_label.text = "Sửa %s" % String(spec.get("name", "Cầu gỗ"))

	for child in _bridge_cost_box.get_children():
		child.queue_free()

	var all_ok: bool = true
	var ings: Dictionary = spec.get("ingredients", {}) as Dictionary
	for k in ings.keys():
		var ing_id: StringName = StringName(k)
		var need: int = int(ings[k])
		var have: int = InventoryManager.count_item(ing_id)
		var enough: bool = have >= need
		if not enough:
			all_ok = false
		var data: ItemData = InventoryManager.get_item_data(ing_id)
		var nm: String = data.display_name if data != null else String(ing_id)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.texture = data.icon if data != null else null
		icon_rect.custom_minimum_size = Vector2(14, 14)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon_rect)

		var lbl: Label = Label.new()
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "%s: %d / %d" % [nm, have, need]
		lbl.add_theme_color_override("font_color", Color(0.20, 0.48, 0.26, 1.0) if enough else Color(0.72, 0.22, 0.20, 1.0))
		row.add_child(lbl)
		_bridge_cost_box.add_child(row)

	var coin_need: int = int(spec.get("coins", 0))
	if coin_need > 0:
		var coin_ok: bool = InventoryManager.coins >= coin_need
		if not coin_ok:
			all_ok = false
		var coin_row: HBoxContainer = HBoxContainer.new()
		coin_row.add_theme_constant_override("separation", 5)
		var coin_icon: TextureRect = TextureRect.new()
		coin_icon.texture = COIN_ICON_TEX
		coin_icon.custom_minimum_size = Vector2(14, 14)
		coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin_row.add_child(coin_icon)
		var coin_lbl: Label = Label.new()
		coin_lbl.add_theme_font_size_override("font_size", 11)
		coin_lbl.text = "%d / %d" % [InventoryManager.coins, coin_need]
		coin_lbl.add_theme_color_override("font_color", Color(0.58, 0.36, 0.10, 1.0) if coin_ok else Color(0.72, 0.22, 0.20, 1.0))
		coin_row.add_child(coin_lbl)
		_bridge_cost_box.add_child(coin_row)

	_bridge_confirm_ok_btn.disabled = not all_ok
	_bridge_confirm_ok_btn.text = "Sửa cầu" if all_ok else "Chưa đủ"
	_bridge_confirm_overlay.visible = true
	GameManager.push_control_lock()


func _on_bridge_travel_requested(target_instance_id: String, dest_name: String) -> void:
	if _bridge_confirm_overlay.visible or _is_traveling or _is_sleeping:
		return
	_pending_bridge_key = &""
	_pending_bridge_travel_id = target_instance_id
	_pending_bridge_travel_name = dest_name
	_bridge_confirm_label.text = "Qua cầu sang %s?" % dest_name

	for child in _bridge_cost_box.get_children():
		child.queue_free()
	var hint_lbl: Label = Label.new()
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.38, 0.25, 0.2, 1.0))
	hint_lbl.text = "Bạn có thể đi qua cầu quay lại bất cứ lúc nào."
	_bridge_cost_box.add_child(hint_lbl)

	_bridge_confirm_ok_btn.disabled = false
	_bridge_confirm_ok_btn.text = "Đi qua"
	_bridge_confirm_overlay.visible = true
	GameManager.push_control_lock()


func _close_bridge_confirm() -> void:
	_pending_bridge_key = &""
	_pending_bridge_travel_id = ""
	_pending_bridge_travel_name = ""
	if _bridge_confirm_overlay.visible:
		_bridge_confirm_overlay.visible = false
		GameManager.pop_control_lock()


func _on_bridge_confirm_ok() -> void:
	var key: StringName = _pending_bridge_key
	var travel_id: String = _pending_bridge_travel_id
	var travel_name: String = _pending_bridge_travel_name
	_close_bridge_confirm()

	if not travel_id.is_empty():
		_cross_bridge_to(travel_id, travel_name)
		return

	if key == &"" or not (_current_island_node is HomeIsland):
		return
	var res: Dictionary = (_current_island_node as HomeIsland).complete_bridge_repair(key)
	_on_feedback_emitted(String(res.get("message", "")))
	if bool(res.get("ok", false)):
		_perform_autosave()


func _cross_bridge_to(target_instance_id: String, dest_name: String) -> void:
	if _is_traveling or _is_sleeping:
		return
	_is_traveling = true
	GameManager.push_control_lock()
	var t_out: Tween = create_tween()
	t_out.tween_property(_fade_overlay, "color:a", 1.0, 0.2)
	await t_out.finished

	_load_island_instance(target_instance_id)

	var t_in: Tween = create_tween()
	t_in.tween_property(_fade_overlay, "color:a", 0.0, 0.22)
	await t_in.finished
	GameManager.pop_control_lock()
	_is_traveling = false
	_on_feedback_emitted("Đã tới %s!" % dest_name)
	_perform_autosave()
