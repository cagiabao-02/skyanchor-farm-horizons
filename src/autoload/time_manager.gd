extends Node
## Single source of truth for in-game day and time (06:00 -> 01:00 next morning).

const START_HOUR: int = 6
## 25 represents 01:00 AM of the following morning (19 in-game hours per day).
const DAY_LIMIT_HOUR: int = 25
const MINUTES_PER_HOUR: int = 60
const START_MINUTES: int = START_HOUR * MINUTES_PER_HOUR
const DAY_LIMIT_MINUTES: int = DAY_LIMIT_HOUR * MINUTES_PER_HOUR

enum WeatherType {
	SUNNY,
	RAIN,
	WINDY,
	SNOW,
}

enum Season {
	SPRING,
	SUMMER,
	AUTUMN,
	WINTER,
}

const DAYS_PER_SEASON: int = 7

signal time_changed(day: int, hour: int, minute: int)
signal hour_changed(day: int, hour: int)
signal day_started(day: int)
signal day_limit_reached(day: int)
signal weather_changed(weather: WeatherType)
signal season_changed(new_season: Season)

## 1.0 real second per clock tick, stepping +5 in-game minutes per tick
## => 19 in-game hours = ~3.8 real minutes per day (06:00 -> 06:05 -> 06:10...).
var seconds_per_tick: float = 1.0
var minutes_per_tick: int = 5
var day: int = 1
var minutes_in_day: int = START_MINUTES
var current_weather: WeatherType = WeatherType.SUNNY
var is_paused: bool = false
var defer_day_limit_sleep: bool = false

var _accumulated_seconds: float = 0.0
var _weather_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_weather_rng.randomize()


func is_raining() -> bool:
	return current_weather == WeatherType.RAIN


func _process(delta: float) -> void:
	if is_paused or GameManager.is_control_locked():
		return
	if seconds_per_tick <= 0.0 or minutes_per_tick <= 0:
		return

	_accumulated_seconds += delta
	var whole_ticks: int = int(floor(_accumulated_seconds / seconds_per_tick))
	if whole_ticks > 0:
		_accumulated_seconds -= float(whole_ticks) * seconds_per_tick
		advance_minutes(whole_ticks * minutes_per_tick)


func advance_minutes(delta_minutes: int) -> void:
	if delta_minutes <= 0:
		return

	var remaining: int = delta_minutes
	while remaining > 0:
		var prev_hour: int = get_hour()
		minutes_in_day += 1
		remaining -= 1

		var cur_hour: int = get_hour()
		if cur_hour != prev_hour:
			hour_changed.emit(day, cur_hour)

		if minutes_in_day >= DAY_LIMIT_MINUTES:
			minutes_in_day = DAY_LIMIT_MINUTES
			time_changed.emit(day, get_hour(), get_minute())
			if defer_day_limit_sleep:
				is_paused = true
				day_limit_reached.emit(day)
				return
			day_limit_reached.emit(day)
			sleep_to_next_day()
			return

	time_changed.emit(day, get_hour(), get_minute())


func sleep_to_next_day() -> void:
	var prev_season: Season = get_season(day)
	day += 1
	var next_season: Season = get_season(day)
	minutes_in_day = START_MINUTES
	_accumulated_seconds = 0.0
	current_weather = roll_daily_weather(day)
	if next_season != prev_season:
		season_changed.emit(next_season)
	weather_changed.emit(current_weather)
	day_started.emit(day)
	hour_changed.emit(day, START_HOUR)
	time_changed.emit(day, START_HOUR, 0)


func reset_for_new_game() -> void:
	day = 1
	minutes_in_day = START_MINUTES
	_accumulated_seconds = 0.0
	current_weather = WeatherType.SUNNY
	is_paused = false
	weather_changed.emit(current_weather)
	time_changed.emit(day, START_HOUR, 0)


func get_season(target_day: int = -1) -> Season:
	var d: int = day if target_day < 1 else target_day
	var idx: int = int(floor(float(d - 1) / float(DAYS_PER_SEASON))) % 4
	return idx as Season


