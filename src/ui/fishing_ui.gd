class_name FishingUI
extends Control
## Cozy Sky Fishing timing minigame UI:
## Press Left Click / Space when the bobber enters the green sky-sweet-spot to reel in a Sky Fish!

signal fish_caught(fish_id: StringName)
signal fishing_missed(reason: String)
signal fishing_ended()

const FISHING_ENERGY_COST: int = 4
const BITE_WAIT_MIN_MINUTES: int = 20
const BITE_WAIT_MAX_MINUTES: int = 40
const LINE_SNAP_CHANCE: float = 0.10
const BAR_WIDTH: float = 200.0
const SWEET_SPOT_WIDTH: float = 46.0
const BOBBER_SPEED: float = 195.0
const CATCH_DEBOUNCE_MSEC: int = 140
const BTN_TEX_REEL: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const BTN_TEX_CANCEL: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")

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
@onready var _progress_label: Label = $Center/Panel/VBox/ProgressLabel
@onready var _progress_fill: ColorRect = $Center/Panel/VBox/ProgressTrack/ProgressFill
@onready var _hint_label: Label = $Center/Panel/VBox/HintLabel

var _active: bool = false
var _bobber_x: float = 0.0
var _bobber_dir: float = 1.0
var _sweet_x: float = 76.0
var _reel_progress: float = 0.0
var _last_catch_msec: int = 0
var _reel_btn: Button = null
var _cancel_btn: Button = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func roll_reel_gain(rng: RandomNumberGenerator = null) -> int:
	var r: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	return r.randi_range(0, 100)


static func roll_bite_wait_minutes(rng: RandomNumberGenerator = null) -> int:
	var r: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	return r.randi_range(BITE_WAIT_MIN_MINUTES, BITE_WAIT_MAX_MINUTES)


static func roll_line_snapped(rng: RandomNumberGenerator = null) -> bool:
	var r: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	return r.randf() < LINE_SNAP_CHANCE


## Returns true only if the player is standing near an island edge AND casting outward
## toward the sky/clouds (never inward onto land).
static func is_valid_cloud_cast(
	player_cell: Vector2i,
	target_cell: Vector2i,
	island_width: int,
	island_height: int,
	player_facing: int = 0
) -> bool:
	var dir: Vector2i = target_cell - player_cell
	var cast_facing: int = player_facing
	if dir != Vector2i.ZERO:
		if absi(dir.x) > absi(dir.y):
			cast_facing = 3 if dir.x > 0 else 2 # RIGHT=3, LEFT=2
		else:
			cast_facing = 0 if dir.y > 0 else 1 # DOWN=0, UP=1
	match cast_facing:
		2: # LEFT -> must be on/near left edge
			return player_cell.x <= 1
		3: # RIGHT -> must be on/near right edge
			return player_cell.x >= island_width - 2
		1: # UP -> must be on/near top edge
			return player_cell.y <= 1
		0: # DOWN -> must be on/near bottom edge
			return player_cell.y >= island_height - 2
	return false


func _ready() -> void:
	visible = false
	_rng.randomize()
	_build_mobile_action_buttons()


func _make_btn_box(tex: Texture2D) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 6.0
	sb.texture_margin_top = 5.0
	sb.texture_margin_right = 6.0
	sb.texture_margin_bottom = 6.0
	sb.content_margin_left = 8.0
	sb.content_margin_top = 4.0
	sb.content_margin_right = 8.0
	sb.content_margin_bottom = 4.0
	return sb


func _build_mobile_action_buttons() -> void:
	var vbox: VBoxContainer = $Center/Panel/VBox as VBoxContainer
	if vbox == null or _reel_btn != null:
		return
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "FishingActionRow"
	row.add_theme_constant_override("separation", 6)
	vbox.add_child(row)

	var sb_reel: StyleBoxTexture = _make_btn_box(BTN_TEX_REEL)
	var sb_cancel: StyleBoxTexture = _make_btn_box(BTN_TEX_CANCEL)

	_reel_btn = Button.new()
	_reel_btn.name = "ReelButton"
	_reel_btn.text = "KÉO CẦN!"
	_reel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reel_btn.custom_minimum_size = Vector2(0, 28)
	_reel_btn.add_theme_font_size_override("font_size", 11)
	_reel_btn.add_theme_color_override("font_color", Color(0.24, 0.14, 0.11, 1.0))
	_reel_btn.add_theme_stylebox_override("normal", sb_reel)
	_reel_btn.add_theme_stylebox_override("hover", sb_reel)
	_reel_btn.add_theme_stylebox_override("pressed", sb_cancel)
	_reel_btn.button_down.connect(_on_reel_button_down)
	row.add_child(_reel_btn)

	_cancel_btn = Button.new()
	_cancel_btn.name = "CancelFishingButton"
	_cancel_btn.text = "Hủy"
	_cancel_btn.custom_minimum_size = Vector2(46, 28)
	_cancel_btn.add_theme_font_size_override("font_size", 10)
	_cancel_btn.add_theme_color_override("font_color", Color(0.35, 0.20, 0.16, 1.0))
	_cancel_btn.add_theme_stylebox_override("normal", sb_cancel)
	_cancel_btn.add_theme_stylebox_override("hover", sb_reel)
	_cancel_btn.add_theme_stylebox_override("pressed", sb_cancel)
	_cancel_btn.pressed.connect(cancel_fishing)
	row.add_child(_cancel_btn)


