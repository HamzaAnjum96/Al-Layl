extends "res://src/ink.gd"
## The photographer's side of the river. The masonry stays fixed, the short
## pendant reacts to gusts and its cut chain follows the mission clock.
const P = preload("res://missions/new_york/projection.gd")
const Steel = preload("res://src/batch/plane.gd")
const HOOK := Vector2(205, 240)
const INK := "070822"
const BRASS := "d68b49"
var lit := true
var _fall := -1.
var _time := 0.
var _sway := .0
var _beam := Steel.new()
var _frame := PackedVector2Array()
var _post := PackedVector2Array()


func _ready() -> void:
	_beam.draw.connect(_steelwork)
	add_child(_beam)
	_beam.show_behind_parent = true
	_post = PackedVector2Array(
		[
			V(-61, -80),
			V(88, -80),
			V(61, 261),
			V(56, 525),
			V(75, 649),
			V(105, 923),
			V(-72, 923),
			V(-80, 642),
			V(-55, 640),
			V(-40, 314)
		]
	)
	_frame = PackedVector2Array(
		[
			V(-350, -75),
			V(819, -75),
			V(623, 3),
			V(270, 139),
			V(157, 198),
			V(102, 244),
			V(60, 320),
			V(8, 339),
			V(-75, 316),
			V(-105, 242),
			V(-178, 189),
			V(-350, 116)
		]
	)


func reset() -> void:
	lit = true
	_fall = -1.
	queue_redraw()


func hook_at() -> Vector2:
	return position + HOOK + V(0, 17).rotated(_sway)


func _pendant() -> Vector2:
	var f := clampf(_fall, 0., .64)
	return HOOK + V(0, 71).rotated(_sway) + V(-98. * f, 1290. * f * f)


func lamp_at() -> Vector2:
	return position + _pendant()


func strike(at: Vector2) -> String:
	var pt := at - position
	if _fall < 0. and hook_at().distance_to(at) < 14.:
		_fall = 0.
		return "rope"
	if _fall < .64:
		var d := (at - lamp_at()).rotated(-_sway)
		if absf(d.y) < 39. and absf(d.x) <= 24. - d.y * .16:
			if lit:
				lit = false
				queue_redraw()
				return "lamp"
			return "metal"
	if Geometry2D.is_point_in_polygon(pt, _post) or Geometry2D.is_point_in_polygon(pt, _frame):
		return "metal"
	return ""


func advance(dt: float) -> bool:
	if _fall >= 0. and _fall < .64:
		_fall += dt
		if _fall >= .64:
			lit = false
			return true
	return false


func present(t: float, drift: Vector2) -> void:
	position = drift * P.LENS * -1.6
	_time = t
	if _fall < .0:
		_sway = .056 * sin(t * 1.83) + .019 * sin(t * 3.21)
	queue_redraw()


func _steelwork() -> void:
	var a := _beam
	# Far side of the riveted arch. Its soffit recedes towards the
	# opposite lamp, with only a sliver of cool light on the steel.
	a.g("070822", "121136", [-350, -80, -29, -80, -39, 310, -180, 191, -350, 116])
	a.p("16183f", [-350, -23, -114, 112, -65, 164, -75, 177, -156, 104])
	for j in 9:
		var x := -350. + j * 34.
		var y := 61. + j * 15.
		a.p("141437", [x, y, x + 28, y + 13, x + 22, y + 26, x + 5, y + 17])
		a.l("272d57", [x + 7, y + 15, x + 21, y + 23], 1.75)
	a.p(INK, [-350, 88, -117, 191, -65, 219, -31, 276, -62, 326, -112, 242, -180, 191, -350, 116])
	a.l("3a427a", [-350, 104, -158, 191, -104, 230, -68, 305], 2.8)
	a.l("778bd2", [-346, 109, -232, 160], 1.05)
	a.p("101031", [-57, 243, -12, 300, 7, 917, -71, 928, -75, 668, -51, 588])
	a.l("373d72", [-56, 313, -55, 572], 3.)
	a.l("59699c", [-53, 341, -50, 421], 1.4)
	for j in 12:
		var y := 322. + j * 25.
		a.dot(INK, -39, y, 4.3)
		a.dot("363865", -41, y - 1., 2.3)
		a.dot("717da8", -42, y - 2., .92)
	a.g("070823", "101133", [-76, -80, 818, -80, 738, -25, 465, 25, 153, 149, 0, 272, -76, 329])
	a.p("121334", [-38, 163, 308, -34, 450, -36, 35, 169])
	for i in 18:
		var x := 26. + i * 37.
		var y := 181. - x * .368
		a.p("1c1b3d", [x, y, x + 27, y - 10, x + 17, y + 9, x + 6, y + 14])
		a.l("283263", [x + 4, y + 7, x + 25, y - 1], 1.1)
	a.p(
		"09091e",
		[-45, 216, 669, -47, 723, -23, 317, 111, 199, 163, 126, 203, 80, 262, 47, 331, -72, 285]
	)
	a.l("424085", [16, 210, 658, -32], 2.1)
	a.l("191c45", [25, 217, 658, -24], 9.)
	a.p(
		"171432",
		[19, 245, 614, 1, 653, -3, 296, 136, 218, 169, 157, 202, 112, 243, 70, 309, 12, 340]
	)
	a.l("0b081b", [58, 315, 101, 250, 144, 211, 222, 168, 296, 133, 621, 6], 15.)
	a.l("573245", [58, 315, 101, 250, 144, 211, 222, 168, 296, 133, 621, 6], 3.)
	a.l("ff9e48", [58, 315, 101, 250, 144, 211, 222, 168, 296, 133, 621, 6], 1.1)
	a.p("d76b24", [61, 292, 104, 238, 146, 205, 99, 249, 87, 278, 87, 269, 69, 291])
	a.p("f6802d", [386, 94, 567, 17, 547, 34, 524, 40, 538, 33, 445, 71])
	for i in 15:
		var x := 151. + i * 30.
		var y := 207. - (x - 151.) * .49 + maxf(0., x - 221.) * .106
		a.l(INK, [x - 4, y - 7, x + 2, y + 4], 3.4)
	a.p("0c0b26", [-40, -60, 69, -60, 46, 268, 55, 560, 89, 924, -66, 924])
	a.g("191735", "0e0b26", [0, 52, 62, 25, 48, 317, 66, 694, 30, 700, 7, 341], 0)
	a.p("202147", [46, 221, 63, 202, 62, 505, 52, 585])
	a.l("584969", [58, 289, 70, 661], 2.7)
	a.l("17152e", [2, 81, 21, 310, 31, 681], 5.)
	for i in 15:
		var y := 277. + 25 * i
		for x in [15. + .025 * (y - 277.), 47. + .018 * (y - 277.)]:
			a.dot(INK, x, y, 4.5)
			a.dot("282953", x + 1, y - 1., 3.1)
			a.dot("a4644a" if x > 40 else "494362", x + 2., y - 2., 1.3)
	for at in [275., 604., 644.]:
		a.p(INK, [-30, at - 10, 71, at, 72, at + 22, -19, at + 18])
		a.l("473451", [-18, at - 8, 72, at + 1], 3.)
		a.l("a65832", [48, at - 1, 72, at + 1], 2.)
	a.g("18152f", "09091d", [-80, 642, 74, 655, 89, 766, -44, 800])
	a.p("07071c", [-40, 756, 92, 744, 105, 908, -10, 912])
	a.l("40355c", [-45, 752, 67, 743, 93, 745], 3.4)
	a.l("080820", [138, 206, 223, 244], 7.)
	a.l("8b483c", [138, 209, 223, 247], 1.6)
	a.l("050519", [178, 223, 182, 188], 4.)
	a.dot("181427", 205, 238, 7.)
	a._flush()


