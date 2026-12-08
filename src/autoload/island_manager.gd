extends Node
## Manages island templates, daily weighted random spawning (1/day, no reroll on reload),
## lifecycle transitions, travel validation, player protection, and permanent anchoring.

const ISLANDS_DIR: String = "res://data/islands"
const HOME_INSTANCE_ID: String = "home"
const COTTAGE_INSTANCE_ID: String = "home_cottage"
const CAVERN_INSTANCE_ID: String = "cloud_cavern"
const CAVERN_MAX_FLOORS: int = 10
const CAVERN_ELEVATOR_FLOORS: Array[int] = [1, 5, 10]
const HOME_DATA_ID: StringName = &"home_island"
const SPAWN_HOUR: int = 7
const ACCESSIBLE_HOUR: int = 8
const DEFAULT_DEPART_HOUR: int = 18
const WARN_ONE_DAY_HOURS: int = 24
const WARN_TWO_HOURS: int = 2
const MAX_NOTIFICATION_LOG: int = 30
const MERCHANT_FIRST_DAY: int = 3
const MERCHANT_INTERVAL_DAYS: int = 3
const MERCHANT_ORDER_MULTIPLIER: float = 1.6
const MAX_HOME_ANIMALS: int = 6
const MAX_HOME_ANIMALS_EXPANDED: int = 10
const COOP_EXPANSION_COST: int = 450
const COOP_EXPANSION_FLAG: StringName = &"coop_expanded"
const MERCHANT_FESTIVAL_ORDER_MULTIPLIER: float = 2.0
const METEOR_SHOWER_START_HOUR: int = 19
const MAX_ANIMAL_HEARTS: int = 10
const ANIMAL_PET_HEART_GAIN: float = 0.5
const ANIMAL_DOUBLE_DROP_CHANCE: float = 0.50
const HELPER_UNLOCK_DAY: int = 8 # Summer Day 1 (Year 1)
const HELPER_UNLOCK_BALLOON_TIER: int = 2
const HELPER_WAGE_NORMAL: int = 250
const HELPER_WAGE_SNOW: int = 350

const ANIMAL_SPECS: Dictionary = {
	"chicken": {
		"name": "Gà Mây",
		"price": 80,
		"product_id": "animal_egg",
		"product_name": "Trứng Gà Mây",
	},
	"cow": {
		"name": "Bò Sữa",
		"price": 180,
		"product_id": "animal_milk",
		"product_name": "Sữa Bò Tươi",
	},
}

const MERCHANT_RARE_SEED_POOL: Array[Dictionary] = [
	{ "item_id": "seed_starfruit", "price": 120, "stock": 2, "tag": "Hạt hiếm" },
	{ "item_id": "seed_pumpkin", "price": 50, "stock": 4, "tag": "Hạt đặc sản" },
	{ "item_id": "seed_potato", "price": 24, "stock": 5, "tag": "Hạt mùa Đông" },
	{ "item_id": "seed_carrot", "price": 18, "stock": 5, "tag": "Hạt mùa Thu" },
	{ "item_id": "seed_turnip", "price": 10, "stock": 6, "tag": "Hạt giảm giá" },
]

const MERCHANT_GOODS_POOL: Array[Dictionary] = [
	{ "item_id": "decor_lantern", "price": 48, "stock": 3, "tag": "Trang trí" },
	{ "item_id": "decor_bench", "price": 42, "stock": 2, "tag": "Trang trí" },
	{ "item_id": "decor_flower_pot", "price": 32, "stock": 3, "tag": "Trang trí" },
	{ "item_id": "decor_flower_bed", "price": 36, "stock": 3, "tag": "Trang trí" },
	{ "item_id": "food_pumpkin_soup", "price": 50, "stock": 2, "tag": "Món ăn (+60 NL)" },
	{ "item_id": "food_veggie_skewer", "price": 34, "stock": 3, "tag": "Món ăn (+45 NL)" },
]

const MERCHANT_ORDER_POOL: Array[Dictionary] = [
	{ "item_id": "crop_turnip", "min_qty": 3, "max_qty": 5 },
	{ "item_id": "crop_carrot", "min_qty": 3, "max_qty": 5 },
	{ "item_id": "crop_potato", "min_qty": 3, "max_qty": 4 },
	{ "item_id": "crop_pumpkin", "min_qty": 1, "max_qty": 2 },
	{ "item_id": "material_wood", "min_qty": 8, "max_qty": 12 },
	{ "item_id": "material_stone", "min_qty": 8, "max_qty": 12 },
	{ "item_id": "ore_iron", "min_qty": 3, "max_qty": 5 },
	{ "item_id": "forage_mushroom", "min_qty": 3, "max_qty": 5 },
]

enum AltitudeLayer {
	MIST = 0,
	SUNWIND = 1,
	AURORA = 2,
}

const SKYHEART_REPAIR_COST: Array[Dictionary] = [
	{ "item_id": &"material_wood", "count": 12 },
	{ "item_id": &"material_stone", "count": 10 },
	{ "item_id": &"bar_iron", "count": 2 },
	{ "item_id": &"crystal_amethyst", "count": 2 },
]

const ALTITUDE_SPECS: Dictionary = {
	AltitudeLayer.MIST: {
		"name": "Tầng Sương Mù",
		"short_name": "Sương Mù",
		"meters": 1000,
		"description": "Sương mát dịu: 50% đất tự giữ ẩm qua đêm, máy chế biến nhanh hơn 30% & hồi năng lượng gấp đôi.",
		"sky_tint": Color(0.86, 0.96, 0.93, 1.0),
		"overnight_moisture_chance": 0.50,
		"artisan_speed_mult": 1.30,
		"passive_energy_mult": 2.0,
		"animal_double_bonus": 0.0,
		"sun_growth_bonus_chance": 0.0,
		"astral_harvest_chance": 0.0,
		"meteor_rate_mult": 1.0,
	},
	AltitudeLayer.SUNWIND: {
		"name": "Tầng Nắng Gió",
		"short_name": "Nắng Gió",
		"meters": 2500,
		"description": "Nắng gió ôn hòa: Vật nuôi +50% cơ hội ra sản phẩm đôi (x2) & cây trồng 25% cơ hội lớn nhanh gấp đôi.",
		"sky_tint": Color(1.0, 1.0, 1.0, 1.0),
		"overnight_moisture_chance": 0.0,
		"artisan_speed_mult": 1.0,
		"passive_energy_mult": 1.0,
		"animal_double_bonus": 0.50,
		"sun_growth_bonus_chance": 0.25,
		"astral_harvest_chance": 0.0,
		"meteor_rate_mult": 1.0,
	},
	AltitudeLayer.AURORA: {
		"name": "Tầng Cực Quang",
		"short_name": "Cực Quang",
		"meters": 4500,
		"description": "Cực quang đêm & Mưa Sao Băng gấp 3 lần! Thu hoạch có 35% rơi thêm Sương Tinh Tú (+140 Xu).",
		"sky_tint": Color(0.90, 0.92, 1.08, 1.0),
		"overnight_moisture_chance": 0.0,
		"artisan_speed_mult": 1.0,
		"passive_energy_mult": 1.0,
		"animal_double_bonus": 0.0,
		"sun_growth_bonus_chance": 0.0,
		"astral_harvest_chance": 0.35,
		"meteor_rate_mult": 3.0,
	},
}

signal island_spawned(instance: IslandInstance)
signal island_state_changed(instance_id: String, old_state: IslandInstance.IslandState, new_state: IslandInstance.IslandState)
signal island_warning(instance_id: String, reason: String)
signal island_anchored(instance_id: String)
signal notification_logged(entry: Dictionary)
signal merchant_arrived(day: int)
signal merchant_state_changed()
signal animals_changed()
signal watering_helper_changed()
signal altitude_changed(old_layer: int, new_layer: int)
signal skyheart_unlocked_changed(unlocked: bool)
signal conduit_links_changed()
signal sky_creatures_changed()
signal cavern_state_changed()
signal visitor_state_changed()
signal friendship_changed(npc_id: StringName, hearts: int)
signal tool_enchantments_changed()
signal scout_fleet_changed()
signal satellites_changed()
signal night_market_changed()

const NIGHT_MARKET_OPEN_HOUR: int = 19
const LANTERN_RELEASE_COST: int = 80
const LANTERN_WISH_DURATION_DAYS: int = 3

const NIGHT_MARKET_OFFERS: Array[Dictionary] = [
	{ "item_id": &"rare_satellite_map_shard", "price": 280, "desc": "Mảnh bản đồ bầu trời dùng kéo & neo Đảo Vệ Tinh." },
	{ "item_id": &"rare_light_silk", "price": 220, "desc": "Tơ dệt từ ánh sáng mây dùng khảm bùa & chế tạo đồ hiếm." },
	{ "item_id": &"rare_stardust", "price": 180, "desc": "Bụi sao lấp lánh rơi từ trận mưa sao băng tầng cao." },
	{ "item_id": &"seed_starfruit", "price": 140, "desc": "Hạt giống Khế Sao quý giá mang lại lợi nhuận cao." },
]

const LANTERN_WISH_SPECS: Dictionary = {
	&"harvest": {
		"name": "Ước Mùa Màng",
		"desc": "+25% cơ hội nhận thêm +1 nông sản khi thu hoạch trong 3 ngày.",
	},
	&"fortune": {
		"name": "Ước Tài Lộc",
		"desc": "+20% giá bán mọi vật phẩm tại Cửa Hàng trong 3 ngày.",
	},
	&"treasure": {
		"name": "Ước Kho Báu",
		"desc": "+25% cơ hội Nhận Thưởng Lớn cho Hạm Đội Trinh Sát trong 3 ngày.",
	},
}

const LANTERN_COLOR_SPECS: Dictionary = {
	"gold": { "name": "Vàng Nắng", "tint": Color(1.0, 0.88, 0.45, 1.0) },
	"sakura": { "name": "Hồng Anh Đào", "tint": Color(1.0, 0.72, 0.82, 1.0) },
	"aurora": { "name": "Xanh Cực Quang", "tint": Color(0.62, 0.96, 0.88, 1.0) },
}

const SATELLITE_SPECS: Dictionary = {
	&"hot_spring": {
		"name": "Mảnh Suối Nước Nóng Mây",
		"short_name": "Suối Nóng Mây",
		"tex": "res://assets/sprites/props/satellite_hot_spring.png",
		"desc": "Ngâm mình hồi đầy 100% Năng Lượng & 100% HP miễn phí 1 lần mỗi ngày.",
		"coins": 350,
		"materials": [
			{ "item_id": &"rare_satellite_map_shard", "count": 1 },
			{ "item_id": &"material_stone", "count": 10 },
			{ "item_id": &"bar_iron", "count": 2 },
		],
	},
	&"permafrost": {
		"name": "Mảnh Vườn Băng Vĩnh Cửu",
		"short_name": "Vườn Băng",
		"tex": "res://assets/sprites/props/satellite_permafrost.png",
		"desc": "Vi khí hậu lạnh vĩnh cửu: Cây Mùa Đông luôn được +1 sản lượng thưởng mùa quanh năm.",
		"coins": 450,
		"materials": [
			{ "item_id": &"rare_satellite_map_shard", "count": 1 },
			{ "item_id": &"material_wood", "count": 10 },
			{ "item_id": &"crystal_amethyst", "count": 2 },
		],
	},
	&"sakura_glade": {
		"name": "Mảnh Đài Hoa Anh Đào",
		"short_name": "Đài Anh Đào",
		"tex": "res://assets/sprites/props/satellite_sakura.png",
		"desc": "Vi khí hậu xuân vĩnh viễn: Vật nuôi tăng tim x2 khi vuốt ve & cây Mùa Xuân luôn +1 sản lượng quanh năm.",
		"coins": 550,
		"materials": [
			{ "item_id": &"rare_satellite_map_shard", "count": 1 },
			{ "item_id": &"material_wood", "count": 10 },
			{ "item_id": &"rare_light_silk", "count": 1 },
		],
	},
}

const MAX_SCOUT_BALLOONS: int = 3
const SCOUT_BASE_JACKPOT_CHANCE: float = 0.15
const SCOUT_CREATURE_JACKPOT_BONUS: float = 0.25

const SCOUT_UNLOCK_COSTS: Array[Dictionary] = [
	{
		"name": "Khinh Khí Cầu Trinh Sát #1",
		"coins": 300,
		"materials": [
			{ "item_id": &"material_wood", "count": 10 },
			{ "item_id": &"bar_iron", "count": 3 },
		],
	},
	{
		"name": "Khinh Khí Cầu Trinh Sát #2",
		"coins": 600,
		"materials": [
			{ "item_id": &"material_wood", "count": 12 },
			{ "item_id": &"bar_gold", "count": 3 },
			{ "item_id": &"rare_light_silk", "count": 1 },
		],
	},
	{
		"name": "Khinh Khí Cầu Trinh Sát #3",
		"coins": 1000,
		"materials": [
			{ "item_id": &"material_wood", "count": 15 },
			{ "item_id": &"ore_thunder_shard", "count": 2 },
			{ "item_id": &"rare_light_silk", "count": 2 },
		],
	},
]

const SCOUT_MISSION_SPECS: Dictionary = {
	&"cloud_treasure": {
		"name": "Săn Kho Báu Mây",
		"duration_mins": 240,
		"fee_coins": 40,
		"desc": "Bay 4 giờ • Thưởng Xu, Bụi Sao/Cổ Vật & cơ hội tìm Mảnh Bản Đồ Vệ Tinh.",
	},
	&"deep_ore": {
		"name": "Khai Thác Quặng Sâu",
		"duration_mins": 300,
		"fee_coins": 50,
		"desc": "Bay 5 giờ • Thưởng Quặng Sắt/Vàng, Tinh Thể Sấm & cơ hội Ngọc Thiên Thanh.",
	},
	&"sky_trade": {
		"name": "Giao Thương Thành Phố Mây",
		"duration_mins": 180,
		"fee_coins": 30,
		"desc": "Bay 3 giờ • Thưởng 180–280 Xu lớn, Hạt giống quý & đặc sản bầu trời.",
	},
}

const LUMI_FIRST_DAY: int = 2
const LUMI_INTERVAL_DAYS: int = 4
const BRAM_FIRST_DAY: int = 3
const BRAM_INTERVAL_DAYS: int = 5
const MAX_FRIENDSHIP_HEARTS: int = 5
const FRIENDSHIP_DISCOUNT_HEARTS: int = 3
const FRIENDSHIP_DISCOUNT_RATE: float = 0.15

