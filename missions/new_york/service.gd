extends "res://src/ink.gd"
## A single mains feed on the sidewalk. Both transformers trip the same
## cutout. The exchange on the far side of the lobby has its own line.
const BOX := Vector2(502, 726)
const BELL := Vector2(1074, 705)
const LINE := 2
const STAIR := Rect2(1044, 148, 60, 540)
const LINK := Rect2(515, 711, 7, 31)
const PLINTH := Rect2(482, 748, 74, 12)
const IRON := "090b1b"
const COPPER := "a76440"
const JADE := Color("8ccdd3")
var powered := true
var connected := true
var reduced := false
var scars: Array[Vector2] = []
var _fault := Vector2.ZERO
var _age := 8.


func reset() -> void:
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
	return BOX + V(33. * index, 0)


func lookup(point: Vector2) -> int:
	for i in LINE:
		var d := point - box_at(i)
		if absf(d.x) <= 15. and d.y >= -27. and d.y < 22.:
			return i
	if LINK.has_point(point):
		return 0
	if absf(point.x - BELL.x) < 21. and absf(point.y - BELL.y) < 21.:
		return LINE
	return -1


func strike(point: Vector2) -> String:
	var id := lookup(point)
	if id < 0:
		if PLINTH.has_point(point):
			return "stone"
		if not STAIR.has_point(point):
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
	_escape()
	_exchange()
	_vault()
	for hit in scars:
		draw_circle(hit + V(.1, .6), 1.86, Color("8d6e5b"), true, -1, true)
		draw_circle(hit, 1.72, Color("070813"), true, -1, true)
	if _age < 3.2:
		_short()


func _escape() -> void:
	# The fire stairs and rain leader have no illuminated controls.
	box("060918", 1044, 144, 6, 616)
	box("394166", 1046, 144, 1.3, 616)
	l(IRON, [1055, 752, 1055, 147, 1042, 134], 3.1)
	l("626181", [1056, 750, 1056, 147, 1042, 134], .65)
	for i in 6:
		var y := 212.4 + i * 85
		var run := 47. if i % 2 == 0 else -47.
		var x := 1050. if run > 0 else 1097.
		l("050615", [x, y, x + run, y + 85], 7.)
		l("4e536a", [x + 3., y, x + run + 3., y + 85], .8)
		l(IRON, [x, y - 18, x + run, y + 67], 1.8)
		for j in 10:
			var step := x + (j + .5) * run * .1
			var top := y + j * 8.5
			box("070b1b", step - 7., top, 14., 2.7)
			box("59638b", step - 7., top, 14., .55)
			if j % 3 == 0:
				box(IRON, step, top - 14, 1.3, 14)
		l("050919", [1047, y - 16, 1103, y - 16, 1103, y + 1], 2.)
		l("68617a", [1047, y - 17, 1103, y - 17, 1103, y], .65)
		for j in 6:
			box("050919", 1052. + 9 * j, y - 16, 1.45, 16)
		box("080817", 1044, y, 62, 4)
		box("70779c", 1046, y - .6, 60, .84)
		l("080817", [1044, y + 17, 1089, y + 4], 2.)


func _vault() -> void:
	# Cast iron, rain on the flanges, a pair of dull brass warning plaques.
	box("080c1c", 482, 677, 74, 74)
	g("211d2d", "151727", [482, 677, 555, 677, 555, 705, 482, 705])
	for j in 2:
		var y := 687. + j * 4.
		l("080914", [497 + j * 10, 708, 497 + j * 10, y + 4, 501 + j * 10, y, 556, y], 3.)
		l("855744", [497 + j * 10, 703, 497 + j * 10, y + 4, 501 + j * 10, y, 556, y], .8)
		l("7e5947", [530 + j * 10, 707, 530 + j * 10, y + 4, 534 + j * 10, y], .94)
	box("483544", 482, 748, 74, 11.7)
	box("12101e", 482, 750, 74, 2)
	box("967368", 482, 748, 74, .83)
	# The feed joining both tanks also trips the mains on a direct hit.
	draw_rect(LINK, Color("433645"))
	for y in [712., 733.]:
		box("8a624c", 516, y, 5., 4.)
		box("c79973", 516, y, 5., .62)
	for i in LINE:
		draw_set_transform(box_at(i))
		_transformer()
	draw_set_transform(Vector2.ZERO)