func get_day_in_season(target_day: int = -1) -> int:
	var d: int = day if target_day < 1 else target_day
	return ((d - 1) % DAYS_PER_SEASON) + 1


func get_season_name(s: int = -1) -> String:
	var target: Season = get_season() if s < 0 else (s as Season)
	match target:
		Season.SUMMER:
			return "Hạ"
		Season.AUTUMN:
			return "Thu"
		Season.WINTER:
			return "Đông"
		_:
			return "Xuân"


func get_season_tint(s: int = -1) -> Color:
	var target: Season = get_season() if s < 0 else (s as Season)
	match target:
		Season.SUMMER:
			return Color(1.03, 1.01, 0.94, 1.0)
		Season.AUTUMN:
			return Color(1.04, 0.94, 0.86, 1.0)
		Season.WINTER:
			return Color(0.91, 0.96, 1.04, 1.0)
		_:
			return Color(1.0, 1.01, 0.99, 1.0)


func roll_daily_weather(for_day: int) -> WeatherType:
	if for_day <= 1:
		return WeatherType.SUNNY
	var r: float = _weather_rng.randf()
	match get_season(for_day):
		Season.SUMMER:
			if r < 0.70:
				return WeatherType.SUNNY
			if r < 0.85:
				return WeatherType.RAIN
			return WeatherType.WINDY
		Season.AUTUMN:
			if r < 0.40:
				return WeatherType.SUNNY
			if r < 0.65:
				return WeatherType.RAIN
			return WeatherType.WINDY
		Season.WINTER:
			if r < 0.35:
				return WeatherType.SUNNY
			if r < 0.55:
				return WeatherType.WINDY
			return WeatherType.SNOW
		_: # SPRING
			if r < 0.50:
				return WeatherType.SUNNY
			if r < 0.85:
				return WeatherType.RAIN
			return WeatherType.WINDY


func set_weather(w: WeatherType) -> void:
	current_weather = w
	weather_changed.emit(current_weather)


func get_weather_name(w: WeatherType = current_weather) -> String:
	match w:
		WeatherType.RAIN:
			return "Mưa rào"
		WeatherType.WINDY:
			return "Gió lớn"
		WeatherType.SNOW:
			return "Tuyết rơi"
		_:
			return "Nắng đẹp"


func get_hour() -> int:
	return int(minutes_in_day / MINUTES_PER_HOUR) % 24


func get_minute() -> int:
	return minutes_in_day % MINUTES_PER_HOUR


func format_time() -> String:
	return "%02d:%02d" % [get_hour(), get_minute()]


func get_daylight_tint() -> Color:
	var hour_f: float = float(minutes_in_day) / float(MINUTES_PER_HOUR)
	var base: Color = Color.WHITE
	if hour_f < 8.0:
		var t: float = clampf((hour_f - 6.0) / 2.0, 0.0, 1.0)
		base = Color(0.95, 0.90, 0.86, 1.0).lerp(Color.WHITE, t)
	elif hour_f < 16.75:
		base = Color.WHITE
	elif hour_f < 17.5:
		var t: float = clampf((hour_f - 16.75) / 0.75, 0.0, 1.0)
		base = Color.WHITE.lerp(Color(0.92, 0.72, 0.56, 1.0), t)
	elif hour_f < 18.5:
		var t: float = clampf((hour_f - 17.5) / 1.0, 0.0, 1.0)
		base = Color(0.92, 0.72, 0.56, 1.0).lerp(Color(0.38, 0.44, 0.66, 1.0), t)
	else:
		var t_late: float = clampf((hour_f - 18.5) / 6.5, 0.0, 1.0)
		base = Color(0.38, 0.44, 0.66, 1.0).lerp(Color(0.28, 0.34, 0.54, 1.0), t_late)

	var seasonal: Color = base * get_season_tint()
	match current_weather:
		WeatherType.RAIN:
			return seasonal * Color(0.84, 0.88, 0.96, 1.0)
		WeatherType.SNOW:
			return seasonal * Color(0.91, 0.95, 1.0, 1.0)
		WeatherType.WINDY:
			return seasonal * Color(0.96, 0.98, 1.0, 1.0)
		_:
			return seasonal
