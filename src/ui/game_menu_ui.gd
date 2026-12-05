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
signal title_screen_requested()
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
const ICON_BACK_ARROW: Texture2D = preload("res://assets/ui/icons/icon_back_arrow.tres")
const SLOT_SIZE: Vector2 = Vector2(28, 28)

@onready var _dimmer: ColorRect = $Dimmer
@onready var _menu_shell: VBoxContainer = $Center/MenuShell
@onready var _tab_bag_btn: Button = $Center/MenuShell/TabStrip/TabBagButton
@onready var _tab_map_btn: Button = $Center/MenuShell/TabStrip/TabMapButton
@onready var _tab_collection_btn: Button = $Center/MenuShell/TabStrip/TabCollectionButton
@onready var _tab_save_btn: Button = $Center/MenuShell/TabStrip/TabSaveButton
@onready var _tab_audio_btn: Button = $Center/MenuShell/TabStrip/TabAudioButton
@onready var _tab_controls_btn: Button = $Center/MenuShell/TabStrip/TabControlsButton
@onready var _tab_quests_btn: Button = $Center/MenuShell/TabStrip/TabQuestsButton
@onready var _close_btn: Button = $Center/MenuShell/TabStrip/CloseButton

@onready var _bag_page: VBoxContainer = $Center/MenuShell/MainPanel/Pages/BagPage
@onready var _bag_grid: GridContainer = $Center/MenuShell/MainPanel/Pages/BagPage/BagGrid
@onready var _bag_info_label: Label = $Center/MenuShell/MainPanel/Pages/BagPage/BagToolbar/BagInfoLabel
@onready var _sort_bag_btn: Button = $Center/MenuShell/MainPanel/Pages/BagPage/BagToolbar/SortBagButton
@onready var _portrait_tex: TextureRect = $Center/MenuShell/MainPanel/Pages/BagPage/ProfileRow/PortraitFrame/PortraitSprite
@onready var _farm_title_label: Label = $Center/MenuShell/MainPanel/Pages/BagPage/ProfileRow/StatsVBox/FarmTitleLabel
@onready var _day_weather_label: Label = $Center/MenuShell/MainPanel/Pages/BagPage/ProfileRow/StatsVBox/DayWeatherLabel
@onready var _coins_energy_label: Label = $Center/MenuShell/MainPanel/Pages/BagPage/ProfileRow/StatsVBox/FundsRow/CoinsEnergyLabel
@onready var _gear_stats_label: Label = $Center/MenuShell/MainPanel/Pages/BagPage/ProfileRow/StatsVBox/GearStatsLabel

@onready var _map_page: VBoxContainer = $Center/MenuShell/MainPanel/Pages/MapPage
@onready var _islands_list: VBoxContainer = $Center/MenuShell/MainPanel/Pages/MapPage/IslandsScroll/IslandsList
@onready var _open_full_map_btn: Button = $Center/MenuShell/MainPanel/Pages/MapPage/OpenFullMapButton

@onready var _collection_page: VBoxContainer = $Center/MenuShell/MainPanel/Pages/CollectionPage
@onready var _cat_crops_btn: Button = $Center/MenuShell/MainPanel/Pages/CollectionPage/CollectionTopBar/CatCropsBtn
@onready var _cat_food_btn: Button = $Center/MenuShell/MainPanel/Pages/CollectionPage/CollectionTopBar/CatFoodBtn
@onready var _cat_materials_btn: Button = $Center/MenuShell/MainPanel/Pages/CollectionPage/CollectionTopBar/CatMaterialsBtn
@onready var _cat_islands_btn: Button = $Center/MenuShell/MainPanel/Pages/CollectionPage/CollectionTopBar/CatIslandsBtn
@onready var _cat_recipes_btn: Button = $Center/MenuShell/MainPanel/Pages/CollectionPage/CollectionTopBar/CatRecipesBtn
@onready var _collection_progress_label: Label = $Center/MenuShell/MainPanel/Pages/CollectionPage/CollectionTopBar/CollectionProgressLabel
@onready var _collection_grid: GridContainer = $Center/MenuShell/MainPanel/Pages/CollectionPage/CollectionScroll/CollectionContent/CollectionGrid
@onready var _collection_island_list: VBoxContainer = $Center/MenuShell/MainPanel/Pages/CollectionPage/CollectionScroll/CollectionContent/CollectionIslandList
@onready var _collection_info_label: Label = $Center/MenuShell/MainPanel/Pages/CollectionPage/CollectionInfoLabel

