class_name SkyCreatureCompanion
extends InteractableProp
## Magical sky-creature actor (Cloud Jelly, Storm Ram, Terrapin Isle).
## Works both as a wild encounter on high-tier/anchored visiting islands (lured via Wind Chime)
## and as a permanent companion living on Home Island.

const TEX_CLOUD_JELLY: Texture2D = preload("res://assets/sprites/animals/creature_cloud_jelly.png")
const TEX_STORM_RAM: Texture2D = preload("res://assets/sprites/animals/creature_storm_ram.png")
const TEX_TERRAPIN_ISLE: Texture2D = preload("res://assets/sprites/animals/creature_terrapin_isle.png")

const WANDER_BOUNDS: Rect2 = Rect2(44.0, 96.0, 340.0, 156.0)

var creature_uid: String = ""
var species: String = "cloud_jelly"
var is_wild: bool = false

var _sprite: Sprite2D = null
var _badge_label: Label = null
var _anim_time: float = 0.0
var _move_timer: float = 1.6
var _move_dir: Vector2 = Vector2.ZERO
var _home_anchor_pos: Vector2 = Vector2.ZERO
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup_wild(sp: String, spawn_pos: Vector2) -> void:
	_rng.randomize()
	is_wild = true
	species = sp
	creature_uid = "wild_%s" % sp
	prop_id = &"wild_sky_creature"
	footprint_size = Vector2i(2, 2)
	position = spawn_pos
	_home_anchor_pos = spawn_pos
	_ensure_visuals()
	var spec: Dictionary = IslandManager.get_sky_creature_spec(species)
	var cname: String = String(spec.get("name", "Sinh vật mây"))
	prompt_text = "[Cầm Chuông Gió Mây + Chuột phải] Dụ %s về Đảo Nhà!" % cname
	if _badge_label != null:
		_badge_label.text = "♪"
		_badge_label.add_theme_color_override("font_color", Color(0.74, 0.94, 1.0, 1.0))
		_badge_label.visible = true


func setup_companion(data: Dictionary) -> void:
	_rng.randomize()
	is_wild = false
	creature_uid = String(data.get("uid", ""))
	species = String(data.get("species", "cloud_jelly"))
	prop_id = &"sky_creature_companion"
	footprint_size = Vector2i(2, 2)
	position = Vector2(float(data.get("x", 150.0)), float(data.get("y", 156.0)))
	_home_anchor_pos = position
	_move_timer = _rng.randf_range(0.6, 2.0)
	_ensure_visuals()
	update_from_data(data)


func _ensure_visuals() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.hframes = 2
		_sprite.vframes = 1
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.position = Vector2(0.0, -8.0)
		add_child(_sprite)

	match species:
		"storm_ram":
			_sprite.texture = TEX_STORM_RAM
		"terrapin_isle":
			_sprite.texture = TEX_TERRAPIN_ISLE
		_:
			_sprite.texture = TEX_CLOUD_JELLY

	if _badge_label == null:
		_badge_label = Label.new()
		_badge_label.position = Vector2(-10.0, -25.0)
		_badge_label.size = Vector2(20.0, 12.0)
		_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_badge_label.add_theme_font_size_override("font_size", 9)
		_badge_label.add_theme_color_override("font_shadow_color", Color(0.15, 0.10, 0.14, 0.9))
		_badge_label.add_theme_constant_override("shadow_offset_x", 1)
		_badge_label.add_theme_constant_override("shadow_offset_y", 1)
		add_child(_badge_label)


