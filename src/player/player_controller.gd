class_name PlayerController
extends CharacterBody2D
## 8-direction top-down character controller with 4-direction walk & tool animations.

enum Facing {
	DOWN = 0,
	UP = 1,
	LEFT = 2,
	RIGHT = 3,
}

enum FishingPhase {
	NONE = 0,
	CASTING = 1,
	WAITING = 2,
	BITE = 3,
	REELING = 4,
}

signal tool_action_triggered(tool_id: StringName, target_cell: Vector2i)
signal sword_swing_hit(origin: Vector2, aim_dir: Vector2, damage: int, knockback: float, reach: float)
signal fishing_bite_ready()
signal fishing_status_message(msg: String)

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
const FISHING_CAST_SEC: float = 0.22
const FISHING_BITE_ALERT_SEC: float = 0.32
const FISHING_ENERGY_COST: int = 4
const SWORD_SWING_DURATION: float = 0.22
const SWORD_SWING_COOLDOWN: float = 0.28
const SWORD_HALF_ARC_RAD: float = 1.22173 # ~70 degrees
const INVULN_DURATION_SEC: float = 0.85
const KNOCKBACK_DECAY: float = 9.0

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
var _is_eating: bool = false
var _fishing_phase: FishingPhase = FishingPhase.NONE
var _fishing_timer: float = 0.0
var _fishing_target_total_mins: int = 0
var _bobber_local_target: Vector2 = Vector2(0.0, 26.0)
var _bite_label: Label = null
var _fish_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _sword_swing_timer: float = 0.0
var _sword_cooldown: float = 0.0
var _sword_aim_angle: float = 0.0
var _sword_reach: float = 28.0
var _sword_arc_color: Color = Color(0.95, 0.90, 0.76, 0.90)
var _invuln_timer: float = 0.0
var _knockback_vel: Vector2 = Vector2.ZERO
var _outfit_tint: Color = Color.WHITE

@onready var _walk_sprite: Sprite2D = $WalkSprite
@onready var _action_sprite: Sprite2D = $ActionSprite
@onready var _eat_sprite: Sprite2D = $EatSprite
@onready var _fish_sprite: Sprite2D = get_node_or_null("FishSprite") as Sprite2D
@onready var _sword_sprite: Sprite2D = get_node_or_null("SwordSprite") as Sprite2D
@onready var _held_sword_sprite: Sprite2D = get_node_or_null("HeldSwordSprite") as Sprite2D


func _ready() -> void:
	_fish_rng.randomize()
	_action_sprite.visible = false
	if _eat_sprite != null:
		_eat_sprite.visible = false
	if _fish_sprite != null:
		_fish_sprite.visible = false
	if _sword_sprite != null:
		_sword_sprite.visible = false
	if _held_sword_sprite != null:
		_held_sword_sprite.visible = false
	_walk_sprite.visible = true
	_apply_outfit_visuals()
	if GameManager != null and GameManager.has_signal("outfit_changed"):
		if not GameManager.outfit_changed.is_connected(_on_outfit_changed):
			GameManager.outfit_changed.connect(_on_outfit_changed)
	_update_walk_frame()


func _on_outfit_changed(_outfit_id: StringName) -> void:
	_apply_outfit_visuals()


