class_name PlayerController
extends CharacterBody2D
## 8-direction top-down character controller with 4-direction walk & tool animations.

enum Facing {
	DOWN = 0,
	UP = 1,
	LEFT = 2,
	RIGHT = 3,
}

signal tool_action_triggered(tool_id: StringName, target_cell: Vector2i)

const TOOL_ROW_OFFSET: Dictionary = {
	&"tool_hoe": 0,
	&"tool_axe": 4,
	&"tool_watering_can": 8,
	&"tool_pickaxe": 12,
}

const TOOL_ENERGY_COST: Dictionary = {
	&"tool_hoe": 2,
	&"tool_watering_can": 2,
	&"tool_axe": 3,
	&"tool_pickaxe": 3,
}

const WALK_SEQUENCE: Array[int] = [2, 0, 3, 1]
const IDLE_FPS: float = 2.4
const WALK_FPS: float = 8.0
const ACTION_WINDUP_SEC: float = 0.11
const ACTION_STRIKE_SEC: float = 0.14

@export var move_speed: float = 84.0

var facing: Facing = Facing.DOWN
var _anim_timer: float = 0.0
var _walk_step_index: int = 0
var _idle_frame: int = 0
var _is_performing_action: bool = false
var _action_timer: float = 0.0
var _action_phase: int = 0
var _active_tool_id: StringName = &""
var _pending_target_cell: Vector2i = Vector2i.ZERO
var _is_passing_out: bool = false

@onready var _walk_sprite: Sprite2D = $WalkSprite
@onready var _action_sprite: Sprite2D = $ActionSprite


func _ready() -> void:
	_action_sprite.visible = false
	_walk_sprite.visible = true
	_update_walk_frame()


func _physics_process(delta: float) -> void:
	if _is_passing_out:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if GameManager.is_control_locked():
		velocity = Vector2.ZERO
		move_and_slide()
		_update_idle_animation(delta)
		return

	if _is_performing_action:
		velocity = Vector2.ZERO
		move_and_slide()
		_update_tool_action(delta)
		return

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_dir * move_speed
	move_and_slide()

	if input_dir.length_squared() > 0.001:
		_update_facing_from_vector(input_dir)
		_update_walk_animation(delta)
	else:
		_update_idle_animation(delta)


func get_feet_cell() -> Vector2i:
	return GridConstants.world_to_cell(global_position)


func is_performing_action() -> bool:
	return _is_performing_action


func play_tool_action(tool_id: StringName, target_cell: Vector2i) -> bool:
	if _is_performing_action or GameManager.is_control_locked():
		return false
	if not TOOL_ROW_OFFSET.has(tool_id):
		return false

	var cost: int = int(TOOL_ENERGY_COST.get(tool_id, 2))
	if not GameManager.consume_energy(cost):
		var audio_err: Node = get_node_or_null("/root/AudioManager")
		if audio_err != null:
			audio_err.call("play_sfx", &"error")
		return false

	var target_world: Vector2 = GridConstants.cell_to_world_center(target_cell)
	var delta_vec: Vector2 = target_world - global_position
	if delta_vec.length_squared() > 1.0:
		_update_facing_from_vector(delta_vec)

	_is_performing_action = true
	_action_timer = 0.0
	_action_phase = 0
	_active_tool_id = tool_id
	_pending_target_cell = target_cell

	_walk_sprite.visible = false
	_action_sprite.visible = true
	_action_sprite.scale = Vector2(0.94, 1.08)
	_apply_action_frame(0)
	return true


func _update_tool_action(delta: float) -> void:
	_action_timer += delta
	if _action_phase == 0 and _action_timer >= ACTION_WINDUP_SEC:
		_action_phase = 1
		_apply_action_frame(1)
		_action_sprite.scale = Vector2(1.10, 0.90)
		var audio_node: Node = get_node_or_null("/root/AudioManager")
		if audio_node != null:
			if _active_tool_id == &"tool_watering_can":
				audio_node.call("play_sfx", &"water")
			else:
				audio_node.call("play_sfx", &"swing")
		tool_action_triggered.emit(_active_tool_id, _pending_target_cell)
	elif _action_phase == 1:
		_action_sprite.scale = _action_sprite.scale.lerp(Vector2.ONE, clampf(delta * 16.0, 0.0, 1.0))
		if _action_timer >= ACTION_WINDUP_SEC + ACTION_STRIKE_SEC:
			_is_performing_action = false
			_action_sprite.scale = Vector2.ONE
			_action_sprite.visible = false
			_walk_sprite.visible = true
			_update_walk_frame()


