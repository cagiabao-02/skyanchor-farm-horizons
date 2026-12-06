class_name NewGameIntroOverlay
extends Control
## Cozy 4-slide animated pixel storybook opening cutscene played when starting a New Game.
## Features live animated scenes, typewriter narration, instant reveal/advance, and Skip.

signal intro_finished()

const PANEL_WOOD_TEX: Texture2D = preload("res://assets/ui/panels/panel_wood_main.png")
const BTN_LIGHT_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const BTN_MED_TEX: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const BALLOON_TEX: Texture2D = preload("res://assets/sprites/balloon/hot_air_balloon.png")
const HOUSE_TEX: Texture2D = preload("res://assets/sprites/buildings/small_house.png")
const SKYHEART_TEX: Texture2D = preload("res://assets/sprites/props/skyheart_core.png")
const LETTER_TEX: Texture2D = preload("res://assets/ui/icons/icon_menu_letter.png")
const PLAYER_TEX: Texture2D = preload("res://assets/sprites/player/player_walk_48x48.png")

const TYPE_SPEED: float = 44.0 # characters per second

var _slides: Array[Dictionary] = []
var _slide_index: int = 0
var _active: bool = false
var _finishing: bool = false
var _anim_time: float = 0.0
var _typed_chars: float = 0.0
var _full_text: String = ""

var _stage_bg: ColorRect = null
var _stage_horizon: ColorRect = null
var _stage_actors: Control = null
var _chapter_lbl: Label = null
var _story_lbl: Label = null
var _dots_lbl: Label = null
var _prev_btn: Button = null
var _next_btn: Button = null
var _skip_btn: Button = null

# Animated actor refs per slide
var _clouds: Array[ColorRect] = []
var _stars: Array[ColorRect] = []
var _main_actor: TextureRect = null
var _secondary_actor: TextureRect = null
var _balloon_atlas: AtlasTexture = null
var _main_base_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.08, 0.09, 0.14, 0.96)
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(396, 226)
	panel.add_theme_stylebox_override("panel", _make_tex_style(PANEL_WOOD_TEX, 8, 8))
	center.add_child(panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 5)
	panel.add_child(root_vb)

	# Top Header: Chapter title + Skip button
	var header: HBoxContainer = HBoxContainer.new()
	root_vb.add_child(header)

	_chapter_lbl = Label.new()
	_chapter_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chapter_lbl.add_theme_font_size_override("font_size", 10)
	_chapter_lbl.add_theme_color_override("font_color", Color(0.32, 0.19, 0.13, 1.0))
	header.add_child(_chapter_lbl)

	_skip_btn = Button.new()
	_skip_btn.text = "Bỏ qua >>"
	_skip_btn.custom_minimum_size = Vector2(64, 18)
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_style_button(_skip_btn, 8)
	_skip_btn.pressed.connect(skip_intro)
	header.add_child(_skip_btn)

	# Animated Pixel Illustration Stage (clipped)
	var stage_frame: PanelContainer = PanelContainer.new()
	stage_frame.custom_minimum_size = Vector2(376, 108)
	var frame_sb: StyleBoxFlat = StyleBoxFlat.new()
	frame_sb.bg_color = Color(0.28, 0.19, 0.15, 1.0)
	frame_sb.set_border_width_all(2)
	frame_sb.border_color = Color(0.56, 0.38, 0.36, 1.0)
	frame_sb.set_corner_radius_all(3)
	stage_frame.add_theme_stylebox_override("panel", frame_sb)
	root_vb.add_child(stage_frame)

	var stage_clip: Control = Control.new()
	stage_clip.clip_contents = true
	stage_clip.custom_minimum_size = Vector2(372, 104)
	stage_frame.add_child(stage_clip)

	_stage_bg = ColorRect.new()
	_stage_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_clip.add_child(_stage_bg)

	_stage_horizon = ColorRect.new()
	_stage_horizon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_stage_horizon.offset_top = -34.0
	stage_clip.add_child(_stage_horizon)

	_stage_actors = Control.new()
	_stage_actors.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_clip.add_child(_stage_actors)

	# Story Text Area
	_story_lbl = Label.new()
	_story_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_lbl.custom_minimum_size = Vector2(374, 48)
	_story_lbl.add_theme_font_size_override("font_size", 9)
	_story_lbl.add_theme_color_override("font_color", Color(0.26, 0.16, 0.12, 1.0))
	root_vb.add_child(_story_lbl)

	# Bottom Row: Slide progress indicator + Back & Next buttons
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	root_vb.add_child(footer)

	_dots_lbl = Label.new()
	_dots_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dots_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dots_lbl.add_theme_font_size_override("font_size", 8)
	_dots_lbl.add_theme_color_override("font_color", Color(0.46, 0.30, 0.22, 1.0))
	footer.add_child(_dots_lbl)

	_prev_btn = Button.new()
	_prev_btn.text = "< Quay lại"
	_prev_btn.custom_minimum_size = Vector2(74, 22)
	_prev_btn.focus_mode = Control.FOCUS_NONE
	_style_button(_prev_btn, 9)
	_prev_btn.pressed.connect(_on_prev_pressed)
	footer.add_child(_prev_btn)

	_next_btn = Button.new()
	_next_btn.text = "Tiếp theo >"
	_next_btn.custom_minimum_size = Vector2(92, 22)
	_next_btn.focus_mode = Control.FOCUS_NONE
	_style_button(_next_btn, 9)
	_next_btn.pressed.connect(_on_advance_pressed)
	footer.add_child(_next_btn)