func _apply_outfit_visuals() -> void:
	if GameManager == null or not GameManager.has_method("get_outfit_spec"):
		return
	var spec: Dictionary = GameManager.get_outfit_spec()
	_outfit_tint = spec.get("tint", Color.WHITE) as Color
	if _invuln_timer <= 0.0:
		modulate = _outfit_tint
	var walk_path: String = String(spec.get("walk_tex", ""))
	if not walk_path.is_empty() and _walk_sprite != null:
		var wt: Texture2D = load(walk_path) as Texture2D
		if wt != null:
			_walk_sprite.texture = wt
	var act_path: String = String(spec.get("actions_tex", ""))
	if not act_path.is_empty() and _action_sprite != null:
		var at: Texture2D = load(act_path) as Texture2D
		if at != null:
			_action_sprite.texture = at
	var fish_path: String = String(spec.get("fish_tex", ""))
	if not fish_path.is_empty() and _fish_sprite != null:
		var ft: Texture2D = load(fish_path) as Texture2D
		if ft != null:
			_fish_sprite.texture = ft
	var sword_path: String = String(spec.get("sword_tex", ""))
	if not sword_path.is_empty() and _sword_sprite != null:
		var st: Texture2D = load(sword_path) as Texture2D
		if st != null:
			_sword_sprite.texture = st
	var eat_path: String = String(spec.get("eat_tex", ""))
	if not eat_path.is_empty() and _eat_sprite != null:
		var et: Texture2D = load(eat_path) as Texture2D
		if et != null:
			_eat_sprite.texture = et


func _physics_process(delta: float) -> void:
	if _sword_cooldown > 0.0:
		_sword_cooldown = maxf(0.0, _sword_cooldown - delta)
	if _sword_swing_timer > 0.0:
		_sword_swing_timer = maxf(0.0, _sword_swing_timer - delta)
		_update_sword_swing_visuals()
		queue_redraw()
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
		modulate = Color(1.0, 0.72, 0.72, 0.65) if (int(_invuln_timer * 18.0) % 2 == 0) else _outfit_tint
		if _invuln_timer <= 0.0:
			modulate = _outfit_tint

	if _is_passing_out or _is_eating:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if _fishing_phase != FishingPhase.NONE:
		velocity = Vector2.ZERO
		move_and_slide()
		_update_fishing_state(delta)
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

	if _sword_swing_timer > 0.0:
		_knockback_vel = _knockback_vel.lerp(Vector2.ZERO, clampf(delta * KNOCKBACK_DECAY, 0.0, 1.0))
		if _knockback_vel.length_squared() < 4.0:
			_knockback_vel = Vector2.ZERO
		velocity = _knockback_vel
		move_and_slide()
		return

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.length_squared() < 0.001 and TouchControlsOverlay.active_move_vector.length_squared() > 0.001:
		input_dir = TouchControlsOverlay.active_move_vector
	_knockback_vel = _knockback_vel.lerp(Vector2.ZERO, clampf(delta * KNOCKBACK_DECAY, 0.0, 1.0))
	if _knockback_vel.length_squared() < 4.0:
		_knockback_vel = Vector2.ZERO
	var eff_speed: float = move_speed
	var im_spd: Node = get_node_or_null("/root/IslandManager")
	if im_spd != null and im_spd.has_method("get_move_speed_multiplier"):
		eff_speed *= float(im_spd.call("get_move_speed_multiplier"))
	velocity = input_dir * eff_speed + _knockback_vel
	move_and_slide()

	if input_dir.length_squared() > 0.001:
		_update_facing_from_vector(input_dir)
		_update_walk_animation(delta)
	else:
		_update_idle_animation(delta)


static func is_target_in_sword_arc(
	origin: Vector2,
	aim_dir: Vector2,
	target_pos: Vector2,
	reach: float,
	half_arc_rad: float = SWORD_HALF_ARC_RAD
) -> bool:
	var to_target: Vector2 = target_pos - origin
	var dist: float = to_target.length()
	if dist > reach:
		return false
	if dist < 2.0:
		return true
	var angle_diff: float = absf(aim_dir.normalized().angle_to(to_target.normalized()))
	return angle_diff <= half_arc_rad


func is_invulnerable() -> bool:
	return _invuln_timer > 0.0


