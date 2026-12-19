extends "res://src/ink.gd"
## A stray on the warm lid of the left vending machine. It watches the
## street until the first report, then runs along both lids, drops to the
## pavement and sprints along the foot of the wall until it is past the
## widest view. It stays on the plane of the machines and has no hit area.
const SEAT := Vector2(1432., 631.)
const RUN := .1
const DROP := .36
const LAND := .72
const GONE := 1.56
# Gallop to the end of the right lid, step off down to the pavement, then
# run flat out. The machines stand from x 1378 to 1509 on stage.
const EDGE := 60.
const HOP := Vector2(90., 132.)
const SPRINT := 445.
const GLASS := 1509.
const INK := Color("0a0b16")
var startled := INF
var gone := false
var light := Color(.6, .62, .85)
var _t := 0.


func _ready() -> void:
	position = SEAT


func reset() -> void:
	startled = INF
	gone = false
	position = SEAT
	show()
	queue_redraw()


func startle(t: float) -> void:
	if startled == INF:
		startled = t


func present(t: float, lamp: Color) -> void:
	_t = t
	light = lamp
	if gone:
		return
	var age := t - startled
	if age >= GONE:
		gone = true
		hide()
		return
	queue_redraw()


# Where the cat is, from its seat, some time after the report.
static func reach(age: float) -> Vector2:
	if age < RUN:
		return Vector2.ZERO
	if age < DROP:
		var u := (age - RUN) / (DROP - RUN)
		return Vector2(EDGE * u * u * (1.6 - .6 * u), 0.)
	if age < LAND:
		var u := (age - DROP) / (LAND - DROP)
		return Vector2(EDGE + HOP.x * u, -40. * u + (HOP.y + 40.) * u * u)
	return Vector2(EDGE + HOP.x + SPRINT * (age - LAND), HOP.y)


# The cat's feet on stage, for lighting.
func spot(t: float) -> Vector2:
	return SEAT + reach(t - startled)


func _draw() -> void:
	var age := _t - startled
	if age < RUN:
		_seated(clampf(age / RUN, 0., 1.))
		return
	var at := reach(age)
	# The lit glass only reaches the belly while the cat is beside it.
	var glow := clampf(1. - (SEAT.x + at.x - GLASS) / 70., 0., 1.)
	if age < DROP:
		_running(at, age, 0., 0., glow)
	elif age < LAND:
		# Nose down over the edge with the forelegs reaching for the ground,
		# level again for the landing.
		var u := (age - DROP) / (LAND - DROP)
		var tilt := .55 * smoothstep(0., .45, u) * (1. - smoothstep(.7, 1., u))
		_running(at, age, smoothstep(0., .35, u) * (1. - .5 * smoothstep(.7, 1., u)), tilt, glow)
	else:
		var since := age - LAND
		draw_colored_polygon(_oval(at + V(1., 2.2), V(11., 1.6)), Color(0., .02, .05, .45))
		_running(at, age, 0., 0., glow, 1. - smoothstep(0., .12, since))


func _rims(body: PackedVector2Array, glow := 1.) -> void:
	# The paper lantern warms the leading edge, the sky cools the back and
	# the lit cabinet lid catches the belly. All follow the street light.
	var warm := Color(1., .5, .26, .82) * Color(light.r, light.g, light.b)
	var cold := Color(.42, .52, .96, .7) * Color(light.b, light.b, light.b)
	var lid := Color(.38, .9, 1., .6 * glow)
	var shifted := PackedVector2Array()
	for offset in [Vector2(-.85, -.1), Vector2(.35, -.75), Vector2(0., .55)]:
		shifted.clear()
		for v in body:
			shifted.append(v + offset)
		var tint: Color = warm if offset.x < 0. else (cold if offset.y < 0. else lid)
		draw_colored_polygon(shifted, tint)