func start_intro(farm_name: String) -> void:
	var safe_name: String = farm_name.strip_edges()
	if safe_name.is_empty():
		safe_name = "Nông Trại Skyanchor"

	_slides = [
		{
			"id": "letter",
			"chapter": "Mở Màn 1/4 • Bức Thư Giữa Biển Sao",
			"bg": Color(0.14, 0.17, 0.30, 1.0),
			"horizon": Color(0.24, 0.27, 0.44, 0.65),
			"text": "Giữa nhịp sống hối hả nơi mặt đất, bạn mở bức thư cũ của Ông Nội kèm chiếc Chìa Khóa Đảo Mây:\n\"Nếu một ngày cháu thấy mỏi mệt, hãy bay lên khỏi tầng mây — nơi có một hòn đảo nhỏ luôn chờ cháu trở về.\"",
		},
		{
			"id": "flight",
			"chapter": "Mở Màn 2/4 • Chuyến Bay Lên Tầng Nắng Gió",
			"bg": Color(0.58, 0.72, 0.88, 1.0),
			"horizon": Color(0.96, 0.78, 0.68, 0.75),
			"text": "Sáng hôm sau, bạn gác lại mọi âu lo, mang theo chiếc balô nhỏ cùng vài hạt giống đầu tiên, bước lên chuyến khinh khí cầu bay thẳng lên độ cao 2.500m...",
		},
		{
			"id": "home_island",
			"chapter": "Mở Màn 3/4 • %s" % safe_name,
			"bg": Color(0.54, 0.78, 0.94, 1.0),
			"horizon": Color(0.84, 0.94, 0.98, 0.65),
			"text": "Xuyên qua biển mây trắng muốt, %s hiện ra bình yên dưới nắng sớm — ngôi nhà gỗ ấm cúng, mảnh vườn xanh mướt và trụ Lõi Khinh Đảo cổ xưa đang chờ bàn tay chăm sóc." % safe_name,
		},
		{
			"id": "horizons",
			"chapter": "Mở Màn 4/4 • Mỗi Ngày Một Chân Trời Mới",
			"bg": Color(0.48, 0.74, 0.92, 1.0),
			"horizon": Color(0.95, 0.88, 0.70, 0.62),
			"text": "Mỗi bình minh, gió trời sẽ mang một hòn đảo bay mới ghé ngang qua chân trời.\nHãy gieo hạt, kết bạn, khám phá bí ẩn tầng mây và neo giữ những vùng đất bạn yêu quý nhất!",
		},
	]

	if DisplayServer.get_name() == "headless":
		visible = false
		intro_finished.emit()
		return

	_slide_index = 0
	_active = true
	_finishing = false
	modulate.a = 0.0
	visible = true
	GameManager.push_control_lock()
	TimeManager.is_paused = true
	_show_slide(0)
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.25)


func get_slide_count() -> int:
	return _slides.size()


