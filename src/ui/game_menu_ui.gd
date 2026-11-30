class_name GameMenuUI
extends Control
## Stardew Valley-style unified tabbed menu with top wooden folder tabs:
## Tab 0: Inventory (20-slot drag-and-drop bag) + Farmer Portrait & Stats card
## Tab 1: Sky Islands overview & log
## Tab 2: Save / Load / New Game / Controls Guide
## Tab 3: Audio (Music / SFX / Weather sliders) & Reduce Screen Shake toggle

signal save_requested()
signal load_requested()
signal new_game_requested()
signal guide_requested()
signal open_world_map_requested()

const SLOT_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/slot_wood_normal.png")
const SLOT_TEX_HOVER: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")
const TAB_TEX_ACTIVE: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const TAB_TEX_INACTIVE: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const PLAYER_WALK_TEX: Texture2D = preload("res://assets/sprites/player/player_walk_48x48.png")
const ICON_MENU_SAVE: Texture2D = preload("res://assets/ui/icons/icon_tab_save.png")
const ICON_MENU_LOAD: Texture2D = preload("res://assets/ui/icons/icon_menu_load.png")
const ICON_MENU_RESTART: Texture2D = preload("res://assets/ui/icons/icon_menu_restart.png")
const ICON_MENU_LETTER: Texture2D = preload("res://assets/ui/icons/icon_menu_letter.png")
const SLOT_SIZE: Vector2 = Vector2(28, 28)

@onready var _dimmer: ColorRect = $Dimmer
@onready var _menu_shell: VBoxContainer = $Center/MenuShell
@onready var _tab_bag_btn: Button = $Center/MenuShell/TabStrip/TabBagButton
@onready var _tab_map_btn: Button = $Center/MenuShell/TabStrip/TabMapButton
@onready var _tab_save_btn: Button = $Center/MenuShell/TabStrip/TabSaveButton
@onready var _tab_audio_btn: Button = $Center/MenuShell/TabStrip/TabAudioButton
@onready var _close_btn: Button = $Center/MenuShell/TabStrip/CloseButton

@onready var _bag_page: VBoxContainer = $Center/MenuShell/MainPanel/Pages/BagPage
@onready var _bag_grid: GridContainer = $Center/MenuShell/MainPanel/Pages/BagPage/BagGrid
@onready var _bag_info_label: Label = $Center/MenuShell/MainPanel/Pages/BagPage/BagInfoLabel
@onready var _portrait_tex: TextureRect = $Center/MenuShell/MainPanel/Pages/BagPage/ProfileRow/PortraitFrame/PortraitSprite
@onready var _farm_title_label: Label = $Center/MenuShell/MainPanel/Pages/BagPage/ProfileRow/StatsVBox/FarmTitleLabel
@onready var _day_weather_label: Label = $Center/MenuShell/MainPanel/Pages/BagPage/ProfileRow/StatsVBox/DayWeatherLabel
@onready var _coins_energy_label: Label = $Center/MenuShell/MainPanel/Pages/BagPage/ProfileRow/StatsVBox/FundsRow/CoinsEnergyLabel
@onready var _gear_stats_label: Label = $Center/MenuShell/MainPanel/Pages/BagPage/ProfileRow/StatsVBox/GearStatsLabel

@onready var _map_page: VBoxContainer = $Center/MenuShell/MainPanel/Pages/MapPage
@onready var _islands_list: VBoxContainer = $Center/MenuShell/MainPanel/Pages/MapPage/IslandsScroll/IslandsList
@onready var _open_full_map_btn: Button = $Center/MenuShell/MainPanel/Pages/MapPage/OpenFullMapButton

@onready var _save_page: VBoxContainer = $Center/MenuShell/MainPanel/Pages/SavePage
@onready var _save_status_label: Label = $Center/MenuShell/MainPanel/Pages/SavePage/SaveStatusLabel
@onready var _save_btn: Button = $Center/MenuShell/MainPanel/Pages/SavePage/SaveActionsScroll/SaveActionsGrid/SaveButton
@onready var _load_btn: Button = $Center/MenuShell/MainPanel/Pages/SavePage/SaveActionsScroll/SaveActionsGrid/LoadButton
@onready var _new_game_btn: Button = $Center/MenuShell/MainPanel/Pages/SavePage/SaveActionsScroll/SaveActionsGrid/NewGameButton
@onready var _guide_btn: Button = $Center/MenuShell/MainPanel/Pages/SavePage/SaveActionsScroll/SaveActionsGrid/GuideButton

