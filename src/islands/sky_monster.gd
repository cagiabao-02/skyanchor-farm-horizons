class_name SkyMonster
extends CharacterBody2D
## Cozy sky-island monster (Cloud Slime, Ancient Stone Golem, Crystal Wisp).
## Joins group "enemy" so PlayerController.play_sword_attack() hits and knocks it back cleanly.

signal defeated(monster_node_id: String, species: String, drop_msg: String, drop_ids: Array[StringName])

const MONSTER_SPECS: Dictionary = {
	"cloud_slime": {
		"name": "Slime Mây",
		"max_hp": 28,
		"damage": 10,
		"speed": 34.0,
		"aggro": 78.0,
		"drop_coins": 15,
		"drop_item": &"forage_mushroom",
		"tex": "res://assets/sprites/monsters/monster_cloud_slime.png",
	},
	"stone_golem": {
		"name": "Golem Đá Cổ",
		"max_hp": 56,
		"damage": 18,
		"speed": 24.0,
		"aggro": 84.0,
		"drop_coins": 28,
		"drop_item": &"ore_iron",
		"tex": "res://assets/sprites/monsters/monster_stone_golem.png",
	},
	"crystal_wisp": {
		"name": "Bóng Ma Tinh Thể",
		"max_hp": 44,
		"damage": 15,
		"speed": 44.0,
		"aggro": 96.0,
		"drop_coins": 36,
		"drop_item": &"crystal_amethyst",
		"tex": "res://assets/sprites/monsters/monster_crystal_wisp.png",
	},
}

var monster_node_id: String = ""
var species: String = "cloud_slime"
var display_name: String = "Slime Mây"
var max_hp: int = 28
var hp: int = 28
var damage: int = 10
var move_speed: float = 34.0
var aggro_radius: float = 78.0
var drop_coins: int = 15
var drop_item: StringName = &"forage_mushroom"

var _home_pos: Vector2 = Vector2.ZERO
var _bounds: Rect2 = Rect2(16, 16, 320, 224)
var _player: PlayerController = null
var _sprite: Sprite2D = null
var _anim_time: float = 0.0
var _hurt_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _wander_timer: float = 0.0
var _wander_dir: Vector2 = Vector2.ZERO
var _knockback_vel: Vector2 = Vector2.ZERO
var _is_dead: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func get_species_for_island(island_data_id: StringName) -> String:
	match island_data_id:
		&"stone_iron_island", &"gold_island", &"ancient_ruins_island":
			return "stone_golem"
		&"special_anchorable", &"frost_spire_island":
			return "crystal_wisp"
		_:
			return "cloud_slime"


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1
	motion_mode = MOTION_MODE_FLOATING
	_rng.randomize()


func setup(
	p_node_id: String,
	p_species: String,
	p_home_pos: Vector2,
	p_bounds: Rect2,
	p_player: PlayerController = null
) -> void:
	monster_node_id = p_node_id
	species = p_species if MONSTER_SPECS.has(p_species) else "cloud_slime"
	var spec: Dictionary = MONSTER_SPECS[species]
	display_name = String(spec["name"])
	max_hp = int(spec["max_hp"])
	hp = max_hp
	damage = int(spec["damage"])
	move_speed = float(spec["speed"])
	aggro_radius = float(spec["aggro"])
	drop_coins = int(spec["drop_coins"])
	drop_item = spec["drop_item"] as StringName
	_home_pos = p_home_pos
	_bounds = p_bounds
	_player = p_player
	position = p_home_pos

	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "MonsterSprite"
		_sprite.hframes = 2
		_sprite.vframes = 1
		_sprite.offset = Vector2(0.0, -14.0)
		add_child(_sprite)

		var col: CollisionShape2D = CollisionShape2D.new()
		var shp: CircleShape2D = CircleShape2D.new()
		shp.radius = 6.0
		col.shape = shp
		col.position = Vector2(0.0, -3.0)
		add_child(col)

	var tex: Texture2D = load(String(spec["tex"])) as Texture2D
	_sprite.texture = tex
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_anim_time += delta
	if _sprite != null:
		_sprite.frame = int(_anim_time * 3.5) % 2
	if _attack_cooldown > 0.0:
		_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
		if _sprite != null:
			_sprite.modulate = Color(1.0, 0.55, 0.55, 1.0) if _hurt_timer > 0.0 else Color.WHITE

	if GameManager != null and GameManager.is_control_locked():
		velocity = Vector2.ZERO
		move_and_slide()
		return

	_knockback_vel = _knockback_vel.lerp(Vector2.ZERO, clampf(delta * 8.0, 0.0, 1.0))
	if _knockback_vel.length_squared() < 4.0:
		_knockback_vel = Vector2.ZERO

	var move_dir: Vector2 = Vector2.ZERO
	if _player != null and is_instance_valid(_player):
		var to_player: Vector2 = _player.global_position - global_position
		var dist: float = to_player.length()
		if dist <= 13.5 and _attack_cooldown <= 0.0:
			var push: Vector2 = to_player.normalized() if dist > 0.1 else Vector2.DOWN
			if _player.take_hit(damage, push * 125.0):
				_attack_cooldown = 1.15
		elif dist <= aggro_radius:
			move_dir = to_player.normalized()
		else:
			move_dir = _compute_wander_dir(delta)
	else:
		move_dir = _compute_wander_dir(delta)

	if _sprite != null and absf(move_dir.x) > 0.1:
		_sprite.flip_h = move_dir.x < 0.0

	velocity = move_dir * move_speed + _knockback_vel
	move_and_slide()
	position.x = clampf(position.x, _bounds.position.x, _bounds.end.x)
	position.y = clampf(position.y, _bounds.position.y, _bounds.end.y)