const NPC_SPECS: Dictionary = {
	&"pip": {
		"name": "Pip — Thương Nhân KKC",
		"short_name": "Pip",
		"role": "Thương nhân Khinh khí cầu",
		"portrait": "res://assets/sprites/npc/sky_merchant_portrait.png",
		"favorite_items": [&"crop_starfruit", &"crystal_amethyst", &"food_berry_jam"],
		"keepsake_id": &"decor_keepsake_pip",
		"dialogues": [
			"Chào bạn! Mình vừa lái khinh khí cầu qua vùng mây gió, ghé xem hàng mới nhé!",
			"Bạn thân mến! Vì tình bạn của chúng ta, mình giảm 15% giá hàng & ưu đãi đặc biệt cho bạn!",
			"Tri kỷ bầu trời! Đây là Mô Hình Khinh Khí Cầu quý nhất của mình — hãy trưng trong nhà nhé!",
		],
	},
	&"ti_may": {
		"name": "Tí Mây — Trợ Lý Tưới Cây",
		"short_name": "Tí Mây",
		"role": "Trợ lý nông trại mây",
		"portrait": "res://assets/sprites/npc/portrait_ti_may.png",
		"favorite_items": [&"crop_carrot", &"animal_milk", &"food_cloud_soup"],
		"keepsake_id": &"decor_keepsake_timay",
		"dialogues": [
			"Hihi~ Tí Mây luôn sẵn sàng tưới đẫm mọi luống cây trên Đảo Nhà!",
			"Thân thiết quá đi! Từ giờ Tí Mây giảm 15% phí chăm sóc vườn cho bạn nha~",
			"Bạn là chủ nông trại tuyệt nhất bầu trời! Tặng bạn chiếc Ô Mây Kỷ Niệm của mình!",
		],
	},
	&"lumi": {
		"name": "Lumi — Họa Sĩ Mây",
		"short_name": "Lumi",
		"role": "Họa sĩ phong cảnh bầu trời",
		"portrait": "res://assets/sprites/npc/portrait_lumi.png",
		"favorite_items": [&"rare_light_silk", &"crop_starfruit", &"rare_stardust"],
		"keepsake_id": &"decor_keepsake_lumi",
		"dialogues": [
			"Ánh nắng trên đảo bạn đẹp quá! Mình mang theo vài bức tranh vẽ giữa biển mây nè.",
			"Cảm ơn bạn đã luôn ủng hộ nghệ thuật! Mình giảm 15% toàn bộ tranh trang trí cho bạn nhé.",
			"Bạn chính là nguồn cảm hứng lớn nhất của mình! Hãy nhận Bảng Màu Cầu Vồng này làm kỷ niệm!",
		],
	},
	&"bram": {
		"name": "Bram — Thợ Rèn Bầu Trời",
		"short_name": "Bram",
		"role": "Thợ rèn cổ ngữ & phù phép công cụ",
		"portrait": "res://assets/sprites/npc/portrait_bram.png",
		"favorite_items": [&"ore_thunder_shard", &"ore_celestial_jade", &"bar_gold"],
		"keepsake_id": &"decor_keepsake_bram",
		"dialogues": [
			"Hừm! Mang Tinh Thể Sấm và Ngọc Thiên Thanh từ Tháp Mây tới đây, ta sẽ khảm bùa vào công cụ cho!",
			"Tay nghề của ngươi khá lắm! Vì tình bằng hữu, ta giảm 15% phí Xu khảm bùa!",
			"Một người bạn xứng tầm thợ rèn bầu trời! Đe Tinh Thể này là kỷ vật quý nhất của ta — hãy giữ lấy!",
		],
	},
}

const LUMI_SHOP_OFFERS: Array[Dictionary] = [
	{
		"item_id": &"decor_cloud_painting",
		"base_price": 260,
		"desc": "Bức tranh phong cảnh đảo bay khung gỗ vàng, treo hoặc đặt trong Nhà Trên Mây.",
	},
	{
		"item_id": &"decor_aurora_tapestry",
		"base_price": 340,
		"desc": "Tấm tranh thêu dải cực quang phát sáng dịu vào ban đêm.",
	},
	{
		"item_id": &"decor_sky_easel",
		"base_price": 220,
		"desc": "Giá vẽ gỗ kèm bức họa biển mây nhỏ xinh cho góc sáng tạo trong nhà.",
	},
]

const TOOL_ENCHANTMENT_SPECS: Dictionary = {
	&"durable": {
		"name": "Bùa Bền Bỉ",
		"desc": "Giảm 25% tiêu hao năng lượng khi dùng công cụ & câu cá.",
		"coins": 450,
		"materials": [
			{ "item_id": &"ore_thunder_shard", "count": 2 },
			{ "item_id": &"rare_light_silk", "count": 1 },
		],
	},
	&"bountiful": {
		"name": "Bùa Bội Thu",
		"desc": "+20% cơ hội rơi thêm +1 tài nguyên khi chặt cây, đập đá & đào quặng.",
		"coins": 650,
		"materials": [
			{ "item_id": &"ore_celestial_jade", "count": 2 },
			{ "item_id": &"ore_thunder_shard", "count": 2 },
		],
	},
	&"swift": {
		"name": "Bùa Nhanh Nhẹn",
		"desc": "Tăng +12% tốc độ di chuyển trên mọi hòn đảo và trong Tháp Mây.",
		"coins": 550,
		"materials": [
			{ "item_id": &"ore_celestial_jade", "count": 1 },
			{ "item_id": &"rare_light_silk", "count": 2 },
		],
	},
}

const SKY_CREATURE_SPECS: Dictionary = {
	"cloud_jelly": {
		"name": "Sứa Mây",
		"habitat": "Thánh Địa Tinh Thể • Đảo Rừng",
		"ability": "Hút sương đêm tạo Nước Mây tự tưới tối đa 4 ô đất xung quanh mỗi sáng sớm.",
		"sprite": "res://assets/sprites/animals/creature_cloud_jelly.png",
		"accent": Color(0.58, 0.88, 0.86, 1.0),
	},
	"storm_ram": {
		"name": "Cừu Sấm",
		"habitat": "Đảo Đỉnh Băng Tinh • Tàn Tích Cổ • Đảo Vàng",
		"ability": "Tích điện vào ngày Mưa/Gió hoặc Tầng Cực Quang để nhả ra +1 Tơ Ánh Sáng.",
		"sprite": "res://assets/sprites/animals/creature_storm_ram.png",
		"accent": Color(0.76, 0.68, 0.96, 1.0),
	},
	"terrapin_isle": {
		"name": "Rùa Đảo Mini",
		"habitat": "Thánh Địa Anh Đào • Đảo Đất Màu Mỡ • Đảo Hoang",
		"ability": "Cõng chậu đất mini trên mai — cầm hạt giống Click phải để trồng trực tiếp, tự tìm nắng và lớn nhanh gấp đôi (x2)!",
		"sprite": "res://assets/sprites/animals/creature_terrapin_isle.png",
		"accent": Color(0.68, 0.86, 0.48, 1.0),
	},
}

const CONDUIT_SYNERGY_SPECS: Dictionary = {
	&"special_anchorable_island": {
		"name": "Cộng Hưởng Tinh Thể",
		"short_tag": "✦ Tinh Thể x2",
		"island_name": "Thánh Địa Tinh Thể",
		"color": Color(0.76, 0.60, 0.96, 1.0),
		"description": "Máy chế biến (Phô mai / Mayonnaise) hoạt động nhanh gấp đôi (x2) và phát ánh sáng tinh thể dịu về đêm.",
	},
	&"frost_spire_island": {
		"name": "Luồng Gió Băng Tinh",
		"short_tag": "❄ Đồ Lạnh",
		"island_name": "Đảo Đỉnh Băng Tinh",
		"color": Color(0.58, 0.86, 0.98, 1.0),
		"description": "Luồng khí lạnh thổi về Đảo Nhà, mở khóa chế biến Đồ Lạnh (Kem Tuyết Mây & Phô Mai Băng) tại Lửa Trại.",
	},
	&"sakura_sanctuary_island": {
		"name": "Thụ Phấn Anh Đào",
		"short_tag": "❀ Bướm Mây",
		"island_name": "Đảo Thánh Địa Anh Đào",
		"color": Color(0.96, 0.68, 0.78, 1.0),
		"description": "Hút đàn bướm mây về tự thụ phấn trên Đảo Nhà: 35% tỉ lệ thu hoạch thêm +1 nông sản chất lượng cao.",
	},
	&"ancient_ruins_island": {
		"name": "Mạch Cổ Vật",
		"short_tag": "◈ Cổ Vật",
		"island_name": "Đảo Tàn Tích Cổ",
		"color": Color(0.92, 0.76, 0.44, 1.0),
		"description": "Tăng +30% tỉ lệ rơi thêm Quặng quý (Sắt/Vàng) hoặc Di Vật Cổ Đại khi khai thác đá/quặng trên đảo phụ.",
	},
}

var world_seed: int = 20261129
var last_spawned_day: int = 0
var balloon_tier: int = 1
var unlock_flags: Array[StringName] = []
var discovered_island_ids: Array[StringName] = []
var recent_spawn_ids: Array[StringName] = []
var active_instances: Dictionary = {} # instance_id -> IslandInstance
var departed_history: Array[String] = []
var notification_log: Array[Dictionary] = []
var merchant_day: int = 0
var merchant_offers: Array[Dictionary] = []
var merchant_orders: Array[Dictionary] = []
var home_animals: Array[Dictionary] = []
var watering_helper_state: Dictionary = { "hired": false, "paid_day": 0 }
var altitude_layer: int = AltitudeLayer.SUNWIND
var skyheart_unlocked: bool = false
var conduit_linked_islands: Array[String] = []
var sky_creatures: Array[Dictionary] = []
var discovered_sky_creatures: Array[String] = []
var cavern_max_floor: int = 0
var cavern_current_floor: int = 1
var cavern_claimed_chests: Array[int] = []
var npc_friendships: Dictionary = {} # npc_id (String) -> int hearts (0..5)
var npc_gifted_today: Array[String] = []
var npc_keepsakes_claimed: Array[String] = []
var tool_enchantments: Array[String] = [] # "durable", "bountiful", "swift"
var scout_balloons_unlocked: int = 0
var scout_missions: Dictionary = {} # String(slot_idx) -> Dictionary mission state
var grafted_satellites: Array[String] = [] # "hot_spring", "permafrost", "sakura_glade"
var hot_spring_used_day: int = 0
var lantern_wish_id: StringName = &""
var lantern_wish_color: String = "gold"
var lantern_wish_expire_day: int = 0

var _island_registry: Dictionary = {} # island_id (StringName) -> IslandData
var _helper_bg_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _helper_bg_minutes_left: float = 12.0
var _helper_bg_plots_since_rest: int = 0
var _helper_bg_rest_minutes_left: float = 0.0


func _ready() -> void:
	_helper_bg_rng.randomize()
	load_island_registry()
	_ensure_home_instance()
	ensure_merchant_stock_for_day(TimeManager.day)
	if not TimeManager.time_changed.is_connected(_on_time_changed):
		TimeManager.time_changed.connect(_on_time_changed)
	if not TimeManager.hour_changed.is_connected(_on_hour_changed):
		TimeManager.hour_changed.connect(_on_hour_changed)
	if not TimeManager.day_started.is_connected(_on_day_started):
		TimeManager.day_started.connect(_on_day_started)


func load_island_registry() -> void:
	_island_registry.clear()
	var seen: Dictionary = {}
	for raw_fn in ResourceLoader.list_directory(ISLANDS_DIR):
		var fn: String = String(raw_fn).trim_suffix(".remap")
		if seen.has(fn):
			continue
		if fn.ends_with(".tres") or fn.ends_with(".res"):
			seen[fn] = true
			var res: Resource = load(ISLANDS_DIR.path_join(fn))
			if res is IslandData:
				var data: IslandData = res as IslandData
				if data.island_id != &"":
					_island_registry[data.island_id] = data


func register_island_data(data: IslandData) -> void:
	if data != null and data.island_id != &"":
		_island_registry[data.island_id] = data


func get_island_data(data_id: StringName) -> IslandData:
	return _island_registry.get(data_id, null) as IslandData


func get_all_visiting_island_data() -> Array[IslandData]:
	var out: Array[IslandData] = []
	for res in _island_registry.values():
		var d: IslandData = res as IslandData
		if d != null and d.archetype != IslandData.IslandArchetype.HOME:
			out.append(d)
	out.sort_custom(func(a: IslandData, b: IslandData) -> bool:
		if a.required_balloon_tier != b.required_balloon_tier:
			return a.required_balloon_tier < b.required_balloon_tier
		return a.display_name < b.display_name
	)
	return out


func record_island_type_discovered(data_id: StringName) -> void:
	if data_id == &"" or data_id == HOME_DATA_ID:
		return
	if not discovered_island_ids.has(data_id):
		discovered_island_ids.append(data_id)


func get_instance(instance_id: String) -> IslandInstance:
	return active_instances.get(instance_id, null) as IslandInstance


const EXPANSION_DEFAULT_NAMES: Dictionary = {
	"home_west_workshop": "Đảo Phía Tây",
	"home_south_garden": "Đảo Phía Nam",
}


func is_home_expansion_id(instance_id: String) -> bool:
	return instance_id == "home_west_workshop" or instance_id == "home_south_garden"


func is_cottage_id(instance_id: String) -> bool:
	return instance_id == COTTAGE_INSTANCE_ID


func is_cavern_id(instance_id: String) -> bool:
	return instance_id == CAVERN_INSTANCE_ID


func get_or_create_cottage_instance() -> IslandInstance:
	if active_instances.has(COTTAGE_INSTANCE_ID):
		return active_instances[COTTAGE_INSTANCE_ID] as IslandInstance
	var inst: IslandInstance = IslandInstance.new()
	inst.instance_id = COTTAGE_INSTANCE_ID
	inst.data_id = HOME_DATA_ID
	inst.seed = 1
	inst.spawn_day = 1
	inst.state = IslandInstance.IslandState.ANCHORED
	active_instances[COTTAGE_INSTANCE_ID] = inst
	return inst


func get_expansion_display_name(instance_id: String) -> String:
	var inst: IslandInstance = get_instance(instance_id)
	if inst != null and not inst.custom_name.strip_edges().is_empty():
		return inst.custom_name.strip_edges()
	return String(EXPANSION_DEFAULT_NAMES.get(instance_id, instance_id))


func set_island_custom_name(instance_id: String, new_name: String) -> String:
	var inst: IslandInstance = get_or_create_expansion_instance(instance_id) if is_home_expansion_id(instance_id) else get_instance(instance_id)
	if inst == null:
		return ""
	var cleaned: String = new_name.strip_edges()
	if cleaned.length() > 24:
		cleaned = cleaned.substr(0, 24)
	inst.custom_name = cleaned
	return get_display_name_for_instance(inst)


func get_or_create_expansion_instance(instance_id: String) -> IslandInstance:
	if active_instances.has(instance_id):
		return active_instances[instance_id] as IslandInstance
	var inst: IslandInstance = IslandInstance.new()
	inst.instance_id = instance_id
	inst.data_id = HOME_DATA_ID
	inst.seed = 1
	inst.spawn_day = 1
	inst.state = IslandInstance.IslandState.ANCHORED
	active_instances[instance_id] = inst
	return inst


func get_all_active_instances() -> Array[IslandInstance]:
	var list: Array[IslandInstance] = []
	for inst in active_instances.values():
		if inst is IslandInstance:
			var typed: IslandInstance = inst as IslandInstance
			if is_home_expansion_id(typed.instance_id) or is_cottage_id(typed.instance_id):
				continue
			list.append(typed)
	list.sort_custom(func(a: IslandInstance, b: IslandInstance) -> bool:
		if a.instance_id == HOME_INSTANCE_ID:
			return true
		if b.instance_id == HOME_INSTANCE_ID:
			return false
		if a.state == IslandInstance.IslandState.ANCHORED and b.state != IslandInstance.IslandState.ANCHORED:
			return true
		if b.state == IslandInstance.IslandState.ANCHORED and a.state != IslandInstance.IslandState.ANCHORED:
			return false
		return a.spawn_day > b.spawn_day
	)
	return list


