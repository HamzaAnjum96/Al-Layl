extends "res://src/ink.gd"
## The power bank is mounted in the right-hand alley. Its two tanks
## share one circuit. The switchboard remains on a separate line.
const TEXT = preload("res://art/Text.ttf")
const BOX := Vector2(1360, 704)
const BELL := Vector2(1239, 700)
const CABINET := Rect2(-15, -21, 30, 42)
const CONDUITS := [-6., 2.]
const LINE := 2
# The cables, link and sill all use the first tank's local coordinates.
const LINK := Rect2(13, -14, 11, 32)
const PLINTH := Rect2(-24, 20, 88, 21)
const BACK := Rect2(-23, -33, 84, 53)
# The feeds leave the wall from a pull box beside the kitchen step.
const PULL := Rect2(-41, -20, 16, 20)
const IRON := "090b1b"
const COPPER := "a76440"
var wall_lit := true:
	set(value):
		if wall_lit != value:
			wall_lit = value
			queue_redraw()
var alley_lit := true:
	set(value):
		if alley_lit != value:
			alley_lit = value
			queue_redraw()
var powered := true
var connected := true
var reduced := false
var scars: Array[Vector2] = []
var _feeds: Array[PackedVector2Array] = [
	pts([-36, -20, -36, -42, -32, -46, 26, -46, 32, -40, 32, -27]),
	pts([-29, -20, -29, -35, -25, -39, -11, -39, -5, -33, -5, -27]),
]
var _fault := Vector2.ZERO
var _age := 8.


func reset() -> void:
	wall_lit = true
	alley_lit = true
	powered = true
	connected = true
	_age = 8.
	scars.clear()
	queue_redraw()


func present(_t: float, dt: float) -> void:
	if _age < 3.2:
		_age += dt
		queue_redraw()


func box_at(index: int) -> Vector2:
	return BOX + V(37. * index, 0)


func lookup(point: Vector2) -> int:
	for i in LINE:
		var d := point - box_at(i)
		if absf(d.x) <= 15. and d.y >= -27. and d.y < 22.:
			return i
	var local := point - BOX
	if LINK.has_point(local) or PULL.has_point(local):
		return 0
	for path in _feeds:
		for k in range(1, path.size()):
			var contact := Geometry2D.get_closest_point_to_segment(local, path[k - 1], path[k])
			if contact.distance_squared_to(local) <= 4.:
				return 0
	if CABINET.has_point(point - BELL):
		return LINE
	return -1


func strike(point: Vector2) -> String:
	var id := lookup(point)
	if id < 0:
		var wall := point - BELL
		for x in CONDUITS:
			if absf(wall.x - x) <= 1.5 and wall.y >= -42. and wall.y < 38.:
				return "metal"
		if PLINTH.has_point(point - BOX):
			return "stone"
		if BACK.has_point(point - BOX):
			return "metal"
		return ""
	scars.append(point)
	queue_redraw()
	if id == LINE and connected:
		connected = false
		return "phone"
	if id >= 0 and id < LINE and powered:
		_fault = point
		_age = 0.
		powered = false
		return "fuse"
	return "metal"


func _draw() -> void:
	_exchange()
	_vault()
	for hit in scars:
		draw_circle(hit + V(.1, .6), 1.86, Color("8d6e5b"), true, -1, true)
		draw_circle(hit, 1.72, Color("070813"), true, -1, true)
	if _age < 3.2:
		_short()