func _compute_wander_dir(delta: float) -> Vector2:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = _rng.randf_range(1.2, 2.8)
		if global_position.distance_to(_home_pos) > 36.0:
			_wander_dir = (_home_pos - global_position).normalized() * 0.65
		elif _rng.randf() < 0.45:
			_wander_dir = Vector2.ZERO
		else:
			var a: float = _rng.randf_range(0.0, TAU)
			_wander_dir = Vector2(cos(a), sin(a)) * 0.55
	return _wander_dir


func take_damage(dmg: int, knockback: Vector2 = Vector2.ZERO) -> bool:
	if _is_dead or dmg <= 0:
		return false
	hp = maxi(0, hp - dmg)
	_hurt_timer = 0.18
	_knockback_vel = knockback
	if _sprite != null:
		_sprite.modulate = Color(1.0, 0.55, 0.55, 1.0)
	_spawn_damage_popup(dmg)
	queue_redraw()

	if hp <= 0:
		_die()
		return true
	return false


func _spawn_damage_popup(dmg: int) -> void:
	if not is_inside_tree():
		return
	var lbl: Label = Label.new()
	lbl.text = "-%d" % dmg
	lbl.position = Vector2(-10.0, -24.0)
	lbl.z_index = 40
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45, 1.0))
	lbl.add_theme_color_override("font_shadow_color", Color(0.32, 0.12, 0.14, 0.95))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	add_child(lbl)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", -38.0, 0.48).set_trans(Tween.TRANS_SINE)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.22).set_delay(0.26)
	tw.finished.connect(func() -> void:
		if is_instance_valid(lbl):
			lbl.queue_free()
	)


func _die() -> void:
	_is_dead = true
	var drop_ids: Array[StringName] = []
	var parts: Array[String] = []
	if InventoryManager != null and drop_coins > 0:
		InventoryManager.add_coins(drop_coins)
		parts.append("+%d Xu" % drop_coins)
	if InventoryManager != null and drop_item != &"":
		if InventoryManager.can_add_item(drop_item, 1):
			InventoryManager.add_item(drop_item, 1)
			drop_ids.append(drop_item)
			var d: ItemData = InventoryManager.get_item_data(drop_item)
			parts.append("+1 %s" % (d.display_name if d != null else String(drop_item)))
		else:
			InventoryManager.inventory_full.emit(drop_item)
	var audio_n: Node = get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_n != null:
		audio_n.call("play_sfx", &"pickup")
	var qm_n: Node = get_node_or_null("/root/QuestManager") if is_inside_tree() else null
	if qm_n != null:
		qm_n.call("record_action", "monsters_defeated", 1)
	var msg: String = "Đã hạ %s! (%s)" % [display_name, ", ".join(parts)]
	defeated.emit(monster_node_id, species, msg, drop_ids)
	if is_inside_tree():
		queue_free()


func _draw() -> void:
	if _is_dead or hp >= max_hp:
		return
	var bw: float = 18.0
	var bh: float = 3.0
	var bx: float = -bw * 0.5
	var by: float = -22.0
	var ratio: float = clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	draw_rect(Rect2(bx - 1.0, by - 1.0, bw + 2.0, bh + 2.0), Color(0.22, 0.14, 0.14, 0.85), true)
	draw_rect(Rect2(bx, by, bw * ratio, bh), Color(0.90, 0.34, 0.38, 1.0), true)