func reset_world(new_world_seed: int = 20261129) -> void:
	world_seed = new_world_seed
	last_spawned_day = 0
	balloon_tier = 1
	unlock_flags.clear()
	discovered_island_ids.clear()
	recent_spawn_ids.clear()
	active_instances.clear()
	departed_history.clear()
	notification_log.clear()
	merchant_day = 0
	merchant_offers.clear()
	merchant_orders.clear()
	home_animals.clear()
	watering_helper_state = { "hired": false, "paid_day": 0 }
	altitude_layer = AltitudeLayer.SUNWIND
	skyheart_unlocked = false
	conduit_linked_islands.clear()
	sky_creatures.clear()
	discovered_sky_creatures.clear()
	cavern_max_floor = 0
	cavern_current_floor = 1
	cavern_claimed_chests.clear()
	npc_friendships.clear()
	npc_gifted_today.clear()
	npc_keepsakes_claimed.clear()
	tool_enchantments.clear()
	scout_balloons_unlocked = 0
	scout_missions.clear()
	grafted_satellites.clear()
	hot_spring_used_day = 0
	lantern_wish_id = &""
	lantern_wish_color = "gold"
	lantern_wish_expire_day = 0
	_reset_helper_bg_timers()
	_ensure_home_instance()
	ensure_merchant_stock_for_day(1)
	animals_changed.emit()
	watering_helper_changed.emit()
	skyheart_unlocked_changed.emit(false)
	conduit_links_changed.emit()
	sky_creatures_changed.emit()
	cavern_state_changed.emit()
	if is_inside_tree():
		var qm_rst: Node = get_node_or_null("/root/QuestManager")
		if qm_rst != null and qm_rst.has_method("reset_quests"):
			qm_rst.call("reset_quests")


func _ensure_home_instance() -> void:
	if active_instances.has(HOME_INSTANCE_ID):
		return
	var home: IslandInstance = IslandInstance.new()
	home.instance_id = HOME_INSTANCE_ID
	home.data_id = HOME_DATA_ID
	home.seed = 1
	home.spawn_day = 1
	home.state = IslandInstance.IslandState.ANCHORED
	active_instances[HOME_INSTANCE_ID] = home


func _on_day_started(new_day: int) -> void:
	_advance_unloaded_island_crops()
	advance_animals_new_day()
	advance_sky_creatures_new_day(TimeManager.current_weather)
	_reset_helper_bg_timers()
	var helper_msg: String = process_watering_helper_new_day(new_day, TimeManager.current_weather)
	if not helper_msg.is_empty():
		_log_notification(new_day, TimeManager.START_HOUR, "helper", helper_msg)
	update_lifecycles(new_day, TimeManager.START_HOUR)
	try_spawn_daily_island(new_day)
	if is_merchant_present(new_day):
		ensure_merchant_stock_for_day(new_day)
		merchant_arrived.emit(new_day)
		_log_notification(new_day, TimeManager.START_HOUR, "merchant", "Thương nhân Khinh khí cầu Pip đã ghé bến Đảo Nhà!")
	merchant_state_changed.emit()
	npc_gifted_today.clear()
	if is_lumi_present(new_day):
		_log_notification(new_day, TimeManager.START_HOUR, "visitor", "Họa sĩ Mây Lumi đã cập Bến Cảng Mây Đảo Nhà!")
	if is_bram_present(new_day):
		_log_notification(new_day, TimeManager.START_HOUR, "visitor", "Thợ rèn Bầu Trời Bram đã cập Bến Cảng Mây Đảo Nhà!")
	visitor_state_changed.emit()


func _advance_unloaded_island_crops() -> void:
	var gm: Node = get_node_or_null("/root/GameManager")
	var current_id: String = String(gm.get("current_island_id")) if gm != null else ""
	var inv: Node = get_node_or_null("/root/InventoryManager")
	var tm: Node = get_node_or_null("/root/TimeManager")
	var is_raining: bool = (tm != null and int(tm.get("current_weather")) == 1)
	for inst_v in active_instances.values():
		var inst: IslandInstance = inst_v as IslandInstance
		if inst == null or inst.instance_id == current_id or inst.farm_plots.is_empty():
			continue
		for k in inst.farm_plots.keys().duplicate():
			var raw: Variant = inst.farm_plots[k]
			if not (raw is Dictionary):
				continue
			var plot: FarmPlotData = FarmPlotData.from_dict(raw as Dictionary)
			var crop_data: CropData = null
			if plot.has_crop() and inv != null:
				crop_data = inv.call("get_crop_data", plot.crop_id) as CropData
			var was_watered: bool = plot.watered
			plot.advance_day(crop_data)
			if was_watered and plot.has_crop() and crop_data != null and not plot.is_mature(crop_data):
				var sun_chance: float = get_altitude_sun_growth_bonus_chance()
				if sun_chance > 0.0 and randf() < sun_chance:
					plot.watered = true
					plot.advance_day(crop_data)
			if not plot.tilled:
				inst.farm_plots.erase(k)
				continue
			if is_raining and plot.tilled:
				plot.watered = true
			inst.farm_plots[k] = plot.to_dict()


func _on_hour_changed(cur_day: int, cur_hour: int) -> void:
	if cur_hour == SPAWN_HOUR:
		try_spawn_daily_island(cur_day)
	update_lifecycles(cur_day, cur_hour)


## Spawns exactly ONE visiting island for `target_day`.
## GDD Invariant: if `target_day <= last_spawned_day`, NEVER rerolls or spawns a second island.
func try_spawn_daily_island(target_day: int) -> IslandInstance:
	if target_day <= last_spawned_day:
		return null

	var chosen: IslandData = _pick_weighted_candidate(target_day)
	if chosen == null:
		return null

	last_spawned_day = target_day
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = world_seed + target_day * 7919

	var inst: IslandInstance = IslandInstance.new()
	inst.instance_id = "day_%03d_%s" % [target_day, String(chosen.island_id)]
	inst.data_id = chosen.island_id
	inst.seed = rng.randi()
	inst.scene_variant_index = 0 if chosen.scene_paths.is_empty() else rng.randi_range(0, chosen.scene_paths.size() - 1)
	inst.spawn_day = target_day
	inst.accessible_day = target_day
	inst.accessible_hour = ACCESSIBLE_HOUR
	inst.depart_day = target_day + maxi(1, chosen.accessible_duration_days)
	inst.depart_hour = DEFAULT_DEPART_HOUR
	inst.state = IslandInstance.IslandState.APPROACHING
	inst.discovered = false

	active_instances[inst.instance_id] = inst
	recent_spawn_ids.append(chosen.island_id)
	if recent_spawn_ids.size() > 2:
		recent_spawn_ids.remove_at(0)

	var msg: String = "Một Đảo Bí Ẩn đang tiến đến (sẵn sàng lúc 08:00)."
	_log_notification(target_day, TimeManager.get_hour(), "spawn", msg)
	island_spawned.emit(inst)
	return inst


func get_display_name_for_instance(inst: IslandInstance) -> String:
	if inst == null:
		return "Đảo Bí Ẩn"
	if not inst.custom_name.strip_edges().is_empty():
		return inst.custom_name.strip_edges()
	if EXPANSION_DEFAULT_NAMES.has(inst.instance_id):
		return String(EXPANSION_DEFAULT_NAMES[inst.instance_id])
	if not inst.is_revealed():
		return "Đảo Bí Ẩn"
	var data: IslandData = get_island_data(inst.data_id)
	return data.display_name if data != null else inst.instance_id


func mark_island_discovered(instance_id: String) -> bool:
	var inst: IslandInstance = get_instance(instance_id)
	if inst == null or inst.is_revealed():
		return false
	inst.discovered = true
	record_island_type_discovered(inst.data_id)
	var data: IslandData = get_island_data(inst.data_id)
	var real_name: String = data.display_name if data != null else inst.instance_id
	_log_notification(TimeManager.day, TimeManager.get_hour(), "discover", "Đã khám phá đảo mới: %s!" % real_name)
	return true


func _pick_weighted_candidate(target_day: int) -> IslandData:
	var all_spawnable: Array[IslandData] = []
	var filtered: Array[IslandData] = []
	var last_id: StringName = recent_spawn_ids[recent_spawn_ids.size() - 1] if not recent_spawn_ids.is_empty() else &""

	for data in _island_registry.values():
		if not (data is IslandData):
			continue
		var d: IslandData = data as IslandData
		if d.spawn_weight <= 0 or d.archetype == IslandData.IslandArchetype.HOME:
			continue
		if d.unlock_flag != &"" and not unlock_flags.has(d.unlock_flag):
			continue
		if d.can_anchor and _is_data_id_already_anchored(d.island_id):
			continue
		all_spawnable.append(d)
		if d.island_id != last_id:
			filtered.append(d)

	# GDD Fallback: if anti-repeat filtered everything out, fall back to any valid spawnable island
	var pool: Array[IslandData] = filtered if not filtered.is_empty() else all_spawnable
	if pool.is_empty():
		return null

	pool.sort_custom(func(a: IslandData, b: IslandData) -> bool:
		return String(a.island_id) < String(b.island_id)
	)

	var total_weight: int = 0
	for d in pool:
		total_weight += d.spawn_weight

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = world_seed + target_day * 104729
	var roll: int = rng.randi_range(1, total_weight)
	var acc: int = 0
	for d in pool:
		acc += d.spawn_weight
		if roll <= acc:
			return d
	return pool[pool.size() - 1]


func _is_data_id_already_anchored(data_id: StringName) -> bool:
	for inst in active_instances.values():
		if inst is IslandInstance:
			var i: IslandInstance = inst as IslandInstance
			if i.data_id == data_id and i.state == IslandInstance.IslandState.ANCHORED:
				return true
	return false


func update_lifecycles(current_day: int, current_hour: int, player_island_override: String = "") -> void:
	var to_remove: Array[String] = []
	var current_player_island: String = player_island_override if not player_island_override.is_empty() else (
		GameManager.current_island_id if GameManager != null else HOME_INSTANCE_ID
	)

	for inst_id in active_instances.keys():
		var inst: IslandInstance = active_instances[inst_id] as IslandInstance
		if inst == null:
			continue
		if inst.state == IslandInstance.IslandState.ANCHORED or inst.state == IslandInstance.IslandState.DEPARTED:
			continue

		var display_name: String = get_display_name_for_instance(inst)

		# APPROACHING -> ACCESSIBLE
		if inst.state == IslandInstance.IslandState.APPROACHING:
			var now_total: int = current_day * 24 + current_hour
			var ready_total: int = inst.accessible_day * 24 + inst.accessible_hour
			if now_total >= ready_total:
				var old_s: IslandInstance.IslandState = inst.state
				inst.state = IslandInstance.IslandState.ACCESSIBLE
				island_state_changed.emit(inst.instance_id, old_s, inst.state)
				_log_notification(current_day, current_hour, "accessible", "%s đã vào tầm — có thể khởi hành!" % display_name)

		var rem_hours: int = inst.get_remaining_hours(current_day, current_hour)

		if rem_hours <= WARN_ONE_DAY_HOURS and rem_hours > WARN_TWO_HOURS and not inst.warned_one_day:
			inst.warned_one_day = true
			var w1: String = "%s sẽ rời vùng trời sau khoảng 1 ngày." % display_name
			_log_notification(current_day, current_hour, "warning", w1)
			island_warning.emit(inst.instance_id, w1)

		if rem_hours <= WARN_TWO_HOURS and not inst.warned_two_hours:
			inst.warned_two_hours = true
			if inst.state != IslandInstance.IslandState.DEPARTING:
				var old_s2: IslandInstance.IslandState = inst.state
				inst.state = IslandInstance.IslandState.DEPARTING
				island_state_changed.emit(inst.instance_id, old_s2, inst.state)
			var w2: String = "Cảnh báo: %s sắp rời đi trong khoảng 2 giờ!" % display_name
			_log_notification(current_day, current_hour, "warning", w2)
			island_warning.emit(inst.instance_id, w2)

		if rem_hours <= 0:
			# GDD Invariant #3: NEVER remove or eject player while they are still on the island!
			if current_player_island == inst.instance_id:
				if inst.state != IslandInstance.IslandState.DEPARTING:
					var old_s3: IslandInstance.IslandState = inst.state
					inst.state = IslandInstance.IslandState.DEPARTING
					island_state_changed.emit(inst.instance_id, old_s3, inst.state)
			else:
				var old_s4: IslandInstance.IslandState = inst.state
				inst.state = IslandInstance.IslandState.DEPARTED
				departed_history.append(inst.instance_id)
				to_remove.append(inst.instance_id)
				island_state_changed.emit(inst.instance_id, old_s4, inst.state)
				_log_notification(current_day, current_hour, "departed", "%s đã rời khỏi vùng trời." % display_name)

	for rem_id in to_remove:
		active_instances.erase(rem_id)


## Called when the player leaves an island; finalizes any expired DEPARTING island safely.
func finalize_departing_island_if_needed(left_island_id: String, current_day: int, current_hour: int) -> void:
	if left_island_id == HOME_INSTANCE_ID or not active_instances.has(left_island_id):
		return
	var inst: IslandInstance = active_instances[left_island_id] as IslandInstance
	if inst == null or inst.state == IslandInstance.IslandState.ANCHORED:
		return
	if inst.get_remaining_hours(current_day, current_hour) <= 0:
		var old_s: IslandInstance.IslandState = inst.state
		inst.state = IslandInstance.IslandState.DEPARTED
		departed_history.append(inst.instance_id)
		active_instances.erase(left_island_id)
		island_state_changed.emit(left_island_id, old_s, inst.state)


func can_travel_to(instance_id: String, from_dock: bool = true) -> Dictionary:
	var cur_island: String = GameManager.current_island_id if GameManager != null else HOME_INSTANCE_ID
	if instance_id == cur_island:
		return { "allowed": false, "reason": "Bạn đang đứng trên hòn đảo này." }

	if GameManager != null and GameManager.session_state == GameManager.SessionState.TRAVELING:
		return { "allowed": false, "reason": "Khinh khí cầu đang chuyển cảnh." }

	if not from_dock:
		return { "allowed": false, "reason": "Hãy đến Bến khinh khí cầu để khởi hành." }

	# Return home is ALWAYS free & allowed
	if instance_id == HOME_INSTANCE_ID:
		return { "allowed": true, "reason": "" }

	var inst: IslandInstance = get_instance(instance_id)
	if inst == null:
		return { "allowed": false, "reason": "Đảo đã rời khỏi vùng trời." }

	if inst.state == IslandInstance.IslandState.APPROACHING:
		return { "allowed": false, "reason": "Đảo đang tiến đến (sẵn sàng lúc %02d:00)." % inst.accessible_hour }
	if inst.state == IslandInstance.IslandState.DEPARTED:
		return { "allowed": false, "reason": "Đảo đã rời khỏi vùng trời." }

	var data: IslandData = get_island_data(inst.data_id)
	if data != null and balloon_tier < data.required_balloon_tier:
		return {
			"allowed": false,
			"reason": "Thiếu cấp khinh khí cầu (cần Cấp %d, hiện Cấp %d)." % [data.required_balloon_tier, balloon_tier],
		}

	return { "allowed": true, "reason": "" }


func anchor_island(instance_id: String) -> Dictionary:
	var inst: IslandInstance = get_instance(instance_id)
	if inst == null:
		return { "ok": false, "reason": "Không tìm thấy đảo để neo." }
	if inst.state == IslandInstance.IslandState.ANCHORED:
		return { "ok": false, "reason": "Hòn đảo này đã được neo vĩnh viễn." }

	var data: IslandData = get_island_data(inst.data_id)
	if data == null or not data.can_anchor:
		return { "ok": false, "reason": "Đảo thường không hỗ trợ Neo trời." }

	var old_s: IslandInstance.IslandState = inst.state
	inst.state = IslandInstance.IslandState.ANCHORED
	island_state_changed.emit(inst.instance_id, old_s, inst.state)
	island_anchored.emit(inst.instance_id)
	_log_notification(TimeManager.day, TimeManager.get_hour(), "anchored", "Đã neo vĩnh viễn %s vào quần đảo!" % data.display_name)
	return { "ok": true, "reason": "" }


