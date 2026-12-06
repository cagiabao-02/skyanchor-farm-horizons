class_name ResourceNode
extends StaticBody2D
## Harvestable tree (-> stump -> depleted), rock, ore, crystal, or loot chest.
## Persists hp, stump, and depleted state directly into IslandInstance.node_states[marker_id].

signal state_changed(marker_id: String, hp: int, depleted: bool, is_stump: bool)
signal feedback_requested(message: String, world_pos: Vector2, accent_color: Color, item_ids: Array[StringName])

const PROPS_TEXTURE: Texture2D = preload("res://assets/sprites/resources/grass_biome_props.png")
const SMALL_STONE_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/rock_stone_1.png")
const SMALL_IRON_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_iron.png")
const SMALL_COAL_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_coal.png")
const SMALL_GOLD_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/ore_node_gold.png")
const SMALL_CRYSTAL_TEX: Texture2D = preload("res://assets/sprites/resources/nodes/node_crystal_amethyst.png")
const STUMP_REGION: Rect2 = Rect2(64, 32, 16, 16)

enum NodeKind {
	TREE,
	STONE,
	LARGE_STONE,
	IRON_ORE,
	LARGE_IRON_ORE,
	COAL_ORE,
	LARGE_COAL_ORE,
	CRYSTAL,
	LARGE_CRYSTAL,
	MUSHROOM,
	CHEST,
	GOLD_ORE,
	LARGE_GOLD_ORE,
}

var marker_id: String = ""
var node_kind: NodeKind = NodeKind.TREE
var display_name: String = "Tài nguyên"
var max_hp: int = 3
var hp: int = 3
var is_stump: bool = false
var required_tool_id: StringName = &"tool_axe"
var required_tool_tier: int = 1
var drop_item_id: StringName = &"material_wood"
var drop_min: int = 2
var drop_max: int = 3
var hit_color: Color = Color(0.86, 0.68, 0.42)
var loot_coins: int = 0
var bonus_item_id: StringName = &""
var bonus_count: int = 0

var _sprite: Sprite2D = null
var _shake_timer: float = 0.0
var _base_sprite_pos: Vector2 = Vector2.ZERO
var _collision_size: Vector2 = Vector2(12, 10)


func _ready() -> void:
	add_to_group("resource_node")


func setup_visual(tex: Texture2D, region: Rect2, sprite_offset: Vector2, col_size: Vector2) -> void:
	_collision_size = col_size
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	if region.size != Vector2.ZERO:
		_sprite.region_enabled = true
		_sprite.region_rect = region
	_sprite.offset = sprite_offset
	add_child(_sprite)
	_base_sprite_pos = _sprite.position

	var col: CollisionShape2D = CollisionShape2D.new()
	var shp: RectangleShape2D = RectangleShape2D.new()
	shp.size = col_size
	col.shape = shp
	col.position = Vector2(0, -2)
	add_child(col)


func covers_cell(cell: Vector2i) -> bool:
	var my_cell: Vector2i = GridConstants.world_to_cell(position)
	if cell == my_cell:
		return true
	# Large boulders / ore veins (> 16px wide) encroach into left/right neighbor tiles
	if not is_stump and (_collision_size.x > float(GridConstants.TILE_SIZE) or node_kind in [
		NodeKind.LARGE_STONE,
		NodeKind.LARGE_IRON_ORE,
		NodeKind.LARGE_COAL_ORE,
		NodeKind.LARGE_GOLD_ORE,
		NodeKind.LARGE_CRYSTAL,
	]):
		if cell.y == my_cell.y and absi(cell.x - my_cell.x) <= 1:
			return true
	return false


func convert_to_stump(saved_hp: int = 2) -> void:
	is_stump = true
	max_hp = 2
	hp = clampi(saved_hp, 1, max_hp)
	if node_kind == NodeKind.LARGE_STONE:
		display_name = "Đá vỡ nhỏ"
		drop_item_id = &"material_stone"
		drop_min = 1
		drop_max = 2
		if _sprite != null:
			_sprite.texture = SMALL_STONE_TEX
			_sprite.region_enabled = false
			_sprite.offset = Vector2(0, -3)
	elif node_kind == NodeKind.LARGE_IRON_ORE:
		display_name = "Mảnh quặng sắt nhỏ"
		drop_item_id = &"ore_iron"
		drop_min = 1
		drop_max = 2
		if _sprite != null:
			_sprite.texture = SMALL_IRON_TEX
			_sprite.region_enabled = false
			_sprite.offset = Vector2(0, -3)
	elif node_kind == NodeKind.LARGE_COAL_ORE:
		display_name = "Mỏ than nhỏ"
		drop_item_id = &"ore_coal"
		drop_min = 1
		drop_max = 2
		if _sprite != null:
			_sprite.texture = SMALL_COAL_TEX
			_sprite.region_enabled = false
			_sprite.offset = Vector2(0, -3)
	elif node_kind == NodeKind.LARGE_GOLD_ORE:
		display_name = "Mảnh quặng vàng nhỏ"
		drop_item_id = &"ore_gold"
		drop_min = 1
		drop_max = 1
		if _sprite != null:
			_sprite.texture = SMALL_GOLD_TEX
			_sprite.region_enabled = false
			_sprite.offset = Vector2(0, -3)
	elif node_kind == NodeKind.LARGE_CRYSTAL:
		display_name = "Cụm tinh thể nhỏ"
		drop_item_id = &"crystal_amethyst"
		drop_min = 1
		drop_max = 2
		if _sprite != null:
			_sprite.texture = SMALL_CRYSTAL_TEX
			_sprite.region_enabled = false
			_sprite.offset = Vector2(0, -3)
	else:
		display_name = "Gốc cây sồi"
		drop_item_id = &"material_wood"
		drop_min = 1
		drop_max = 1
		if _sprite != null:
			_sprite.texture = PROPS_TEXTURE
			_sprite.region_enabled = true
			_sprite.region_rect = STUMP_REGION
			_sprite.offset = Vector2(0, -4)


