extends "res://src/ink.gd"
## Engraved insignia shared by the contracts book, title strip and end stamp.
const BRASS := Color("e8ae54")
const CREAM := Color("fff0bd")
const INK := Color("080a26")

# Paint the contract plates once at import. Reopening the book only draws
# one texture per card, without booting any stage simulations.
const CASE_ICON := preload("res://src/ui/plates/attache.svg")
const TOKYO := preload("res://src/ui/plates/tokyo.png")
const FERRY := preload("res://src/ui/plates/ferry.svg")
const CITY := preload("res://src/ui/plates/city.svg")
const CROSSING := preload("res://src/ui/plates/crossing.svg")

# Each group of controls has one anchor in the safe canvas. Drawing an
# emblem in its own local basis and returning from it must keep that anchor.
var _origin := Vector2.ZERO


func _anchor(offset: Vector2) -> void:
	_origin = offset
	_pose()


func _pose(at := Vector2.ZERO, angle := 0., stretch := Vector2.ONE) -> void:
	draw_set_transform(_origin + at, angle, stretch)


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
		"tokyo":
			draw_texture_rect(CASE_ICON, Rect2(-49, -49, 98, 98), false)
		"letter":
			g("fffcdf", "e7a654", [-42, -23, 42, -23, 42, 24, -42, 24])
			l("9c4724", [-42, 23, -7, -1, 7, -1, 42, 23], 1.5)
			p("ac4725", [-42, -22, 0, 11, 42, -22])
			p("fff3bf", [-42, -23, 0, 6, 42, -23])
			dot("891c24", 0, 3, 12)
			dot("d13825", 0, 2, 10)
			star(CREAM, 0, 2, 6)
		"city":
			# The Marlowe's crown, two stepped towers and a beacon.
			for d in [-1., 1.]:
				p(BRASS, [d * 17, 30, d * 17, -4, d * 27, -4, d * 27, 6, d * 39, 6, d * 39, 30])
				for x in [22., 32.]:
					l(INK, [x * d, 11, x * d, 31], 3.)
				star(CREAM, d * 31., -18., 6.)
			p(CREAM, [-12, 30, -12, -15, 0, -27, 12, -15, 12, 30])
			p(BRASS, [0, -27, 12, -15, 12, 30, 0, 30])
			l(CREAM, [0, -26, 0, -40], 2.4)
			dot("ff7154", 0, -42, 4.5)
			l(INK, [-12, -6, 0, -16, 12, -6], 3.2)
			for x in [-5., 5.]:
				l(INK, [x, -2, x, 33], 3.6)
			l(CREAM, [-32, 36, 32, 36], 2.4)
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
	_pose(at, 0., Vector2.ONE * size)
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
	_pose(Vector2.ZERO)


func _glint(t: float) -> void:
	var q := Vector2.UP.rotated(.66 + t * .14) * 66.
	glow(q, 33., "ff8a2777")
	star("fff8db", q.x, q.y, 7. + 3. * sin(t * 2.))


func tick_mark(at: Vector2, found: bool, size := 1.) -> void:
	_pose(at, 0., Vector2.ONE * size)
	_octagon(14., CREAM if found else Color("9c8368"))
	if found:
		star(BRASS, 0, 0, 10)
	else:
		dot("927e70", 0, 0, 2)
	_pose(Vector2.ZERO)


func panorama(bounds: Rect2, id: String) -> void:
	var scene: Texture2D = FERRY
	match id:
		"watch":
			scene = CROSSING
		"city":
			scene = CITY
		"tokyo":
			scene = TOKYO
	draw_texture_rect(scene, bounds, false)
