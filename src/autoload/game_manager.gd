extends Node
## Manages session state, island transitions, and player control locks.

enum SessionState {
	PLAYING,
	TRAVELING,
	UI_OPEN,
	PAUSED,
}

const DEFAULT_MAX_ENERGY: int = 100
const DEFAULT_MAX_HP: int = 100
const HP_RESCUE_COIN_PENALTY_RATIO: float = 0.20
const DEFAULT_FARM_NAME: String = "Nông Trại Skyanchor"
const DEFAULT_OUTFIT_ID: StringName = &"default"

const OUTFIT_SPECS: Dictionary = {
	&"default": {
		"name": "Bộ Nông Dân Mây",
		"description": "Yếm xanh mây & khăn đỏ thân quen ngày đầu khởi hành.",
		"hat_tex": "",
		"walk_tex": "res://assets/sprites/player/player_walk_48x48.png",
		"actions_tex": "res://assets/sprites/player/player_actions_48x48.png",
		"fish_tex": "res://assets/sprites/player/player_fish_48x48.png",
		"sword_tex": "res://assets/sprites/player/player_sword_48x48.png",
		"eat_tex": "res://assets/sprites/player/player_eat_48x48.png",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
	},
	&"sun_straw": {
		"name": "Bộ Đồng Cỏ Nắng",
		"description": "Yếm xanh đồng cỏ, khăn vàng nắng & mũ rơm rộng vành.",
		"hat_tex": "res://assets/sprites/player/hat_sun_straw.png",
		"walk_tex": "res://assets/sprites/player/player_walk_sun_straw.png",
		"actions_tex": "res://assets/sprites/player/player_actions_sun_straw.png",
		"fish_tex": "res://assets/sprites/player/player_fish_sun_straw.png",
		"sword_tex": "res://assets/sprites/player/player_sword_sun_straw.png",
		"eat_tex": "res://assets/sprites/player/player_eat_sun_straw.png",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
	},
	&"aurora_cloak": {
		"name": "Bộ Áo Choàng Cực Quang",
		"description": "Trang phục tím cực quang, khăn sao vàng & mũ choàng.",
		"hat_tex": "res://assets/sprites/player/hat_aurora_hood.png",
		"walk_tex": "res://assets/sprites/player/player_walk_aurora_cloak.png",
		"actions_tex": "res://assets/sprites/player/player_actions_aurora_cloak.png",
		"fish_tex": "res://assets/sprites/player/player_fish_aurora_cloak.png",
		"sword_tex": "res://assets/sprites/player/player_sword_aurora_cloak.png",
		"eat_tex": "res://assets/sprites/player/player_eat_aurora_cloak.png",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
	},
	&"sakura_crown": {
		"name": "Bộ Hoa Anh Đào",
		"description": "Yếm hồng anh đào, khăn bạc hà & vòng hoa Anh Đào.",
		"hat_tex": "res://assets/sprites/player/hat_sakura_blossom.png",
		"walk_tex": "res://assets/sprites/player/player_walk_sakura_crown.png",
		"actions_tex": "res://assets/sprites/player/player_actions_sakura_crown.png",
		"fish_tex": "res://assets/sprites/player/player_fish_sakura_crown.png",
		"sword_tex": "res://assets/sprites/player/player_sword_sakura_crown.png",
		"eat_tex": "res://assets/sprites/player/player_eat_sakura_crown.png",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
	},
}

signal travel_started(from_id: String, to_id: String)
signal travel_completed(island_id: String)
signal control_lock_changed(locked: bool)
signal energy_changed(current: int, max_val: int)
signal energy_depleted()
signal hp_changed(current: int, max_val: int)
signal hp_depleted()
signal player_damaged(amount: int)
signal outfit_changed(outfit_id: StringName)

var session_state: SessionState = SessionState.PLAYING
var farm_name: String = DEFAULT_FARM_NAME
var player_outfit_id: StringName = DEFAULT_OUTFIT_ID
var current_island_id: String = "home"
var saved_player_pos: Vector2 = Vector2.ZERO
var has_saved_player_pos: bool = false
var energy: int = DEFAULT_MAX_ENERGY
var max_energy: int = DEFAULT_MAX_ENERGY
var hp: int = DEFAULT_MAX_HP
var max_hp: int = DEFAULT_MAX_HP
var _control_lock_count: int = 0


func consume_energy(amount: int) -> bool:
	if amount <= 0:
		return true
	var effective_amount: int = amount
	var im: Node = get_node_or_null("/root/IslandManager")
	if im != null and im.has_method("get_energy_cost_multiplier"):
		var mult: float = float(im.call("get_energy_cost_multiplier"))
		if mult < 0.999:
			effective_amount = maxi(1, int(round(float(amount) * mult)))
	if energy < effective_amount:
		energy_depleted.emit()
		return false
	energy = maxi(0, energy - effective_amount)
	energy_changed.emit(energy, max_energy)
	return true


func set_energy(val: int) -> void:
	energy = clampi(val, 0, max_energy)
	energy_changed.emit(energy, max_energy)


func add_energy(amount: int) -> void:
	if amount == 0:
		return
	set_energy(energy + amount)


func restore_energy_full() -> void:
	set_energy(max_energy)


static func compute_rescue_coin_penalty(current_coins: int) -> int:
	return int(floor(float(maxi(0, current_coins)) * HP_RESCUE_COIN_PENALTY_RATIO))


func set_hp(val: int) -> void:
	hp = clampi(val, 0, max_hp)
	hp_changed.emit(hp, max_hp)


func heal_hp(amount: int) -> void:
	if amount <= 0:
		return
	set_hp(hp + amount)


func restore_hp_full() -> void:
	set_hp(max_hp)


func damage_hp(amount: int) -> bool:
	if amount <= 0 or hp <= 0:
		return false
	hp = maxi(0, hp - amount)
	player_damaged.emit(amount)
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		hp_depleted.emit()
		return true
	return false


func is_control_locked() -> bool:
	return _control_lock_count > 0 or session_state != SessionState.PLAYING


func push_control_lock() -> void:
	var was_locked: bool = is_control_locked()
	_control_lock_count += 1
	if not was_locked and is_control_locked():
		control_lock_changed.emit(true)


func pop_control_lock() -> void:
	var was_locked: bool = is_control_locked()
	_control_lock_count = maxi(0, _control_lock_count - 1)
	if was_locked and not is_control_locked():
		control_lock_changed.emit(false)


func set_session_state(new_state: SessionState) -> void:
	var was_locked: bool = is_control_locked()
	session_state = new_state
	var now_locked: bool = is_control_locked()
	if was_locked != now_locked:
		control_lock_changed.emit(now_locked)


func get_all_outfit_ids() -> Array[StringName]:
	return [&"default", &"sun_straw", &"aurora_cloak", &"sakura_crown"]


func get_outfit_spec(outfit_id: StringName = &"") -> Dictionary:
	var key: StringName = outfit_id if outfit_id != &"" else player_outfit_id
	if not OUTFIT_SPECS.has(key):
		key = DEFAULT_OUTFIT_ID
	return OUTFIT_SPECS[key] as Dictionary


func set_player_outfit(outfit_id: StringName) -> bool:
	if not OUTFIT_SPECS.has(outfit_id):
		return false
	player_outfit_id = outfit_id
	outfit_changed.emit(player_outfit_id)
	return true
