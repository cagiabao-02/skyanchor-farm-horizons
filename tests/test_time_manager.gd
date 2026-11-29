extends RefCounted
## Unit tests for TimeManager (clock progression, sleep, day limit 22:00).

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failed += 1
		_errors.append("%s: expected <%s>, got <%s>" % [label, str(expected), str(actual)])


func run() -> Dictionary:
	var tm_script: Script = load("res://src/autoload/time_manager.gd")
	var tm: Node = tm_script.new()

	var hours_seen: Array[int] = []
	var days_started: Array[int] = []
	var limits_hit: Array[int] = []
	tm.hour_changed.connect(func(_d: int, h: int) -> void: hours_seen.append(h))
	tm.day_started.connect(func(d: int) -> void: days_started.append(d))
	tm.day_limit_reached.connect(func(d: int) -> void: limits_hit.append(d))

	_assert_eq(tm.day, 1, "starts on day 1")
	_assert_eq(tm.format_time(), "06:00", "starts at 06:00")

	tm.advance_minutes(60)
	_assert_eq(tm.format_time(), "07:00", "advances 60 minutes to 07:00")
	_assert_eq(hours_seen.size(), 1, "emits hour_changed once")
	_assert_eq(hours_seen[0], 7, "hour_changed reports hour 7")

	tm.sleep_to_next_day()
	_assert_eq(tm.day, 2, "sleep increments day to 2")
	_assert_eq(tm.format_time(), "06:00", "sleep resets clock to 06:00")
	_assert_eq(days_started.size(), 1, "sleep emits day_started")
	_assert_eq(days_started[0], 2, "day_started reports day 2")

	# Advance 18 hours (1080 minutes) from 06:00 -> midnight 00:00 (still Day 2)
	tm.advance_minutes(1080)
	_assert_eq(tm.day, 2, "midnight 00:00 is still part of day 2")
	_assert_eq(tm.format_time(), "00:00", "clock wraps cleanly to 00:00 after 23:59")

	# Advance 1 more hour (60 minutes) -> hits 01:00 limit -> rolls safely to day 3 06:00
	tm.advance_minutes(60)
	_assert_eq(limits_hit.size(), 1, "hits day limit at 01:00")
	_assert_eq(limits_hit[0], 2, "day_limit_reached reports ended day 2")
	_assert_eq(tm.day, 3, "day limit transitions safely to day 3")
	_assert_eq(tm.format_time(), "06:00", "day 3 starts at 06:00")

	tm.free()
	return { "passed": _passed, "failed": _failed, "errors": _errors }
