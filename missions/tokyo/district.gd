extends "res://src/batch/plane.gd"
## The three neighbours share a street, but take their colour from different signs.
const INK := "0b0c23"
const STEEL := "354163"
const MAHOGANY := "471a31"
const GOODS := preload("res://missions/tokyo/district_goods.gd")
const METAL := [
	Rect2(608, 416, 400, 51),
	Rect2(92, 354, 452, 48),
	Rect2(-43, 549, 156, 100),
	Rect2(78, 306, 30, 349),
	Rect2(-330, 247, 335, 408)
]
var _steam: ShaderMaterial
var _goods := GOODS.new()


func _ready() -> void:
	material = ShaderMaterial.new()
	material.shader = preload("res://missions/tokyo/district.gdshader")
	add_child(_goods)
	var plume := Polygon2D.new()
	plume.polygon = pts([-160, 0, 50, 0, 50, -160, -160, -160])
	plume.position = V(349, 502)
	plume.scale = V(.71, .85)
	_steam = ShaderMaterial.new()
	_steam.shader = preload("res://missions/new_york/street_steam.gdshader")
	_steam.set_shader_parameter("lamp", 1.)
	plume.material = _steam
	add_child(plume)


func present(t: float, power: Vector3) -> void:
	material.set_shader_parameter("clock", t)
	material.set_shader_parameter("power", power)
	_steam.set_shader_parameter("clock", t)


func reset() -> void:
	_goods.reset()


func strike(at: Vector2) -> String:
	var kind := _goods.strike(at)
	if not kind.is_empty():
		return kind
	if Rect2(151, 405, 324, 46).has_point(at):
		return "paper"
	for hull in METAL:
		if hull.has_point(at):
			return "metal"
	if Rect2(115, 235, 411, 420).has_point(at):
		return "wood"
	return ""


func _paint_plane() -> void:
	_alley()
	_parlour()
	_kitchen()


func _grad(lo: String, hi: String, x: float, y: float, w: float, h: float, axis := 1) -> void:
	g(lo, hi, [x, y, x + w, y, x + w, y + h, x, y + h], axis)


func _flute(x: float, y: float, h: float) -> void:
	box(INK, x, y, 23, h)
	_grad("242643", "8f4169", x, y, 13, h)
	_grad("77426a", "1b1538", x + 13, y, 6, h, 0)
	box("0d0d2d99", x + 2, y, 2, h)
	box("fd8ab095", x + 6, y, 1, h)
	box("fb65906b", x + 11, y, 1, h)
	for a in [y + 16, y + h - 24]:
		_grad("664468", "141532", x - 3, a, 25, 12)
		box("ff9fbf72", x - 3, a, 18, 1)


