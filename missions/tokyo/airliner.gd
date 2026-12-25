extends "res://src/batch/plane.gd"
## Airliners far out over the bay, under the cloud deck. An arrival sinks
## toward the airport from behind the stair house with the gear down and
## the landing lights on, crossing the moon on the way; later a departure
## climbs out of the skyline, higher and smaller, and passes behind the
## tower. Both keep to the stage clock, so a pause, a seek or a replay
## shows the same sky. The lights follow the usual pattern: red on the
## left wingtip, green on the right, white at the tail, a red beacon
## beating on the fuselage and a white double strobe at the tips. With
## reduced flashes the beacon and strobes breathe slowly instead.
const Sight := preload("res://missions/tokyo/sight.gd")
const PERIOD := 120.
# Each service: start, end, scale, ground speed in stage pixels a second,
# first appearance on the stage clock, and whether it is landing.
const SERVICES := [
	[Vector2(700., 150.), Vector2(-330., 178.), 1., 13., 4., true],
	[Vector2(150., 240.), Vector2(760., 106.), .6, 12., 42., false],
]
const BEACON := 1.05
const STROBE := 1.4
const HULL := Color(.055, .066, .15, .86)
const BELLY := Color(1., .6, .4, .3)
const CROWN := Color(.56, .66, 1., .22)
const CABIN := Color(1., .85, .62, .62)
const PORT := Color(1., .2, .16)
const STARBOARD := Color(.25, 1., .5)
const WHITE := Color(1., .97, .92)
const LANDING := Color(1., .95, .84)
# The airframe in its own space: nose at the origin, flying toward +x,
# belly toward +y, one unit a stage pixel at full scale.
const FUSELAGE := [
	0., .08, -.25, -.38, -.8, -.66, -1.6, -.78, -10.8, -.78, -13.4, -.66,
	-14.9, -.42, -15.1, -.25, -14.6, -.08, -10.6, .7, -1.8, .74, -.7, .62, -.18, .4,
]
const FIN := [-11.3, -.74, -13.5, -3.95, -14.55, -3.95, -14.75, -.55]
const TAILPLANE := [-12.6, -.2, -14.9, -.75, -15.2, -.6, -13.9, .05]
# Seen from below, the near wing climbs across the fuselage toward its
# tip and the far wing hangs below the belly.
const NEAR_WING := [-5., .55, -8.5, -.5, -9.15, -.45, -8.2, .62]
const FAR_WING := [-5., .62, -8.5, 1.55, -9.1, 1.55, -8.2, .7]
const NEAR_TIP := Vector2(-8.8, -.5)
const FAR_TIP := Vector2(-8.8, 1.55)
const TAIL := Vector2(-15.15, -.3)
const BEACONS := [Vector2(-6.6, -.86), Vector2(-6.3, .8)]
const LANDING_LIGHTS := [Vector2(-4.9, .55), Vector2(-1.7, 1.2)]
var _t := -1.
var _reduced := false
## The part of the sky the last redraw put airliners in: empty for none.
var _drawn := Rect2()
## Whether the sky has moved on since the last redraw.
var _stale := false


func present(t: float, reduced: bool) -> void:
	if t != _t or reduced != _reduced:
		# An empty sky stays empty without a redraw.
		_stale = _stale or not flights(_t).is_empty() or not flights(t).is_empty()
		_t = t
		_reduced = reduced
	# Nor does a sky redraw while neither its airliners nor the last drawing
	# of them is in sight: the first look their way catches them up.
	if _stale:
		var view := Sight.shown(self)
		if in_sight(_t, view) or (_drawn.has_area() and view.intersects(_drawn)):
			queue_redraw()


## Where in the sky the airliners at a time reach, with their lights and
## landing beams: empty for an empty sky.
static func extent(t: float) -> Rect2:
	var reach := Rect2()
	for leg in flights(t):
		var one := Rect2(leg.nose, Vector2.ZERO).grow(18. * float(leg.scale) + 6.)
		if leg.arriving:
			var ahead: Vector2 = leg.heading * 96.
			one = one.expand(leg.nose + ahead - Vector2(15., 15.)).expand(leg.nose + ahead + Vector2(15., 15.))
		reach = one if not reach.has_area() else reach.merge(one)
	return reach


## Whether any airliner at a time reaches into a part of the sky.
static func in_sight(t: float, view: Rect2) -> bool:
	var reach := extent(t)
	return reach.has_area() and view.intersects(reach)


