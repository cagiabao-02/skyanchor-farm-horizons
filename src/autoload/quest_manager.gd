extends Node
## Manages the 3-tier Quest System for Skyanchor Farm: Horizons!:
## - DAILY: 2 deterministic daily quests per day (never rerolled on save/load of same day)
## - STORY: 10 progressive early -> mid -> late game milestone quests
## - PERMANENT: 8 multi-condition endgame challenges

enum QuestTier {
	DAILY,
	STORY,
	PERMANENT,
}

signal quests_changed()
signal quest_claimed(quest_id: StringName, reward_coins: int)

const DAILY_QUEST_COUNT: int = 2

const DAILY_POOL: Array[Dictionary] = [
	{
		"id": &"daily_harvest",
		"title": "Thu hoạch trong ngày",
		"desc": "Thu hoạch 3 nông sản bất kỳ trên vườn.",
		"stat": "harvested",
		"target": 3,
		"reward_coins": 60,
		"reward_items": {},
	},
	{
		"id": &"daily_chop",
		"title": "Đốn củi đón nắng",
		"desc": "Chặt 3 cây gỗ trên Đảo Nhà hoặc đảo bay.",
		"stat": "chopped",
		"target": 3,
		"reward_coins": 45,
		"reward_items": {},
	},
	{
		"id": &"daily_mine",
		"title": "Đập đá tìm quặng",
		"desc": "Khai thác 4 mỏ đá hoặc quặng.",
		"stat": "mined",
		"target": 4,
		"reward_coins": 55,
		"reward_items": {},
	},
	{
		"id": &"daily_fish",
		"title": "Thả cần trên mây",
		"desc": "Câu thành công 1 con Cá Mây bất kỳ.",
		"stat": "fished",
		"target": 1,
		"reward_coins": 70,
		"reward_items": {},
	},
	{
		"id": &"daily_pet",
		"title": "Chăm sóc vật nuôi",
		"desc": "Vuốt ve 2 lượt vật nuôi trên Đảo Nhà.",
		"stat": "petted",
		"target": 2,
		"reward_coins": 50,
		"reward_items": {},
	},
	{
		"id": &"daily_craft",
		"title": "Khéo tay hay làm",
		"desc": "Chế tạo hoặc nấu 1 vật phẩm bất kỳ.",
		"stat": "crafted",
		"target": 1,
		"reward_coins": 55,
		"reward_items": {},
	},
]