@onready var _audio_page: VBoxContainer = $Center/MenuShell/MainPanel/Pages/AudioPage
@onready var _music_slider: HSlider = $Center/MenuShell/MainPanel/Pages/AudioPage/MusicRow/MusicSlider
@onready var _sfx_slider: HSlider = $Center/MenuShell/MainPanel/Pages/AudioPage/SfxRow/SfxSlider
@onready var _weather_slider: HSlider = $Center/MenuShell/MainPanel/Pages/AudioPage/WeatherRow/WeatherSlider
@onready var _reduce_shake_check: CheckButton = $Center/MenuShell/MainPanel/Pages/AudioPage/ReduceShakeCheck

var _current_tab: int = 0
var _tab_buttons: Array[Button] = []
var _pages: Array[Control] = []
var _slot_panels: Array[PanelContainer] = []
var _slot_icons: Array[TextureRect] = []
var _slot_counts: Array[Label] = []
var _sb_normal: StyleBoxTexture = null
var _sb_hover: StyleBoxTexture = null
var _sb_tab_active: StyleBoxTexture = null
var _sb_tab_inactive: StyleBoxTexture = null


class MenuBagSlotPanel extends PanelContainer:
	var slot_index: int = -1
	var on_drop_callback: Callable

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if slot_index < 0 or slot_index >= InventoryManager.bag_slots.size():
			return null
		var slot: Dictionary = InventoryManager.bag_slots[slot_index]
		if slot.is_empty():
			return null
		var item_id: StringName = StringName(slot.get("item_id", ""))
		var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
		if data != null and data.icon != null:
			var preview: TextureRect = TextureRect.new()
			preview.texture = data.icon
			preview.custom_minimum_size = Vector2(18, 18)
			preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
			set_drag_preview(preview)
		return { "from_menu_bag_index": slot_index }

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return data is Dictionary and (data as Dictionary).has("from_menu_bag_index")

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if data is Dictionary and (data as Dictionary).has("from_menu_bag_index"):
			var from_idx: int = int((data as Dictionary)["from_menu_bag_index"])
			if on_drop_callback.is_valid():
				on_drop_callback.call(from_idx, slot_index)


func _ready() -> void:
	visible = false
	_sb_normal = _make_box(SLOT_TEX_NORMAL, 4.0, 4.0, 5.0, 3.0)
	_sb_hover = _make_box(SLOT_TEX_HOVER, 4.0, 4.0, 5.0, 3.0)
	_sb_tab_active = _make_box(TAB_TEX_ACTIVE, 5.0, 5.0, 4.0, 2.0)
	_sb_tab_inactive = _make_box(TAB_TEX_INACTIVE, 5.0, 5.0, 5.0, 2.0)

	_tab_buttons = [_tab_bag_btn, _tab_map_btn, _tab_save_btn, _tab_audio_btn]
	_pages = [_bag_page, _map_page, _save_page, _audio_page]

	for idx in range(_tab_buttons.size()):
		_tab_buttons[idx].pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			select_tab(idx)
		)

	_save_btn.icon = ICON_MENU_SAVE
	_load_btn.icon = ICON_MENU_LOAD
	_new_game_btn.icon = ICON_MENU_RESTART
	_guide_btn.icon = ICON_MENU_LETTER
	for action_btn in [_save_btn, _load_btn, _new_game_btn, _guide_btn]:
		action_btn.add_theme_constant_override("h_separation", 8)

	_close_btn.pressed.connect(close_menu)
	_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gui_input.connect(_on_backdrop_gui_input)

	# Portrait atlas (front-facing farmer frame from player_walk_48x48.png)
	var portrait_atlas: AtlasTexture = AtlasTexture.new()
	portrait_atlas.atlas = PLAYER_WALK_TEX
	portrait_atlas.region = Rect2(12, 10, 24, 28)
	_portrait_tex.texture = portrait_atlas

	# Save tab buttons
	_save_btn.pressed.connect(func() -> void: save_requested.emit())
	_load_btn.pressed.connect(func() -> void: load_requested.emit())
	_new_game_btn.pressed.connect(func() -> void: new_game_requested.emit())
	_guide_btn.pressed.connect(func() -> void: guide_requested.emit())
	_open_full_map_btn.pressed.connect(func() -> void:
		close_menu()
		open_world_map_requested.emit()
	)

	# Audio tab sliders & toggle
	_music_slider.value = AudioManager.music_volume
	_sfx_slider.value = AudioManager.sfx_volume
	_weather_slider.value = AudioManager.weather_volume
	_reduce_shake_check.button_pressed = not AudioManager.reduce_screen_shake
	_music_slider.value_changed.connect(func(v: float) -> void: AudioManager.set_music_volume(v))
	_sfx_slider.value_changed.connect(func(v: float) -> void: AudioManager.set_sfx_volume(v))
	_weather_slider.value_changed.connect(func(v: float) -> void: AudioManager.set_weather_volume(v))
	_reduce_shake_check.toggled.connect(func(on: bool) -> void: AudioManager.set_reduce_screen_shake(not on))

	_build_bag_grid()
	InventoryManager.inventory_changed.connect(_refresh_if_open)
	InventoryManager.coins_changed.connect(func(_c: int) -> void: _refresh_if_open())
	GameManager.energy_changed.connect(func(_cur: int, _m: int) -> void: _refresh_if_open())
	select_tab(0)


