extends Node
## Single source of truth for in-game day and time (06:00 -> 22:00).

const START_HOUR: int = 6
const DAY_LIMIT_HOUR: int = 22
const MINUTES_PER_HOUR: int = 60
const START_MINUTES: int = START_HOUR * MINUTES_PER_HOUR
const DAY_LIMIT_MINUTES: int = DAY_LIMIT_HOUR * MINUTES_PER_HOUR

signal time_changed(day: int, hour: int, minute: int)
signal hour_changed(day: int, hour: int)
signal day_started(day: int)
signal day_limit_reached(day: int)

## 1.0 real second per in-game minute => 16 in-game hours = 16 real minutes (GDD 15-20 min target).
var seconds_per_game_minute: float = 1.0
var day: int = 1
var minutes_in_day: int = START_MINUTES
var is_paused: bool = false

var _accumulated_seconds: float = 0.0


func _process(delta: float) -> void:
	if is_paused or GameManager.is_control_locked():
		return
	if seconds_per_game_minute <= 0.0:
		return

	_accumulated_seconds += delta
	var whole_minutes: int = int(floor(_accumulated_seconds / seconds_per_game_minute))
	if whole_minutes > 0:
		_accumulated_seconds -= float(whole_minutes) * seconds_per_game_minute
		advance_minutes(whole_minutes)


func advance_minutes(delta_minutes: int) -> void:
	if delta_minutes <= 0:
		return

	var remaining: int = delta_minutes
	while remaining > 0:
		var prev_hour: int = get_hour()
		minutes_in_day += 1
		remaining -= 1

		var cur_hour: int = get_hour()
		var cur_min: int = get_minute()
		time_changed.emit(day, cur_hour, cur_min)

		if cur_hour != prev_hour:
			hour_changed.emit(day, cur_hour)

		if minutes_in_day >= DAY_LIMIT_MINUTES:
			day_limit_reached.emit(day)
			sleep_to_next_day()
			return


func sleep_to_next_day() -> void:
	day += 1
	minutes_in_day = START_MINUTES
	_accumulated_seconds = 0.0
	day_started.emit(day)
	hour_changed.emit(day, START_HOUR)
	time_changed.emit(day, START_HOUR, 0)


func reset_for_new_game() -> void:
	day = 1
	minutes_in_day = START_MINUTES
	_accumulated_seconds = 0.0
	is_paused = false
	time_changed.emit(day, START_HOUR, 0)


func get_hour() -> int:
	return int(minutes_in_day / MINUTES_PER_HOUR)


func get_minute() -> int:
	return minutes_in_day % MINUTES_PER_HOUR


func format_time() -> String:
	return "%02d:%02d" % [get_hour(), get_minute()]


func get_daylight_tint() -> Color:
	var hour_f: float = float(minutes_in_day) / float(MINUTES_PER_HOUR)
	if hour_f < 8.0:
		var t: float = clampf((hour_f - 6.0) / 2.0, 0.0, 1.0)
		return Color(0.95, 0.90, 0.86, 1.0).lerp(Color.WHITE, t)
	if hour_f < 16.5:
		return Color.WHITE
	if hour_f < 19.5:
		var t: float = clampf((hour_f - 16.5) / 3.0, 0.0, 1.0)
		return Color.WHITE.lerp(Color(1.0, 0.82, 0.68, 1.0), t)
	var t: float = clampf((hour_f - 19.5) / 2.5, 0.0, 1.0)
	return Color(1.0, 0.82, 0.68, 1.0).lerp(Color(0.56, 0.62, 0.82, 1.0), t)