func _log_notification(log_day: int, log_hour: int, kind: String, text: String) -> void:
	var entry: Dictionary = {
		"day": log_day,
		"hour": log_hour,
		"kind": kind,
		"text": text,
	}
	notification_log.push_front(entry)
	if notification_log.size() > MAX_NOTIFICATION_LOG:
		notification_log.pop_back()
	notification_logged.emit(entry)


static func is_season_festival_day(day: int) -> bool:
	return day >= 1 and (day % 7 == 0)


static func is_meteor_shower_active(day: int, hour: int) -> bool:
	return is_season_festival_day(day) and hour >= METEOR_SHOWER_START_HOUR


func is_merchant_present(day: int) -> bool:
	return day >= MERCHANT_FIRST_DAY and ((day % MERCHANT_INTERVAL_DAYS == 0) or is_season_festival_day(day))


func get_next_merchant_day(current_day: int) -> int:
	if current_day < MERCHANT_FIRST_DAY:
		return MERCHANT_FIRST_DAY
	var d: int = current_day + 1
	while not is_merchant_present(d):
		d += 1
	return d


func ensure_merchant_stock_for_day(day: int) -> void:
	if not is_merchant_present(day):
		return
	if merchant_day == day and not merchant_offers.is_empty():
		return

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(world_seed) ^ int(day * 92821) ^ 0x51A7

	merchant_offers.clear()
	merchant_orders.clear()

	# Pick 2 rare/specialty seeds deterministically
	var seed_indices: Array[int] = []
	for i in range(MERCHANT_RARE_SEED_POOL.size()):
		seed_indices.append(i)
	for _k in range(mini(2, seed_indices.size())):
		var pick: int = rng.randi_range(0, seed_indices.size() - 1)
		var spec: Dictionary = MERCHANT_RARE_SEED_POOL[seed_indices[pick]]
		seed_indices.remove_at(pick)
		merchant_offers.append({
			"item_id": String(spec["item_id"]),
			"price": int(spec["price"]),
			"stock": int(spec["stock"]),
			"max_stock": int(spec["stock"]),
			"tag": String(spec["tag"]),
		})

	# Pick 2 decor/food specialties deterministically
	var goods_indices: Array[int] = []
	for i in range(MERCHANT_GOODS_POOL.size()):
		goods_indices.append(i)
	for _k in range(mini(2, goods_indices.size())):
		var pick: int = rng.randi_range(0, goods_indices.size() - 1)
		var spec: Dictionary = MERCHANT_GOODS_POOL[goods_indices[pick]]
		goods_indices.remove_at(pick)
		merchant_offers.append({
			"item_id": String(spec["item_id"]),
			"price": int(spec["price"]),
			"stock": int(spec["stock"]),
			"max_stock": int(spec["stock"]),
			"tag": String(spec["tag"]),
		})

	# Pick 3 high-value Sky Orders (1.6x base sell price)
	var inv_mgr: Node = get_node_or_null("/root/InventoryManager") if is_inside_tree() else null
	var order_indices: Array[int] = []
	for i in range(MERCHANT_ORDER_POOL.size()):
		order_indices.append(i)
	for _k in range(mini(3, order_indices.size())):
		var pick: int = rng.randi_range(0, order_indices.size() - 1)
		var spec: Dictionary = MERCHANT_ORDER_POOL[order_indices[pick]]
		order_indices.remove_at(pick)
		var item_id_str: String = String(spec["item_id"])
		var qty: int = rng.randi_range(int(spec["min_qty"]), int(spec["max_qty"]))
		var base_price: int = 10
		if inv_mgr != null and inv_mgr.has_method("get_item_data"):
			var item_data: ItemData = inv_mgr.call("get_item_data", StringName(item_id_str)) as ItemData
			if item_data != null and item_data.sell_price > 0:
				base_price = item_data.sell_price
		var mult: float = MERCHANT_FESTIVAL_ORDER_MULTIPLIER if is_season_festival_day(day) else MERCHANT_ORDER_MULTIPLIER
		var reward: int = maxi(25, int(round(float(base_price * qty) * mult)))
		merchant_orders.append({
			"item_id": item_id_str,
			"quantity": qty,
			"reward_coins": reward,
			"completed": false,
		})

	merchant_day = day


func buy_merchant_offer(offer_index: int) -> Dictionary:
	if offer_index < 0 or offer_index >= merchant_offers.size():
		return { "ok": false, "message": "Món hàng không tồn tại." }
	var offer: Dictionary = merchant_offers[offer_index]
	var stock: int = int(offer.get("stock", 0))
	if stock <= 0:
		return { "ok": false, "message": "Món này đã hết hàng trong chuyến này!" }
	var price: int = get_discounted_price(&"pip", int(offer.get("price", 0)))
	var item_id: StringName = StringName(String(offer.get("item_id", "")))
	if InventoryManager.coins < price:
		return { "ok": false, "message": "Không đủ Xu (cần %d Xu)." % price }
	if not InventoryManager.can_add_item(item_id, 1):
		return { "ok": false, "message": "Túi đồ đã đầy!" }
	InventoryManager.add_coins(-price)
	InventoryManager.add_item(item_id, 1)
	offer["stock"] = stock - 1
	merchant_offers[offer_index] = offer
	merchant_state_changed.emit()
	var data: ItemData = InventoryManager.get_item_data(item_id)
	var nm: String = data.display_name if data != null else String(item_id)
	return { "ok": true, "message": "Đã mua %s (-%d Xu)!" % [nm, price] }


func fulfill_merchant_order(order_index: int) -> Dictionary:
	if order_index < 0 or order_index >= merchant_orders.size():
		return { "ok": false, "message": "Đơn hàng không tồn tại." }
	var order: Dictionary = merchant_orders[order_index]
	if bool(order.get("completed", false)):
		return { "ok": false, "message": "Đơn hàng này đã hoàn thành!" }
	var item_id: StringName = StringName(String(order.get("item_id", "")))
	var qty: int = int(order.get("quantity", 1))
	var reward: int = int(order.get("reward_coins", 0))
	if InventoryManager.count_item(item_id) < qty:
		return { "ok": false, "message": "Chưa đủ vật phẩm để giao đơn này." }
	InventoryManager.remove_item(item_id, qty)
	InventoryManager.add_coins(reward)
	order["completed"] = true
	merchant_orders[order_index] = order
	merchant_state_changed.emit()
	var data: ItemData = InventoryManager.get_item_data(item_id)
	var nm: String = data.display_name if data != null else String(item_id)
	return { "ok": true, "message": "Đã giao %s x%d (+%d Xu)!" % [nm, qty, reward] }


func is_coop_expanded() -> bool:
	return unlock_flags.has(COOP_EXPANSION_FLAG)


func get_max_home_animals() -> int:
	return MAX_HOME_ANIMALS_EXPANDED if is_coop_expanded() else MAX_HOME_ANIMALS


func buy_coop_expansion() -> Dictionary:
	if is_coop_expanded():
		return { "ok": false, "message": "Chuồng thú Đảo Nhà đã được mở rộng tối đa (10 bé) rồi!" }
	if InventoryManager.coins < COOP_EXPANSION_COST:
		return { "ok": false, "message": "Không đủ Xu! Cần %d Xu để mở rộng chuồng thú." % COOP_EXPANSION_COST }
	InventoryManager.add_coins(-COOP_EXPANSION_COST)
	if not unlock_flags.has(COOP_EXPANSION_FLAG):
		unlock_flags.append(COOP_EXPANSION_FLAG)
	animals_changed.emit()
	return { "ok": true, "message": "Đã mở rộng Chuồng Thú lên tối đa %d bé (-%d Xu)!" % [MAX_HOME_ANIMALS_EXPANDED, COOP_EXPANSION_COST] }


func rename_animal(uid: String, new_name: String) -> Dictionary:
	var cleaned: String = new_name.strip_edges()
	if cleaned.is_empty():
		return { "ok": false, "message": "Tên vật nuôi không được để trống." }
	if cleaned.length() > 18:
		cleaned = cleaned.substr(0, 18)
	for i in range(home_animals.size()):
		var animal: Dictionary = home_animals[i]
		if String(animal.get("uid", "")) == uid:
			animal["name"] = cleaned
			home_animals[i] = animal
			animals_changed.emit()
			return { "ok": true, "message": "Đã đổi tên bé thành '%s'!" % cleaned }
	return { "ok": false, "message": "Không tìm thấy vật nuôi." }


static func get_stardust_flag(day: int, idx: int) -> StringName:
	return StringName("stardust_d%d_%d" % [day, idx])


func is_stardust_collected(day: int, idx: int) -> bool:
	return unlock_flags.has(get_stardust_flag(day, idx))


func collect_stardust(day: int, idx: int) -> Dictionary:
	var flag: StringName = get_stardust_flag(day, idx)
	if unlock_flags.has(flag):
		return { "ok": false, "message": "Cụm Bụi Sao này đã được nhặt rồi." }
	if not InventoryManager.can_add_item(&"rare_stardust", 1):
		InventoryManager.inventory_full.emit(&"rare_stardust")
		return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước khi nhặt Bụi Sao Băng." }
	InventoryManager.add_item(&"rare_stardust", 1)
	if not unlock_flags.has(flag):
		unlock_flags.append(flag)
	return { "ok": true, "item_id": &"rare_stardust", "message": "Nhặt được +1 Bụi Sao Băng lấp lánh!" }


func buy_animal(species: String) -> Dictionary:
	if not ANIMAL_SPECS.has(species):
		return { "ok": false, "message": "Loài vật nuôi không hợp lệ." }
	var cap: int = get_max_home_animals()
	if home_animals.size() >= cap:
		return { "ok": false, "message": "Đảo Nhà đã đủ %d/%d vật nuôi!" % [home_animals.size(), cap] }
	var spec: Dictionary = ANIMAL_SPECS[species]
	var price: int = int(spec["price"])
	if InventoryManager.coins < price:
		return { "ok": false, "message": "Không đủ Xu (cần %d Xu)." % price }
	InventoryManager.add_coins(-price)
	var idx: int = home_animals.size()
	var uid: String = "%s_%d_%d" % [species, Time.get_ticks_msec(), idx]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var spawn_pos: Vector2 = Vector2(rng.randf_range(76.0, 348.0), rng.randf_range(118.0, 232.0))
	for _attempt in range(12):
		var cand: Vector2 = Vector2(rng.randf_range(76.0, 348.0), rng.randf_range(118.0, 232.0))
		var too_close: bool = false
		for existing in home_animals:
			if existing is Dictionary:
				var ex_pos: Vector2 = Vector2(float((existing as Dictionary).get("x", 0.0)), float((existing as Dictionary).get("y", 0.0)))
				if cand.distance_to(ex_pos) < 28.0:
					too_close = true
					break
		if not too_close:
			spawn_pos = cand
			break
	home_animals.append({
		"uid": uid,
		"species": species,
		"name": String(spec["name"]),
		"petted_today": false,
		"has_product": false,
		"hearts": 1.0,
		"x": spawn_pos.x,
		"y": spawn_pos.y,
	})
	animals_changed.emit()
	return { "ok": true, "message": "Đã nhận nuôi %s (-%d Xu)! Hãy vuốt ve bé mỗi ngày nhé." % [String(spec["name"]), price] }


func update_animal_position(uid: String, pos: Vector2) -> void:
	for i in range(home_animals.size()):
		var animal: Dictionary = home_animals[i]
		if String(animal.get("uid", "")) == uid:
			animal["x"] = pos.x
			animal["y"] = pos.y
			home_animals[i] = animal
			return


func interact_animal(uid: String) -> Dictionary:
	for i in range(home_animals.size()):
		var animal: Dictionary = home_animals[i]
		if String(animal.get("uid", "")) != uid:
			continue
		var species: String = String(animal.get("species", "chicken"))
		var spec: Dictionary = ANIMAL_SPECS.get(species, ANIMAL_SPECS["chicken"])
		var aname: String = String(animal.get("name", spec["name"]))
		var prod_id: StringName = StringName(String(spec["product_id"]))
		var prod_name: String = String(spec["product_name"])

		if bool(animal.get("has_product", false)):
			var hearts: float = float(animal.get("hearts", 1.0))
			var qty: int = 1
			var base_dbl: float = ANIMAL_DOUBLE_DROP_CHANCE if hearts >= float(MAX_ANIMAL_HEARTS) else 0.0
			var total_dbl: float = clampf(base_dbl + get_altitude_animal_double_bonus(), 0.0, 1.0)
			if total_dbl > 0.0 and randf() < total_dbl:
				qty = 2
			if not InventoryManager.can_add_item(prod_id, qty):
				if qty > 1 and InventoryManager.can_add_item(prod_id, 1):
					qty = 1
				else:
					InventoryManager.inventory_full.emit(prod_id)
					return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước khi thu %s." % prod_name }
			InventoryManager.add_item(prod_id, qty)
			animal["has_product"] = false
			home_animals[i] = animal
			animals_changed.emit()
			var col_msg: String = "Thu được x2 %s từ %s (%s tim thưởng gấp đôi)!" % [prod_name, aname, _format_hearts(hearts)] if qty == 2 else "Thu được +1 %s từ %s!" % [prod_name, aname]
			return {
				"ok": true,
				"collected": true,
				"quantity": qty,
				"item_id": prod_id,
				"message": col_msg,
			}

		if not bool(animal.get("petted_today", false)):
			animal["petted_today"] = true
			var heart_gain: float = ANIMAL_PET_HEART_GAIN * (2.0 if has_satellite(&"sakura_glade") else 1.0)
			animal["hearts"] = minf(float(MAX_ANIMAL_HEARTS), float(animal.get("hearts", 1.0)) + heart_gain)
			home_animals[i] = animal
			animals_changed.emit()
			if is_inside_tree():
				var qm_pet: Node = get_node_or_null("/root/QuestManager")
				if qm_pet != null:
					qm_pet.call("record_action", "petted", 1)
			return {
				"ok": true,
				"petted": true,
				"message": "Đã vuốt ve %s (%s/%d tim)! Sáng mai sẽ có %s." % [aname, _format_hearts(float(animal["hearts"])), MAX_ANIMAL_HEARTS, prod_name],
			}

		return {
			"ok": true,
			"already_petted": true,
			"message": "%s đang rất vui vẻ (%s/%d tim)! Sáng mai sẽ có %s." % [aname, _format_hearts(float(animal.get("hearts", 1.0))), MAX_ANIMAL_HEARTS, prod_name],
		}
	return { "ok": false, "message": "Không tìm thấy vật nuôi." }


static func _format_hearts(h: float) -> String:
	return str(int(floor(h)))


func advance_animals_new_day() -> void:
	if home_animals.is_empty():
		return
	for i in range(home_animals.size()):
		var animal: Dictionary = home_animals[i]
		if bool(animal.get("petted_today", false)):
			animal["has_product"] = true
		else:
			animal["hearts"] = maxf(0.0, float(animal.get("hearts", 1.0)) - 1.0)
		animal["petted_today"] = false
		home_animals[i] = animal
	animals_changed.emit()


func is_watering_helper_unlocked(day: int = -1) -> bool:
	var d: int = day if day > 0 else TimeManager.day
	return d >= HELPER_UNLOCK_DAY and balloon_tier >= HELPER_UNLOCK_BALLOON_TIER


func get_watering_helper_daily_wage(weather: int = -1) -> int:
	var w: int = weather if weather >= 0 else TimeManager.current_weather
	if w == TimeManager.WeatherType.SNOW:
		return HELPER_WAGE_SNOW
	return HELPER_WAGE_NORMAL