func _alley() -> void:
	# A commuter bike parked at the end of a narrow service street.
	# Keep this frame in indigo; the shop is the first source of hot colour.
	_grad("171735", "384977", -330, 290, 464, 365)
	_grad("191736", "412154", 5, 330, 63, 287)
	for j in 4:
		var y := 364 + j * 54
		box("171630", 16, y, 49, 34)
		_grad("39638a", "19254e", 18, y + 3, 44, 28)
		box("1f1833", 49, y + 3, 3, 28)
		box("1f1833", 28, y + 3, 3, 28)
		box("68bcd0", 20, y + 4, 23, 1)
	glow(V(30, 562), 81, "108ad48c", 1.92)
	box("241f50", 11, 441, 41, 14)
	box("5abce4", 12, 444, 37, 2)
	glow(V(29, 446), 34, "309affae", .34)
	p("12335d", [2, 598, 45, 598, 76, 654, -4, 654])
	for i in 6:
		box("3384ad", 11 - i * 2, 602 + i * 9, 26 + i * 5, .9)
	p("141330", [57, 344, 115, 294, 115, 654, 57, 602])
	for j in 9:
		l("363257", [58, 357 + j * 29, 115, 310 + j * 39], 1.3)
	_grad("0f1028", "352747", 79, 308, 57, 347, 0)
	box("334d74", 81, 313, 5, 307)
	box("175087", 81, 482, 1, 144)
	box("080b24", 92, 335, 9, 308)
	box("6d5784", 93, 338, 1, 289)
	for j in [356, 481, 531, 607]:
		box("231632", 89, j, 16, 7)
		box("664368", 90, j, 13, 1)
	l("080b25", [80, 346, 102, 324, 131, 324], 4.)
	# The closed shutter and weather-stained frame continue past 16:9.
	_grad("171830", "090b25", -330, 247, 324, 408)
	box("35375c", -330, 248, 308, 3)
	box("0b0d27", -330, 256, 313, 12)
	box("211d42", -312, 282, 275, 127)
	for j in 6:
		box("151933", -307, 288 + j * 19, 269, 15)
		box("3c3263", -307, 288 + j * 19, 269, 1)
	for i in 3:
		var x := -278 + 78 * i
		box("0f122f", x, 279, 8, 136)
		box("364261", x, 280, 1, 136)
	_grad("344069", "121830", -320, 422, 270, 228)
	for j in 16:
		box("070d2c99", -320, 423 + j * 14, 270, 2)
		box("9988c740", -320, 425 + j * 14, 270, 1)
	p("070b248c", [-319, 422, -52, 422, -50, 499, -152, 444, -319, 444])
	box("111132", -329, 409, 294, 21)
	box("415080", -329, 409, 292, 2)
	box("596087", -316, 417, 271, .8)
	box("3577ad", -237, 429, 124, 5)
	box("6ea6be", -229, 429, 102, 2)
	glow(V(-176, 434), 118, "356ec58a", .55)
	# A shuttered workshop, vent pipes dropping to two plinths.
	for x in [-304, -70]:
		box("171737", x, 431, 8, 208)
		box("534873", x, 431, 1, 151)
		for j in [459, 523, 602]:
			box("131431", x - 3, j, 14, 6)
			box("344071", x - 3, j, 14, 1)
	box("0a1028", -184, 576, 103, 79)
	box("171e44", -177, 579, 90, 67)
	for j in 7:
		box("0c183b", -177, 588 + 8 * j, 89, 4)
	box("090e26", -292, 618, 102, 37)
	box("11162d", -305, 644, 226, 11)
	l("181731", [-65, 483, -142, 483, -142, 533], 8.)
	l("535880", [-65, 480, -146, 480, -146, 533], 1.5)
	_cooler(-180, 513)
	_cooler(-288, 563)
	# Concrete utility mast with opposing ceramic insulators.
	_grad("0d1026", "302b50", -21, 177, 22, 478, 0)
	box("11162d", -20, 177, 10, 478)
	box("6687ac", -3, 177, 1, 478)
	box("0a0f24", -56, 206, 92, 7)
	box("6082a4", -56, 206, 92, 1)
	l("111124", [-37, 212, -9, 239], 3)
	l("111124", [20, 212, -9, 239], 3)
	for i in 4:
		var x := -47 + i * 24
		box("090c22", x - 3, 191, 6, 16)
		for j in 3:
			box("383960", x - 6, 192 + j * 4, 12, 2)
			box("5e80aa", x - 6, 192 + j * 4, 12, .6)
	for i in 5:
		box("070c20", -25, 216 + i * 90, 32, 9)
		box(STEEL, -25, 216 + i * 90, 32, 1)
	for k in 4:
		var line := PackedVector2Array()
		for i in 27:
			var t := i / 26.
			line.append(
				V(27 - 24 * k + t * (168 + 82 * k), 193 + 41 * t + (34 + k * 7) * sin(t * PI))
			)
		stroke(line, paint(INK), 1.5 + k * .36)
		var cable := PackedVector2Array()
		for i in 17:
			var t := i / 16.
			cable.append(V(-48 + 24 * k - 380 * t, 193 - 75 * t + (31 + k * 14) * sin(t * PI)))
		stroke(cable, paint("0c0f25"), 1.9 + k * .41)
	_meter()
	_bike()