@onready var _save_page: VBoxContainer = $Center/MenuShell/MainPanel/Pages/SavePage
@onready var _save_status_label: Label = $Center/MenuShell/MainPanel/Pages/SavePage/SaveStatusLabel
@onready var _save_btn: Button = $Center/MenuShell/MainPanel/Pages/SavePage/SaveActionsScroll/SaveActionsGrid/SaveButton
@onready var _load_btn: Button = $Center/MenuShell/MainPanel/Pages/SavePage/SaveActionsScroll/SaveActionsGrid/LoadButton
@onready var _new_game_btn: Button = $Center/MenuShell/MainPanel/Pages/SavePage/SaveActionsScroll/SaveActionsGrid/NewGameButton
@onready var _guide_btn: Button = $Center/MenuShell/MainPanel/Pages/SavePage/SaveActionsScroll/SaveActionsGrid/GuideButton
@onready var _title_screen_btn: Button = $Center/MenuShell/MainPanel/Pages/SavePage/SaveActionsScroll/SaveActionsGrid/TitleScreenButton

@onready var _audio_page: VBoxContainer = $Center/MenuShell/MainPanel/Pages/AudioPage
@onready var _music_slider: HSlider = $Center/MenuShell/MainPanel/Pages/AudioPage/AudioScroll/AudioContent/MusicRow/MusicSlider
@onready var _sfx_slider: HSlider = $Center/MenuShell/MainPanel/Pages/AudioPage/AudioScroll/AudioContent/SfxRow/SfxSlider
@onready var _weather_slider: HSlider = $Center/MenuShell/MainPanel/Pages/AudioPage/AudioScroll/AudioContent/WeatherRow/WeatherSlider
@onready var _reduce_shake_check: CheckButton = $Center/MenuShell/MainPanel/Pages/AudioPage/AudioScroll/AudioContent/ReduceShakeCheck

@onready var _controls_page: VBoxContainer = $Center/MenuShell/MainPanel/Pages/ControlsPage
@onready var _keybind_grid: GridContainer = $Center/MenuShell/MainPanel/Pages/ControlsPage/ControlsScroll/ControlsContent/KeybindGrid
@onready var _reset_keys_btn: Button = $Center/MenuShell/MainPanel/Pages/ControlsPage/ControlsScroll/ControlsContent/ResetKeysButton

@onready var _quests_page: VBoxContainer = $Center/MenuShell/MainPanel/Pages/QuestsPage
@onready var _tier_daily_btn: Button = $Center/MenuShell/MainPanel/Pages/QuestsPage/QuestsTopBar/TierDailyBtn
@onready var _tier_story_btn: Button = $Center/MenuShell/MainPanel/Pages/QuestsPage/QuestsTopBar/TierStoryBtn
@onready var _tier_perm_btn: Button = $Center/MenuShell/MainPanel/Pages/QuestsPage/QuestsTopBar/TierPermBtn
@onready var _quests_summary_label: Label = $Center/MenuShell/MainPanel/Pages/QuestsPage/QuestsTopBar/QuestsSummaryLabel
@onready var _quests_list: VBoxContainer = $Center/MenuShell/MainPanel/Pages/QuestsPage/QuestsScroll/QuestsList
@onready var _quests_status_label: Label = $Center/MenuShell/MainPanel/Pages/QuestsPage/QuestsStatusLabel