func take_hit(damage: int, knockback_vel: Vector2 = Vector2.ZERO) -> bool:
	if _invuln_timer > 0.0 or _is_passing_out or GameManager.is_control_locked() or damage <= 0:
		return false
	end_fishing()
	_invuln_timer = INVULN_DURATION_SEC
	_knockback_vel = knockback_vel
	var audio_node: Node = get_node_or_null("/root/AudioManager")
	if audio_node != null:
		audio_node.call("play_sfx", &"error")
	GameManager.damage_hp(damage)
	return true


func play_sword_attack(weapon_data: ItemData, aim_world_pos: Vector2) -> bool:
	if weapon_data == null or weapon_data.tool_type != ItemData.ToolType.SWORD:
		return false
	if _sword_cooldown > 0.0 or _is_performing_action or _is_eating or _is_passing_out or _fishing_phase != FishingPhase.NONE:
		return false
	if GameManager.is_control_locked():
		return false

	velocity = Vector2.ZERO
	var delta_vec: Vector2 = aim_world_pos - global_position
	var aim_dir: Vector2 = delta_vec.normalized() if delta_vec.length_squared() > 1.0 else Vector2(0.0, 1.0)
	_update_facing_from_vector(aim_dir)
	_sword_aim_angle = aim_dir.angle()
	_sword_reach = maxf(22.0, weapon_data.attack_range)
	_sword_swing_timer = SWORD_SWING_DURATION
	_sword_cooldown = SWORD_SWING_COOLDOWN

	match weapon_data.tool_tier:
		1:
			_sword_arc_color = Color(0.91, 0.81, 0.65, 0.92) # Warm wood
		2:
			_sword_arc_color = Color(0.84, 0.92, 0.95, 0.92) # Sky steel
		_:
			_sword_arc_color = Color(0.76, 0.69, 0.92, 0.95) # Starlight crystal

	if _sword_sprite != null:
		_walk_sprite.visible = false
		_sword_sprite.visible = true
		_sword_sprite.frame_coords = Vector2i(0, int(facing))
	if _held_sword_sprite != null:
		_held_sword_sprite.texture = weapon_data.icon
		_held_sword_sprite.visible = (weapon_data.icon != null)
		_held_sword_sprite.z_index = 1 if facing == Facing.UP else 4
	_update_sword_swing_visuals()

	var audio_node: Node = get_node_or_null("/root/AudioManager")
	if audio_node != null:
		audio_node.call("play_sfx", &"swing")

	var dmg: int = maxi(1, weapon_data.attack_damage)
	var kb: float = maxf(60.0, weapon_data.knockback_force)
	sword_swing_hit.emit(global_position, aim_dir, dmg, kb, _sword_reach)

	if is_inside_tree():
		for node in get_tree().get_nodes_in_group("enemy"):
			var enemy: Node2D = node as Node2D
			if enemy != null and is_instance_valid(enemy) and enemy.has_method("take_damage"):
				if is_target_in_sword_arc(global_position, aim_dir, enemy.global_position, _sword_reach):
					var push_dir: Vector2 = (enemy.global_position - global_position).normalized()
					if push_dir.length_squared() < 0.01:
						push_dir = aim_dir
					enemy.call("take_damage", dmg, push_dir * kb)

	queue_redraw()
	return true


func _update_sword_swing_visuals() -> void:
	if _sword_swing_timer <= 0.0:
		if _sword_sprite != null:
			_sword_sprite.visible = false
		if _held_sword_sprite != null:
			_held_sword_sprite.visible = false
		if not _is_performing_action and not _is_eating and not _is_passing_out and _fishing_phase == FishingPhase.NONE:
			_walk_sprite.visible = true
			_update_walk_frame()
		return

	var prog: float = 1.0 - (_sword_swing_timer / SWORD_SWING_DURATION)
	if _sword_sprite != null:
		_sword_sprite.frame_coords = Vector2i(0 if prog < 0.25 else 1, int(facing))
	if _held_sword_sprite != null and _held_sword_sprite.visible:
		var start_a: float = _sword_aim_angle - SWORD_HALF_ARC_RAD
		var end_a: float = _sword_aim_angle + SWORD_HALF_ARC_RAD
		var sweep_a: float = lerpf(start_a, end_a, prog)
		# Weapon icons point up-right (-PI/4), so +PI/4 aligns blade tip with sweep_a
		_held_sword_sprite.rotation = sweep_a + PI * 0.25
		var pivot: Vector2 = Vector2(0.0, -5.0)
		match facing:
			Facing.DOWN:
				pivot = Vector2(1.0, -3.0)
			Facing.UP:
				pivot = Vector2(0.0, -13.0)
			Facing.LEFT:
				pivot = Vector2(-5.0, -6.0)
			Facing.RIGHT:
				pivot = Vector2(5.0, -6.0)
		_held_sword_sprite.position = pivot + Vector2(cos(sweep_a), sin(sweep_a)) * 3.5