func _cooler(x: int, y: int) -> void:
	box(INK, x - 4, y - 3, 106, 72)
	box("4a6087", x - 4, y - 3, 104, 3)
	_grad("3e5175", "161731", x, y, 96, 64)
	dot("141734", x + 35, y + 32, 29)
	dot("374567", x + 35, y + 32, 23)
	for k in 4:
		var a := Vector2.from_angle(TAU * k / 4.)
		var centre := V(x + 35, y + 32)
		var b := centre + a * 15. + a.orthogonal() * 10.
		var c := centre + a * 21. - a.orthogonal() * 5.
		p("1b223e", [centre.x, centre.y, b.x, b.y, c.x, c.y])
	for k in 12:
		box("334267", x + 4, y + 10 + 4 * k, 62, 1)
	dot("161832", x + 35, y + 32, 6)
	box("263258", x + 70, y + 5, 22, 52)
	box("566289", x + 73, y + 7, 15, 4)
	box("98646a", x + 73, y + 13, 9, 1)
	for k in 5:
		box("12132c", x + 74, y + 28 + k * 4, 14, 2)


func _meter() -> void:
	for i in 3:
		var x := -50 + i * 8
		l("14162e", [x, 362, x, 392, x + 12, 404, x + 12, 441], 4.)
		l("455579", [x + 1, 362, x + 1, 392, x + 13, 404, x + 13, 441], .8)
	box("080b25", -76, 291, 69, 81)
	_grad("394869", "191a3a", -72, 295, 62, 70)
	box("476b90", -72, 295, 62, 2)
	box("131329", -64, 305, 46, 28)
	dot("373b5c", -49, 318, 12)
	dot("686080", -49, 318, 9)
	box("1b2145", -55, 315, 12, 4)
	for i in 5:
		box("1d1834", -64, 338 + i * 4, 30, 2)
	box("0b0d25", -26, 338, 4, 13)
	box("161632", -33, 448, 39, 62)
	_grad("374f77", "1c2148", -29, 451, 32, 54)
	for i in 3:
		box("0b1232", -25, 459 + 12 * i, 24, 7)
	box("8e4668", -23, 495, 7, 5)
	box("303b6d", 1, 421, 17, 32)
	box("85a8c7", 4, 426, 11, 1)
	box("85a8c7", 4, 438, 11, 1)
	box("85a8c7", 4, 442, 11, 1)


func _bike() -> void:
	for x in [-11, 82]:
		var wheel := PackedVector2Array()
		for i in 43:
			var pt := V(x, 616) + Vector2.from_angle(i * PI / 21.) * 29.
			wheel.append(pt)
			if i % 3 == 0:
				l("14182a", [x, 616, pt.x, pt.y], .8)
		stroke(wheel, paint("070919"), 6.)
		stroke(wheel, paint("684761"), .93)
		var fender := PackedVector2Array()
		for i in 16:
			fender.append(V(x, 616) + Vector2.from_angle(-2.79 + i * .149) * 34.)
		stroke(fender, paint("0a0d26"), 4.)
		stroke(fender, paint("ce693f" if x > 0 else "527496"), 1.)
	for path in [
		[-11, 616, 18, 572, 33, 618, -11, 616],
		[32, 616, 71, 577, 83, 616],
		[16, 580, 70, 577, 67, 563, 74, 552, 87, 552],
		[14, 563, 19, 581],
		[-34, 579, 3, 579, 16, 585],
		[-34, 579, -11, 616]
	]:
		stroke(pts(path), paint("08091e"), 4.4)
		stroke(pts(path), paint("78455b"), .93)
	l("ff9f5d", [71, 581, 79, 606], 1.1)
	dot(INK, 34, 616, 10)
	dot("463151", 34, 616, 6)
	l("0c0e21", [29, 604, 42, 629, 52, 629], 2.)
	p("0e0c1c", [2, 563, 5, 558, 13, 557, 25, 561, 28, 565, 17, 566, 14, 570, 6, 570])
	l("5667a1", [5, 558, 13, 557, 25, 561], 1.)
	box(INK, 76, 550, 13, 6)
	p("0e0d2092", [74, 556, 107, 556, 102, 578, 79, 578])
	for i in 6:
		l("100e22", [74 + i * 6, 556, 79 + i * 5, 578], .93)
	l("150d21", [74, 556, 107, 556, 102, 578, 79, 578, 74, 556], 2.)
	l("ef8553", [76, 555, 106, 555], .89)