func is_watering_helper_hired() -> bool:
	return bool(watering_helper_state.get("hired", false))


func hire_watering_helper(day: int = -1, weather: int = -1) -> Dictionary:
	var d: int = day if day > 0 else TimeManager.day
	var w: int = weather if weather >= 0 else TimeManager.current_weather
	if not is_watering_helper_unlocked(d):
		return { "ok": false, "message": "Tí Mây chỉ xuất hiện từ Mùa Hạ Năm 1 khi đã nâng Khinh khí cầu Cấp 2." }
	if is_watering_helper_hired():
		return { "ok": false, "message": "Bạn đang thuê Tí Mây tưới cây rồi." }

	var wage: int = get_watering_helper_daily_wage(w)
	var already_paid_today: bool = int(watering_helper_state.get("paid_day", 0)) >= d
	if not already_paid_today:
		if InventoryManager.coins < wage:
			return { "ok": false, "message": "Không đủ Xu để thuê Tí Mây (cần %d Xu)." % wage }
		InventoryManager.add_coins(-wage)
		watering_helper_state["paid_day"] = d

	watering_helper_state["hired"] = true
	watering_helper_changed.emit()
	if already_paid_today:
		return { "ok": true, "message": "Đã nối lại hợp đồng thuê Tí Mây hôm nay (không trừ thêm Xu)." }
	if w == TimeManager.WeatherType.RAIN:
		return { "ok": true, "message": "Đã thuê Tí Mây (-%d Xu)! Trời đang mưa nên bé sẽ che ô cười thầm nhé~" % wage }
	if w == TimeManager.WeatherType.SNOW:
		return { "ok": true, "message": "Đã thuê Tí Mây (-%d Xu, phụ phí ngày tuyết)! Bé sẽ tưới vườn mỗi 10–20 phút." % wage }
	return { "ok": true, "message": "Đã thuê Tí Mây tưới cây (-%d Xu/ngày)! Bé sẽ tự đi tưới mỗi 10–20 phút." % wage }


func dismiss_watering_helper() -> Dictionary:
	if not is_watering_helper_hired():
		return { "ok": false, "message": "Hiện chưa thuê Tí Mây." }
	watering_helper_state["hired"] = false
	watering_helper_changed.emit()
	return { "ok": true, "message": "Đã dừng thuê Tí Mây (sáng mai sẽ không tự trừ Xu nữa)." }


func process_watering_helper_new_day(day: int, weather: int) -> String:
	if not is_watering_helper_hired():
		return ""
	if not is_watering_helper_unlocked(day):
		return ""
	if int(watering_helper_state.get("paid_day", 0)) >= day:
		return ""

	var wage: int = get_watering_helper_daily_wage(weather)
	if InventoryManager.coins < wage:
		watering_helper_state["hired"] = false
		watering_helper_changed.emit()
		return "Không đủ %d Xu gia hạn thuê Tí Mây hôm nay — hợp đồng đã tự tạm dừng." % wage

	InventoryManager.add_coins(-wage)
	watering_helper_state["paid_day"] = day
	watering_helper_changed.emit()
	if weather == TimeManager.WeatherType.RAIN:
		return "Trời mưa nhưng Tí Mây vẫn nhận %d Xu tiền công hôm nay (đang che ô cười thầm)!" % wage
	if weather == TimeManager.WeatherType.SNOW:
		return "Đã trừ %d Xu (phụ phí ngày tuyết) tiền thuê Tí Mây tưới cây hôm nay." % wage
	return "Đã trừ %d Xu tiền thuê Tí Mây tưới cây hôm nay." % wage


func _reset_helper_bg_timers() -> void:
	_helper_bg_minutes_left = _helper_bg_rng.randf_range(10.0, 20.0)
	_helper_bg_plots_since_rest = 0
	_helper_bg_rest_minutes_left = 0.0


func _on_time_changed(_day: int, _hour: int, _minute: int) -> void:
	tick_watering_helper_background(float(TimeManager.minutes_per_tick))


## Continues watering Home Island farm plots in the background while the player
## is away on any expansion island or visiting/flying island.
func tick_watering_helper_background(elapsed_game_minutes: float) -> bool:
	if elapsed_game_minutes <= 0.0:
		return false
	if not is_watering_helper_hired() or not is_watering_helper_unlocked(TimeManager.day):
		return false
	if TimeManager.current_weather == TimeManager.WeatherType.RAIN:
		return false
	var gm: Node = get_node_or_null("/root/GameManager")
	var current_id: String = String(gm.get("current_island_id")) if gm != null else HOME_INSTANCE_ID
	if current_id == HOME_INSTANCE_ID:
		return false

	if _helper_bg_rest_minutes_left > 0.0:
		_helper_bg_rest_minutes_left = maxf(0.0, _helper_bg_rest_minutes_left - elapsed_game_minutes)
		return false

	_helper_bg_minutes_left -= elapsed_game_minutes
	if _helper_bg_minutes_left > 0.0:
		return false

	var watered_any: bool = _water_one_home_plot_in_background()
	_helper_bg_minutes_left = _helper_bg_rng.randf_range(10.0, 20.0)
	if watered_any:
		_helper_bg_plots_since_rest += 1
		if _helper_bg_plots_since_rest >= 5:
			_helper_bg_plots_since_rest = 0
			if _helper_bg_rng.randf() < 0.30:
				_helper_bg_rest_minutes_left = 30.0
	return watered_any


func _water_one_home_plot_in_background() -> bool:
	var home_inst: IslandInstance = get_instance(HOME_INSTANCE_ID)
	if home_inst == null or home_inst.farm_plots.is_empty():
		return false
	var fallback_key: String = ""
	for k in home_inst.farm_plots.keys():
		var raw: Variant = home_inst.farm_plots[k]
		if not (raw is Dictionary):
			continue
		var pd: Dictionary = raw as Dictionary
		if not bool(pd.get("tilled", false)) or bool(pd.get("watered", false)):
			continue
		# Prefer watering planted crops first, fall back to empty tilled soil
		if not String(pd.get("crop_id", "")).is_empty():
			pd["watered"] = true
			home_inst.farm_plots[k] = pd
			return true
		if fallback_key.is_empty():
			fallback_key = String(k)
	if not fallback_key.is_empty():
		var fb: Dictionary = home_inst.farm_plots[fallback_key] as Dictionary
		fb["watered"] = true
		home_inst.farm_plots[fallback_key] = fb
		return true
	return false


# --- P14: Skyheart Core (Lõi Khinh Đảo) & 3 Cloud Altitude Layers ---

func get_altitude_spec(layer: int = -1) -> Dictionary:
	var idx: int = clampi(layer if layer >= 0 else altitude_layer, 0, 2)
	return ALTITUDE_SPECS.get(idx, ALTITUDE_SPECS[AltitudeLayer.SUNWIND]) as Dictionary


func get_altitude_meters(layer: int = -1) -> int:
	return int(get_altitude_spec(layer).get("meters", 2500))


func get_altitude_name(layer: int = -1) -> String:
	return String(get_altitude_spec(layer).get("name", "Tầng Nắng Gió"))


func get_altitude_short_name(layer: int = -1) -> String:
	return String(get_altitude_spec(layer).get("short_name", "Nắng Gió"))


func get_altitude_sky_tint(layer: int = -1) -> Color:
	return get_altitude_spec(layer).get("sky_tint", Color.WHITE) as Color


func get_overnight_mist_moisture_chance() -> float:
	return float(get_altitude_spec().get("overnight_moisture_chance", 0.0))


func get_aurora_astral_harvest_chance() -> float:
	return float(get_altitude_spec().get("astral_harvest_chance", 0.0))


func get_altitude_meteor_multiplier() -> float:
	return float(get_altitude_spec().get("meteor_rate_mult", 1.0))


func get_altitude_artisan_speed_multiplier() -> float:
	return float(get_altitude_spec().get("artisan_speed_mult", 1.0))


func get_altitude_passive_energy_multiplier() -> float:
	return float(get_altitude_spec().get("passive_energy_mult", 1.0))


func get_altitude_animal_double_bonus() -> float:
	if not skyheart_unlocked:
		return 0.0
	return float(get_altitude_spec().get("animal_double_bonus", 0.0))


func get_altitude_sun_growth_bonus_chance() -> float:
	if not skyheart_unlocked:
		return 0.0
	return float(get_altitude_spec().get("sun_growth_bonus_chance", 0.0))


func can_repair_skyheart() -> Dictionary:
	if skyheart_unlocked:
		return { "ok": false, "reason": "Lõi Khinh Đảo đã được đánh thức rồi." }
	var missing: Array[String] = []
	for req in SKYHEART_REPAIR_COST:
		var item_id: StringName = StringName(req["item_id"])
		var need: int = int(req["count"])
		var have: int = InventoryManager.count_item(item_id)
		if have < need:
			var item_data: ItemData = InventoryManager.get_item_data(item_id)
			var nm: String = item_data.display_name if item_data != null else String(item_id)
			missing.append("%s (%d/%d)" % [nm, have, need])
	if not missing.is_empty():
		return { "ok": false, "reason": "Thiếu nguyên liệu: %s" % ", ".join(missing) }
	return { "ok": true, "reason": "" }


func repair_skyheart_core() -> Dictionary:
	var chk: Dictionary = can_repair_skyheart()
	if not bool(chk.get("ok", false)):
		return chk
	for req in SKYHEART_REPAIR_COST:
		InventoryManager.remove_item(StringName(req["item_id"]), int(req["count"]))
	skyheart_unlocked = true
	skyheart_unlocked_changed.emit(true)
	_log_notification(TimeManager.day, TimeManager.get_hour(), "skyheart", "Đã đánh thức Lõi Khinh Đảo! Giờ bạn có thể nâng/hạ Đảo Nhà giữa 3 tầng mây.")
	return { "ok": true, "message": "Đã đánh thức Lõi Khinh Đảo! Chạm lại để chọn tầng mây." }


func set_altitude_layer(target_layer: int) -> Dictionary:
	if not skyheart_unlocked:
		return { "ok": false, "reason": "Hãy sửa chữa và đánh thức Lõi Khinh Đảo trước." }
	var clamped: int = clampi(target_layer, 0, 2)
	if clamped == altitude_layer:
		return { "ok": false, "reason": "Đảo Nhà đang ở %s (%dm) rồi." % [get_altitude_name(clamped), get_altitude_meters(clamped)] }
	var old_layer: int = altitude_layer
	altitude_layer = clamped
	altitude_changed.emit(old_layer, altitude_layer)
	_log_notification(TimeManager.day, TimeManager.get_hour(), "skyheart", "Đảo Nhà đã di chuyển tới %s (%dm)!" % [get_altitude_name(altitude_layer), get_altitude_meters(altitude_layer)])
	return {
		"ok": true,
		"old_layer": old_layer,
		"new_layer": altitude_layer,
		"old_meters": get_altitude_meters(old_layer),
		"new_meters": get_altitude_meters(altitude_layer),
		"message": "Đảo Nhà đã tới %s (%dm)!" % [get_altitude_name(altitude_layer), get_altitude_meters(altitude_layer)],
	}


# --- P15: Archipelago Wind-Conduit Synergy (Cộng Hưởng Quần Đảo Neo) ---

func supports_conduit_synergy(data_id: StringName) -> bool:
	return CONDUIT_SYNERGY_SPECS.has(data_id)


func get_conduit_synergy_spec(data_id: StringName) -> Dictionary:
	return CONDUIT_SYNERGY_SPECS.get(data_id, {}) as Dictionary


func is_conduit_linked(instance_id: String) -> bool:
	return conduit_linked_islands.has(instance_id)


func can_link_conduit(instance_id: String) -> Dictionary:
	if instance_id == HOME_INSTANCE_ID:
		return { "ok": false, "reason": "Đảo Nhà là trung tâm nhận Dây Gió Cộng Hưởng." }
	var inst: IslandInstance = get_instance(instance_id)
	if inst == null:
		return { "ok": false, "reason": "Không tìm thấy hòn đảo này." }
	if not supports_conduit_synergy(inst.data_id):
		return { "ok": false, "reason": "Hòn đảo này không có mạch cộng hưởng Dây Gió." }
	if inst.state != IslandInstance.IslandState.ANCHORED:
		return { "ok": false, "reason": "Cần Neo đảo bằng Neo Trời trước khi nối Dây Gió Cộng Hưởng." }
	return { "ok": true, "reason": "" }


func link_conduit(instance_id: String) -> Dictionary:
	var chk: Dictionary = can_link_conduit(instance_id)
	if not bool(chk.get("ok", false)):
		return chk
	if conduit_linked_islands.has(instance_id):
		return { "ok": false, "reason": "Dây Gió Cộng Hưởng của đảo này đã được kích hoạt." }
	conduit_linked_islands.append(instance_id)
	conduit_links_changed.emit()
	var inst: IslandInstance = get_instance(instance_id)
	var spec: Dictionary = get_conduit_synergy_spec(inst.data_id) if inst != null else {}
	var syn_name: String = String(spec.get("name", "Cộng Hưởng"))
	var isl_name: String = get_display_name_for_instance(inst)
	var msg: String = "Đã nối Dây Gió Cộng Hưởng với %s (%s)!" % [isl_name, syn_name]
	_log_notification(TimeManager.day, TimeManager.get_hour(), "conduit", msg)
	return { "ok": true, "linked": true, "message": msg }


func unlink_conduit(instance_id: String) -> Dictionary:
	if not conduit_linked_islands.has(instance_id):
		return { "ok": false, "reason": "Đảo này chưa nối Dây Gió Cộng Hưởng." }
	conduit_linked_islands.erase(instance_id)
	conduit_links_changed.emit()
	var inst: IslandInstance = get_instance(instance_id)
	var isl_name: String = get_display_name_for_instance(inst) if inst != null else instance_id
	var msg: String = "Đã ngắt Dây Gió Cộng Hưởng với %s." % isl_name
	return { "ok": true, "linked": false, "message": msg }


func toggle_conduit_link(instance_id: String) -> Dictionary:
	if is_conduit_linked(instance_id):
		return unlink_conduit(instance_id)
	return link_conduit(instance_id)


func has_active_synergy(data_id: StringName) -> bool:
	if not supports_conduit_synergy(data_id):
		return false
	for inst_id in conduit_linked_islands:
		var inst: IslandInstance = get_instance(inst_id)
		if inst != null and inst.state == IslandInstance.IslandState.ANCHORED and inst.data_id == data_id:
			return true
	return false


func get_active_synergy_data_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for key in CONDUIT_SYNERGY_SPECS.keys():
		var did: StringName = StringName(key)
		if has_active_synergy(did):
			out.append(did)
	return out


func get_active_synergy_summaries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for did in get_active_synergy_data_ids():
		var spec: Dictionary = get_conduit_synergy_spec(did)
		out.append({
			"data_id": did,
			"name": String(spec.get("name", "")),
			"short_tag": String(spec.get("short_tag", "")),
			"color": spec.get("color", Color.WHITE) as Color,
			"description": String(spec.get("description", "")),
		})
	return out


func get_artisan_speed_multiplier() -> float:
	var base_mult: float = 2.0 if has_active_synergy(&"special_anchorable_island") else 1.0
	return base_mult * get_altitude_artisan_speed_multiplier()


func is_cold_recipes_unlocked() -> bool:
	return has_active_synergy(&"frost_spire_island")


func get_sakura_bonus_harvest_chance() -> float:
	return 0.35 if has_active_synergy(&"sakura_sanctuary_island") else 0.0


