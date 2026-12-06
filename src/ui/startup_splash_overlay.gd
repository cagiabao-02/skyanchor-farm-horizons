class_name StartupSplashOverlay
extends Control
## Cozy Sprout Lands-styled startup intro loading screen shown once when launching the game.
## Features an animated hot-air balloon, drifting clouds, wooden progress bar, and instant skip.

signal splash_finished()

const BALLOON_TEX: Texture2D = preload("res://assets/sprites/balloon/hot_air_balloon.png")
const PANEL_WOOD_TEX: Texture2D = preload("res://assets/ui/panels/panel_wood_main.png")

const LOADING_MESSAGES: Array[String] = [
	"Đang thổi lửa khinh khí cầu...",
	"Đang đo hướng gió & tầng mây...",
	"Đang sắp xếp hạt giống & công cụ...",
	"Sẵn sàng cất cánh tới chân trời!",
]

const TOTAL_DURATION: float = 2.6

var _elapsed: float = 0.0
var _active: bool = false
var _finishing: bool = false
var _balloon_atlas: AtlasTexture = null
var _balloon_rect: TextureRect = null
var _balloon_base_y: float = 52.0
var _clouds: Array[ColorRect] = []
var _cloud_speeds: Array[float] = []
var _bar_fill: ColorRect = null
var _bar_max_w: float = 172.0
var _status_lbl: Label = null
var _title_box: VBoxContainer = null
var _sky_bg: ColorRect = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	# Sky backdrop (transitions gently from dawn rose-blue to bright sky blue)
	_sky_bg = ColorRect.new()
	_sky_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky_bg.color = Color(0.45, 0.62, 0.84, 1.0)
	add_child(_sky_bg)

	# Soft lower horizon band
	var horizon: ColorRect = ColorRect.new()
	horizon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	horizon.offset_top = -86.0
	horizon.color = Color(0.76, 0.88, 0.96, 0.45)
	horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(horizon)

	# Drifting pixel clouds
	var cloud_specs: Array[Dictionary] = [
		{ "pos": Vector2(30, 32), "size": Vector2(68, 16), "speed": 14.0, "alpha": 0.72 },
		{ "pos": Vector2(210, 22), "size": Vector2(92, 18), "speed": 9.5, "alpha": 0.65 },
		{ "pos": Vector2(360, 56), "size": Vector2(74, 15), "speed": 16.5, "alpha": 0.78 },
		{ "pos": Vector2(95, 198), "size": Vector2(110, 20), "speed": 11.0, "alpha": 0.80 },
		{ "pos": Vector2(310, 212), "size": Vector2(88, 18), "speed": 13.0, "alpha": 0.75 },
	]
	for spec in cloud_specs:
		var cl: ColorRect = ColorRect.new()
		cl.position = spec["pos"] as Vector2
		cl.size = spec["size"] as Vector2
		cl.color = Color(0.97, 0.98, 0.96, float(spec["alpha"]))
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cl)
		_clouds.append(cl)
		_cloud_speeds.append(float(spec["speed"]))

	# Center content stack
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vbox)

	# Animated Hot Air Balloon (frame 0/1 burner flicker)
	var balloon_holder: Control = Control.new()
	balloon_holder.custom_minimum_size = Vector2(64, 62)
	balloon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(balloon_holder)

	_balloon_atlas = AtlasTexture.new()
	_balloon_atlas.atlas = BALLOON_TEX
	var fw: float = float(BALLOON_TEX.get_width()) * 0.5
	var fh: float = float(BALLOON_TEX.get_height())
	_balloon_atlas.region = Rect2(0.0, 0.0, fw, fh)

	_balloon_rect = TextureRect.new()
	_balloon_rect.texture = _balloon_atlas
	_balloon_rect.size = Vector2(52, 52)
	_balloon_rect.position = Vector2(6.0, 4.0)
	_balloon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_balloon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_balloon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_balloon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	balloon_holder.add_child(_balloon_rect)
	_balloon_base_y = _balloon_rect.position.y

	# Studio + Game Title
	_title_box = VBoxContainer.new()
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.add_theme_constant_override("separation", 2)
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_title_box)

	var studio_lbl: Label = Label.new()
	studio_lbl.text = "SKYANCHOR STUDIO"
	studio_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	studio_lbl.add_theme_font_size_override("font_size", 8)
	studio_lbl.add_theme_color_override("font_color", Color(0.96, 0.90, 0.72, 0.95))
	studio_lbl.add_theme_color_override("font_shadow_color", Color(0.24, 0.18, 0.22, 0.75))
	studio_lbl.add_theme_constant_override("shadow_offset_x", 1)
	studio_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_title_box.add_child(studio_lbl)

	var game_lbl: Label = Label.new()
	game_lbl.text = "Skyanchor Farm: Horizons!"
	game_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_lbl.add_theme_font_size_override("font_size", 16)
	game_lbl.add_theme_color_override("font_color", Color(0.99, 0.98, 0.92, 1.0))
	game_lbl.add_theme_color_override("font_shadow_color", Color(0.32, 0.20, 0.18, 0.90))
	game_lbl.add_theme_constant_override("shadow_offset_x", 1)
	game_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_title_box.add_child(game_lbl)

	# Cozy Wooden Progress Bar
	var bar_panel: PanelContainer = PanelContainer.new()
	bar_panel.custom_minimum_size = Vector2(184, 18)
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = PANEL_WOOD_TEX
	sb.texture_margin_left = 6
	sb.texture_margin_right = 6
	sb.texture_margin_top = 5
	sb.texture_margin_bottom = 5
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	bar_panel.add_theme_stylebox_override("panel", sb)
	bar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(bar_panel)

	var bar_bg: ColorRect = ColorRect.new()
	bar_bg.custom_minimum_size = Vector2(_bar_max_w, 8)
	bar_bg.color = Color(0.42, 0.28, 0.22, 0.65)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_panel.add_child(bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.position = Vector2(0, 0)
	_bar_fill.size = Vector2(0, 8)
	_bar_fill.color = Color(0.93, 0.73, 0.44, 1.0)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(_bar_fill)

	var bar_shine: ColorRect = ColorRect.new()
	bar_shine.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar_shine.offset_bottom = 2.0
	bar_shine.color = Color(0.99, 0.92, 0.68, 0.85)
	bar_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill.add_child(bar_shine)

	# Loading Status Text
	_status_lbl = Label.new()
	_status_lbl.text = LOADING_MESSAGES[0]
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 9)
	_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88, 0.95))
	_status_lbl.add_theme_color_override("font_shadow_color", Color(0.24, 0.18, 0.22, 0.75))
	_status_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_status_lbl.add_theme_constant_override("shadow_offset_y", 1)
	vbox.add_child(_status_lbl)

	# Subtle skip hint at bottom
	var skip_lbl: Label = Label.new()
	skip_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	skip_lbl.offset_top = -18.0
	skip_lbl.offset_bottom = -4.0
	skip_lbl.text = "Nhấn phím hoặc chạm bất kỳ để bỏ qua"
	skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip_lbl.add_theme_font_size_override("font_size", 8)
	skip_lbl.add_theme_color_override("font_color", Color(0.96, 0.96, 0.92, 0.72))
	skip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(skip_lbl)