func _parlour() -> void:
	_grad("141430", "301634", 542, 132, 521, 523)
	# Sign bracket and its service conduit run into the kiosk side wall.
	_grad("121830", "20214a", 1054, 414, 124, 198)
	box("3a679d", 1056, 415, 121, 1)
	for i in 3:
		box("0c1536", 1088 + i * 15, 415, 7, 60)
		box("195d8b", 1089 + i * 15, 418, 1, 54)
	box("0d0e25", 1058, 459, 128, 10)
	box("516291", 1059, 459, 121, 1)
	_grad("161938", "2c1136", 565, 148, 477, 269)
	for i in 16:
		var y := 154 + i * 16
		box("080826ab", 570, y, 471, 1)
		box("87476d42", 570, y + 1, 471, .55)
		for j in 11:
			var x := 570 + (i % 2) * 20.5 + j * 41
			box("0d0c2791", x, y, 1, 16)
			box("bf5b7732", x + 1, y + 1, .7, 14)
	# Scalloped crown and a little rain gutter.
	_grad("474671", "12152d", 528, 128, 542, 14)
	box("f796bd6f", 530, 128, 500, 2)
	box(INK, 534, 142, 533, 6)
	box("6b3565", 534, 148, 530, 3)
	for i in 25:
		var x := 562 + i * 19
		p("121128", [x, 140, x + 13, 140, x + 9, 150, x + 5, 150])
		box("bd739741", x + 3, 141, 7, 1)
	box("a1577c", 550, 134, 492, .82)
	for x in [548, 1034]:
		_flute(x, 149, 261)
		for j in [161, 392]:
			for i in 3:
				var b: int = x - 4 + i * 8
				p("664776", [b, j, b + 6, j, b + 3, j + 14 + i % 2 * 5])
				l("d6839b", [b, j, b + 3, j + 13], .7)
	# Recessed double-height shopfront. Reflected tubes die in the shadows.
	_grad("11102b", "3f284f", 530, 410, 539, 245)
	for x in [549, 570, 1019, 1040]:
		_flute(x, 417, 224)
	box("ed729b", 532, 410, 512, 2)
	box(INK, 605, 453, 411, 193)
	_grad("571846", "190f29", 620, 466, 384, 158)
	p("a93460", [621, 468, 1001, 468, 937, 491, 683, 491])
	for i in 4:
		var x := 653 + i * 95
		p("ffba9e", [x, 476, x + 38, 476, x + 34, 481, x + 6, 481])
		p("ff85a2", [x + 8, 483, x + 32, 483, x + 29, 487, x + 11, 487])
		l("431231", [x - 23, 476, x - 7, 487], 1.4)
	# A bank of mechanical reel games on each side, receding to a central aisle.
	for j in 2:
		for i in 3:
			_slot(619 + i * 43 + j * 256, i + 2 * j)
	_door()
	for j in 2:
		var x := 618 + 256 * j
		_grad("ff6c8b22", "0b0c2765", x, 469, 129, 152)
		g("eb7da53f", "ffbbd204", [x, 535, x + 83, 468, x + 127, 468, x + 127, 508, x, 610])
		p("ffc8ea1e", [x + 5, 618, x + 128, 517, x + 128, 524, x + 12, 618])
		for b in [x, x + 129]:
			box(INK, b - 3, 462, 8, 171)
			box("ff849e", b - 1, 485, 1, 126)
		box("ed7ba56b", x, 572, 128, 2)
		box("ff5086be", x, 577, 128, 1)
		box("150d28", x, 620, 130, 27)
		_grad("823454", "100f29", x, 623, 130, 12)
		box("da4979", x, 623, 130, 2)
		glow(V(x + 53, 516), 107, "ec216a3c", 1.25)
	_grad("844365", "171633", 526, 644, 530, 11)
	box("d15c96", 588, 644, 409, 1)
	# Projecting canopy, dark face and three tubes under its eave.
	g("231332", "9a284c", [603, 440, 1012, 440, 989, 472, 629, 472])
	for j in 3:
		box("ffe9be", 631 + 122 * j, 462, 106, 4)
		glow(V(684 + 122 * j, 463), 95, "ff4c84b0", .35)
	p(INK, [605, 435, 624, 416, 992, 416, 1010, 435, 1010, 452, 605, 452])
	g("9a3159", "2e183d", [605, 435, 624, 416, 992, 416, 1010, 435])
	for j in 16:
		l("1d1036", [633 + 23 * j, 416, 621 + j * 25, 435], 1)
		l("ff87a69a", [636 + 23 * j, 416, 624 + j * 25, 435], .8)
	_grad("653257", "21132c", 606, 435, 404, 13)
	box("fe95a2", 606, 435, 404, 1)
	box("eb427a", 606, 447, 404, 2)
	box("ffbfd2", 631, 416, 357, 1)
	for i in 31:
		var x := 613 + i * 13
		p("fc909891", [x, 441, x + 3, 439, x + 6, 441, x + 3, 443])
	glow(V(781, 461), 195, "fb2f6246", .31)


