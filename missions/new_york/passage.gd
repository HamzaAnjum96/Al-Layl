extends "res://src/batch/plane.gd"
## A service cut between the two blocks. The tank and courtyard are well
## beyond the back wall. The enamel shade hangs off the pharmacy return.
const Vapor = preload("res://missions/new_york/vapor.gd")
const P = preload("res://missions/new_york/projection.gd")
const Ink = preload("res://src/ink.gd")
const LAMP := Vector2(1455, 583)
const BLOCK := Rect2(1312., 392., 180., 368.)
const TANK := Rect2(1396., 322., 43., 47.)
const BULBS := [Vector2(1415., 633.), Vector2(1436., 658.), Vector2(1401., 661.)]
var fixture := Ink.new()
var lit := true
var _vapor := ShaderMaterial.new()
var _voids := 0
var _hits := PackedVector2Array()


func _ready() -> void:
	fixture.draw.connect(_lamp)
	var vent := Polygon2D.new()
	vent.polygon = pts([-121, -168, 55, -168, 55, 3, -58, 3, -121, -100])
	vent.position = V(1433, 711)
	vent.scale = V(.67, .85)
	_vapor.shader = preload("res://missions/new_york/street_steam.gdshader")
	vent.material = _vapor
	add_child(vent)


func reset() -> void:
	lit = true
	_voids = 0
	_hits.clear()
	queue_redraw()
	fixture.queue_redraw()


func present(t: float, drift: Vector2, flash: float, train: Rect2) -> void:
	position = drift * P.LENS * .44
	fixture.position = drift * P.LENS * P.SHOP_DEPTH
	var crossing := train.has_point(V(LAMP.x, 431))
	_vapor.set_shader_parameter("clock", t * .61 + 30.)
	_vapor.set_shader_parameter("draft", Vapor.profile(t, 1433.))
	_vapor.set_shader_parameter("flash", flash)
	_vapor.set_shader_parameter("lamp", float(lit) * .65 + .2 * float(crossing))
	self_modulate = Color(1. + flash * .63, 1. + flash * .72, 1. + flash * .84)


func lamp_at(at: Vector2) -> bool:
	return (at - fixture.position - LAMP).length_squared() < 15. * 15.


func strike_fixture(at: Vector2) -> String:
	if lamp_at(at):
		if lit:
			lit = false
			fixture.queue_redraw()
			return "lamp"
		return "metal"
	if Rect2(-3., -27., 34., 5.).has_point(at - fixture.position - LAMP):
		return "metal"
	return ""


func strike_background(at: Vector2) -> String:
	var where := at - position
	for i in BULBS.size():
		if where.distance_squared_to(BULBS[i]) < 6. * 6.:
			_voids |= 1 << i
			queue_redraw()
			return "glass"
	if BLOCK.has_point(where) or TANK.has_point(where):
		_hits.append(where)
		queue_redraw()
		return "metal" if where.y < BLOCK.position.y or where.y > 648. else "stone"
	return ""


func _tank() -> void:
	# Hoop-banded cedar barrel rising out of the blue haze behind the cables.
	glow(V(1418, 358), 114., "87c3ff9c", 1.43)
	for x in [1399, 1434]:
		l("121839", [x, 366, x, 393], 3.)
		l("233568", [x, 366, 2833 - x, 393], 1.6)
	g("23336a", "0d1335", [1397, 330, 1437, 330, 1437, 365, 1397, 365], 0)
	for i in 12:
		box("12163778", 1399 + i * 3, 331, 1.2, 35)
	for y in [333, 339, 354, 362, 366]:
		box("0d1332", 1396, y, 42, 1.35)
		l("627db8", [1396, y, 1404, y], .68)
	p("14163b", [1392, 331, 1417, 320, 1442, 331, 1436, 333, 1396, 333])
	p("4a5baa", [1392, 331, 1417, 320, 1405, 330])
	l("b1e2ff", [1392, 331, 1417, 320], .78)
	l("121535", [1417, 321, 1417, 314], 1.05)
	l("141b41", [1431, 387, 1431, 325, 1435, 325, 1435, 386], 1.)
	for i in 14:
		box("111439", 1431, 330 + 4 * i, 5, 1.)