func skip_intro() -> void:
	if not _active or _finishing:
		return
	AudioManager.play_sfx(&"ui_click")
	_finish_intro()


func _show_slide(idx: int) -> void:
	_slide_index = clampi(idx, 0, _slides.size() - 1)
	var slide: Dictionary = _slides[_slide_index]
	_chapter_lbl.text = String(slide["chapter"])
	_stage_bg.color = slide["bg"] as Color
	_stage_horizon.color = slide["horizon"] as Color
	_full_text = String(slide["text"])
	_typed_chars = 0.0
	_story_lbl.text = ""
	_anim_time = 0.0

	var dot_parts: Array[String] = []
	for i in range(_slides.size()):
		dot_parts.append("●" if i == _slide_index else "○")
	_dots_lbl.text = " ".join(dot_parts) + "   (Space / Chạm để tiếp tục)"
	if _prev_btn != null:
		_prev_btn.visible = _slide_index > 0
	_next_btn.text = "Bắt đầu ngay!" if _slide_index >= _slides.size() - 1 else "Tiếp theo >"

	_build_stage_for_slide(String(slide["id"]))


func _build_stage_for_slide(slide_id: String) -> void:
	for c in _stage_actors.get_children():
		c.queue_free()
	_clouds.clear()
	_stars.clear()
	_main_actor = null
	_secondary_actor = null
	_balloon_atlas = null

	if slide_id == "letter":
		# Twinkling pixel stars
		var star_positions: Array[Vector2] = [
			Vector2(28, 16), Vector2(74, 28), Vector2(118, 12), Vector2(168, 22),
			Vector2(226, 14), Vector2(284, 26), Vector2(332, 15), Vector2(354, 42),
			Vector2(48, 56), Vector2(310, 60),
		]
		for sp in star_positions:
			var st: ColorRect = ColorRect.new()
			st.position = sp
			st.size = Vector2(2, 2)
			st.color = Color(0.98, 0.95, 0.78, 0.9)
			_stage_actors.add_child(st)
			_stars.append(st)

		# Soft glowing aura behind Grandfather's Letter
		var glow: ColorRect = ColorRect.new()
		glow.position = Vector2(160, 28)
		glow.size = Vector2(52, 52)
		glow.color = Color(0.95, 0.84, 0.56, 0.20)
		_stage_actors.add_child(glow)

		_main_actor = TextureRect.new()
		_main_actor.texture = LETTER_TEX
		_main_actor.position = Vector2(168, 34)
		_main_actor.size = Vector2(36, 36)
		_main_actor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_main_actor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_main_actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_stage_actors.add_child(_main_actor)
		_main_base_pos = _main_actor.position

	elif slide_id == "flight":
		_add_stage_clouds(Color(0.99, 0.94, 0.88, 0.82))
		_balloon_atlas = AtlasTexture.new()
		_balloon_atlas.atlas = BALLOON_TEX
		_balloon_atlas.region = Rect2(0.0, 0.0, float(BALLOON_TEX.get_width()) * 0.5, float(BALLOON_TEX.get_height()))
		_main_actor = TextureRect.new()
		_main_actor.texture = _balloon_atlas
		_main_actor.position = Vector2(158, 20)
		_main_actor.size = Vector2(56, 56)
		_main_actor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_main_actor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_main_actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_stage_actors.add_child(_main_actor)
		_main_base_pos = _main_actor.position

	elif slide_id == "home_island":
		_add_stage_clouds(Color(0.97, 0.98, 0.96, 0.78))
		# Mini floating grassy island silhouette
		var dirt: ColorRect = ColorRect.new()
		dirt.position = Vector2(106, 78)
		dirt.size = Vector2(160, 14)
		dirt.color = Color(0.62, 0.44, 0.34, 1.0)
		_stage_actors.add_child(dirt)

		var grass: ColorRect = ColorRect.new()
		grass.position = Vector2(96, 66)
		grass.size = Vector2(180, 14)
		grass.color = Color(0.65, 0.77, 0.42, 1.0)
		_stage_actors.add_child(grass)

		# Single Small Cottage cropped cleanly from small_house.png (64x64 region)
		var house_atlas: AtlasTexture = AtlasTexture.new()
		house_atlas.atlas = HOUSE_TEX
		house_atlas.region = Rect2(64.0, 128.0, 64.0, 64.0)
		var house_rect: TextureRect = TextureRect.new()
		house_rect.texture = house_atlas
		house_rect.position = Vector2(118, 18)
		house_rect.size = Vector2(56, 56)
		house_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		house_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		house_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_stage_actors.add_child(house_rect)

		# Awakened Skyheart Core pillar cleanly beside the house
		var core_atlas: AtlasTexture = AtlasTexture.new()
		core_atlas.atlas = SKYHEART_TEX
		core_atlas.region = Rect2(32.0, 0.0, 32.0, 48.0)
		_secondary_actor = TextureRect.new()
		_secondary_actor.texture = core_atlas
		_secondary_actor.position = Vector2(214, 24)
		_secondary_actor.size = Vector2(30, 45)
		_secondary_actor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_secondary_actor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_secondary_actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_stage_actors.add_child(_secondary_actor)

	elif slide_id == "horizons":
		_add_stage_clouds(Color(0.99, 0.97, 0.92, 0.80))
		# Distant drifting islands on the horizon
		for d_spec in [
			{ "pos": Vector2(42, 62), "w": 44 },
			{ "pos": Vector2(286, 54), "w": 52 },
		]:
			var dw: float = float(d_spec["w"])
			var dp: Vector2 = d_spec["pos"] as Vector2
			var isl_g: ColorRect = ColorRect.new()
			isl_g.position = dp
			isl_g.size = Vector2(dw, 7)
			isl_g.color = Color(0.56, 0.73, 0.48, 0.92)
			_stage_actors.add_child(isl_g)
			var isl_d: ColorRect = ColorRect.new()
			isl_d.position = dp + Vector2(6, 7)
			isl_d.size = Vector2(dw - 12, 6)
			isl_d.color = Color(0.58, 0.45, 0.38, 0.88)
			_stage_actors.add_child(isl_d)

		# Foreground grassy ledge + wooden pier + player standing firmly on pier + moored hot-air balloon
		var pier_post_l: ColorRect = ColorRect.new()
		pier_post_l.position = Vector2(138, 84)
		pier_post_l.size = Vector2(6, 12)
		pier_post_l.color = Color(0.56, 0.38, 0.28, 1.0)
		_stage_actors.add_child(pier_post_l)
		var pier_post_r: ColorRect = ColorRect.new()
		pier_post_r.position = Vector2(228, 84)
		pier_post_r.size = Vector2(6, 12)
		pier_post_r.color = Color(0.56, 0.38, 0.28, 1.0)
		_stage_actors.add_child(pier_post_r)

		var pier: ColorRect = ColorRect.new()
		pier.position = Vector2(128, 76)
		pier.size = Vector2(116, 10)
		pier.color = Color(0.74, 0.52, 0.36, 1.0)
		_stage_actors.add_child(pier)
		var pier_hi: ColorRect = ColorRect.new()
		pier_hi.position = Vector2(128, 76)
		pier_hi.size = Vector2(116, 2)
		pier_hi.color = Color(0.86, 0.66, 0.46, 1.0)
		_stage_actors.add_child(pier_hi)

		var p_atlas: AtlasTexture = AtlasTexture.new()
		p_atlas.atlas = PLAYER_TEX
		p_atlas.region = Rect2(0.0, 0.0, 48.0, 48.0)
		var player_rect: TextureRect = TextureRect.new()
		player_rect.texture = p_atlas
		player_rect.position = Vector2(146, 48)
		player_rect.size = Vector2(42, 42)
		player_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		player_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		player_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_stage_actors.add_child(player_rect)

		_balloon_atlas = AtlasTexture.new()
		_balloon_atlas.atlas = BALLOON_TEX
		_balloon_atlas.region = Rect2(0.0, 0.0, float(BALLOON_TEX.get_width()) * 0.5, float(BALLOON_TEX.get_height()))
		_main_actor = TextureRect.new()
		_main_actor.texture = _balloon_atlas
		_main_actor.position = Vector2(204, 24)
		_main_actor.size = Vector2(54, 54)
		_main_actor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_main_actor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_main_actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_stage_actors.add_child(_main_actor)
		_main_base_pos = _main_actor.position