func _door() -> void:
	_grad("b72c58", "ffae5f", 751, 473, 121, 167)
	p("671846", [751, 483, 781, 508, 781, 606, 751, 636])
	p("561237", [872, 483, 844, 508, 844, 606, 872, 636])
	for i in 4:
		var a := 752 + i * 7
		var b := 871 - i * 7
		var h := 129 - i * 13
		var y := 498 + i * 5
		_grad("ff7467", "290f2d", a, y, 4, h)
		_grad("ff7467", "290f2d", b - 4, y, 4, h)
		box("ffbe9b", a, y + 5, 2, 6)
		box("ffbe9b", b - 4, y + 5, 2, 6)
		box("ffbe9b", a, y + 16, 2, 13)
		box("ffbe9b", b - 4, y + 16, 2, 13)
		box("ff8353", a, y + 40, 1, 47)
		box("ff8353", b - 4, y + 40, 1, 47)
	p("f98b63", [751, 638, 781, 604, 844, 604, 872, 638])
	p("ffd182", [788, 630, 801, 602, 818, 602, 833, 636])
	g("792145", "ee845a", [781, 531, 791, 513, 833, 513, 844, 531])
	for i in 6:
		var x := 785 + i * 9
		_grad("6b1a42", "a33249", x, 536, 6, 69)
		p("d85a44", [x - 1, 536, x + 3, 531, x + 7, 536])
		box("ffca8a", x, 542, 4, 18)
		box("561740", x, 551, 4, 2)
		box("b94137", x, 541, 4, 6)
		box("ff972b", x, 570, 5, 2)
		box("641543", x, 595, 6, 5)
	glow(V(810, 564), 84, "ffce676e", 1.34)
	g("dd668921", "64377166", [752, 495, 871, 495, 871, 603, 752, 603])
	p("fff5eb35", [752, 511, 815, 468, 837, 468, 752, 531])
	box("270d32", 749, 490, 123, 7)
	box("ff9b78", 749, 492, 123, 1)
	box("2e0f33", 808, 494, 6, 144)
	box("fb785c", 808, 494, 1, 135)
	for x in [801, 818]:
		box("be5c48", x - 2, 544, 5, 37)
		box("431336", x, 541, 4, 37)
		box("ff9656", x, 541, 1, 37)
	box("2a102e", 749, 632, 123, 7)
	box("ffb98d", 749, 638, 123, 1)
	_grad("fc8165", "452044", 750, 639, 123, 6)


