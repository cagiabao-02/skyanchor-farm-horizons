class_name SkyLanternOverlay
extends Control
## Non-blocking celebratory VFX overlay that floats 18 glowing pixel Sky Lanterns
## upward across the starry night sky when the player releases a wish lantern (P22).

const LANTERN_FX_TEX: Texture2D = preload("res://assets/sprites/props/sky_lantern_fx.png")

var _active: bool = false
var _elapsed: float = 0.0
var _duration: float = 3.4
var _lanterns: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func play_release(color_key: String = "gold") -> void:
	if DisplayServer.get_name() == "headless":
		return
	for c in get_children():
		c.queue_free()
	_lanterns.clear()

	var spec: Dictionary = IslandManager.LANTERN_COLOR_SPECS.get(color_key, IslandManager.LANTERN_COLOR_SPECS["gold"]) as Dictionary
	var base_tint: Color = spec.get("tint", Color(1.0, 0.88, 0.45, 1.0)) as Color

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var vw: float = maxf(480.0, get_viewport_rect().size.x)
	var vh: float = maxf(270.0, get_viewport_rect().size.y)

	for i in range(18):
		var tr: TextureRect = TextureRect.new()
		tr.texture = LANTERN_FX_TEX
		var sz: float = rng.randf_range(14.0, 24.0)
		tr.size = Vector2(sz, sz)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sx: float = rng.randf_range(24.0, vw - 44.0)
		var sy: float = vh + rng.randf_range(8.0, 110.0)
		tr.position = Vector2(sx, sy)
		tr.modulate = base_tint.lerp(Color(1.0, 0.96, 0.84, 1.0), rng.randf_range(0.0, 0.35))
		add_child(tr)
		_lanterns.append({
			"node": tr,
			"base_x": sx,
			"speed_y": rng.randf_range(68.0, 115.0),
			"sway_amp": rng.randf_range(6.0, 16.0),
			"phase": rng.randf_range(0.0, TAU),
		})

	_elapsed = 0.0
	_active = true
	visible = true


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	var fade: float = 1.0 if _elapsed < _duration - 0.8 else clampf((_duration - _elapsed) / 0.8, 0.0, 1.0)
	for entry in _lanterns:
		var tr: TextureRect = entry["node"] as TextureRect
		if tr == null or not is_instance_valid(tr):
			continue
		tr.position.y -= float(entry["speed_y"]) * delta
		tr.position.x = float(entry["base_x"]) + sin(_elapsed * 2.2 + float(entry["phase"])) * float(entry["sway_amp"])
		tr.modulate.a = fade
	if _elapsed >= _duration:
		_active = false
		visible = false
		for c in get_children():
			c.queue_free()
		_lanterns.clear()