# Every airliner in the sky at a time: its service, trip, nose, heading,
# scale and whether it is landing.
static func flights(t: float) -> Array[Dictionary]:
	var sky: Array[Dictionary] = []
	for service in SERVICES.size():
		var plan: Array = SERVICES[service]
		var first: float = plan[4]
		if t < first:
			continue
		var trip := floori((t - first) / PERIOD)
		var start: Vector2 = plan[0]
		var end: Vector2 = plan[1]
		var run := (t - first - trip * PERIOD) * float(plan[3])
		var length := start.distance_to(end)
		if run > length:
			continue
		var heading := (end - start) / length
		sky.append({
			"service": service, "trip": trip, "nose": start + heading * run,
			"heading": heading, "scale": float(plan[2]), "arriving": bool(plan[5]),
		})
	return sky


# The airframe's pose on the stage: mirrored when it flies left so its
# belly stays down, with the nose held a little above the flight path.
static func pose(leg: Dictionary) -> Transform2D:
	var heading: Vector2 = leg.heading
	var size: float = leg.scale
	var down := Vector2(-heading.y, heading.x) if heading.x >= 0. else Vector2(heading.y, -heading.x)
	var attitude := deg_to_rad(2.5 if leg.arriving else 8.)
	return Transform2D(heading * size, down * size, leg.nose) * Transform2D(-attitude, Vector2.ZERO)


func _paint_plane() -> void:
	_drawn = extent(_t)
	_stale = false
	for leg in flights(_t):
		_airframe(leg)


func _airframe(leg: Dictionary) -> void:
	var frame := pose(leg)
	var size: float = leg.scale
	var zoom := get_global_transform_with_canvas().get_scale().x * size
	var edge := .9 / zoom
	if leg.arriving:
		_beam(frame)
	place_matrix(frame)
	_soft(pts(FAR_WING), HULL, edge)
	_soft(pts(FUSELAGE), HULL, edge)
	_soft(pts(FIN), HULL, edge)
	_soft(pts(TAILPLANE), HULL, edge)
	for engine in [Vector3(-5.5, 1.1, .3), Vector3(-5.2, .8, .36)]:
		_soft(_oval(Vector2(engine.x, engine.y), Vector2(.82, engine.z)), HULL, edge)
	if leg.arriving:
		# Gear down for the approach.
		for strut in [[Vector2(-1.75, .7), Vector2(-1.75, 1.3)], [Vector2(-7.1, .7), Vector2(-7.1, 1.45)]]:
			_soft(_bar(strut[0], strut[1], .16), HULL, edge)
	# City light on the belly, the cloud deck on the crown.
	_soft(_bar(Vector2(-1.5, .7), Vector2(-10.4, .66), .2), BELLY, edge)
	_soft(_bar(Vector2(-1.7, -.76), Vector2(-12.8, -.7), .16), CROWN, edge)
	if zoom > 1.8:
		_cabin(zoom, edge)
	_soft(pts(NEAR_WING), HULL, edge)
	place_matrix(Transform2D.IDENTITY)
	_lights(frame, leg)


# A row of lit cabin windows broken at the doors and the overwing exits.
# Too fine to resolve on the wide view, they merge into one warm line.
func _cabin(zoom: float, edge: float) -> void:
	var light := Color(CABIN, CABIN.a * smoothstep(1.8, 3., zoom))
	if zoom < 3.6:
		for run in [Vector2(-2.4, -6.1), Vector2(-7.2, -10.3)]:
			_soft(_bar(Vector2(run.x, -.3), Vector2(run.y, -.3), .14), Color(light, light.a * .7), edge)
		return
	var x := -2.4
	while x > -10.3:
		if x > -6.1 or x < -7.2:
			_soft(_bar(Vector2(x, -.3), Vector2(x - .2, -.3), .2), light, edge * .6)
		x -= .41