func get_ruins_mining_bonus_chance() -> float:
	return 0.30 if has_active_synergy(&"ancient_ruins_island") else 0.0


# --- P16: Sky-Creature Companions (Hệ Sinh Thái Sinh Vật Mây Hoang Dã) ---

func get_sky_creature_spec(species: String) -> Dictionary:
	return SKY_CREATURE_SPECS.get(species, {}) as Dictionary


func get_all_sky_creature_species() -> Array[String]:
	return ["cloud_jelly", "storm_ram", "terrapin_isle"]


func has_sky_creature_species(species: String) -> bool:
	for c in sky_creatures:
		if c is Dictionary and String((c as Dictionary).get("species", "")) == species:
			return true
	return false


func record_sky_creature_discovered(species: String) -> void:
	if SKY_CREATURE_SPECS.has(species) and not discovered_sky_creatures.has(species):
		discovered_sky_creatures.append(species)


func get_wild_creature_species_for_island(data_id: StringName) -> String:
	match data_id:
		&"special_anchorable_island", &"forest_island":
			return "cloud_jelly"
		&"frost_spire_island", &"ancient_ruins_island", &"gold_island":
			return "storm_ram"
		&"sakura_sanctuary_island", &"fertile_island", &"wild_island":
			return "terrapin_isle"
		_:
			return ""


func can_lure_sky_creature(species: String) -> Dictionary:
	if not SKY_CREATURE_SPECS.has(species):
		return { "ok": false, "reason": "Loài sinh vật mây không hợp lệ." }
	if has_sky_creature_species(species):
		var nm: String = String(SKY_CREATURE_SPECS[species]["name"])
		return { "ok": false, "reason": "%s đã chuyển về sống trên Đảo Nhà của bạn rồi!" % nm }
	if InventoryManager.count_item(&"item_wind_chime") < 1:
		return { "ok": false, "reason": "Cần có Chuông Gió Mây (chế tạo tại Bàn chế tạo) để dụ sinh vật mây!" }
	return { "ok": true, "reason": "" }


func lure_sky_creature(species: String) -> Dictionary:
	var chk: Dictionary = can_lure_sky_creature(species)
	if not bool(chk.get("ok", false)):
		return chk
	InventoryManager.remove_item(&"item_wind_chime", 1)
	var spec: Dictionary = SKY_CREATURE_SPECS[species]
	var cname: String = String(spec["name"])
	var spawn_positions: Dictionary = {
		"cloud_jelly": Vector2(126.0, 142.0),
		"storm_ram": Vector2(214.0, 166.0),
		"terrapin_isle": Vector2(174.0, 198.0),
	}
	var sp: Vector2 = spawn_positions.get(species, Vector2(160.0, 160.0)) as Vector2
	var entry: Dictionary = {
		"uid": "%s_%d" % [species, sky_creatures.size() + 1],
		"species": species,
		"name": cname,
		"x": sp.x,
		"y": sp.y,
		"has_product": false,
		"crop_id": "",
		"crop_stage": 0,
		"crop_days": 0,
	}
	sky_creatures.append(entry)
	record_sky_creature_discovered(species)
	sky_creatures_changed.emit()
	var msg: String = "Tiếng Chuông Gió vang lên! %s đã bay theo về sinh sống tại Đảo Nhà!" % cname
	_log_notification(TimeManager.day, TimeManager.get_hour(), "creature", msg)
	return { "ok": true, "species": species, "uid": entry["uid"], "message": msg }


func update_sky_creature_position(uid: String, pos: Vector2) -> void:
	for i in range(sky_creatures.size()):
		var c: Dictionary = sky_creatures[i]
		if String(c.get("uid", "")) == uid:
			c["x"] = pos.x
			c["y"] = pos.y
			sky_creatures[i] = c
			return


func _water_nearby_home_plots_for_jelly(world_pos: Vector2, max_plots: int = 4) -> int:
	var home_inst: IslandInstance = get_instance(HOME_INSTANCE_ID)
	if home_inst == null or home_inst.farm_plots.is_empty():
		return 0
	var jelly_cell: Vector2i = GridConstants.world_to_cell(world_pos)
	var candidates: Array[Dictionary] = []
	for k in home_inst.farm_plots.keys():
		var raw: Variant = home_inst.farm_plots[k]
		if not (raw is Dictionary):
			continue
		var pd: Dictionary = raw as Dictionary
		if not bool(pd.get("tilled", false)) or bool(pd.get("watered", false)):
			continue
		var parts: PackedStringArray = String(k).split(",")
		if parts.size() != 2:
			continue
		var cell: Vector2i = Vector2i(int(parts[0]), int(parts[1]))
		var has_crop: bool = not String(pd.get("crop_id", "")).is_empty()
		var dist: float = jelly_cell.distance_to(cell)
		candidates.append({ "key": String(k), "dist": dist, "has_crop": has_crop })
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["has_crop"]) != bool(b["has_crop"]):
			return bool(a["has_crop"])
		return float(a["dist"]) < float(b["dist"])
	)
	var watered: int = 0
	for cand in candidates:
		if watered >= max_plots:
			break
		var key: String = String(cand["key"])
		var pd: Dictionary = home_inst.farm_plots[key] as Dictionary
		pd["watered"] = true
		home_inst.farm_plots[key] = pd
		watered += 1
	return watered


func advance_sky_creatures_new_day(weather: int = -1) -> void:
	if sky_creatures.is_empty():
		return
	var w: int = weather if weather >= 0 else TimeManager.current_weather
	var inv_mgr: Node = get_node_or_null("/root/InventoryManager") if is_inside_tree() else null
	var changed: bool = false
	for i in range(sky_creatures.size()):
		var c: Dictionary = sky_creatures[i]
		var sp: String = String(c.get("species", ""))
		if sp == "cloud_jelly":
			var pos: Vector2 = Vector2(float(c.get("x", 126.0)), float(c.get("y", 142.0)))
			_water_nearby_home_plots_for_jelly(pos, 4)
		elif sp == "storm_ram":
			var charged: bool = (
				w == TimeManager.WeatherType.RAIN
				or w == TimeManager.WeatherType.WINDY
				or altitude_layer == AltitudeLayer.AURORA
			)
			if charged and not bool(c.get("has_product", false)):
				c["has_product"] = true
				changed = true
		elif sp == "terrapin_isle":
			var cid_s: String = String(c.get("crop_id", ""))
			if not cid_s.is_empty() and inv_mgr != null and inv_mgr.has_method("get_crop_data"):
				var crop_data: CropData = inv_mgr.call("get_crop_data", StringName(cid_s)) as CropData
				if crop_data != null:
					var max_stage: int = crop_data.get_max_stage()
					var stage: int = int(c.get("crop_stage", 0))
					var days_acc: int = int(c.get("crop_days", 0))
					if stage < max_stage:
						# Terrapin Isle finds sunny spots & grows crops at 2x speed (+2 days per morning)
						days_acc += 2
						while stage < max_stage:
							var need: int = maxi(1, int(crop_data.days_per_stage[stage]))
							if days_acc < need:
								break
							days_acc -= need
							stage += 1
						c["crop_stage"] = stage
						c["crop_days"] = days_acc
						changed = true
		sky_creatures[i] = c
	if changed:
		sky_creatures_changed.emit()


func interact_sky_creature(uid: String, held_item_id: StringName = &"", held_slot_index: int = -1) -> Dictionary:
	for i in range(sky_creatures.size()):
		var c: Dictionary = sky_creatures[i]
		if String(c.get("uid", "")) != uid:
			continue
		var sp: String = String(c.get("species", ""))
		var cname: String = String(c.get("name", "Sinh vật mây"))
		if sp == "cloud_jelly":
			var pos: Vector2 = Vector2(float(c.get("x", 126.0)), float(c.get("y", 142.0)))
			var watered_now: int = _water_nearby_home_plots_for_jelly(pos, 1)
			if watered_now > 0:
				return {
					"ok": true,
					"watered_plots": watered_now,
					"message": "%s rung dù nhỏ giọt Nước Mây tưới mát +1 ô đất gần đó!" % cname,
				}
			return {
				"ok": true,
				"message": "%s đang bồng bềnh hút sương mây (tự tưới tối đa 4 ô đất mỗi sáng sớm)!" % cname,
			}
		elif sp == "storm_ram":
			if bool(c.get("has_product", false)):
				if not InventoryManager.can_add_item(&"rare_light_silk", 1):
					InventoryManager.inventory_full.emit(&"rare_light_silk")
					return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước khi thu Tơ Ánh Sáng." }
				InventoryManager.add_item(&"rare_light_silk", 1)
				c["has_product"] = false
				sky_creatures[i] = c
				sky_creatures_changed.emit()
				return {
					"ok": true,
					"collected": true,
					"item_id": &"rare_light_silk",
					"message": "Thu được +1 Tơ Ánh Sáng lấp lánh từ %s!" % cname,
				}
			return {
				"ok": true,
				"message": "%s cần ngày Mưa/Gió hoặc Tầng Cực Quang (4.500m) để tích điện tạo Tơ Ánh Sáng." % cname,
			}
		elif sp == "terrapin_isle":
			var cid_s: String = String(c.get("crop_id", ""))
			if not cid_s.is_empty():
				var crop_data: CropData = InventoryManager.get_crop_data(StringName(cid_s))
				var stage: int = int(c.get("crop_stage", 0))
				if crop_data != null and stage >= crop_data.get_max_stage():
					var qty: int = randi_range(crop_data.harvest_min, crop_data.harvest_max)
					if crop_data.favored_season >= 0 and crop_data.favored_season == int(TimeManager.get_season()):
						qty += 1
					if not InventoryManager.can_add_item(crop_data.harvest_item_id, qty):
						InventoryManager.inventory_full.emit(crop_data.harvest_item_id)
						return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước khi thu hoạch trên mai %s." % cname }
					InventoryManager.add_item(crop_data.harvest_item_id, qty)
					c["crop_id"] = ""
					c["crop_stage"] = 0
					c["crop_days"] = 0
					sky_creatures[i] = c
					sky_creatures_changed.emit()
					return {
						"ok": true,
						"harvested": true,
						"item_id": crop_data.harvest_item_id,
						"quantity": qty,
						"message": "Thu hoạch +%d %s chín mọng từ mai %s!" % [qty, crop_data.display_name, cname],
					}
				var crop_nm: String = crop_data.display_name if crop_data != null else cid_s
				var max_st: int = crop_data.get_max_stage() + 1 if crop_data != null else 4
				return {
					"ok": true,
					"message": "%s đang tắm nắng nuôi %s (GĐ %d/%d • lớn nhanh x2)!" % [cname, crop_nm, stage + 1, max_st],
				}
			# Empty shell pot -> plant held seed if player holds one
			if held_item_id != &"":
				var item_d: ItemData = InventoryManager.get_item_data(held_item_id)
				if item_d != null and item_d.category == ItemData.ItemCategory.SEED and item_d.crop_id != &"":
					var consumed: bool = false
					if held_slot_index >= 0:
						consumed = InventoryManager.consume_from_slot(held_slot_index, 1)
					else:
						consumed = InventoryManager.remove_item(held_item_id, 1)
					if consumed:
						c["crop_id"] = String(item_d.crop_id)
						c["crop_stage"] = 0
						c["crop_days"] = 0
						sky_creatures[i] = c
						sky_creatures_changed.emit()
						var cd: CropData = InventoryManager.get_crop_data(item_d.crop_id)
						var c_label: String = cd.display_name if cd != null else item_d.display_name
						return {
							"ok": true,
							"planted": true,
							"message": "Đã gieo %s lên mai %s! Cây sẽ lớn nhanh gấp đôi (x2)." % [c_label, cname],
						}
			return {
				"ok": true,
				"message": "Chậu đất trên mai %s đang trống — hãy cầm Hạt giống rồi Click phải để trồng (lớn nhanh x2)!" % cname,
			}
	return { "ok": false, "message": "Không tìm thấy sinh vật mây." }


# --- P18: Cloud Cavern Expedition (Hầm Mỏ Khí Quyển 10 Tầng) ---

func get_cavern_floor_seed(day: int, floor_num: int) -> int:
	return int(world_seed) ^ int(day * 31337) ^ int(floor_num * 9973)


func get_unlocked_elevator_floors() -> Array[int]:
	var out: Array[int] = [1]
	if cavern_max_floor >= 5:
		out.append(5)
	if cavern_max_floor >= 10:
		out.append(10)
	return out


func can_enter_cavern_floor(floor_num: int, from_ladder: bool = false) -> Dictionary:
	if floor_num < 1 or floor_num > CAVERN_MAX_FLOORS:
		return { "ok": false, "reason": "Tầng hầm mỏ không hợp lệ (1–%d)." % CAVERN_MAX_FLOORS }
	if from_ladder:
		return { "ok": true, "reason": "" }
	if floor_num == 1:
		return { "ok": true, "reason": "" }
	if floor_num in CAVERN_ELEVATOR_FLOORS and cavern_max_floor >= floor_num:
		return { "ok": true, "reason": "" }
	return { "ok": false, "reason": "Hãy thám hiểm tới Tầng %d để mở khóa Thang Máy Mây!" % floor_num }


func record_cavern_floor_reached(floor_num: int) -> bool:
	var clamped: int = clampi(floor_num, 1, CAVERN_MAX_FLOORS)
	cavern_current_floor = clamped
	if clamped > cavern_max_floor:
		var old_max: int = cavern_max_floor
		cavern_max_floor = clamped
		if old_max < 5 and cavern_max_floor >= 5:
			_log_notification(TimeManager.day, TimeManager.get_hour(), "cavern", "Đã mở khóa Thang Máy Mây Tầng 5 trong Hầm Mỏ Khí Quyển!")
		elif old_max < 10 and cavern_max_floor >= 10:
			_log_notification(TimeManager.day, TimeManager.get_hour(), "cavern", "Chinh phục Tầng 10! Đã mở khóa Thang Máy Mây Tầng 10!")
		cavern_state_changed.emit()
		return true
	cavern_state_changed.emit()
	return false


func is_cavern_chest_claimed(floor_num: int) -> bool:
	return cavern_claimed_chests.has(floor_num)


func claim_cavern_milestone_chest(floor_num: int) -> Dictionary:
	if floor_num != 5 and floor_num != 10:
		return { "ok": false, "message": "Tầng này không có Rương Báu mốc." }
	if is_cavern_chest_claimed(floor_num):
		return { "ok": false, "message": "Rương Báu Tầng %d đã được mở rồi!" % floor_num }

	var rewards: Array[Dictionary] = []
	var bonus_coins: int = 0
	if floor_num == 5:
		rewards = [
			{ "item_id": &"ore_thunder_shard", "count": 3 },
			{ "item_id": &"bar_gold", "count": 2 },
		]
		bonus_coins = 250
	else:
		rewards = [
			{ "item_id": &"ore_celestial_jade", "count": 3 },
			{ "item_id": &"ore_thunder_shard", "count": 2 },
		]
		bonus_coins = 600

	for r in rewards:
		var iid: StringName = r["item_id"] as StringName
		var cnt: int = int(r["count"])
		if not InventoryManager.can_add_item(iid, cnt):
			InventoryManager.inventory_full.emit(iid)
			return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước khi mở Rương Báu Tầng %d." % floor_num }

	var parts: Array[String] = []
	var gained_ids: Array[StringName] = []
	for r in rewards:
		var iid: StringName = r["item_id"] as StringName
		var cnt: int = int(r["count"])
		InventoryManager.add_item(iid, cnt)
		gained_ids.append(iid)
		var d: ItemData = InventoryManager.get_item_data(iid)
		parts.append("+%d %s" % [cnt, d.display_name if d != null else String(iid)])
	if bonus_coins > 0:
		InventoryManager.add_coins(bonus_coins)
		parts.append("+%d Xu" % bonus_coins)

	cavern_claimed_chests.append(floor_num)
	cavern_state_changed.emit()
	return {
		"ok": true,
		"item_ids": gained_ids,
		"message": "Mở Rương Báu Tầng %d: %s!" % [floor_num, ", ".join(parts)],
	}


