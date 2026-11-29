class_name Main
extends Node
## Root game scene matching ARCHITECTURE.md Scene Tree.

const HOME_ISLAND_SCENE: PackedScene = preload("res://scenes/islands/home_island.tscn")
const TOAST_DURATION_SEC: float = 2.8

@onready var _island_container: Node2D = $WorldRoot/IslandContainer
@onready var _daylight_modulate: CanvasModulate = $WorldRoot/DaylightModulate
@onready var _clock_label: Label = $UI/HUD/StatusPanel/StatusRow/ClockLabel
@onready var _coins_label: Label = $UI/HUD/StatusPanel/StatusRow/CoinsLabel
@onready var _prompt_label: Label = $UI/HUD/PromptLabel
@onready var _toast_label: Label = $UI/HUD/ToastLabel
@onready var _world_map_ui: WorldMapUI = $UI/WorldMapUI
@onready var _fade_overlay: ColorRect = $UI/FadeOverlay

var _current_home_island: HomeIsland = null
var _toast_timer: float = 0.0
var _is_sleeping: bool = false


func _ready() -> void:
	_prompt_label.text = ""
	_toast_label.text = ""
	_fade_overlay.color = Color(0.05, 0.06, 0.12, 0.0)

	TimeManager.time_changed.connect(_on_time_changed)
	TimeManager.day_limit_reached.connect(_on_day_limit_reached)
	InventoryManager.coins_changed.connect(_on_coins_changed)
	IslandManager.island_spawned.connect(_on_island_spawned)
	IslandManager.island_warning.connect(_on_island_warning)
	_world_map_ui.travel_requested.connect(_on_travel_requested)

	_load_home_island()
	_refresh_status_hud()
	_update_daylight()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.text = ""


func _load_home_island() -> void:
	for child in _island_container.get_children():
		child.queue_free()

	var island: HomeIsland = HOME_ISLAND_SCENE.instantiate() as HomeIsland
	_island_container.add_child(island)
	island.prompt_changed.connect(_on_prompt_changed)
	island.feedback_emitted.connect(_on_feedback_emitted)
	island.sleep_requested.connect(_on_sleep_requested)
	island.dock_map_requested.connect(func() -> void: _world_map_ui.open_map(true))
	_current_home_island = island
	GameManager.current_island_id = "home"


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
	if _current_home_island != null:
		_current_home_island.move_player_to_arrival()
	_on_feedback_emitted("Đã quá khuya (01:00)! Bạn trở về nhà nghỉ ngơi an toàn — Ngày %d bắt đầu." % TimeManager.day)


func _on_sleep_requested() -> void:
	if _is_sleeping:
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
	_on_feedback_emitted("Chào buổi sáng! Ngày %d bắt đầu — hãy kiểm tra luống cây." % TimeManager.day)


func _on_prompt_changed(prompt_text: String) -> void:
	_prompt_label.text = prompt_text


func _on_feedback_emitted(message: String) -> void:
	_toast_label.text = message
	_toast_timer = TOAST_DURATION_SEC


func _on_island_spawned(instance: IslandInstance) -> void:
	var data: IslandData = IslandManager.get_island_data(instance.data_id)
	var name_str: String = data.display_name if data != null else instance.instance_id
	_on_feedback_emitted("Đảo mới xuất hiện: %s (nhấn M để xem bản đồ)!" % name_str)


func _on_island_warning(_instance_id: String, reason: String) -> void:
	_on_feedback_emitted(reason)


func _on_travel_requested(instance_id: String) -> void:
	var inst: IslandInstance = IslandManager.get_instance(instance_id)
	var data: IslandData = IslandManager.get_island_data(inst.data_id) if inst != null else null
	var name_str: String = data.display_name if data != null else instance_id
	_on_feedback_emitted("Điểm đến hợp lệ: %s — Chuyến bay khinh khí cầu sẽ kích hoạt ở mốc P3!" % name_str)
