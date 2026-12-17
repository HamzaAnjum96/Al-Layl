extends "res://src/ink.gd"
## A single mains feed on the sidewalk. Both transformers trip the same
## cutout. The exchange on the far side of the lobby has its own line.
const BOX := Vector2(457, 715)
const BELL := Vector2(1380, 700)
const LINE := 2
const LINK := Rect2(470, 700, 11, 31)
const PLINTH := Rect2(436, 737, 80, 12)
const CONDUIT := [
	Rect2(447, 666, 90, 4), Rect2(482, 672, 55, 4), Rect2(447, 670, 5, 19), Rect2(482, 676, 5, 13)
]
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
	return BOX + V(37. * index, 0)


func lookup(point: Vector2) -> int:
	for i in LINE:
		var d := point - box_at(i)
		if absf(d.x) <= 15. and d.y >= -27. and d.y < 22.:
			return i
	if LINK.has_point(point):
		return 0
	for cable in CONDUIT:
		if cable.has_point(point):
			return 0
	var jack := (point - BELL).abs()
	if (jack.x <= 21. and jack.y <= 21.) or (jack.x <= 7. and jack.y <= 49.):
		return LINE
	return -1


func strike(point: Vector2) -> String:
	var id := lookup(point)
	if id < 0:
		if PLINTH.has_point(point) or Rect2(428, 702, 102, 47).has_point(point):
			return "stone"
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
	# Two cans on a cut stone sill. The cable loops belong to the iron frame,
	# not to the skyline behind it. The bus between the tanks is also live.
	# The low retaining wall closes off the river at pavement level.
	g("191a34", "0b1028", [429, 703, 530, 702, 530, 749, 429, 749])
	p("484363", [425, 703, 433, 699, 531, 699, 531, 704, 425, 705])
	l("9884ab", [426, 703, 520, 702], .83)
	box("39304a", 429, 722, 101, .85)
	box("101126", 439, 678, 3, 56)
	box("735c75", 439, 678, .62, 56)
	box("0e0c1e", 435, 675, 9, 5)
	l("947c96", [435, 676, 444, 676], .85)
	glow(V(489, 748), 74, Color("0a061ebe"), .17)
	g("181632", "0b0b1b", [440, 733, 518, 733, 516, 744, 436, 745])
	g("635067", "20192d", [436, 737, 516, 737, 516, 749, 436, 748])
	p("171325", [516, 737, 523, 733, 523, 744, 516, 749])
	l("a79aba", [436, 738, 495, 738, 515, 738], .82)
	box("201b30", 453, 740, 1.2, 8.)
	box("221a2b", 491, 740, 1.2, 8.)
	for j in 2:
		var y := 668. + j * 6.
		var x := 449. + j * 35.
		l(IRON, [x + 2, 691, x, y + 5, x + 5, y, 535, y], 3.9)
		l("957064", [x + 1, 691, x - .8, y + 5, x + 4, y - .9, 535, y - .9], 1.1)
		l("d18752", [519, y - 1, 534, y - 1], .62)
	for x in [474., 513., 529.]:
		box(IRON, x - 2, 665, 5., 13.)
		box("796479", x - 2., 666, 1.3, 11.)
		box("ffba71" if powered else "564d67", x - 2., 665, 4., 1.)
	for x in [462., 499.]:
		l("0a0817", [x, 690, x + 1, 683, x + 5, 675], 2.)
		l("494669", [x - .6, 690, x + .4, 683, x + 4.4, 675], .52)
	g("423650", IRON, [469, 700, 481, 700, 481, 731, 469, 731])
	for y in [702., 725.]:
		box("090a19", 467, y, 18., 5.)
		box("a06243", 467, y, 18., 2.6)
		box("e7ad82", 467, y, 18., .81)
	for i in LINE:
		draw_set_transform(box_at(i))
		_transformer()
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