func _apply_action_frame(phase: int) -> void:
	var base_row: int = int(TOOL_ROW_OFFSET.get(_active_tool_id, 0))
	var row: int = base_row + int(facing)
	_action_sprite.frame_coords = Vector2i(phase, row)


func _update_facing_from_vector(dir: Vector2) -> void:
	if absf(dir.x) > absf(dir.y):
		facing = Facing.RIGHT if dir.x > 0.0 else Facing.LEFT
	else:
		facing = Facing.DOWN if dir.y > 0.0 else Facing.UP


func _update_walk_animation(delta: float) -> void:
	_anim_timer += delta
	var frame_duration: float = 1.0 / WALK_FPS
	if _anim_timer >= frame_duration:
		_anim_timer -= frame_duration
		_walk_step_index = (_walk_step_index + 1) % WALK_SEQUENCE.size()
	_walk_sprite.frame_coords = Vector2i(WALK_SEQUENCE[_walk_step_index], int(facing))


func _update_idle_animation(delta: float) -> void:
	_anim_timer += delta
	var frame_duration: float = 1.0 / IDLE_FPS
	if _anim_timer >= frame_duration:
		_anim_timer -= frame_duration
		_idle_frame = 1 - _idle_frame
	_walk_sprite.frame_coords = Vector2i(_idle_frame, int(facing))


func _update_walk_frame() -> void:
	_walk_sprite.frame_coords = Vector2i(_idle_frame, int(facing))


## Stardew-style 01:00 nodding-off & slumping animation with floating "Zzz...".
func play_pass_out_animation() -> void:
	_is_passing_out = true
	_is_performing_action = false
	velocity = Vector2.ZERO
	facing = Facing.DOWN
	_action_sprite.visible = false
	_walk_sprite.visible = true
	_walk_sprite.frame_coords = Vector2i(0, int(Facing.DOWN))
	_walk_sprite.rotation = 0.0
	_walk_sprite.scale = Vector2.ONE
	# Pivot around the character's right foot so falling clockwise keeps the right foot planted
	_walk_sprite.position = Vector2(3.0, 0.0)
	_walk_sprite.offset = Vector2(-3.0, -8.0)

	# Brief pause so the player notices 01:00 has hit and movement stopped
	await get_tree().create_timer(0.55).timeout

	# Spawn floating "Zzz..." pixel label above player's head
	var zzz: Label = Label.new()
	zzz.text = "Zzz..."
	zzz.position = Vector2(-12.0, -28.0)
	zzz.z_index = 30
	zzz.add_theme_font_size_override("font_size", 10)
	zzz.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0, 1.0))
	zzz.add_theme_color_override("font_shadow_color", Color(0.14, 0.14, 0.24, 0.9))
	zzz.add_theme_constant_override("shadow_offset_x", 1)
	zzz.add_theme_constant_override("shadow_offset_y", 1)
	add_child(zzz)

	var z_tween: Tween = create_tween()
	z_tween.set_parallel(true)
	z_tween.tween_property(zzz, "position:y", -48.0, 2.8).set_trans(Tween.TRANS_SINE)
	z_tween.tween_property(zzz, "modulate:a", 0.0, 0.65).set_delay(2.15)

	# Slow sleepy nodding off twice, then tipping clockwise onto the grass around the right foot
	var nod: Tween = create_tween()
	nod.tween_property(_walk_sprite, "rotation_degrees", 12.0, 0.45).set_trans(Tween.TRANS_SINE)
	nod.tween_interval(0.15)
	nod.tween_property(_walk_sprite, "rotation_degrees", -4.0, 0.22).set_trans(Tween.TRANS_SINE)
	nod.tween_interval(0.12)
	nod.tween_property(_walk_sprite, "rotation_degrees", 18.0, 0.55).set_trans(Tween.TRANS_SINE)
	nod.tween_interval(0.18)
	nod.tween_property(_walk_sprite, "rotation_degrees", 5.0, 0.20).set_trans(Tween.TRANS_SINE)
	nod.tween_property(_walk_sprite, "rotation_degrees", 86.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	nod.parallel().tween_property(_walk_sprite, "scale", Vector2(1.04, 0.94), 0.55)
	nod.tween_interval(0.65)
	await nod.finished

	if is_instance_valid(zzz):
		zzz.queue_free()


func reset_posture() -> void:
	_is_passing_out = false
	_is_performing_action = false
	_walk_sprite.rotation = 0.0
	_walk_sprite.scale = Vector2.ONE
	_walk_sprite.position = Vector2.ZERO
	_walk_sprite.offset = Vector2(0.0, -8.0)
	_walk_sprite.visible = true
	_action_sprite.visible = false
	facing = Facing.DOWN
	_update_walk_frame()