func _make_box(tex: Texture2D, mh: float, mt: float, mb: float, cm: float) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = mh
	sb.texture_margin_top = mt
	sb.texture_margin_right = mh
	sb.texture_margin_bottom = mb
	sb.content_margin_left = cm
	sb.content_margin_top = cm
	sb.content_margin_right = cm
	sb.content_margin_bottom = cm
	return sb


func open_menu(tab_index: int = -1) -> void:
	if tab_index >= 0:
		_current_tab = clampi(tab_index, 0, _pages.size() - 1)
	if not visible:
		if GameManager.is_control_locked():
			return
		visible = true
		GameManager.push_control_lock()
	select_tab(_current_tab)
	_refresh()


func close_menu() -> void:
	if not visible:
		return
	visible = false
	GameManager.pop_control_lock()


func select_tab(tab_index: int) -> void:
	_current_tab = clampi(tab_index, 0, _pages.size() - 1)
	for i in range(_pages.size()):
		var is_active: bool = (i == _current_tab)
		_pages[i].visible = is_active
		var btn: Button = _tab_buttons[i]
		btn.button_pressed = is_active
		var sb: StyleBoxTexture = _sb_tab_active if is_active else _sb_tab_inactive
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("hover_pressed", sb)
		btn.modulate = Color.WHITE if is_active else Color(0.88, 0.84, 0.80, 1.0)
	_refresh()


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if not _menu_shell.get_global_rect().has_point(mb.global_position):
				close_menu()
				get_viewport().set_input_as_handled()


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not visible or _current_tab != 0:
		return false
	if not (data is Dictionary) or not (data as Dictionary).has("from_menu_bag_index"):
		return false
	return not _menu_shell.get_global_rect().has_point(get_global_mouse_position())


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	var from_idx: int = int((data as Dictionary)["from_menu_bag_index"])
	var res: Dictionary = InventoryManager.discard_bag_slot(from_idx)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx(&"ui_click")
	else:
		AudioManager.play_sfx(&"error")
	_bag_info_label.text = String(res.get("message", ""))
	_refresh_bag_and_profile()


func _refresh_if_open() -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	_load_btn.disabled = not SaveManager.has_save()
	_save_status_label.text = "Phiên hiện tại: Ngày %d • %s (%s)" % [
		TimeManager.day,
		TimeManager.format_time(),
		TimeManager.get_weather_name(),
	]
	_refresh_bag_and_profile()
	if _current_tab == 1:
		_refresh_islands_list()


func _build_bag_grid() -> void:
	for child in _bag_grid.get_children():
		child.queue_free()
	_slot_panels.clear()
	_slot_icons.clear()
	_slot_counts.clear()

	for i in range(InventoryManager.BAG_SLOT_COUNT):
		var panel: MenuBagSlotPanel = MenuBagSlotPanel.new()
		panel.slot_index = i
		panel.on_drop_callback = _on_slot_dropped
		panel.custom_minimum_size = SLOT_SIZE
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.add_theme_stylebox_override("panel", _sb_normal)

		var box: Control = Control.new()
		box.custom_minimum_size = Vector2(22, 22)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(box)

		var icon: TextureRect = TextureRect.new()
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.position = Vector2(3, 3)
		icon.size = Vector2(16, 16)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)

		var cnt: Label = Label.new()
		cnt.position = Vector2(6, 11)
		cnt.size = Vector2(15, 11)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt.add_theme_font_size_override("font_size", 10)
		cnt.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
		cnt.add_theme_color_override("font_shadow_color", Color(1.0, 0.96, 0.86, 0.9))
		cnt.add_theme_constant_override("shadow_offset_x", 1)
		cnt.add_theme_constant_override("shadow_offset_y", 1)
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cnt)

		panel.mouse_entered.connect(_on_slot_hovered.bind(i))
		panel.mouse_exited.connect(_on_slot_exited.bind(i))

		_bag_grid.add_child(panel)
		_slot_panels.append(panel)
		_slot_icons.append(icon)
		_slot_counts.append(cnt)