var _current_tab: int = 0
var _current_collection_cat: int = 0
var _current_quest_tier: int = 0
var _quest_tier_buttons: Array[Button] = []
var _capturing_action: StringName = &""
var _keybind_buttons: Dictionary = {}
var _tab_buttons: Array[Button] = []
var _collection_cat_buttons: Array[Button] = []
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

	_tab_buttons = [_tab_bag_btn, _tab_map_btn, _tab_collection_btn, _tab_save_btn, _tab_audio_btn, _tab_controls_btn, _tab_quests_btn]
	_pages = [_bag_page, _map_page, _collection_page, _save_page, _audio_page, _controls_page, _quests_page]
	_collection_cat_buttons = [_cat_crops_btn, _cat_food_btn, _cat_materials_btn, _cat_islands_btn, _cat_recipes_btn]
	# P16: Add Sky Creatures category button dynamically into CollectionTopBar
	var col_top_bar: HBoxContainer = _cat_recipes_btn.get_parent() as HBoxContainer
	if col_top_bar != null:
		var cat_creatures_btn: Button = Button.new()
		cat_creatures_btn.name = "CatCreaturesBtn"
		cat_creatures_btn.text = "Sinh vật"
		cat_creatures_btn.toggle_mode = true
		cat_creatures_btn.add_theme_font_size_override("font_size", 9)
		col_top_bar.add_child(cat_creatures_btn)
		col_top_bar.move_child(cat_creatures_btn, _cat_recipes_btn.get_index() + 1)
		_collection_cat_buttons.append(cat_creatures_btn)
	_quest_tier_buttons = [_tier_daily_btn, _tier_story_btn, _tier_perm_btn]

	for q_idx in range(_quest_tier_buttons.size()):
		_quest_tier_buttons[q_idx].pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			_select_quest_tier(q_idx)
		)

	for idx in range(_tab_buttons.size()):
		_tab_buttons[idx].pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			select_tab(idx)
		)

	for c_idx in range(_collection_cat_buttons.size()):
		_collection_cat_buttons[c_idx].pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			_select_collection_category(c_idx)
		)

	_save_btn.icon = ICON_MENU_SAVE
	_load_btn.icon = ICON_MENU_LOAD
	_new_game_btn.icon = ICON_MENU_RESTART
	_guide_btn.icon = ICON_MENU_LETTER
	_title_screen_btn.icon = ICON_BACK_ARROW
	for action_btn in [_save_btn, _load_btn, _new_game_btn, _guide_btn, _title_screen_btn]:
		action_btn.add_theme_constant_override("h_separation", 8)

	_close_btn.pressed.connect(close_menu)
	_sort_bag_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_click")
		if InventoryManager.sort_bag():
			_bag_info_label.text = "Đã gộp & sắp xếp gọn Túi đồ!"
		else:
			_bag_info_label.text = "Túi đồ đã gọn gàng sẵn rồi."
		_refresh_bag_and_profile()
	)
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
	_title_screen_btn.pressed.connect(func() -> void: title_screen_requested.emit())
	_open_full_map_btn.pressed.connect(func() -> void:
		close_menu()
		open_world_map_requested.emit()
	)

	# Audio tab sliders, toggle & keybindings
	_music_slider.value = AudioManager.music_volume
	_sfx_slider.value = AudioManager.sfx_volume
	_weather_slider.value = AudioManager.weather_volume
	_reduce_shake_check.button_pressed = not AudioManager.reduce_screen_shake
	_music_slider.value_changed.connect(func(v: float) -> void: AudioManager.set_music_volume(v))
	_sfx_slider.value_changed.connect(func(v: float) -> void: AudioManager.set_sfx_volume(v))
	_weather_slider.value_changed.connect(func(v: float) -> void: AudioManager.set_weather_volume(v))
	_reduce_shake_check.toggled.connect(func(on: bool) -> void: AudioManager.set_reduce_screen_shake(not on))

	# P13.1: Touch Controls mode toggle (Auto / Always On / Off) for Mobile & PC testing
	var audio_content: VBoxContainer = _reduce_shake_check.get_parent() as VBoxContainer
	if audio_content != null:
		var touch_btn: Button = Button.new()
		touch_btn.name = "TouchControlsModeBtn"
		touch_btn.focus_mode = Control.FOCUS_NONE
		touch_btn.add_theme_font_size_override("font_size", 9)
		var _update_touch_lbl: Callable = func() -> void:
			var modes: Array[String] = ["Tự động", "Luôn bật (Test PC)", "Tắt"]
			touch_btn.text = "Điều khiển cảm ứng (Mobile): %s" % modes[clampi(AudioManager.touch_controls_mode, 0, 2)]
		_update_touch_lbl.call()
		touch_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			AudioManager.set_touch_controls_mode((AudioManager.touch_controls_mode + 1) % 3)
			_update_touch_lbl.call()
		)
		audio_content.add_child(touch_btn)

		var edit_layout_btn: Button = Button.new()
		edit_layout_btn.name = "TouchEditLayoutBtn"
		edit_layout_btn.focus_mode = Control.FOCUS_NONE
		edit_layout_btn.add_theme_font_size_override("font_size", 9)
		edit_layout_btn.text = "Tùy chỉnh vị trí nút Dùng / Tương tác"
		edit_layout_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			close_menu()
			TouchControlsOverlay.begin_layout_edit()
		)
		audio_content.add_child(edit_layout_btn)

	_reset_keys_btn.pressed.connect(_on_reset_keys_pressed)
	_build_keybind_grid()

	_build_bag_grid()
	InventoryManager.inventory_changed.connect(_refresh_if_open)
	InventoryManager.collection_updated.connect(_refresh_if_open)
	InventoryManager.coins_changed.connect(func(_c: int) -> void: _refresh_if_open())
	GameManager.energy_changed.connect(func(_cur: int, _m: int) -> void: _refresh_if_open())
	if QuestManager != null and not QuestManager.quests_changed.is_connected(_refresh_if_open):
		QuestManager.quests_changed.connect(_refresh_if_open)
	_select_collection_category(0)
	_select_quest_tier(0)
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


