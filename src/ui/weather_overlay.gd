class_name WeatherOverlay
extends Node2D
## World-space pixel-art weather renderer for Rain, Strong Wind, and Snow.
## Particles drift in world coordinates (never sliding with the camera) and rain
## splashes spawn strictly inside the active island's solid ground rectangle.

const RAIN_COUNT: int = 96
const RAIN_CLOUD_COUNT: int = 6
const SPLASH_COUNT: int = 18
const WIND_LEAF_COUNT: int = 38
const WIND_GUST_COUNT: int = 14
const SNOW_COUNT: int = 88
const AMBIENT_PETAL_COUNT: int = 16
const FIREFLY_COUNT: int = 14
const METEOR_COUNT: int = 5
const SKY_MARGIN: float = 110.0

var _weather: int = 0
var _ambient_mode: StringName = &"none"
var _ambient_particles: Array[Dictionary] = []
var _meteors: Array[Dictionary] = []
var _island_rect: Rect2 = Rect2(0.0, 0.0, 448.0, 288.0)
var _sky_rect: Rect2 = Rect2(-110.0, -90.0, 668.0, 468.0)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _particles: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []
var _gusts: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _aurora_time: float = 0.0


static func get_ambient_mode(season: int, weather: int, day: int, hour: int) -> StringName:
	if IslandManager.is_meteor_shower_active(day, hour):
		return &"meteor_shower"
	if IslandManager != null and IslandManager.altitude_layer == IslandManager.AltitudeLayer.AURORA and (hour >= 19 or hour < 5):
		return &"meteor_shower"
	if IslandManager != null and IslandManager.altitude_layer == IslandManager.AltitudeLayer.MIST and weather == 0:
		return &"cloud_mist"
	if (hour >= 19 or hour < 5) and (season == 0 or season == 1) and weather != 1 and weather != 3:
		return &"fireflies"
	if weather == 0 and hour >= 6 and hour < 19:
		if season == 0:
			return &"spring_petals"
		if season == 2:
			return &"autumn_leaves"
	return &"none"


func _ready() -> void:
	z_index = 50
	_rng.randomize()
	set_weather(TimeManager.current_weather)
	TimeManager.weather_changed.connect(set_weather)
	TimeManager.hour_changed.connect(func(_d: int, _h: int) -> void: _refresh_ambient_effects())
	TimeManager.season_changed.connect(func(_s: int) -> void: _refresh_ambient_effects())
	if IslandManager != null and IslandManager.has_signal("altitude_changed"):
		IslandManager.altitude_changed.connect(func(_o: int, _n: int) -> void: _refresh_ambient_effects())


var _indoor_suppressed: bool = false


func set_indoor_suppressed(suppressed: bool) -> void:
	_indoor_suppressed = suppressed
	if _indoor_suppressed:
		visible = false
		set_process(false)
	else:
		set_weather(_weather)


func set_island_bounds(rect: Rect2) -> void:
	_island_rect = rect
	_sky_rect = Rect2(
		rect.position.x - SKY_MARGIN,
		rect.position.y - SKY_MARGIN,
		rect.size.x + SKY_MARGIN * 2.0,
		rect.size.y + SKY_MARGIN * 2.0
	)
	if visible:
		set_weather(_weather)


