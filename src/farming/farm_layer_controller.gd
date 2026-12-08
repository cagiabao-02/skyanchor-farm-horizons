class_name FarmLayerController
extends Node2D
## Manages tilled soil, watering, planting, daily crop growth, and harvesting on an island.

const DIRT_TEXTURE: Texture2D = preload("res://assets/tilesets/tilled_dirt.png")
const CROPS_DRY_TEX: Texture2D = preload("res://assets/sprites/crops/farming_plants_v2.png")
const CROPS_WET_TEX: Texture2D = preload("res://assets/sprites/crops/farming_plants_v2_watered.png")

const DRY_SOIL_SOURCE_ID: int = 0
const WET_SOIL_SOURCE_ID: int = 1
const SOIL_ATLAS_COORD: Vector2i = Vector2i(1, 1)

var farmable_rect: Rect2i = Rect2i(6, 5, 8, 6)
var extra_farmable_rects: Array[Rect2i] = []
var plots: Dictionary = {} # Vector2i -> FarmPlotData

var _soil_layer: TileMapLayer = null
var _entities_parent: Node2D = null
var _crop_sprites: Dictionary = {} # Vector2i -> Sprite2D
var _bob_time: float = 0.0
var _blocked_checker: Callable = Callable()


func setup(soil_layer: TileMapLayer, entities_parent: Node2D, area: Rect2i, is_blocked_fn: Callable = Callable()) -> void:
	_soil_layer = soil_layer
	_entities_parent = entities_parent
	farmable_rect = area
	_blocked_checker = is_blocked_fn
	_configure_soil_tileset()
	if not TimeManager.day_started.is_connected(_on_day_started):
		TimeManager.day_started.connect(_on_day_started)


func _process(delta: float) -> void:
	_bob_time += delta
	for cell in _crop_sprites.keys():
		var plot: FarmPlotData = plots.get(cell, null) as FarmPlotData
		if plot == null or not plot.has_crop():
			continue
		var crop_data: CropData = InventoryManager.get_crop_data(plot.crop_id)
		if plot.is_mature(crop_data):
			var spr: Sprite2D = _crop_sprites[cell] as Sprite2D
			if spr != null:
				var pulse: float = 1.0 + sin(_bob_time * 5.0 + float(cell.x)) * 0.05
				spr.scale = Vector2(pulse, pulse)


func _configure_soil_tileset() -> void:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)

	# Source 0: dry tilled dirt
	var dry_src: TileSetAtlasSource = TileSetAtlasSource.new()
	dry_src.texture = DIRT_TEXTURE
	dry_src.texture_region_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	dry_src.create_tile(SOIL_ATLAS_COORD)
	ts.add_source(dry_src, DRY_SOIL_SOURCE_ID)

	# Source 1: watered tilled dirt (visibly darker moist soil)
	var wet_src: TileSetAtlasSource = TileSetAtlasSource.new()
	wet_src.texture = DIRT_TEXTURE
	wet_src.texture_region_size = Vector2i(GridConstants.TILE_SIZE, GridConstants.TILE_SIZE)
	wet_src.create_tile(SOIL_ATLAS_COORD)
	var wet_data: TileData = wet_src.get_tile_data(SOIL_ATLAS_COORD, 0)
	if wet_data != null:
		wet_data.modulate = Color(0.66, 0.50, 0.40, 1.0)
	ts.add_source(wet_src, WET_SOIL_SOURCE_ID)

	_soil_layer.tile_set = ts
	_soil_layer.clear()


func is_cell_farmable(cell: Vector2i) -> bool:
	if farmable_rect.has_point(cell):
		return true
	for r in extra_farmable_rects:
		if r.has_point(cell):
			return true
	return false


func add_farmable_rect(rect: Rect2i) -> void:
	if not extra_farmable_rects.has(rect):
		extra_farmable_rects.append(rect)


func get_plot(cell: Vector2i) -> FarmPlotData:
	return plots.get(cell, null) as FarmPlotData


func export_plots_dict() -> Dictionary:
	var out: Dictionary = {}
	for cell in plots.keys():
		var plot: FarmPlotData = plots[cell] as FarmPlotData
		if plot != null and plot.tilled:
			var key: String = "%d,%d" % [cell.x, cell.y]
			out[key] = plot.to_dict()
	return out


func import_plots_dict(data: Dictionary) -> void:
	for cell in _crop_sprites.keys():
		_remove_crop_sprite(cell)
	plots.clear()
	_soil_layer.clear()

	for key in data.keys():
		var parts: PackedStringArray = String(key).split(",")
		if parts.size() != 2:
			continue
		var cell: Vector2i = Vector2i(int(parts[0]), int(parts[1]))
		var entry: Variant = data[key]
		if entry is Dictionary:
			plots[cell] = FarmPlotData.from_dict(entry as Dictionary)
			_refresh_cell_visual(cell)