func open_menu(tab_index: int = -1, allow_when_locked: bool = false) -> void:
	if tab_index >= 0:
		_current_tab = clampi(tab_index, 0, _pages.size() - 1)
	if not visible:
		if not allow_when_locked and GameManager.is_control_locked():
			return
		visible = true
		GameManager.push_control_lock()
	_capturing_action = &""
	select_tab(_current_tab)
	_refresh()


func close_menu() -> void:
	if not visible:
		return
	_capturing_action = &""
	visible = false
	GameManager.pop_control_lock()


func _input(event: InputEvent) -> void:
	if not visible or _capturing_action == &"":
		return
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if not key_ev.pressed or key_ev.echo:
			return
		var code: int = int(key_ev.physical_keycode) if key_ev.physical_keycode != KEY_NONE else int(key_ev.keycode)
		if code == KEY_ESCAPE:
			_capturing_action = &""
			_refresh_keybind_labels()
			get_viewport().set_input_as_handled()
			return
		if AudioManager.rebind_action_key(_capturing_action, code):
			AudioManager.play_sfx(&"ui_click")
			_capturing_action = &""
			_refresh_keybind_labels()
		get_viewport().set_input_as_handled()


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
	_save_status_label.text = "%s • %s • Ngày %d • %s" % [
		SaveManager.get_slot_display_name(SaveManager.active_slot),
		GameManager.farm_name,
		TimeManager.day,
		TimeManager.format_time(),
	]
	_refresh_bag_and_profile()
	if _current_tab == 1:
		_refresh_islands_list()
	elif _current_tab == 2:
		_refresh_collection_page()
	elif _current_tab == 5:
		_refresh_keybind_labels()
	elif _current_tab == 6:
		_refresh_quests_page()


func _select_quest_tier(tier_idx: int) -> void:
	_current_quest_tier = clampi(tier_idx, 0, _quest_tier_buttons.size() - 1)
	for i in range(_quest_tier_buttons.size()):
		var active: bool = (i == _current_quest_tier)
		_quest_tier_buttons[i].button_pressed = active
		var sb: StyleBoxTexture = _sb_tab_active if active else _sb_tab_inactive
		_quest_tier_buttons[i].add_theme_stylebox_override("normal", sb)
		_quest_tier_buttons[i].add_theme_stylebox_override("hover", sb)
		_quest_tier_buttons[i].add_theme_stylebox_override("pressed", sb)
		_quest_tier_buttons[i].add_theme_stylebox_override("hover_pressed", sb)
	_refresh_quests_page()