const STORY_QUESTS: Array[Dictionary] = [
	{
		"id": &"story_first_harvest",
		"title": "Vụ Mùa Đầu Tiên",
		"desc": "Thu hoạch 4 nông sản từ vườn của bạn.",
		"conditions": [
			{ "type": "stat", "key": "harvested", "target": 4, "label": "Thu hoạch nông sản" },
		],
		"reward_coins": 80,
		"reward_items": { &"seed_carrot": 2 },
	},
	{
		"id": &"story_wood_stone",
		"title": "Chuẩn Bị Nguyên Liệu",
		"desc": "Sở hữu hoặc thu thập đủ 20 Gỗ và 15 Đá.",
		"conditions": [
			{ "type": "discovered_qty", "key": "material_wood", "target": 20, "label": "Gỗ thu thập" },
			{ "type": "discovered_qty", "key": "material_stone", "target": 15, "label": "Đá thu thập" },
		],
		"reward_coins": 100,
		"reward_items": {},
	},
	{
		"id": &"story_craft_chest",
		"title": "Sắp Xếp Kho Bãi",
		"desc": "Chế tạo ít nhất 1 Rương gỗ tại Bàn chế tạo.",
		"conditions": [
			{ "type": "crafted_recipe", "key": "craft_placeable_chest", "target": 1, "label": "Chế Rương gỗ" },
		],
		"reward_coins": 90,
		"reward_items": {},
	},
	{
		"id": &"story_balloon_t2",
		"title": "Vươn Tới Tầng Mây Mới",
		"desc": "Nâng cấp Khinh khí cầu lên Cấp 2 tại Bàn nâng cấp.",
		"conditions": [
			{ "type": "balloon_tier", "target": 2, "label": "Khinh khí cầu Cấp 2" },
		],
		"reward_coins": 200,
		"reward_items": { &"food_pumpkin_soup": 1 },
	},
	{
		"id": &"story_repair_bridge",
		"title": "Mở Rộng Đảo Nhà",
		"desc": "Sửa ít nhất 1 cây cầu mở rộng trên Đảo Nhà.",
		"conditions": [
			{ "type": "bridges_repaired", "target": 1, "label": "Sửa cầu mở rộng" },
		],
		"reward_coins": 250,
		"reward_items": {},
	},
	{
		"id": &"story_livestock",
		"title": "Nông Trại Rộn Ràng",
		"desc": "Nhận nuôi ít nhất 2 vật nuôi trên Đảo Nhà.",
		"conditions": [
			{ "type": "animals_count", "target": 2, "label": "Vật nuôi Đảo Nhà" },
		],
		"reward_coins": 180,
		"reward_items": {},
	},
	{
		"id": &"story_sky_fishing",
		"title": "Cần Thủ Tầng Mây",
		"desc": "Câu thành công 3 con Cá Mây bất kỳ.",
		"conditions": [
			{ "type": "stat", "key": "fished", "target": 3, "label": "Cá Mây đã câu" },
		],
		"reward_coins": 220,
		"reward_items": {},
	},
	{
		"id": &"story_artisan",
		"title": "Nghệ Nhân Thủ Công",
		"desc": "Thu hoạch 1 Phô Mai Mây hoặc Sốt Mayonnaise Mây từ máy chế biến.",
		"conditions": [
			{ "type": "stat", "key": "artisan_collected", "target": 1, "label": "Thành phẩm chế biến" },
		],
		"reward_coins": 260,
		"reward_items": {},
	},
	{
		"id": &"story_anchor_island",
		"title": "Neo Giữ Chân Trời",
		"desc": "Kích hoạt Neo Trời giữ vĩnh viễn ít nhất 1 hòn đảo phụ.",
		"conditions": [
			{ "type": "anchored_extra", "target": 1, "label": "Đảo phụ đã Neo Trời" },
		],
		"reward_coins": 400,
		"reward_items": { &"seed_starfruit": 2 },
	},
	{
		"id": &"story_balloon_t3",
		"title": "Bầu Trời Vô Tận",
		"desc": "Nâng cấp Khinh khí cầu lên Cấp 3.",
		"conditions": [
			{ "type": "balloon_tier", "target": 3, "label": "Khinh khí cầu Cấp 3" },
		],
		"reward_coins": 600,
		"reward_items": { &"food_star_whale_sushi": 2 },
	},
]