func has_mature_crop(cell: Vector2i) -> bool:
	var plot: FarmPlotData = get_plot(cell)
	if plot == null or not plot.has_crop():
		return false
	return plot.is_mature(InventoryManager.get_crop_data(plot.crop_id))


func try_till(cell: Vector2i) -> Dictionary:
	if not is_cell_farmable(cell):
		return { "ok": false, "message": "Ô này không thuộc khu đất trồng." }
	if _blocked_checker.is_valid() and bool(_blocked_checker.call(cell)):
		return { "ok": false, "message": "Ô này đang có vật phẩm hoặc vật cản phía trên." }
	var plot: FarmPlotData = get_plot(cell)
	if plot != null and plot.tilled:
		return { "ok": false, "message": "Ô đất này đã được xới rồi." }
	if plot == null:
		plot = FarmPlotData.new()
		plots[cell] = plot
	plot.tilled = true
	if TimeManager.current_weather == TimeManager.WeatherType.RAIN:
		plot.watered = true
	_refresh_cell_visual(cell)
	return { "ok": true, "message": "Đã xới đất!" }


func try_untill(cell: Vector2i) -> Dictionary:
	var plot: FarmPlotData = get_plot(cell)
	if plot == null or not plot.tilled:
		return { "ok": false, "had_crop": false, "message": "" }
	var had_crop: bool = plot.has_crop()
	plots.erase(cell)
	_refresh_cell_visual(cell)
	var msg: String = "Đã phá cây trồng và trả về mặt cỏ." if had_crop else "Đã san phẳng ô đất về mặt cỏ."
	return { "ok": true, "had_crop": had_crop, "message": msg }


func try_water(cell: Vector2i) -> Dictionary:
	var plot: FarmPlotData = get_plot(cell)
	if plot == null or not plot.tilled:
		return { "ok": false, "message": "Hãy xới đất trước khi tưới." }
	if plot.watered:
		return { "ok": false, "message": "Ô đất này hôm nay đã tưới rồi." }
	plot.watered = true
	_refresh_cell_visual(cell)
	return { "ok": true, "message": "Đã tưới nước!" }


func try_plant(cell: Vector2i, seed_item_id: StringName, slot_index: int) -> Dictionary:
	var item_data: ItemData = InventoryManager.get_item_data(seed_item_id)
	if item_data == null or item_data.category != ItemData.ItemCategory.SEED or item_data.crop_id == &"":
		return { "ok": false, "message": "Vật phẩm không phải hạt giống." }

	var plot: FarmPlotData = get_plot(cell)
	if plot == null or not plot.tilled:
		return { "ok": false, "message": "Hãy dùng cuốc đất xới ô này trước." }
	if plot.has_crop():
		return { "ok": false, "message": "Ô này đã trồng cây rồi." }

	var crop_data: CropData = InventoryManager.get_crop_data(item_data.crop_id)
	if crop_data == null:
		return { "ok": false, "message": "Không tìm thấy dữ liệu cây trồng." }

	if not InventoryManager.consume_from_slot(slot_index, 1):
		return { "ok": false, "message": "Hết hạt giống." }

	plot.plant(crop_data.crop_id)
	_refresh_cell_visual(cell)
	return { "ok": true, "message": "Đã gieo %s!" % crop_data.display_name }


func try_harvest(cell: Vector2i) -> Dictionary:
	var plot: FarmPlotData = get_plot(cell)
	if plot == null or not plot.has_crop():
		return { "ok": false, "message": "" }

	var crop_data: CropData = InventoryManager.get_crop_data(plot.crop_id)
	if crop_data == null or not plot.is_mature(crop_data):
		return { "ok": false, "message": "Cây chưa chín để thu hoạch." }

	var yield_count: int = randi_range(crop_data.harvest_min, crop_data.harvest_max)
	var is_sat_favored: bool = IslandManager != null and IslandManager.is_season_crop_favored_by_satellite(crop_data.favored_season)
	var is_favored: bool = (crop_data.favored_season >= 0 and crop_data.favored_season == int(TimeManager.get_season())) or is_sat_favored
	if is_favored:
		yield_count += 1
	if IslandManager != null and IslandManager.get_lantern_harvest_bonus_chance() > 0.0:
		if randf() < IslandManager.get_lantern_harvest_bonus_chance():
			yield_count += 1
	if not InventoryManager.can_add_item(crop_data.harvest_item_id, yield_count):
		InventoryManager.inventory_full.emit(crop_data.harvest_item_id)
		return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước khi thu hoạch." }

	InventoryManager.add_item(crop_data.harvest_item_id, yield_count)
	var qm_harv: Node = get_node_or_null("/root/QuestManager")
	if qm_harv != null:
		qm_harv.call("record_action", "harvested", yield_count)
	plot.clear_crop()
	_refresh_cell_visual(cell)
	var bonus_tag: String = " (Thưởng mùa %s!)" % TimeManager.get_season_name() if is_favored else ""
	return {
		"ok": true,
		"message": "Thu hoạch +%d %s!%s" % [yield_count, crop_data.display_name, bonus_tag],
		"item_id": crop_data.harvest_item_id,
	}