func _refresh_quests_page() -> void:
	if _quests_list == null or QuestManager == null:
		return
	for child in _quests_list.get_children():
		child.queue_free()

	var tier_enum: int = _current_quest_tier
	var quests: Array[Dictionary] = QuestManager.get_quests_for_tier(tier_enum as QuestManager.QuestTier)
	var ready_cnt: int = QuestManager.count_claimable_quests()
	_quests_summary_label.text = "Sẵn sàng: %d" % ready_cnt if ready_cnt > 0 else "Ngày %d" % TimeManager.day

	for q in quests:
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _sb_normal)
		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		card.add_child(hbox)

		var info_col: VBoxContainer = VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 1)
		hbox.add_child(info_col)

		var title_lbl: Label = Label.new()
		title_lbl.add_theme_font_size_override("font_size", 10)
		title_lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
		title_lbl.text = String(q["title"])
		info_col.add_child(title_lbl)

		var cond_parts: Array[String] = []
		for cv in (q["conditions_view"] as Array):
			var cd: Dictionary = cv as Dictionary
			var mark: String = "✓ " if bool(cd["done"]) else ""
			cond_parts.append("%s%s: %d/%d" % [mark, String(cd["label"]), int(cd["cur"]), int(cd["target"])])
		var cond_lbl: Label = Label.new()
		cond_lbl.add_theme_font_size_override("font_size", 8)
		cond_lbl.add_theme_color_override("font_color", Color(0.20, 0.48, 0.24, 1.0) if bool(q["completed"]) else Color(0.45, 0.30, 0.22, 1.0))
		cond_lbl.text = " • ".join(cond_parts)
		cond_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_col.add_child(cond_lbl)

		var rew_parts: Array[String] = []
		if int(q["reward_coins"]) > 0:
			rew_parts.append("+%d Xu" % int(q["reward_coins"]))
		var r_items: Dictionary = q["reward_items"] as Dictionary
		for iid_v in r_items.keys():
			var d: ItemData = InventoryManager.get_item_data(StringName(iid_v))
			var nm: String = d.display_name if d != null else String(iid_v)
			rew_parts.append("+%d %s" % [int(r_items[iid_v]), nm])
		var rew_lbl: Label = Label.new()
		rew_lbl.add_theme_font_size_override("font_size", 8)
		rew_lbl.add_theme_color_override("font_color", Color(0.58, 0.36, 0.10, 1.0))
		rew_lbl.text = "Thưởng: " + ", ".join(rew_parts)
		info_col.add_child(rew_lbl)

		var actions_col: VBoxContainer = VBoxContainer.new()
		actions_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		actions_col.add_theme_constant_override("separation", 2)
		hbox.add_child(actions_col)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(64, 18)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 8)
		var qid: StringName = q["id"] as StringName
		if bool(q["claimed"]):
			btn.text = "Đã nhận ✓"
			btn.disabled = true
		elif bool(q["completed"]):
			btn.text = "Nhận thưởng"
			btn.disabled = false
			btn.pressed.connect(func() -> void:
				var res: Dictionary = QuestManager.claim_quest(qid)
				_quests_status_label.text = String(res.get("message", ""))
				if bool(res.get("ok", false)):
					AudioManager.play_sfx(&"coin")
				else:
					AudioManager.play_sfx(&"error")
				_refresh_quests_page()
			)
		else:
			btn.text = "Đang làm"
			btn.disabled = true
		actions_col.add_child(btn)

		if not bool(q["claimed"]):
			var is_pinned: bool = (QuestManager.pinned_quest_id == qid)
			var pin_btn: Button = Button.new()
			pin_btn.custom_minimum_size = Vector2(64, 16)
			pin_btn.focus_mode = Control.FOCUS_NONE
			pin_btn.add_theme_font_size_override("font_size", 8)
			pin_btn.text = "★ Bỏ ghim" if is_pinned else "☆ Ghim HUD"
			pin_btn.pressed.connect(func() -> void:
				AudioManager.play_sfx(&"ui_click")
				QuestManager.pin_quest(qid)
				if QuestManager.pinned_quest_id == qid:
					_quests_status_label.text = "Đã ghim '%s' lên màn hình chính!" % String(q["title"])
				else:
					_quests_status_label.text = "Đã bỏ ghim nhiệm vụ."
				_refresh_quests_page()
			)
			actions_col.add_child(pin_btn)
		_quests_list.add_child(card)


