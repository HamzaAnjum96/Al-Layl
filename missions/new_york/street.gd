extends "res://src/ink.gd"
## The foreground of Marlowe Avenue. Clock-driven transforms are shared by
## rendering and picking. No timers, tweens or physics carry over a replay.
const Avenue := preload("res://missions/new_york/street_avenue.gd")
const Taxi := preload("res://missions/new_york/street_taxi.gd")
const Local := preload("res://missions/new_york/street_train.gd")
const Ink := preload("res://src/ink.gd")
const STEAM := Avenue.STEAM
const LAMPS := Avenue.LAMPS
const START := 14.
const INTERVAL := 26.
const SPEED := 620.
const CAR := 304.
const CARS := 6
const LENGTH := CARS * CAR
const TOP := 481.
const HIGH := 76.
const COACH_SCALE := Vector2(CAR / 456., HIGH / 107.)
var _street := Avenue.new()
var _cars: Array[Taxi] = []
var _train: Array[Local] = []
var _puffs: Array[Node2D] = []
var _mist := Ink.new()
var _clock := 0.
var _flash := 0.
var _pass := Rect2()
var _vent := -1.
var _open := -1.
var _ready_to_draw := false


func _ready() -> void:
	_street.name = "MarloweAvenue"
	add_child(_street)
	for i in CARS:
		var carriage := Local.new()
		carriage.name = "Carriage%d" % i
		carriage.car = i
		carriage.visible = false
		carriage.scale = COACH_SCALE
		add_child(carriage)
		_train.append(carriage)
	for i in 4:
		var cab := Taxi.new()
		cab.name = "Taxi%d" % i
		cab.dark = i == 1
		cab.left = i < 2
		cab.speed = 109. if cab.left else 153.
		cab.span = 2170. if cab.left else 2250.
		cab.offset = [1417., 338., 1288., 274.][i]
		var size := .46 if cab.left else .57
		cab.scale = V(size if cab.left else -size, size)
		cab.parallax = 5. if cab.left else 12.
		add_child(cab)
		_cars.append(cab)
	for i in 12:
		var wisp := Ink.new()
		wisp.draw.connect(_paint_wisp.bind(wisp, i))
		add_child(wisp)
		_puffs.append(wisp)
	_mist.draw.connect(_paint_water)
	add_child(_mist)
	_ready_to_draw = true
	reset()


func reset() -> void:
	_vent = -1.
	_open = -1.
	for cab in _cars:
		cab.reset()
	for car in _train:
		car.holes.clear()
		car.queue_redraw()
	_street.dark_lamps = -1
	_street.blade = 1.
	_street.marquee = 1.
	_street.broken.clear()
	_street.queue_redraw()
	present(0., Vector2.ZERO, 0.)


func set_neon(blade: float, marquee: float, dark_lamps := -1) -> void:
	blade = snappedf(clampf(blade, 0., 1.), .05)
	marquee = snappedf(clampf(marquee, 0., 1.), .05)
	if _street.blade == blade and _street.marquee == marquee and _street.dark_lamps == dark_lamps:
		return
	_street.dark_lamps = dark_lamps
	_street.blade = blade
	_street.marquee = marquee
	_street.queue_redraw()


func train_rect() -> Rect2:
	return _pass


func present(t: float, drift: Vector2, flash: float) -> void:
	if not _ready_to_draw:
		return
	_clock = t
	var phase := fposmod(t - START, INTERVAL)
	var nose := 1600. - SPEED * phase
	var rolling := nose + LENGTH > 0. and t >= START
	_pass = Rect2(nose, TOP, LENGTH, HIGH) if rolling else Rect2()
	for i in CARS:
		var x := nose + CAR * i
		var car := _train[i]
		car.visible = rolling and x > -CAR - 140. and x < 1800.
		if car.visible:
			car.position = V(x, TOP)
	for cab in _cars:
		cab.tick(t, drift, 817. if cab.left else 855.)
		var pane := cab.position.x + cab.scale.x * 136.
		cab.reflect(_street.spill(pane))
	if flash != _flash:
		_flash = flash
		_street.modulate = Color.WHITE + Color(.31, .46, .59, 0.) * _flash
	# Adjacent puffs have unlike silhouettes, slow eddies and offsets.
	# Only their transforms and opacity change, even under the long lens.
	var burst := _burst()
	for i in _puffs.size():
		var puff := _puffs[i]
		var h := fposmod(t * .31 + i * .618034, 1.)
		var gust := sin(t * 1.25 + i * .147 - h * 5.) * h
		var wind := h * h * (58. + 24. * sin(t * .73 - h * 3.))
		var spread := .16 + .79 * h + .26 * burst
		puff.position = STEAM + V(wind + gust * 27. + drift.x * 4., -h * (141. + 95. * burst))
		puff.scale = V(spread * (1. + .26 * sin(i * 14.)), spread * (1. + .6 * burst))
		puff.rotation = .22 * sin(h * 9. + i * 17.)
		puff.modulate.a = (.29 + burst * .5) * smoothstep(.0, .18, h) * (1. - smoothstep(.53, 1., h))
	_mist.queue_redraw()