func set_weather(w: int) -> void:
	_weather = w
	_particles.clear()
	_splashes.clear()
	_gusts.clear()
	_clouds.clear()
	_refresh_ambient_effects()
	var active_weather: bool = (_weather != TimeManager.WeatherType.SUNNY)
	visible = (not _indoor_suppressed) and (active_weather or _ambient_mode != &"none")
	set_process(visible)
	if not active_weather:
		queue_redraw()
		return

	var sx0: float = _sky_rect.position.x
	var sy0: float = _sky_rect.position.y
	var sx1: float = _sky_rect.end.x
	var sy1: float = _sky_rect.end.y
	var gx0: float = _island_rect.position.x + 8.0
	var gy0: float = _island_rect.position.y + 8.0
	var gx1: float = maxf(gx0 + 16.0, _island_rect.end.x - 8.0)
	var gy1: float = maxf(gy0 + 16.0, _island_rect.end.y - 10.0)

	match _weather:
		TimeManager.WeatherType.RAIN:
			for _i in range(RAIN_COUNT):
				_particles.append({
					"x": _rng.randf_range(sx0, sx1),
					"y": _rng.randf_range(sy0, sy1),
					"speed": _rng.randf_range(220.0, 310.0),
					"len": _rng.randf_range(6.0, 11.0),
					"alpha": _rng.randf_range(0.35, 0.72),
				})
			for _i in range(SPLASH_COUNT):
				_splashes.append({
					"x": _rng.randf_range(gx0, gx1),
					"y": _rng.randf_range(gy0, gy1),
					"life": _rng.randf_range(0.0, 0.45),
					"max_life": 0.45,
				})
			for i in range(RAIN_CLOUD_COUNT):
				var band_y: float = lerpf(gy0 - 18.0, gy1 - 12.0, (float(i) + 0.5) / float(RAIN_CLOUD_COUNT))
				_clouds.append({
					"x": _rng.randf_range(sx0, sx1),
					"y": band_y + _rng.randf_range(-16.0, 16.0),
					"w": _rng.randf_range(64.0, 108.0),
					"h": _rng.randf_range(18.0, 28.0),
					"vx": _rng.randf_range(10.0, 20.0),
					"alpha": _rng.randf_range(0.28, 0.42),
				})
		TimeManager.WeatherType.WINDY:
			var leaf_colors: Array[Color] = [
				Color(0.56, 0.80, 0.44, 0.90),
				Color(0.72, 0.88, 0.52, 0.88),
				Color(0.98, 0.84, 0.86, 0.85),
				Color(0.96, 0.92, 0.68, 0.85),
			]
			for _i in range(WIND_LEAF_COUNT):
				_particles.append({
					"x": _rng.randf_range(sx0, sx1),
					"y": _rng.randf_range(sy0, sy1),
					"vx": _rng.randf_range(135.0, 215.0),
					"vy": _rng.randf_range(12.0, 32.0),
					"phase": _rng.randf_range(0.0, TAU),
					"size": _rng.randi_range(2, 3),
					"color": leaf_colors[_rng.randi_range(0, leaf_colors.size() - 1)],
				})
			for _i in range(WIND_GUST_COUNT):
				_gusts.append({
					"x": _rng.randf_range(sx0, sx1),
					"y": _rng.randf_range(sy0, sy1),
					"vx": _rng.randf_range(210.0, 310.0),
					"len": _rng.randf_range(28.0, 56.0),
					"alpha": _rng.randf_range(0.14, 0.28),
				})
		TimeManager.WeatherType.SNOW:
			for _i in range(SNOW_COUNT):
				_particles.append({
					"x": _rng.randf_range(sx0, sx1),
					"y": _rng.randf_range(sy0, sy1),
					"vy": _rng.randf_range(20.0, 44.0),
					"drift": _rng.randf_range(10.0, 24.0),
					"phase": _rng.randf_range(0.0, TAU),
					"size": _rng.randi_range(1, 3),
					"alpha": _rng.randf_range(0.55, 0.95),
				})
	queue_redraw()