func start_splash() -> void:
	if DisplayServer.get_name() == "headless":
		visible = false
		splash_finished.emit()
		return
	_elapsed = 0.0
	_active = true
	_finishing = false
	modulate.a = 1.0
	visible = true
	_bar_fill.size.x = 0.0
	_status_lbl.text = LOADING_MESSAGES[0]


func skip_splash() -> void:
	if not _active or _finishing:
		return
	_finish_splash()


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	var progress: float = clampf(_elapsed / TOTAL_DURATION, 0.0, 1.0)

	# Smooth dawn-to-sky color shift
	_sky_bg.color = Color(0.45, 0.62, 0.84, 1.0).lerp(Color(0.56, 0.78, 0.94, 1.0), progress)

	# Drift clouds
	for i in range(_clouds.size()):
		var cl: ColorRect = _clouds[i]
		cl.position.x += _cloud_speeds[i] * delta
		if cl.position.x > 500.0:
			cl.position.x = -cl.size.x - 16.0

	# Bob balloon + alternate flame frame
	_balloon_rect.position.y = _balloon_base_y + sin(_elapsed * 3.0) * 3.5
	var frame_idx: int = int(_elapsed * 4.0) % 2
	var fw: float = float(BALLOON_TEX.get_width()) * 0.5
	var fh: float = float(BALLOON_TEX.get_height())
	_balloon_atlas.region = Rect2(float(frame_idx) * fw, 0.0, fw, fh)

	# Smooth eased progress bar
	var eased: float = 1.0 - pow(1.0 - progress, 2.2)
	_bar_fill.size.x = _bar_max_w * eased

	# Rotate status message
	var msg_idx: int = mini(LOADING_MESSAGES.size() - 1, int(progress * float(LOADING_MESSAGES.size())))
	_status_lbl.text = LOADING_MESSAGES[msg_idx]

	if progress >= 1.0 and not _finishing:
		_finish_splash()


func _gui_input(event: InputEvent) -> void:
	if not _active or _finishing:
		return
	if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
		skip_splash()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _finishing:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		skip_splash()
		get_viewport().set_input_as_handled()


func _finish_splash() -> void:
	_finishing = true
	_bar_fill.size.x = _bar_max_w
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.30)
	await tw.finished
	_active = false
	visible = false
	splash_finished.emit()