func _draw() -> void:
	if lit:
		glow(V(58, 322), 176., Color("ff64343e"), 1.42)
		l("ed7b38", [59, 307, 65, 418], 1.27)
	if _fall >= .64:
		return
	var pos := _pendant()
	if _fall < 0.:
		draw_line(HOOK, pos, Color(INK), 4.2, true)
		for j in 4:
			var c := HOOK.lerp(pos, .086 + j * .12)
			draw_arc(c, 4., 0., TAU, 12, Color("151126"), 2.2, true)
			draw_arc(c, 4., .3, 1.24, 8, Color("eda344"), .9, true)
	var brightness := .97 + .03 * sin(_time * 13.)
	if lit:
		glow(pos, 239., Color(1., .31, .085, .34 * brightness))
		glow(pos + V(1., 57.), 116., Color(1., .39, .16, .145 * brightness), 2.27)
		# The shade cuts two feathers of light into the rain below it.
		for d in [-1., 1.]:
			var ray := pos + V(d * 63. - 23., 252.)
			g(
				Color(1., .59, .24, .078 * brightness),
				Color(1., .36, .21, .0),
				[
					pos.x - 11,
					pos.y + 12,
					pos.x + 12,
					pos.y + 13,
					ray.x + 39,
					ray.y,
					ray.x - 37,
					ray.y
				]
			)
		glow(pos, 106., Color(1., .45, .07, .73 * brightness))
		glow(pos, 63., Color(1., .62, .16, .87 * brightness))
	draw_set_transform(pos, _sway + 1.61 * maxf(_fall, 0.))
	p(
		"0d0b27",
		[-32, -23, -25, -27, -8, -33, -4, -40, 5, -40, 10, -32, 26, -28, 33, -22, 29, -16, -29, -16]
	)
	p("472237", [-24, -27, -8, -33, 0, -31, -17, -27, -26, -22])
	p("965039", [3, -35, 8, -31, 24, -27, 3, -29])
	var gold := "ffaf3e" if lit else "434665"
	p("1f1226", [-27, -19, 27, -19, 16, 27, 0, 34, -17, 27])
	g("fffed6" if lit else "2e3257", gold, [-22, -16, 21, -16, 12, 23, -12, 23])
	p("fff9b0" if lit else "292751", [-15, -15, 15, -15, 7, 22, -7, 22])
	for x in [-1., 1.]:
		l("6b3433" if lit else INK, [x * 14, -17, x * 8, 24], 2.)
		l(gold, [x * 25, -19, x * 15, 24], 1.)
	l(gold, [-30, -19, 0, -22, 30, -19], 2.7)
	p("241527", [-19, 25, 0, 21, 19, 25, 12, 32, 6, 34, 1, 45, -5, 35, -14, 32])
	l(gold, [-17, 25, 0, 22, 17, 25], 1.3)
	if lit:
		glow(Vector2.ZERO, 57., Color(1., .61, .12, .73))
		glow(V(0, -2), 24., Color("fffbd4"))
		glass_glint(V(-22, -18), 39., Color("ffac4166"))
