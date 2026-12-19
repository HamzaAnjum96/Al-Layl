extends "res://src/ink.gd"
## The near pole frames the station. The lamp is a world object, including
## its suspension chain and shifting hit region as it falls.
signal landed(at: Vector2)
const Breeze = preload("res://src/air/breeze.gd")
const FALL_TIME := .79
const CONTACT := Vector2(184., 803.)
const HOOK := Vector2(156, 202)
const SHELL := Rect2(-31, -34, 62, 74)
var power := 1.
var disconnected := false
var _cut_at := Vector2.ZERO
var _trip := INF
var _broken := Vector2.INF
var _landed := false
var _at := HOOK + Vector2(0, 54)
var _cut := INF
var _t := 0.
var _angle := 0.
var _quiet := false


func reset() -> void:
	power = 1.
	disconnected = false
	_cut_at = Vector2.ZERO
	_trip = INF
	_broken = Vector2.INF
	_landed = false
	_cut = INF


func present(t: float, _drift: Vector2, reduced: bool) -> void:
	_t = t
	_quiet = reduced
	var age := maxf(0., t - _cut)
	var gust := 0. if reduced else 1.5 * sin(1.62 * t) - 6. * Breeze.pulse(t - .33, HOOK.x)
	if age < FALL_TIME:
		var u := age / FALL_TIME
		_angle = 1.48 * u - .012 * gust * (1. - u)
		_at.x = lerpf(HOOK.x + gust, CONTACT.x, u)
		_at.y = lerpf(256., CONTACT.y - 31., u * u)
	else:
		# The rolled lip catches first. One short bounce and the frame
		# settles on its broad side, with a single ripple at the impact.
		var bounce := age - FALL_TIME
		var slide := 1. - pow(1. - minf(1., bounce / .55), 2.)
		var lift := maxf(0., bounce * (.38 - bounce)) * 617.
		_at = CONTACT + V(11. * slide, -31. + 4. * slide - lift)
		_angle = 1.48 - .23 * slide + lift * .013
		if not _landed:
			_landed = true
			_broken = V(6, 3)
			power = 0.
			landed.emit(CONTACT)
	queue_redraw()


func strike(at: Vector2) -> String:
	if not disconnected and at.x > 133. and at.x < 697.:
		var point := _span(clampf((at.x - 139.) / 563., 0., 1.))
		if at.distance_to(point) < 5.8:
			_trip = _t
			disconnected = true
			power = 0.
			_cut_at = point
			return "cabinet"
	if _cut == INF and Rect2(146, 196, 20, 36).has_point(at):
		_cut = _t
		return "rope"
	if SHELL.has_point((at - _at).rotated(-_angle)):
		if _broken.is_finite():
			return "metal"
		_broken = (at - _at).rotated(-_angle)
		power = 0.
		return "glass"
	if absf(at.x - (69. - at.y * .086)) < 20. or Rect2(0, 168, 176, 29).has_point(at):
		return "metal"
	return ""


func _span(u: float) -> Vector2:
	return V(139. + u * 563., 144. - u * 47. - 251. * u * u)


func _wire() -> void:
	var wire := PackedVector2Array()
	var v := (_cut_at.x - 139.) / 563.
	var age := maxf(0., _t - _trip)
	var drop := minf(1., age * age * 2.6)
	var sway := sin(age * 8.) * exp(-age * 2.) * drop
	for side in 2 if disconnected else 1:
		wire.clear()
		for n in 37:
			var u := n / 36.
			var f := u
			if disconnected:
				f = u * v if side == 0 else 1. - u * (1. - v)
			var p := _span(f)
			if disconnected:
				var delta := p - _span(float(side))
				var turn := (1.47 if side == 0 else -.69) * (drop + .4 * sway)
				p += delta.rotated(turn) - delta
				p.x += .063 * delta.length() * sin(u * PI) * drop
			wire.append(p)
		draw_polyline(wire, Color("08091a"), 3.3, true)
		draw_polyline(wire, Color("555789a9"), .55, true)
	if not disconnected:
		return
	if age <= .63:
		if not _quiet:
			glow(_cut_at, 64., Color(.5, .77, 1., .84 * (1. - smoothstep(.02, .21, age))))
		for k in 23:
			var dt := age - .005 * k
			var d := V(140., 0.).rotated(k * 2.4) * (.64 + (k % 9) * .15)
			var p := _cut_at + dt * (d + Vector2.DOWN * 474. * dt)
			if dt >= 0. and dt < .23 + .016 * k:
				draw_line(p, p + (d + Vector2.DOWN * 948. * dt) * .032, Color("ffd78a"), 1.2, true)