func get_feet_cell() -> Vector2i:
	return GridConstants.world_to_cell(global_position)


func is_performing_action() -> bool:
	return _is_performing_action or _is_eating or _fishing_phase != FishingPhase.NONE or _sword_swing_timer > 0.0


func is_fishing() -> bool:
	return _fishing_phase != FishingPhase.NONE


func start_fishing_cast(target_cell: Vector2i) -> bool:
	if _is_performing_action or _is_eating or _is_passing_out or _fishing_phase != FishingPhase.NONE:
		return false
	if GameManager.is_control_locked():
		return false
	if not GameManager.consume_energy(FISHING_ENERGY_COST):
		var audio_err: Node = get_node_or_null("/root/AudioManager")
		if audio_err != null:
			audio_err.call("play_sfx", &"error")
		return false

	var target_world: Vector2 = GridConstants.cell_to_world_center(target_cell)
	var delta_vec: Vector2 = target_world - global_position
	if delta_vec.length_squared() > 1.0:
		_update_facing_from_vector(delta_vec)

	match facing:
		Facing.DOWN:
			_bobber_local_target = Vector2(3.0, 26.0)
		Facing.UP:
			_bobber_local_target = Vector2(3.0, -34.0)
		Facing.LEFT:
			_bobber_local_target = Vector2(-28.0, -4.0)
		Facing.RIGHT:
			_bobber_local_target = Vector2(28.0, -4.0)

	var wait_mins: int = FishingUI.roll_bite_wait_minutes(_fish_rng)
	_fishing_target_total_mins = TimeManager.day * 1440 + TimeManager.minutes_in_day + wait_mins
	_fishing_phase = FishingPhase.CASTING
	_fishing_timer = 0.0

	_walk_sprite.visible = false
	_action_sprite.visible = false
	if _fish_sprite != null:
		_fish_sprite.visible = true
		_fish_sprite.frame_coords = Vector2i(0, int(facing))
		_fish_sprite.scale = Vector2(0.95, 1.06)

	var audio_node: Node = get_node_or_null("/root/AudioManager")
	if audio_node != null:
		audio_node.call("play_sfx", &"swing")
	fishing_status_message.emit("Quăng cần câu... Đang chờ cá mây cắn câu (Esc để thu cần)")
	queue_redraw()
	return true


func end_fishing() -> void:
	if _fishing_phase == FishingPhase.NONE:
		return
	_fishing_phase = FishingPhase.NONE
	_fishing_timer = 0.0
	if _bite_label != null and is_instance_valid(_bite_label):
		_bite_label.queue_free()
	_bite_label = null
	if _fish_sprite != null:
		_fish_sprite.visible = false
		_fish_sprite.scale = Vector2.ONE
	if not _is_passing_out and not _is_eating:
		_walk_sprite.visible = true
		_update_walk_frame()
	queue_redraw()


