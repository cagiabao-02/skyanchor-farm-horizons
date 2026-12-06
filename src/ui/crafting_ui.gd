class_name CraftingUI
extends Control
## Unified cozy UI for Workbench, Furnace, and Upgrade Bench with ingredient
## availability display (with item icons) and confirmation dialog before consuming items.

signal feedback_emitted(message: String, item_ids: Array[StringName])

const BTN_TEX_NORMAL: Texture2D = preload("res://assets/ui/panels/button_wood_med.png")
const BTN_TEX_SELECTED: Texture2D = preload("res://assets/ui/panels/button_wood_light.png")
const PANEL_TEX_INNER: Texture2D = preload("res://assets/ui/panels/slot_wood_active.png")
const COIN_ICON_TEX: Texture2D = preload("res://assets/ui/icons/icon_coin.png")

@onready var _dimmer: ColorRect = $Dimmer
@onready var _panel: PanelContainer = $Center/Panel
@onready var _confirm_panel: PanelContainer = $ConfirmOverlay/ConfirmCenter/ConfirmPanel
@onready var _header_label: Label = $Center/Panel/VBox/TopBar/Header
@onready var _close_btn: Button = $Center/Panel/VBox/TopBar/CloseButton
@onready var _recipe_list: VBoxContainer = $Center/Panel/VBox/Body/LeftScroll/RecipeList
@onready var _right_panel: PanelContainer = $Center/Panel/VBox/Body/RightPanel
@onready var _detail_icon: TextureRect = $Center/Panel/VBox/Body/RightPanel/RightVBox/TitleRow/DetailIcon
@onready var _detail_name: Label = $Center/Panel/VBox/Body/RightPanel/RightVBox/TitleRow/DetailName
@onready var _detail_desc: Label = $Center/Panel/VBox/Body/RightPanel/RightVBox/DetailDesc
@onready var _ingredients_box: VBoxContainer = $Center/Panel/VBox/Body/RightPanel/RightVBox/IngredientsBox
@onready var _reason_label: Label = $Center/Panel/VBox/Body/RightPanel/RightVBox/ReasonLabel
@onready var _craft_btn: Button = $Center/Panel/VBox/Body/RightPanel/RightVBox/CraftButton
@onready var _confirm_overlay: ColorRect = $ConfirmOverlay
@onready var _confirm_icon: TextureRect = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ConfirmRow/ConfirmIcon
@onready var _confirm_label: Label = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ConfirmRow/ConfirmLabel
@onready var _confirm_ok_btn: Button = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ButtonsRow/ConfirmButton
@onready var _confirm_cancel_btn: Button = $ConfirmOverlay/ConfirmCenter/ConfirmPanel/ConfirmVBox/ButtonsRow/CancelButton

var _current_station: RecipeData.StationType = RecipeData.StationType.WORKBENCH
var _selected_recipe_id: StringName = &""
var _pending_recipe_id: StringName = &""
var _sb_row_normal: StyleBoxTexture = null
var _sb_row_selected: StyleBoxTexture = null


func _ready() -> void:
	visible = false
	_confirm_overlay.visible = false
	_sb_row_normal = _make_tex_box(BTN_TEX_NORMAL, 6.0, 5.0)
	_sb_row_selected = _make_tex_box(BTN_TEX_SELECTED, 6.0, 5.0)
	_right_panel.add_theme_stylebox_override("panel", _make_tex_box(PANEL_TEX_INNER, 5.0, 5.0))

	_close_btn.pressed.connect(close_station)
	gui_input.connect(_on_backdrop_gui_input)
	_dimmer.gui_input.connect(_on_backdrop_gui_input)
	_confirm_overlay.gui_input.connect(_on_confirm_backdrop_gui_input)
	_craft_btn.pressed.connect(_on_craft_button_pressed)
	_confirm_ok_btn.pressed.connect(_on_confirm_craft_pressed)
	_confirm_cancel_btn.pressed.connect(_close_confirm)

	InventoryManager.inventory_changed.connect(_refresh_if_open)
	InventoryManager.coins_changed.connect(func(_c: int) -> void: _refresh_if_open())


func _make_tex_box(tex: Texture2D, margin_h: float, margin_v: float) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin_h
	sb.texture_margin_top = margin_v
	sb.texture_margin_right = margin_h
	sb.texture_margin_bottom = margin_v + 1.0
	sb.content_margin_left = 6.0
	sb.content_margin_top = 4.0
	sb.content_margin_right = 6.0
	sb.content_margin_bottom = 4.0
	return sb


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if not visible or _confirm_overlay.visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _panel.get_global_rect().has_point(mb.global_position):
			close_station()
			get_viewport().set_input_as_handled()


