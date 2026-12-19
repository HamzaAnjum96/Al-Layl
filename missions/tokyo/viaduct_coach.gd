extends "res://src/batch/plane.gd"
## A commuter carriage, drawn in coach space around its centre. A trip
## shares the same moving transform for the enamel, the rain and the hits.
const INK := "080d25"
const WINDOWS := [39, 78, 152, 191, 267, 306]
var serial := 0
var holes := PackedVector2Array()
var dark := 0
var extinguished := {}
var route_lit := true


func _init() -> void:
	material = ShaderMaterial.new()
	material.shader = preload("res://missions/tokyo/viaduct_coach.gdshader")


func reset() -> void:
	dark = 0
	extinguished.clear()
	route_lit = true
	holes.clear()
	queue_redraw()


func move(center: float, direction: float, clock: float, ambient := Vector2.ONE) -> void:
	visible = center > -667. and center < 875.
	if visible:
		transform = Transform2D(Vector2(direction, 0), Vector2.DOWN, V(center, 411))
		material.set_shader_parameter("motion", Vector3(center, direction, clock))
		material.set_shader_parameter("spill", ambient)


func strike(at: Vector2) -> String:
	if not visible:
		return ""
	var q := transform.affine_inverse() * at
	q.x += 223.
	if not Rect2(0, 0, 446, 81).has_point(q):
		return ""
	var glass := q.y > 17 and q.y < 51
	# The paired light strips sit just above each bank of seats. A lower
	# strike breaks only the glass, leaving the passenger lights on.
	if q.y >= 16. and q.y <= 24.:
		for x in WINDOWS:
			if q.x >= x and q.x < x + 36:
				extinguished[x] = true
		if serial > 0 and q.x >= 381. and q.x < 417.:
			extinguished[381] = true
	if serial == 0 and q.x > 391:
		if q.x > 423 and q.y < 15:
			return ""
		if Rect2(396., 9., 34., 10.).has_point(q):
			route_lit = false
			glass = true
		for j in 2:
			if q.distance_to(V(407 + 22 * j, 53)) < 6.:
				dark |= (1 << j)
				glass = true
	holes.append(q)
	queue_redraw()
	return "glass" if glass else "metal"


func _paint_plane() -> void:
	place(V(-223, 0))
	# Bellows, truck and steel roof.
	box(INK, -8, 18, 19, 56)
	for i in 4:
		box("344974", -8 + i * 3, 19, 1.3, 47)
	box(INK, 9, 73, 412, 13)
	for x in [72, 247]:
		g("455782", "182046", [x, -1, x + 7, -6, x + 82, -6, x + 89, 0, x + 89, 3, x, 3])
		for j in 16:
			box("131c41", x + 13 + 4 * j, -4, 2., 4.)
		box("7389c3", x + 6, -6, 73, .86)
	if serial == 1:
		l(INK, [177, -2, 233, -16, 190, -25], 2.25)
		l("667fb3", [175, -25, 222, -25], 1.32)
		l(INK, [169, -2, 225, -16], 1.)
	var length := 395. if serial == 0 else 446.
	g("6e7695", "182344", [0, 5, 8, 0, length - 5, 0, length, 9, length, 17, 0, 17])
	box("8994af", 7, .55, length - 14, .67)
	box("7082ac", 1, 10, length - 1, 1.)
	box("373b5d", 3, 5.4, length - 5, .8)
	box("9db0cb", 3, 6.3, length - 5, .48)
	for x in range(11, int(length - 8.), 16):
		box("191e41", x, 8.1, 4.3, .68)
		box("859bba", x + 1., 8.92, 3.3, .4)
	box("101631", 0, 12, length, 49)
	g("36385d", "111439", [0, 53, length, 53, length, 78, 0, 78])
	g("309165", "125661", [0, 57, length, 57, length, 64.5, 0, 64.5])
	box("98ca76", 0, 57, length, 1.25)
	box("194055", 0, 64.75, length, 2.)
	box("57688f", 0, 68, length, .95)
	box("3e537b", 0, 76, length, 1.4)
	box("344068", 0, 69.3, length, 2.8)
	for x in [43, 154, 269]:
		box("222944", x, 59., 12., 4.7)
		for i in 3:
			box("afbbbe", x + 1 + 3 * i, 60., 1.83, 2.6)
		for i in 3:
			box("262b46", x + 37 + 3.4 * i, 69.4, 2.6, 1.9)
		for i in 4:
			box("7d8ba2", x + i * 21.4, 72., 1.3, .88)
		box("172547", x + 33, 51., .88, 26.)
		box("637096", x + 34, 52., .69, 24.)
	for x in WINDOWS:
		_pane(x)
	for j in [4, 117, 231, 345]:
		_door(j)
	if serial == 0:
		_cab()
	else:
		_pane(381)
		box("7283b3", 427, 9, 3, 52)
		box("22335a", 430, 12, 12, 46)
		box("122041", 433, 17, 5, 31)
	for v in holes:
		if v.y > 17. and v.y < 51.:
			for i in 6:
				var d := Vector2.from_angle(i * 1.047 + v.x)
				var u := v + d * 4. + d.orthogonal()
				var w := v + d * (8. + 3. * sin(i * 5. + v.y))
				l("fff2c592", [v.x, v.y, u.x, u.y, w.x, w.y], .52)
		star("d9d8bb", v.x, v.y, 3.6)
		dot("101327", v.x, v.y, 2.27)