func _update_fishing_state(delta: float) -> void:
	_fishing_timer += delta
	if _fish_sprite != null:
		_fish_sprite.scale = _fish_sprite.scale.lerp(Vector2.ONE, clampf(delta * 14.0, 0.0, 1.0))

	if _fishing_phase == FishingPhase.CASTING:
		if _fishing_timer >= FISHING_CAST_SEC:
			_fishing_phase = FishingPhase.WAITING
			_fishing_timer = 0.0
			if _fish_sprite != null:
				_fish_sprite.frame_coords = Vector2i(1, int(facing))
				_fish_sprite.scale = Vector2(1.06, 0.94)
			var audio_w: Node = get_node_or_null("/root/AudioManager")
			if audio_w != null:
				audio_w.call("play_sfx", &"water")
		queue_redraw()
		return

	if _fishing_phase == FishingPhase.WAITING:
		if Input.is_action_just_pressed("interact"):
			end_fishing()
			var audio_c: Node = get_node_or_null("/root/AudioManager")
			if audio_c != null:
				audio_c.call("play_sfx", &"swing")
			fishing_status_message.emit("Đã thu cần câu.")
			return
		var now_total: int = TimeManager.day * 1440 + TimeManager.minutes_in_day
		if now_total >= _fishing_target_total_mins:
			_fishing_phase = FishingPhase.BITE
			_fishing_timer = 0.0
			_spawn_bite_alert()
			var audio_b: Node = get_node_or_null("/root/AudioManager")
			if audio_b != null:
				audio_b.call("play_sfx", &"pickup")
			fishing_status_message.emit("Cá cắn câu rồi!! Chuẩn bị kéo cần!")
		queue_redraw()
		return

	if _fishing_phase == FishingPhase.BITE:
		if _fishing_timer >= FISHING_BITE_ALERT_SEC:
			_fishing_phase = FishingPhase.REELING
			_fishing_timer = 0.0
			if _bite_label != null and is_instance_valid(_bite_label):
				_bite_label.queue_free()
				_bite_label = null
			fishing_bite_ready.emit()
		queue_redraw()
		return

	# REELING phase: keep drawing lively bobber while FishingUI is active
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _fishing_phase == FishingPhase.WAITING and event.is_action_pressed("pause"):
		end_fishing()
		var audio_c: Node = get_node_or_null("/root/AudioManager")
		if audio_c != null:
			audio_c.call("play_sfx", &"swing")
		fishing_status_message.emit("Đã thu cần câu.")
		get_viewport().set_input_as_handled()


func _spawn_bite_alert() -> void:
	if _bite_label != null and is_instance_valid(_bite_label):
		_bite_label.queue_free()
	var lbl: Label = Label.new()
	lbl.text = "!"
	lbl.position = Vector2(-4.0, -32.0)
	lbl.z_index = 35
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30, 1.0))
	lbl.add_theme_color_override("font_shadow_color", Color(0.55, 0.16, 0.22, 1.0))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	add_child(lbl)
	_bite_label = lbl


func _get_rod_tip_local() -> Vector2:
	if _fishing_phase == FishingPhase.CASTING:
		match facing:
			Facing.DOWN:
				return Vector2(12.0, -23.0)
			Facing.UP:
				return Vector2(12.0, 0.0)
			Facing.LEFT:
				return Vector2(12.0, -21.0)
			Facing.RIGHT:
				return Vector2(-13.0, -21.0)
	match facing:
		Facing.DOWN:
			return Vector2(3.0, 8.0)
		Facing.UP:
			return Vector2(3.0, -26.0)
		Facing.LEFT:
			return Vector2(-16.0, -9.0)
		Facing.RIGHT:
			return Vector2(15.0, -9.0)
	return Vector2(3.0, 8.0)


