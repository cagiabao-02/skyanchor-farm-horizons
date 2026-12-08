class_name Main
extends Node
## Root game scene matching ARCHITECTURE.md Scene Tree.
## Orchestrates HomeIsland & Hybrid VisitingIsland loading, automated Balloon travel,
## safe 01:00 return, sleep transitions, and UI overlays.

const HOME_ISLAND_SCENE: PackedScene = preload("res://scenes/islands/home_island.tscn")
const HOME_EXPANSION_SCENE: PackedScene = preload("res://scenes/islands/home_expansion_island.tscn")
const COTTAGE_INTERIOR_SCENE: PackedScene = preload("res://scenes/islands/cottage_interior.tscn")
const CLOUD_CAVERN_SCENE: PackedScene = preload("res://scenes/islands/cloud_cavern.tscn")
const FALLBACK_VISITING_SCENE: PackedScene = preload("res://scenes/islands/forest_01.tscn")
const COIN_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_coin.png")
const WEATHER_ICON_SUNNY: Texture2D = preload("res://assets/ui/icons/icon_weather_sunny.png")
const WEATHER_ICON_RAIN: Texture2D = preload("res://assets/ui/icons/icon_weather_rain.png")
const WEATHER_ICON_WINDY: Texture2D = preload("res://assets/ui/icons/icon_weather_windy.png")
const WEATHER_ICON_SNOW: Texture2D = preload("res://assets/ui/icons/icon_weather_snow.png")
const TOAST_DURATION_SEC: float = 3.0

@onready var _island_container: Node2D = $WorldRoot/IslandContainer
@onready var _daylight_modulate: CanvasModulate = $WorldRoot/DaylightModulate
@onready var _weather_overlay: WeatherOverlay = $WorldRoot/WeatherOverlay
@onready var _hud: Control = $UI/HUD
@onready var _menu_btn: Button = $UI/HUD/TopLeftBar/MenuButton
@onready var _weather_icon: TextureRect = $UI/HUD/TopLeftBar/StatusPanel/StatusRow/WeatherIcon
@onready var _clock_label: Label = $UI/HUD/TopLeftBar/StatusPanel/StatusRow/ClockLabel
@onready var _coins_label: Label = $UI/HUD/TopLeftBar/StatusPanel/StatusRow/CoinRow/CoinsLabel
@onready var _energy_bar: ProgressBar = $UI/HUD/TopLeftBar/EnergyPanel/EnergyRow/EnergyBar
@onready var _energy_label: Label = $UI/HUD/TopLeftBar/EnergyPanel/EnergyRow/EnergyLabel
@onready var _hp_panel: PanelContainer = $UI/HUD/HpPanel
@onready var _hp_bar: ProgressBar = $UI/HUD/HpPanel/HpCol/HpBar
@onready var _hp_label: Label = $UI/HUD/HpPanel/HpCol/HpLabel
@onready var _pinned_quest_panel: PanelContainer = $UI/HUD/PinnedQuestPanel
@onready var _pinned_quest_title: Label = $UI/HUD/PinnedQuestPanel/PinnedQuestVBox/PinnedQuestTitle
@onready var _pinned_quest_progress: Label = $UI/HUD/PinnedQuestPanel/PinnedQuestVBox/PinnedQuestProgress
@onready var _prompt_label: Label = $UI/HUD/PromptLabel
@onready var _toast_row: HBoxContainer = $UI/HUD/ToastRow
@onready var _toast_icons: HBoxContainer = $UI/HUD/ToastRow/ToastIcons
@onready var _toast_label: Label = $UI/HUD/ToastRow/ToastLabel
@onready var _title_screen: TitleScreen = $UI/TitleScreen
@onready var _game_menu_ui: GameMenuUI = $UI/GameMenuUI
@onready var _world_map_ui: WorldMapUI = $UI/WorldMapUI
@onready var _storage_ui: StorageUI = $UI/StorageUI
@onready var _shop_ui: ShopUI = $UI/ShopUI
@onready var _crafting_ui: CraftingUI = $UI/CraftingUI
@onready var _merchant_ui: MerchantUI = $UI/MerchantUI
@onready var _fishing_ui: FishingUI = $UI/FishingUI
@onready var _bridge_confirm_overlay: ColorRect = $UI/BridgeConfirmOverlay
@onready var _bridge_confirm_label: Label = $UI/BridgeConfirmOverlay/BridgeConfirmCenter/BridgeConfirmPanel/BridgeConfirmVBox/BridgeConfirmLabel
@onready var _bridge_cost_box: VBoxContainer = $UI/BridgeConfirmOverlay/BridgeConfirmCenter/BridgeConfirmPanel/BridgeConfirmVBox/BridgeCostBox
@onready var _bridge_confirm_ok_btn: Button = $UI/BridgeConfirmOverlay/BridgeConfirmCenter/BridgeConfirmPanel/BridgeConfirmVBox/BridgeButtonsRow/ConfirmBridgeButton
@onready var _bridge_confirm_cancel_btn: Button = $UI/BridgeConfirmOverlay/BridgeConfirmCenter/BridgeConfirmPanel/BridgeConfirmVBox/BridgeButtonsRow/CancelBridgeButton
@onready var _welcome_overlay: ColorRect = $UI/WelcomeOverlay
@onready var _welcome_back_btn: Button = $UI/WelcomeOverlay/WelcomeCenter/WelcomePanel/WelcomeVBox/WelcomeTopRow/WelcomeBackButton
@onready var _welcome_top_spacer: Control = $UI/WelcomeOverlay/WelcomeCenter/WelcomePanel/WelcomeVBox/WelcomeTopRow/WelcomeTopSpacer
@onready var _welcome_start_btn: Button = $UI/WelcomeOverlay/WelcomeCenter/WelcomePanel/WelcomeVBox/WelcomeStartButton
@onready var _flight_overlay: ColorRect = $UI/BalloonFlightOverlay
@onready var _flight_cloud_1: ColorRect = $UI/BalloonFlightOverlay/FlightCloud1
@onready var _flight_cloud_2: ColorRect = $UI/BalloonFlightOverlay/FlightCloud2
@onready var _flight_cloud_3: ColorRect = $UI/BalloonFlightOverlay/FlightCloud3
@onready var _flight_balloon: TextureRect = $UI/BalloonFlightOverlay/FlightBalloon
@onready var _flight_label: Label = $UI/BalloonFlightOverlay/FlightLabel
signal _pass_out_confirmed()

@onready var _fade_overlay: ColorRect = $UI/FadeOverlay
@onready var _pass_out_overlay: ColorRect = $UI/PassOutOverlay
@onready var _pass_out_penalty_label: Label = $UI/PassOutOverlay/PassOutCenter/PassOutPanel/PassOutVBox/PassOutPenaltyRow/PassOutPenaltyLabel
@onready var _pass_out_confirm_btn: Button = $UI/PassOutOverlay/PassOutCenter/PassOutPanel/PassOutVBox/PassOutConfirmButton
@onready var _pause_confirm_overlay: ColorRect = $UI/PauseConfirmOverlay
@onready var _pause_confirm_panel: PanelContainer = $UI/PauseConfirmOverlay/PauseConfirmCenter/PauseConfirmPanel
@onready var _pause_confirm_title: Label = $UI/PauseConfirmOverlay/PauseConfirmCenter/PauseConfirmPanel/PauseConfirmVBox/PauseConfirmTitle
@onready var _pause_confirm_body: Label = $UI/PauseConfirmOverlay/PauseConfirmCenter/PauseConfirmPanel/PauseConfirmVBox/PauseConfirmBody
@onready var _pause_confirm_ok_btn: Button = $UI/PauseConfirmOverlay/PauseConfirmCenter/PauseConfirmPanel/PauseConfirmVBox/PauseConfirmButtons/PauseConfirmOkButton
@onready var _pause_confirm_cancel_btn: Button = $UI/PauseConfirmOverlay/PauseConfirmCenter/PauseConfirmPanel/PauseConfirmVBox/PauseConfirmButtons/PauseConfirmCancelButton
@onready var _bridge_confirm_panel: PanelContainer = $UI/BridgeConfirmOverlay/BridgeConfirmCenter/BridgeConfirmPanel
@onready var _welcome_panel: PanelContainer = $UI/WelcomeOverlay/WelcomeCenter/WelcomePanel

var _current_island_node: Node2D = null
var _skyheart_ui: SkyheartUI = null
var _skyheart_transition: SkyheartTransitionOverlay = null
var _wardrobe_ui: WardrobeUI = null
var _cavern_elevator_ui: CavernElevatorUI = null
var _visitor_ui: VisitorUI = null
var _scout_fleet_ui: ScoutFleetUI = null
var _satellite_graft_ui: SatelliteGraftUI = null
var _night_market_ui: NightMarketUI = null
var _sky_lantern_overlay: SkyLanternOverlay = null
var _startup_splash: StartupSplashOverlay = null
var _new_game_intro: NewGameIntroOverlay = null
var _synergy_hud_panel: PanelContainer = null
var _synergy_hud_row: HBoxContainer = null
const BACK_ARROW_ICON: Texture2D = preload("res://assets/ui/icons/icon_back_arrow.tres")

var _toast_timer: float = 0.0
var _welcome_from_menu: bool = false
var _is_on_title_screen: bool = false
var _is_sleeping: bool = false
var _is_traveling: bool = false
var _pending_bridge_key: StringName = &""
var _pending_bridge_travel_id: String = ""
var _pending_bridge_travel_name: String = ""
var _pending_helper_action: String = "" # "hire" or "dismiss"
var _pending_cavern_exit: bool = false
var _pending_pause_action: StringName = &""