func _process(delta: float) -> void:
	if _shake_timer > 0.0 and _sprite != null:
		_shake_timer -= delta
		var audio: Node = get_node_or_null("/root/AudioManager")
		var reduced: bool = audio != null and bool(audio.get("reduce_screen_shake"))
		if _shake_timer <= 0.0 or reduced:
			_sprite.position = _base_sprite_pos
		else:
			_sprite.position = _base_sprite_pos + Vector2(randf_range(-1.5, 1.5), 0.0)


func get_cell() -> Vector2i:
	return GridConstants.world_to_cell(global_position)


func is_right_click_harvestable() -> bool:
	return node_kind == NodeKind.CHEST or node_kind == NodeKind.MUSHROOM


func get_hover_prompt() -> String:
	if node_kind == NodeKind.CHEST:
		return "[Chuột phải] Mở %s" % display_name
	if node_kind == NodeKind.MUSHROOM:
		return "[Chuột phải] Hái %s" % display_name
	var tool_label: String = "Rìu" if required_tool_id == &"tool_axe" else "Cuốc chim"
	return "%s (%d/%d • Dùng %s)" % [display_name, hp, max_hp, tool_label]


func hit_by_tool(tool_id: StringName, tool_tier: int) -> Dictionary:
	if is_right_click_harvestable():
		var verb: String = "mở rương" if node_kind == NodeKind.CHEST else "hái nấm"
		return { "ok": false, "message": "Hãy Click chuột phải để %s." % verb }
	if tool_id != required_tool_id:
		var need: String = "Rìu" if required_tool_id == &"tool_axe" else "Cuốc chim"
		return { "ok": false, "message": "Cần dùng %s để khai thác %s." % [need, display_name] }
	if tool_tier < required_tool_tier:
		return { "ok": false, "message": "Công cụ cần Cấp %d trở lên để khai thác %s." % [required_tool_tier, display_name] }

	_shake_timer = 0.16
	var audio_hit: Node = get_node_or_null("/root/AudioManager")
	if audio_hit != null:
		var hit_sfx: StringName = &"chop_wood" if required_tool_id == &"tool_axe" else &"mine_stone"
		audio_hit.call("play_sfx", hit_sfx)
	var dmg: int = maxi(1, tool_tier)
	if hp > dmg:
		hp -= dmg
		state_changed.emit(marker_id, hp, false, is_stump)
		var no_items: Array[StringName] = []
		feedback_requested.emit("%s (%d/%d)" % [display_name, hp, max_hp], global_position, hit_color, no_items)
		return { "ok": true, "depleted": false, "message": "" }

	# Final hit: check bag space BEFORE granting drop (GDD Invariant #3)
	var qty: int = randi_range(drop_min, drop_max)
	var im_b: Node = get_node_or_null("/root/IslandManager")
	if im_b != null and im_b.has_method("get_bountiful_bonus_chance"):
		var b_chance: float = float(im_b.call("get_bountiful_bonus_chance"))
		if b_chance > 0.0 and randf() < b_chance:
			qty += 1
	if not InventoryManager.can_add_item(drop_item_id, qty):
		InventoryManager.inventory_full.emit(drop_item_id)
		return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ hoặc về đảo chính." }

	InventoryManager.add_item(drop_item_id, qty)
	var qm_res: Node = get_node_or_null("/root/QuestManager")
	if qm_res != null:
		qm_res.call("record_action", "chopped" if required_tool_id == &"tool_axe" else "mined", 1)
	var audio_drop: Node = get_node_or_null("/root/AudioManager")
	if audio_drop != null:
		audio_drop.call("play_sfx", &"pickup")
	var item_data: ItemData = InventoryManager.get_item_data(drop_item_id)
	var item_name: String = item_data.display_name if item_data != null else String(drop_item_id)
	var gained_items: Array[StringName] = [drop_item_id]

	# P15: Ancient Ruins Wind-Conduit Synergy (+30% bonus rare ore / ancient relic when mining on visiting islands)
	var ruins_bonus_text: String = ""
	if required_tool_id == &"tool_pickaxe":
		var ism_r: Node = get_node_or_null("/root/IslandManager")
		var gm_r: Node = get_node_or_null("/root/GameManager")
		var on_visiting: bool = gm_r != null and String(gm_r.get("current_island_id")) != "home"
		if on_visiting and ism_r != null and ism_r.has_method("get_ruins_mining_bonus_chance"):
			var r_chance: float = float(ism_r.call("get_ruins_mining_bonus_chance"))
			if r_chance > 0.0 and randf() < r_chance:
				var r_roll: float = randf()
				var r_item: StringName = &"rare_ancient_relic" if r_roll < 0.35 else (&"ore_gold" if r_roll < 0.70 else &"ore_iron")
				if InventoryManager.can_add_item(r_item, 1):
					InventoryManager.add_item(r_item, 1)
					gained_items.append(r_item)
					var rd: ItemData = InventoryManager.get_item_data(r_item)
					var rnm: String = rd.display_name if rd != null else String(r_item)
					ruins_bonus_text = " +1 %s (Mạch Cổ Vật!)" % rnm

	# 2-stage nodes: Full tree -> stump; Large stone/iron/crystal -> cracked smaller remnant
	if not is_stump and (
		node_kind == NodeKind.TREE
		or node_kind == NodeKind.LARGE_STONE
		or node_kind == NodeKind.LARGE_IRON_ORE
		or node_kind == NodeKind.LARGE_COAL_ORE
		or node_kind == NodeKind.LARGE_GOLD_ORE
		or node_kind == NodeKind.LARGE_CRYSTAL
	):
		var bonus_stick: bool = false
		if node_kind == NodeKind.TREE and InventoryManager.can_add_item(&"material_stick", 1):
			InventoryManager.add_item(&"material_stick", 1)
			gained_items.append(&"material_stick")
			bonus_stick = true
		convert_to_stump(2)
		state_changed.emit(marker_id, hp, false, true)
		var rem_hint: String = "Còn gốc cây" if node_kind == NodeKind.TREE else "Vỡ thành khối nhỏ"
		if bonus_stick:
			feedback_requested.emit("Nhận +%d %s & +1 Cành cây! (%s)%s" % [qty, item_name, rem_hint, ruins_bonus_text], global_position, hit_color, gained_items)
		else:
			feedback_requested.emit("Nhận +%d %s! (%s)%s" % [qty, item_name, rem_hint, ruins_bonus_text], global_position, hit_color, gained_items)
		return { "ok": true, "depleted": false, "message": "" }

	hp = 0
	state_changed.emit(marker_id, 0, true, is_stump)
	feedback_requested.emit("Nhận +%d %s!%s" % [qty, item_name, ruins_bonus_text], global_position, hit_color, gained_items)
	queue_free()
	return { "ok": true, "depleted": true, "message": "" }


