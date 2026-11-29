class_name Main
extends Node
## Root game scene matching ARCHITECTURE.md Scene Tree.
## Orchestrates HomeIsland & Hybrid VisitingIsland loading, automated Balloon travel,
## safe 01:00 return, sleep transitions, and UI overlays.

const HOME_ISLAND_SCENE: PackedScene = preload("res://scenes/islands/home_island.tscn")
const FALLBACK_VISITING_SCENE: PackedScene = preload("res://scenes/islands/forest_01.tscn")
const TOAST_DURATION_SEC: float = 3.0

@onready var _island_container: Node2D = $WorldRoot/IslandContainer
@onready var _daylight_modulate: CanvasModulate = $WorldRoot/DaylightModulate
@onready var _clock_label: Label = $UI/HUD/StatusPanel/StatusRow/ClockLabel
@onready var _coins_label: Label = $UI/HUD/StatusPanel/StatusRow/CoinsLabel
@onready var _prompt_label: Label = $UI/HUD/PromptLabel
@onready var _toast_row: HBoxContainer = $UI/HUD/ToastRow
@onready var _toast_icons: HBoxContainer = $UI/HUD/ToastRow/ToastIcons
@onready var _toast_label: Label = $UI/HUD/ToastRow/ToastLabel
@onready var _world_map_ui: WorldMapUI = $UI/WorldMapUI
@onready var _storage_ui: StorageUI = $UI/StorageUI
@onready var _flight_overlay: ColorRect = $UI/BalloonFlightOverlay
@onready var _flight_balloon: TextureRect = $UI/BalloonFlightOverlay/FlightBalloon
@onready var _flight_label: Label = $UI/BalloonFlightOverlay/FlightLabel
@onready var _fade_overlay: ColorRect = $UI/FadeOverlay

var _current_island_node: Node2D = null
var _toast_timer: float = 0.0
var _is_sleeping: bool = false
var _is_traveling: bool = false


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
	_world_map_ui.travel_requested.connect(_on_travel_requested)

	_load_island_instance(IslandManager.HOME_INSTANCE_ID)
	_refresh_status_hud()
	_update_daylight()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_clear_toast()


func _load_island_instance(instance_id: String) -> void:
	# Persist HomeIsland farm plots before unloading
	if _current_island_node is HomeIsland:
		(_current_island_node as HomeIsland).sync_farm_to_instance()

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
		_current_island_node = home
		GameManager.current_island_id = IslandManager.HOME_INSTANCE_ID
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
	_current_island_node = visit
	GameManager.current_island_id = instance_id


func _refresh_status_hud() -> void:
	_clock_label.text = "Ngày %d • %s" % [TimeManager.day, TimeManager.format_time()]
	_coins_label.text = "%d Xu" % InventoryManager.coins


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


func _on_island_warning(_instance_id: String, reason: String) -> void:
	_on_feedback_emitted(reason)