func _ready() -> void:
	_prompt_label.text = ""
	_clear_toast()
	_fade_overlay.color = Color(0.05, 0.06, 0.12, 0.0)
	_flight_overlay.visible = false
	_flight_overlay.modulate.a = 0.0

	TimeManager.defer_day_limit_sleep = true
	TimeManager.time_changed.connect(_on_time_changed)
	TimeManager.hour_changed.connect(_on_hour_changed)
	TimeManager.day_limit_reached.connect(_on_day_limit_reached)
	TimeManager.weather_changed.connect(_on_weather_changed)
	TimeManager.season_changed.connect(func(new_s: TimeManager.Season) -> void:
		_update_daylight()
		_refresh_status_hud()
		_on_feedback_emitted("Chào đón Mùa %s! Thời tiết và cây trồng ưu ái đã thay đổi." % TimeManager.get_season_name(new_s))
	)
	InventoryManager.coins_changed.connect(_on_coins_changed)
	GameManager.energy_changed.connect(_on_energy_changed)
	GameManager.energy_depleted.connect(_on_energy_depleted)
	GameManager.hp_changed.connect(_on_hp_changed)
	GameManager.hp_depleted.connect(_on_hp_depleted)
	IslandManager.island_spawned.connect(_on_island_spawned)
	IslandManager.island_warning.connect(_on_island_warning)
	IslandManager.island_anchored.connect(_on_island_anchored)
	IslandManager.merchant_arrived.connect(func(_d: int) -> void:
		_on_feedback_emitted("Thương nhân Khinh khí cầu Pip đã ghé bến Đảo Nhà!")
	)
	if QuestManager != null:
		QuestManager.quests_changed.connect(_refresh_pinned_quest_hud)
	_refresh_pinned_quest_hud()
	_world_map_ui.travel_requested.connect(_on_travel_requested)
	if _world_map_ui.has_signal("conduit_feedback"):
		_world_map_ui.conduit_feedback.connect(func(msg: String) -> void: _on_feedback_emitted(msg))
	_shop_ui.feedback_emitted.connect(_on_feedback_emitted)
	_crafting_ui.feedback_emitted.connect(_on_feedback_emitted)
	_merchant_ui.feedback_emitted.connect(_on_feedback_emitted)
	_fishing_ui.fish_caught.connect(func(fish_id: StringName) -> void:
		var d: ItemData = InventoryManager.get_item_data(fish_id)
		var nm: String = d.display_name if d != null else String(fish_id)
		var fish_ids: Array[StringName] = [fish_id]
		_on_feedback_emitted("Câu được %s!" % nm, fish_ids)
	)
	_fishing_ui.fishing_missed.connect(_on_feedback_emitted)
	_fishing_ui.fishing_ended.connect(func() -> void:
		if _current_island_node != null:
			var p: PlayerController = _current_island_node.get_node_or_null("YSortEntities/Player") as PlayerController
			if p != null:
				p.end_fishing()
	)
	_bridge_confirm_overlay.visible = false
	_bridge_confirm_ok_btn.pressed.connect(_on_bridge_confirm_ok)
	_bridge_confirm_cancel_btn.pressed.connect(_close_bridge_confirm)
	_menu_btn.pressed.connect(_on_hud_menu_pressed)
	_game_menu_ui.save_requested.connect(_on_manual_save_pressed)
	_game_menu_ui.load_requested.connect(_on_manual_load_pressed)
	_game_menu_ui.new_game_requested.connect(_on_new_game_pressed)
	_game_menu_ui.guide_requested.connect(_on_open_guide_from_pause)
	_game_menu_ui.title_screen_requested.connect(_on_return_to_title_pressed)
	_game_menu_ui.open_world_map_requested.connect(func() -> void: _world_map_ui.open_map(false))
	_title_screen.continue_requested.connect(_on_title_continue_requested)
	_title_screen.new_game_requested.connect(_on_title_new_game_requested)
	_title_screen.settings_requested.connect(_on_title_settings_requested)
	_title_screen.quit_requested.connect(_on_title_quit_requested)
	_setup_energy_bar_style()
	_welcome_overlay.visible = false
	_welcome_back_btn.icon = BACK_ARROW_ICON
	_welcome_back_btn.pressed.connect(_on_welcome_back_pressed)
	_welcome_start_btn.pressed.connect(_close_welcome_overlay)
	_pause_confirm_overlay.visible = false
	_pause_confirm_ok_btn.pressed.connect(_on_pause_confirm_ok)
	_pause_confirm_cancel_btn.pressed.connect(_close_pause_confirm)
	_pass_out_overlay.visible = false
	_pass_out_confirm_btn.pressed.connect(func() -> void: _pass_out_confirmed.emit())

	_bind_backdrop_close(_pause_confirm_overlay, _pause_confirm_panel, _close_pause_confirm)
	_bind_backdrop_close(_bridge_confirm_overlay, _bridge_confirm_panel, _close_bridge_confirm)
	_bind_backdrop_close(_welcome_overlay, _welcome_panel, _close_welcome_overlay)

	_load_island_instance(IslandManager.HOME_INSTANCE_ID, false, true)
	var touch_overlay: TouchControlsOverlay = TouchControlsOverlay.new()
	touch_overlay.name = "TouchControlsOverlay"
	_hud.add_child(touch_overlay)
	_skyheart_ui = SkyheartUI.new()
	_skyheart_ui.name = "SkyheartUI"
	_skyheart_ui.altitude_change_requested.connect(_on_altitude_change_requested)
	_skyheart_ui.feedback_message.connect(func(msg: String) -> void: _on_feedback_emitted(msg))
	$UI.add_child(_skyheart_ui)
	_skyheart_transition = SkyheartTransitionOverlay.new()
	_skyheart_transition.name = "SkyheartTransitionOverlay"
	$UI.add_child(_skyheart_transition)
	_wardrobe_ui = WardrobeUI.new()
	_wardrobe_ui.name = "WardrobeUI"
	_wardrobe_ui.feedback_message.connect(func(msg: String) -> void: _on_feedback_emitted(msg))
	$UI.add_child(_wardrobe_ui)
	_cavern_elevator_ui = CavernElevatorUI.new()
	_cavern_elevator_ui.name = "CavernElevatorUI"
	_cavern_elevator_ui.floor_selected.connect(_on_cavern_floor_selected)
	_cavern_elevator_ui.feedback_message.connect(func(msg: String) -> void: _on_feedback_emitted(msg))
	$UI.add_child(_cavern_elevator_ui)
	_visitor_ui = VisitorUI.new()
	_visitor_ui.name = "VisitorUI"
	_visitor_ui.feedback_emitted.connect(_on_feedback_emitted)
	$UI.add_child(_visitor_ui)
	_scout_fleet_ui = ScoutFleetUI.new()
	_scout_fleet_ui.name = "ScoutFleetUI"
	_scout_fleet_ui.feedback_emitted.connect(_on_feedback_emitted)
	$UI.add_child(_scout_fleet_ui)
	_satellite_graft_ui = SatelliteGraftUI.new()
	_satellite_graft_ui.name = "SatelliteGraftUI"
	_satellite_graft_ui.feedback_emitted.connect(_on_feedback_emitted)
	$UI.add_child(_satellite_graft_ui)
	_sky_lantern_overlay = SkyLanternOverlay.new()
	_sky_lantern_overlay.name = "SkyLanternOverlay"
	$UI.add_child(_sky_lantern_overlay)
	_night_market_ui = NightMarketUI.new()
	_night_market_ui.name = "NightMarketUI"
	_night_market_ui.feedback_emitted.connect(_on_feedback_emitted)
	_night_market_ui.lantern_released.connect(func(color_key: String) -> void:
		if _sky_lantern_overlay != null:
			_sky_lantern_overlay.play_release(color_key)
	)
	$UI.add_child(_night_market_ui)
	_new_game_intro = NewGameIntroOverlay.new()
	_new_game_intro.name = "NewGameIntroOverlay"
	_new_game_intro.intro_finished.connect(_on_new_game_intro_finished)
	$UI.add_child(_new_game_intro)
	_startup_splash = StartupSplashOverlay.new()
	_startup_splash.name = "StartupSplashOverlay"
	$UI.add_child(_startup_splash)
	if _merchant_ui.has_signal("gift_pip_requested"):
		_merchant_ui.gift_pip_requested.connect(func() -> void:
			if _visitor_ui != null:
				_visitor_ui.open_for_npc(&"pip")
		)
	if IslandManager.has_signal("skyheart_unlocked_changed"):
		IslandManager.skyheart_unlocked_changed.connect(func(_u: bool) -> void: _refresh_status_hud())
	if IslandManager.has_signal("altitude_changed"):
		IslandManager.altitude_changed.connect(func(_o: int, _n: int) -> void:
			_refresh_status_hud()
			_update_daylight()
		)
	_build_synergy_hud_bar()
	if IslandManager.has_signal("conduit_links_changed"):
		IslandManager.conduit_links_changed.connect(_refresh_synergy_hud)
	get_viewport().size_changed.connect(_apply_mobile_safe_area)
	if AudioManager != null and AudioManager.has_signal("settings_changed"):
		AudioManager.settings_changed.connect(_apply_mobile_hud_sizing)
	_apply_mobile_hud_sizing()
	_apply_mobile_safe_area()
	_refresh_status_hud()
	_update_daylight()
	_open_title_screen()
	if _startup_splash != null:
		_startup_splash.start_splash()