func _vault() -> void:
	# Projecting stone shelf against the alley return. The shallow back
	# panel keeps the porcelain and inspection lamps distinct at 1×.
	draw_set_transform(BOX)
	var rim := "f6b06d" if alley_lit else "6a749c"
	var trim := "a66048" if alley_lit else "34304d"
	var back := "514053" if alley_lit else "252341"
	glow(V(13, 38), 93., Color("06051bf9"), .19)
	p("060519c3", [-53, 45, -27, 37, 60, 33, 64, 41, -22, 44])
	g("090715", "2e2033", [-23, 33, 59, 33, 59, 40, -23, 41], 0)
	p("130f1d", [59, 33, 65, 28, 65, 35, 59, 40])
	l(trim, [59, 39, 65, 34], .83)
	l("564058", [-23, 35, 31, 35], .65)
	g("0b081ca5", "0c071800", [-70, -22, -22, -32, -21, 33, -56, 34], 0)
	g("09091e", back, [-23, -32, 58, -32, 58, 22, -23, 22], 0)
	g("16102b", "29182a", [-23, -32, -18, -36, 62, -36, 58, -32])
	g(trim, "100f24", [58, -32, 62, -36, 62, 19, 58, 22])
	for x in [-21., 17., 54.]:
		box(IRON, x, -32, 4., 55.)
		box("594a64", x + 3., -32, 1., 54.)
		for y in [-30., -11., 17.]:
			dot("281628", x + 1.7, y, 1.6)
			dot(trim, x + 1.9, y - .32, .84)
	box("181425", -23, -33, 82, 3)
	l("968ca6", [-22, -32, 39, -32], .73)
	l(rim, [39, -32, 59, -32, 62, -35], 1.)
	# Wet granite cap and black iron shoe with two face bolts.
	g("1a172a", "776076", [-24, 24, -16, 19, 66, 19, 59, 24], 0)
	g("48415b", "1d152c", [-24, 24, 59, 24, 59, 34, -24, 34])
	p("1b1326", [59, 24, 66, 19, 66, 29, 59, 34])
	l(trim, [59, 33, 59, 24, 66, 19], 1.2)
	g("7191b6", "493d54", [-24, 24, 59, 24, 59, 26, -24, 25], 0)
	l(rim, [38, 24, 59, 24], .65)
	for x in [-10., 43.]:
		box("1c142b", x, 19, 7, 12)
		box("6c5764", x + .7, 25, 5.6, 5.5)
		dot(IRON, x + 3.5, 28, 1.67)
		dot("b59887", x + 3.5, 27.6, .96)
		box("160c1c", x + 2.8, 27.3, 1.35, .65)
	glow(V(12, 21), 47., Color("080618ef"), .18)
	# Two independent oil tanks share a copper link and hotel cutout.
	g("201325", COPPER, [13, -14, 24, -14, 24, 18, 13, 18], 0)
	for y in [-11., 12.]:
		box(IRON, 9, y, 19., 5.)
		g(rim, trim, [9, y, 28, y, 28, y + 3., 9, y + 3.])
		l("fee3ba", [13, y, 19, y], .54)
	# The feeds rise from a cast pull box beside the frame.
	var pull := PULL
	box(IRON, pull.position.x, pull.position.y, pull.size.x, pull.size.y)
	g("63516a", "231a35", [-40, -19, -26, -19, -26, -1, -40, -1])
	l(trim, [-41, 0, -41, -20, -25, -20], 1.1)
	box("0c0a1c", -39, -15, 12, 1.)
	box("8a7a92", -39, -15.8, 12, .6)
	for at in [Vector2(-38, -17), Vector2(-28, -17), Vector2(-38, -3), Vector2(-28, -3)]:
		dot(IRON, at.x, at.y, 1.)
		dot(rim, at.x - .2, at.y - .3, .45)
	for j in _feeds.size():
		var path := _feeds[j]
		draw_polyline(path, Color("080619"), 4., true)
		draw_polyline(path, Color("675569" if j else "594159"), 2.05, true)
		draw_polyline(path, Color("9a96b7" if j else "ce895f"), .66, true)
	# Cast iron collars, insulated ties and strain relief at the wall.
	box("17132a", 13., -49., 5., 7.)
	box(trim, 14.47, -49., 2.9, 5.)
	box(rim, 14.55, -49., 2.8, 1.)
	dot("080819", 15.8, -45.69, .8)
	for x in [-36., -29.]:
		box("17132a", x - 3., -26., 7., 4.)
		box(trim, x - 3., -25.4, 7., 1.3)
		box(rim, x - 3., -26., 7., .7)
	box(IRON, -39, -28, 13, 3)
	box(trim, -39, -28, 13, 1)
	dot(rim, -32.5, -27, .8)
	for x in [-5., 32.]:
		l("0d071a", [x + 10, -27, x + 15, -35, x + 16, -35, x + 19, -33, x + 19, -19], 2.2)
		l(trim, [x + 10, -27, x + 15, -35, x + 16, -35, x + 19, -33, x + 19, -28], .7)
	for i in LINE:
		draw_set_transform(box_at(i))
		_transformer(i, rim)
	draw_set_transform(Vector2.ZERO)


