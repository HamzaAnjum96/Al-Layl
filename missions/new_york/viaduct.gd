extends "res://src/batch/plane.gd"
## Elevated line. The thin deck fits between the lowest guest rooms and
## the canopy. The pressed-steel haunches leave a clear arch at each end.
const Ink = preload("res://src/ink.gd")
const P := preload("res://missions/new_york/projection.gd")
const TRACK := 493.
const PIERS := [-165., 308., 1565., 1898.]
const SIGNAL := Vector2(308., 452.)
const SPAN := Rect2(-355., TRACK + 2., 2310., 9.)
const BRACE := [
	-101,
	11,
	101,
	11,
	69,
	18,
	40,
	31,
	22,
	47,
	13,
	67,
	9,
	82,
	9,
	245,
	15,
	251,
	15,
	267,
	-15,
	267,
	-15,
	251,
	-9,
	245,
	-9,
	82,
	-13,
	67,
	-22,
	47,
	-40,
	31,
	-69,
	18
]
const POST := Rect2(-3., 12., 6., 31.)
const HEAD := Rect2(-13., -15., 26., 44.)
var cut := false
var _press := pts(BRACE)
var _live := Ink.new()
var _marks := PackedVector2Array()
var _time := 0.
var _rolling := Rect2()
var _caution := 0.
var _power := true
var _reduced := false


func _ready() -> void:
	add_child(_live)
	_live.draw.connect(_traffic)


func reset() -> void:
	cut = false
	_marks.clear()
	_live.queue_redraw()


func present(
	t: float, offset: Vector2, train: Rect2, until: float, lit: bool, reduced: bool
) -> void:
	position = offset
	_time = t
	_rolling = Rect2(train.position - offset, train.size) if train.has_area() else Rect2()
	_caution = 1. if _rolling.has_area() else 1. - smoothstep(.25, 2.65, until)
	_power = lit
	_reduced = reduced
	_live.queue_redraw()


func signal_at(at: Vector2) -> bool:
	return HEAD.has_point(at - position - SIGNAL)


func strike(at: Vector2) -> String:
	var local := at - position
	if signal_at(at):
		if not cut:
			cut = true
			_live.queue_redraw()
			return "signal"
	elif not (SPAN.has_point(local) or POST.has_point(local - SIGNAL)):
		var contact := false
		if local.y >= TRACK + 11. and local.y <= TRACK + 267.:
			for x in PIERS:
				if (
					absf(local.x - x) < 102.
					and Geometry2D.is_point_in_polygon(local - V(x, TRACK), _press)
				):
					contact = true
					break
		if not contact:
			return ""
	_marks.append(local)
	_live.queue_redraw()
	return "metal"