func _on_slot_dropped(from_idx: int, to_idx: int) -> void:
	if InventoryManager.swap_or_merge_bag_slots(from_idx, to_idx):
		AudioManager.play_sfx(&"ui_click")
		_refresh_bag_and_profile()


func _on_slot_hovered(idx: int) -> void:
	if idx >= 0 and idx < _slot_panels.size():
		_slot_panels[idx].add_theme_stylebox_override("panel", _sb_hover)
	if idx < 0 or idx >= InventoryManager.bag_slots.size():
		return
	var slot: Dictionary = InventoryManager.bag_slots[idx]
	var item_id: StringName = StringName(slot.get("item_id", ""))
	var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
	if data != null:
		var parts: PackedStringArray = PackedStringArray()
		if data.energy_restore > 0:
			parts.append("Hồi +%d NL" % data.energy_restore)
		if data.sell_price > 0:
			parts.append("Giá bán: %d Xu" % data.sell_price)
		var extra: String = " • " + " • ".join(parts) if not parts.is_empty() else ""
		_bag_info_label.text = "%s (x%d)%s" % [data.display_name, int(slot.get("count", 0)), extra]
	else:
		_bag_info_label.text = "Ô trống • Kéo thả để sắp xếp • Kéo ra ngoài khung để vứt bỏ"


func _on_slot_exited(idx: int) -> void:
	if idx >= 0 and idx < _slot_panels.size():
		_slot_panels[idx].add_theme_stylebox_override("panel", _sb_normal)


func _refresh_bag_and_profile() -> void:
	for i in range(_slot_icons.size()):
		var slot: Dictionary = InventoryManager.bag_slots[i] if i < InventoryManager.bag_slots.size() else {}
		var item_id: StringName = StringName(slot.get("item_id", ""))
		var cnt: int = int(slot.get("count", 0))
		var data: ItemData = InventoryManager.get_item_data(item_id) if item_id != &"" else null
		if data != null and cnt > 0:
			_slot_icons[i].texture = data.icon
			_slot_counts[i].text = str(cnt) if cnt > 1 else ""
		else:
			_slot_icons[i].texture = null
			_slot_counts[i].text = ""

	var anchored_count: int = 0
	for inst_v in IslandManager.active_instances.values():
		var inst: IslandInstance = inst_v as IslandInstance
		if inst != null and inst.instance_id != IslandManager.HOME_INSTANCE_ID and not IslandManager.is_home_expansion_id(inst.instance_id):
			if inst.state == IslandInstance.IslandState.ANCHORED:
				anchored_count += 1

	_farm_title_label.text = "Nông Trại Skyanchor"
	_day_weather_label.text = "Ngày %d • %s • Thời tiết: %s" % [
		TimeManager.day,
		TimeManager.format_time(),
		TimeManager.get_weather_name(),
	]
	_coins_energy_label.text = "%d Xu   •   Năng lượng: %d/%d" % [
		InventoryManager.coins,
		GameManager.energy,
		GameManager.max_energy,
	]
	_gear_stats_label.text = "KKC Cấp %d • Đảo đã Neo: %d • Rìu Cấp %d • Cuốc chim Cấp %d" % [
		IslandManager.balloon_tier,
		anchored_count,
		InventoryManager.get_tool_tier(&"tool_axe"),
		InventoryManager.get_tool_tier(&"tool_pickaxe"),
	]


func _refresh_islands_list() -> void:
	for child in _islands_list.get_children():
		child.queue_free()

	var instances: Array[IslandInstance] = IslandManager.get_all_active_instances()
	for inst in instances:
		var name_str: String = IslandManager.get_display_name_for_instance(inst)
		var status: String = "Đảo Nhà"
		if inst.instance_id != IslandManager.HOME_INSTANCE_ID:
			match inst.state:
				IslandInstance.IslandState.ANCHORED:
					status = "Đã Neo vĩnh viễn"
				IslandInstance.IslandState.DEPARTING:
					status = "Sắp rời đi"
				_:
					status = "Tạm thời"
		var row: Label = Label.new()
		row.add_theme_font_size_override("font_size", 11)
		row.add_theme_color_override("font_color", Color(0.32, 0.20, 0.16, 1.0))
		var here_tag: String = " [Đang ở đây]" if inst.instance_id == GameManager.current_island_id else ""
		row.text = "• %s — %s%s" % [name_str, status, here_tag]
		_islands_list.add_child(row)