# --- P19: Sky Port Visitors (Lumi & Bram), Friendship (0-5 Hearts) & Tool Enchantments ---

func is_lumi_present(day: int) -> bool:
	return day >= LUMI_FIRST_DAY and ((day - LUMI_FIRST_DAY) % LUMI_INTERVAL_DAYS == 0 or is_season_festival_day(day))


func get_next_lumi_day(current_day: int) -> int:
	if current_day < LUMI_FIRST_DAY:
		return LUMI_FIRST_DAY
	var d: int = current_day + 1
	while not is_lumi_present(d):
		d += 1
	return d


func is_bram_present(day: int) -> bool:
	return day >= BRAM_FIRST_DAY and ((day - BRAM_FIRST_DAY) % BRAM_INTERVAL_DAYS == 0 or is_season_festival_day(day))


func get_next_bram_day(current_day: int) -> int:
	if current_day < BRAM_FIRST_DAY:
		return BRAM_FIRST_DAY
	var d: int = current_day + 1
	while not is_bram_present(d):
		d += 1
	return d


func get_npc_spec(npc_id: StringName) -> Dictionary:
	return NPC_SPECS.get(npc_id, {}) as Dictionary


func get_npc_hearts(npc_id: StringName) -> int:
	return clampi(int(npc_friendships.get(String(npc_id), 0)), 0, MAX_FRIENDSHIP_HEARTS)


func has_gifted_npc_today(npc_id: StringName) -> bool:
	return npc_gifted_today.has(String(npc_id))


func has_npc_discount(npc_id: StringName) -> bool:
	return get_npc_hearts(npc_id) >= FRIENDSHIP_DISCOUNT_HEARTS


func get_discounted_price(npc_id: StringName, base_price: int) -> int:
	if base_price <= 0:
		return 0
	if has_npc_discount(npc_id):
		return maxi(1, int(round(float(base_price) * (1.0 - FRIENDSHIP_DISCOUNT_RATE))))
	return base_price


func get_npc_dialogue(npc_id: StringName) -> String:
	var spec: Dictionary = get_npc_spec(npc_id)
	var lines: Array = spec.get("dialogues", []) as Array
	if lines.is_empty():
		return "Chào bạn!"
	var hearts: int = get_npc_hearts(npc_id)
	if hearts >= MAX_FRIENDSHIP_HEARTS and lines.size() >= 3:
		return String(lines[2])
	if hearts >= FRIENDSHIP_DISCOUNT_HEARTS and lines.size() >= 2:
		return String(lines[1])
	return String(lines[0])


func is_keepsake_claimed(npc_id: StringName) -> bool:
	return npc_keepsakes_claimed.has(String(npc_id))


func try_claim_npc_keepsake(npc_id: StringName) -> Dictionary:
	var spec: Dictionary = get_npc_spec(npc_id)
	if spec.is_empty():
		return { "ok": false, "message": "Không tìm thấy NPC này." }
	if get_npc_hearts(npc_id) < MAX_FRIENDSHIP_HEARTS:
		return { "ok": false, "message": "Cần đạt 5 Tim để nhận Quà Kỷ Niệm." }
	if is_keepsake_claimed(npc_id):
		return { "ok": false, "message": "Bạn đã nhận Quà Kỷ Niệm của NPC này rồi." }
	var ks_id: StringName = spec.get("keepsake_id", &"") as StringName
	if ks_id == &"":
		return { "ok": false, "message": "NPC này không có Quà Kỷ Niệm." }
	if not InventoryManager.can_add_item(ks_id, 1):
		InventoryManager.inventory_full.emit(ks_id)
		return { "ok": false, "message": "Túi đồ đã đầy! Hãy dọn 1 ô để nhận Quà Kỷ Niệm." }
	InventoryManager.add_item(ks_id, 1)
	npc_keepsakes_claimed.append(String(npc_id))
	friendship_changed.emit(npc_id, get_npc_hearts(npc_id))
	var kd: ItemData = InventoryManager.get_item_data(ks_id)
	var knm: String = kd.display_name if kd != null else String(ks_id)
	return {
		"ok": true,
		"item_id": ks_id,
		"message": "Nhận Quà Kỷ Niệm 5 Tim: +1 %s! Có thể trưng bày trong Nhà Trên Mây." % knm,
	}


func give_gift_to_npc(npc_id: StringName, item_id: StringName) -> Dictionary:
	var spec: Dictionary = get_npc_spec(npc_id)
	if spec.is_empty():
		return { "ok": false, "message": "Không tìm thấy NPC này." }
	var key: String = String(npc_id)
	if npc_gifted_today.has(key):
		return { "ok": false, "message": "Hôm nay bạn đã tặng quà cho %s rồi! Hãy quay lại ngày mai." % String(spec.get("short_name", key)) }
	if item_id == &"":
		return { "ok": false, "message": "Hãy chọn một vật phẩm trên Hotbar để tặng quà." }
	var data: ItemData = InventoryManager.get_item_data(item_id)
	if data == null:
		return { "ok": false, "message": "Vật phẩm không hợp lệ." }
	if data.category == ItemData.ItemCategory.TOOL or data.is_protected_from_sell:
		return { "ok": false, "message": "Không thể tặng công cụ hoặc vật phẩm kỷ niệm!" }
	if InventoryManager.count_item(item_id) < 1:
		return { "ok": false, "message": "Bạn không có %s trong túi đồ." % data.display_name }

	InventoryManager.remove_item(item_id, 1)
	npc_gifted_today.append(key)

	var favs: Array = spec.get("favorite_items", []) as Array
	var is_fav: bool = favs.has(item_id)
	var gain: int = 2 if is_fav else 1
	var old_hearts: int = get_npc_hearts(npc_id)
	var new_hearts: int = clampi(old_hearts + gain, 0, MAX_FRIENDSHIP_HEARTS)
	npc_friendships[key] = new_hearts
	friendship_changed.emit(npc_id, new_hearts)

	var npc_short: String = String(spec.get("short_name", key))
	var msg: String = "%s rất thích %s! (+%d Tim • %d/%d)" % [npc_short, data.display_name, gain, new_hearts, MAX_FRIENDSHIP_HEARTS] if is_fav else "%s cảm ơn món quà %s! (+%d Tim • %d/%d)" % [npc_short, data.display_name, gain, new_hearts, MAX_FRIENDSHIP_HEARTS]
	var extra_ids: Array[StringName] = []

	if old_hearts < FRIENDSHIP_DISCOUNT_HEARTS and new_hearts >= FRIENDSHIP_DISCOUNT_HEARTS:
		msg += " • Mở khóa giảm giá 15%!"
		_log_notification(TimeManager.day, TimeManager.get_hour(), "friendship", "Đạt 3 Tim với %s — mở khóa giảm giá 15%%!" % npc_short)

	if new_hearts >= MAX_FRIENDSHIP_HEARTS and not is_keepsake_claimed(npc_id):
		var ks_res: Dictionary = try_claim_npc_keepsake(npc_id)
		if bool(ks_res.get("ok", false)):
			var k_id: StringName = ks_res.get("item_id", &"") as StringName
			if k_id != &"":
				extra_ids.append(k_id)
			msg += " • " + String(ks_res.get("message", ""))
		else:
			msg += " • Đạt 5 Tim! Dọn 1 ô túi để nhận Quà Kỷ Niệm."

	return {
		"ok": true,
		"is_favorite": is_fav,
		"hearts": new_hearts,
		"item_ids": extra_ids,
		"message": msg,
	}


func buy_lumi_decor(item_id: StringName) -> Dictionary:
	var offer: Dictionary = {}
	for entry in LUMI_SHOP_OFFERS:
		if StringName(entry["item_id"]) == item_id:
			offer = entry
			break
	if offer.is_empty():
		return { "ok": false, "message": "Lumi không bán món trang trí này." }
	var price: int = get_discounted_price(&"lumi", int(offer["base_price"]))
	if InventoryManager.coins < price:
		return { "ok": false, "message": "Không đủ Xu! Cần %d Xu." % price }
	if not InventoryManager.can_add_item(item_id, 1):
		InventoryManager.inventory_full.emit(item_id)
		return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước." }
	InventoryManager.add_coins(-price)
	InventoryManager.add_item(item_id, 1)
	var d: ItemData = InventoryManager.get_item_data(item_id)
	var nm: String = d.display_name if d != null else String(item_id)
	return {
		"ok": true,
		"item_id": item_id,
		"price": price,
		"message": "Đã mua %s từ Lumi (-%d Xu)!" % [nm, price],
	}


func has_tool_enchantment(enchant_id: StringName) -> bool:
	return tool_enchantments.has(String(enchant_id))


func get_energy_cost_multiplier() -> float:
	return 0.75 if has_tool_enchantment(&"durable") else 1.0


func get_bountiful_bonus_chance() -> float:
	return 0.20 if has_tool_enchantment(&"bountiful") else 0.0


func get_move_speed_multiplier() -> float:
	return 1.12 if has_tool_enchantment(&"swift") else 1.0


func can_enchant_tools(enchant_id: StringName) -> Dictionary:
	if not TOOL_ENCHANTMENT_SPECS.has(enchant_id):
		return { "ok": false, "reason": "Bùa công cụ không hợp lệ." }
	if has_tool_enchantment(enchant_id):
		return { "ok": false, "reason": "Bạn đã khảm bùa này rồi!" }
	var spec: Dictionary = TOOL_ENCHANTMENT_SPECS[enchant_id] as Dictionary
	var coin_cost: int = get_discounted_price(&"bram", int(spec.get("coins", 0)))
	var missing: Array[String] = []
	if InventoryManager.coins < coin_cost:
		missing.append("%d Xu" % coin_cost)
	var mats: Array = spec.get("materials", []) as Array
	for m in mats:
		var mid: StringName = StringName(m["item_id"])
		var need: int = int(m["count"])
		var have: int = InventoryManager.count_item(mid)
		if have < need:
			var md: ItemData = InventoryManager.get_item_data(mid)
			var mnm: String = md.display_name if md != null else String(mid)
			missing.append("%s (%d/%d)" % [mnm, have, need])
	if not missing.is_empty():
		return { "ok": false, "reason": "Thiếu: %s" % ", ".join(missing) }
	return { "ok": true, "reason": "", "coin_cost": coin_cost }


func enchant_tools(enchant_id: StringName) -> Dictionary:
	var chk: Dictionary = can_enchant_tools(enchant_id)
	if not bool(chk.get("ok", false)):
		return { "ok": false, "message": String(chk.get("reason", "Không thể khảm bùa.")) }
	var spec: Dictionary = TOOL_ENCHANTMENT_SPECS[enchant_id] as Dictionary
	var coin_cost: int = int(chk.get("coin_cost", 0))
	if coin_cost > 0:
		InventoryManager.add_coins(-coin_cost)
	var mats: Array = spec.get("materials", []) as Array
	for m in mats:
		InventoryManager.remove_item(StringName(m["item_id"]), int(m["count"]))
	tool_enchantments.append(String(enchant_id))
	tool_enchantments_changed.emit()
	var ename: String = String(spec.get("name", String(enchant_id)))
	_log_notification(TimeManager.day, TimeManager.get_hour(), "enchant", "Bram đã khảm %s vào bộ công cụ của bạn!" % ename)
	return {
		"ok": true,
		"enchant_id": enchant_id,
		"message": "Đã khảm %s thành công! (%s)" % [ename, String(spec.get("desc", ""))],
	}


# --- P20: Scout Balloon Fleet (Hạm Đội Khinh Khí Cầu Trinh Sát) ---

