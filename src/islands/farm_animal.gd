class_name FarmAnimal
extends InteractableProp
## Cozy wandering livestock actor on Home Island (Chicken, Cow, Pig).
## Supports daily petting, morning product drops (Egg/Milk/Truffle), and floating status badge.

const TEX_CHICKEN: Texture2D = preload("res://assets/sprites/animals/animal_chicken.png")
const TEX_COW: Texture2D = preload("res://assets/sprites/animals/animal_cow.png")
const TEX_PIG: Texture2D = preload("res://assets/sprites/animals/animal_pig.png")

const WANDER_BOUNDS: Rect2 = Rect2(44.0, 96.0, 340.0, 156.0)

var animal_uid: String = ""
var species: String = "chicken"
var _sprite: Sprite2D = null
var _badge_label: Label = null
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
	position = Vector2(float(data.get("x", 160.0)), float(data.get("y", 156.0)))

	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.hframes = 2
		_sprite.position = Vector2(0.0, -6.0)
		add_child(_sprite)

	match species:
		"cow":
			_sprite.texture = TEX_COW
		"pig":
			_sprite.texture = TEX_PIG
		_:
			_sprite.texture = TEX_CHICKEN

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

	update_from_data(data)


func update_from_data(data: Dictionary) -> void:
	var spec: Dictionary = IslandManager.ANIMAL_SPECS.get(species, IslandManager.ANIMAL_SPECS["chicken"])
	var aname: String = String(data.get("name", spec["name"]))
	var prod_name: String = String(spec["product_name"])
	var has_prod: bool = bool(data.get("has_product", false))
	var petted: bool = bool(data.get("petted_today", false))
	var hearts: int = int(data.get("hearts", 1))

	if has_prod:
		prompt_text = "[Chuột phải] Thu %s từ %s (♥ %d)" % [prod_name, aname, hearts]
		if _badge_label != null:
			_badge_label.text = "★"
			_badge_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32, 1.0))
			_badge_label.visible = true
	elif not petted:
		prompt_text = "[Chuột phải] Vuốt ve %s (♥ %d)" % [aname, hearts]
		if _badge_label != null:
			_badge_label.visible = false
	else:
		prompt_text = "[Chuột phải] %s (♥ %d • Đã vuốt ve hôm nay)" % [aname, hearts]
		if _badge_label != null:
			_badge_label.text = "♥"
			_badge_label.add_theme_color_override("font_color", Color(0.98, 0.45, 0.52, 1.0))
			_badge_label.visible = true


func _process(delta: float) -> void:
	_anim_time += delta
	if _sprite != null:
		var anim_rate: float = 4.5 if _move_dir.length_squared() > 0.01 else 1.8
		_sprite.frame = int(_anim_time * anim_rate) % 2
	if _badge_label != null and _badge_label.visible:
		_badge_label.position.y = -24.0 + sin(_anim_time * 3.5) * 1.5

	if GameManager.is_control_locked():
		return

	_move_timer -= delta
	if _move_timer <= 0.0:
		if _move_dir.length_squared() > 0.01:
			_move_dir = Vector2.ZERO
			_move_timer = _rng.randf_range(1.8, 3.8)
		else:
			var angle: float = _rng.randf_range(0.0, TAU)
			_move_dir = Vector2(cos(angle), sin(angle))
			_move_timer = _rng.randf_range(0.9, 2.0)

	if _move_dir.length_squared() > 0.01:
		var speed: float = 14.0 if species == "cow" else 18.0
		var next_pos: Vector2 = position + _move_dir * speed * delta
		if WANDER_BOUNDS.has_point(next_pos):
			position = next_pos
		else:
			_move_dir = -_move_dir
		if _sprite != null and absf(_move_dir.x) > 0.15:
			_sprite.flip_h = _move_dir.x < 0.0