func _lights(frame: Transform2D, leg: Dictionary) -> void:
	var size: float = leg.scale
	var reach := lerpf(.8, 1., size)
	var flying_left: bool = leg.heading.x < 0.
	# The left wing faces the street on a westbound flight.
	var near := PORT if flying_left else STARBOARD
	var far := STARBOARD if flying_left else PORT
	_lamp(frame * FAR_TIP, far, .62, 2.6 * reach)
	_lamp(frame * NEAR_TIP, near, .9, 3.1 * reach)
	_lamp(frame * TAIL, WHITE, .55, 2.4 * reach)
	for i in 2:
		var beat := _beat(_t + i * BEACON * .5, BEACON, .06)
		if beat > .01:
			_lamp(frame * BEACONS[i], PORT, beat, 5.2 * reach)
	var strobe := _beat(_t, STROBE, .035)
	if not _reduced:
		strobe += _beat(_t - .13, STROBE, .035)
	if strobe > .01:
		for tip in [NEAR_TIP, FAR_TIP, TAIL]:
			_lamp(frame * (tip + Vector2(-.15, 0.)), WHITE, minf(1., strobe), 7.5 * reach)
		if not _reduced:
			glow(frame * Vector2(-8., .5), 26. * reach, Color(.75, .82, 1., .12 * minf(1., strobe)))
	# Both keep their landing lights on low over the city; the climbing
	# aircraft's point up and away, so they show less.
	for at in LANDING_LIGHTS:
		_lamp(frame * at, LANDING, .95 if leg.arriving else .55, 5.5 * reach)


# A light seen through miles of rain: a hot core inside a wide halo.
func _lamp(at: Vector2, tint: Color, power: float, halo: float) -> void:
	glow(at, halo, Color(tint, .42 * power))
	glow(at, halo * .3, Color(tint.lerp(Color.WHITE, .55), .95 * power))


# One flash per period, or a slow swell with reduced flashes.
func _beat(t: float, period: float, width: float) -> float:
	var phase := fposmod(t, period)
	if _reduced:
		return .35 * (.5 - .5 * cos(TAU * t / (period * 2.)))
	var d := minf(phase, period - phase) / width
	return exp(-d * d)


# The landing lights reach ahead through the rain, brightest at the wing.
func _beam(frame: Transform2D) -> void:
	var from: Vector2 = frame * LANDING_LIGHTS[0]
	var ahead := (frame.x.normalized()).rotated(deg_to_rad(3.) * signf(frame.x.x))
	var side := Vector2(-ahead.y, ahead.x)
	var mid := from + ahead * 38.
	var end := from + ahead * 92.
	var glare := Color(LANDING, .16)
	var faint := Color(LANDING, .055)
	var clear := Color(LANDING, 0.)
	var base := _xy.size()
	_xy.append_array(
		PackedVector2Array([from, mid + side * 5.5, mid, mid - side * 5.5, end + side * 13., end, end - side * 13.])
	)
	_tints.append_array(PackedColorArray([glare, clear, faint, clear, clear, clear, clear]))
	for tri in [[0, 1, 2], [0, 2, 3], [1, 4, 2], [2, 4, 5], [2, 5, 6], [2, 6, 3]]:
		for index in tri:
			_tri.append(base + index)


# A shape filled solid and ringed with a clear border about a screen
# pixel wide, so its outline stays smooth as it creeps across the sky.
func _soft(shape: PackedVector2Array, tint: Color, edge: float) -> void:
	var fill := Geometry2D.triangulate_polygon(shape)
	if fill.is_empty():
		return
	var count := shape.size()
	var turn := 0.
	for i in count:
		turn += shape[i].cross(shape[(i + 1) % count])
	var out := 1. if turn > 0. else -1.
	var base := _xy.size()
	var clear := Color(tint, 0.)
	_xy.append_array(shape)
	for i in count:
		_tints.append(tint)
	for i in count:
		var before := shape[i] - shape[(i + count - 1) % count]
		var after := shape[(i + 1) % count] - shape[i]
		var a := Vector2(before.y, -before.x).normalized() * out
		var b := Vector2(after.y, -after.x).normalized() * out
		var n := (a + b).normalized()
		_xy.append(shape[i] + n * edge / maxf(.35, n.dot(b)))
		_tints.append(clear)
	for index in fill:
		_tri.append(base + index)
	for i in count:
		var j := (i + 1) % count
		_tri.append_array(
			PackedInt32Array([base + i, base + count + i, base + count + j, base + i, base + count + j, base + j])
		)


func _bar(a: Vector2, b: Vector2, width: float) -> PackedVector2Array:
	var n := (b - a).normalized().orthogonal() * width * .5
	return PackedVector2Array([a + n, b + n, b - n, a - n])


func _oval(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i in 10:
		var angle := TAU * i / 10.
		shape.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return shape
