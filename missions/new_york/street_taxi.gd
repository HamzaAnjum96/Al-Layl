extends "res://src/batch/plane.gd"
## Depression-era yellow cab. The contour and damage are in the same
## axle-relative coordinates, including when the whole chassis is mirrored.
const SHELL := [1, -17, 2, -29, 11, -37, 15, -54, 76, -60, 90, -91, 100, -96, 178, -96, 193, -90, 210, -52, 224, -50, 233, -37, 236, -15, 199, -11, 48, -11]
const WHEELS := [45., 191.]
const HEAD := Vector2(11, -40)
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
var _window := Node2D.new()


func _ready() -> void:
	_window.draw.connect(_glass)
	add_child(_window)
	for x in WHEELS:
		var rim := Node2D.new()
		rim.position = V(x, -20)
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
	var route := fposmod(distance + offset, span) - 230.
	var x := 1600. - route if left else route
	var y := ground + .38 * sin(distance * .085) + drift.y * 2.
	position = V(x + drift.x * parallax, y)
	for i in _rims.size():
		_rims[i].rotation = -distance / (20. * scale.y)


func reflect(power: float) -> void:
	_window.modulate.a = power if not hole.is_finite() else power * .34


func _glass() -> void:
	# Cached gold edges flare only while a cab is crossing a real pool
	# of light. The cool reflections below them come from the sky.
	_window.draw_colored_polygon(pts([85, -63, 96, -88, 111, -88, 94, -63]), Color("ffdf8870"))
	_window.draw_colored_polygon(pts([138, -63, 157, -88, 177, -88, 157, -63]), Color("ffc26644"))
	_window.draw_colored_polygon(pts([165, -63, 183, -86, 187, -83, 172, -63]), Color("ffe09d58"))
	_window.draw_line(V(78, -57), V(201, -59), Color("ffdf8ade"), 2., true)
	_window.draw_line(V(94, -96), V(163, -96), Color("fff2b3e6"), 2., true)


