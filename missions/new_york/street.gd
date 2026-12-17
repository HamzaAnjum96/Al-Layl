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
const SPEED := 768.
const CAR := 440.
const CARS := 6
const LENGTH := CARS * CAR
const TOP := 375.
const HIGH := 118.
const COACH_SCALE := Vector2(CAR / 456., HIGH / 107.)
var _street := Avenue.new()
var _cab := Taxi.new()
var _train: Array[Local] = []
var _walkers: Node2D
var _puffs: Array[Node2D] = []
var _mist := Ink.new()
var _rail := Ink.new()
var _clock := 0.

var _pass := Rect2()
var _vent := -1.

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
	_rail.draw.connect(_draw_rail)
	add_child(_rail)
	_cab.name = "Taxi"
	add_child(_cab)
	for i in 12:
		var wisp := Ink.new()
		wisp.draw.connect(_paint_wisp.bind(wisp, i))
		add_child(wisp)
		_puffs.append(wisp)
	_mist.draw.connect(_paint_water)
	add_child(_mist)
	_ready_to_draw = true
	reset()


func place_walkers(walkers: Node2D) -> void:
	# Far to near: pavement, people on the walk, parked cab, steam.
	_walkers = walkers
	add_child(walkers)
	move_child(walkers, _cab.get_index())


func reset() -> void:
	_street.reset()
	_vent = -1.
	_cab.reset()
	for car in _train:
		car.holes.clear()
		car.queue_redraw()
	_street.light(1., 1., 0)
	present(0., Vector2.ZERO, 0.)


func set_neon(blade: float, marquee: float, dark_lamps := -1) -> void:
	blade = snappedf(clampf(blade, 0., 1.), .05)
	marquee = snappedf(clampf(marquee, 0., 1.), .05)
	if _street.blade == blade and _street.marquee == marquee and _street.dark_lamps == dark_lamps:
		return
	_street.light(blade, marquee, dark_lamps)


func train_rect() -> Rect2:
	return _pass


func _car_at(at: Vector2) -> int:
	if not _pass.has_point(at):
		return -1
	var index := clampi(floori((at.x - _pass.position.x) / CAR), 0, CARS - 1)
	var car := _train[index]
	return index if car.covers(car.transform.affine_inverse() * at) else -1


func train_at(at: Vector2) -> bool:
	return _car_at(at) >= 0


func _draw_rail() -> void:
	# The rail is visible as a thin glint in the headlights and under
	# passing cars. The glint itself never intercepts an aimed shot.
	var first := maxf(0., _pass.position.x)
	var last := minf(1600., _pass.end.x)
	var y := TOP + HIGH - 1.
	var x := _pass.position.x
	var left := first - 227.
	var right := last + 164.
	_rail.g("0e102300", "0e1023f3", [left, y, first, y, first, y + 4., left, y + 4.], 0)
	_rail.box("0e1023f3", first, y, last - first, 4.)
	_rail.g("0e1023f3", "0e102300", [last, y, right, y, right, y + 4., last, y + 4.], 0)
	_rail.l("8189ba", [first, y, last, y], 1.23)
	_rail.p("faad56b0", [x - 214., y, x + 118., y - 1., x + 144., y + .22, x + 49., y + 1.26])
	_rail.glow(V(x + 8., y), 120., "ff9a3791", .058)
	for i in 12:
		var at := 27. + 139. * i
		if at >= first and at <= last:
			_rail.box("393550", at, y + 1., 6., 2.8)
			_rail.box("ffd2a8", at + .42, y + 1., 4.5, 1.)


func present(t: float, drift: Vector2, flash: float) -> void:
	if not _ready_to_draw:
		return
	_clock = t
	var phase := fposmod(t - START, INTERVAL)
	var nose := 1600. - SPEED * phase
	var rolling := nose + LENGTH > 0. and t >= START
	_pass = Rect2(nose, TOP, LENGTH, HIGH) if rolling else Rect2()
	_rail.visible = rolling
	if rolling:
		_rail.queue_redraw()
	for i in CARS:
		var x := nose + CAR * i
		var car := _train[i]
		car.visible = rolling and x > -CAR - 140. and x < 1800.
		if car.visible:
			car.position = V(x, TOP)
	_street.present(t, flash)
	_cab.tick(t, drift, flash)
	# Adjacent puffs have unlike silhouettes, slow eddies and offsets.
	# Only their transforms and opacity change, even under the long lens.
	var burst := _burst()
	for i in _puffs.size():
		var puff := _puffs[i]
		var h := fposmod(t * .31 + i * .618034, 1.)
		var gust := sin(t * 1.25 + i * .147 - h * 5.) * h
		var wind := h * h * (22. + 18. * sin(t * .73 - h * 3.))
		var spread := .10 + .52 * h + .26 * burst
		puff.position = STEAM + V(-wind + gust * 16. + drift.x * 4., -h * (121. + 165. * burst))
		puff.scale = V(spread * (1. + .26 * sin(i * 14.)), spread * (1. + .6 * burst))
		puff.rotation = .22 * sin(h * 9. + i * 17.)
		puff.modulate.a = (
			(.29 + burst * .5) * smoothstep(.0, .18, h) * (1. - smoothstep(.53, 1., h))
		)
	_mist.queue_redraw()


func _burst() -> float:
	if _vent < 0.:
		return 0.
	return smoothstep(0., .3, _clock - _vent) * (1. - smoothstep(1.3, 3.3, _clock - _vent))


func _paint_wisp(w: Node2D, i: int) -> void:
	var q := -1. if i % 2 else 1.
	w.draw_set_transform(Vector2.ZERO, 0., V(q, 1.))
	w.glow(Vector2.ZERO, 93., "9abbd7ab", .69)
	w.g(
		"dce7f9cc",
		"9fadc225",
		[
			-14,
			48,
			-8,
			32,
			-13,
			8,
			-36,
			-8,
			-39,
			-27,
			-25,
			-46,
			-3,
			-44,
			-14,
			-36,
			9,
			-43,
			34,
			-31,
			41,
			-8,
			32,
			2,
			5,
			-5,
			22,
			12,
			9,
			31
		]
	)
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
		var y := 802. + fposmod(i * 541.81, 92.)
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
		_mist.g(
			"caecff00", "d5fafa85", [x - w, 0, x - w + dx - 7., y, x + w + dx + 5., y, x + w, 0]
		)
	_mist.draw_set_transform(Vector2.ZERO)


func strike(at: Vector2) -> String:
	var index := _car_at(at)
	if index >= 0:
		var car := _train[index]
		car.holes.append(car.transform.affine_inverse() * at)
		car.queue_redraw()
		return "train"
	if at.y < 550.:
		return ""
	# The taxi can hide part of a pedestrian without shielding the part
	# above the roof or the gap beside the windscreen.
	var part := _cab.strike(at, _clock)
	if part != "":
		return part
	if _walkers:
		var hit: String = _walkers.strike(at)
		if hit != "":
			return hit
	if Geometry2D.is_point_in_polygon(at - STEAM, pts(Avenue.IRON)):
		_vent = _clock
		return "steam"
	return _street.strike(at)