func open_chest() -> Dictionary:
	if not is_right_click_harvestable():
		return { "ok": false, "message": "" }

	var qty: int = randi_range(drop_min, drop_max)
	if drop_item_id != &"" and not InventoryManager.can_add_item(drop_item_id, qty):
		InventoryManager.inventory_full.emit(drop_item_id)
		return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước." }

	var parts: Array[String] = []
	var gained_items: Array[StringName] = []
	if drop_item_id != &"" and qty > 0:
		InventoryManager.add_item(drop_item_id, qty)
	var qm_res: Node = get_node_or_null("/root/QuestManager")
	if qm_res != null:
		qm_res.call("record_action", "chopped" if required_tool_id == &"tool_axe" else "mined", 1)
	var audio_drop: Node = get_node_or_null("/root/AudioManager")
	if audio_drop != null:
		audio_drop.call("play_sfx", &"pickup")
		gained_items.append(drop_item_id)
		var item_data: ItemData = InventoryManager.get_item_data(drop_item_id)
		parts.append("+%d %s" % [qty, item_data.display_name if item_data != null else String(drop_item_id)])
	if bonus_item_id != &"" and bonus_count > 0 and InventoryManager.can_add_item(bonus_item_id, bonus_count):
		InventoryManager.add_item(bonus_item_id, bonus_count)
		gained_items.append(bonus_item_id)
		var b_data: ItemData = InventoryManager.get_item_data(bonus_item_id)
		parts.append("+%d %s" % [bonus_count, b_data.display_name if b_data != null else String(bonus_item_id)])
	if loot_coins > 0:
		InventoryManager.add_coins(loot_coins)
		parts.append("+%d Xu" % loot_coins)

	hp = 0
	state_changed.emit(marker_id, 0, true, false)
	var audio_chest: Node = get_node_or_null("/root/AudioManager")
	if audio_chest != null:
		audio_chest.call("play_sfx", &"pickup")
	var prefix: String = "Mở rương" if node_kind == NodeKind.CHEST else "Hái được"
	var msg: String = "%s: %s!" % [prefix, ", ".join(parts)]
	feedback_requested.emit(msg, global_position, hit_color, gained_items)
	queue_free()
	return { "ok": true, "message": msg, "item_ids": gained_items }