func _lip(y: float, c: String, hot: String) -> void:
	g("0c0a21", "2e2543", [-15, y, 15, y, 15, y + 2.3, 9, y + 3.7, -8, y + 3.7, -15, y + 2.3])
	l(c, [-14.8, y, -8, y + 1.5, 6, y + 1.5, 14.8, y], 1.54)
	l("cad9ff", [-14.8, y - .6, -8, y + .85, -5, y + .85], .46)
	l(hot, [6, y + 1, 15, y - .55], .71)
	for x in [-12, -8, 8, 12]:
		var h := y + (1.45 if absf(x) == 8 else .62)
		box(IRON, x - .8, h - .7, 1.6, 1.5)
		box("c2adac", x - .8, h - .95, 1.6, .51)


func _transformer(index: int, hot: String) -> void:
	var left := "7399c4" if powered else "485b82"
	var face := "ae6145" if alley_lit else "392f51"
	for x in [-9., 9.]:
		box(IRON, x - 3., 17, 6., 5.)
		box("544059", x - 3., 20., 1.1, 2.)
	# Cool hotel spill and warm alley light rake opposite sides of
	# the drum. The alley lamp can go out independently of the hotel.
	g("1c1f3b", left, [-14, -17, -8, -17, -8, 18, -14, 17], 0)
	g(left, "14132c", [-8, -17, 3, -17, 3, 18, -8, 18], 0)
	g("14132c", face, [3, -17, 14, -17, 14, 17, 3, 18], 0)
	for x in [-13., -11., -8., -5., -2., 2., 6., 9., 12.]:
		p("080d24", [x, -11.8, x + 1.6, -10, x + 1.6, 12.7, x, 14])
		box(left if x < 0 else hot, x, -11.8, .56, 25.8)
		box("b4bbdc", x, -11.8, 1.17, .48)
	for i in 7:
		var x := -13. + fposmod(i * 9.12 + 4.53 * index, 26.)
		var y := 12. - fposmod(i * 8.49, 21.)
		var h := 1. + fposmod(4.3 * i, 3.1)
		l("14112cad", [x, y - h, x + .18, y], .75)
		dot("aec5df", x + .22, y + .29, .35)
	l("bccfffc7", [-13, -15, -13.4, 7, -12.65, 12], .67)
	l(hot, [14, -14, 14, 13], .71)
	_lip(15.6, "797793", hot)
	g(left, "2d2749", [-15, -18, -10, -20, 9, -20, 15, -18, 7, -16, -7, -16])
	_lip(-18., "71728c", hot)
	# Porcelain bushings and shoulder nuts.
	for x in [-5., 5.]:
		box(IRON, x - 2., -28., 4., 10.)
		for j in 3:
			var y := -26. + j * 2.53
			g("ebe4d9", "756a82", [x - 2, y, x + 1.7, y, x + 3.1, y + 1.6, x - 3.2, y + 1.6], 0)
			box("5a5570", x - 2.8, y + 1.52, 5.6, .67)
		box(COPPER, x - 1.3, -28.5, 2.6, 2.5)
		box("f4c691", x - 1.3, -28.5, 1., 2.)
	box(IRON, -7., -7.3, 14., 16.6)
	g("c88b59", "58333c", [-6.4, -6.75, 6.4, -6.75, 6.4, 8, -6.4, 8])
	box("201d2b", -5.8, -6.05, 11.6, 13.3)
	var brass := Color("ffe28c") if powered else Color("956646")
	glow(V(0, 1), 9., Color("ff96223e" if powered else "21112736"))
	p(brass, [-5, 3.8, 0., -5.2, 5, 3.8])
	p(IRON, [.1, -3, 1.56, -3, .18, -.47, 1.8, -.47, -1., 2.99, -.34, .44, -1.7, .44])
	for i in 2:
		box(brass, -3.82, 4.93 + i, 7.65 - i * 2, .51)
	if powered:
		glow(V(-7, -13), 27., Color("ff792d98"))
		glow(V(-7, -13), 9., Color("ffb22ca6"))
		glow(V(-6, -14), 16., Color("ff914382"), .19)
		dot("ffad35", -7, -13, 1.58)
		dot("fff4b9", -7.19, -13.15, 1.)
		glass_glint(V(-7, -13), 12., Color("ffd193a9"))
	else:
		dot(IRON, -7, -13, 1.5)
		l("100b20", [14, -8, 7, -5, 11, -3, 8, 3, 14, 1], 1.3)


