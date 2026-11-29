class_name ToolFeedbackEffect
extends Node2D
## Brief pixel-art ripple/spark burst spawned at a targeted cell when using a tool.

const DURATION_SEC: float = 0.28

var accent_color: Color = Color(0.95, 0.85, 0.55, 1.0)
var _elapsed: float = 0.0


func _ready() -> void:
	z_index = 25


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= DURATION_SEC:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_elapsed / DURATION_SEC, 0.0, 1.0)
	var alpha: float = 1.0 - t
	var radius: float = lerpf(2.0, 8.0, t)
	var col: Color = Color(accent_color.r, accent_color.g, accent_color.b, alpha)

	# Four pixel sparks expanding outward
	var offsets: Array[Vector2] = [
		Vector2(-radius, -radius * 0.5),
		Vector2(radius, -radius * 0.5),
		Vector2(-radius * 0.7, radius * 0.6),
		Vector2(radius * 0.7, radius * 0.6),
	]
	for off in offsets:
		draw_rect(Rect2(off.round() - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), col, true)
