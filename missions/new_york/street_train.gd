extends "res://src/batch/plane.gd"
## One 456-point car of the 7. Draw geometry once. The controller moves
## this whole plane, including its silhouette and the picking envelope.
const TEXT = preload("res://art/Text.ttf")
var car := 0
var holes: Array[Vector2] = []


func _index(title: String, at: Vector2, color: String, height: float) -> void:
	place(at, 0., Vector2.ONE * (height / 36.))
	_flush()
	draw_string(TEXT, V(-97, 0), title, HORIZONTAL_ALIGNMENT_CENTER, 194, 36, Color(color))
	place(Vector2.ZERO)


func _passenger(x: float, y: float, id: int) -> void:
	var direction := -1. if id % 3 == 0 else 1.
	place(V(x, y), 0., V(direction, 1.))
	var c := "1b1632" if id % 3 == 1 else "14142e"
	match id % 5:
		0:
			p(c, [-8, 10, -4, 4, -1, 3, -2, 0, -4, -3, -3, -9, 3, -10, 7, -7, 5, -3, 6, 0, 3, 3, 10, 7, 12, 10])
			p(c, [-10, -7, -4, -9, -3, -14, 5, -14, 8, -10, 11, -9])
		1:
			p(c, [-12, 9, -2, 3, -5, -5, -1, -11, 5, -11, 8, -7, 5, 2, 9, 6, 11, 10])
			dot(c, 6, -10, 3.)
			p(c, [7, -10, 13, -5, 12, 2, 9, -4])
		_:
			p(c, [-10, 10, -8, 5, -2, 1, -4, -3, -4, -8, 1, -12, 6, -10, 7, -4, 4, 1, 13, 9, 14, 11])
			p("e77c58", [-4, -8, 1, -12, 5, -10, 2, -10])
	if id % 4 == 2:
		l(c, [-6, 8, -12, -4], 3.)
		l(c, [-12, -4, -6, -12], 2.)
	place(Vector2.ZERO)


func _paint_plane() -> void:
	# Gaps between cars show rubber bellows instead of a false opening.
	box("0b091d", 0, 7, 456, 95)
	for x in [0, 5, 449, 453]:
		box("39344d", x, 15, 1.4, 81)
	p("191931", [7, 4, 23, 0, 431, 0, 448, 4, 452, 17, 451, 94, 7, 94, 3, 17])
	g("536483", "18192a", [6, 8, 23, 2, 431, 2, 450, 9, 450, 16, 6, 16])
	l("94b7ce", [24, 1, 424, 1], 2.)
	box("0a0d1d", 7, 14, 442, 2)
	g("211d24" if car % 2 == 0 else "211c23", "0a0d1b", [6, 16, 450, 16, 450, 94, 6, 94])
	for x in [34., 189., 324.]:
		p("1a1b31", [x, 86, x + 72, 86, x + 63, 104, x + 11, 104])
		for k in [16., 59.]:
			dot("0e1025", x + k, 96, 10.)
			dot("363e64", x + k, 96, 7.)
	box("1a1634", 8, 71, 443, 20)
	g("303043", "131523", [6, 66, 450, 66, 450, 84, 6, 84])
	for y in [66, 71, 76, 82]:
		l("131625", [6, y, 450, y], 1.)
		l("b09a7d78", [8, y + 1.4, 440, y + 1.4], 1.)
	l("b6814d", [6, 63, 450, 63], 1.7)
	box("19172e", 8, 88, 443, 6)
	for x in [42., 207., 372.]:
		box("110f1c", x, 21, 43, 72)
		for side in 2:
			var a: float = x + side * 21. + 1.
			g("433335", "171b27", [a, 23, a + 19, 23, a + 19, 89, a, 89], 0)
			box("121024", a + 1, 29, 17, 29)
			g("ffaa50", "e18a66", [a + 3, 30, a + 16, 30, a + 16, 55, a + 3, 55])
			p("563550", [a + 3, 42, a + 16, 36, a + 16, 56, a + 3, 56])
			l("ac8251", [a + 4, 66, a + 16, 66], 1.)
		l("171427", [x, 88, x + 43, 88], 2.)
		l("605563", [x, 90, x + 43, 90], 1.)
		l("251e36", [x + 21, 24, x + 21, 89], 1.)
	for i in 8:
		var x := 92. + i * 28. + floori(i / 4.) * 53.
		var id := i + 11 * car
		var cool := id % 9 == 0
		box("140f26", x - 2, 26, 29, 33)
		g("fff5cd" if cool else "ffdf8c", "c68763" if cool else "eb8231", [x, 28, x + 25, 28, x + 25, 56, x, 56])
		box("fff9d9", x + 1, 29, 21, 1.3)
		if id % 4 != 0:
			_passenger(x + 12, 46, id)
		p("fff0d42c", [x, 36, x + 18, 28, x + 24, 28, x, 47])
		box("35253d", x, 31.5, 25, 1)
		l("e7af69", [x, 57.5, x + 25, 57.5], .9)
	for x in [22., 433.]:
		box("18102b", x - 11, 26, 23, 33)
		g("a4d8f1", "584575", [x - 9, 28, x + 10, 28, x + 10, 55, x - 9, 55])
		p("181127", [x - 9, 38, x + 10, 52, x + 10, 56, x - 9, 56])
		if x < 42 and car == 0:
			_passenger(x, 46, 3)
	# Cool, broad slashes of reflected sky rake the steel.
	for x in [45, 244, 351]:
		p("7da4dc0e", [x, 16, x + 74, 16, x - 18, 85, x - 38, 85])
	for x in [145., 310.]:
		glow(V(x, 33.), 128., "ffad481e", .56)
	box("0b0a20", 221, 8, 52, 14)
	_index("LOCAL", V(247, 18), "ffe6ad", 9.)
	for x in [97, 307]:
		box("130f26", x, 7, 67, 11)
		_index("QUEENS", V(x + 33, 15), "ffe0a2", 8.)
	dot("99513c", 208, 15, 9.)
	_index("7", V(208, 19), "fff9d8", 11.)
	_index(str(1102 + car), V(143, 79), "131229", 10.)
	if car == 0:
		g("ffcf7000", "ffb6498f", [-192, 87, 9, 59, 9, 70, -178, 108], 0)
		glow(V(9, 66), 118., "ffaf44ac", .53)
		_flush()
		glass_glint(V(9, 66), 165., "ffcc72ad")
		dot("fff2cb", 9, 66, 5.2)
	if car == 5:
		glow(V(449, 64), 95., "ff2b44cf", .48)
		dot("ff9245", 448, 64, 4.3)
	for at in holes:
		star("f5c5a8", at.x, at.y, 5.)
		dot("050619", at.x, at.y, 2.7)