func _build_keybind_grid() -> void:
	for child in _keybind_grid.get_children():
		child.queue_free()
	_keybind_buttons.clear()

	for entry in AudioManager.REBINDABLE_ACTIONS:
		var act: StringName = StringName(entry["action"])
		var row: HBoxContainer = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 4)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.add_theme_color_override("font_color", Color(0.32, 0.20, 0.16, 1.0))
		lbl.text = String(entry["label"])
		row.add_child(lbl)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(54, 18)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 9)
		btn.text = AudioManager.get_action_key_label(act)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			_capturing_action = act
			_refresh_keybind_labels()
		)
		row.add_child(btn)

		_keybind_grid.add_child(row)
		_keybind_buttons[act] = btn


func _refresh_keybind_labels() -> void:
	for entry in AudioManager.REBINDABLE_ACTIONS:
		var act: StringName = StringName(entry["action"])
		var btn: Button = _keybind_buttons.get(act, null) as Button
		if btn == null:
			continue
		if _capturing_action == act:
			btn.text = "..."
		else:
			btn.text = AudioManager.get_action_key_label(act)


func _on_reset_keys_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	_capturing_action = &""
	AudioManager.reset_default_keybindings()
	_refresh_keybind_labels()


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

	_farm_title_label.text = GameManager.farm_name
	_day_weather_label.text = "Mùa %s (N%d/7) • Ngày %d • %s • %s" % [
		TimeManager.get_season_name(),
		TimeManager.get_day_in_season(),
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


func _select_collection_category(cat_idx: int) -> void:
	_current_collection_cat = clampi(cat_idx, 0, _collection_cat_buttons.size() - 1)
	for i in range(_collection_cat_buttons.size()):
		var is_active: bool = (i == _current_collection_cat)
		var btn: Button = _collection_cat_buttons[i]
		btn.button_pressed = is_active
		var sb: StyleBoxTexture = _sb_tab_active if is_active else _sb_tab_inactive
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("hover_pressed", sb)
		btn.modulate = Color.WHITE if is_active else Color(0.90, 0.86, 0.82, 1.0)
	_refresh_collection_page()


func _refresh_collection_page() -> void:
	for child in _collection_grid.get_children():
		child.queue_free()
	for child in _collection_island_list.get_children():
		child.queue_free()

	_collection_info_label.text = "Rê chuột vào ô để xem thông tin chi tiết"

	if _current_collection_cat == 3:
		_collection_grid.visible = false
		_collection_island_list.visible = true
		_refresh_collection_islands()
		return
	if _current_collection_cat == 5:
		_collection_grid.visible = false
		_collection_island_list.visible = true
		_refresh_collection_creatures()
		return

	_collection_grid.visible = true
	_collection_island_list.visible = false

	var discovered_cnt: int = 0
	var total_cnt: int = 0

	if _current_collection_cat == 4:
		# Recipes collection: Workbench craftables only (excludes upgrades, cooked dishes & smelted bars)
		var recipes: Array[RecipeData] = InventoryManager.get_all_registered_recipes()
		for r in recipes:
			if r.effect_type != RecipeData.RecipeEffect.ITEM:
				continue
			if r.station != RecipeData.StationType.WORKBENCH:
				continue
			total_cnt += 1
			var times: int = int(InventoryManager.crafted_recipes.get(r.recipe_id, 0))
			var unlocked: bool = times > 0
			if unlocked:
				discovered_cnt += 1
			var tex: Texture2D = r.icon
			if tex == null and r.output_item_id != &"":
				var od: ItemData = InventoryManager.get_item_data(r.output_item_id)
				tex = od.icon if od != null else null
			var info: String = (
				"%s (%s) • Đã chế tạo: %d lần" % [r.display_name, r.get_station_label(), times]
				if unlocked
				else "??? (%s) • Chưa từng chế tạo" % r.get_station_label()
			)
			_add_collection_slot(tex, unlocked, times, info)
	else:
		# Items collection (mutually exclusive):
		# 0 = Nông sản (Crops, raw livestock produce & Sky Fish)
		# 1 = Món ăn (Cooked dishes & Artisan food products)
		# 2 = Khoáng sản (Ores, Bars, Rare crystals & Stone)
		var items: Array[ItemData] = InventoryManager.get_all_registered_items()
		for d in items:
			var is_raw_livestock: bool = (d.item_id == &"animal_egg" or d.item_id == &"animal_milk")
			var match_cat: bool = false
			if _current_collection_cat == 0:
				match_cat = (
					d.category == ItemData.ItemCategory.CROP
					or d.category == ItemData.ItemCategory.FISH
					or is_raw_livestock
				)
			elif _current_collection_cat == 1:
				match_cat = (d.category == ItemData.ItemCategory.FOOD and not is_raw_livestock)
			else:
				match_cat = (
					d.category == ItemData.ItemCategory.ORE
					or d.category == ItemData.ItemCategory.BAR
					or d.category == ItemData.ItemCategory.RARE
					or d.item_id == &"material_stone"
				)
			if not match_cat:
				continue
			total_cnt += 1
			var qty: int = int(InventoryManager.discovered_items.get(d.item_id, 0))
			var unlocked: bool = qty > 0
			if unlocked:
				discovered_cnt += 1
			var info: String = "??? • Chưa khám phá"
			if unlocked:
				var parts: PackedStringArray = PackedStringArray()
				parts.append("%s" % d.display_name)
				parts.append("Đã thu: %d" % qty)
				if d.sell_price > 0:
					parts.append("Bán: %d Xu" % d.sell_price)
				if d.energy_restore > 0:
					parts.append("Hồi +%d NL" % d.energy_restore)
				info = " • ".join(parts)
			_add_collection_slot(d.icon, unlocked, qty, info)

	var pct: int = int(round(float(discovered_cnt) * 100.0 / float(maxi(1, total_cnt))))
	_collection_progress_label.text = "%d/%d (%d%%)" % [discovered_cnt, total_cnt, pct]


func _add_collection_slot(tex: Texture2D, unlocked: bool, count_val: int, hover_info: String) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = SLOT_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _sb_normal)

	var box: Control = Control.new()
	box.custom_minimum_size = Vector2(22, 22)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	var icon: TextureRect = TextureRect.new()
	icon.texture = tex
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(3, 3)
	icon.size = Vector2(16, 16)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.modulate = Color.WHITE if unlocked else Color(0.16, 0.12, 0.10, 0.72)
	box.add_child(icon)

	if unlocked and count_val > 0:
		var cnt: Label = Label.new()
		cnt.text = str(mini(count_val, 999))
		cnt.position = Vector2(2, 12)
		cnt.size = Vector2(19, 10)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt.add_theme_font_size_override("font_size", 8)
		cnt.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0))
		cnt.add_theme_color_override("font_shadow_color", Color(1.0, 0.96, 0.86, 0.9))
		cnt.add_theme_constant_override("shadow_offset_x", 1)
		cnt.add_theme_constant_override("shadow_offset_y", 1)
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cnt)

	panel.mouse_entered.connect(func() -> void:
		panel.add_theme_stylebox_override("panel", _sb_hover)
		_collection_info_label.text = hover_info
	)
	panel.mouse_exited.connect(func() -> void:
		panel.add_theme_stylebox_override("panel", _sb_normal)
	)
	_collection_grid.add_child(panel)


