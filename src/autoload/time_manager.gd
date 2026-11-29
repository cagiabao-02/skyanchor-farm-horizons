extends Node
## Single source of truth for in-game day and time (06:00 -> 22:00).

const START_HOUR: int = 6
const DAY_LIMIT_HOUR: int = 22
const MINUTES_PER_HOUR: int = 60

signal time_changed(day: int, hour: int, minute: int)
signal hour_changed(day: int, hour: int)
signal day_started(day: int)
signal day_limit_reached(day: int)

var day: int = 1
var minutes_in_day: int = START_HOUR * MINUTES_PER_HOUR
var is_paused: bool = false


func get_hour() -> int:
	return int(minutes_in_day / MINUTES_PER_HOUR)


func get_minute() -> int:
	return minutes_in_day % MINUTES_PER_HOUR