func _transformer() -> void:
	# Porcelain insulators and an oil tank with pressed cooling fins.
	for x in [-5., 5.]:
		box(IRON, x - 1.8, -28., 3.6, 12.)
		for j in 3:
			var y := -26. + j * 2.45
			p("bbb2a2", [x - 2, y, x + 1.7, y, x + 3.1, y + 1.6, x - 3.2, y + 1.6])
			box("545268", x - 2.5, y + 1.35, 5.5, .86)
		box(COPPER, x - 1.1, -28., 2.2, 2.2)
	for x in [-9., 9.]:
		box("0c0c1e", x - 3., 18, 6., 4.4)
		box("615050", x - 3., 20., 1., 2.)
	box("070817", -14, -18, 28, 37)
	g("596377", "212338", [-12, -16, -4, -16, -4, 18, -12, 18], 0)
	g("252839", "111325", [-5, -16, 12, -16, 12, 18, -5, 18], 0)
	for i in 9:
		var x := -12. + i * 3
		box("070a17", x - .6, -12, 2.3, 27.)
		box("646881" if i < 3 else "57495a", x - .56, -12, .64, 26.8)
		box("989eb4", x - .56, -12, 1.8, .68)
	for h in [-18., 16.]:
		box("070915", -15, h, 30, 3.9)
		box("505369", -14.7, h, 29.4, 2.1)
		box("aeb3c2", -13.9, h, 16., .64)
		for x in [-12., -8., 8., 12.]:
			box("080817", x - .82, h - .92, 1.68, 1.15)
			box("b7b1ab", x - .8, h - .91, 1.51, .38)
	box("080916", -6.7, -7.2, 13.4, 15.)
	box("886344", -6.1, -6.6, 12.2, 13.1)
	box("251c25", -5.55, -6., 11.1, 12.)
	var brass := Color("e7b765") if powered else Color("806044")
	p(brass, [-4.6, 3.2, 0., -5.1, 4.6, 3.2])
	p("140f1b", [0, -3, 1.45, -3, .05, -.62, 1.63, -.62, -.9, 2.4, -.4, .23, -1.66, .23])
	box(brass, -3.8, 4.38, 7.6, .54)
	if powered:
		glow(V(-7, -14), 13., Color("ff963643"))
		dot("ffb842", -7, -14, 1.1)
		dot("fff3bc", -7.3, -14.3, .5)


func _exchange() -> void:
	# A weathered enamel phone plaque under the last landing.
	draw_set_transform(BELL)
	var blue := JADE if connected else Color("45435b")
	if not powered:
		blue = blue.lerp(Color("31385b"), .54)
	box("151324", -5, -66, 10, 121)
	box("494662", -4, -66, .85, 119)
	p(IRON, [-22, -22, -16, -26, 16, -26, 22, -22, 22, 21, -22, 21])
	g("795753", "171322", [-20, -21, 20, -21, 20, 19, -20, 19])
	box("091225", -18, -18, 36, 35)
	l(Color(blue, .57), [-14, 13, -14, -14, 14, -14, 14, 13, -14, 13], .67)
	l("83849f", [-22, -22, 22, -22], 1.04)
	for x in [-18., 18.]:
		for y in [-18., 16.]:
			dot("99969b", x, y, .94)
	if connected and powered:
		glow(Vector2.ZERO, 29., Color("5dd5eb64"))
	draw_arc(V(0, 3), 5., 0., TAU, 21, blue, 2.4, true)
	l(blue, [-10, -4, -8, -7, -3, -8, 3, -8, 8, -7, 10, -4], 3.)
	for i in [-1, 1]:
		box(blue, 8 * i - 3, -5, 6, 4.8)
	draw_set_transform(Vector2.ZERO)


func _short() -> void:
	# Use the scene clock so the flash and smoke freeze under the pause card.
	var t := _age
	var power := (1. - smoothstep(.03, .26, t)) * (.15 if reduced else 1.)
	if power > 0.:
		glow(_fault, 92., Color(.36, .68, 1., .86 * power))
		glass_glint(_fault, 45., Color(.88, .97, 1., power))
		glow(V(_fault.x, 755), 73., Color(.57, .79, 1., .65 * power), .21)
	for i in 15:
		var u := t - i * .007
		if u < 0. or u >= .69:
			continue
		var v := Vector2.from_angle(3.54 + 2.67 * fposmod(.618 * i, 1.)) * (73. + (i * 23) % 79)
		var tip := _fault + v * u + V(0, u * u * 256.)
		if tip.y < 757.:
			var dir := (v + V(0, u * 512.)).normalized()
			var hue := Color("acdeff") if i % 3 == 1 else Color("ffc660")
			var a := 1. - smoothstep(.18, .69, u)
			draw_line(tip - dir * 3.7, tip, Color(hue, a), 1.12, true)
			glow(tip, 5., Color(hue, .74 * a))
	for i in 9:
		var life := (t - i * .17) / 1.6
		if life <= 0. or life > 1.:
			continue
		var drift := sin(i * 2.25 + life * 5.) * (2. + life * 6.)
		var at := _fault + V(drift - life * 26., -69. * life)
		var a := .44 * (1. - smoothstep(.06, 1., life))
		glow(at, 9. + 27. * life, Color(.37, .4, .51, a), 1.55)