func _pane(x: int) -> void:
	var lit := not extinguished.has(x)
	box("080e26", x - 1., 15, 38., 36.)
	var top := "953e24" if lit else "142448"
	var base := "ffa849" if lit else "354773"
	g(top, base, [x, 20, x + 3, 17, x + 33, 17, x + 36, 20, x + 36, 49, x, 49])
	# Opposite window, valance, notice, handles and cushions all darken
	# together when their own ceiling strip is struck.
	box("201336ad", x + 3., 29., 29., 13.)
	box("362342ae", x + 4., 30., 27., 11.)
	box("e8a8661d", x + 5., 30., 19., 8.)
	box("29243f", x + 26., 30., .84, 12.)
	box("302041", x + 3., 17., 31., 4.)
	# Passing points of light are visible through the opposite windows.
	if lit:
		for i in 5:
			var u := x + 5 + i * 5
			var v := 32. + fposmod(x + i * 1.67, 6.)
			box("fba95aa9" if i % 3 else "8fbbfb9d", u, v, 1.71, 1.27)
			box("ffd77e43", u + .3, v + 1.3, .56, 2.2)
	if lit:
		g("ffc963", "e2723e", [x + 1, 21, x + 35, 21, x + 35, 25, x + 1, 25])
		box("ffe882", x + 3, 18, 30, 2.1)
		box("ffefbf", x + 3, 18, 30, .78)
		box("ffda6b", x + 2, 22, 31, .48)
	box("3b233a", x + 1, 25, 34, 1.)
	for j in [8, 24]:
		var a: int = x + j
		box("421c34", a, 24, .74, 4)
		l("38132b", [a + .4, 28, a - 1.6, 31, a + 2.4, 31, a + .4, 28], .55)
	var notice := x + 25. if (x + serial) % 3 else x + 3.
	var hue := "905442" if lit else "343453"
	box(hue, notice, 33., 8., 6.)
	box("fff5ba90", notice + 1, 34., 6., .75)
	box("fdb56d70", notice + 1, 36., 3.6, 1.41)
	g("914342" if lit else "2e2a50", "492639", [x + 1, 42, x + 35, 42, x + 35, 49, x + 1, 49])
	box("fbbb738d", x + 2, 42., 32., .7)
	for j in 4:
		box("3c203c", x + 5 + j * 8, 43, .8, 6)
	p("ffe7ab29", [x + 19, 19, x + 28, 19, x + 13, 49, x + 4, 49])
	box("3c2840", x + 16, 17, 1.56, 32)
	box("f6d38291", x + 17.5, 18, .69, 31)
	box("646b8c", x + 2, 49, 32, .79)
	g("2b214a00", "16133682", [x, 37, x + 36, 37, x + 36, 49, x, 49])
	if lit:
		box("ef9256", x + 1, 48, 33, .53)
		box("eaa967", x - .64, 22, .6, 17)
	if lit:
		glow(V(x + 18, 22), 34., "ff972467", .7)


func _door(x: int) -> void:
	g("3f486d", "192140", [x, 13, x + 31, 13, x + 31, 76, x, 76])
	box(INK, x + 14, 13, 2, 63)
	for i in 2:
		var a := x + 2 + i * 15
		box("1c2143", a, 18, 12, 29)
		g("ae5056", "ffba69", [a + 1, 19, a + 11, 19, a + 11, 46, a + 1, 46])
		box("ffeaa1", a + 1, 20, 10, 2)
		box("ffcd6a", a + 1, 23, 10, 3.1)
		box("69394b", a + 1, 27, 10, .86)
		box("72394478", a + 1, 30, 10, 8)
		box("ae6854", a + 6, 19, .94, 27)
		box("795359", a + 2, 40, 8, 6)
		g("399e62", "166162", [a - 1, 57, a + 12, 57, a + 12, 64.5, a - 1, 64.5])
		box("ffc989", a + 4, 35, 6, 3)
		box("818faa", a + 1, 52, 4, 1.25)
		box("172038", a - 2, 14, 1.2, 61)
		box("969bae", a - 1, 15, .61, 59)
		box("111930", a, 47, 11, .65)
		box("7f7384", a + 1, 68, 10, .75)
	glow(V(x + 16., 28.), 29., "fe8c416e", .72)
	box("141832", x + 8., 6., 15., 3.)
	box("f19c71", x + 13., 6., 5., 1.4)


