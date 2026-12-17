extends "res://src/ink.gd"
## The foreground of Marlowe Avenue. Clock-driven transforms are shared by
## rendering and picking. No timers, tweens or physics carry over a replay.
const Avenue := preload("res://missions/new_york/street_avenue.gd")
const Taxi := preload("res://missions/new_york/street_taxi.gd")
const Local := preload("res://missions/new_york/street_train.gd")
const Ink := preload("res://src/ink.gd")
const STEAM := Avenue.STEAM
const PLUME := preload("res://missions/new_york/street_steam.gdshader")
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
var river_lamp := true
var _street := Avenue.new()
var _cab := Taxi.new()
var _train: Array[Local] = []
var _walkers: Node2D
var _plume := Polygon2D.new()
var _vapor := ShaderMaterial.new()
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
	_plume.polygon = pts([-111, -287, 83, -287, 83, -60, 38, 4, -38, 4, -111, -155])
	_plume.position = STEAM
	_vapor.shader = PLUME
	_plume.material = _vapor
	add_child(_plume)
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
	_cab.tick(t, drift, flash, _street.marquee, river_lamp)
	_vapor.set_shader_parameter("clock", t)
	_vapor.set_shader_parameter("steam", _burst())
	_vapor.set_shader_parameter("lamp", _street.marquee)
	_vapor.set_shader_parameter("drift", drift.x * 5.)
	_vapor.set_shader_parameter("flash", flash)
	_mist.queue_redraw()


func _burst() -> float:
	if _vent < 0.:
		return 0.
	return smoothstep(0., .3, _clock - _vent) * (1. - smoothstep(1.3, 3.3, _clock - _vent))


func _paint_water() -> void:
	var k := _burst()
	# A glint at the crown, then two arcs that flatten and fade.
	for i in 34:
		var elapsed := _clock * 1.96 + i * .618
		var u := fposmod(elapsed, 1.)
		var x := fposmod(i * 1479.38 + floorf(elapsed) * 291.56, 1590.) + 5.
		var y := 802. + fposmod(i * 541.81 - floorf(elapsed) * 23.44, 92.)
		var radius := 1. + u * (10. + 4. * sin(i * 7.))
		var drop := (1. - u) * (.68 + .12 * sin(i * 1.7))
		var height := radius * .195
		var color := Color(Color("9cb5db").lerp(Color("fff7ac"), _street.spill(x)), drop)
		if u < .19:
			var lift := 1. + sin(u * 16.) * 3.
			_mist.l(color, [x - 2., y - lift, x, y], .84)
			_mist.l(color, [x + 3.4, y - lift * .64, x + 1., y], .72)
		_mist.l(color, [x - radius, y, x - radius * .65, y - height * .77, x + .3, y - height], .77)
		_mist.l(
			color,
			[x + radius, y, x + radius * .73, y + height * .82, x - radius * .33, y + height],
			.78
		)
	_mist.glow(STEAM, 62., Color("9fb6f4", .09 + .32 * k), .21)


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