func _slot(x: int, i: int) -> void:
	var gold := i % 3 == 1
	var lamp := "ffd98a" if gold else "ff8abb"
	var frame := "ec7044" if gold else "e7347b"
	_grad("381131", "190e2d", x, 486, 41, 138)
	p(
		frame,
		[
			x,
			500,
			x + 7,
			490,
			x + 13,
			490,
			x + 20,
			485,
			x + 27,
			490,
			x + 34,
			490,
			x + 41,
			500,
			x + 41,
			551,
			x,
			551
		]
	)
	_grad("6a1447", "220f33", x + 3, 501, 35, 49)
	for j in 3:
		var b := x + 7 + 9 * j
		p(lamp, [b, 495, b + 3, 493 - 4 * (j % 2), b + 7, 495, b + 3, 499])
		box("c44469", b, 514, 8, 11)
		box("ffedc7", b, 516, 8, 6)
		if (i + j) % 3:
			p("fb2958", [b + 2, 517, b + 6, 517, b + 4, 521, b + 2, 521, b + 4, 518, b + 2, 518])
		else:
			p("95305c", [b + 1, 519, b + 4, 516, b + 7, 519, b + 4, 522])
		box(lamp, b, 541, 5, 2)
		box("d33f61", b, 506, 6, 2)
	box(lamp, x + 6, 512, 27, 1)
	box(frame, x + 6, 527, 27, 1)
	p("8f2653", [x, 551, x + 41, 551, x + 38, 558, x + 3, 558])
	box(lamp, x + 3, 556, 34, 2)
	_grad(frame, "331335", x + 6, 564, 28, 35)
	box("2c0c2c", x + 9, 565, 22, 4)
	box("250e2f", x + 1, 603, 41, 2)
	for b in [x + 1, x + 38]:
		box(lamp, b, 505, 2, 29)
		box("ffe7d2", b, 511 + i * 5, 1, 6)


func _kitchen() -> void:
	_grad("351532", "170f27", 115, 240, 414, 415)
	_grad("36172e", "24132c", 133, 259, 383, 106)
	for k in 26:
		box("170e2b", 132 + 15 * k, 263, 3, 96)
		box("864031", 136 + 15 * k, 263, 1, 81)
	box("16122a", 100, 234, 436, 26)
	_grad("686692", "221934", 106, 232, 425, 9)
	box("bea1be", 109, 232, 409, 1)
	for j in 27:
		_grad("662e42", "160f23", 117 + j * 15, 246, 8, 13)
	box("944256", 114, 258, 405, 2)
	box("0d0a1b91", 115, 260, 410, 7)
	for x in [138, 502]:
		_grad("cf5d3c", "462136", x, 262, 6, 101, 0)
		box("ff8147", x, 269, 1, 53)
	# Warm backsplash receding behind the service counter.
	_grad("c43826", "ffca66", 159, 393, 319, 158)
	for i in 7:
		box("9e472d65", 164, 430 + i * 16, 288, 1)
	for i in 15:
		box("9e472d65", 166 + i * 20, 428, 1, 101)
	glow(V(290, 470), 192, "fff198d8", .79)
	p("9b322372", [148, 402, 193, 431, 193, 525, 149, 525])
	p("b83f295b", [366, 435, 390, 414, 390, 525, 366, 525])
	_grad("ffce52", "8f2026", 400, 432, 82, 208)
	_grad("fff485", "f78228", 408, 456, 59, 141)
	p("be4e2a6d", [412, 560, 468, 484, 468, 510, 412, 590])
	p("be4e2a87", [412, 590, 468, 535, 468, 588])
	for k in 5:
		box(MAHOGANY, 404 + k * 16, 451, 3, 167)
		box("ff8233", 403 + k * 16, 463, 1, 121)
	for y in [472, 525, 585]:
		box("6c2625", 402, y, 72, 4)
		box("fc7631", 402, y, 63, .8)
	_grad("63222a", "30132c", 401, 590, 78, 46)
	for i in 8:
		box("29112a", 404 + i * 9, 593, 2, 39)
		box("ad4225", 406 + i * 9, 593, 1, 39)
	for x in [126, 380, 478]:
		_grad("23112a", "81332c", x, 385, 22, 255, 0)
		box("160f22", x, 462, 4, 171)
		box("ee7a32", x + 19, 397, 2, 221)
		box(MAHOGANY, x + 14, 475, 1, 112)
		_grad("8b403c", "0e0f23", x - 2, 612, 26, 25)
		box("e07745", x - 2, 612, 26, 1)
	box("351428", 389, 464, 7, 75)
	box("fbaa57", 391, 470, 2, 34)
	box("ec7452", 391, 519, 2, 12)
	box("531934", 410, 545, 5, 27)
	box("ffd173", 410, 546, 1, 23)
	box("60202c", 408, 544, 10, 4)
	box("431530", 408, 571, 10, 4)
	# Long beams keep the lanterns, paper panels and lacquerware connected.
	_grad("a53422", "381127", 150, 544, 230, 96)
	for j in 15:
		box("401425", 158 + j * 15, 544, 3, 89)
		box("ed69387d", 161 + j * 15, 544, 1, 73)
		box("1f102664", 164 + j * 15, 551, 1, 43 + j % 4 * 5)
	box("150d23", 150, 618, 241, 20)
	g("210a23bd", "270e2300", [147, 542, 384, 542, 370, 574, 148, 574])
	_grad("39132b", "9d3524", 143, 525, 244, 16)
	box("ffdd71", 144, 525, 242, 3)
	box("501122", 143, 541, 244, 5)
	box("f9622c", 155, 541, 223, 1)
	p("faac4388", [145, 532, 303, 531, 280, 532, 345, 534])
	for x in [162, 223, 300, 364]:
		p(MAHOGANY, [x, 544, x + 10, 544, x + 8, 565, x + 2, 573])
		l("e67730", [x + 1, 546, x + 3, 568], .75)
	box("1d1129", 120, 638, 405, 17)
	_grad("c65639", "2d162a", 133, 638, 373, 11)
	box("ff9e52", 172, 638, 279, 1)
	box("f4914b", 392, 638, 90, 4)
	box("ffeb9a", 404, 638, 66, 1)
	_utensils()
	for x in [195, 270, 344]:
		_stool(x)
	_curtain()
	_tiles()


