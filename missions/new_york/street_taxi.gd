extends "res://src/batch/plane.gd"
## A Checker-era silhouette assembled in side elevation. All damage
## lives on this particular cab. The axle contact line is local y = 0.
const SHELL := [0, -17, 3, -43, 11, -47, 46, -50, 73, -78, 88, -82, 156, -82, 170, -78, 193, -53, 231, -50, 237, -45, 236, -14, 221, -10, 15, -9]
const WHEELS := [47., 193.]
const HEAD := Vector2(6, -36)
const TEXT = preload("res://art/Text.ttf")
var left := true
var speed := 135.
var span := 2350.
var offset := 0.
var lamp := true
var topper := true
var dark := false
var stop := -1.
var hole := Vector2.INF
var _rims: Array[Node2D] = []
var parallax := 1.
var _wound := -1


func _ready() -> void:
	for x in WHEELS:
		var rim := Node2D.new()
		rim.position = V(x, -17)
		rim.draw.connect(_hub.bind(rim))
		add_child(rim)
		_rims.append(rim)


func reset() -> void:
	lamp = true
	topper = true
	stop = -1.
	_wound = -1
	hole = Vector2.INF
	queue_redraw()


func tick(t: float, drift: Vector2, ground: float) -> void:
	var elapsed := maxf(0., t - stop) if stop >= 0. else .0
	var brake := clampf(elapsed / .65, 0., 1.)
	var distance := (t - elapsed + .65 * brake * (1. - .5 * brake)) * speed
	var route := fposmod(distance + offset, span) - 410.
	var x := 1600. - route if left else route
	var y := ground + .38 * sin(distance * .085) + drift.y * 2.
	position = V(x + drift.x * parallax, y)
	for i in _rims.size():
		_rims[i].rotation = -distance / (17. * scale.y)


func strike(at: Vector2, t: float) -> String:
	var q := transform.affine_inverse() * at
	for i in WHEELS.size():
		if q.distance_squared_to(V(WHEELS[i], -17)) < 355.:
			if _wound < 0:
				if stop < 0. or stop > t:
					stop = t
				_wound = i
				queue_redraw()
			return "wheel"
	if not dark and topper and Rect2(100, -97, 42, 17).has_point(q):
		topper = false
		queue_redraw()
		return "glass"
	if lamp and q.distance_squared_to(HEAD) < 180.:
		lamp = false
		queue_redraw()
		return "headlight"
	if Geometry2D.is_point_in_polygon(q, pts(SHELL)):
		if q.y < -51.:
			hole = q
			queue_redraw()
			return "glass"
		return "metal"
	return ""


func _hub(rim: Node2D) -> void:
	for i in 5:
		var v := Vector2.from_angle(TAU * i / 5.)
		var n := v.orthogonal()
		rim.draw_colored_polygon(PackedVector2Array([v * 8.2 - n * 1.4, v * 4., v * 8.2 + n * 1.4]), Color("312942"))