func update_from_data(data: Dictionary) -> void:
	if is_wild:
		return
	var spec: Dictionary = IslandManager.get_sky_creature_spec(species)
	var cname: String = String(data.get("name", spec.get("name", "Sinh vật mây")))
	if species == "cloud_jelly":
		prompt_text = "[Chuột phải] Chạm %s (tự tưới ô đất bằng Nước Mây)" % cname
		if _badge_label != null:
			_badge_label.visible = false
	elif species == "storm_ram":
		var ready: bool = bool(data.get("has_product", false))
		if ready:
			prompt_text = "[Chuột phải] Thu +1 Tơ Ánh Sáng từ %s!" % cname
			if _badge_label != null:
				_badge_label.text = "★"
				_badge_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42, 1.0))
				_badge_label.visible = true
		else:
			prompt_text = "[Chuột phải] %s (tích điện ngày Mưa/Gió hoặc Tầng Cực Quang)" % cname
			if _badge_label != null:
				_badge_label.visible = false
	elif species == "terrapin_isle":
		var cid_s: String = String(data.get("crop_id", ""))
		if cid_s.is_empty():
			prompt_text = "[Cầm Hạt giống + Chuột phải] Trồng trên mai %s (lớn nhanh x2!)" % cname
			if _badge_label != null:
				_badge_label.visible = false
		else:
			var crop_data: CropData = InventoryManager.get_crop_data(StringName(cid_s))
			var stage: int = int(data.get("crop_stage", 0))
			var mature: bool = crop_data != null and stage >= crop_data.get_max_stage()
			var c_nm: String = crop_data.display_name if crop_data != null else cid_s
			if mature:
				prompt_text = "[Chuột phải] Thu hoạch %s trên mai %s!" % [c_nm, cname]
				if _badge_label != null:
					_badge_label.text = "★"
					_badge_label.add_theme_color_override("font_color", Color(0.86, 0.98, 0.46, 1.0))
					_badge_label.visible = true
			else:
				var max_st: int = crop_data.get_max_stage() + 1 if crop_data != null else 4
				prompt_text = "[Chuột phải] %s đang nuôi %s (GĐ %d/%d • x2)" % [cname, c_nm, stage + 1, max_st]
				if _badge_label != null:
					_badge_label.text = "✿"
					_badge_label.add_theme_color_override("font_color", Color(0.72, 0.94, 0.56, 1.0))
					_badge_label.visible = true


func _process(delta: float) -> void:
	_anim_time += delta
	if _sprite != null:
		var rate: float = 2.6 if species == "cloud_jelly" else (3.4 if _move_dir.length_squared() > 0.01 else 1.8)
		_sprite.frame = int(_anim_time * rate) % 2
		if species == "cloud_jelly":
			_sprite.position.y = -10.0 + sin(_anim_time * 2.8) * 2.5
		else:
			_sprite.position.y = -8.0

	if _badge_label != null and _badge_label.visible:
		_badge_label.position.y = -25.0 + sin(_anim_time * 3.6) * 1.5

	if GameManager.is_control_locked():
		return

	_move_timer -= delta
	if _move_timer <= 0.0:
		if _move_dir.length_squared() > 0.01:
			_move_dir = Vector2.ZERO
			_move_timer = _rng.randf_range(1.6, 3.4)
			if not is_wild:
				IslandManager.update_sky_creature_position(creature_uid, position)
		else:
			var angle: float = _rng.randf_range(0.0, TAU)
			_move_dir = Vector2(cos(angle), sin(angle))
			_move_timer = _rng.randf_range(1.0, 2.2)

	if _move_dir.length_squared() > 0.01:
		var spd: float = 13.0 if species == "cloud_jelly" else (11.0 if species == "terrapin_isle" else 15.0)
		var next_pos: Vector2 = position + _move_dir * spd * delta
		if is_wild:
			if next_pos.distance_to(_home_anchor_pos) <= 28.0:
				position = next_pos
			else:
				_move_dir = (_home_anchor_pos - position).normalized()
		elif WANDER_BOUNDS.has_point(next_pos):
			position = next_pos
		else:
			_move_dir = -_move_dir
		if _sprite != null and absf(_move_dir.x) > 0.15:
			_sprite.flip_h = _move_dir.x < 0.0


func _exit_tree() -> void:
	if not is_wild and not creature_uid.is_empty() and is_instance_valid(IslandManager):
		IslandManager.update_sky_creature_position(creature_uid, position)