func _apply_mobile_hud_sizing() -> void:
	var is_touch: bool = AudioManager != null and AudioManager.is_touch_controls_enabled()
	if _menu_btn != null:
		_menu_btn.custom_minimum_size = Vector2(30, 26) if is_touch else Vector2(24, 0)
	if _hp_panel != null:
		# Lift HpPanel on mobile so the Sprout Lands pixel Bag button sits neatly underneath it
		_hp_panel.offset_top = -116.0 if is_touch else -84.0
		_hp_panel.offset_bottom = -38.0 if is_touch else -6.0
	if _pinned_quest_panel != null:
		# Shift PinnedQuestPanel left on mobile so it never overlaps the top-right pixel Map button
		_pinned_quest_panel.offset_left = -188.0 if is_touch else -152.0
		_pinned_quest_panel.offset_right = -42.0 if is_touch else -6.0


func _apply_mobile_safe_area() -> void:
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win_sz: Vector2i = DisplayServer.window_get_size()
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	if win_sz.x <= 0 or win_sz.y <= 0 or safe.size.x <= 0 or vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		return
	var scale_x: float = vp_sz.x / float(win_sz.x)
	var scale_y: float = vp_sz.y / float(win_sz.y)
	_hud.offset_left = float(safe.position.x) * scale_x
	_hud.offset_top = float(safe.position.y) * scale_y
	_hud.offset_right = -float(maxi(0, win_sz.x - (safe.position.x + safe.size.x))) * scale_x
	_hud.offset_bottom = -float(maxi(0, win_sz.y - (safe.position.y + safe.size.y))) * scale_y


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or (what == NOTIFICATION_APPLICATION_FOCUS_OUT and (OS.has_feature("android") or OS.has_feature("ios"))):
		if not _title_screen.visible and not _is_traveling and SaveManager != null:
			if _current_island_node != null:
				var p: Node2D = _current_island_node.get_node_or_null("YSortEntities/Player") as Node2D
				if p != null:
					GameManager.saved_player_pos = p.global_position
					GameManager.has_saved_player_pos = true
			SaveManager.save_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _game_menu_ui != null and _game_menu_ui.visible:
			_game_menu_ui.close_menu()
		elif not _title_screen.visible and not GameManager.is_control_locked():
			_on_hud_menu_pressed()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_clear_toast()


func _load_island_instance(instance_id: String, restore_saved_pos: bool = false, skip_sync: bool = false) -> void:
	# Persist HomeIsland / HomeExpansionIsland farm plots before unloading
	if not skip_sync:
		if _current_island_node is HomeIsland:
			(_current_island_node as HomeIsland).sync_farm_to_instance()
		elif _current_island_node is HomeExpansionIsland:
			(_current_island_node as HomeExpansionIsland).sync_farm_to_instance()

	for child in _island_container.get_children():
		child.queue_free()
	_current_island_node = null
	_prompt_label.text = ""

	if instance_id == IslandManager.HOME_INSTANCE_ID:
		var home: HomeIsland = HOME_ISLAND_SCENE.instantiate() as HomeIsland
		_island_container.add_child(home)
		home.prompt_changed.connect(_on_prompt_changed)
		home.feedback_emitted.connect(_on_feedback_emitted)
		home.sleep_requested.connect(_on_sleep_requested)
		home.dock_map_requested.connect(func() -> void: _world_map_ui.open_map(true))
		home.storage_requested.connect(func(chest_id: String) -> void: _storage_ui.open_storage(chest_id))
		home.shop_requested.connect(func() -> void: _shop_ui.open_shop())
		home.crafting_requested.connect(func(st: RecipeData.StationType) -> void: _crafting_ui.open_station(st))
		home.merchant_requested.connect(func() -> void: _merchant_ui.open_merchant())
		home.helper_interact_requested.connect(_on_helper_interact_requested)
		home.fishing_requested.connect(func() -> void: _fishing_ui.start_fishing(false))
		home.bridge_repair_requested.connect(_on_bridge_repair_requested)
		home.bridge_travel_requested.connect(_on_bridge_travel_requested)
		home.skyheart_requested.connect(func() -> void:
			if _skyheart_ui != null:
				_skyheart_ui.open_panel()
		)
		home.enter_cottage_requested.connect(_on_enter_cottage_requested)
		home.cavern_entrance_requested.connect(func() -> void:
			if _cavern_elevator_ui != null:
				_cavern_elevator_ui.open_panel()
		)
		home.visitor_interact_requested.connect(func(npc_id: StringName) -> void:
			if _visitor_ui != null:
				_visitor_ui.open_for_npc(npc_id)
		)
		home.scout_fleet_requested.connect(func() -> void:
			if _scout_fleet_ui != null:
				_scout_fleet_ui.open_menu()
		)
		home.satellite_graft_requested.connect(func() -> void:
			if _satellite_graft_ui != null:
				_satellite_graft_ui.open_menu()
		)
		home.night_market_requested.connect(func() -> void:
			if _night_market_ui != null:
				_night_market_ui.open_menu(0)
		)
		_current_island_node = home
		GameManager.current_island_id = IslandManager.HOME_INSTANCE_ID
		_weather_overlay.set_indoor_suppressed(false)
		_weather_overlay.set_island_bounds(Rect2(0.0, 0.0, float(HomeIsland.ISLAND_WIDTH * GridConstants.TILE_SIZE), float(HomeIsland.ISLAND_HEIGHT * GridConstants.TILE_SIZE)))
		_apply_restored_player_pos_if_needed(restore_saved_pos)
		return

	if IslandManager.is_cottage_id(instance_id):
		var cottage: CottageInterior = COTTAGE_INTERIOR_SCENE.instantiate() as CottageInterior
		_island_container.add_child(cottage)
		cottage.prompt_changed.connect(_on_prompt_changed)
		cottage.feedback_emitted.connect(_on_feedback_emitted)
		cottage.sleep_requested.connect(_on_sleep_requested)
		cottage.crafting_requested.connect(func(st: RecipeData.StationType) -> void: _crafting_ui.open_station(st))
		cottage.wardrobe_requested.connect(func() -> void:
			if _wardrobe_ui != null:
				_wardrobe_ui.open_panel()
		)
		cottage.storage_requested.connect(func(chest_id: String) -> void: _storage_ui.open_storage(chest_id))
		cottage.exit_cottage_requested.connect(_on_exit_cottage_requested)
		_current_island_node = cottage
		GameManager.current_island_id = IslandManager.COTTAGE_INSTANCE_ID
		_weather_overlay.set_indoor_suppressed(true)
		_apply_restored_player_pos_if_needed(restore_saved_pos)
		return

	if IslandManager.is_cavern_id(instance_id):
		var cavern: CloudCavern = CLOUD_CAVERN_SCENE.instantiate() as CloudCavern
		cavern.configure_floor(IslandManager.cavern_current_floor)
		_island_container.add_child(cavern)
		cavern.prompt_changed.connect(_on_prompt_changed)
		cavern.feedback_emitted.connect(_on_feedback_emitted)
		cavern.exit_cavern_requested.connect(_on_exit_cavern_requested)
		cavern.descend_floor_requested.connect(_on_cavern_descend_requested)
		_current_island_node = cavern
		GameManager.current_island_id = IslandManager.CAVERN_INSTANCE_ID
		_weather_overlay.set_indoor_suppressed(true)
		_apply_restored_player_pos_if_needed(restore_saved_pos)
		return

	if IslandManager.is_home_expansion_id(instance_id):
		var expansion: HomeExpansionIsland = HOME_EXPANSION_SCENE.instantiate() as HomeExpansionIsland
		expansion.configure(instance_id)
		_island_container.add_child(expansion)
		expansion.prompt_changed.connect(_on_prompt_changed)
		expansion.feedback_emitted.connect(_on_feedback_emitted)
		expansion.storage_requested.connect(func(chest_id: String) -> void: _storage_ui.open_storage(chest_id))
		expansion.crafting_requested.connect(func(st: RecipeData.StationType) -> void: _crafting_ui.open_station(st))
		expansion.fishing_requested.connect(func() -> void: _fishing_ui.start_fishing(false))
		expansion.bridge_travel_requested.connect(_on_bridge_travel_requested)
		expansion.cavern_entrance_requested.connect(func() -> void:
			if _cavern_elevator_ui != null:
				_cavern_elevator_ui.open_panel()
		)
		_current_island_node = expansion
		GameManager.current_island_id = instance_id
		_weather_overlay.set_indoor_suppressed(false)
		_weather_overlay.set_island_bounds(Rect2(0.0, 0.0, float(HomeExpansionIsland.ISLAND_WIDTH * GridConstants.TILE_SIZE), float(HomeExpansionIsland.ISLAND_HEIGHT * GridConstants.TILE_SIZE)))
		_apply_restored_player_pos_if_needed(restore_saved_pos)
		return

	var inst: IslandInstance = IslandManager.get_instance(instance_id)
	var data: IslandData = IslandManager.get_island_data(inst.data_id) if inst != null else null
	var scene_res: PackedScene = FALLBACK_VISITING_SCENE
	if data != null and not data.scene_paths.is_empty():
		var idx: int = clampi(inst.scene_variant_index, 0, data.scene_paths.size() - 1)
		var loaded: Resource = load(data.scene_paths[idx])
		if loaded is PackedScene:
			scene_res = loaded as PackedScene

	var visit: VisitingIsland = scene_res.instantiate() as VisitingIsland
	visit.hydrate(data, inst)
	_island_container.add_child(visit)
	visit.prompt_changed.connect(_on_prompt_changed)
	visit.feedback_emitted.connect(_on_feedback_emitted)
	visit.dock_map_requested.connect(func() -> void: _world_map_ui.open_map(true))
	visit.storage_requested.connect(func(chest_id: String) -> void: _storage_ui.open_storage(chest_id))
	visit.crafting_requested.connect(func(st: RecipeData.StationType) -> void: _crafting_ui.open_station(st))
	visit.fishing_requested.connect(func() -> void: _fishing_ui.start_fishing(false))
	_current_island_node = visit
	GameManager.current_island_id = instance_id
	_weather_overlay.set_indoor_suppressed(false)
	_weather_overlay.set_island_bounds(Rect2(0.0, 0.0, float(visit.island_width * GridConstants.TILE_SIZE), float(visit.island_height * GridConstants.TILE_SIZE)))
	_apply_restored_player_pos_if_needed(restore_saved_pos)