func _exchange() -> void:
	draw_set_transform(BELL)
	var lit := powered and wall_lit
	var edge := "dc986b" if lit else "666898"
	var metal := "85535a" if lit else "303055"
	var base := "36263d" if lit else "18172f"
	# Two iron conduits disappear into the stone through collars. The
	# sconce directly above throws the cabinet's shadow down the plinth.
	for x in CONDUITS:
		box("110c206e", x - .8, -40, 3.4, 79)
		for y in [-40., 35.]:
			var lip := [x - 2.5, y - 1, x - 1.3, y - 2.3, x + 1.3, y - 2.3, x + 2.5, y - 1]
			g(
				metal,
				base,
				lip + [x + 2.5, y + 1, x + 1.3, y + 2.3, x - 1.3, y + 2.3, x - 2.5, y + 1]
			)
			l(edge, lip, .45)
			dot(IRON, x, y, 1.66)
		box(IRON, x - 1.5, -40, 3., 76.)
		box(base, x - 1.31, -40, 2.2, 76.)
		box(metal, x - .92, -40, .63, 76.)
		for y in [-33., 27.]:
			box(IRON, x - 2., y, 4., 3.3)
			g(metal, base, [x - 2, y, x + 2, y, x + 2, y + 2.3, x - 2, y + 2.3], 0)
			box(edge, x - 1.54, y, 2.05, .49)
	g("100a1c9a", "100a1c42", [-15, -15, 15, -15, 18, 30, -17, 30])
	p("130d22aa", [-15, -17, 15, -17, 16, 24, -16, 24])
	draw_rect(CABINET, Color(IRON))
	g(metal, base, [-14.5, -20, 14.5, -20, 14.5, 20, -14.5, 20])
	box(IRON, -13.35, -18, 26.7, 37.)
	# A folded drip edge and the top-lit shoulder of the enamel door.
	g(metal, edge, [-15, -21, 15, -21, 14, -19, -14, -19], 0)
	box(edge, -15, -19.9, 29.5, .59)
	l("a6afd0a8", [-14.65, -20.67, -9.5, -20.67, -8.6, -20.34], .47)
	if not connected:
		_terminals(lit)
	var fold := .7 if connected else 10.
	var end := 12.5 - fold
	g(metal, base, [-12.5, -17, 12.5, -17, 12.5, 18 - fold, end, 18, -12.5, 18])
	p("22133138", [-12.5, -1, 12.5, -13, 12.5, -8, -12.5, 7])
	l(edge, [-12.2, -13, -12.2, -16.7, 12.5, -16.7], .52)
	l(metal, [-12.2, -13, -12.2, 17.6, end, 17.6], .62)
	if not connected:
		g(base, edge, [2.5, 18, 12.5, 8, 8, 8.6, 4.7, 12])
		l(edge, [2.5, 18, 4.7, 12, 8, 8.6, 12.5, 8], .49)
	# Stamped louvres, hinge pins and inset screws.
	for i in 4:
		var y := -12.7 + 2.53 * i
		p(base, [-8, y, 8, y, 7, y + 1.4, -7, y + 1.4])
		l(IRON, [-7.3, y + .77, 7.3, y + .77], .65)
		l(edge, [-8, y + .47, -7.4, y, 7.1, y, 8, y + .47], .53)
	for y in [-12., 7.]:
		box(IRON, -14.72, y, 3.6, 6.)
		g(metal, base, [-14.45, y, -11.5, y, -11.5, y + 5.7, -14.45, y + 5.7], 0)
		box(edge, -14.45, y, 2.64, .74)
		box(IRON, -14.45, y + 3, 2.96, .57)
	for y in [-14., 5.5]:
		dot(edge, 10., y + .34, .95)
		dot(base, 10., y, .95)
		l(IRON, [9.5, y + .38, 10.5, y - .38], .47)
	for i in 6:
		var x := fposmod(i * 6.22, 14.) - 10.
		var y := 15.5 - fposmod(i * 3.92, 6.)
		var trail := .3 + fposmod(i * 2.38, 4.)
		l("120b2c48", [x, y - trail, x + .26, y], .33)
		dot(Color(metal, .6), x + .16, y + .15, .19)
	l(base, [-9.3, 16.4, -7.6, 16.7, -7, 15.8, -5.5, 16.5], .5)
	l(metal, [-11, 16.5, -9.2, 17.1, -7.1, 16.9], .52)
	# Cast maker's mark just visible under high magnification.
	for i in 2:
		draw_set_transform(BELL + V(-.75, 3.85 - i * .27), 0., Vector2.ONE * .074)
		draw_string(
			TEXT,
			V(-100, 0),
			"N.Y. TEL.",
			HORIZONTAL_ALIGNMENT_CENTER,
			200,
			36,
			Color(metal if i == 0 else "201629")
		)
	draw_set_transform(Vector2.ZERO)


