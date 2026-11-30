class_name ToolFeedbackEffect
extends Node2D
## Cozy pixel-art particle burst (dirt clods, wood chips, ore sparks, water droplets,
## or golden sparkles) with gravity arcs spawned on tool/harvest/anchor actions.

const DURATION_SEC: float = 0.36

var accent_color: Color = Color(0.95, 0.85, 0.55, 1.0)
var particle_count: int = 7

var _elapsed: float = 0.0
var _particles: Array[Dictionary] = []


func _ready() -> void:
	z_index = 25
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	for i in range(particle_count):
		var angle: float = (TAU / float(maxi(1, particle_count))) * float(i) + rng.randf_range(-0.35, 0.35)
		var spd: float = rng.randf_range(16.0, 34.0)
		var vel: Vector2 = Vector2(cos(angle) * spd, sin(angle) * spd - rng.randf_range(10.0, 22.0))
		var sz: Vector2 = Vector2(2.0, 2.0) if (i % 2 == 0) else Vector2(3.0, 2.0)
		var shade: float = rng.randf_range(0.86, 1.15)
		_particles.append({
			"pos": Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 1.0)),
			"vel": vel,
			"size": sz,
			"shade": shade,
		})


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= DURATION_SEC:
		queue_free()
		return
	for p in _particles:
		var vel: Vector2 = p["vel"] as Vector2
		vel.y += 95.0 * delta
		p["vel"] = vel
		p["pos"] = (p["pos"] as Vector2) + vel * delta
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_elapsed / DURATION_SEC, 0.0, 1.0)
	var alpha: float = 1.0 - (t * t)

	# Soft pixel pop ring in the first half
	if t < 0.55:
		var ring_t: float = t / 0.55
		var ring_r: float = lerpf(2.0, 8.0, ring_t)
		var ring_col: Color = Color(accent_color.r, accent_color.g, accent_color.b, (1.0 - ring_t) * 0.45)
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 12, ring_col, 1.0)

	for p in _particles:
		var pos: Vector2 = (p["pos"] as Vector2).round()
		var sz: Vector2 = p["size"] as Vector2
		var shade: float = float(p["shade"])
		var col: Color = Color(
			clampf(accent_color.r * shade, 0.0, 1.0),
			clampf(accent_color.g * shade, 0.0, 1.0),
			clampf(accent_color.b * shade, 0.0, 1.0),
			alpha
		)
		draw_rect(Rect2(pos - sz * 0.5, sz), col, true)