func _apply_restored_player_pos_if_needed(restore_saved_pos: bool) -> void:
	if not restore_saved_pos or not GameManager.has_saved_player_pos or _current_island_node == null:
		return
	var player: Node2D = _current_island_node.get_node_or_null("YSortEntities/Player") as Node2D
	if player != null:
		player.global_position = GameManager.saved_player_pos


func _refresh_status_hud() -> void:
	_refresh_pinned_quest_hud()
	_refresh_synergy_hud()
	var alt_suffix: String = " • %s" % IslandManager.get_altitude_short_name() if IslandManager.skyheart_unlocked else ""
	_clock_label.text = "%s N%d • %s%s" % [TimeManager.get_season_name(), TimeManager.get_day_in_season(), TimeManager.format_time(), alt_suffix]
	_coins_label.text = "%d" % InventoryManager.coins
	_update_weather_icon()
	_on_energy_changed(GameManager.energy, GameManager.max_energy)
	_on_hp_changed(GameManager.hp, GameManager.max_hp)


func _build_synergy_hud_bar() -> void:
	if _hud == null or _synergy_hud_panel != null:
		return
	_synergy_hud_panel = PanelContainer.new()
	_synergy_hud_panel.name = "SynergyBuffPanel"
	_synergy_hud_panel.position = Vector2(6.0, 32.0)
	_synergy_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.14, 0.24, 0.78)
	sb.border_color = Color(0.74, 0.62, 0.92, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5.0
	sb.content_margin_right = 5.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	_synergy_hud_panel.add_theme_stylebox_override("panel", sb)
	_synergy_hud_row = HBoxContainer.new()
	_synergy_hud_row.add_theme_constant_override("separation", 6)
	_synergy_hud_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_synergy_hud_panel.add_child(_synergy_hud_row)
	_hud.add_child(_synergy_hud_panel)
	_refresh_synergy_hud()


func _refresh_synergy_hud() -> void:
	if _synergy_hud_panel == null or _synergy_hud_row == null:
		return
	for child in _synergy_hud_row.get_children():
		child.queue_free()
	var active: Array[Dictionary] = IslandManager.get_active_synergy_summaries()
	if active.is_empty():
		_synergy_hud_panel.visible = false
		return
	_synergy_hud_panel.visible = true
	for entry in active:
		var lbl: Label = Label.new()
		lbl.text = String(entry.get("short_tag", ""))
		lbl.add_theme_font_size_override("font_size", 8)
		var col: Color = entry.get("color", Color.WHITE) as Color
		lbl.add_theme_color_override("font_color", col.lightened(0.22))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_synergy_hud_row.add_child(lbl)


func _refresh_pinned_quest_hud() -> void:
	if _pinned_quest_panel == null or QuestManager == null:
		return
	var pq: Dictionary = QuestManager.get_pinned_quest()
	if pq.is_empty():
		_pinned_quest_panel.visible = false
		return
	_pinned_quest_panel.visible = true
	var is_done: bool = bool(pq.get("completed", false))
	_pinned_quest_title.text = "★ %s" % String(pq.get("title", ""))
	if is_done:
		var inv_key: String = AudioManager.get_action_key_label(&"toggle_inventory")
		_pinned_quest_progress.text = "✓ Hoàn thành! Mở [%s] nhận thưởng" % inv_key
		_pinned_quest_progress.add_theme_color_override("font_color", Color(0.20, 0.50, 0.24, 1.0))
	else:
		var parts: Array[String] = []
		for cv in (pq.get("conditions_view", []) as Array):
			var cd: Dictionary = cv as Dictionary
			var mark: String = "✓ " if bool(cd["done"]) else ""
			parts.append("%s%s: %d/%d" % [mark, String(cd["label"]), int(cd["cur"]), int(cd["target"])])
		_pinned_quest_progress.text = "\n".join(parts)
		_pinned_quest_progress.add_theme_color_override("font_color", Color(0.45, 0.30, 0.22, 1.0))


func _setup_energy_bar_style() -> void:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.28, 0.19, 0.15, 0.85)
	bg.set_corner_radius_all(2)
	bg.set_border_width_all(1)
	bg.border_color = Color(0.45, 0.30, 0.22, 1.0)
	_energy_bar.add_theme_stylebox_override("background", bg)
	_on_energy_changed(GameManager.energy, GameManager.max_energy)
	if _hp_bar != null:
		_hp_bar.add_theme_stylebox_override("background", bg.duplicate())
		_on_hp_changed(GameManager.hp, GameManager.max_hp)


func _on_hp_changed(cur: int, max_val: int) -> void:
	if _hp_bar == null or _hp_label == null:
		return
	_hp_bar.max_value = float(maxi(1, max_val))
	_hp_bar.value = float(cur)
	_hp_label.text = "%d" % cur
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.set_corner_radius_all(2)
	var ratio: float = float(cur) / float(maxi(1, max_val))
	if ratio > 0.45:
		fill.bg_color = Color(0.82, 0.36, 0.42, 1.0)
	else:
		fill.bg_color = Color(0.92, 0.24, 0.24, 1.0)
	_hp_bar.add_theme_stylebox_override("fill", fill)


var _is_rescuing_hp: bool = false


func _on_hp_depleted() -> void:
	if _is_rescuing_hp or _is_traveling:
		return
	_is_rescuing_hp = true
	AudioManager.play_sfx(&"error")
	GameManager.push_control_lock()

	var penalty: int = GameManager.compute_rescue_coin_penalty(InventoryManager.coins)
	if penalty > 0:
		InventoryManager.add_coins(-penalty)

	var tw_in: Tween = create_tween()
	tw_in.tween_property(_fade_overlay, "color:a", 0.85, 0.35)
	await tw_in.finished

	var from_id: String = GameManager.current_island_id
	_load_island_instance(IslandManager.HOME_INSTANCE_ID)
	if _current_island_node is HomeIsland:
		(_current_island_node as HomeIsland).move_player_to_entry(&"balloon_dock")
	IslandManager.finalize_departing_island_if_needed(from_id, TimeManager.day, TimeManager.get_hour())
	GameManager.set_hp(maxi(1, int(GameManager.max_hp / 2)))
	_refresh_status_hud()

	var tw_out: Tween = create_tween()
	tw_out.tween_property(_fade_overlay, "color:a", 0.0, 0.35)
	await tw_out.finished

	GameManager.pop_control_lock()
	_is_rescuing_hp = false
	_on_feedback_emitted("Khinh khí cầu cứu hộ đã đưa bạn về bến Đảo Nhà an toàn (-%d Xu, toàn bộ vật phẩm vẫn nguyên vẹn!)." % penalty)


func _on_energy_changed(cur: int, max_val: int) -> void:
	if _energy_bar == null or _energy_label == null:
		return
	_energy_bar.max_value = float(maxi(1, max_val))
	_energy_bar.value = float(cur)
	_energy_label.text = "%d/%d" % [cur, max_val]
	var ratio: float = float(cur) / float(maxi(1, max_val))
	var fill_col: Color = Color(0.36, 0.76, 0.34, 1.0)
	if ratio <= 0.25:
		fill_col = Color(0.84, 0.28, 0.24, 1.0)
	elif ratio <= 0.50:
		fill_col = Color(0.90, 0.68, 0.22, 1.0)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(1)
	_energy_bar.add_theme_stylebox_override("fill", fill)


func _on_energy_depleted() -> void:
	_on_feedback_emitted("Hết năng lượng! Hãy về Đảo Nhà ngủ để hồi phục.")


func _update_weather_icon() -> void:
	if _weather_icon == null:
		return
	match TimeManager.current_weather:
		TimeManager.WeatherType.RAIN:
			_weather_icon.texture = WEATHER_ICON_RAIN
		TimeManager.WeatherType.WINDY:
			_weather_icon.texture = WEATHER_ICON_WINDY
		TimeManager.WeatherType.SNOW:
			_weather_icon.texture = WEATHER_ICON_SNOW
		_:
			_weather_icon.texture = WEATHER_ICON_SUNNY


func _on_weather_changed(_w: int) -> void:
	_update_weather_icon()
	_update_daylight()