func strike(at: Vector2, t: float) -> String:
	var q := transform.affine_inverse() * at
	for i in WHEELS.size():
		if q.distance_squared_to(V(WHEELS[i], -20)) < 420.:
			if _wound < 0:
				if stop < 0. or stop > t:
					stop = t
				_wound = i
				queue_redraw()
			return "wheel"
	if not dark and topper and Rect2(107, -111, 49, 18).has_point(q):
		topper = false
		queue_redraw()
		return "glass"
	if lamp and q.distance_squared_to(HEAD) < 180.:
		lamp = false
		queue_redraw()
		return "headlight"
	if Geometry2D.is_point_in_polygon(q, pts(SHELL)):
		if q.y < -62.:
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
	# The hood and passenger saloon sit behind swept black mudguards.
	var warm := "ffb21a" if not dark else "495878"
	var low := "95431a" if not dark else "131321"
	var sky := "ffce66" if not dark else "99bfdf"
	g(warm, low, SHELL)
	p("110f1e", [75, -58, 90, -91, 100, -96, 178, -96, 193, -90, 210, -53])
	l(sky, [75, -58, 90, -91, 100, -96, 178, -96, 193, -90, 210, -53], 2.5)
	l("ffefbf", [100, -97, 161, -97], .9)
	g("4f5264", "121626", [83, -62, 96, -88, 129, -88, 129, -62], 0)
	g("34354a", "181c34", [135, -88, 178, -88, 188, -84, 201, -61, 135, -62], 0)
	p("aecff974", [84, -62, 96, -87, 103, -87, 91, -62])
	p("0c0c17", [100, -61, 100, -68, 108, -71, 105, -80, 111, -85, 117, -83, 118, -80, 121, -78, 118, -71, 128, -65, 128, -61])
	p("291e29", [100, -80, 111, -87, 119, -84, 119, -80])
	l("f8bc61", [107, -85, 111, -87, 119, -84], 1.)
	p("090c18", [143, -61, 152, -68, 150, -77, 144, -79, 151, -80, 153, -85, 166, -84, 167, -80, 173, -79, 168, -77, 167, -70, 177, -63, 179, -61])
	p("cce9ff33", [164, -88, 188, -84, 168, -62, 149, -62])
	l(sky, [132, -90, 132, -59], 2.)
	l("242234", [175, -88, 177, -61], 2.5)
	l(sky, [17, -54, 76, -60, 197, -59], 2.1)
	l("160e1b", [74, -57, 78, -19, 173, -19], 1.3)
	l("472228", [131, -55, 131, -20], 1.3)
	l("592323", [176, -55, 176, -45], 1.3)
	for i in 7:
		l("7d3f1c" if not dark else "141220", [33 + i * 5, -51, 31 + i * 5, -45], 2.)
	for i in 6:
		l("f7d087", [12 + i * .5, -34 - i * 3.6, 22 + i * .3, -34 - i * 3.6], 1.2)
	if not dark:
		for i in 20:
			box("140f20", 77 + i * 5., -55 + 3 * (i % 2), 5., 3.)
	for x in [116., 161.]:
		box("241825", x, -44, 8, 3)
		box("ffe0a1", x, -44, 8, 1.6)
	if not dark:
		dot("301c21", 100, -35, 9.)
		l(sky, [95, -38, 105, -38], 2.)
		l(sky, [100, -38, 100, -30], 2.)
	p("111023", [68, -20, 165, -20, 171, -11, 63, -11])
	box("393039", 68, -13, 98, 4)
	l("94745e", [71, -13, 162, -13], 1.3)
	p("1f1725", [186, -47, 217, -47, 229, -40, 230, -31, 202, -40])
	box("ff5634", 226, -36, 8, 7)
	box("ffdf78", 228, -36, 5, 3)
	glow(V(232, -33), 40., "ff391eca")
	glow(V(232, 5), 42., "ff3d2167", .4)
	l("e04b32", [213, 9, 241, 8], 1.7)
	l("a445388b", [224, 15, 243, 15], 2.)
	for x in WHEELS:
		p("050619ad", [x - 21, 0, x + 19, 0, x + 25, 16, x - 6, 27])
		p("0b0b18", [x - 39, -17, x - 35, -33, x - 24, -42, x - 7, -46, x + 10, -45, x + 24, -36, x + 36, -17])
		l("48425a", [x - 37, -33, x - 24, -42, x - 7, -46, x + 10, -45, x + 24, -36, x + 36, -17], 3.5)
		l("e2b267", [x - 33, -37, x - 24, -42, x - 7, -46, x + 5, -46], 1.4)
		dot("070a12", x, -20, 20.)
		dot("ddc9a7", x, -20, 15.3)
		dot("11101e", x, -20, 12.)
		dot("8c8084", x, -20, 9.)
		dot("312e3d", x, -20, 7.)
		dot("f5cd89", x, -20, 3.)
		l("ffefca", [x - 6, -26, x, -29], 1.4)
	p("d4c29d", [-4, -25, 18, -20, 17, -16, -4, -18])
	p("9898a6", [213, -21, 240, -25, 240, -19, 217, -16])
	if topper and not dark:
		p("180e1a", [105, -96, 110, -109, 151, -109, 157, -96])
		g("fff9c5", "ffbf42", [110, -97, 113, -107, 149, -107, 152, -97])
		_flush()
		draw_set_transform(V(131, -98.), 0., V(.25 if left else -.25, .25))
		draw_string(TEXT, V(-63, 0), "TAXI", HORIZONTAL_ALIGNMENT_CENTER, 126., 38, Color("1b1120"))
		place(Vector2.ZERO)
		glow(V(131, -103), 36., "ffbb5369", .38)
	if lamp:
		g("ffc85a00", "ffcf6dab", [11, -44, -229, -22, -229, 13, 11, -35], 0)
		glow(V(-54, -24), 142., "ffb6486e", .22)
		glow(V(-77, 5), 113., "ffad488c", .096)
		for i in 4:
			var dx := -24. - i * 21.
			p("ffcd8075", [dx - 85, 3 + i * 3, dx, 3 + i * 3, dx + 27, 5 + i * 3, dx - 61, 4 + i * 3])
		dot("ffcd65", 11, -40, 6)
		glow(HEAD, 58., "ff9d39f1")
		_flush()
		glass_glint(HEAD, 90., "ffcc7977")
		dot("ffffdf", 11, -40, 4.4)
	else:
		dot("21152d", 11, -40, 5.)
	if hole.is_finite():
		star("e9e5e7", hole.x, hole.y, 6.)
		dot("130f23", hole.x, hole.y, 3.7)
	if _wound >= 0:
		star("afa6a6", WHEELS[_wound] - 8., -15., 3.)
		p("18152a", [WHEELS[_wound] - 18, -7, WHEELS[_wound] + 18, -7, WHEELS[_wound] + 25, 1, WHEELS[_wound] - 26, 1])