func _on_confirm_backdrop_gui_input(event: InputEvent) -> void:
	if not _confirm_overlay.visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _confirm_panel.get_global_rect().has_point(mb.global_position):
			_close_confirm()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _confirm_overlay.visible and event.is_action_pressed("pause"):
		_close_confirm()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("toggle_inventory"):
		close_station()
		get_viewport().set_input_as_handled()


func open_station(station: RecipeData.StationType) -> void:
	_current_station = station
	_close_confirm()
	var recipes: Array[RecipeData] = InventoryManager.get_recipes_for_station(station)
	_selected_recipe_id = recipes[0].recipe_id if not recipes.is_empty() else &""
	if not visible:
		visible = true
		GameManager.push_control_lock()
	_refresh()


func close_station() -> void:
	_close_confirm()
	if not visible:
		return
	visible = false
	GameManager.pop_control_lock()


func _close_confirm() -> void:
	_pending_recipe_id = &""
	if _confirm_overlay != null:
		_confirm_overlay.visible = false


func _refresh_if_open() -> void:
	if visible:
		_refresh()


func _get_recipe_icon(recipe: RecipeData) -> Texture2D:
	if recipe == null:
		return null
	if recipe.icon != null:
		return recipe.icon
	if recipe.output_item_id != &"":
		var out_data: ItemData = InventoryManager.get_item_data(recipe.output_item_id)
		if out_data != null:
			return out_data.icon
	return null


func _get_station_title() -> String:
	match _current_station:
		RecipeData.StationType.WORKBENCH:
			return "Bàn chế tạo"
		RecipeData.StationType.FURNACE:
			return "Lò nung quặng"
		RecipeData.StationType.UPGRADE_BENCH:
			return "Bàn nâng cấp"
		RecipeData.StationType.CAMPFIRE:
			return "Lửa trại — Nấu ăn"
		RecipeData.StationType.KITCHEN:
			return "Bếp Nhà Trên Mây — Nấu ăn"
		_:
			return "Xưởng chế tạo"


func _get_action_verb() -> String:
	match _current_station:
		RecipeData.StationType.FURNACE:
			return "Nung ngay"
		RecipeData.StationType.UPGRADE_BENCH:
			return "Nâng cấp"
		RecipeData.StationType.CAMPFIRE, RecipeData.StationType.KITCHEN:
			return "Nấu ngay"
		_:
			return "Chế tạo"


func _refresh() -> void:
	_header_label.text = "%s • %d Xu • Khí cầu Cấp %d" % [
		_get_station_title(),
		InventoryManager.coins,
		IslandManager.balloon_tier,
	]

	var recipes: Array[RecipeData] = InventoryManager.get_recipes_for_station(_current_station)
	if InventoryManager.get_recipe_data(_selected_recipe_id) == null and not recipes.is_empty():
		_selected_recipe_id = recipes[0].recipe_id

	for child in _recipe_list.get_children():
		child.queue_free()

	for recipe in recipes:
		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = recipe.display_name
		btn.icon = _get_recipe_icon(recipe)
		btn.expand_icon = false
		btn.add_theme_font_size_override("font_size", 10)
		btn.custom_minimum_size = Vector2(164, 24)
		var is_sel: bool = (recipe.recipe_id == _selected_recipe_id)
		var sb: StyleBoxTexture = _sb_row_selected if is_sel else _sb_row_normal
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", _sb_row_selected)
		btn.add_theme_stylebox_override("pressed", _sb_row_selected)
		btn.pressed.connect(_on_recipe_selected.bind(recipe.recipe_id))
		_recipe_list.add_child(btn)

	_refresh_detail()


func _on_recipe_selected(recipe_id: StringName) -> void:
	_selected_recipe_id = recipe_id
	_refresh()


