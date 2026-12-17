extends "res://src/ink.gd"
## Engraved insignia shared by the contracts book, title strip and end stamp.
const BRASS := Color("e8ae54")
const CREAM := Color("fff0bd")
const INK := Color("080a26")


func _ring(r: float, tint: Color, w := 1.6) -> void:
	draw_arc(Vector2.ZERO, r, 0., TAU, 72, tint, w, true)


func _octagon(r: float, c: Color, solid := false) -> void:
	var points := PackedVector2Array()
	for i in 9:
		points.append(Vector2.UP.rotated(i * TAU / 8. + PI / 8.) * r)
	if solid:
		draw_colored_polygon(points.slice(0, 8), c)
	else:
		draw_polyline(points, c, 2.1, true)


func _emblem(id: String) -> void:
	match id:
		"letter":
			g("fffcdf", "e7a654", [-42, -23, 42, -23, 42, 24, -42, 24])
			l("9c4724", [-42, 23, -7, -1, 7, -1, 42, 23], 1.5)
			p("ac4725", [-42, -22, 0, 11, 42, -22])
			p("fff3bf", [-42, -23, 0, 6, 42, -23])
			dot("891c24", 0, 3, 12)
			dot("d13825", 0, 2, 10)
			star(CREAM, 0, 2, 6)
		"lantern":
			l(BRASS, [0, -49, 0, -36, -28, -17, 28, -17, 0, -36], 3.)
			dot(CREAM, 0, -35, 5)
			g("fffcaa", "f17d22", [-20, -10, 20, -10, 13, 21, -13, 21])
			l(INK, [-8, -10, -5, 22], 3.)
			l(INK, [8, -10, 5, 22], 3.)
			l(CREAM, [-26, -12, -18, 25, 18, 25, 26, -12], 3.)
			p(BRASS, [-17, 29, 0, 42, 17, 29])
			for x in [-38, 38]:
				star(CREAM, x, 3, 5)
		"sun":
			for i in 16:
				var v := Vector2.UP.rotated(TAU * i / 16.)
				draw_line(v * 29., v * (45. if i % 2 == 0 else 37.), BRASS, 3., true)
			dot("ffa12b", 0, 0, 25)
			dot(CREAM, 0, -3, 22)
			p(INK, [-32, 11, -13, 0, -6, 6, 18, -4, 35, 8, 24, 24, 0, 26, -19, 22])
			star(BRASS, 0, 15, 6)
		"won":
			star("f5bf64", 0, 0, 46)
			star("8e4023", 0, 0, 36)
			_ring(23., BRASS)
			l(CREAM, [-13, 0, -4, 10, 14, -11], 5.)
		"miss":
			_ring(30., Color("e47551"), 3.)
			l(CREAM, [-13, -13, 13, 13], 4.)
			l(CREAM, [-13, 13, 13, -13], 4.)
		_:
			star(CREAM, 0, 0, 38)
			star(BRASS, 0, 0, 28)
			star(INK, 0, 0, 13)


func insignia(at: Vector2, size: float, id: String, gleam: float) -> void:
	draw_set_transform(at, 0., Vector2.ONE * size)
	glow(Vector2.ZERO, 150., Color("ff6c1c32"))
	_octagon(82., INK, true)
	_octagon(82., BRASS)
	_octagon(76., Color("805131"))
	_ring(66., CREAM)
	_ring(59., Color("af7037"))
	for i in 8:
		var v := Vector2.UP.rotated(i * TAU / 8.)
		var xy := v * 63.
		star(CREAM, xy.x, xy.y, 5.6)
	_glint(gleam)
	_emblem(id)
	draw_set_transform(Vector2.ZERO)


func _glint(t: float) -> void:
	var q := Vector2.UP.rotated(.66 + t * .14) * 66.
	glow(q, 33., "ff8a2777")
	star("fff8db", q.x, q.y, 7. + 3. * sin(t * 2.))


func tick_mark(at: Vector2, found: bool, size := 1.) -> void:
	draw_set_transform(at, 0., Vector2.ONE * size)
	_octagon(14., CREAM if found else Color("9c8368"))
	if found:
		star(BRASS, 0, 0, 10)
	else:
		dot("927e70", 0, 0, 2)
	draw_set_transform(Vector2.ZERO)


func _tower(x: float, y: float, w: float, base: float, c: Color) -> void:
	p(c, [x - w, base, x - w * .69, y, x + w * .69, y, x + w, base])
	box(c, x - w, y - 3, w * 2., 8)
	for j in [-1, 0, 1]:
		var a: float = x + j * w * .78
		box(c, a - w * .2, y - 10, w * .4, 8)
	for j in [-1, 1]:
		var a: float = x + j * w * .3
		p("ffd47e", [a - 2, y + 43, a - 2, y + 14, a, y + 9, a + 2, y + 14, a + 2, y + 43])