func _refresh_ambient_effects() -> void:
	var tm: Node = get_node_or_null("/root/TimeManager") if is_inside_tree() else null
	var season: int = int(tm.call("get_season")) if (tm != null and tm.has_method("get_season")) else 0
	var day: int = int(tm.get("day")) if (tm != null and tm.get("day") != null) else 1
	var hour: int = int(tm.call("get_hour")) if (tm != null and tm.has_method("get_hour")) else 8
	var mode: StringName = get_ambient_mode(season, _weather, day, hour)
	_ambient_mode = mode
	_ambient_particles.clear()
	_meteors.clear()

	var gx0: float = _island_rect.position.x + 10.0
	var gy0: float = _island_rect.position.y + 10.0
	var gx1: float = maxf(gx0 + 16.0, _island_rect.end.x - 10.0)
	var gy1: float = maxf(gy0 + 16.0, _island_rect.end.y - 12.0)

	if mode == &"spring_petals" or mode == &"autumn_leaves":
		var palette: Array[Color] = []
		if mode == &"spring_petals":
			palette = [Color(0.91, 0.71, 0.67, 0.85), Color(0.95, 0.85, 0.77, 0.85)]
		else:
			palette = [Color(0.84, 0.62, 0.38, 0.88), Color(0.93, 0.73, 0.47, 0.88), Color(0.74, 0.46, 0.49, 0.86)]
		for _i in range(AMBIENT_PETAL_COUNT):
			_ambient_particles.append({
				"x": _rng.randf_range(_sky_rect.position.x, _sky_rect.end.x),
				"y": _rng.randf_range(_sky_rect.position.y, _sky_rect.end.y),
				"vx": _rng.randf_range(12.0, 26.0),
				"vy": _rng.randf_range(8.0, 18.0),
				"phase": _rng.randf_range(0.0, TAU),
				"color": palette[_rng.randi_range(0, palette.size() - 1)],
			})
	elif mode == &"fireflies":
		for _i in range(FIREFLY_COUNT):
			_ambient_particles.append({
				"x": _rng.randf_range(gx0, gx1),
				"y": _rng.randf_range(gy0, gy1),
				"vx": _rng.randf_range(-10.0, 10.0),
				"vy": _rng.randf_range(-8.0, 8.0),
				"phase": _rng.randf_range(0.0, TAU),
			})
	elif mode == &"cloud_mist":
		for _i in range(10):
			_ambient_particles.append({
				"x": _rng.randf_range(_sky_rect.position.x, _sky_rect.end.x),
				"y": _rng.randf_range(gy0 - 8.0, gy1 + 8.0),
				"vx": _rng.randf_range(8.0, 18.0),
				"w": _rng.randf_range(44.0, 88.0),
				"h": _rng.randf_range(10.0, 18.0),
				"alpha": _rng.randf_range(0.14, 0.24),
			})
	elif mode == &"meteor_shower":
		var mult: int = maxi(1, int(round(IslandManager.get_altitude_meteor_multiplier()))) if IslandManager != null else 1
		var total_meteors: int = METEOR_COUNT * mult
		for _i in range(total_meteors):
			_meteors.append({
				"x": _rng.randf_range(_sky_rect.position.x + 40.0, _sky_rect.end.x),
				"y": _rng.randf_range(_sky_rect.position.y, _sky_rect.position.y + 120.0),
				"vx": -_rng.randf_range(180.0, 260.0),
				"vy": _rng.randf_range(110.0, 165.0),
				"life": _rng.randf_range(0.0, 2.4),
				"max_life": _rng.randf_range(0.55, 0.95),
				"cooldown": _rng.randf_range(0.4, 1.8),
			})

	visible = (not _indoor_suppressed) and ((_weather != TimeManager.WeatherType.SUNNY) or (_ambient_mode != &"none"))
	set_process(visible)
	queue_redraw()


