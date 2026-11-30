extends Node
## Manages session state, island transitions, and player control locks.

enum SessionState {
	PLAYING,
	TRAVELING,
	UI_OPEN,
	PAUSED,
}

const DEFAULT_MAX_ENERGY: int = 100
const DEFAULT_FARM_NAME: String = "Nông Trại Skyanchor"

signal travel_started(from_id: String, to_id: String)
signal travel_completed(island_id: String)
signal control_lock_changed(locked: bool)
signal energy_changed(current: int, max_val: int)
signal energy_depleted()

var session_state: SessionState = SessionState.PLAYING
var farm_name: String = DEFAULT_FARM_NAME
var current_island_id: String = "home"
var saved_player_pos: Vector2 = Vector2.ZERO
var has_saved_player_pos: bool = false
var energy: int = DEFAULT_MAX_ENERGY
var max_energy: int = DEFAULT_MAX_ENERGY
var _control_lock_count: int = 0


func consume_energy(amount: int) -> bool:
	if amount <= 0:
		return true
	if energy < amount:
		energy_depleted.emit()
		return false
	energy = maxi(0, energy - amount)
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