func _seated(crouch: float) -> void:
	var breath := 1. + .022 * sin(_t * 2.7)
	var squash := Vector2(1. + .06 * crouch, (1. - .14 * crouch) * breath)
	# Contact shadow on the bright lid.
	draw_colored_polygon(_oval(Vector2(1., .4), Vector2(10., 1.5)), Color(0., .02, .05, .42))
	var body := _scaled([
		V(-6.5, 0), V(-7.4, -4), V(-7.7, -8.6), V(-6.5, -12.3), V(-4.5, -14.7),
		V(-1.6, -15.5), V(1.7, -14.3), V(4.7, -11.2), V(7.5, -6.8), V(8.7, -2.6), V(8.3, 0)
	], squash)
	_rims(body)
	# The tail hangs over the front edge of the lid and swings at the tip.
	var sway := .9 * sin(_t * 1.7) + .4 * sin(_t * 4.3 + 1.)
	var tail := PackedVector2Array([V(7.6, -1.4), V(10.1, .5), V(10.9, 4.8), V(10.4, 9.3), V(9.4 + sway, 13.1)])
	draw_polyline(tail, Color(.4, .85, 1., .45), 3.1, true)
	draw_polyline(tail, INK, 2.3, true)
	draw_colored_polygon(body, INK)
	draw_line(V(-5.4, -8.5), V(-5.8, -.3), Color(.16, .17, .29), .8, true)
	# Head, ears and eyeshine from the cabinet glass below.
	var head := V(-5.1, -18.3 + 2.4 * crouch) * Vector2(1., breath)
	var twitch := 0. if fposmod(_t, 4.3) > .16 else .9
	var back := 3. * crouch
	var ears := [
		[V(-3.5, -2.1), V(-3.2 + back, -6.7 + 2.5 * crouch), V(-.8, -3.7)],
		[V(.3, -3.9), V(2.5 + back + twitch, -7. + 2.5 * crouch), V(3.3, -1.8)],
	]
	for ear in ears:
		var shape := PackedVector2Array()
		for v in ear:
			shape.append(head + v)
		draw_colored_polygon(shape, INK)
	draw_circle(head + V(-.9, .5), 4.15, Color(1., .5, .26, .55) * light)
	draw_circle(head, 4.1, INK)
	draw_circle(head + V(-3.4, .9), 1.9, INK)
	if fposmod(_t + 1.3, 5.7) > .13:
		var shine := Color(.62, 1., .78, .95)
		draw_circle(head + V(-1.6, -.4), .62, shine)


func _running(at: Vector2, age: float, stretch: float, tilt: float, glow: float, squash := 0.) -> void:
	# Facing the run. Legs gallop, reach out over the drop and gallop again
	# on the pavement. Drawn about the feet so the body can pitch and land.
	draw_set_transform(at, tilt, Vector2(1. + .12 * squash, 1. - .26 * squash))
	var phase := age * (15. if age < LAND else 19.)
	var stride := 1. + .25 * stretch
	var body := PackedVector2Array()
	for v in [V(-9, -3), V(-8, -7.4), V(-3, -9.6), V(4, -9.3), V(9, -7), V(10.6, -4),
			V(9, -1.6), V(-7, -1.3)]:
		body.append(Vector2(v.x * stride, v.y))
	var legs := [V(7.2, -2.6), V(5.4, -2.4), V(-5.6, -2.4), V(-7.2, -2.6)]
	for i in legs.size():
		var swing := sin(phase + (PI if i % 2 else 0.)) * (1. - stretch)
		var root := Vector2(legs[i].x * stride, legs[i].y)
		var foot: Vector2 = root + Vector2(swing * 3.2 + (3.6 if i < 2 else -3.6) * stretch, 4.4 - stretch)
		draw_line(root, foot, INK, 1.7, true)
	draw_polyline(PackedVector2Array([V(-8.6 * stride, -5.3), V(-14.5 * stride, -7.6),
		V(-19. * stride, -6.1 + sin(phase) * 1.2)]), INK, 2.1, true)
	_rims(body, glow)
	draw_colored_polygon(body, INK)
	var head := V(12.2 * stride, -8.2)
	draw_circle(head, 3.5, INK)
	draw_colored_polygon(PackedVector2Array([head + V(-2.4, -2.2), head + V(-4.6, -4.4), head + V(-1., -3.2)]), INK)
	draw_colored_polygon(PackedVector2Array([head + V(-.4, -2.9), head + V(-2.1, -5.3), head + V(1.4, -3.)]), INK)
	draw_set_transform(Vector2.ZERO)


func _oval(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i in 16:
		shape.append(center + Vector2(cos(i * TAU / 16.), sin(i * TAU / 16.)) * radius)
	return shape


func _scaled(points: Array, squash: Vector2) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for v in points:
		shape.append(v * squash)
	return shape