func _update_daylight() -> void:
	if _daylight_modulate != null:
		var base_tint: Color = TimeManager.get_daylight_tint()
		if GameManager.current_island_id == IslandManager.HOME_INSTANCE_ID and IslandManager.skyheart_unlocked:
			var alt_tint: Color = IslandManager.get_altitude_sky_tint()
			_daylight_modulate.color = Color(
				clampf(base_tint.r * alt_tint.r, 0.0, 1.0),
				clampf(base_tint.g * alt_tint.g, 0.0, 1.0),
				clampf(base_tint.b * alt_tint.b, 0.0, 1.0),
				1.0
			)
		else:
			_daylight_modulate.color = base_tint


func _on_altitude_change_requested(target_layer: int) -> void:
	if _is_traveling or _is_sleeping or _skyheart_transition == null:
		return
	if not IslandManager.skyheart_unlocked or target_layer == IslandManager.altitude_layer:
		return
	var from_m: int = IslandManager.get_altitude_meters()
	var to_m: int = IslandManager.get_altitude_meters(target_layer)
	var dest_nm: String = IslandManager.get_altitude_name(target_layer)
	_is_traveling = true
	GameManager.set_session_state(GameManager.SessionState.TRAVELING)

	_skyheart_transition.play_altitude_shift(from_m, to_m, dest_nm)
	await _skyheart_transition.midpoint_reached
	var res: Dictionary = IslandManager.set_altitude_layer(target_layer)
	_update_daylight()
	_refresh_status_hud()
	await _skyheart_transition.sequence_finished

	GameManager.set_session_state(GameManager.SessionState.PLAYING)
	_is_traveling = false
	if bool(res.get("ok", false)):
		_on_feedback_emitted(String(res.get("message", "")))


func _on_time_changed(_day: int, _hour: int, _minute: int) -> void:
	_refresh_status_hud()
	_update_daylight()


func _on_hour_changed(_day: int, hour: int) -> void:
	if hour != TimeManager.START_HOUR and GameManager.energy < GameManager.max_energy:
		var regen_mult: float = IslandManager.get_altitude_passive_energy_multiplier() if IslandManager != null else 1.0
		var regen_amt: int = maxi(2, int(round(2.0 * regen_mult)))
		GameManager.add_energy(regen_amt)


func _on_coins_changed(_amount: int) -> void:
	_refresh_status_hud()