func _refresh_collection_islands() -> void:
	var all_islands: Array[IslandData] = IslandManager.get_all_visiting_island_data()
	var discovered_cnt: int = 0
	for d in all_islands:
		var unlocked: bool = IslandManager.discovered_island_ids.has(d.island_id)
		if unlocked:
			discovered_cnt += 1
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _sb_normal)
		card.mouse_filter = Control.MOUSE_FILTER_STOP

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)

		var badge: ColorRect = ColorRect.new()
		badge.custom_minimum_size = Vector2(8, 14)
		badge.color = d.badge_color if unlocked else Color(0.35, 0.30, 0.28, 0.65)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(badge)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0) if unlocked else Color(0.50, 0.40, 0.34, 0.85))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if unlocked:
			var res_str: String = ", ".join(d.preview_resources)
			lbl.text = "%s (KKC Cấp %d) — %s" % [d.display_name, d.required_balloon_tier, res_str]
		else:
			lbl.text = "??? — Chưa khám phá (Yêu cầu KKC Cấp %d)" % d.required_balloon_tier
		row.add_child(lbl)

		var hover_text: String = d.description if unlocked else "Hãy bay sang Đảo Bí Ẩn trên Bản đồ (M) để khám phá hòn đảo này!"
		card.mouse_entered.connect(func() -> void:
			card.add_theme_stylebox_override("panel", _sb_hover)
			_collection_info_label.text = hover_text
		)
		card.mouse_exited.connect(func() -> void:
			card.add_theme_stylebox_override("panel", _sb_normal)
		)
		_collection_island_list.add_child(card)

	var pct: int = int(round(float(discovered_cnt) * 100.0 / float(maxi(1, all_islands.size()))))
	_collection_progress_label.text = "%d/%d (%d%%)" % [discovered_cnt, all_islands.size(), pct]