func _refresh_detail() -> void:
	for child in _ingredients_box.get_children():
		child.queue_free()

	var recipe: RecipeData = InventoryManager.get_recipe_data(_selected_recipe_id)
	if recipe == null:
		_detail_icon.texture = null
		_detail_name.text = "Chưa có công thức"
		_detail_desc.text = ""
		_reason_label.text = ""
		_craft_btn.disabled = true
		return

	_detail_icon.texture = _get_recipe_icon(recipe)
	var out_data: ItemData = InventoryManager.get_item_data(recipe.output_item_id) if recipe.output_item_id != &"" else null
	if out_data != null and out_data.energy_restore > 0:
		_detail_name.text = "%s (+%d NL)" % [recipe.display_name, out_data.energy_restore]
	else:
		_detail_name.text = recipe.display_name
	_detail_desc.text = recipe.description

	for ing_key in recipe.ingredients.keys():
		var ing_id: StringName = StringName(ing_key)
		var need: int = int(recipe.ingredients[ing_key])
		var have: int = InventoryManager.count_item(ing_id)
		var ing_data: ItemData = InventoryManager.get_item_data(ing_id)
		var ing_name: String = ing_data.display_name if ing_data != null else String(ing_id)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)

		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.texture = ing_data.icon if ing_data != null else null
		icon_rect.custom_minimum_size = Vector2(14, 14)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon_rect)

		var lbl: Label = Label.new()
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "%s: %d / %d" % [ing_name, have, need]
		var enough: bool = have >= need
		lbl.add_theme_color_override("font_color", Color(0.20, 0.48, 0.26, 1.0) if enough else Color(0.72, 0.22, 0.20, 1.0))
		row.add_child(lbl)

		_ingredients_box.add_child(row)

	if recipe.coin_cost > 0:
		var coin_row: HBoxContainer = HBoxContainer.new()
		coin_row.add_theme_constant_override("separation", 4)
		var c_icon: TextureRect = TextureRect.new()
		c_icon.texture = COIN_ICON_TEX
		c_icon.custom_minimum_size = Vector2(14, 14)
		c_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin_row.add_child(c_icon)
		var coin_lbl: Label = Label.new()
		coin_lbl.add_theme_font_size_override("font_size", 11)
		coin_lbl.text = "%d / %d" % [InventoryManager.coins, recipe.coin_cost]
		var coin_ok: bool = InventoryManager.coins >= recipe.coin_cost
		coin_lbl.add_theme_color_override("font_color", Color(0.58, 0.36, 0.10, 1.0) if coin_ok else Color(0.72, 0.22, 0.20, 1.0))
		coin_row.add_child(coin_lbl)
		_ingredients_box.add_child(coin_row)

	var check: Dictionary = InventoryManager.can_craft_recipe(recipe, IslandManager.balloon_tier)
	var allowed: bool = bool(check.get("allowed", false))
	_craft_btn.disabled = not allowed
	_craft_btn.text = _get_action_verb()
	_reason_label.text = "" if allowed else String(check.get("reason", ""))


func _on_craft_button_pressed() -> void:
	var recipe: RecipeData = InventoryManager.get_recipe_data(_selected_recipe_id)
	if recipe == null:
		return
	var check: Dictionary = InventoryManager.can_craft_recipe(recipe, IslandManager.balloon_tier)
	if not bool(check.get("allowed", false)):
		_refresh_detail()
		return

	_pending_recipe_id = recipe.recipe_id
	_confirm_icon.texture = _get_recipe_icon(recipe)
	_confirm_label.text = "%s %s?" % [_get_action_verb(), recipe.display_name]
	_confirm_ok_btn.text = "Xác nhận"
	_confirm_overlay.visible = true


func _on_confirm_craft_pressed() -> void:
	var r_id: StringName = _pending_recipe_id
	_close_confirm()
	if r_id == &"":
		return

	var res: Dictionary = InventoryManager.craft_recipe(r_id, IslandManager.balloon_tier)
	var msg: String = String(res.get("message", ""))
	if bool(res.get("ok", false)):
		var craft_sfx: StringName = &"craft_wood"
		if _current_station == RecipeData.StationType.FURNACE:
			craft_sfx = &"smelt_furnace"
		elif _current_station == RecipeData.StationType.UPGRADE_BENCH:
			craft_sfx = &"upgrade_anvil"
		elif _current_station == RecipeData.StationType.CAMPFIRE:
			craft_sfx = &"cook_campfire"
		AudioManager.play_sfx(craft_sfx)
		var new_balloon: int = int(res.get("upgrade_balloon_tier", 0))
		if new_balloon > IslandManager.balloon_tier:
			IslandManager.balloon_tier = new_balloon
		var out_id: StringName = StringName(res.get("output_item_id", &""))
		var items: Array[StringName] = []
		if out_id != &"":
			items.append(out_id)
		feedback_emitted.emit(msg, items)
	else:
		AudioManager.play_sfx(&"error")
		var no_items: Array[StringName] = []
		feedback_emitted.emit(msg, no_items)
	_refresh()
