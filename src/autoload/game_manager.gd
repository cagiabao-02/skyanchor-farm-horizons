extends Node
## Manages session state, island transitions, and player control locks.

enum SessionState {
	PLAYING,
	TRAVELING,
	UI_OPEN,
	PAUSED,
}

signal travel_started(from_id: String, to_id: String)
signal travel_completed(island_id: String)
signal control_lock_changed(locked: bool)

var session_state: SessionState = SessionState.PLAYING
var current_island_id: String = "home"
var saved_player_pos: Vector2 = Vector2.ZERO
var has_saved_player_pos: bool = false
var _control_lock_count: int = 0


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