func _add_stage_clouds(col: Color) -> void:
	var specs: Array[Dictionary] = [
		{ "pos": Vector2(18, 16), "size": Vector2(56, 12) },
		{ "pos": Vector2(164, 10), "size": Vector2(72, 13) },
		{ "pos": Vector2(292, 24), "size": Vector2(60, 12) },
		{ "pos": Vector2(64, 84), "size": Vector2(84, 14) },
	]
	for sp in specs:
		var cl: ColorRect = ColorRect.new()
		cl.position = sp["pos"] as Vector2
		cl.size = sp["size"] as Vector2
		cl.color = col
		_stage_actors.add_child(cl)
		_clouds.append(cl)


func _process(delta: float) -> void:
	if not _active:
		return
	_anim_time += delta

	# Typewriter reveal
	if _typed_chars < float(_full_text.length()):
		_typed_chars = minf(float(_full_text.length()), _typed_chars + TYPE_SPEED * delta)
		_story_lbl.text = _full_text.substr(0, int(_typed_chars))

	# Animate clouds
	for i in range(_clouds.size()):
		var cl: ColorRect = _clouds[i]
		cl.position.x += (10.0 + float(i % 3) * 4.5) * delta
		if cl.position.x > 390.0:
			cl.position.x = -cl.size.x - 10.0

	# Twinkle stars
	for i in range(_stars.size()):
		var st: ColorRect = _stars[i]
		st.modulate.a = 0.45 + 0.55 * absf(sin(_anim_time * 2.2 + float(i) * 0.9))

	# Bob main actor & flicker balloon flame
	if _main_actor != null:
		_main_actor.position.y = _main_base_pos.y + sin(_anim_time * 2.6) * 3.0
	if _balloon_atlas != null:
		var frame_idx: int = int(_anim_time * 4.0) % 2
		var fw: float = float(BALLOON_TEX.get_width()) * 0.5
		var fh: float = float(BALLOON_TEX.get_height())
		_balloon_atlas.region = Rect2(float(frame_idx) * fw, 0.0, fw, fh)


