class_name FarmAnimal
extends InteractableProp
## Cozy wandering livestock actor on Home Island (Chicken, Cow).
## Supports daily petting, morning product drops (Egg/Milk), and floating status badge.

const TEX_CHICKEN: Texture2D = preload("res://assets/sprites/animals/animal_chicken.png")
const TEX_COW: Texture2D = preload("res://assets/sprites/animals/animal_cow.png")
const TEX_HEART_ICON: Texture2D = preload("res://assets/ui/icons/icon_heart.png")

const WANDER_BOUNDS: Rect2 = Rect2(44.0, 96.0, 340.0, 156.0)

var animal_uid: String = ""
var species: String = "chicken"
var _sprite: Sprite2D = null
var _body_col: CollisionShape2D = null
var _badge_label: Label = null
var _heart_badge: Sprite2D = null
var _anim_time: float = 0.0
var _move_timer: float = 1.5
var _move_dir: Vector2 = Vector2.ZERO
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup_animal(data: Dictionary) -> void:
	_rng.randomize()
	animal_uid = String(data.get("uid", ""))
	species = String(data.get("species", "chicken"))
	prop_id = &"farm_animal"
	footprint_size = Vector2i(2, 2)
	var init_x: float = float(data.get("x", 160.0))
	var init_y: float = float(data.get("y", 156.0))
	# Scatter legacy rigid 3x2 grid spawns naturally across the pasture
	if int(round(init_x)) in [160, 198, 236] and int(round(init_y)) in [152, 182]:
		init_x = clampf(init_x + _rng.randf_range(-44.0, 44.0), WANDER_BOUNDS.position.x + 12.0, WANDER_BOUNDS.end.x - 12.0)
		init_y = clampf(init_y + _rng.randf_range(-34.0, 34.0), WANDER_BOUNDS.position.y + 12.0, WANDER_BOUNDS.end.y - 12.0)
		IslandManager.update_animal_position(animal_uid, Vector2(init_x, init_y))
	position = Vector2(init_x, init_y)
	_move_timer = _rng.randf_range(0.4, 2.2)

	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.hframes = 2
		_sprite.position = Vector2(0.0, -6.0)
		add_child(_sprite)

	match species:
		"cow":
			_sprite.texture = TEX_COW
			_sprite.hframes = 3
		_:
			_sprite.texture = TEX_CHICKEN
			_sprite.hframes = 4
	_sprite.vframes = 2
	_sprite.position = Vector2(0.0, -8.0)

	if _body_col == null:
		var body: StaticBody2D = StaticBody2D.new()
		body.name = "AnimalBody"
		_body_col = CollisionShape2D.new()
		_body_col.name = "AnimalCollision"
		body.add_child(_body_col)
		add_child(body)
	var col_shp: RectangleShape2D = RectangleShape2D.new()
	if species == "cow":
		col_shp.size = Vector2(14.0, 8.0)
		_body_col.position = Vector2(0.0, 2.0)
	else:
		col_shp.size = Vector2(10.0, 6.0)
		_body_col.position = Vector2(0.0, 3.0)
	_body_col.shape = col_shp

	if _badge_label == null:
		_badge_label = Label.new()
		_badge_label.position = Vector2(-10.0, -24.0)
		_badge_label.size = Vector2(20.0, 12.0)
		_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_badge_label.add_theme_font_size_override("font_size", 9)
		_badge_label.add_theme_color_override("font_shadow_color", Color(0.15, 0.1, 0.1, 0.9))
		_badge_label.add_theme_constant_override("shadow_offset_x", 1)
		_badge_label.add_theme_constant_override("shadow_offset_y", 1)
		add_child(_badge_label)

	if _heart_badge == null:
		_heart_badge = Sprite2D.new()
		_heart_badge.name = "HeartBadge"
		_heart_badge.texture = TEX_HEART_ICON
		_heart_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_heart_badge.scale = Vector2(0.75, 0.75)
		_heart_badge.position = Vector2(0.0, -20.0)
		_heart_badge.z_index = 15
		_heart_badge.visible = false
		add_child(_heart_badge)

	update_from_data(data)