func _process(delta: float) -> void:
	_aurora_time += delta
	var sx0: float = _sky_rect.position.x
	var sy0: float = _sky_rect.position.y
	var sx1: float = _sky_rect.end.x
	var sy1: float = _sky_rect.end.y
	var gx0: float = _island_rect.position.x + 8.0
	var gy0: float = _island_rect.position.y + 8.0
	var gx1: float = maxf(gx0 + 16.0, _island_rect.end.x - 8.0)
	var gy1: float = maxf(gy0 + 16.0, _island_rect.end.y - 10.0)

	match _weather:
		TimeManager.WeatherType.RAIN:
			for p in _particles:
				var spd: float = float(p["speed"])
				p["x"] = float(p["x"]) - spd * 0.22 * delta
				p["y"] = float(p["y"]) + spd * delta
				if float(p["y"]) > sy1 or float(p["x"]) < sx0 - 16.0:
					p["x"] = _rng.randf_range(sx0, sx1 + 80.0)
					p["y"] = _rng.randf_range(sy0 - 24.0, sy0)
			for s in _splashes:
				s["life"] = float(s["life"]) + delta
				if float(s["life"]) >= float(s["max_life"]):
					s["life"] = 0.0
					s["x"] = _rng.randf_range(gx0, gx1)
					s["y"] = _rng.randf_range(gy0, gy1)
			for c in _clouds:
				var cx: float = float(c["x"]) + float(c["vx"]) * delta
				var cw: float = float(c["w"])
				if cx - cw * 0.6 > sx1 + 40.0:
					cx = sx0 - cw * 0.6 - _rng.randf_range(10.0, 50.0)
					c["y"] = _rng.randf_range(gy0 - 18.0, gy1 - 10.0)
				c["x"] = cx
		TimeManager.WeatherType.WINDY:
			for p in _particles:
				var ph: float = float(p["phase"]) + delta * 4.5
				p["phase"] = ph
				p["x"] = float(p["x"]) + float(p["vx"]) * delta
				p["y"] = float(p["y"]) + (float(p["vy"]) + sin(ph) * 28.0) * delta
				if float(p["x"]) > sx1 or float(p["y"]) > sy1:
					p["x"] = _rng.randf_range(sx0 - 24.0, sx0)
					p["y"] = _rng.randf_range(sy0, sy1 - 20.0)
			for g in _gusts:
				g["x"] = float(g["x"]) + float(g["vx"]) * delta
				if float(g["x"]) > sx1 + 40.0:
					g["x"] = sx0 - float(g["len"]) - _rng.randf_range(10.0, 90.0)
					g["y"] = _rng.randf_range(sy0, sy1)
		TimeManager.WeatherType.SNOW:
			for p in _particles:
				var ph: float = float(p["phase"]) + delta * 1.8
				p["phase"] = ph
				p["x"] = float(p["x"]) + sin(ph) * float(p["drift"]) * delta
				p["y"] = float(p["y"]) + float(p["vy"]) * delta
				if float(p["y"]) > sy1:
					p["y"] = sy0
					p["x"] = _rng.randf_range(sx0, sx1)
				elif float(p["x"]) < sx0:
					p["x"] = sx1
				elif float(p["x"]) > sx1:
					p["x"] = sx0

	if _ambient_mode == &"spring_petals" or _ambient_mode == &"autumn_leaves":
		for ap in _ambient_particles:
			var ph: float = float(ap["phase"]) + delta * 2.2
			ap["phase"] = ph
			ap["x"] = float(ap["x"]) + float(ap["vx"]) * delta
			ap["y"] = float(ap["y"]) + (float(ap["vy"]) + sin(ph) * 10.0) * delta
			if float(ap["x"]) > sx1 or float(ap["y"]) > sy1:
				ap["x"] = _rng.randf_range(sx0, sx1 - 40.0)
				ap["y"] = _rng.randf_range(sy0 - 16.0, sy0)
	elif _ambient_mode == &"fireflies":
		for ff in _ambient_particles:
			var ph: float = float(ff["phase"]) + delta * 2.8
			ff["phase"] = ph
			var nx: float = float(ff["x"]) + (float(ff["vx"]) + sin(ph * 0.7) * 8.0) * delta
			var ny: float = float(ff["y"]) + (float(ff["vy"]) + cos(ph * 0.9) * 6.0) * delta
			if nx < gx0 or nx > gx1:
				ff["vx"] = -float(ff["vx"])
				nx = clampf(nx, gx0, gx1)
			if ny < gy0 or ny > gy1:
				ff["vy"] = -float(ff["vy"])
				ny = clampf(ny, gy0, gy1)
			ff["x"] = nx
			ff["y"] = ny
	elif _ambient_mode == &"cloud_mist":
		for mp in _ambient_particles:
			var nx: float = float(mp["x"]) + float(mp["vx"]) * delta
			if nx > sx1 + 50.0:
				nx = sx0 - 50.0
			mp["x"] = nx
	elif _ambient_mode == &"meteor_shower":
		for mt in _meteors:
			var cd: float = float(mt["cooldown"])
			if cd > 0.0:
				mt["cooldown"] = cd - delta
				continue
			var lf: float = float(mt["life"]) + delta
			mt["life"] = lf
			mt["x"] = float(mt["x"]) + float(mt["vx"]) * delta
			mt["y"] = float(mt["y"]) + float(mt["vy"]) * delta
			if lf >= float(mt["max_life"]):
				mt["life"] = 0.0
				mt["cooldown"] = _rng.randf_range(0.8, 2.6)
				mt["x"] = _rng.randf_range(sx0 + 120.0, sx1)
				mt["y"] = _rng.randf_range(sy0, sy0 + 90.0)

	queue_redraw()