func _on_prev_pressed() -> void:
	if not _active or _finishing or _slide_index <= 0:
		return
	AudioManager.play_sfx(&"ui_click")
	_show_slide(_slide_index - 1)


func _on_advance_pressed() -> void:
	if not _active or _finishing:
		return
	AudioManager.play_sfx(&"ui_click")
	if int(_typed_chars) < _full_text.length():
		_typed_chars = float(_full_text.length())
		_story_lbl.text = _full_text
		return
	if _slide_index + 1 < _slides.size():
		_show_slide(_slide_index + 1)
	else:
		_finish_intro()


func _gui_input(event: InputEvent) -> void:
	if not _active or _finishing:
		return
	if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
		_on_advance_pressed()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _finishing:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kev: InputEventKey = event as InputEventKey
		if kev.keycode == KEY_ESCAPE:
			skip_intro()
			get_viewport().set_input_as_handled()
		elif kev.keycode == KEY_LEFT or kev.keycode == KEY_BACKSPACE:
			_on_prev_pressed()
			get_viewport().set_input_as_handled()
		elif kev.keycode == KEY_SPACE or kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER:
			_on_advance_pressed()
			get_viewport().set_input_as_handled()


func _finish_intro() -> void:
	_finishing = true
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.28)
	await tw.finished
	_active = false
	visible = false
	TimeManager.is_paused = false
	GameManager.pop_control_lock()
	intro_finished.emit()


func _make_tex_style(tex: Texture2D, margin: int, pad: int) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _style_button(btn: Button, font_sz: int) -> void:
	btn.add_theme_stylebox_override("normal", _make_tex_style(BTN_LIGHT_TEX, 5, 4))
	btn.add_theme_stylebox_override("hover", _make_tex_style(BTN_LIGHT_TEX, 5, 4))
	btn.add_theme_stylebox_override("pressed", _make_tex_style(BTN_MED_TEX, 5, 4))
	btn.add_theme_color_override("font_color", Color(0.28, 0.17, 0.12, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(0.18, 0.10, 0.06, 1.0))
	btn.add_theme_font_size_override("font_size", font_sz)