func _paint_plane() -> void:
	for x in PIERS:
		place(V(x, TRACK))
		g("090a20", "161439", BRACE)
		for side in [-1., 1.]:
			var edge := "545883" if side < 0 else "996465"
			l(edge, [side * 85, 13, side * 49, 24, side * 23, 43, side * 11, 64, side * 8, 88], 1.1)
			l(edge, [side * 7, 74, side * 7, 246], 1.)
			p("2d2d53", [side * 4, 75, side * 4, 21, side * 25, 21, side * 12, 44])
			l("777398", [side * 6, 22, side * 6, 37], 1.)
			for k in range(6):
				var a := k / 6.
				var b := V(side * (13. + a * a * 60.), 16. + 42. * (1. - a) * (1. - a))
				box("625a7c", b.x, b.y, 1.65, 1.8)
		g("202046", "0d1029", [-6, 65, 6, 65, 6, 243, -6, 243], 0)
		for k in [21., 69., 199., 238.]:
			box("09091d", -10, k, 20, 7.)
			box("47456b", -10, k, 20, 1.)
		box("3d3c5b", -14, 251, 28, 2)
	place(Vector2.ZERO)
	g("28244a", "100f2c", [-355, 495, 1955, 495, 1955, 504, -355, 504])
	box("575375", -355, 495, 2310, 1.2)
	box("070724", -355, 502.5, 2310, 1.5)
	for i in range(-9, 51):
		var x := 39. * i + 2.
		box("0d0e2a", x, 496, 3., 6.)
		box("353052", x + 2., 496, 1., 6.)
		if i % 4 == 0:
			box("12112e", x - 6, 495, 14., 9.)
			for a in [-4., 4.]:
				box("716789", x + a, 496, 1.46, 1.39)
				box("50496f", x + a, 500, 1.46, 1.39)
		if i % 3 == 0:
			p("a9b7f081", [x + 6., 495, x + 66., 495, x + 37., 496.1, x + 13., 496.3])
	place(SIGNAL)
	box("0c0a21", -3, 22, 6, 21)
	box("856072", 1, 27, 1, 16)
	box("110f24", -8, 40, 16, 3)
	g("5c5779", "17132a", [-13, -10, -8, -15, 8, -15, 13, -10, 13, 25, 9, 29, -9, 29, -13, 24], 0)
	box("0b0819", -10, -11, 20, 38)
	for y in [0., 17.]:
		dot("423342", 0, y, 8.)
		dot("09071e", 0, y, 6.7)
		dot("273055", 0, y, 5.3)
		p(
			"0a0a21",
			[
				-11,
				y - 2,
				-14,
				y - 8,
				-9,
				y - 10,
				8,
				y - 10,
				14,
				y - 7,
				10,
				y - 2,
				7,
				y - 6,
				-7,
				y - 6
			]
		)
		l("b69187", [-11, y - 8, -6, y - 10, 8, y - 10], .9)
	place(Vector2.ZERO)


func _traffic() -> void:
	var stop := cut or _caution > .5
	var bulb := SIGNAL + V(0, 17 if stop else 0)
	var dye := Color("ff3822" if stop else "4deadc")
	var glow_amount := .64 if not stop else .85
	_live.glow(bulb, 47., Color(dye, glow_amount))
	_live.dot(dye, bulb.x, bulb.y, 5.7)
	_live.dot("fffadc", bulb.x - .7, bulb.y - .94, 3.3)
	_live.glass_glint(bulb, 31., Color(dye, .82))
	if cut:
		_live.draw_set_transform(SIGNAL)
		_live.p("110c1b", [-7, -2, 0, -6, 4, -2, 2, 4, -5, 3])
		_live.l("bfa7a6", [-5, 3, 0, 5, 2, 3], .8)
		_live.draw_set_transform(Vector2.ZERO)
	if _power:
		_live.g(
			"c1754e00",
			"f2aa63a8",
			[P.DOOR_X - 247, 503, P.DOOR_X, 502, P.DOOR_X, 504, P.DOOR_X - 247, 504],
			0
		)
		_live.g(
			"f2aa63a8",
			"bf774900",
			[P.DOOR_X, 502, P.DOOR_X + 228, 503, P.DOOR_X + 228, 504, P.DOOR_X, 504],
			0
		)
	for hole in _marks:
		_live.dot("b58569", hole.x, hole.y + .72, 1.94)
		_live.dot("060516", hole.x, hole.y, 1.72)
	if not _rolling.has_area():
		return
	# Amber light in the wake of each carriage and hot grit from the shoes.
	for i in 6:
		var x := _rolling.position.x + i * _rolling.size.x / 6.
		if x < -900. or x > 2070.:
			continue
		_live.glow(V(x + 166, 496), 174., "ff7f3342", .107)
		_live.glow(V(x + 343, 496), 128., "ffa94a36", .127)
		if _reduced:
			continue
		var cycle := fposmod(_time * 1.72 + i * .391, 1.)
		if cycle > .32:
			continue
		var heel := V(x + 42., TRACK - .5)
		_live.glow(heel, 32., Color("ff782c", .6 * (1. - cycle / .32)), .32)
		for j in 8:
			var u := cycle - j * .013
			if u < 0. or u > .21:
				continue
			var a := heel + V((360. + j * 102.) * u, (690. * u - 65. - j * 15.) * u)
			var size := 1. - u / .21
			_live.l(Color("ffd79c", size), [a.x, a.y, a.x + 19. * size, a.y + u * 5.], 1.2)