func _draw() -> void:
	match _weather:
		TimeManager.WeatherType.RAIN:
			# Soft drifting rain clouds & ground shadows passing overhead
			for c in _clouds:
				var cx: float = floor(float(c["x"]))
				var cy: float = floor(float(c["y"]))
				var cw: float = floor(float(c["w"]))
				var ch: float = floor(float(c["h"]))
				var ca: float = float(c["alpha"])
				# Gentle shadow cast onto the island below the cloud
				var sh_col: Color = Color(0.12, 0.18, 0.30, ca * 0.34)
				draw_rect(Rect2(cx - cw * 0.42, cy + 28.0, cw * 0.84, ch * 0.45), sh_col, true)
				draw_rect(Rect2(cx - cw * 0.30, cy + 25.0, cw * 0.60, ch * 0.60), sh_col, true)
				# Layered pixel-stepped rain cloud puffs (translucent so gameplay stays crisp)
				var dark_col: Color = Color(0.36, 0.44, 0.58, ca)
				var mid_col: Color = Color(0.50, 0.58, 0.72, ca * 1.05)
				var top_col: Color = Color(0.68, 0.76, 0.88, ca * 0.85)
				draw_rect(Rect2(cx - cw * 0.50, cy, cw, ch * 0.46), dark_col, true)
				draw_rect(Rect2(cx - cw * 0.40, cy - ch * 0.28, cw * 0.80, ch * 0.56), mid_col, true)
				draw_rect(Rect2(cx - cw * 0.22, cy - ch * 0.48, cw * 0.46, ch * 0.44), top_col, true)
				draw_rect(Rect2(cx + cw * 0.08, cy - ch * 0.38, cw * 0.28, ch * 0.34), top_col, true)
			for p in _particles:
				var x: float = float(p["x"])
				var y: float = float(p["y"])
				var l: float = float(p["len"])
				var col: Color = Color(0.74, 0.88, 1.0, float(p["alpha"]))
				draw_line(Vector2(x, y), Vector2(x - l * 0.22, y + l), col, 1.0)
			for s in _splashes:
				var t: float = float(s["life"]) / float(s["max_life"])
				var r: float = 1.0 + t * 3.5
				var col: Color = Color(0.82, 0.92, 1.0, (1.0 - t) * 0.50)
				draw_rect(Rect2(float(s["x"]) - r, float(s["y"]) - r * 0.4, r * 2.0, maxf(1.0, r * 0.8)), col, false, 1.0)
		TimeManager.WeatherType.WINDY:
			for g in _gusts:
				var gx: float = float(g["x"])
				var gy: float = float(g["y"])
				var gl: float = float(g["len"])
				var col: Color = Color(0.96, 0.99, 1.0, float(g["alpha"]))
				draw_line(Vector2(gx, gy), Vector2(gx + gl, gy + 2.0), col, 1.0)
			for p in _particles:
				var px: float = floor(float(p["x"]))
				var py: float = floor(float(p["y"]))
				var sz: float = float(p["size"])
				var col: Color = p["color"] as Color
				draw_rect(Rect2(px, py, sz, maxf(1.0, sz - 1.0)), col, true)
		TimeManager.WeatherType.SNOW:
			for p in _particles:
				var px: float = floor(float(p["x"]))
				var py: float = floor(float(p["y"]))
				var sz: int = int(p["size"])
				var col: Color = Color(0.95, 0.98, 1.0, float(p["alpha"]))
				if sz >= 3:
					draw_rect(Rect2(px, py - 1.0, 1.0, 3.0), col, true)
					draw_rect(Rect2(px - 1.0, py, 3.0, 1.0), col, true)
				else:
					draw_rect(Rect2(px, py, float(sz), float(sz)), col, true)

	if _ambient_mode == &"spring_petals" or _ambient_mode == &"autumn_leaves":
		for ap in _ambient_particles:
			draw_rect(Rect2(floor(float(ap["x"])), floor(float(ap["y"])), 2.0, 2.0), ap["color"] as Color, true)
	elif _ambient_mode == &"fireflies":
		for ff in _ambient_particles:
			var glow: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(float(ff["phase"])))
			var fx: float = floor(float(ff["x"]))
			var fy: float = floor(float(ff["y"]))
			draw_circle(Vector2(fx, fy), 3.0, Color(0.92, 0.96, 0.54, glow * 0.28))
			draw_rect(Rect2(fx - 1.0, fy - 1.0, 2.0, 2.0), Color(0.98, 0.98, 0.76, glow), true)
	elif _ambient_mode == &"cloud_mist":
		for mp in _ambient_particles:
			var mx: float = float(mp["x"])
			var my: float = float(mp["y"])
			var mw: float = float(mp["w"])
			var mh: float = float(mp["h"])
			var ma: float = float(mp["alpha"])
			draw_rect(Rect2(mx - mw * 0.5, my - mh * 0.5, mw, mh), Color(0.90, 0.97, 0.96, ma), true)
	elif _ambient_mode == &"meteor_shower":
		# Shimmering Aurora ribbons across the upper sky when on the Aurora Layer (4,500m)
		if IslandManager != null and IslandManager.altitude_layer == IslandManager.AltitudeLayer.AURORA:
			for band in range(3):
				var by: float = _sky_rect.position.y + 34.0 + float(band) * 20.0 + sin(_aurora_time * 0.9 + float(band)) * 6.0
				var col: Color = Color(0.44, 0.92, 0.80, 0.14) if band % 2 == 0 else Color(0.68, 0.56, 0.96, 0.14)
				draw_rect(Rect2(_sky_rect.position.x, by, _sky_rect.size.x, 12.0), col, true)
		for mt in _meteors:
			if float(mt["cooldown"]) > 0.0:
				continue
			var t: float = clampf(float(mt["life"]) / maxf(0.01, float(mt["max_life"])), 0.0, 1.0)
			var alpha: float = sin(t * PI)
			var mx: float = float(mt["x"])
			var my: float = float(mt["y"])
			var tail: Vector2 = Vector2(mx - float(mt["vx"]) * 0.14, my - float(mt["vy"]) * 0.14)
			draw_line(Vector2(mx, my), tail, Color(0.97, 0.92, 0.67, alpha * 0.85), 1.5)
			draw_circle(Vector2(mx, my), 2.0, Color(1.0, 0.98, 0.86, alpha))