func update_from_data(data: Dictionary) -> void:
	var spec: Dictionary = IslandManager.ANIMAL_SPECS.get(species, IslandManager.ANIMAL_SPECS["chicken"])
	var aname: String = String(data.get("name", spec["name"]))
	var prod_name: String = String(spec["product_name"])
	var has_prod: bool = bool(data.get("has_product", false))
	var petted: bool = bool(data.get("petted_today", false))
	var hearts: int = int(floor(float(data.get("hearts", 1.0))))

	if has_prod:
		prompt_text = "[Chuột phải] Thu %s từ %s (%d tim)" % [prod_name, aname, hearts]
		if _badge_label != null:
			_badge_label.text = "★"
			_badge_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32, 1.0))
			_badge_label.visible = true
		if _heart_badge != null:
			_heart_badge.visible = false
	elif not petted:
		prompt_text = "[Chuột phải] Vuốt ve %s (%d tim)" % [aname, hearts]
		if _badge_label != null:
			_badge_label.visible = false
		if _heart_badge != null:
			_heart_badge.visible = false
	else:
		prompt_text = "[Chuột phải] %s (%d tim • Đã vuốt ve hôm nay)" % [aname, hearts]
		if _badge_label != null:
			_badge_label.visible = false
		if _heart_badge != null:
			_heart_badge.visible = true


func _process(delta: float) -> void:
	_anim_time += delta
	if _sprite != null:
		var is_moving: bool = _move_dir.length_squared() > 0.01
		if species == "cow":
			if is_moving:
				_sprite.frame = 3 + (int(_anim_time * 4.5) % 2)
			else:
				const COW_IDLE_SEQ: Array[int] = [0, 0, 1, 0, 2, 0]
				_sprite.frame = COW_IDLE_SEQ[int(_anim_time * 2.2) % COW_IDLE_SEQ.size()]
		else:
			if is_moving:
				_sprite.frame = 4 + (int(_anim_time * 6.0) % 4)
			else:
				const CHICKEN_IDLE_SEQ: Array[int] = [0, 0, 0, 1, 0, 0]
				_sprite.frame = CHICKEN_IDLE_SEQ[int(_anim_time * 2.2) % CHICKEN_IDLE_SEQ.size()]
	if _badge_label != null and _badge_label.visible:
		_badge_label.position.y = -24.0 + sin(_anim_time * 3.5) * 1.5
	if _heart_badge != null and _heart_badge.visible:
		_heart_badge.position.y = -20.0 + sin(_anim_time * 3.5) * 1.5

	if GameManager.is_control_locked():
		return

	_move_timer -= delta
	if _move_timer <= 0.0:
		if _move_dir.length_squared() > 0.01:
			_move_dir = Vector2.ZERO
			_move_timer = _rng.randf_range(1.8, 3.8)
			IslandManager.update_animal_position(animal_uid, position)
		else:
			var angle: float = _rng.randf_range(0.0, TAU)
			_move_dir = Vector2(cos(angle), sin(angle))
			_move_timer = _rng.randf_range(0.9, 2.0)

	if _move_dir.length_squared() > 0.01:
		var speed: float = 14.0 if species == "cow" else 18.0
		var next_pos: Vector2 = position + _move_dir * speed * delta
		var blocked_by_player: bool = false
		var parent_node: Node = get_parent()
		if parent_node != null:
			var player_node: Node2D = parent_node.get_node_or_null("Player") as Node2D
			if player_node != null and next_pos.distance_to(player_node.position) < 16.0:
				blocked_by_player = true
		if not blocked_by_player and WANDER_BOUNDS.has_point(next_pos):
			position = next_pos
		else:
			_move_dir = -_move_dir
		if _sprite != null and absf(_move_dir.x) > 0.15:
			_sprite.flip_h = _move_dir.x < 0.0


func _exit_tree() -> void:
	if not animal_uid.is_empty() and is_instance_valid(IslandManager):
		IslandManager.update_animal_position(animal_uid, position)