const PERMANENT_QUESTS: Array[Dictionary] = [
	{
		"id": &"perm_tycoon",
		"title": "Đại Gia Quần Đảo",
		"desc": "Nắm giữ 5.000 Xu hiện tại và tích lũy tổng 10.000 Xu đã kiếm.",
		"conditions": [
			{ "type": "coins_now", "target": 5000, "label": "Xu hiện có" },
			{ "type": "stat", "key": "total_coins_earned", "target": 10000, "label": "Tổng Xu đã kiếm" },
		],
		"reward_coins": 1000,
		"reward_items": {},
	},
	{
		"id": &"perm_master_farmer",
		"title": "Bậc Thầy Nông Trại",
		"desc": "Thu hoạch 50 nông sản và mở khóa đủ 5 giống nông sản trong Bách khoa.",
		"conditions": [
			{ "type": "stat", "key": "harvested", "target": 50, "label": "Tổng nông sản thu hoạch" },
			{ "type": "discovered_crops", "target": 5, "label": "Loại nông sản Bách khoa" },
		],
		"reward_coins": 600,
		"reward_items": { &"seed_starfruit": 3 },
	},
	{
		"id": &"perm_sky_angler",
		"title": "Huyền Thoại Câu Mây",
		"desc": "Câu 15 con Cá Mây và khám phá đủ 5/5 loài Cá Mây.",
		"conditions": [
			{ "type": "stat", "key": "fished", "target": 15, "label": "Tổng Cá Mây đã câu" },
			{ "type": "discovered_fish", "target": 5, "label": "Loài Cá Mây Bách khoa" },
		],
		"reward_coins": 700,
		"reward_items": { &"food_star_whale_sushi": 2 },
	},
	{
		"id": &"perm_ranch_master",
		"title": "Chủ Trang Trại Yêu Thương",
		"desc": "Nuôi đủ 6/6 vật nuôi và chăm sóc ít nhất 1 bé đạt 10/10 tim.",
		"conditions": [
			{ "type": "animals_count", "target": 6, "label": "Số vật nuôi" },
			{ "type": "max_animal_hearts", "target": 10, "label": "Tim vật nuôi cao nhất" },
		],
		"reward_coins": 800,
		"reward_items": {},
	},
	{
		"id": &"perm_artisan_king",
		"title": "Bậc Thầy Chế Biến",
		"desc": "Thu hoạch 10 thành phẩm Phô Mai/Mayonnaise và chế tạo/nấu 15 lần.",
		"conditions": [
			{ "type": "stat", "key": "artisan_collected", "target": 10, "label": "Phô mai / Mayonnaise" },
			{ "type": "stat", "key": "crafted", "target": 15, "label": "Số lần chế tạo & nấu ăn" },
		],
		"reward_coins": 750,
		"reward_items": {},
	},
	{
		"id": &"perm_architect",
		"title": "Kiến Trúc Sư Bầu Trời",
		"desc": "Sửa cả 2 cây cầu mở rộng và Neo vĩnh viễn ít nhất 1 đảo phụ.",
		"conditions": [
			{ "type": "bridges_repaired", "target": 2, "label": "Cầu mở rộng đã sửa" },
			{ "type": "anchored_extra", "target": 1, "label": "Đảo phụ đã Neo Trời" },
		],
		"reward_coins": 900,
		"reward_items": {},
	},
	{
		"id": &"perm_explorer",
		"title": "Nhà Thám Hiểm Chân Trời",
		"desc": "Khám phá đủ 9/9 loại Đảo Bay và nâng Khinh khí cầu Cấp 3.",
		"conditions": [
			{ "type": "discovered_islands", "target": 9, "label": "Loại Đảo Bay khám phá" },
			{ "type": "balloon_tier", "target": 3, "label": "Khinh khí cầu Cấp 3" },
		],
		"reward_coins": 1000,
		"reward_items": {},
	},
	{
		"id": &"perm_helper_patron",
		"title": "Ông Chủ Hào Phóng",
		"desc": "Thuê Tí Mây tưới cây và chơi tới Mùa Thu Năm 1 trở đi (Ngày 15+).",
		"conditions": [
			{ "type": "helper_hired", "target": 1, "label": "Đang thuê Tí Mây" },
			{ "type": "day_reached", "target": 15, "label": "Ngày đạt được" },
		],
		"reward_coins": 500,
		"reward_items": {},
	},
	{
		"id": &"perm_sky_guardian",
		"title": "Hộ Vệ Bầu Trời",
		"desc": "Hạ gục 10 quái vật đảo bay và khám phá đủ 3/3 Đảo KKC Cấp 3.",
		"conditions": [
			{ "type": "stat", "key": "monsters_defeated", "target": 10, "label": "Quái vật đã hạ gục" },
			{ "type": "discovered_tier3_islands", "target": 3, "label": "Đảo KKC Cấp 3 khám phá" },
		],
		"reward_coins": 1200,
		"reward_items": { &"decor_sky_trophy": 1 },
	},
	{
		"id": &"perm_relic_collector",
		"title": "Nhà Sưu Tầm Huyền Thoại",
		"desc": "Thu thập đủ 3 Cổ vật KKC Cấp 3 và chế tạo Kiếm Tinh Thể Sao.",
		"conditions": [
			{ "type": "discovered_tier3_relics", "target": 3, "label": "Cổ vật KKC Cấp 3" },
			{ "type": "crafted_recipe", "key": "craft_crystal_sword", "target": 1, "label": "Chế tạo Kiếm Tinh Thể Sao" },
		],
		"reward_coins": 1500,
		"reward_items": { &"decor_sky_trophy": 1 },
	},
]