func get_cell_prompt(cell: Vector2i) -> String:
	var plot: FarmPlotData = get_plot(cell)
	if plot == null or not plot.has_crop():
		return ""
	var crop_data: CropData = InventoryManager.get_crop_data(plot.crop_id)
	if crop_data == null:
		return ""
	if plot.is_mature(crop_data):
		return "[Chuột phải] Thu hoạch %s" % crop_data.display_name
	var water_status: String = "Đã tưới" if plot.watered else "Chưa tưới"
	return "%s (GĐ %d/%d • %s)" % [
		crop_data.display_name,
		plot.stage + 1,
		crop_data.get_max_stage() + 1,
		water_status,
	]


func _on_day_started(_new_day: int) -> void:
	var is_raining: bool = TimeManager.current_weather == TimeManager.WeatherType.RAIN
	for cell in plots.keys().duplicate():
		var plot: FarmPlotData = plots[cell] as FarmPlotData
		if plot == null:
			plots.erase(cell)
			continue
		var crop_data: CropData = InventoryManager.get_crop_data(plot.crop_id) if plot.has_crop() else null
		var was_watered: bool = plot.watered
		plot.advance_day(crop_data)
		if was_watered and plot.has_crop() and crop_data != null and not plot.is_mature(crop_data) and IslandManager != null and IslandManager.get_altitude_sun_growth_bonus_chance() > 0.0:
			var sun_rng: RandomNumberGenerator = RandomNumberGenerator.new()
			sun_rng.seed = int(TimeManager.day * 5413 + cell.x * 97 + cell.y * 53)
			if sun_rng.randf() < IslandManager.get_altitude_sun_growth_bonus_chance():
				plot.watered = true
				plot.advance_day(crop_data)
		if not plot.tilled:
			plots.erase(cell)
			_refresh_cell_visual(cell)
			continue
		if is_raining and plot.tilled:
			plot.watered = true
		elif plot.tilled and IslandManager != null and IslandManager.get_overnight_mist_moisture_chance() > 0.0:
			var mist_rng: RandomNumberGenerator = RandomNumberGenerator.new()
			mist_rng.seed = int(TimeManager.day * 7919 + cell.x * 131 + cell.y * 37)
			if mist_rng.randf() < IslandManager.get_overnight_mist_moisture_chance():
				plot.watered = true
		_refresh_cell_visual(cell)


func _refresh_cell_visual(cell: Vector2i) -> void:
	var plot: FarmPlotData = get_plot(cell)
	if plot == null or not plot.tilled:
		_soil_layer.erase_cell(cell)
		_remove_crop_sprite(cell)
		return

	var src_id: int = WET_SOIL_SOURCE_ID if plot.watered else DRY_SOIL_SOURCE_ID
	_soil_layer.set_cell(cell, src_id, SOIL_ATLAS_COORD)

	if not plot.has_crop():
		_remove_crop_sprite(cell)
		return

	var crop_data: CropData = InventoryManager.get_crop_data(plot.crop_id)
	if crop_data == null:
		_remove_crop_sprite(cell)
		return

	var spr: Sprite2D = _crop_sprites.get(cell, null) as Sprite2D
	if spr == null:
		spr = Sprite2D.new()
		spr.region_enabled = true
		spr.position = GridConstants.cell_to_world_center(cell)
		spr.offset = Vector2(0, -2)
		_entities_parent.add_child(spr)
		_crop_sprites[cell] = spr

	var col: int = crop_data.get_column_for_stage(plot.stage)
	spr.texture = CROPS_WET_TEX if plot.watered else CROPS_DRY_TEX
	spr.region_rect = Rect2(
		float(col * GridConstants.TILE_SIZE),
		float(crop_data.sheet_row * GridConstants.TILE_SIZE),
		float(GridConstants.TILE_SIZE),
		float(GridConstants.TILE_SIZE)
	)
	if not plot.is_mature(crop_data):
		spr.scale = Vector2.ONE


func _remove_crop_sprite(cell: Vector2i) -> void:
	if _crop_sprites.has(cell):
		var spr: Sprite2D = _crop_sprites[cell] as Sprite2D
		if is_instance_valid(spr):
			spr.queue_free()
		_crop_sprites.erase(cell)