func _draw() -> void:
	if _sword_swing_timer > 0.0:
		var prog: float = 1.0 - (_sword_swing_timer / SWORD_SWING_DURATION)
		var alpha: float = clampf(sin(prog * PI), 0.0, 1.0)
		var start_a: float = _sword_aim_angle - SWORD_HALF_ARC_RAD
		var end_a: float = _sword_aim_angle + SWORD_HALF_ARC_RAD
		var sweep_a: float = lerpf(start_a, end_a, prog)
		var arc_origin: Vector2 = Vector2(0.0, -6.0)
		var col_outer: Color = Color(_sword_arc_color.r, _sword_arc_color.g, _sword_arc_color.b, alpha * 0.85)
		var col_inner: Color = Color(1.0, 0.98, 0.90, alpha * 0.65)
		draw_arc(arc_origin, _sword_reach * 0.72, start_a, sweep_a, 14, col_outer, 3.0)
		draw_arc(arc_origin, _sword_reach * 0.56, start_a, sweep_a, 12, col_inner, 1.5)
	if _fishing_phase == FishingPhase.NONE:
		return
	var tip: Vector2 = _get_rod_tip_local()
	var bobber_pos: Vector2 = _bobber_local_target
	if _fishing_phase == FishingPhase.CASTING:
		var t: float = clampf(_fishing_timer / FISHING_CAST_SEC, 0.0, 1.0)
		bobber_pos = tip.lerp(_bobber_local_target, t) + Vector2(0.0, -sin(t * PI) * 14.0)
	elif _fishing_phase == FishingPhase.WAITING:
		bobber_pos.y += sin(_fishing_timer * 4.2) * 1.4
	else:
		# BITE or REELING: vigorous tugging
		bobber_pos += Vector2(sin(_fishing_timer * 26.0) * 1.8, cos(_fishing_timer * 22.0) * 2.2)

	# Fishing line (Sprout Lands cream-white)
	draw_line(tip, bobber_pos, Color(0.95, 0.96, 0.91, 0.90), 1.0)

	# Soft cloud ripple around bobber once landed
	if _fishing_phase != FishingPhase.CASTING:
		var ripple_r: float = 3.5 + fmod(_fishing_timer * 5.0, 4.5)
		var ripple_a: float = clampf(1.0 - (ripple_r - 3.5) / 4.5, 0.0, 0.55)
		draw_arc(bobber_pos + Vector2(0.0, 1.0), ripple_r, 0.0, TAU, 16, Color(0.95, 0.96, 0.91, ripple_a), 1.0)

	# Sprout Lands bobber (rose-berry top + cream bottom + plum outline)
	draw_circle(bobber_pos, 2.6, Color(0.54, 0.29, 0.44, 1.0))
	draw_circle(bobber_pos, 1.8, Color(0.95, 0.90, 0.76, 1.0))
	draw_rect(Rect2(bobber_pos.x - 1.5, bobber_pos.y - 1.8, 3.0, 1.7), Color(0.74, 0.46, 0.49, 1.0))


func play_tool_action(tool_id: StringName, target_cell: Vector2i) -> bool:
	if _is_performing_action or _is_eating or GameManager.is_control_locked():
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
	end_fishing()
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


