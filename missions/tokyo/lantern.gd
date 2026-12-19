extends "res://src/ink.gd"
## The near pole frames the station. The lamp is a world object, including
## its suspension chain and shifting hit region as it falls.
const HOOK := Vector2(156, 202)
const SHELL := Rect2(-31, -34, 62, 74)
var power := 1.
var _at := HOOK + Vector2(0, 54)
var _cut := INF
var _t := 0.
var _angle := 0.
var _quiet := false


func reset() -> void:
	power = 1.
	_cut = INF


func present(t: float, _drift: Vector2, reduced: bool) -> void:
	_t = t
	_quiet = reduced
	var age := maxf(0., t - _cut)
	var gust := 0. if reduced else 2.4 * sin(.93 * t) + 1.1 * sin(1.62 * t)
	_angle = minf(1.63, age * 1.91) - .012 * gust
	_at = Vector2(HOOK.x + gust + 26. * minf(1., age), minf(745., 256. + 820. * age * age))
	if _at.y >= 745.:
		power = 0.
	queue_redraw()


func strike(at: Vector2) -> String:
	if _cut == INF and Rect2(146, 196, 20, 36).has_point(at):
		_cut = _t
		return "rope"
	if SHELL.has_point((at - _at).rotated(-_angle)):
		power = 0.
		return "glass"
	if absf(at.x - (69. - at.y * .086)) < 20. or Rect2(0, 168, 176, 29).has_point(at):
		return "metal"
	return ""


func _draw() -> void:
	var dark := "07081d"
	for i in 4:
		var curve := PackedVector2Array()
		for j in 41:
			var u := j * .025
			curve.append(V(-375. + u * 1600., -190. + (220. + i * 14.) * sin(4. * u) - 70. * u))
		draw_polyline(curve, Color(dark), 4.3 - .82 * i, true)
	# Wet ceramic isolators, galvanized straps and a porcelain light fitting.
	draw_set_transform(V(71, 0), .087)
	box(dark, -18, -490, 36, 1274)
	g("171935", "0b0e26", [-14, -409, 13, -409, 13, 759, -14, 759], 0)
	box("31325a", 14, -400, 2, 1140)
	box("565286", 17, 234, 1.2, 450)
	for i in 8:
		var y := 86. + i * 91.
		box(dark, -23, y, 46, 12)
		box("393657", -22, y, 43, 2)
		box("95534c", 13, y, 7, 1)
		dot("625475", 9, y + 6, 2.)
	draw_set_transform(Vector2.ZERO, 0.)
	p(dark, [-9, 190, 178, 170, 180, 198, -12, 214])
	l("403151", [-10, 190, 177, 170, 178, 178], 3.)
	p("261936", [83, 201, 176, 190, 176, 196, 84, 207])
	p(dark, [65, 268, 66, 246, 117, 198, 136, 195])
	l("59303a", [64, 268, 135, 197, 174, 196], 2.3)
	for x in [35., 95., 139.]:
		var y: float = 181. - x * .09
		box(dark, x - 4, y - 31, 8, 43)
		for k in 3:
			var v: float = y - k * 7. - 9.
			p(dark, [x - 11, v, x - 7, v - 6, x + 5, v - 6, x + 10, v])
			l("474066", [x + 3, v - 6, x + 7, v - 4, x + 9, v], 1.)
		dot("8d4d44", x, y + 8, 2.6)
	for i in 2:
		draw_arc(V(108, 193), 19. + i * 6., 0., PI, 19, Color(dark), 2.)
	if _cut == INF:
		l("281a2f", [HOOK.x, 195, _at.x, _at.y - 31], 3.8)
		for i in 4:
			draw_arc(V(156, 201 + 5 * i), 3., 0., TAU, 8, Color("25112e"), 1.3, true)
	draw_set_transform(_at, _angle)
	var lit := power > 0.
	if lit:
		glow(Vector2.ZERO, 140, "ff662d70")
		glow(Vector2.ZERO, 83, "ff9829b5")
		glass_glint(Vector2.ZERO, 63, Color("ff86276e"))
	p(dark, [-28, -19, 0, -39, 28, -19, 20, 25, 0, 41, -20, 25])
	g("47253a", "1b1333", [-32, -18, -12, -32, 10, -32, 33, -18])
	p("12122b", [-32, -18, 2, -31, 13, -19])
	l("99504b", [-33, -18, 0, -20, 32, -18], 2.3)
	dot("291329", 0, -36, 5.2)
	for x in [-1., 1.]:
		g(
			"ffaf45" if lit else "46304a",
			"df4c2a" if lit else "211c38",
			[24 * x, -15, 12 * x, -16, 9 * x, 22, 17 * x, 20]
		)
	g(
		"ffec78" if lit else "413049",
		"ff8e2f" if lit else "192142",
		[-10, -16, 10, -16, 7, 23, -7, 23]
	)
	if lit:
		glow(Vector2.ZERO, 38, "fff792a8")
		glow(Vector2.ZERO, 19, "fffadbd3", 1.6)
		l("ffc64f", [-24, -15, 0, -16, 24, -15], 1.5)
	l("904138", [-20, 23, 0, 26, 20, 23], 2.)
	dot("27112c", 0, 39, 4.)
	l("743b3f", [0, 39, 2, 52], 2.2)