func _burst() -> float:
	if _vent < 0.:
		return 0.
	return smoothstep(0., .3, _clock - _vent) * (1. - smoothstep(1.3, 3.3, _clock - _vent))


func _paint_wisp(w: Node2D, i: int) -> void:
	var q := -1. if i % 2 else 1.
	w.draw_set_transform(Vector2.ZERO, 0., V(q, 1.))
	w.glow(Vector2.ZERO, 93., "9abbd7ab", .69)
	w.g("dce7f9cc", "9fadc225", [-14, 48, -8, 32, -13, 8, -36, -8, -39, -27, -25, -46, -3, -44, -14, -36, 9, -43, 34, -31, 41, -8, 32, 2, 5, -5, 22, 12, 9, 31])
	w.p("cdedfa85", [-28, -9, -36, -27, -19, -38, 1, -26, -17, -30, -21, -21])
	w.p("dcf3ff70", [11, -42, 35, -22, 25, -24, 30, -13, 15, -27, -1, -31])


func _paint_water() -> void:
	# Steam always starts in the grate. A punctured valve produces a
	# brighter jet there, then returns to its usual slow convection.
	var k := _burst()
	# Small, short-lived rings make the long pools of light flutter.
	for i in 18:
		var u := fposmod(_clock * 1.9 + i * .618, 1.)
		var x := fposmod(i * 1479.38, 1590.) + 5.
		var y := 789. + fposmod(i * 541.81, 103.)
		var radius := 1. + u * 13.
		var color := Color(Color("9cb5db").lerp(Color("f9db97"), _street.spill(x)), .3 * (1. - u))
		_mist.l(color, [x - radius, y, x, y - 2. * u], .85)
		_mist.l(color, [x, y + 2. * u, x + radius, y], .85)
	_mist.draw_set_transform(STEAM)
	_mist.glow(Vector2.ZERO, 65., "b6cef480", .21)
	for i in 3:
		var x: float = (i - 1) * 11.
		var w := 5. + 3. * k
		var y: float = -24. - k * 66. - i * 8.
		var dx := 9. * sin(_clock * 1.8 + i * .95)
		_mist.g("caecff00", "d5fafa85", [x - w, 0, x - w + dx - 7., y, x + w + dx + 5., y, x + w, 0])
	if _open >= 0.:
		_mist.draw_set_transform(Avenue.HYDRANT)
		var life := _clock - _open
		var power := smoothstep(.0, .27, life)
		for i in 21:
			var u := fposmod(life * 1.48 + i * .38197, 1.)
			var q := 1. if i % 3 else -1.
			var x := q * (117. + 39. * sin(i * 6.71)) * u
			var y := u * (u - 1.) * (190. + 70. * sin(i * 2.1)) * power + 33. * u - 4.
			_mist.l("cce0fada", [x, y, x - q * 7., y - (2. * u - 1.) * 17.], 1.8)
			_mist.glow(V(x, y), 9., "7eaeeb89")
		_mist.glow(V(6, -2), 33., "c9ebff8a")
	_mist.draw_set_transform(Vector2.ZERO)


func strike(at: Vector2) -> String:
	if _pass.has_point(at):
		var index := clampi(floori((at.x - _pass.position.x) / CAR), 0, CARS - 1)
		var car := _train[index]
		car.holes.append(car.transform.affine_inverse() * at)
		car.queue_redraw()
		return "train"
	if at.y < Avenue.RAIL:
		return ""
	for i in range(_cars.size() - 1, -1, -1):
		var part := _cars[i].strike(at, _clock)
		# Cars in each lane share speed and route length. Their
		# phase difference gives the next approach without a per-frame
		# collision solver, even if the follower is currently offscreen.
		if part == "wheel":
			var leader := _cars[i]
			var next := _cars[i ^ 1]
			if next.stop < 0.:
				var distance := fposmod(leader.offset - next.offset, next.span)
				next.stop = _clock + (distance - 273. * next.scale.y) / next.speed
		if not part.is_empty():
			return part
	if at.y < Avenue.TRUSS:
		return "metal"
	for i in 4:
		var lamp: Vector2 = LAMPS[i] if i < 2 else Avenue.GLOBES[i - 2]
		if not _street.broken.has(i) and at.distance_to(lamp) < 17.:
			_street.broken[i] = true
			_street.queue_redraw()
			return "glass"
	if Avenue.SIGN.has_point(at) and not _street.broken.has(&"diner"):
		_street.broken[&"diner"] = true
		_street.queue_redraw()
		return "neon"
	if absf(at.x - STEAM.x) < 46. and absf(at.y - STEAM.y) < 13.:
		_vent = _clock
		return "steam"
	if absf(at.x - Avenue.HYDRANT.x) < 16. and absf(at.y - Avenue.HYDRANT.y + 6.) < 21.:
		_open = _clock
		return "metal"
	return _street.strike(at)