func _curtain() -> void:
	# Send the cloth separately. UV.x tags these vertices as wind-sensitive
	# so the seams, cut-outs and crest move with the same tiny draft.
	_flush()
	for j in 7:
		var x := 152 + j * 46
		var y := 447 + (j * 7) % 10
		g("280b23", "bb2427", [x, 394, x + 46, 394, x + 43, y, x + 2, y + 2])
		p("460e2696", [x + 2, 396, x + 13, 396, x + 4, y + 2])
		p("5110279d", [x + 35, 396, x + 43, 396, x + 37, y])
		l("fd9a53", [x + 5, y - 4, x + 42, y - 5], .7)
		l("fd9a53", [x + 5, y - 1, x + 42, y - 2], .8)
		l("ce5d38", [x + 44, 409, x + 43, y - 4], .8)
		if j % 2:
			# Sun and waves, printed in aged cream ink.
			dot("e88548", x + 22, 425, 8)
			for k in 3:
				p(
					"e88548",
					[
						x + 9,
						430 + k * 3,
						x + 20,
						426 + k * 3,
						x + 32,
						429 + k * 3,
						x + 20,
						428 + k * 3
					]
				)
			box("952832", x + 10, 427, 23, 1)
		else:
			p("e378462e", [x + 2, 410, x + 25, 410, x + 14, 443, x + 2, 446])
	var flags := PackedVector2Array()
	flags.resize(_xy.size())
	flags.fill(V(2., 0.))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tri, _xy, _tints, flags)
	_xy.clear()
	_tints.clear()
	_tri.clear()