func _palm(x: float, y: float, s: float) -> void:
	p(
		INK,
		[
			x,
			y,
			x - 9 * s,
			y + 31 * s,
			x - 14 * s,
			y + 108 * s,
			x - 25 * s,
			y + 108 * s,
			x - 14 * s,
			y + 32 * s
		]
	)
	for i in 8:
		var v := Vector2.RIGHT.rotated(-.3 + sin(float(i) * 2.43) * .95)
		v.x *= (1. if i % 2 else -1.)
		var a := V(x, y)
		var tip := a + v * s * (48. + 24. * cos(float(i) * 7.1))
		var mid := a.lerp(tip, .54) + V(0, -19) * s
		draw_colored_polygon(PackedVector2Array([a, mid, tip, mid + V(0, 10 * s)]), INK)


## These miniature ink landscapes are separate drawings; opening the book
## never loads additional missions or advances their simulations.
func panorama(origin: Vector2, id: String) -> void:
	draw_set_transform(origin)
	var rain := id == "lantern"
	var hot := id == "sun"
	var upper := Color("8b1225") if hot else Color("10374a") if rain else Color("201843")
	var lower := Color("ff8935") if hot else Color("48b6aa") if rain else Color("7187e6")
	g(upper, lower, [0, 0, 448, 0, 448, 235, 0, 235])
	var sun := V(135, 114) if hot else V(304, 83) if rain else V(124, 87)
	glow(sun, 138., "ff97135e" if hot else "ffecd73e")
	dot("ffcf52" if hot else "ffebbd", sun.x, sun.y, 76 if hot else 40)
	if not hot:
		dot(upper.lerp(lower, .25), sun.x + 13, sun.y - 14, 38)
	for i in 5:
		var x := 34. + fmod(i * 155., 270.)
		var y := 49. + fmod(i * 43., 110.)
		p("fff4da2b", [x - 10, y, x + 80, y - 15, x + 105, y - 17, x + 150, y - 23, x + 40, y - 5])
	var haze := upper.lerp(lower, .34)
	for i in 12:
		var y := 161. + 20. * sin(i * 2.2)
		box(haze, i * 37., y, 41, 225 - y)
	for x in [89, 278, 365]:
		_tower(x, 95. + 38. * sin(x), 15., 211., haze)
	dot(haze, 215, 181, 49)
	box(haze, 166, 180, 98, 35)
	if hot:
		p("73162a", [0, 151, 67, 174, 179, 202, 317, 140, 448, 122, 448, 231, 0, 231])
		_tower(330, 49, 23, 224, Color("4e1224"))
		p("4e1224", [0, 201, 270, 185, 280, 152, 385, 132, 392, 111, 448, 100, 448, 229, 0, 229])
		_palm(67, 112, 1.23)
	elif rain:
		_tower(129, 54, 26, 222, INK)
		_tower(202, 98, 21, 222, INK)
		p(INK, [0, 111, 75, 134, 230, 169, 325, 151, 448, 115, 448, 235, 0, 235])
		for i in 7:
			var x := 29. + 64. * i
			arch("ff832e", x, 173 + 14 * sin(.02 * x), 33, 39, "ffe46b")
			glow(V(x, 212), 37., "ff801c99")
		for i in 39:
			var x := 18 + fmod(171.37 * i, 418.)
			var y := 1 + fmod(73.37 * i, 191.)
			draw_line(V(x, y), V(x - 9, y + 24), Color("cef5ff65"), 1.25, true)
	else:
		g("283679", INK, [0, 185, 448, 185, 448, 235, 0, 235])
		for i in 12:
			var x := 104. + 22. * sin(i * 4.31)
			box("ffcea870", x, 187 + i * 3, 40 + 26 * cos(float(i)), 1.4)
		l(INK, [251, 199, 253, 70], 5.)
		g("fff2c6", "c67e57", [172, 161, 249, 76, 238, 171])
		p("f8dab5", [259, 95, 307, 162, 260, 173])
		p(INK, [148, 181, 211, 194, 287, 190, 337, 165, 302, 210, 199, 216])
		p("eb3421", [254, 70, 213, 60, 203, 67, 224, 65, 217, 71])
		_palm(390, 115, 1.03)
	p(INK, [0, 196, 46, 205, 98, 219, 221, 227, 322, 209, 448, 190, 448, 235, 0, 235])
	draw_set_transform(Vector2.ZERO)