func _on_day_limit_reached(_ended_day: int) -> void:
	if _is_sleeping:
		return
	_is_sleeping = true
	TimeManager.is_paused = true
	GameManager.push_control_lock()

	# Close any open overlays cleanly before nodding off
	_close_pause_confirm()
	_close_pause_menu()
	_close_bridge_confirm()
	_welcome_from_menu = false
	_close_welcome_overlay()
	if _shop_ui.visible:
		_shop_ui.close_shop()
	if _crafting_ui.visible:
		_crafting_ui.close_station()
	if _storage_ui.visible:
		_storage_ui.close_storage()
	if _world_map_ui.visible:
		_world_map_ui.close_map()
	if _game_menu_ui.visible:
		_game_menu_ui.close_menu()
	if _merchant_ui.visible:
		_merchant_ui.close_merchant()
	if _visitor_ui != null and _visitor_ui.visible:
		_visitor_ui.close_menu()
	if _scout_fleet_ui != null and _scout_fleet_ui.visible:
		_scout_fleet_ui.close_menu()
	if _satellite_graft_ui != null and _satellite_graft_ui.visible:
		_satellite_graft_ui.close_menu()
	if _night_market_ui != null and _night_market_ui.visible:
		_night_market_ui.close_menu()
	if _fishing_ui.visible:
		_fishing_ui.cancel_fishing()

	_on_feedback_emitted("Đã 01:00 khuya rồi... bạn bắt đầu ngủ gật...")

	if _current_island_node != null:
		var player: PlayerController = _current_island_node.get_node_or_null("YSortEntities/Player") as PlayerController
		if player != null:
			await player.play_pass_out_animation()

	var tween_out: Tween = create_tween()
	tween_out.tween_property(_fade_overlay, "color:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	await tween_out.finished

	var lost_coins: int = int(floor(float(InventoryManager.coins) * 0.10))
	if lost_coins > 0:
		InventoryManager.add_coins(-lost_coins)
		_pass_out_penalty_label.text = "Bị rơi mất 10%% xu: -%d xu (còn %d xu)." % [lost_coins, InventoryManager.coins]
	else:
		_pass_out_penalty_label.text = "Bị rơi mất 10% xu (-0 xu)."

	_pass_out_overlay.visible = true
	await _pass_out_confirmed
	AudioManager.play_sfx(&"ui_click")
	_pass_out_overlay.visible = false

	var prev_id: String = GameManager.current_island_id
	TimeManager.sleep_to_next_day()
	TimeManager.is_paused = false
	GameManager.set_energy(int(round(float(GameManager.max_energy) * 0.70)))
	if prev_id != IslandManager.HOME_INSTANCE_ID:
		_load_island_instance(IslandManager.HOME_INSTANCE_ID, false)
		IslandManager.finalize_departing_island_if_needed(prev_id, TimeManager.day, TimeManager.get_hour())
	elif _current_island_node is HomeIsland:
		(_current_island_node as HomeIsland).move_player_to_arrival()
		var home_player: PlayerController = _current_island_node.get_node_or_null("YSortEntities/Player") as PlayerController
		if home_player != null:
			home_player.reset_posture()

	_refresh_status_hud()
	_update_daylight()

	var tween_in: Tween = create_tween()
	tween_in.tween_property(_fade_overlay, "color:a", 0.0, 0.95).set_trans(Tween.TRANS_SINE)
	await tween_in.finished

	GameManager.pop_control_lock()
	_is_sleeping = false
	_on_feedback_emitted(_format_morning_message())


func _bind_backdrop_close(overlay: Control, panel: Control, close_cb: Callable) -> void:
	overlay.gui_input.connect(func(event: InputEvent) -> void:
		if not overlay.visible:
			return
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				if not panel.get_global_rect().has_point(mb.global_position):
					close_cb.call()
					get_viewport().set_input_as_handled()
	)


func _on_sleep_requested() -> void:
	if _is_sleeping or _is_traveling:
		return
	_is_sleeping = true
	GameManager.push_control_lock()

	var tween_out: Tween = create_tween()
	tween_out.tween_property(_fade_overlay, "color:a", 1.0, 0.35)
	await tween_out.finished

	TimeManager.sleep_to_next_day()
	GameManager.restore_energy_full()
	GameManager.restore_hp_full()
	_refresh_status_hud()
	_update_daylight()

	var tween_in: Tween = create_tween()
	tween_in.tween_property(_fade_overlay, "color:a", 0.0, 0.4)
	await tween_in.finished

	GameManager.pop_control_lock()
	_is_sleeping = false
	_on_feedback_emitted(_format_morning_message())


func _format_morning_message() -> String:
	var w_name: String = TimeManager.get_weather_name()
	if TimeManager.current_weather == TimeManager.WeatherType.RAIN:
		return "Ngày %d (%s) — Các luống cây đã được trời mưa tưới sẵn!" % [TimeManager.day, w_name]
	return "Chào buổi sáng! Ngày %d bắt đầu • Thời tiết: %s." % [TimeManager.day, w_name]


func _on_travel_requested(target_instance_id: String) -> void:
	if _is_traveling or _is_sleeping:
		return
	var check: Dictionary = IslandManager.can_travel_to(target_instance_id, true)
	if not bool(check.get("allowed", false)):
		_on_feedback_emitted(String(check.get("reason", "Không thể khởi hành.")))
		return

	_is_traveling = true
	var from_id: String = GameManager.current_island_id
	GameManager.set_session_state(GameManager.SessionState.TRAVELING)
	GameManager.travel_started.emit(from_id, target_instance_id)

	var target_inst: IslandInstance = IslandManager.get_instance(target_instance_id)
	var target_data: IslandData = IslandManager.get_island_data(target_inst.data_id) if target_inst != null else null
	var real_dest_name: String = target_data.display_name if target_data != null else target_instance_id
	var flight_dest_name: String = IslandManager.get_display_name_for_instance(target_inst)

	# Cozy automated Balloon flight animation through drifting clouds (centered for any aspect ratio)
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	var balloon_sz: Vector2 = Vector2(72.0, 96.0)
	_flight_balloon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_flight_balloon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_flight_balloon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_flight_balloon.size = balloon_sz
	var balloon_x: float = (vp_sz.x - balloon_sz.x) * 0.5
	var balloon_start_y: float = (vp_sz.y - balloon_sz.y) * 0.5 + 8.0
	var balloon_end_y: float = balloon_start_y - 34.0

	_flight_label.text = "Khinh khí cầu đang bay tới %s..." % flight_dest_name
	_flight_label.add_theme_font_size_override("font_size", 12)
	_flight_balloon.position = Vector2(balloon_x, balloon_start_y)
	_flight_cloud_1.position = Vector2(vp_sz.x * 0.12, vp_sz.y * 0.18)
	_flight_cloud_2.position = Vector2(vp_sz.x * 0.68, vp_sz.y * 0.27)
	_flight_cloud_3.position = Vector2(vp_sz.x * 0.28, vp_sz.y * 0.58)
	_flight_overlay.visible = true
	_flight_overlay.modulate.a = 0.0

	var tween_in: Tween = create_tween()
	tween_in.set_parallel(true)
	tween_in.tween_property(_flight_overlay, "modulate:a", 1.0, 0.28)
	tween_in.tween_property(_flight_balloon, "position:y", balloon_end_y, 0.85).set_trans(Tween.TRANS_SINE)
	tween_in.tween_property(_flight_cloud_1, "position:x", vp_sz.x * 0.22, 0.95)
	tween_in.tween_property(_flight_cloud_2, "position:x", vp_sz.x * 0.54, 0.95)
	tween_in.tween_property(_flight_cloud_3, "position:x", vp_sz.x * 0.40, 0.95)
	await tween_in.finished

	_load_island_instance(target_instance_id)
	if target_instance_id == IslandManager.HOME_INSTANCE_ID and _current_island_node is HomeIsland:
		(_current_island_node as HomeIsland).move_player_to_entry(&"balloon_dock")
	var newly_discovered: bool = IslandManager.mark_island_discovered(target_instance_id)
	IslandManager.finalize_departing_island_if_needed(from_id, TimeManager.day, TimeManager.get_hour())

	var tween_out: Tween = create_tween()
	tween_out.tween_property(_flight_overlay, "modulate:a", 0.0, 0.3)
	await tween_out.finished
	_flight_overlay.visible = false

	GameManager.set_session_state(GameManager.SessionState.PLAYING)
	GameManager.travel_completed.emit(target_instance_id)
	_is_traveling = false
	if newly_discovered:
		AudioManager.play_sfx(&"anchor")
		_on_feedback_emitted("Khám phá mới! Bạn đã đặt chân lên %s!" % real_dest_name)
	else:
		_on_feedback_emitted("Đã đáp xuống %s!" % real_dest_name)


func _on_prompt_changed(prompt_text: String) -> void:
	if prompt_text.contains("[Chuột phải]"):
		var interact_key: String = AudioManager.get_action_key_label(&"interact")
		_prompt_label.text = prompt_text.replace("[Chuột phải]", "[Chuột phải / %s]" % interact_key)
	else:
		_prompt_label.text = prompt_text


func _clear_toast() -> void:
	_toast_label.text = ""
	for child in _toast_icons.get_children():
		child.queue_free()
	_toast_icons.visible = false
	_toast_row.visible = false


func _on_feedback_emitted(message: String, item_ids: Array[StringName] = []) -> void:
	if message.is_empty():
		return
	for child in _toast_icons.get_children():
		child.queue_free()

	var shown_ids: Dictionary = {}
	var icon_count: int = 0
	for item_id in item_ids:
		if item_id == &"" or shown_ids.has(item_id):
			continue
		var data: ItemData = InventoryManager.get_item_data(item_id)
		if data == null or data.icon == null:
			continue
		shown_ids[item_id] = true
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.texture = data.icon
		icon_rect.custom_minimum_size = Vector2(16, 16)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_icons.add_child(icon_rect)
		icon_count += 1

	_toast_icons.visible = icon_count > 0
	_toast_label.text = message
	_toast_row.visible = true
	_toast_timer = TOAST_DURATION_SEC


func _on_island_spawned(_instance: IslandInstance) -> void:
	_on_feedback_emitted("Một Đảo Bí Ẩn vừa xuất hiện trên chân trời (nhấn M để xem bản đồ)!")


func _on_island_anchored(_instance_id: String) -> void:
	pass


func _on_island_warning(_instance_id: String, reason: String) -> void:
	_on_feedback_emitted(reason)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		if _game_menu_ui.visible:
			_game_menu_ui.close_menu()
		elif not GameManager.is_control_locked() and not _is_sleeping and not _is_traveling:
			_game_menu_ui.open_menu(0)
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("pause"):
		return
	if _welcome_overlay.visible:
		_close_welcome_overlay()
		get_viewport().set_input_as_handled()
		return
	if _bridge_confirm_overlay.visible:
		_close_bridge_confirm()
		get_viewport().set_input_as_handled()
		return
	if _pause_confirm_overlay.visible:
		_close_pause_confirm()
		get_viewport().set_input_as_handled()
		return
	if _game_menu_ui.visible:
		_game_menu_ui.close_menu()
	if _merchant_ui.visible:
		_merchant_ui.close_merchant()
	if _visitor_ui != null and _visitor_ui.visible:
		_visitor_ui.close_menu()
	if _scout_fleet_ui != null and _scout_fleet_ui.visible:
		_scout_fleet_ui.close_menu()
	if _satellite_graft_ui != null and _satellite_graft_ui.visible:
		_satellite_graft_ui.close_menu()
	if _night_market_ui != null and _night_market_ui.visible:
		_night_market_ui.close_menu()
	if _fishing_ui.visible:
		_fishing_ui.cancel_fishing()
		get_viewport().set_input_as_handled()
		return
	if _is_on_title_screen:
		get_viewport().set_input_as_handled()
		return
	if not GameManager.is_control_locked() and not _is_sleeping and not _is_traveling:
		_open_pause_menu()
		get_viewport().set_input_as_handled()


func _open_welcome_overlay(from_menu: bool = false) -> void:
	if _welcome_overlay.visible:
		return
	_welcome_from_menu = from_menu
	_welcome_back_btn.visible = from_menu
	_welcome_top_spacer.visible = from_menu
	_welcome_start_btn.visible = not from_menu
	_welcome_overlay.visible = true
	GameManager.push_control_lock()


func _on_welcome_back_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	_close_welcome_overlay(true)


func _close_welcome_overlay(return_to_menu: bool = false) -> void:
	if not _welcome_overlay.visible:
		return
	var should_reopen_menu: bool = return_to_menu or _welcome_from_menu
	_welcome_from_menu = false
	_welcome_overlay.visible = false
	if not IslandManager.unlock_flags.has(&"seen_welcome_letter"):
		IslandManager.unlock_flags.append(&"seen_welcome_letter")
	GameManager.pop_control_lock()
	if should_reopen_menu:
		_open_pause_menu()


func _on_open_guide_from_pause() -> void:
	_close_pause_menu()
	_open_welcome_overlay(true)


func _sync_active_island_state() -> void:
	if _current_island_node is HomeIsland:
		(_current_island_node as HomeIsland).sync_farm_to_instance()
	elif _current_island_node is HomeExpansionIsland:
		(_current_island_node as HomeExpansionIsland).sync_farm_to_instance()
	if _current_island_node != null:
		var player: Node2D = _current_island_node.get_node_or_null("YSortEntities/Player") as Node2D
		if player != null:
			GameManager.saved_player_pos = player.global_position
			GameManager.has_saved_player_pos = true




func _on_hud_menu_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	if _game_menu_ui.visible:
		_close_pause_menu()
	elif not GameManager.is_control_locked() and not _is_sleeping and not _is_traveling:
		_open_pause_menu()


func _open_pause_menu() -> void:
	_game_menu_ui.open_menu(3)


func _close_pause_menu() -> void:
	_game_menu_ui.close_menu()


func _on_manual_save_pressed() -> void:
	_sync_active_island_state()
	var res: Dictionary = SaveManager.save_game()
	_close_pause_menu()
	if bool(res.get("ok", false)):
		_on_feedback_emitted("Đã lưu %s thành công (Ngày %d • %s)!" % [
			SaveManager.get_slot_display_name(SaveManager.active_slot),
			TimeManager.day,
			TimeManager.format_time(),
		])
	else:
		_on_feedback_emitted("Lỗi lưu game: %s" % String(res.get("error", "")))


func _on_manual_load_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	_open_pause_confirm(
		&"load_save",
		"Tải lại bản lưu?",
		"Tiến độ chưa lưu hiện tại sẽ bị thay thế bằng bản lưu gần nhất. Bạn có chắc chắn muốn tải lại?"
	)


func _on_new_game_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	_open_pause_confirm(
		&"new_game",
		"Chơi mới từ Ngày 1?",
		"Toàn bộ tiến độ hiện tại sẽ được đặt lại về Ngày 1. Bạn có chắc chắn muốn bắt đầu lượt chơi mới?"
	)


func _open_pause_confirm(action: StringName, title_text: String, body_text: String) -> void:
	_pending_pause_action = action
	_pause_confirm_title.text = title_text
	_pause_confirm_body.text = body_text
	_pause_confirm_overlay.visible = true


func _close_pause_confirm() -> void:
	_pending_pause_action = &""
	_pause_confirm_overlay.visible = false


func _on_pause_confirm_ok() -> void:
	AudioManager.play_sfx(&"ui_click")
	var action: StringName = _pending_pause_action
	_close_pause_confirm()
	if action == &"load_save":
		_execute_manual_load()
	elif action == &"new_game":
		_execute_new_game()
	elif action == &"return_title":
		_close_pause_menu()
		_open_title_screen()


func _open_title_screen() -> void:
	if _is_on_title_screen:
		_title_screen.refresh_slots()
		return
	_is_on_title_screen = true
	_hud.visible = false
	TimeManager.is_paused = true
	GameManager.push_control_lock()
	_title_screen.open_title_screen()


func _close_title_screen() -> void:
	if not _is_on_title_screen:
		return
	_is_on_title_screen = false
	_title_screen.close_title_screen()
	_hud.visible = true
	TimeManager.is_paused = false
	GameManager.pop_control_lock()


func _on_title_continue_requested(slot: String) -> void:
	var load_res: Dictionary = SaveManager.load_game(slot)
	if not bool(load_res.get("ok", false)):
		_on_feedback_emitted("Cảnh báo: %s" % String(load_res.get("error", "Không thể đọc file lưu.")))
		return
	_close_title_screen()
	_load_island_instance(GameManager.current_island_id, true, true)
	_refresh_status_hud()
	_update_daylight()
	if bool(load_res.get("recovered_from_backup", false)):
		_on_feedback_emitted(String(load_res.get("message", "Đã khôi phục từ bản sao lưu (.bak)!")))
	else:
		_on_feedback_emitted("Đã tải %s — Ngày %d • %s!" % [
			SaveManager.get_slot_display_name(slot),
			TimeManager.day,
			TimeManager.format_time(),
		])


func _on_title_new_game_requested(slot: String, farm_name: String) -> void:
	SaveManager.active_slot = slot
	GameManager.farm_name = farm_name
	_close_title_screen()
	_execute_new_game()


func _on_title_settings_requested() -> void:
	_game_menu_ui.open_menu(4, true)


func _on_title_quit_requested() -> void:
	get_tree().quit()


func _on_return_to_title_pressed() -> void:
	AudioManager.play_sfx(&"ui_click")
	_open_pause_confirm(
		&"return_title",
		"Về màn hình chính?",
		"Tiến độ chưa lưu hiện tại sẽ không tự động lưu. Bạn có chắc chắn muốn về màn hình chính?"
	)


func _execute_manual_load() -> void:
	_close_pause_menu()
	var res: Dictionary = SaveManager.load_game()
	if bool(res.get("ok", false)):
		_load_island_instance(GameManager.current_island_id, true, true)
		_refresh_status_hud()
		_update_daylight()
		if bool(res.get("recovered_from_backup", false)):
			_on_feedback_emitted(String(res.get("message", "Đã khôi phục từ bản sao lưu (.bak)!")))
		else:
			_on_feedback_emitted("Đã tải lại bản lưu Ngày %d • %s!" % [TimeManager.day, TimeManager.format_time()])
	else:
		_on_feedback_emitted("Không thể tải bản lưu: %s" % String(res.get("error", "")))


func _execute_new_game() -> void:
	_close_pause_menu()
	TimeManager.reset_for_new_game()
	GameManager.restore_energy_full()
	GameManager.restore_hp_full()
	IslandManager.reset_world()
	InventoryManager.reset_bag()
	InventoryManager.reset_storage()
	InventoryManager.reset_collection()
	InventoryManager.tool_tiers.clear()
	InventoryManager.coins = 100
	InventoryManager.seed_starter_loadout()
	InventoryManager.coins_changed.emit(InventoryManager.coins)
	GameManager.has_saved_player_pos = false
	_load_island_instance(IslandManager.HOME_INSTANCE_ID, false, true)
	_refresh_status_hud()
	_update_daylight()
	if _new_game_intro != null:
		_new_game_intro.start_intro(GameManager.farm_name)
	else:
		_open_welcome_overlay()
		_on_feedback_emitted("Đã bắt đầu lượt chơi mới từ Ngày 1!")


func _on_new_game_intro_finished() -> void:
	if not IslandManager.unlock_flags.has(&"seen_welcome_letter"):
		IslandManager.unlock_flags.append(&"seen_welcome_letter")
	_on_feedback_emitted("Chào mừng bạn đến với %s — Ngày 1 bắt đầu!" % GameManager.farm_name)


func _on_bridge_repair_requested(bridge_key: StringName, spec: Dictionary) -> void:
	if _bridge_confirm_overlay.visible:
		return
	_pending_bridge_key = bridge_key
	_pending_bridge_travel_id = ""
	_pending_bridge_travel_name = ""
	_bridge_confirm_label.text = "Sửa %s" % String(spec.get("name", "Cầu gỗ"))

	for child in _bridge_cost_box.get_children():
		child.queue_free()

	var all_ok: bool = true
	var req_tier: int = int(spec.get("min_balloon_tier", 1))
	if req_tier > 1:
		var tier_ok: bool = IslandManager.balloon_tier >= req_tier
		if not tier_ok:
			all_ok = false
		var tier_lbl: Label = Label.new()
		tier_lbl.add_theme_font_size_override("font_size", 11)
		tier_lbl.text = "Khinh khí cầu: Cấp %d / %d" % [IslandManager.balloon_tier, req_tier]
		tier_lbl.add_theme_color_override("font_color", Color(0.20, 0.48, 0.26, 1.0) if tier_ok else Color(0.72, 0.22, 0.20, 1.0))
		_bridge_cost_box.add_child(tier_lbl)
	var ings: Dictionary = spec.get("ingredients", {}) as Dictionary
	for k in ings.keys():
		var ing_id: StringName = StringName(k)
		var need: int = int(ings[k])
		var have: int = InventoryManager.count_item(ing_id)
		var enough: bool = have >= need
		if not enough:
			all_ok = false
		var data: ItemData = InventoryManager.get_item_data(ing_id)
		var nm: String = data.display_name if data != null else String(ing_id)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.texture = data.icon if data != null else null
		icon_rect.custom_minimum_size = Vector2(14, 14)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon_rect)

		var lbl: Label = Label.new()
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "%s: %d / %d" % [nm, have, need]
		lbl.add_theme_color_override("font_color", Color(0.20, 0.48, 0.26, 1.0) if enough else Color(0.72, 0.22, 0.20, 1.0))
		row.add_child(lbl)
		_bridge_cost_box.add_child(row)

	var coin_need: int = int(spec.get("coins", 0))
	if coin_need > 0:
		var coin_ok: bool = InventoryManager.coins >= coin_need
		if not coin_ok:
			all_ok = false
		var coin_row: HBoxContainer = HBoxContainer.new()
		coin_row.add_theme_constant_override("separation", 5)
		var coin_icon: TextureRect = TextureRect.new()
		coin_icon.texture = COIN_ICON_TEX
		coin_icon.custom_minimum_size = Vector2(14, 14)
		coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin_row.add_child(coin_icon)
		var coin_lbl: Label = Label.new()
		coin_lbl.add_theme_font_size_override("font_size", 11)
		coin_lbl.text = "%d / %d" % [InventoryManager.coins, coin_need]
		coin_lbl.add_theme_color_override("font_color", Color(0.58, 0.36, 0.10, 1.0) if coin_ok else Color(0.72, 0.22, 0.20, 1.0))
		coin_row.add_child(coin_lbl)
		_bridge_cost_box.add_child(coin_row)

	_bridge_confirm_ok_btn.disabled = not all_ok
	_bridge_confirm_ok_btn.text = "Sửa cầu" if all_ok else "Chưa đủ"
	_bridge_confirm_overlay.visible = true
	GameManager.push_control_lock()