var daily_day: int = 0
var daily_ids: Array[StringName] = []
var daily_progress: Dictionary = {} # StringName -> int
var daily_claimed: Array[StringName] = []
var claimed_ids: Array[StringName] = [] # Story + Permanent claimed IDs
var pinned_quest_id: StringName = &""
var stats: Dictionary = {} # String -> int
var _last_seen_coins: int = 0


func _ready() -> void:
	reset_quests()
	if TimeManager != null and not TimeManager.day_started.is_connected(_on_day_started):
		TimeManager.day_started.connect(_on_day_started)
	if InventoryManager != null and not InventoryManager.coins_changed.is_connected(_on_coins_changed):
		_last_seen_coins = InventoryManager.coins
		InventoryManager.coins_changed.connect(_on_coins_changed)
	if IslandManager != null:
		if not IslandManager.animals_changed.is_connected(func() -> void: quests_changed.emit()):
			IslandManager.animals_changed.connect(func() -> void: quests_changed.emit())
		if not IslandManager.watering_helper_changed.is_connected(func() -> void: quests_changed.emit()):
			IslandManager.watering_helper_changed.connect(func() -> void: quests_changed.emit())


func reset_quests() -> void:
	daily_day = 0
	daily_ids.clear()
	daily_progress.clear()
	daily_claimed.clear()
	claimed_ids.clear()
	pinned_quest_id = &""
	stats = {
		"harvested": 0,
		"chopped": 0,
		"mined": 0,
		"fished": 0,
		"petted": 0,
		"crafted": 0,
		"artisan_collected": 0,
		"monsters_defeated": 0,
		"total_coins_earned": 0,
	}
	_last_seen_coins = InventoryManager.coins if InventoryManager != null else 0
	ensure_daily_quests_for_day(TimeManager.day if TimeManager != null else 1)
	quests_changed.emit()


func _on_day_started(new_day: int) -> void:
	ensure_daily_quests_for_day(new_day)
	quests_changed.emit()


func _on_coins_changed(new_coins: int) -> void:
	if new_coins > _last_seen_coins:
		stats["total_coins_earned"] = int(stats.get("total_coins_earned", 0)) + (new_coins - _last_seen_coins)
	_last_seen_coins = new_coins
	quests_changed.emit()


