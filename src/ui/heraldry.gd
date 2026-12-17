extends "res://src/ink.gd"
## Engraved insignia shared by the contracts book, title strip and end stamp.
const BRASS := Color("e8ae54")
const CREAM := Color("fff0bd")
const INK := Color("080a26")


# Paint the contract plates once at import. Reopening the book only draws
# one texture per card, without booting three more stage simulations.
const FERRY := preload("res://src/ui/plates/ferry.svg")
const BLACKOUT := preload("res://src/ui/plates/blackout.svg")
const CROSSING := preload("res://src/ui/plates/crossing.svg")


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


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
		"watch":
			# A crescent inside the watchful eye, engraved on the night contract.
			p(BRASS, [-48, 0, -22, -22, 0, -28, 22, -22, 48, 0, 22, 22, 0, 28, -22, 22])
			p(INK, [-40, 0, -20, -18, 0, -23, 20, -18, 40, 0, 20, 18, 0, 23, -20, 18])
			l(CREAM, [-44, 0, -21, -20, 0, -25, 21, -20, 44, 0], 3.)
			dot(CREAM, 0, 0, 18)
			dot(INK, 6, -5, 15)
			star(CREAM, 6, -5, 8)
			for y in [-38., 38.]:
				star(BRASS, 0, y, 7)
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


func panorama(origin: Vector2, id: String) -> void:
	var scene: Texture2D = FERRY
	match id:
		"watch":
			scene = CROSSING
		"lantern":
			scene = BLACKOUT
	draw_texture_rect(scene, Rect2(origin, Vector2(448, 235)), false)