func _paint_plane() -> void:
	_tank()
	# Wires sag across two spans between the walls.
	for j in 3:
		var line := []
		for i in 25:
			var u := i / 24.
			line.append_array(
				[1340. + 144. * u, 207. + j * 8. - 73. * u + (218. + j * 17.) * u * (1. - u)]
			)
		l("101133", line, 1.8 - j * .35)
		if j == 0:
			l("7277ae", line.slice(14, 28), .61)
	for i in 5:
		var x := 1387. + i * 3.
		l("0a1031", [x, 239, x - 2, 245.6], 1.1)
	# Further tenements sit on a second, smaller scale. The vanishing
	# point lands between the rear lights under the loading dock.
	g("282e61", "6b78ba", [1312, 392, 1492, 392, 1492, 702, 1312, 702])
	box("16193e", 1312, 392, 180, 6.)
	l("7c94da", [1312, 391, 1492, 391], 1.28)
	for j in 6:
		for i in 5:
			var x := 1376. + i * 21.
			var y := 407. + j * 41.
			box("151939a3", x - 1, y - 2, 12, 23)
			var hue := "384780" if (i + j * 2) % 5 > 1 else "ed9d6a"
			g("242551", hue, [x, y, x + 10, y, x + 10, y + 19, x, y + 19])
			box("202049", x, y + 7, 10, 1.4)
			box("282a54", x + 4, y, 1., 19)
			box("aabff074", x - 1.6, y + 19, 13, 1.1)
	g("11152b00", "849ef2", [1362, 515, 1475, 515, 1475, 672, 1362, 672])
	glow(V(1416, 625), 91., "ffb48fb1", 1.54)
	g("12153c", "1e2043", [1312, 388, 1390, 430, 1406, 686, 1312, 747], 0)
	g("12142d", "2d2750", [1492, 364, 1446, 403, 1429, 687, 1492, 749], 0)
	for j in 7:
		var y := 424. + j * 39.
		p("101032", [1442, y, 1462, y - 11, 1462, y + 3, 1442, y + 6])
		l("605986", [1442, y, 1462, y - 11], .92)
	g("6473a4", "0d0b20", [1312, 680, 1492, 680, 1492, 760, 1312, 760])
	p("0f122d", [1312, 674, 1409, 681, 1360, 753, 1312, 753])
	p("181126", [1492, 671, 1429, 680, 1449, 740, 1492, 759])
	for i in 17:
		var x := 1418. + sin(31. * i) * 9.
		var y := 680. + .21 * i * i
		box("a1cfff6e", x - 6. - i * .48, y, 12. + i * .96, .46 + i * .054)
	for i in BULBS.size():
		var a: Vector2 = BULBS[i]
		l("303158", [a.x + 1, 681, a.x + 1, a.y], .95)
		if _voids & (1 << i):
			continue
		glow(a, 22., "ff9246ed")
		glow(a, 9., "ffbc5eff")
		dot("fffad0", a.x, a.y, 1.68)
		glow(V(a.x, 697), 6., "ffac4ca1", 5.)
		for j in 12:
			box("ffd59194", a.x - 1.5 + sin(j * 7.1), 680. + j * 2.62, 4., .85)
	# Wrought-iron yard gate interrupted by the service entrance.
	for i in 12:
		var x := 1389 + 6 * i
		if x > 1416 and x < 1433:
			continue
		box("111330", x, 648., 1.8, 70.)
		box("716589", x, 648., .54, 60.)
		p("171634", [x - 1, 650, x + 1, 644, x + 3, 650])
	for y in [652, 660, 692]:
		box("171532", 1389, y, 26., 2.)
		box("171532", 1436, y, 30., 2.)
	for hole in _hits:
		dot("806685", hole.x, hole.y + .7, 1.45)
		dot("0a0b20", hole.x, hole.y, 1.4)


func _lamp() -> void:
	var a := fixture
	a.draw_set_transform(LAMP)
	if lit:
		a.glow(V(0, 8), 96., "ff782a73", 1.21)
		a.g("ffbd6f56", "ff967000", [-10, 2, 11, 2, 46, 139, -99, 154])
		a.glow(V(-16, 118), 68., "ff80472a", .79)
	a.box("100c20", 25, -31, 7, 31)
	a.box("604354", 25, -29, 2, 25)
	a.l("160e1d", [0, -13, 0, -24, 27, -24], 3.7)
	a.l("26192c", [5, -24, 26, -6], 2.21)
	a.l("bd9077", [-1, -26, 26, -26], 1.)
	a.box("35223c", -4, -17, 8, 9)
	a.box("e39b57", -4, -11, 8, 1)
	a.g("704051", "130c22", [-14, -4, -6, -11, 6, -11, 14, -4])
	a.box("0b0b1f", -15, -5, 30, 3)
	a.l("7296d2", [-14, -5, -7, -10, -3, -10], 1.)
	a.g(
		"fff7b8" if lit else "353654",
		"ff9b3a" if lit else "14112b",
		[-10, -2, 10, -2, 6, 9, 0, 12, -6, 9]
	)
	if lit:
		a.glow(Vector2.ZERO, 45., "ff9126b5")
		a.glow(Vector2.ZERO, 19., "ffdf8fff")
		a.glass_glint(Vector2.ZERO, 27., Color("ffe6a371"))
		a.dot("ffffd7", 0, 1., 4.6)
	a.l("562a2c", [-7, -2, -4, 9, 4, 9, 7, -2], 1.04)
	a.box("130d22", -6, 9, 12, 1.6)
	a.draw_set_transform(Vector2.ZERO)