func _paint_plane() -> void:
	# Tyres sit below the fenders. Puddles retain just the low chrome,
	# checker band, brake light and a smear of the coach paint.
	p("08091be8", [-13, -1, 20, -8, 211, -10, 251, -2, 195, 3, 47, 4])
	g("ff8e1d85" if not dark else "48b0f252", "ea541300", [2, 3, 224, 1, 237, 32, -19, 35])
	for x in WHEELS:
		p("050619ad", [x - 17, 0, x + 18, 0, x + 25, 13, x - 6, 23])
		dot("100d1f", x - 4, -17, 17.)
		p("262040", [x - 19, -19, x - 10, -32, x + 4, -34, x + 17, -26, x + 17, -8, x - 7, -16])
		dot("0a091a", x, -17, 17.)
		dot("4e5270", x, -17, 11.7)
		dot("19152e", x, -17, 10.6)
		dot("928da0", x, -17, 9.2)
		p("393248", [x - 9, -16, x + 8, -20, x + 7, -11, x + 2, -8, x - 5, -10])
		dot("e3d4c3", x, -17, 4.)
		dot("48354e", x, -16, 2.)
		l("fff3c9", [x - 6, -24, x, -26], 1.5)
		l("fa9864", [x, -8, x + 6, -10], 1.4)
	# Faceted window glass and a solid driver, then lit lacquer.
	var warm := "ffbf27" if not dark else "5997b5"
	var low := "bd5122" if not dark else "282342"
	var sky := "ffe65e" if not dark else "a7ebfa"
	p("110f24", SHELL.slice(0, 24) + [213, -11, 209, -26, 202, -34, 193, -37, 184, -34, 175, -27, 171, -13, 69, -13, 65, -28, 55, -36, 42, -37, 29, -31, 26, -13, 5, -13])
	g(sky, warm, [37, -47, 73, -78, 88, -82, 156, -82, 170, -78, 195, -50, 185, -43, 70, -44])
	g("4f7aaa", "1c1b39", [53, -50, 80, -76, 118, -76, 118, -49], 0)
	g("372455", "974440", [123, -76, 158, -76, 168, -72, 186, -50, 124, -49], 0)
	p("a3f7ffb2", [54, -50, 80, -76, 86, -76, 65, -50])
	p("402843", [72, -48, 98, -76, 113, -76, 85, -47])
	p("100f20", [68, -48, 71, -55, 84, -48, 87, -55, 93, -58, 89, -59, 87, -68, 94, -72, 101, -70, 102, -62, 99, -57, 115, -51, 117, -48])
	p("e98943", [87, -67, 94, -72, 100, -70, 94, -70])
	p("16132c", [128, -49, 144, -61, 144, -69, 151, -73, 157, -70, 161, -64, 156, -62, 155, -58, 172, -50])
	p("b1cdff35", [130, -76, 160, -76, 139, -50, 123, -50])
	l("0d112b", [121, -75, 122, -47], 2.3)
	l("fff1a2", [58, -65, 76, -79, 116, -81], 1.)
	l("d9e3ef", [168, -75, 184, -53], 1.5)
	g(
		warm,
		low,
		[
			2,
			-23,
			3,
			-43,
			12,
			-47,
			54,
			-51,
			197,
			-51,
			231,
			-50,
			236,
			-45,
			235,
			-19,
			215,
			-15,
			213,
			-24,
			207,
			-32,
			197,
			-37,
			186,
			-37,
			181,
			-33,
			172,
			-26,
			170,
			-16,
			69,
			-15,
			66,
			-26,
			58,
			-35,
			50,
			-37,
			37,
			-35,
			27,
			-27,
			24,
			-15,
			4,
			-15
		]
	)
	p(warm, [8, -46, 65, -49, 216, -47, 228, -43, 188, -41, 89, -44, 18, -40])
	g("fff3b5", sky, [8, -46, 55, -51, 99, -51, 49, -47, 13, -44], 0)
	l("fff9cf", [43, -49, 145, -50], 1.2)
	p("de4a182a", [64, -43, 164, -46, 133, -19, 72, -18])
	if not dark:
		for x in 17:
			box("121225", 74 + x * 5., -44 + 2.6 * (x % 2), 5., 2.8)
	l("392139", [69, -16, 67, -45], 1.)
	l("392139", [119, -47, 119, -16], 1.1)
	l("392139", [163, -46, 170, -32], 1.)
	for x in [107., 150.]:
		box("432633", x, -37, 8.6, 2.)
		l("ffffcb", [x, -38, x + 7, -38], 1.)
	dot("3c2230" if not dark else "211731", 93, -28, 7.3)
	l(sky, [89, -30, 97, -30], 1.3)
	l(sky, [93, -30, 93, -25], 1.4)
	p("160f29", [56, -50, 55, -54, 61, -56, 68, -54, 66, -50])
	l("ffde77", [72, -17, 169, -17], 1.2)
	l("d0dbeb", [71, -15, 169, -15], 1.3)
	p("f2d4ad", [0, -24, 21, -20, 21, -17, 1, -18])
	p("909cb9", [215, -22, 239, -25, 239, -20, 216, -18])
	p("7e3329", [218, -40, 236, -44, 237, -31, 224, -31])
	box("ff4943", 230, -41, 7, 9)
	box("ffdc7e", 234, -41, 3, 7)
	box("f5a465", 225, -27, 10, 3)
	glow(V(235, -36), 37., "ff1f22dc")
	l("ea3329", [229, 3, 252, 4], 1.6)
	l("e17c69", [220, 7, 239, 7], 1.)
	if topper and not dark:
		p("22132b", [97, -82, 101, -93, 137, -93, 141, -82])
		g("ffffc5", "ffc652", [101, -83, 104, -91, 134, -91, 137, -83])
		_flush()
		draw_set_transform(V(119, -84.), 0., V(.22 if left else -.22, .22))
		draw_string(TEXT, V(-63, 0), "TAXI", HORIZONTAL_ALIGNMENT_CENTER, 126., 38, Color("241632"))
		place(Vector2.ZERO)
		glow(V(118, -88), 32., "ff902956", .6)
	if lamp:
		g("ffc85a00", "ffcf6dab", [10, -41, -190, -22, -189, 10, 10, -31], 0)
		glow(V(-54, -24), 142., "ffb6486e", .22)
		glow(V(-77, 5), 113., "ffad488c", .096)
		for i in 4:
			var dx := -24. - i * 21.
			p("ffcd8075", [dx - 85, 3 + i * 3, dx, 3 + i * 3, dx + 27, 5 + i * 3, dx - 61, 4 + i * 3])
		dot("ffcd65", 6, -36, 6)
		glow(HEAD, 58., "ff9d39f1")
		_flush()
		glass_glint(HEAD, 90., "ffcc7977")
		dot("ffffdf", 6, -36, 4.4)
	else:
		dot("21152d", 6, -36, 5.)
	if hole.is_finite():
		star("e9e5e7", hole.x, hole.y, 6.)
		dot("130f23", hole.x, hole.y, 3.7)
	if _wound >= 0:
		star("afa6a6", WHEELS[_wound] - 8., -13., 3.)
		p("18152a", [WHEELS[_wound] - 18, -7, WHEELS[_wound] + 18, -7, WHEELS[_wound] + 25, 1, WHEELS[_wound] - 26, 1])