func _on_reel_button_down() -> void:
	if not _active:
		return
	_resolve_catch()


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


func start_fishing(consume_energy_now: bool = true) -> void:
	if _active or GameManager.is_control_locked():
		return
	if consume_energy_now and not GameManager.consume_energy(FISHING_ENERGY_COST):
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
	_reel_progress = 0.0
	_last_catch_msec = Time.get_ticks_msec()
	_update_progress_bar(0)
	var use_key: String = AudioManager.get_action_key_label(&"use_tool")
	var is_touch: bool = AudioManager != null and AudioManager.is_touch_controls_enabled()
	if is_touch:
		_hint_label.text = "Chạm nút [KÉO CẦN!] khi phao vào vùng xanh để nạp đầy 100%%!"
	else:
		_hint_label.text = "Nhấn [KÉO CẦN! / Chuột trái / %s] vào vùng xanh! (Esc: Hủy)" % use_key


func _update_progress_bar(last_gain: int = -1) -> void:
	var pct: int = clampi(int(round(_reel_progress)), 0, 100)
	if _progress_fill != null:
		_progress_fill.size.x = (BAR_WIDTH - 2.0) * (float(pct) / 100.0)
	if _progress_label != null:
		if last_gain >= 0:
			_progress_label.text = "Năng lượng kéo cần: %d%% (+%d%%)" % [pct, last_gain]
		else:
			_progress_label.text = "Năng lượng kéo cần: %d%%" % pct


func cancel_fishing() -> void:
	if not _active:
		return
	_active = false
	visible = false
	GameManager.pop_control_lock()
	fishing_ended.emit()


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
	# Let dedicated Reel & Cancel buttons handle pointer/touch directly (prevents double-trigger on mobile!)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if _cancel_btn != null and _cancel_btn.get_global_rect().has_point(mb.global_position):
			return
		if _reel_btn != null and _reel_btn.get_global_rect().has_point(mb.global_position):
			return
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if _cancel_btn != null and _cancel_btn.get_global_rect().has_point(st.position):
			return
		if _reel_btn != null and _reel_btn.get_global_rect().has_point(st.position):
			return
		if st.pressed:
			_resolve_catch()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("use_tool") or event.is_action_pressed("ui_accept"):
		_resolve_catch()
		get_viewport().set_input_as_handled()


func _resolve_catch() -> void:
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_catch_msec < CATCH_DEBOUNCE_MSEC:
		return
	_last_catch_msec = now_ms
	var bobber_center: float = _bobber_x + _bobber.size.x * 0.5
	var hit: bool = bobber_center >= _sweet_x and bobber_center <= (_sweet_x + SWEET_SPOT_WIDTH)

	if not hit:
		cancel_fishing()
		AudioManager.play_sfx(&"error")
		fishing_missed.emit("Cá mây đã tuột khỏi dây! Thử lại nhé.")
		return

	var gain: int = roll_reel_gain(_rng)
	_reel_progress = minf(100.0, _reel_progress + float(gain))
	_update_progress_bar(gain)

	if _reel_progress < 100.0:
		AudioManager.play_sfx(&"water" if gain > 0 else &"ui_click")
		_sweet_x = _rng.randf_range(20.0, BAR_WIDTH - SWEET_SPOT_WIDTH - 20.0)
		_sweet_spot.position.x = _sweet_x
		if gain == 0:
			_hint_label.text = "Cá giật nhẹ (+0%%)! Cố gắng bấm tiếp nhé!"
		else:
			_hint_label.text = "Kéo trúng +%d%%! Tiếp tục nạp đầy 100%%!" % gain
		return

	cancel_fishing()
	if roll_line_snapped(_rng):
		AudioManager.play_sfx(&"error")
		fishing_missed.emit("Tách! Dây câu bị đứt ngay lúc kéo lên — cá mây đã thoát mất!")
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
	var qm_fish: Node = get_node_or_null("/root/QuestManager")
	if qm_fish != null:
		qm_fish.call("record_action", "fished", 1)
	AudioManager.play_sfx(&"pickup")
	fish_caught.emit(caught_id)