func _cab() -> void:
	g("7885a2", "2c3050", [377, 0, 414, 0, 431, 5, 438, 15, 444, 42, 446, 71, 438, 80, 377, 80])
	# Recess the side door behind a rolled lip. Carry the shoulder
	# highlight continuously around the curve of the stainless nose.
	g("6e7695", "17213f", [377, 0, 414, 0, 431, 5, 438, 15, 426, 12, 377, 12])
	l("8994af", [377, 1, 414, 1, 431, 6], .77)
	l("333459", [377, 5.4, 414, 5.4, 428, 8.4], .85)
	l("8794ac", [377, 6.3, 414, 6.3, 427, 9], .56)
	l("7885af", [377, 10.6, 393, 10.6], .9)
	l("919abc", [431, 6, 438, 15, 444, 42], .72)
	box("171d39", 377, 12, 14, 66)
	box("0c1833", 379, 16, 10, 30)
	box("7e98b9", 379, 47, 10, 1)
	p("456b86a4", [379, 30, 386, 16, 388, 16, 379, 40])
	box("3a4664", 379, 17, .68, 27)
	box("0a1027", 377, 12, 1.24, 65)
	box("7481a3", 390, 12, .63, 60)
	box("796566", 380, 51, 3, 1.1)
	box("472739", 380, 70, 7, 2.)
	box("f4933d", 381, 70.2, 5, .56)
	p("131737", [393, 9, 428, 10, 435, 16, 442, 43, 441, 59, 393, 59])
	g("152046", "4f668c", [397, 19, 416, 19, 420, 46, 396, 46])
	g("24315b", "496590", [419, 19, 431, 19, 438, 46, 423, 46])
	p("f0cb923e", [397, 36, 404, 19, 409, 19, 399, 46, 397, 46])
	p("a0dcff4f", [428, 19, 431, 19, 432, 23, 425, 46, 423, 46, 422, 41])
	for k in 3:
		box("a5d1ffc9", 398, 27 + 5 * k, 2.5, 1.)
		box("ea9c5cb3", 431 + k, 30 + 3 * k, 1.36, .86)
	l("0a132e", [397, 19, 431, 19, 437, 44], .86)
	l("9ac5ee", [397, 19, 397, 42], .72)
	l("869cc7", [419, 19, 423, 42], .62)
	# Brushed steel nose, antenna, two wipers and the amber route board.
	l("151931", [413, 44, 404, 31], 1.)
	l("0d182e", [412, 41, 407, 28], .82)
	l("172244", [428, 44, 430, 32], 1.)
	l("111d3c", [429, 40, 430, 28], .8)
	l("8f9cad", [397, 47, 436, 47], .71)
	l("515577", [393, 59, 440, 59], .93)
	box("080e24", 396, 10, 33., 7.7)
	if route_lit:
		glow(V(413, 14), 31., "ff754e80", .38)
		box("db5126", 397, 11, 12, 5.4)
		for k in 3:
			box("ffdd93", 398 + k * 3, 12, 1.94, 3.3)
		for k in 5:
			box("ffdc80", 412 + k * 3, 11.8, 1.93, 3.75)
			box("a93224", 412 + k * 3, 12.7 + k % 2, 1.4, .81)
	box("277853", 378, 57, 12, 7.5)
	box("22524f", 392, 59, 51, 6)
	box("5bbc75", 392, 59, 51, 1.2)
	p("19223b", [393, 67, 445, 67, 441, 79, 391, 79])
	box("667093", 397, 71, 39, 1.22)
	box("f2c082", 395, 72, 3.2, 1.)
	box("915257", 431, 71, 6, 3)
	for j in 4:
		box("7b8195", 411, 68. + j * 1.23, 13, .63)
	box("0e142a", 414, 74., 8, 3.5)
	box("5d687e", 415, 74., 6, .88)
	for j in 2:
		var x := 407 + j * 22
		dot(INK, x, 53, 5.4)
		dot("734c49", x, 53, 4.2)
		if dark & (1 << j):
			continue
		glow(V(x, 53), 50, "ff862eba", .84)
		glow(V(x, 53), 14, "ffc451ef")
		dot("ffefb0", x, 53, 3.7)
		dot("fffbe4", x, 53, 2.4)
		l("ffefa675", [x - 14, 53, x + 33, 53], .81)
	if dark != 3:
		g("ffce7850", "ffdf9400", [440, 48, 563, 37, 563, 82, 440, 58], 0)
		g("ffe69741", "ffbf5800", [438, 51, 525, 53, 525, 62, 438, 55], 0)
		glow(V(464, 60), 63., "ffc36c46", .25)