func record_action(action_key: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	stats[action_key] = int(stats.get(action_key, 0)) + amount
	for qid in daily_ids:
		var spec: Dictionary = _find_daily_spec(qid)
		if not spec.is_empty() and String(spec["stat"]) == action_key:
			daily_progress[qid] = mini(int(spec["target"]), int(daily_progress.get(qid, 0)) + amount)
	quests_changed.emit()


func ensure_daily_quests_for_day(day: int) -> void:
	if day <= 0:
		day = 1
	if daily_day == day and daily_ids.size() == DAILY_QUEST_COUNT:
		return
	daily_day = day
	daily_ids.clear()
	daily_progress.clear()
	daily_claimed.clear()

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var w_seed: int = int(IslandManager.world_seed) if IslandManager != null else 20261129
	rng.seed = w_seed ^ (day * 1315423911)
	var pool: Array[Dictionary] = DAILY_POOL.duplicate()
	while daily_ids.size() < DAILY_QUEST_COUNT and not pool.is_empty():
		var idx: int = rng.randi_range(0, pool.size() - 1)
		var picked: Dictionary = pool[idx]
		pool.remove_at(idx)
		var qid: StringName = picked["id"] as StringName
		daily_ids.append(qid)
		daily_progress[qid] = 0

	# If an expired daily quest was pinned, unpin it cleanly
	if pinned_quest_id != &"" and String(pinned_quest_id).begins_with("daily_") and not daily_ids.has(pinned_quest_id):
		pinned_quest_id = &""


func pin_quest(quest_id: StringName) -> void:
	if pinned_quest_id == quest_id:
		pinned_quest_id = &""
	else:
		pinned_quest_id = quest_id
	quests_changed.emit()


func unpin_quest() -> void:
	if pinned_quest_id != &"":
		pinned_quest_id = &""
		quests_changed.emit()


func get_pinned_quest() -> Dictionary:
	if pinned_quest_id == &"":
		return {}
	for t in [QuestTier.DAILY, QuestTier.STORY, QuestTier.PERMANENT]:
		for q in get_quests_for_tier(t):
			if (q["id"] as StringName) == pinned_quest_id:
				if bool(q["claimed"]):
					return {}
				return q
	return {}


func get_quests_for_tier(tier: QuestTier) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match tier:
		QuestTier.DAILY:
			ensure_daily_quests_for_day(TimeManager.day if TimeManager != null else 1)
			for qid in daily_ids:
				var spec: Dictionary = _find_daily_spec(qid)
				if spec.is_empty():
					continue
				var cur: int = int(daily_progress.get(qid, 0))
				var tgt: int = int(spec["target"])
				var claimed: bool = daily_claimed.has(qid)
				out.append({
					"id": qid,
					"tier": QuestTier.DAILY,
					"title": String(spec["title"]),
					"desc": String(spec["desc"]),
					"conditions_view": [{ "label": String(spec["title"]), "cur": mini(cur, tgt), "target": tgt, "done": cur >= tgt }],
					"completed": cur >= tgt,
					"claimed": claimed,
					"reward_coins": int(spec["reward_coins"]),
					"reward_items": (spec["reward_items"] as Dictionary).duplicate(true),
				})
		QuestTier.STORY:
			for spec in STORY_QUESTS:
				out.append(_evaluate_multi_quest(spec, QuestTier.STORY))
		QuestTier.PERMANENT:
			for spec in PERMANENT_QUESTS:
				out.append(_evaluate_multi_quest(spec, QuestTier.PERMANENT))
	return out


func count_claimable_quests() -> int:
	var total: int = 0
	for t in [QuestTier.DAILY, QuestTier.STORY, QuestTier.PERMANENT]:
		for q in get_quests_for_tier(t):
			if bool(q["completed"]) and not bool(q["claimed"]):
				total += 1
	return total


func claim_quest(quest_id: StringName) -> Dictionary:
	for t in [QuestTier.DAILY, QuestTier.STORY, QuestTier.PERMANENT]:
		for q in get_quests_for_tier(t):
			if (q["id"] as StringName) != quest_id:
				continue
			if bool(q["claimed"]):
				return { "ok": false, "message": "Nhiệm vụ này đã nhận thưởng rồi!" }
			if not bool(q["completed"]):
				return { "ok": false, "message": "Bạn chưa hoàn thành đủ điều kiện nhiệm vụ này." }

			var reward_items: Dictionary = q["reward_items"] as Dictionary
			for iid_v in reward_items.keys():
				var iid: StringName = StringName(iid_v)
				var qty: int = int(reward_items[iid_v])
				if not InventoryManager.can_add_item(iid, qty):
					InventoryManager.inventory_full.emit(iid)
					return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước khi nhận thưởng." }

			var r_coins: int = int(q["reward_coins"])
			if r_coins > 0:
				InventoryManager.add_coins(r_coins)
			for iid_v in reward_items.keys():
				InventoryManager.add_item(StringName(iid_v), int(reward_items[iid_v]))

			if t == QuestTier.DAILY:
				if not daily_claimed.has(quest_id):
					daily_claimed.append(quest_id)
			else:
				if not claimed_ids.has(quest_id):
					claimed_ids.append(quest_id)

			if pinned_quest_id == quest_id:
				pinned_quest_id = &""
			quest_claimed.emit(quest_id, r_coins)
			quests_changed.emit()
			return {
				"ok": true,
				"reward_coins": r_coins,
				"message": "Hoàn thành '%s'! Nhận +%d Xu!" % [String(q["title"]), r_coins],
			}
	return { "ok": false, "message": "Không tìm thấy nhiệm vụ." }


func export_state() -> Dictionary:
	var d_ids: Array[String] = []
	for q in daily_ids:
		d_ids.append(String(q))
	var d_prog: Dictionary = {}
	for k in daily_progress.keys():
		d_prog[String(k)] = int(daily_progress[k])
	var d_cl: Array[String] = []
	for q in daily_claimed:
		d_cl.append(String(q))
	var cl: Array[String] = []
	for q in claimed_ids:
		cl.append(String(q))
	return {
		"daily_day": daily_day,
		"daily_ids": d_ids,
		"daily_progress": d_prog,
		"daily_claimed": d_cl,
		"claimed_ids": cl,
		"pinned_quest_id": String(pinned_quest_id),
		"stats": stats.duplicate(true),
	}


func import_state(data: Dictionary, fallback_day: int = 1) -> void:
	reset_quests()
	if data.is_empty():
		ensure_daily_quests_for_day(fallback_day)
		return
	var saved_stats: Variant = data.get("stats", {})
	if saved_stats is Dictionary:
		for k in (saved_stats as Dictionary).keys():
			stats[String(k)] = int((saved_stats as Dictionary)[k])
	var saved_claimed: Variant = data.get("claimed_ids", [])
	if saved_claimed is Array:
		for q in (saved_claimed as Array):
			var qn: StringName = StringName(String(q))
			if not claimed_ids.has(qn):
				claimed_ids.append(qn)

	var saved_d_day: int = int(data.get("daily_day", 0))
	var saved_d_ids: Variant = data.get("daily_ids", [])
	if saved_d_day == fallback_day and saved_d_ids is Array and (saved_d_ids as Array).size() == DAILY_QUEST_COUNT:
		daily_day = saved_d_day
		daily_ids.clear()
		daily_progress.clear()
		daily_claimed.clear()
		for q in (saved_d_ids as Array):
			daily_ids.append(StringName(String(q)))
		var saved_prog: Variant = data.get("daily_progress", {})
		if saved_prog is Dictionary:
			for k in (saved_prog as Dictionary).keys():
				daily_progress[StringName(String(k))] = int((saved_prog as Dictionary)[k])
		var saved_dc: Variant = data.get("daily_claimed", [])
		if saved_dc is Array:
			for q in (saved_dc as Array):
				daily_claimed.append(StringName(String(q)))
	else:
		ensure_daily_quests_for_day(fallback_day)
	pinned_quest_id = StringName(String(data.get("pinned_quest_id", "")))
	if pinned_quest_id != &"" and String(pinned_quest_id).begins_with("daily_") and not daily_ids.has(pinned_quest_id):
		pinned_quest_id = &""
	_last_seen_coins = InventoryManager.coins if InventoryManager != null else 0
	quests_changed.emit()


func _find_daily_spec(qid: StringName) -> Dictionary:
	for s in DAILY_POOL:
		if (s["id"] as StringName) == qid:
			return s
	return {}


func _evaluate_multi_quest(spec: Dictionary, tier: QuestTier) -> Dictionary:
	var qid: StringName = spec["id"] as StringName
	var conds: Array = spec["conditions"] as Array
	var cond_views: Array[Dictionary] = []
	var all_done: bool = true
	for c_v in conds:
		var c: Dictionary = c_v as Dictionary
		var cur: int = _eval_condition_value(c)
		var tgt: int = int(c["target"])
		var done: bool = cur >= tgt
		if not done:
			all_done = false
		cond_views.append({
			"label": String(c.get("label", "")),
			"cur": mini(cur, tgt),
			"target": tgt,
			"done": done,
		})
	return {
		"id": qid,
		"tier": tier,
		"title": String(spec["title"]),
		"desc": String(spec["desc"]),
		"conditions_view": cond_views,
		"completed": all_done,
		"claimed": claimed_ids.has(qid),
		"reward_coins": int(spec["reward_coins"]),
		"reward_items": (spec["reward_items"] as Dictionary).duplicate(true),
	}


func _eval_condition_value(c: Dictionary) -> int:
	var ctype: String = String(c.get("type", ""))
	var key: String = String(c.get("key", ""))
	match ctype:
		"stat":
			return int(stats.get(key, 0))
		"discovered_qty":
			return int(InventoryManager.discovered_items.get(StringName(key), 0)) if InventoryManager != null else 0
		"crafted_recipe":
			return 1 if (InventoryManager != null and InventoryManager.crafted_recipes.has(StringName(key))) else 0
		"balloon_tier":
			return int(IslandManager.balloon_tier) if IslandManager != null else 1
		"bridges_repaired":
			if IslandManager == null:
				return 0
			var cnt: int = 0
			if IslandManager.unlock_flags.has(&"home_workshop_bridge"):
				cnt += 1
			if IslandManager.unlock_flags.has(&"home_garden_bridge"):
				cnt += 1
			return cnt
		"animals_count":
			return IslandManager.home_animals.size() if IslandManager != null else 0
		"max_animal_hearts":
			if IslandManager == null:
				return 0
			var best: int = 0
			for a in IslandManager.home_animals:
				if a is Dictionary:
					best = maxi(best, int((a as Dictionary).get("hearts", 0)))
			return best
		"anchored_extra":
			if IslandManager == null:
				return 0
			var cnt: int = 0
			for inst_v in IslandManager.active_instances.values():
				var inst: IslandInstance = inst_v as IslandInstance
				if inst != null and inst.instance_id != IslandManager.HOME_INSTANCE_ID and not IslandManager.is_home_expansion_id(inst.instance_id):
					if inst.state == IslandInstance.IslandState.ANCHORED:
						cnt += 1
			return cnt
		"coins_now":
			return int(InventoryManager.coins) if InventoryManager != null else 0
		"discovered_crops":
			if InventoryManager == null:
				return 0
			var cnt: int = 0
			for cid in [&"crop_turnip", &"crop_carrot", &"crop_potato", &"crop_pumpkin", &"crop_starfruit"]:
				if int(InventoryManager.discovered_items.get(cid, 0)) > 0:
					cnt += 1
			return cnt
		"discovered_fish":
			if InventoryManager == null:
				return 0
			var cnt: int = 0
			for fid in FishingUI.SKY_FISH_IDS:
				if int(InventoryManager.discovered_items.get(fid, 0)) > 0:
					cnt += 1
			return cnt
		"discovered_islands":
			return IslandManager.discovered_island_ids.size() if IslandManager != null else 0
		"discovered_tier3_islands":
			if IslandManager == null:
				return 0
			var t3_cnt: int = 0
			for tid in [&"ancient_ruins_island", &"frost_spire_island", &"sakura_sanctuary_island"]:
				if IslandManager.discovered_island_ids.has(tid):
					t3_cnt += 1
			return t3_cnt
		"discovered_tier3_relics":
			if InventoryManager == null:
				return 0
			var rel_cnt: int = 0
			for rid in [&"rare_ancient_relic", &"rare_frost_gem", &"rare_sakura_blossom"]:
				if int(InventoryManager.discovered_items.get(rid, 0)) > 0:
					rel_cnt += 1
			return rel_cnt
		"helper_hired":
			return 1 if (IslandManager != null and IslandManager.is_watering_helper_hired()) else 0
		"day_reached":
			return int(TimeManager.day) if TimeManager != null else 1
	return 0
