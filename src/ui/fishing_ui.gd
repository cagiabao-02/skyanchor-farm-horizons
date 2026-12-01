class_name FishingUI
extends Control
## Cozy Sky Fishing timing minigame UI:
## Press Left Click / Space when the bobber enters the green sky-sweet-spot to reel in a Sky Fish!

signal fish_caught(fish_id: StringName)
signal fishing_missed(reason: String)

const FISHING_ENERGY_COST: int = 4
const BAR_WIDTH: float = 200.0
const SWEET_SPOT_WIDTH: float = 46.0
const BOBBER_SPEED: float = 195.0

const SKY_FISH_IDS: Array[StringName] = [
	&"fish_cloud_minnow",
	&"fish_breeze_carp",
	&"fish_sun_koi",
	&"fish_mist_eel",
	&"fish_star_whale",
]

@onready var _panel: PanelContainer = $Center/Panel
@onready var _bar_bg: ColorRect = $Center/Panel/VBox/BarTrack
@onready var _sweet_spot: ColorRect = $Center/Panel/VBox/BarTrack/SweetSpot
@onready var _bobber: ColorRect = $Center/Panel/VBox/BarTrack/Bobber
@onready var _hint_label: Label = $Center/Panel/VBox/HintLabel

var _active: bool = false
var _bobber_x: float = 0.0
var _bobber_dir: float = 1.0
var _sweet_x: float = 76.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	visible = false
	_rng.randomize()


static func roll_sky_fish(season: int, weather: int, hour: int, rng: RandomNumberGenerator = null) -> StringName:
	var r: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()

	var weights: Array[Dictionary] = [
		{ "id": &"fish_cloud_minnow", "w": 42 },
		{ "id": &"fish_breeze_carp", "w": 30 },
		{ "id": &"fish_sun_koi", "w": 18 if (season == 0 or season == 1) else 8 },
		{ "id": &"fish_mist_eel", "w": 22 if (weather == 1 or season == 2) else 8 },
		{ "id": &"fish_star_whale", "w": 16 if (hour >= 19 or hour < 6 or season == 3) else 4 },
	]
	var total: int = 0
	for entry in weights:
		total += int(entry["w"])
	var roll: int = r.randi_range(1, maxi(1, total))
	var acc: int = 0
	for entry in weights:
		acc += int(entry["w"])
		if roll <= acc:
			return StringName(entry["id"])
	return &"fish_cloud_minnow"


func start_fishing() -> void:
	if _active or GameManager.is_control_locked():
		return
	if not GameManager.consume_energy(FISHING_ENERGY_COST):
		return
	AudioManager.play_sfx(&"water")
	_active = true
	visible = true
	GameManager.push_control_lock()

	_sweet_x = _rng.randf_range(24.0, BAR_WIDTH - SWEET_SPOT_WIDTH - 24.0)
	_sweet_spot.position.x = _sweet_x
	_sweet_spot.size.x = SWEET_SPOT_WIDTH
	_bobber_x = 4.0
	_bobber_dir = 1.0
	_bobber.position.x = _bobber_x
	var use_key: String = AudioManager.get_action_key_label(&"use_tool")
	_hint_label.text = "Nhấn [Chuột trái / %s] khi phao vào vùng xanh! (Esc: Hủy)" % use_key


func cancel_fishing() -> void:
	if not _active:
		return
	_active = false
	visible = false
	GameManager.pop_control_lock()


func _process(delta: float) -> void:
	if not _active:
		return
	_bobber_x += _bobber_dir * BOBBER_SPEED * delta
	var max_x: float = BAR_WIDTH - _bobber.size.x - 2.0
	if _bobber_x >= max_x:
		_bobber_x = max_x
		_bobber_dir = -1.0
	elif _bobber_x <= 2.0:
		_bobber_x = 2.0
		_bobber_dir = 1.0
	_bobber.position.x = _bobber_x


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("pause"):
		cancel_fishing()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("use_tool") or event.is_action_pressed("ui_accept"):
		_resolve_catch()
		get_viewport().set_input_as_handled()


func _resolve_catch() -> void:
	var bobber_center: float = _bobber_x + _bobber.size.x * 0.5
	var hit: bool = bobber_center >= _sweet_x and bobber_center <= (_sweet_x + SWEET_SPOT_WIDTH)
	cancel_fishing()

	if not hit:
		AudioManager.play_sfx(&"error")
		fishing_missed.emit("Cá mây đã tuột khỏi dây! Thử lại nhé.")
		return

	var caught_id: StringName = roll_sky_fish(
		int(TimeManager.get_season()),
		int(TimeManager.current_weather),
		TimeManager.get_hour(),
		_rng
	)
	if not InventoryManager.can_add_item(caught_id, 1):
		InventoryManager.inventory_full.emit(caught_id)
		AudioManager.play_sfx(&"error")
		fishing_missed.emit("Túi đồ đã đầy! Cá mây bơi lại vào đám mây.")
		return

	InventoryManager.add_item(caught_id, 1)
	AudioManager.play_sfx(&"pickup")
	fish_caught.emit(caught_id)