func _terminals(lit: bool) -> void:
	# The lower corner peels back from the seam. The line is independent
	# of the hotel circuit, so the exchange can still ring during an outage.
	var wire := "ac6550" if lit else "544261"
	box("23162d", 6., 11., 6., 6.)
	for x in [8., 11.]:
		var lead := [8., 14, 6.5, 17, 7.3, 21, 7, 24] if x == 8. else [11., 14, 11.8, 18, 10.3, 22]
		l(IRON, lead, 1.25)
		l(wire, lead, .58)
		dot(wire, x, 14., 1.32)
		dot(IRON, x, 14., .59)


func _short() -> void:
	# Use the scene clock so the flash and smoke freeze under the pause card.
	var t := _age
	var power := (1. - smoothstep(.03, .26, t)) * (.15 if reduced else 1.)
	if power > 0.:
		glow(_fault, 92., Color(.36, .68, 1., .86 * power))
		glass_glint(_fault, 45., Color(.88, .97, 1., power))
		if not reduced:
			for j in 2:
				var pin := box_at(j) + V(-5, -28)
				var axis := pin - _fault
				var normal := axis.normalized().orthogonal()
				var arc := PackedVector2Array([_fault])
				for n in range(1, 6):
					var bend := sin(floorf(t * 25.) * 7.1 + n * 3.1 + j * 8.5) * 4.
					arc.append(_fault + axis * n / 6. + normal * bend)
				arc.append(pin)
				draw_polyline(arc, Color(.25, .56, 1., .6 * power), 3., true)
				draw_polyline(arc, Color(.88, .96, 1., power), 1.12, true)
		glow(V(_fault.x, BOX.y + 34.), 73., Color(.57, .79, 1., .65 * power), .21)
	for i in 15:
		var u := t - i * .007
		if u < 0. or u >= .69:
			continue
		var v := Vector2.from_angle(3.54 + 2.67 * fposmod(.618 * i, 1.)) * (73. + (i * 23) % 79)
		var tip := _fault + v * u + V(0, u * u * 256.)
		if tip.y < BOX.y + 34.:
			var dir := (v + V(0, u * 512.)).normalized()
			var hue := Color("acdeff") if i % 3 == 1 else Color("ffc660")
			var a := 1. - smoothstep(.18, .69, u)
			draw_line(tip - dir * 3.7, tip, Color(hue, a), 1.12, true)
			glow(tip, 5., Color(hue, .74 * a))
		else:
			var floor_at := BOX.y + 34.
			var contact := (sqrt(v.y * v.y + 1024. * (floor_at - _fault.y)) - v.y) / 512.
			var since := u - contact
			if since < .16:
				var ember := Vector2(
					_fault.x + v.x * (contact + since * .39),
					floor_at - since * (42. - 256. * since)
				)
				glow(ember, 5., Color(1., .55, .15, .7 * (1. - since / .16)))
				dot("ffd090", ember.x, ember.y, .71)
	for i in 9:
		var life := (t - i * .17) / 1.6
		if life <= 0. or life > 1.:
			continue
		var drift := sin(i * 2.25 + life * 5.) * (2. + life * 6.)
		var at := _fault + V(drift - life * 26., -69. * life)
		var a := .44 * (1. - smoothstep(.06, 1., life))
		glow(at, 9. + 27. * life, Color(.37, .4, .51, a), 1.55)