func _on_bridge_travel_requested(target_instance_id: String, dest_name: String) -> void:
	if _bridge_confirm_overlay.visible or _is_traveling or _is_sleeping:
		return
	_pending_bridge_key = &""
	_pending_bridge_travel_id = target_instance_id
	_pending_bridge_travel_name = dest_name
	_bridge_confirm_label.text = "Qua cầu sang %s?" % dest_name

	for child in _bridge_cost_box.get_children():
		child.queue_free()
	var hint_lbl: Label = Label.new()
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.38, 0.25, 0.2, 1.0))
	hint_lbl.text = "Bạn có thể đi qua cầu quay lại bất cứ lúc nào."
	_bridge_cost_box.add_child(hint_lbl)

	_bridge_confirm_ok_btn.disabled = false
	_bridge_confirm_ok_btn.text = "Đi qua"
	_bridge_confirm_overlay.visible = true
	GameManager.push_control_lock()


func _close_bridge_confirm() -> void:
	_pending_bridge_key = &""
	_pending_bridge_travel_id = ""
	_pending_bridge_travel_name = ""
	_pending_helper_action = ""
	_pending_cavern_exit = false
	if _bridge_confirm_overlay.visible:
		_bridge_confirm_overlay.visible = false
		GameManager.pop_control_lock()


