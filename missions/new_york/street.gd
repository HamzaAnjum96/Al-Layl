extends "res://src/ink.gd"
## The foreground of Marlowe Avenue. Clock-driven transforms are shared by
## rendering and picking. No timers, tweens or physics carry over a replay.
const Breeze = preload("res://src/air/breeze.gd")
const Vapor = preload("res://missions/new_york/vapor.gd")
const P := preload("res://missions/new_york/projection.gd")
const Avenue := preload("res://missions/new_york/street_avenue.gd")
const Taxi := preload("res://missions/new_york/street_taxi.gd")
const Local := preload("res://missions/new_york/street_train.gd")
const Ink := preload("res://src/ink.gd")
const STEAM := Avenue.STEAM
const PLUME := preload("res://missions/new_york/street_steam.gdshader")
const START := 14.
const INTERVAL := 26.
const SPEED := 768.
const ENTRY := 1600.
# The elevated track crosses the middle lane between the hotel and cab.
# Enter the extended view early while keeping the original crossing time.
const TRACK_DEPTH := P.TRACK_DEPTH
const LEAD := (Avenue.EAST - ENTRY + 220.) / SPEED
const CAR := 440.
const CARS := 6
const LENGTH := CARS * CAR
const TOP := 375.
const HIGH := 118.
const COACH_SCALE := Vector2(CAR / 456., HIGH / 107.)
var river_lamp := true
var kitchen_lit := true
var _powered := true
var _alley := true
var _sign := true
var _shops := 15
var _sweep := 0.
var _spills := PackedColorArray()
var _street := Avenue.new()
var _cab := Taxi.new()
var _train: Array[Local] = []
var _walkers: Node2D
var _service: Node2D
var _plume := Polygon2D.new()
var _vapor := ShaderMaterial.new()
var _mist := Ink.new()
var viaduct := preload("res://missions/new_york/viaduct.gd").new()
var reduced := false
var _admitted_until := -1.
var _rail := Ink.new()
var _weather := Node2D.new()
var _air := ShaderMaterial.new()
var _crossing := -1
var _clock := 0.

var _drift := Vector2.ZERO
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
	_air.shader = preload("res://missions/new_york/rail_weather.gdshader")
	_air.set_shader_parameter("grain", Avenue.aggregate())
	_air.set_shader_parameter("route", V(CAR, LENGTH))
	_weather.material = _air
	_weather.draw.connect(_paint_weather)
	add_child(_weather)
	_rail.draw.connect(_draw_rail)
	add_child(_rail)
	add_child(viaduct)
	_cab.name = "Taxi"
	add_child(_cab)
	_plume.polygon = pts(
		[-138, -287, 87, -287, 87, -83, 48, 4, 58, 59, -79, 59, -48, 4, -138, -170]
	)
	_plume.position = STEAM
	_vapor.shader = PLUME
	_vapor.set_shader_parameter("grit", Avenue.aggregate())
	_vapor.set_shader_parameter("grate", STEAM)
	_plume.material = _vapor
	add_child(_plume)
	_mist.draw.connect(_paint_water)
	add_child(_mist)
	_ready_to_draw = true
	reset()


func place_sidewalk(walkers: Node2D, service: Node2D) -> void:
	# The transformer plinth projects onto the paving. The people on
	# the walk and the parked cab can both pass in front of it.
	_service = service
	add_child(service)
	move_child(service, _street.get_index() + 1)
	_walkers = walkers
	add_child(walkers)
	move_child(walkers, _cab.get_index())


func reset() -> void:
	_crossing = -1
	_street.reset()
	viaduct.reset()
	_admitted_until = -1.
	_vent = -1.
	_cab.reset()
	for car in _train:
		car.reset()
	district(true, PackedColorArray(), 0., true, true, 15)
	_street.light(1., 1., 0)
	present(0., Vector2.ZERO, 0.)


func set_neon(blade: float, marquee: float, dark_lamps := -1) -> void:
	blade = snappedf(clampf(blade, 0., 1.), .05)
	marquee = snappedf(clampf(marquee, 0., 1.), .05)
	if _street.blade == blade and _street.marquee == marquee and _street.dark_lamps == dark_lamps:
		return
	_street.light(blade, marquee, dark_lamps)


func district(
	powered: bool, lamps: PackedColorArray, sweep: float, alley: bool, sign_lit: bool, shops: int
) -> void:
	_powered = powered
	_spills = lamps
	_sweep = sweep
	_alley = alley
	_sign = sign_lit
	_shops = shops