func _draw() -> void:
	var dark := "07081d"
	_wire()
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
	if power > 0.:
		g("f3994e00", "ed7b4a71", [13, 189, 17, 189, 17, 265, 13, 265])
		g("ff90497a", "e5654600", [13, 265, 17, 265, 17, 382, 13, 382])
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
	for k in 3:
		draw_arc(V(92. + k * 3., 204.), 26. - k * 2., .31, 2.62, 22, Color("070818"), 1.56, true)
	draw_set_transform(_at, _angle)
	var lit := power > 0.
	if lit:
		glow(Vector2.ZERO, 163, "ff633766", 1.08)
		g("ff9f2c34", "ff8d3400", [-13, 7, 13, 7, 71, 126, -61, 126])
		glow(Vector2.ZERO, 83, "ff9829b5")
		glass_glint(Vector2.ZERO, 63, Color("ff86276e"))
	p(dark, [-28, -19, 0, -39, 28, -19, 20, 25, 0, 41, -20, 25])
	g("47253a", "1b1333", [-32, -18, -12, -32, 10, -32, 33, -18])
	p("12122b", [-32, -18, 2, -31, 13, -19])
	l("99504b", [-33, -18, 0, -20, 32, -18], 2.3)
	g("170f20", "764133", [-25, -24, -17, -32, 0, -35, 18, -32, 26, -24])
	p("110c1f", [-19, -29, -13, -35, 4, -35, 17, -29])
	l("c58754", [-20, -29, -10, -32, 12, -32, 22, -28], .89)
	l("f5ad59", [-31, -18, -13, -20, 22, -19, 32, -17], .89)
	dot("291329", 0, -36, 5.2)
	draw_arc(V(0, -36), 4.5, 3.3, 5.5, 11, Color("e89f5c"), 1.3, true)
	for k in 5:
		box("160b21", -14 + k * 6.5, -27, 3.2, 2.5)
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
	for side in [-1., 1.]:
		l("311329", [side * 11, -16, side * 8, 22], 1.56)
		l("1b1225", [side * 25, -15, side * 18, 22], 1.62)
		l("a8582c", [side * 27, -15, side * 20, 22], .76)
		l("502036", [side * 18, 24, side * 7, 32, 0, 33], 1.21)
		if lit:
			l("fffaa9", [side * 23, -13, side * 17, 18], .74)
			l("fff3b7", [side * 8, -13, side * 6, 6], .67)
			for i in 5:
				var phase := fposmod(.56 * _t + i * .247 + side * .4, 1.)
				var x: float = side * (14. + i * 1.43 - phase * 4.)
				var y := -11. + phase * 30.
				l("fff9c8b4", [x, y, x + .43, y - 2.2 * phase], .68)
	if _broken.is_finite():
		p("0d1021", [-8, -15, 3, -14, -1, -6, 7, -2, 2, 13, -6, 20, -4, 5, -9, -4])
		l("919acc", [-9, -5, -4, 4, -2, 12, 1, 8], .73)
		l("b8826d", [-7, -14, 0, -11, 4, -14], .71)
	l("904138", [-20, 23, 0, 26, 20, 23], 2.)
	dot("27112c", 0, 39, 4.)
	l("743b3f", [0, 39, 2, 52], 2.2)