## Stardew-style eating animation showing the actual food item held overhead,
## tossed into the mouth, chewed happily with rosy cheeks, and floating "+XX NL".
func play_eat_animation(food_texture: Texture2D, energy_gained: int = 0) -> void:
	if _is_eating or _is_passing_out:
		return
	_is_eating = true
	_is_performing_action = false
	velocity = Vector2.ZERO
	facing = Facing.DOWN

	_walk_sprite.visible = false
	_action_sprite.visible = false
	if _eat_sprite != null:
		_eat_sprite.visible = true
		_eat_sprite.frame = 0
		_eat_sprite.scale = Vector2.ONE

	# Display the exact food item being eaten overhead
	var food_spr: Sprite2D = null
	if food_texture != null:
		food_spr = Sprite2D.new()
		food_spr.name = "HeldFoodSprite"
		food_spr.texture = food_texture
		food_spr.position = Vector2(0.0, -18.0)
		food_spr.scale = Vector2(0.45, 0.45)
		food_spr.z_index = 15
		add_child(food_spr)

		var hold_tw: Tween = create_tween()
		hold_tw.set_parallel(true)
		hold_tw.tween_property(food_spr, "position:y", -23.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		hold_tw.tween_property(food_spr, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await hold_tw.finished
	else:
		await get_tree().create_timer(0.22).timeout

	if not is_instance_valid(self) or not _is_eating:
		if is_instance_valid(food_spr):
			food_spr.queue_free()
		return

	# Phase 2: Open mouth & toss food into mouth
	if _eat_sprite != null:
		_eat_sprite.frame = 1
	if is_instance_valid(food_spr):
		var toss_tw: Tween = create_tween()
		toss_tw.tween_property(food_spr, "position:y", -27.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		toss_tw.tween_property(food_spr, "position:y", -11.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		toss_tw.parallel().tween_property(food_spr, "scale", Vector2(0.28, 0.28), 0.13)
		toss_tw.parallel().tween_property(food_spr, "rotation_degrees", 25.0, 0.13)
		await toss_tw.finished
		if is_instance_valid(food_spr):
			food_spr.queue_free()
	else:
		await get_tree().create_timer(0.20).timeout

	if not is_instance_valid(self) or not _is_eating:
		return

	# Bite SFX + floating "+XX NL" label
	var audio_node: Node = get_node_or_null("/root/AudioManager")
	if audio_node != null:
		audio_node.call("play_sfx", &"eat")

	var energy_lbl: Label = null
	if energy_gained > 0:
		energy_lbl = Label.new()
		energy_lbl.text = "+%d NL" % energy_gained
		energy_lbl.position = Vector2(-16.0, -28.0)
		energy_lbl.z_index = 30
		energy_lbl.add_theme_font_size_override("font_size", 10)
		energy_lbl.add_theme_color_override("font_color", Color(0.70, 0.98, 0.56, 1.0))
		energy_lbl.add_theme_color_override("font_shadow_color", Color(0.22, 0.14, 0.10, 0.92))
		energy_lbl.add_theme_constant_override("shadow_offset_x", 1)
		energy_lbl.add_theme_constant_override("shadow_offset_y", 1)
		add_child(energy_lbl)

		var lbl_tw: Tween = create_tween()
		lbl_tw.set_parallel(true)
		lbl_tw.tween_property(energy_lbl, "position:y", -44.0, 0.72).set_trans(Tween.TRANS_SINE)
		lbl_tw.tween_property(energy_lbl, "modulate:a", 0.0, 0.28).set_delay(0.44)

	# Phase 3: Cozy rhythmic chewing (alternating frames 2 and 3)
	for chew_i in range(4):
		if not is_instance_valid(self) or not _is_eating:
			break
		if _eat_sprite != null:
			_eat_sprite.frame = 2 if (chew_i % 2 == 0) else 3
		await get_tree().create_timer(0.11).timeout

	if is_instance_valid(energy_lbl):
		energy_lbl.queue_free()

	if is_instance_valid(self) and _is_eating:
		_is_eating = false
		if _eat_sprite != null:
			_eat_sprite.visible = false
		_walk_sprite.visible = true
		_update_walk_frame()


func reset_posture() -> void:
	end_fishing()
	_sword_swing_timer = 0.0
	if _sword_sprite != null:
		_sword_sprite.visible = false
	if _held_sword_sprite != null:
		_held_sword_sprite.visible = false
	_is_passing_out = false
	_is_performing_action = false
	_is_eating = false
	_walk_sprite.rotation = 0.0
	_walk_sprite.scale = Vector2.ONE
	_walk_sprite.position = Vector2.ZERO
	_walk_sprite.offset = Vector2(0.0, -8.0)
	_walk_sprite.visible = true
	_action_sprite.visible = false
	if _eat_sprite != null:
		_eat_sprite.visible = false
	facing = Facing.DOWN
	_update_walk_frame()