func _refresh_collection_creatures() -> void:
	var all_species: Array[String] = IslandManager.get_all_sky_creature_species()
	var discovered_cnt: int = 0
	for sp in all_species:
		var spec: Dictionary = IslandManager.get_sky_creature_spec(sp)
		var recruited: bool = IslandManager.has_sky_creature_species(sp)
		var unlocked: bool = recruited or IslandManager.discovered_sky_creatures.has(sp)
		if unlocked:
			discovered_cnt += 1
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _sb_normal)
		card.mouse_filter = Control.MOUSE_FILTER_STOP

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)

		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(20, 20)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tex: Texture2D = load(String(spec.get("sprite", ""))) as Texture2D
		if tex != null:
			var atlas: AtlasTexture = AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(0, 0, 32, 32)
			icon_rect.texture = atlas
		icon_rect.modulate = Color.WHITE if unlocked else Color(0.18, 0.14, 0.16, 0.65)
		row.add_child(icon_rect)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", Color(0.28, 0.17, 0.14, 1.0) if unlocked else Color(0.50, 0.40, 0.34, 0.85))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if unlocked:
			var status_txt: String = "Đang sống tại Đảo Nhà" if recruited else "Đã gặp (dùng Chuông Gió Mây để dụ)"
			lbl.text = "%s (%s) — %s" % [String(spec.get("name", sp)), status_txt, String(spec.get("habitat", ""))]
		else:
			lbl.text = "??? — Chưa gặp (Khám phá đảo KKC Cấp 2+ / Đảo Neo với Chuông Gió Mây)"
		row.add_child(lbl)

		var hover_text: String = String(spec.get("ability", "")) if unlocked else "Chế tạo Chuông Gió Mây tại Bàn chế tạo và khám phá các đảo tầng cao để gặp loài sinh vật mây này!"
		card.mouse_entered.connect(func() -> void:
			card.add_theme_stylebox_override("panel", _sb_hover)
			_collection_info_label.text = hover_text
		)
		card.mouse_exited.connect(func() -> void:
			card.add_theme_stylebox_override("panel", _sb_normal)
		)
		_collection_island_list.add_child(card)

	var pct: int = int(round(float(discovered_cnt) * 100.0 / float(maxi(1, all_species.size()))))
	_collection_progress_label.text = "%d/%d (%d%%)" % [discovered_cnt, all_species.size(), pct]