func _tiles() -> void:
	g("471932", "130e29", [111, 354, 521, 354, 542, 391, 94, 391])
	for j in 29:
		var x := 115 + j * 14
		var b := x + (j - 14) * 1.05
		g("9c463e", "1f1129", [x, 354, x + 10, 354, b + 11, 390, b, 390], 0)
		l("f07945", [x + 2, 355, b + 2, 379], .75)
		p("3d192c", [b, 384, b + 11, 384, b + 11, 391, b + 9, 394, b + 2, 394, b, 390])
		l("b33c2c", [b + 2, 392, b + 9, 392], 1)
		l("291327", [x + (b - x) * .41, 369, x + (b - x) * .41 + 9, 369], .8)
	box("391126", 109, 351, 415, 6)
	box("fe7440", 117, 351, 396, 1)
	_grad("8b3632", "261126", 96, 394, 445, 11)
	box("fe9655", 108, 394, 425, .8)
	box("ff9a31", 156, 403, 329, 2)
	glow(V(285, 404), 176, "ff581c70", .32)
	for x in [129, 508]:
		p(INK, [x - 8, 399, x + 8, 399, x + 5, 412, x - 5, 412])
		box("7f3631", x - 4, 402, 8, 2)
	# A red lacquer menu board on the right post.
	box("2c132c", 499, 464, 25, 116)
	_grad("f3ac5c", "9d3931", 501, 467, 21, 110)
	box("702332", 503, 470, 17, 102)
	for j in 3:
		var y := 476 + j * 31
		p("f2944c", [505, y + 6, 518, y + 6, 515, y + 11, 508, y + 11])
		box("ffdf8e", 507, y + 4, 9, 1)
		for k in 3:
			box("ee8f50", 506, y + 14 + k * 2, 11 - k, 1)


func _stool(x: int) -> void:
	p("1c1027", [x - 17, 640, x - 9, 635, x + 10, 635, x + 17, 640])
	box("271027", x - 5, 596, 11, 42)
	box("902726", x - 4, 602, 2, 29)
	box("ff7830", x + 3, 601, 2, 32)
	box("1d1025", x - 13, 619, 26, 3)
	box("ee7235", x - 12, 619, 23, 1)
	p(INK, [x - 19, 586, x + 19, 586, x + 16, 601, x - 16, 601])
	_grad("f86331", "74162a", x - 18, 585, 36, 11)
	box("ffd061", x - 16, 585, 32, 2)
	p("2d122a99", [x + 10, 587, x + 18, 587, x + 16, 596, x + 8, 596])
	box("ffb14c", x - 13, 589, 5, 1)
	box("ff722d", x - 14, 597, 27, .7)


func _utensils() -> void:
	# Tiny wooden price slips, a rail of tools and steaming stock.
	box("78251f", 187, 451, 183, 5)
	box("d97937", 188, 455, 177, 1)
	for i in 6:
		var x := 203 + i * 14
		var y := 480 + i % 3 * 4
		box("9f391f8a", x + 4, 455, 12, y - 452)
		box("fff2a2", x, 452, 11, y - 452)
		box("e47435", x + 3, 457, 5, 2)
		box("9d4627", x + 4, 460, 3, 5 + i % 3)
		box("9d4627", x + 3, y - 5, 5, 1)
		box("9d4627", x + 3, y - 3, 2, 1)
	for i in 3:
		var x := 310 + i * 18
		var y := 473 + (i + 1) % 3 * 5
		l("8a291f", [x + 2, 452, x, y], 1.35)
		dot("902e23", x, y, 5)
		l("ffb04a", [x - 2, y - 2, x - 1, y + 2], 1)
	for j in 3:
		var y := 511 + j * 4
		p("4f1926", [269, y, 295, y, 286, y + 8, 277, y + 8])
		box("ffd776", 268, y, 27, 1.3)
	for i in 5:
		l("602121", [300 + i * 3, 497 + i % 2 * 3, 304 + i, 522], 1.4)
	box("511629", 299, 510, 14, 15)
	box("bb4123", 302, 512, 3, 11)
	box("722225", 187, 506, 17, 19)
	box("39132b", 185, 504, 20, 4)
	box("9a3627", 191, 501, 7, 3)
	box("ffc35a", 187, 505, 13, 1)
	_grad("42202c", "ed8b35", 328, 502, 41, 23, 0)
	box("41162a", 325, 502, 47, 3)
	box("ffd278", 332, 506, 4, 16)
	box("671d27", 361, 505, 7, 19)
	box("ffb449", 366, 506, 1, 13)
	box("ffec89", 327, 502, 27, 1)
	for x in [322, 366]:
		box("461626", x, 509, 8, 3)
		box("b34926", x, 509, 8, 1)