func headlight_on() -> bool:
	return _pass.has_area() and _train[0].lens_on


func ground(rest: Vector2) -> Vector2:
	return P.project(rest, _drift)


func unproject(at: Vector2) -> Vector2:
	return P.unproject(at, _drift)


# A bird on the river side of the track hears the first train before
# its headlamp reaches the signal. Later trains find the perch empty.
func first_arrival(x: float) -> float:
	return START + (ENTRY - x) / SPEED


func train_rect() -> Rect2:
	return _pass


func _car_at(at: Vector2) -> int:
	if not _pass.has_point(at):
		return -1
	var index := clampi(floori((at.x - _pass.position.x) / CAR), 0, CARS - 1)
	var car := _train[index]
	return index if car.visible and car.covers(car.transform.affine_inverse() * at) else -1


func train_at(at: Vector2) -> bool:
	return _car_at(at) >= 0


func glazing_at(at: Vector2) -> bool:
	var index := _car_at(at)
	if index < 0:
		return false
	var car := _train[index]
	return car.pane_at(car.transform.affine_inverse() * at).has_area()


func _paint_weather() -> void:
	var lamp := Local.HEAD * COACH_SCALE
	# The lamp is the cone's origin. Wheel spray instead starts at track
	# height on the front of the car. The shader reads these local axes.
	_weather.draw_set_transform(lamp)
	_weather.draw_polygon(
		pts([-352, -70, 5, -9, 5, 9, -352, 158]),
		[Color.WHITE],
		[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	)
	_weather.draw_set_transform(V(0, HIGH))
	_weather.draw_polygon(
		pts([0, -39, LENGTH + 112, -39, LENGTH + 112, 7, 0, 7]),
		[Color.WHITE],
		[Vector2.ONE, Vector2.ONE, Vector2.ONE, Vector2.ONE]
	)


func _draw_rail() -> void:
	# The rail is visible as a thin glint in the headlights and under
	# passing cars. The glint itself never intercepts an aimed shot.
	var first := minf(_pass.end.x, maxf(Avenue.WEST, _pass.position.x))
	var last := maxf(first, minf(Avenue.EAST, _pass.end.x))
	var y := _pass.end.y - 1.
	var x := _pass.position.x
	var left := first - 227.
	var right := last + 164.
	_rail.g("0e102300", "0e1023f3", [left, y, first, y, first, y + 4., left, y + 4.], 0)
	if last > first:
		_rail.box("0e1023f3", first, y, last - first, 4.)
		_rail.l("8189ba", [first, y, last, y], 1.23)
	_rail.g("0e1023f3", "0e102300", [last, y, right, y, right, y + 4., last, y + 4.], 0)
	if headlight_on():
		_rail.p("faad56b0", [x - 214., y, x + 118., y - 1., x + 144., y + .22, x + 49., y + 1.26])
		_rail.glow(V(x + 8., y), 120., "ff9a3791", .058)
	for i in range(-2, 14):
		var at := 27. + 139. * i + _drift.x * P.LENS.x * TRACK_DEPTH
		if at >= first and at <= last:
			_rail.box("393550", at, y + 1., 6., 2.8)
			_rail.box("ffd2a8", at + .42, y + 1., 4.5, 1.)


func present(t: float, drift: Vector2, flash: float) -> void:
	if not _ready_to_draw:
		return
	_clock = t
	_drift = drift
	var phase := fposmod(t - START + LEAD, INTERVAL) - LEAD
	var offset := drift * P.LENS * TRACK_DEPTH
	var nose := ENTRY - SPEED * phase + offset.x
	var rolling := nose + LENGTH > Avenue.WEST - 180. and t >= START - LEAD
	rolling = rolling and (not viaduct.cut or t <= _admitted_until)
	_pass = Rect2(nose, TOP + offset.y, LENGTH, HIGH) if rolling else Rect2()
	viaduct.present(t, offset, _pass, fposmod(START - t, INTERVAL), _street.marquee > .1, reduced)
	_weather.visible = rolling
	if rolling:
		# The meshes are pooled. Only carry damage through this crossing,
		# never onto the next local entering from offscreen.
		var trip := floori((t - START + LEAD) / INTERVAL)
		if trip != _crossing:
			for car in _train:
				if not car.holes.is_empty():
					car.reset()
			_crossing = trip
		_weather.position = _pass.position
		var lens := _pass.position + Local.HEAD * COACH_SCALE
		_air.set_shader_parameter("lead", Vector4(lens.x, lens.y, float(headlight_on()), t))
		_air.set_shader_parameter("reduced", float(reduced))
	_rail.visible = rolling
	if rolling:
		_rail.queue_redraw()
	for i in CARS:
		var x := nose + CAR * i
		var car := _train[i]
		car.visible = rolling and x + CAR > Avenue.WEST - 140. and x < Avenue.EAST + 215.
		if car.visible:
			car.position = V(x, _pass.position.y)
			car.illuminate(
				t,
				drift,
				flash,
				float(_powered),
				_street.marquee,
				river_lamp,
				_sweep,
				_spills,
				_alley,
				_sign
			)
	_street.district(
		_pass, _alley, _sign, _powered, _shops, _train[0].lens_on, _train[-1].lens_on, kitchen_lit
	)
	_street.present(t, flash, drift)
	# The closest sconce lights the bonnet even after a marquee hit.
	var wing := .65 * _street.marquee + .35 * float((_street.dark_lamps & 1) == 0)
	_cab.tick(t, drift, flash, wing, river_lamp, _street._express, _street.impact)
	_vapor.set_shader_parameter("clock", t)
	_vapor.set_shader_parameter("draft", Vapor.profile(t, STEAM.x))
	_vapor.set_shader_parameter("steam", _burst())
	# The nearby east sconce and the canopy can be broken separately.
	# Keep the steam, its reflection and the signal on the same train trip.
	_plume.position = ground(STEAM)
	var lamps := .52 * _street.marquee + .48 * float((_street.dark_lamps & 4) == 0)
	var express := _street._express - Vector4(_plume.position.x, _plume.position.x, 0., 0.)
	_vapor.set_shader_parameter("express", express)
	_vapor.set_shader_parameter("impact", _street.impact)
	_vapor.set_shader_parameter("lamp", lamps)
	_vapor.set_shader_parameter("flash", flash)
	_mist.queue_redraw()


func light_walkers(pendant: Vector3) -> void:
	_walkers.incident.bind(_street, _cab, _street._express, pendant, _drift)


func _burst() -> float:
	if _vent < 0.:
		return 0.
	return smoothstep(0., .3, _clock - _vent) * (1. - smoothstep(1.3, 3.3, _clock - _vent))


# Tiny foreground splashes and tumbling leaves are drawn after the road.
# Sample the live headlamps and the train here, at the point of contact.
func _road_tint(at: Vector2, cold: Color, warm: Color) -> Color:
	var x := at.x
	var lit := _street.spill(x)
	var red := 0.
	if x > 354. and x < 673.:
		var beams := _cab.lenses()
		var reach := 1. - smoothstep(10., 72., absf(at.y - 835.))
		var near := 1. - smoothstep(21., 129., absf(x - 514.))
		var far := 1. - smoothstep(18., 104., absf(x - 490.))
		lit += (.61 * beams.x * near + .52 * beams.y * far) * reach
	if x > 1280.:
		if _alley:
			lit += .71 * (1. - smoothstep(5., 76., absf(x - 1455.)))
		if _sign:
			red = .72 * (1. - smoothstep(12., 82., absf(x - 1532.)))
	if _pass.has_area():
		var offset := P.project(at, _drift).x - _pass.position.x
		if offset > 0. and offset < LENGTH:
			lit += .33 * smoothstep(0., 42., absf(fposmod(offset + CAR * .5, CAR) - CAR * .5))
		if _train[0].lens_on:
			lit += .84 * (1. - smoothstep(14., 135., absf(offset + 22.)))
		if _train[-1].lens_on:
			red += .84 * (1. - smoothstep(11., 64., absf(offset - LENGTH + 8.)))
	var tint := cold.lerp(warm, minf(lit, 1.))
	return tint.lerp(Color(1., .24, .16), minf(red, 1.))


func _paint_water() -> void:
	var k := _burst()
	# A glint at the crown, then two arcs that flatten and fade.
	for i in 47:
		var elapsed := _clock * 1.96 + i * .618
		var u := fposmod(elapsed, 1.)
		var lane := fposmod(i * 1479.38 + floorf(elapsed) * 291.56, Avenue.EAST - Avenue.WEST)
		var across := 802. + fposmod(i * 541.81 - floorf(elapsed) * 23.44, 92.)
		var rest := V(lane + Avenue.WEST, across)
		# The chassis shelters the asphalt. Avoid drawing a white splash
		# over a tyre or the running board when the suspension compresses.
		if rest.y < Taxi.PARKED.y + 5. and absf(rest.x - (Taxi.PARKED.x + 121.)) < 132.:
			continue
		var at := ground(rest)
		var x := at.x
		var y := at.y
		var radius := 1. + sqrt(u) * (14. + 6. * sin(i * 7.))
		var drop := (1. - smoothstep(.03, .96, u)) * (.58 + .14 * sin(i * 1.7))
		var height := radius * .202
		var color := Color(_road_tint(rest, Color("b7dafa"), Color("fff4ac")), drop)
		if u < .19:
			var side := sin(i * 2.7)
			var lift := .45 + sin(u * 16.4) * (3.5 + side * 1.3)
			var reach := .83 + u * 18.
			_mist.l(color, [x - reach, y - lift, x - .72, y - lift * .34], .86)
			_mist.l(color, [x + reach, y - lift * .65, x + .78, y], .73)
			_mist.glow(at, 5., Color(color, drop * .68), .36)
		# Only the two grazing edges catch light, leaving a dark centre.
		_mist.l(
			Color(color, drop * .51),
			[x - radius, y, x - radius * .65, y - height * .81, x + .3, y - height],
			.74
		)
		_mist.l(
			color,
			[
				x + radius,
				y,
				x + radius * .78,
				y + height * .66,
				x + radius * .26,
				y + height,
				x - radius * .51,
				y + height * .89
			],
			.77
		)
	_mist.glow(_plume.position, 62., Color("9fb6f4", .09 + .32 * k), .21)
	if not reduced:
		_leaves()


# Skating along wet asphalt, then briefly showing the bright underside.
# Measure the hop and roll in distance travelled so both slow in the lull.
func _leaves() -> void:
	var run := Breeze.drift(_clock)
	for i in 9:
		var distance := run * (93. + 13. * (i % 5))
		var x := Avenue.WEST + fposmod(i * 856.78 + distance, Avenue.EAST - Avenue.WEST)
		var y := 833. + fposmod(37.91 * i, 60.)
		var at := ground(V(x, y))
		var phase := distance * .026 + i * 2.64
		var turn := 2.6 * phase + .81 * sin(phase)
		var lift := maxf(.0, sin(phase)) * (6. + 25. * Breeze.pulse(_clock, x))
		var face := _road_tint(V(x, y), Color("a74932"), Color("ffc05c"))
		var glint := face.lerp(Color("fff0b8"), .21 + .19 * cos(turn))
		var contact := 1. - smoothstep(.0, 23., lift)
		_mist.draw_line(at - V(6., 0.), at + V(4., 0.), Color("05051b", .41 * contact), 1.72)
		_mist.draw_line(at + V(-3., 2.), at + V(4., 2.), Color(glint, .5 * contact), .79)
		var fold := cos(turn)
		var tilt := .36 * sin(turn) + .45 * cos(phase)
		_mist.draw_set_transform(at - V(0., 1.5 + lift), tilt, V(1., .16 + .84 * absf(fold)))
		_mist.p(face, [-7, -.61, -3, -1.3, -2, -3.7, 1, -2, 4, -2.4, 4, .3, 2, 2, -2, 2])
		_mist.p(glint, [-7, -.61, -3, -1.3, -2, -3.7, 1, -2, 4, -2.4, 4, .3])
		_mist.l(Color("87372d"), [-7, -.61, 4, .3, 7, 1.4], .59)
		_mist.draw_set_transform(Vector2.ZERO, 0.)


func strike(at: Vector2) -> String:
	# A pedestrian and the cab are drawn in front of the rail supports.
	if at.y >= 550.:
		var part := _cab.strike(at, _clock)
		if part != "":
			return part
		if _walkers:
			var local := _walkers.transform.affine_inverse() * at
			var hit: String = _walkers.strike(local)
			if hit != "":
				return hit
	# A train already inside the block keeps going. Subsequent trains
	# wait beyond the right edge until the circuit is repaired on retry.
	var steel := viaduct.strike(at)
	if steel == "signal" and _pass.has_area():
		_admitted_until = _clock + (_pass.end.x - Avenue.WEST + 195.) / SPEED
	if steel != "":
		return steel
	var index := _car_at(at)
	if index >= 0:
		var car := _train[index]
		return "headlight" if car.puncture(car.transform.affine_inverse() * at) else "train"
	if at.y < 550.:
		return ""
	var rest := unproject(at)
	if Geometry2D.is_point_in_polygon(rest - STEAM, pts(Avenue.IRON)):
		if _vent < 0. or _clock - _vent >= 3.3:
			_vent = _clock
		return "steam"
	if (
		_service
		and _service.PLINTH.has_point(_service.transform.affine_inverse() * at - _service.BOX)
	):
		return "stone"
	return _street.strike(rest)