func _on_helper_interact_requested() -> void:
	if _bridge_confirm_overlay.visible or _is_traveling or _is_sleeping:
		return
	_pending_bridge_key = &""
	_pending_bridge_travel_id = ""
	_pending_bridge_travel_name = ""

	for child in _bridge_cost_box.get_children():
		child.queue_free()

	var hired: bool = IslandManager.is_watering_helper_hired()
	var wage: int = IslandManager.get_watering_helper_daily_wage(TimeManager.current_weather)
	var is_rain: bool = TimeManager.current_weather == TimeManager.WeatherType.RAIN
	var is_snow: bool = TimeManager.current_weather == TimeManager.WeatherType.SNOW

	var desc: Label = Label.new()
	desc.add_theme_font_size_override("font_size", 10)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(240, 0)
	desc.add_theme_color_override("font_color", Color(0.32, 0.20, 0.16, 1.0))

	if not hired:
		_pending_helper_action = "hire"
		_bridge_confirm_label.text = "Thuê Tí Mây tưới cây?"
		var weather_note: String = " (Hôm nay thời tiết đặc biệt: %d Xu/ngày)" % wage if is_snow else " (có thể tăng giá vào thời tiết đặc biệt)"
		desc.text = "Tí Mây sẽ tự tìm ô đất đã xới để tưới mỗi 10–20 phút.\nPhí tự trừ mỗi sáng%s." % weather_note
		_bridge_cost_box.add_child(desc)

		var already_paid: bool = int(IslandManager.watering_helper_state.get("paid_day", 0)) >= TimeManager.day
		var can_afford: bool = already_paid or InventoryManager.coins >= wage
		var coin_row: HBoxContainer = HBoxContainer.new()
		coin_row.add_theme_constant_override("separation", 5)
		var coin_icon: TextureRect = TextureRect.new()
		coin_icon.texture = COIN_ICON_TEX
		coin_icon.custom_minimum_size = Vector2(14, 14)
		coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin_row.add_child(coin_icon)
		var coin_lbl: Label = Label.new()
		coin_lbl.add_theme_font_size_override("font_size", 11)
		coin_lbl.text = "Đã trả công hôm nay (0 Xu)" if already_paid else "%d / %d Xu" % [InventoryManager.coins, wage]
		coin_lbl.add_theme_color_override("font_color", Color(0.20, 0.48, 0.26, 1.0) if can_afford else Color(0.72, 0.22, 0.20, 1.0))
		coin_row.add_child(coin_lbl)
		_bridge_cost_box.add_child(coin_row)

		_bridge_confirm_ok_btn.disabled = not can_afford
		_bridge_confirm_ok_btn.text = "Thuê ngay" if can_afford else "Chưa đủ Xu"
	else:
		_pending_helper_action = "dismiss"
		_bridge_confirm_label.text = "Hợp đồng Tí Mây (%d Xu/ngày)" % wage
		if is_rain:
			desc.text = "\"Trời mưa rồi nhưng hợp đồng vẫn tính lương theo ngày nha, hihi~\"\nBạn có muốn dừng thuê từ ngày mai không?"
		else:
			desc.text = "Tí Mây đang tự tưới vườn mỗi 10–20 phút.\nBạn có muốn dừng thuê từ ngày mai không?"
		_bridge_cost_box.add_child(desc)
		_bridge_confirm_ok_btn.disabled = false
		_bridge_confirm_ok_btn.text = "Dừng thuê"

	_bridge_confirm_overlay.visible = true
	GameManager.push_control_lock()
	var helper_gift_btn: Button = Button.new()
	helper_gift_btn.text = "Tặng Quà / Tình Bạn Tí Mây (%d/5 Tim)" % IslandManager.get_npc_hearts(&"ti_may")
	helper_gift_btn.add_theme_font_size_override("font_size", 10)
	helper_gift_btn.pressed.connect(func() -> void:
		_close_bridge_confirm()
		if _visitor_ui != null:
			_visitor_ui.open_for_npc(&"ti_may")
	)
	_bridge_cost_box.add_child(helper_gift_btn)


func _on_bridge_confirm_ok() -> void:
	var key: StringName = _pending_bridge_key
	var travel_id: String = _pending_bridge_travel_id
	var travel_name: String = _pending_bridge_travel_name
	var helper_action: String = _pending_helper_action
	var cavern_exit: bool = _pending_cavern_exit
	_close_bridge_confirm()

	if cavern_exit:
		_execute_exit_cavern()
		return

	if helper_action == "hire":
		var h_res: Dictionary = IslandManager.hire_watering_helper(TimeManager.day, TimeManager.current_weather)
		var h_msg: String = String(h_res.get("message", ""))
		if bool(h_res.get("ok", false)):
			AudioManager.play_sfx(&"coin")
		else:
			AudioManager.play_sfx(&"error")
		var no_items: Array[StringName] = []
		_on_feedback_emitted(h_msg, no_items)
		return

	if helper_action == "dismiss":
		var d_res: Dictionary = IslandManager.dismiss_watering_helper()
		AudioManager.play_sfx(&"ui_click")
		var no_items: Array[StringName] = []
		_on_feedback_emitted(String(d_res.get("message", "")), no_items)
		return

	if not travel_id.is_empty():
		_cross_bridge_to(travel_id, travel_name)
		return

	if key == &"" or not (_current_island_node is HomeIsland):
		return
	var res: Dictionary = (_current_island_node as HomeIsland).complete_bridge_repair(key)
	_on_feedback_emitted(String(res.get("message", "")))


func _cross_bridge_to(target_instance_id: String, dest_name: String) -> void:
	if _is_traveling or _is_sleeping:
		return
	_is_traveling = true
	GameManager.push_control_lock()
	var t_out: Tween = create_tween()
	t_out.tween_property(_fade_overlay, "color:a", 1.0, 0.2)
	await t_out.finished

	var from_id: String = GameManager.current_island_id
	_load_island_instance(target_instance_id)
	if target_instance_id == IslandManager.HOME_INSTANCE_ID and _current_island_node is HomeIsland:
		if from_id == "home_west_workshop":
			(_current_island_node as HomeIsland).move_player_to_entry(&"west_bridge")
		elif from_id == "home_south_garden":
			(_current_island_node as HomeIsland).move_player_to_entry(&"south_bridge")

	var t_in: Tween = create_tween()
	t_in.tween_property(_fade_overlay, "color:a", 0.0, 0.22)
	await t_in.finished
	GameManager.pop_control_lock()
	_is_traveling = false
	_on_feedback_emitted("Đã tới %s!" % dest_name)


func _on_enter_cottage_requested() -> void:
	if _is_traveling or _is_sleeping:
		return
	_is_traveling = true
	GameManager.push_control_lock()
	AudioManager.play_sfx(&"ui_click")
	var t_out: Tween = create_tween()
	t_out.tween_property(_fade_overlay, "color:a", 1.0, 0.16)
	await t_out.finished
	_load_island_instance(IslandManager.COTTAGE_INSTANCE_ID)
	var t_in: Tween = create_tween()
	t_in.tween_property(_fade_overlay, "color:a", 0.0, 0.18)
	await t_in.finished
	GameManager.pop_control_lock()
	_is_traveling = false
	_on_feedback_emitted("Chào mừng về Ngôi Nhà Trên Mây!")


func _on_exit_cottage_requested() -> void:
	if _is_traveling or _is_sleeping:
		return
	_is_traveling = true
	GameManager.push_control_lock()
	AudioManager.play_sfx(&"ui_click")
	var t_out: Tween = create_tween()
	t_out.tween_property(_fade_overlay, "color:a", 1.0, 0.16)
	await t_out.finished
	_load_island_instance(IslandManager.HOME_INSTANCE_ID)
	if _current_island_node is HomeIsland:
		(_current_island_node as HomeIsland).move_player_to_entry(&"cottage_door")
	var t_in: Tween = create_tween()
	t_in.tween_property(_fade_overlay, "color:a", 0.0, 0.18)
	await t_in.finished
	GameManager.pop_control_lock()
	_is_traveling = false


func _on_cavern_floor_selected(floor_num: int) -> void:
	_enter_cavern_floor(floor_num, false)


func _on_cavern_descend_requested(next_floor: int) -> void:
	_enter_cavern_floor(next_floor, true)


func _enter_cavern_floor(floor_num: int, from_ladder: bool) -> void:
	if _is_traveling or _is_sleeping:
		return
	var chk: Dictionary = IslandManager.can_enter_cavern_floor(floor_num, from_ladder)
	if not bool(chk.get("ok", false)):
		_on_feedback_emitted(String(chk.get("reason", "Không thể xuống tầng này.")))
		return
	_is_traveling = true
	GameManager.push_control_lock()
	AudioManager.play_sfx(&"ui_click")
	var t_out: Tween = create_tween()
	t_out.tween_property(_fade_overlay, "color:a", 1.0, 0.16)
	await t_out.finished
	IslandManager.cavern_current_floor = floor_num
	_load_island_instance(IslandManager.CAVERN_INSTANCE_ID)
	var t_in: Tween = create_tween()
	t_in.tween_property(_fade_overlay, "color:a", 0.0, 0.18)
	await t_in.finished
	GameManager.pop_control_lock()
	_is_traveling = false
	_on_feedback_emitted("Đã bước vào Tháp Mây Cổ Đại — Tầng %d!" % floor_num)


func _on_exit_cavern_requested() -> void:
	if _bridge_confirm_overlay.visible or _is_traveling or _is_sleeping:
		return
	_pending_bridge_key = &""
	_pending_bridge_travel_id = ""
	_pending_bridge_travel_name = ""
	_pending_helper_action = ""
	_pending_cavern_exit = true
	_bridge_confirm_label.text = "Rời Tháp Mây Cổ Đại?"

	for child in _bridge_cost_box.get_children():
		child.queue_free()
	var hint_lbl: Label = Label.new()
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.38, 0.25, 0.2, 1.0))
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.text = "Dịch chuyển trở về Đảo Phía Nam an toàn.\nBạn giữ nguyên 100% vật phẩm đã thu thập."
	_bridge_cost_box.add_child(hint_lbl)

	_bridge_confirm_ok_btn.disabled = false
	_bridge_confirm_ok_btn.text = "Về Đảo"
	_bridge_confirm_overlay.visible = true
	GameManager.push_control_lock()


func _execute_exit_cavern() -> void:
	if _is_traveling or _is_sleeping:
		return
	_is_traveling = true
	GameManager.push_control_lock()
	AudioManager.play_sfx(&"ui_click")
	var t_out: Tween = create_tween()
	t_out.tween_property(_fade_overlay, "color:a", 1.0, 0.16)
	await t_out.finished
	_load_island_instance("home_south_garden")
	if _current_island_node is HomeExpansionIsland:
		(_current_island_node as HomeExpansionIsland).move_player_to_portal_entry()
	var t_in: Tween = create_tween()
	t_in.tween_property(_fade_overlay, "color:a", 0.0, 0.18)
	await t_in.finished
	GameManager.pop_control_lock()
	_is_traveling = false
	_on_feedback_emitted("Đã dịch chuyển trở về Đảo Phía Nam an toàn!")