func get_scout_unlock_cost(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= SCOUT_UNLOCK_COSTS.size():
		return {}
	return SCOUT_UNLOCK_COSTS[slot_index]


func can_unlock_next_scout_balloon() -> Dictionary:
	if scout_balloons_unlocked >= MAX_SCOUT_BALLOONS:
		return { "ok": false, "reason": "Hạm đội đã đạt tối đa %d Khinh Khí Cầu Trinh Sát!" % MAX_SCOUT_BALLOONS }
	var spec: Dictionary = SCOUT_UNLOCK_COSTS[scout_balloons_unlocked]
	var coin_cost: int = int(spec.get("coins", 0))
	var missing: Array[String] = []
	if InventoryManager.coins < coin_cost:
		missing.append("%d Xu" % coin_cost)
	var mats: Array = spec.get("materials", []) as Array
	for m in mats:
		var mid: StringName = StringName(m["item_id"])
		var need: int = int(m["count"])
		var have: int = InventoryManager.count_item(mid)
		if have < need:
			var md: ItemData = InventoryManager.get_item_data(mid)
			var mnm: String = md.display_name if md != null else String(mid)
			missing.append("%s (%d/%d)" % [mnm, have, need])
	if not missing.is_empty():
		return { "ok": false, "reason": "Thiếu: %s" % ", ".join(missing) }
	return { "ok": true, "reason": "", "slot_index": scout_balloons_unlocked }


func unlock_next_scout_balloon() -> Dictionary:
	var chk: Dictionary = can_unlock_next_scout_balloon()
	if not bool(chk.get("ok", false)):
		return { "ok": false, "message": String(chk.get("reason", "Không thể chế tạo.")) }
	var spec: Dictionary = SCOUT_UNLOCK_COSTS[scout_balloons_unlocked]
	var coin_cost: int = int(spec.get("coins", 0))
	if coin_cost > 0:
		InventoryManager.add_coins(-coin_cost)
	var mats: Array = spec.get("materials", []) as Array
	for m in mats:
		InventoryManager.remove_item(StringName(m["item_id"]), int(m["count"]))
	scout_balloons_unlocked += 1
	scout_fleet_changed.emit()
	var bname: String = String(spec.get("name", "Khinh Khí Cầu Trinh Sát"))
	_log_notification(TimeManager.day, TimeManager.get_hour(), "scout", "Đã hoàn thiện %s tại Bến Trinh Sát!" % bname)
	return {
		"ok": true,
		"unlocked_count": scout_balloons_unlocked,
		"message": "Đã đóng thành công %s! Bạn có thể phái đi thám hiểm ngay." % bname,
	}


func get_scout_mission(slot_index: int) -> Dictionary:
	var key: String = str(slot_index)
	if scout_missions.has(key) and scout_missions[key] is Dictionary:
		return scout_missions[key] as Dictionary
	return {}


func is_scout_slot_busy(slot_index: int) -> bool:
	return not get_scout_mission(slot_index).is_empty()


func is_companion_on_scout_mission(companion_uid: String) -> bool:
	if companion_uid.is_empty():
		return false
	for k in scout_missions.keys():
		var m: Dictionary = scout_missions[k] as Dictionary
		if String(m.get("companion_uid", "")) == companion_uid:
			return true
	return false


func is_scout_slot_ready(slot_index: int, cur_day: int = -1, cur_minute: int = -1) -> bool:
	var m: Dictionary = get_scout_mission(slot_index)
	if m.is_empty():
		return false
	var d: int = cur_day if cur_day > 0 else TimeManager.day
	var mins: int = cur_minute if cur_minute >= 0 else TimeManager.minutes_in_day
	var now_abs: int = d * 1440 + mins
	var ret_abs: int = int(m.get("return_day", 1)) * 1440 + int(m.get("return_minute", 0))
	return now_abs >= ret_abs


func get_scout_remaining_minutes(slot_index: int, cur_day: int = -1, cur_minute: int = -1) -> int:
	var m: Dictionary = get_scout_mission(slot_index)
	if m.is_empty():
		return 0
	var d: int = cur_day if cur_day > 0 else TimeManager.day
	var mins: int = cur_minute if cur_minute >= 0 else TimeManager.minutes_in_day
	var now_abs: int = d * 1440 + mins
	var ret_abs: int = int(m.get("return_day", 1)) * 1440 + int(m.get("return_minute", 0))
	return maxi(0, ret_abs - now_abs)


func get_ready_scout_count(cur_day: int = -1, cur_minute: int = -1) -> int:
	var cnt: int = 0
	for i in range(scout_balloons_unlocked):
		if is_scout_slot_ready(i, cur_day, cur_minute):
			cnt += 1
	return cnt


func dispatch_scout_balloon(slot_index: int, mission_id: StringName, companion_uid: String = "") -> Dictionary:
	if slot_index < 0 or slot_index >= scout_balloons_unlocked:
		return { "ok": false, "message": "Hãy chế tạo Khinh Khí Cầu Trinh Sát #%d trước." % (slot_index + 1) }
	if is_scout_slot_busy(slot_index):
		return { "ok": false, "message": "Khinh Khí Cầu #%d đang trên chuyến bay!" % (slot_index + 1) }
	if not SCOUT_MISSION_SPECS.has(mission_id):
		return { "ok": false, "message": "Hải trình không hợp lệ." }

	var valid_companion: String = ""
	if not companion_uid.is_empty():
		if is_companion_on_scout_mission(companion_uid):
			return { "ok": false, "message": "Sinh vật mây này đang đồng hành ở chuyến bay khác!" }
		var found: bool = false
		for c in sky_creatures:
			if String((c as Dictionary).get("uid", "")) == companion_uid:
				found = true
				break
		if not found:
			return { "ok": false, "message": "Không tìm thấy sinh vật mây này trên Đảo Nhà." }
		valid_companion = companion_uid

	var spec: Dictionary = SCOUT_MISSION_SPECS[mission_id] as Dictionary
	var fee: int = int(spec.get("fee_coins", 0))
	if InventoryManager.coins < fee:
		return { "ok": false, "message": "Không đủ %d Xu làm phí nhiên liệu cất cánh." % fee }
	if fee > 0:
		InventoryManager.add_coins(-fee)

	var dur: int = int(spec.get("duration_mins", 180))
	var start_abs: int = TimeManager.day * 1440 + TimeManager.minutes_in_day
	var ret_abs: int = start_abs + dur
	var ret_day: int = int(ret_abs / 1440)
	var ret_min: int = ret_abs % 1440
	var m_seed: int = int(world_seed) ^ int(start_abs * 1103) ^ int((slot_index + 1) * 7919)

	scout_missions[str(slot_index)] = {
		"mission_id": String(mission_id),
		"depart_day": TimeManager.day,
		"depart_minute": TimeManager.minutes_in_day,
		"return_day": ret_day,
		"return_minute": ret_min,
		"companion_uid": valid_companion,
		"seed": m_seed,
	}
	scout_fleet_changed.emit()
	var mname: String = String(spec.get("name", String(mission_id)))
	var comp_note: String = " (+25% Thưởng Lớn cùng Sinh Vật Mây!)" if not valid_companion.is_empty() else ""
	return {
		"ok": true,
		"message": "Khinh Khí Cầu #%d đã cất cánh: %s%s" % [slot_index + 1, mname, comp_note],
	}


func claim_scout_mission(slot_index: int, cur_day: int = -1, cur_minute: int = -1) -> Dictionary:
	var m: Dictionary = get_scout_mission(slot_index)
	if m.is_empty():
		return { "ok": false, "message": "Khinh Khí Cầu #%d chưa có chuyến bay nào." % (slot_index + 1) }
	if not is_scout_slot_ready(slot_index, cur_day, cur_minute):
		var rem: int = get_scout_remaining_minutes(slot_index, cur_day, cur_minute)
		return { "ok": false, "message": "Khinh Khí Cầu #%d còn %dg %dp nữa mới trở về." % [slot_index + 1, int(rem / 60), rem % 60] }

	var mission_id: StringName = StringName(String(m.get("mission_id", "")))
	var has_comp: bool = not String(m.get("companion_uid", "")).is_empty()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(m.get("seed", 12345))

	var jackpot_chance: float = SCOUT_BASE_JACKPOT_CHANCE + (SCOUT_CREATURE_JACKPOT_BONUS if has_comp else 0.0) + get_lantern_scout_jackpot_bonus(cur_day)
	var is_jackpot: bool = rng.randf() < jackpot_chance

	var reward_coins: int = 0
	var reward_items: Array[Dictionary] = []

	if mission_id == &"cloud_treasure":
		reward_coins = rng.randi_range(120, 200)
		reward_items.append({ "item_id": &"rare_stardust" if rng.randf() < 0.55 else &"rare_ancient_relic", "count": 1 })
		if is_jackpot or rng.randf() < 0.35:
			reward_items.append({ "item_id": &"rare_satellite_map_shard", "count": 1 })
		if is_jackpot:
			reward_coins += 120
	elif mission_id == &"deep_ore":
		reward_items.append({ "item_id": &"ore_iron" if rng.randf() < 0.5 else &"ore_gold", "count": rng.randi_range(2, 4) })
		reward_items.append({ "item_id": &"ore_thunder_shard", "count": 2 if is_jackpot else 1 })
		if is_jackpot:
			reward_items.append({ "item_id": &"ore_celestial_jade", "count": 1 })
	else: # sky_trade
		reward_coins = rng.randi_range(180, 280) + (140 if is_jackpot else 0)
		reward_items.append({ "item_id": &"seed_starfruit" if is_jackpot else &"seed_berry", "count": 2 })

	# Verify bag capacity BEFORE clearing mission (GDD Invariant #3: zero item loss)
	for ri in reward_items:
		var iid: StringName = ri["item_id"] as StringName
		var cnt: int = int(ri["count"])
		if not InventoryManager.can_add_item(iid, cnt):
			InventoryManager.inventory_full.emit(iid)
			return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ rồi nhận rương thưởng Trinh Sát." }

	var parts: Array[String] = []
	var gained_ids: Array[StringName] = []
	if reward_coins > 0:
		InventoryManager.add_coins(reward_coins)
		parts.append("+%d Xu" % reward_coins)
	for ri in reward_items:
		var iid: StringName = ri["item_id"] as StringName
		var cnt: int = int(ri["count"])
		InventoryManager.add_item(iid, cnt)
		gained_ids.append(iid)
		var d: ItemData = InventoryManager.get_item_data(iid)
		parts.append("+%d %s" % [cnt, d.display_name if d != null else String(iid)])

	scout_missions.erase(str(slot_index))
	scout_fleet_changed.emit()
	var prefix: String = "★ THƯỞNG LỚN! " if is_jackpot else ""
	return {
		"ok": true,
		"is_jackpot": is_jackpot,
		"coins": reward_coins,
		"item_ids": gained_ids,
		"message": "%sKhinh Khí Cầu #%d trở về: %s!" % [prefix, slot_index + 1, ", ".join(parts)],
	}


# --- P21: Satellite Island Grafting (Ghép Mảnh Đảo Vệ Tinh) ---

func has_satellite(sat_id: StringName) -> bool:
	return grafted_satellites.has(String(sat_id))


func is_season_crop_favored_by_satellite(favored_season: int) -> bool:
	if favored_season == 3 and has_satellite(&"permafrost"):
		return true
	if favored_season == 0 and has_satellite(&"sakura_glade"):
		return true
	return false


func can_graft_satellite(sat_id: StringName) -> Dictionary:
	if not SATELLITE_SPECS.has(sat_id):
		return { "ok": false, "reason": "Mảnh đảo vệ tinh không hợp lệ." }
	if has_satellite(sat_id):
		return { "ok": false, "reason": "Mảnh đảo vệ tinh này đã được neo vào Đảo Nhà rồi!" }
	var spec: Dictionary = SATELLITE_SPECS[sat_id] as Dictionary
	var coin_cost: int = int(spec.get("coins", 0))
	var missing: Array[String] = []
	if InventoryManager.coins < coin_cost:
		missing.append("%d Xu" % coin_cost)
	for m in (spec.get("materials", []) as Array):
		var mid: StringName = StringName(m["item_id"])
		var need: int = int(m["count"])
		var have: int = InventoryManager.count_item(mid)
		if have < need:
			var md: ItemData = InventoryManager.get_item_data(mid)
			missing.append("%s (%d/%d)" % [md.display_name if md != null else String(mid), have, need])
	if not missing.is_empty():
		return { "ok": false, "reason": "Thiếu: %s" % ", ".join(missing) }
	return { "ok": true, "reason": "" }


func graft_satellite(sat_id: StringName) -> Dictionary:
	var chk: Dictionary = can_graft_satellite(sat_id)
	if not bool(chk.get("ok", false)):
		return { "ok": false, "message": String(chk.get("reason", "Không thể ghép mảnh đảo vệ tinh.")) }
	var spec: Dictionary = SATELLITE_SPECS[sat_id] as Dictionary
	var coin_cost: int = int(spec.get("coins", 0))
	if coin_cost > 0:
		InventoryManager.add_coins(-coin_cost)
	for m in (spec.get("materials", []) as Array):
		InventoryManager.remove_item(StringName(m["item_id"]), int(m["count"]))
	grafted_satellites.append(String(sat_id))
	satellites_changed.emit()
	var sname: String = String(spec.get("name", String(sat_id)))
	_log_notification(TimeManager.day, TimeManager.get_hour(), "satellite", "Đã kéo & neo thành công %s sát rìa Bắc Đảo Nhà!" % sname)
	return {
		"ok": true,
		"satellite_id": sat_id,
		"message": "Đã kéo & neo %s thành công! (%s)" % [sname, String(spec.get("desc", ""))],
	}


func can_use_hot_spring(cur_day: int = -1) -> bool:
	var d: int = cur_day if cur_day > 0 else TimeManager.day
	return has_satellite(&"hot_spring") and hot_spring_used_day != d


func use_hot_spring(cur_day: int = -1) -> Dictionary:
	if not has_satellite(&"hot_spring"):
		return { "ok": false, "message": "Hãy ghép Mảnh Suối Nước Nóng Mây trước." }
	var d: int = cur_day if cur_day > 0 else TimeManager.day
	if hot_spring_used_day == d:
		return { "ok": false, "message": "Hôm nay bạn đã ngâm Suối Nước Nóng Mây rồi! Hãy quay lại ngày mai." }
	hot_spring_used_day = d
	if GameManager != null:
		GameManager.restore_energy_full()
		GameManager.restore_hp_full()
	satellites_changed.emit()
	return {
		"ok": true,
		"message": "Thư giãn tại Suối Nước Nóng Mây! Hồi đầy 100% Năng Lượng & 100% HP!",
	}


# --- P22: Floating Night Market & Sky Lanterns (Chợ Đêm Đèn Lồng & Thả Đèn Trời) ---

func is_night_market_open(cur_day: int = -1, cur_hour: int = -1) -> bool:
	var d: int = cur_day if cur_day > 0 else TimeManager.day
	var h: int = cur_hour if cur_hour >= 0 else TimeManager.get_hour()
	var is_night_window: bool = (h >= NIGHT_MARKET_OPEN_HOUR) or (h == 0)
	if not is_night_window:
		return false
	var day_in_season: int = ((d - 1) % 7) + 1
	var is_festival_night: bool = (day_in_season == 5 or day_in_season == 7)
	var is_aurora_alt: bool = skyheart_unlocked and altitude_layer == AltitudeLayer.AURORA
	return is_festival_night or is_aurora_alt


func buy_night_market_item(item_id: StringName) -> Dictionary:
	var offer: Dictionary = {}
	for entry in NIGHT_MARKET_OFFERS:
		if StringName(entry["item_id"]) == item_id:
			offer = entry
			break
	if offer.is_empty():
		return { "ok": false, "message": "Chợ Đêm không bán món hàng này." }
	var price: int = int(offer.get("price", 0))
	if InventoryManager.coins < price:
		return { "ok": false, "message": "Không đủ %d Xu!" % price }
	if not InventoryManager.can_add_item(item_id, 1):
		InventoryManager.inventory_full.emit(item_id)
		return { "ok": false, "message": "Túi đồ đã đầy! Hãy cất bớt đồ trước." }
	InventoryManager.add_coins(-price)
	InventoryManager.add_item(item_id, 1)
	var d: ItemData = InventoryManager.get_item_data(item_id)
	var nm: String = d.display_name if d != null else String(item_id)
	return {
		"ok": true,
		"item_id": item_id,
		"message": "Đã mua %s tại Chợ Đêm (-%d Xu)!" % [nm, price],
	}


func release_sky_lantern(wish_id: StringName, color_key: String = "gold", cur_day: int = -1) -> Dictionary:
	if not LANTERN_WISH_SPECS.has(wish_id):
		return { "ok": false, "message": "Điều ước không hợp lệ." }
	var safe_color: String = color_key if LANTERN_COLOR_SPECS.has(color_key) else "gold"
	if InventoryManager.coins < LANTERN_RELEASE_COST:
		return { "ok": false, "message": "Cần %d Xu để mua Đèn Trời & gửi điều ước." % LANTERN_RELEASE_COST }
	InventoryManager.add_coins(-LANTERN_RELEASE_COST)
	var d: int = cur_day if cur_day > 0 else TimeManager.day
	lantern_wish_id = wish_id
	lantern_wish_color = safe_color
	lantern_wish_expire_day = d + LANTERN_WISH_DURATION_DAYS - 1
	night_market_changed.emit()
	var wspec: Dictionary = LANTERN_WISH_SPECS[wish_id] as Dictionary
	var wname: String = String(wspec.get("name", String(wish_id)))
	_log_notification(d, TimeManager.get_hour(), "lantern", "Đã thả Đèn Trời (%s) — hiệu lực đến hết Ngày %d!" % [wname, lantern_wish_expire_day])
	return {
		"ok": true,
		"wish_id": wish_id,
		"color_key": safe_color,
		"expire_day": lantern_wish_expire_day,
		"message": "★ Đã thả Đèn Trời! Nhận %s kéo dài 3 ngày (đến hết Ngày %d)!" % [wname, lantern_wish_expire_day],
	}


func get_active_lantern_wish(cur_day: int = -1) -> StringName:
	if lantern_wish_id == &"":
		return &""
	var d: int = cur_day if cur_day > 0 else TimeManager.day
	if d > lantern_wish_expire_day:
		return &""
	return lantern_wish_id


func get_lantern_wish_days_left(cur_day: int = -1) -> int:
	if get_active_lantern_wish(cur_day) == &"":
		return 0
	var d: int = cur_day if cur_day > 0 else TimeManager.day
	return maxi(0, lantern_wish_expire_day - d + 1)


func get_lantern_harvest_bonus_chance(cur_day: int = -1) -> float:
	return 0.25 if get_active_lantern_wish(cur_day) == &"harvest" else 0.0


func get_lantern_sell_price_multiplier(cur_day: int = -1) -> float:
	return 1.20 if get_active_lantern_wish(cur_day) == &"fortune" else 1.0


func get_lantern_scout_jackpot_bonus(cur_day: int = -1) -> float:
	return 0.25 if get_active_lantern_wish(cur_day) == &"treasure" else 0.0