func _transformer() -> void:
	var hot := "ffb968" if powered else "836473"
	for x in [-9., 9.]:
		box(IRON, x - 3., 17, 6., 5.)
		box("544059", x - 3., 20., 1.1, 2.)
	# Cylinder with a band of cool reflected sky and a copper edge on the
	# hotel side. Slender pressed fins end under the rolled lips.
	g("1c1f3b", "525e82", [-14, -17, -8, -17, -8, 18, -14, 17], 0)
	g("525e82", "14132c", [-8, -17, 3, -17, 3, 18, -8, 18], 0)
	g("14132c", "674156", [3, -17, 14, -17, 14, 17, 3, 18], 0)
	for x in [-13., -11., -8., -5., -2., 2., 6., 9., 12.]:
		p("080d24", [x, -11.8, x + 1.6, -10, x + 1.6, 12.7, x, 14])
		box("8288ae" if x < 0 else ("b27053" if powered else "483652"), x, -11.8, .56, 25.8)
		box("b4bbdc", x, -11.8, 1.17, .48)
	_lip(15.6, "797793", hot)
	g("78748b", "2d2749", [-15, -18, -10, -20, 9, -20, 15, -18, 7, -16, -7, -16])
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
	var brass := Color("ffcb64") if powered else Color("956646")
	p(brass, [-5, 3.8, 0., -5.2, 5, 3.8])
	p(IRON, [.1, -3, 1.56, -3, .18, -.47, 1.8, -.47, -1., 2.99, -.34, .44, -1.7, .44])
	for i in 2:
		box(brass, -3.82, 4.93 + i, 7.65 - i * 2, .51)
	if powered:
		glow(V(-7, -13), 14., Color("ff792d9b"))
		dot("ffad35", -7, -13, 1.58)
		dot("fff4b9", -7.19, -13.15, .86)
		glass_glint(V(-7, -13), 6., Color("ffd193a9"))
	else:
		dot(IRON, -7, -13, 1.5)
		l("100b20", [14, -8, 7, -5, 11, -3, 8, 3, 14, 1], 1.3)


func _exchange() -> void:
	# A wall-mounted call box. A separately fed ivory handset and rotary
	# dial read through the rain even when the hotel's circuit is down.
	draw_set_transform(BELL)
	var blue := JADE if connected else Color("554562")
	var metal := "cb8557" if powered else "635372"
	if not powered:
		blue = blue.lerp(Color("31385b"), .42)
	glow(Vector2.ZERO, 44, Color("060919bd"))
	for x in [-5., 3.]:
		box(IRON, x, -53, 4., 101.)
		box(metal, x + .3, -53, .92, 101.)
		for y in [-36., 33.]:
			box("211a31", x - .5, y, 5., 3.)
			box("8d7280", x - .5, y, 5., .87)
	p(IRON, [-22, -22, -16, -26, 16, -26, 22, -22, 22, 21, -22, 21])
	g(metal, "2c213a", [-21, -21, 21, -21, 21, 20, -21, 20])
	g("244057", "0c142e", [-18, -18, 18, -18, 18, 18, -18, 18])
	l(Color(blue, .51), [-15, 15, -15, -15, 15, -15, 15, 15, -15, 15], .78)
	p("170f24", [-21, -20, 21, -20, 18, -13, -18, -16])
	g("4c3150", metal, [-24, -21, -15, -27, 14, -27, 24, -21])
	l("ffd188" if powered else "706b94", [-24, -21, 24, -21], 1.)
	for x in [-19., 19.]:
		for y in [-18., 17.]:
			dot("cdb4ac", x, y, 1.)
	if connected:
		glow(V(0, 1), 27., Color("68c7df67" if powered else "598ad63c"))
	else:
		l("070a19", [-15, -9, -2, -2, -6, 4, 6, 15], 1.6)
		l("8d8fa3", [-14, -9, -1, -2, -5, 4], .44)
	draw_arc(V(.3, 3.8), 6.4, 0., TAU, 32, Color("080a1e"), 3.75, true)
	draw_arc(V(0, 3.2), 6., 0., TAU, 32, blue, 2.54, true)
	for i in 9:
		var pt := V(0, 3.2) + Vector2.from_angle(1.2 + i * .603) * 6.
		dot(IRON, pt.x, pt.y, .64)
	dot(metal, 0, 3.2, 2.65)
	dot("171225", 0, 3.2, 1.36)
	l("070b1e", [-10, -3, -8, -6, -3, -7, 3, -7, 8, -6, 10, -3], 5.)
	l(blue, [-10, -4, -8, -7, -3, -8, 3, -8, 8, -7, 10, -4], 3.65)
	for i in [-1, 1]:
		box(blue, 9.6 * i - 3, -5.25, 6, 4.83)
		box(metal, 9.6 * i - 3, -1.28, 6, 1.1)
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
