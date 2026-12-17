extends "res://src/batch/plane.gd"
## The Marlowe, seen straight across the street. The inset window strips,
## fan-patterned bronze spandrels, old tank and channel lettering are all
## retained triangular ink. Only a broken sign rebuilds the drawing.
const Stone = preload("res://missions/new_york/hotel.gdshader")
const SOOT := "09091a"
const NORTH := "666ca4"
var spills := PackedColorArray()
var blade_power := 1.
var marquee_power := 1.
var _lit := PackedColorArray()
var _dead := 0
var _scars := PackedVector2Array()
var _stone := ShaderMaterial.new()


func _init() -> void:
	_stone.shader = Stone
	material = _stone
	spills.resize(24)
	spills.fill(Color.BLACK)
	_lit.resize(24)
	_scars.resize(6)
	present(0., 0., -400., 15)


func reset() -> void:
	if _dead:
		_dead = 0
		blade_power = 1.
		marquee_power = 1.
		queue_redraw()


func strike(at: Vector2) -> String:
	var index := -1
	if absf(at.x - 331.) < 32. and absf(at.y - 388.) < 170.:
		index = floori((at.y - 218.) / 68.)
	elif Rect2(627, 679, 332, 32).has_point(at):
		index = 5
	if index < 0 or _dead & (1 << index):
		return ""
	_dead |= 1 << index
	_scars[index] = at
	if index == 5:
		marquee_power = 0.
	else:
		blade_power = 0. if (_dead & 31) == 31 else blade_power - .2
	queue_redraw()
	return "neon"


func present(t: float, flash: float, sweep: float, power_mask: int) -> void:
	for i in 24:
		_lit[i] = spills[i] if power_mask & (1 << (i / 6)) else Color.BLACK
	_stone.set_shader_parameter("lamps", _lit)
	_stone.set_shader_parameter("hand", sweep)
	_stone.set_shader_parameter("lightning", flash)
	_stone.set_shader_parameter("clock", t)
	_stone.set_shader_parameter("blade", blade_power)
	_stone.set_shader_parameter("marquee", marquee_power)


func _paint_plane() -> void:
	_roof()
	_wall()
	_lobby()
	_blade()
	for i in _scars.size():
		if _dead & (1 << i):
			_impact(_scars[i], i)


func _impact(at: Vector2, index: int) -> void:
	# Enamel flakes and broken glass show where the sign was punctured.
	for i in 5:
		var dir := Vector2.from_angle(i * TAU * .2 + .45 * sin(index * 3. + i))
		var tip := at + dir * (5. + 4. * sin(at.x + 2. * i))
		var joint := at.lerp(tip, .65) + dir.orthogonal() * .95
		l("392135", [at.x, at.y, joint.x, joint.y, tip.x, tip.y], 1.35)
		l("e5bad6a0", [joint.x, joint.y, tip.x, tip.y], .64)
	p("0b0815", [at.x - 2.4, at.y, at.x, at.y - 2., at.x + 2.4, at.y - .5, at.x + 1., at.y + 2.4, at.x - 2., at.y + 2.])
	l("ad7e78", [at.x + 1., at.y + 2.4, at.x - 2., at.y + 2.], .62)


func _roof() -> void:
	# Cedar tank on cross-braced iron legs.
	for x in [443., 520.]:
		p("0a0919", [x, 101, x + 7, 101, x + 11, 166, x - 4, 166])
		l("596191", [x + 7, 101, x + 11, 166], 1.4)
		l("0a0c21", [x, 119, 969 - x, 163], 4.)
	p("08091d", [422, 58, 544, 57, 542, 118, 528, 123, 455, 125, 425, 117])
	g("454269", "101027", [428, 56, 535, 56, 535, 116, 509, 121, 446, 119, 428, 114], 0)
	p("1f1831", [449, 68, 467, 70, 459, 119, 441, 117])
	g("322e54", "7077aa", [504, 67, 541, 57, 540, 115, 525, 121, 504, 120], 0)
	for i in 14:
		var x := 484. + 55. * sin((i - 7) * .2)
		l("0a0a1c85", [x, 61, x, 116], 1.)
	for y in [75., 87., 109., 117.]:
		l(SOOT, [424, y - 4, 450, y, 511, y + 1, 543, y - 4], 2.)
		l("727991", [517, y + 2, 542, y - 2])
	p("12122a", [415, 58, 477, 33, 483, 33, 553, 56, 528, 64, 455, 66, 415, 61])
	p("2f2b51", [465, 60, 483, 33, 506, 61])
	p("606498", [483, 33, 553, 56, 529, 60])
	l("b7ccf1", [482, 33, 552, 56], 1.4)
	p("060713", [415, 58, 455, 63, 530, 60, 553, 56, 538, 63, 526, 66, 450, 68, 415, 61])
	box(SOOT, 474, 28, 12, 8)
	box("797b9d", 475, 27, 12, 1.)
	for x in [539, 551]:
		l("121125", [x, 61, x, 136], 2.)
	for y in range(63, 135, 8):
		l("130f21", [539, y, 551, y], 2.)
	box("080719", 416, 119, 143, 6)
	l("8981a5", [412, 119, 561, 119])
	box("141631", 400, 145, 221, 24)
	for x in [407, 407 + 148, 1149]:
		box(SOOT, x, 126, 17, 41)
		box("312d4d", x + 12, 127, 4, 31)
		box("101122", x - 1, 123, 20, 5)
	# Stair enclosure and its antenna amid pitched cables.
	for x in [967, 1113]:
		for i in 2:
			var y := 58. + 11. * i
			l("0d1025", [x, y, x + 17, y - 5], 2)
			l("060919", [x + 8, y - 11, x + 9, 115], 2)
	p("080818", [964, 163, 964, 94, 1131, 94, 1141, 101, 1141, 167])
	p("322e50", [1131, 94, 1141, 101, 1141, 167, 1131, 165])
	box("13122d", 957, 89, 180, 6)
	box(NORTH, 958, 88, 180, 1.4)
	for x in [996, 1038, 1080]:
		box("161631", x - 5, 108, 36, 45)
		g("080921", "292246", [x, 114, x + 24, 114, x + 24, 154, x, 154])
		for i in 6:
			box("4d4260", x, 115 + i * 6, 24, 1.)
	l(SOOT, [1003, 121, 1066, 22, 1132, 148], 1.1)
	l(SOOT, [1033, 89, 1066, 32, 1090, 89], 2.4)
	l("141124", [1066, 11, 1066, 89], 3.)
	for y in [24, 31, 41]:
		l("111020", [1042, y + 3, 1086, y - 3], 2.)
	glow(V(1066, 13), 15., "ff3644b3")
	dot("ff7658", 1066, 13, 2)
	# The old marquee motif repeats in the tapered sun finial.
	p(
		"090a20",
		[
			581,
			171,
			581,
			133,
			631,
			133,
			631,
			106,
			691,
			106,
			691,
			81,
			738,
			81,
			738,
			60,
			846,
			60,
			846,
			81,
			899,
			81,
			899,
			106,
			957,
			106,
			957,
			133,
			992,
			133,
			992,
			176
		]
	)
	for dir in [-1., 1.]:
		for k in 4:
			var x: float = 792. + dir * [208., 161., 105., 54.][k]
			var y: float = [133., 106., 81., 60.][k]
			var v: float = x - dir * 51.
			g("2e284b", "0d0d23", [x, y, v, y, v, 172, x, 172])
			l("a3908c" if dir > 0 else "5d5981", [x, y, v, y], 2)
			l("575886", [x, y, x, 172], 2.4)
			for j in 5:
				var a: float = x - dir * (10. + j * 8.)
				g("292545", "14132d", [a - 2, y + 6, a + 2, y + 6, a + 2, 158, a - 2, 158], 0)
			l("46314a", [v + dir * 6, y, v + dir * 6, 162], 1.9)
	g("271c38", "58405b", [709, 150, 710, 112, 737, 110, 737, 81, 846, 81, 846, 110, 874, 112, 874, 150])
	for i in range(-8, 9):
		var x := 792. + i * 9.25
		var y := 68. + absf(i) * 6. - (5. if i % 2 == 0 else 0.)
		var base := 792. + i * 3.
		p("0e0e29", [base, 164, x - 4.1, y + 6, x, y - 2., x + 4.1, y + 6])
		g("dea866" if i % 2 == 0 else "967064", "4e2640", [x - 3, y + 6, x, y, x + 3, y + 6, base, 158])
	for i in 3:
		var y := 117. + i * 11.
		var w := 80. - i * 11.
		p("171129", [792 - w, y, 792 - w + 22, y - 1, 792, y + 17, 792 + w - 22, y - 1, 792 + w, y, 792, y + 42])
		l("ba7951", [792 - w, y, 792, y + 21, 792 + w, y], 2.)
	p("171126", [789, 52, 795, 52, 800, 121, 792, 147, 784, 121])
	p("a87a5b", [792, 45, 794, 60, 795, 118, 792, 134, 789, 118, 790, 60])
	l("fbd793", [792, 59, 792, 121], 1.3)
	glow(V(792, 130), 132., "fa9b332d", .69)


func _wall() -> void:
	# The paired wings recede under the cornice. Skip every third rib to
	# set the tall fluted piers apart from the thinner window surrounds.
	g("100e27", "28264a", [376, 160, 1207, 160, 1207, 764, 376, 764], 0)
	g("221329", "141229", [376, 169, 571, 169, 571, 651, 376, 651])
	p("101027", [375, 161, 385, 160, 385, 648, 378, 653])
	for c in 6:
		var x := 455. + 135. * c
		var hue := ["30203a", "1a1732", "201932", "1e1a32", "191832", "262142"][c] as String
		g(hue, "0b0a1c", [x - 61, 176, x + 61, 176, x + 61, 659, x - 61, 659])
		p("0b0b1d", [x - 58, 181, x + 58, 181, x + 58, 638, x - 58, 642])
		# Raking, hard-edged shadow from the next bay.
		p("01031681", [x - 67, 185, x + 35, 185, x - 56, 338, x - 67, 343])
		for r in 4:
			var y := 241. + 119. * r
			_opening(x, y, r, c)
	for i in 7:
		_pier(387.5 + i * 135., i % 2 == 0)
	for x in [383., 1200.]:
		box("171529", x - 4, 177, 8, 488)
		box(NORTH, x + 2, 182, 1.4, 464)
		box("33294c", x - 2, 178, 2., 465)
	box("06061b8a", 377, 168, 829, 14)
	g("292744", "101027", [366, 156, 1209, 156, 1209, 167, 366, 167])
	box("7977a5", 366, 156, 843, 2)
	box("624769", 375, 164, 833, 1)
	box("14142c", 369, 168, 838, 5)
	for i in 20:
		var x := 378. + i * 42.
		box("110e26", x, 165, 17, 7)
		box("3a3453", x, 165, 17, 1)
	# Three different parapet heights interrupt the horizon.
	for x in [643., 913.]:
		g("43344a", "0e0d20", [x - 27, 143, x + 59, 143, x + 72, 158, x - 42, 158])
		l("7f7485", [x - 26, 143, x + 59, 143, x + 72, 158], 1.5)
	p("201632", [652, 175, 673, 151, 911, 151, 934, 175])
	g("341c34", "1e142d", [673, 151, 911, 151, 908, 171, 674, 171])
	l("d29466", [652, 174, 673, 151, 911, 151, 934, 174], 2.)
	for i in 8:
		var x := 691. + 28 * i
		l("906049", [x - 6, 158, x, 165, x + 6, 158], 2)
	for x in [657., 792., 927.]:
		_capital(x, 143. if x == 792. else 161.)
	# I-beam anchors for the outer brackets and a hanging service cable.
	for y in [230, 446, 524]:
		l(SOOT, [333, y, 389, y - 19, 389, y + 7, 333, y + 7], 5)
		l("6a4054", [333, y, 389, y - 19], 1.4)
	l("060713", [322, 285, 333, 315, 345, 329, 359, 334, 373, 331, 381, 322, 396, 273], 3)
	l("753544", [323, 284, 339, 314, 348, 324, 359, 329, 374, 326, 385, 307, 397, 255], 1)


func _opening(x: float, y: float, row: int, col: int) -> void:
	# Recessed sandstone returns. Dark central aperture is replaced exactly
	# by the separate room instance. Keep the lintel off the moving sash.
	box("0d0c23", x - 57, y - 51, 114, 101)
	p("040318", [x - 56, y - 48, x + 58, y - 48, x + 54, y - 42, x - 54, y - 42])
	p("514465", [x - 57, y - 46, x - 54, y - 44, x - 54, y + 44, x - 57, y + 46])
	p("17142d", [x + 57, y - 46, x + 54, y - 44, x + 54, y + 44, x + 57, y + 46])
	box("19142f", x - 54, y - 44, 108, 88)
	box("47304b", x - 59, y - 50, 118, 3)
	box("100f24", x - 60, y - 49, 119, 2)
	box("110e24", x - 58, y + 44, 116, 16)
	g("322344", "15132f", [x - 54, y + 44, x + 54, y + 44, x + 61, y + 49, x - 61, y + 49])
	# Lamplight skims the stone, fading into the recessed ends.
	g("2e243e", "75596b", [x - 53, y + 44.6, x + 7, y + 44.6, x - 2, y + 46.4, x - 56, y + 46.4], 0)
	g("75596b", "2e243e", [x + 7, y + 44.6, x + 53, y + 44.6, x + 51, y + 46.4, x - 2, y + 46.4], 0)
	box("483854", x - 61, y + 48, 122, 1.6)
	p("17132c", [x - 61, y + 50, x + 61, y + 50, x + 58, y + 54, x - 58, y + 54])
	if row == 3:
		return
	var b := y + 54.
	box("161328", x - 57, b, 114, 15)
	l("443457", [x - 54, b + 2, x + 54, b + 2], 1.2)
	l("392946", [x - 54, b + 13, x + 54, b + 13], 1.3)
	if row * 6 + col in [0, 4, 9, 13, 17]:
		# Shallow, slightly misaligned air conditioner grilles.
		var a := x - 44. if col % 2 == 0 else x - 1.
		p("08081b", [a, b, a + 51, b, a + 51, b + 18, a - 8, b + 21])
		box("3d3a51", a, b - 2, 52, 17)
		box("91838a", a, b - 2, 52, 1.4)
		box("14122a", a + 2, b, 37, 12)
		for i in 4:
			box("47415a", a + 2, b + 1 + i * 3, 37, 1.1)
		box("14152d", a + 42, b, 8, 12)
		for i in 3:
			box("383853", a + 43 + i * 2, b, 1, 12)
		box("eb7257", a + 46, b + 1, 2., 1.2)
	else:
		for dir in [-1., 1.]:
			for i in 3:
				var a: float = x + dir * (i * 8 - 4)
				l("604059", [a, b + 11, a + 8 * dir, b + 6], 1.2)
			box("31233e", x + dir * 32 - 15, b + 5, 30, 5)
			box("15152c", x + dir * 32 - 15, b + 6, 29, 2)


func _pier(x: float, tall: bool) -> void:
	var w := 10. if tall else 7.
	g("312743", "14102c", [x - w, 173, x + w, 173, x + w, 650, x - w, 650])
	box("0b0b20b5", x - w - 4, 178, w * .8, 464)
	box("48476d", x + w - 2, 176, 2, 470)
	box("27223e", x - 2, 176, 3., 470)
	for i in range(-1, 2):
		box("121023", x + i * 4., 180, 1.5, 469)
	if tall:
		g("5a4360", "201937", [x - 3, 176, x + 3, 176, x + 3, 438, x - 3, 412])
		l("513957", [x + 4, 177, x + 4, 582], 1.3)
		for i in 4:
			var y := 178. + i * 119.
			p("573848", [x - w + 3, y, x + w - 2, y, x, y + 20])
			p("261728", [x - w + 3, y, x + w - 2, y, x, y + 9])
			box("6d4860", x - 6, y + 1, 12, 1.)
	else:
		box("1a1736", x - 4, 185, 5., 460)


func _capital(x: float, y: float) -> void:
	p(
		"211831",
		[
			x - 19,
			y,
			x + 19,
			y,
			x + 19,
			y + 12,
			x + 10,
			y + 25,
			x + 8,
			y + 55,
			x,
			y + 67,
			x - 8,
			y + 55,
			x - 10,
			y + 25,
			x - 19,
			y + 12
		]
	)
	p("5d3952", [x + 3, y, x + 17, y, x + 9, y + 19, x + 6, y + 54, x, y + 61])
	l("bd7855", [x - 18, y, x + 18, y], 2.4)
	for w in [13., 9., 5.]:
		l("bd7957", [x - w, y + 22 - w, x, y + 39 - w, x + w, y + 22 - w], 1.2)
	p("c9814e", [x, y + 17, x + 4, y + 27, x, y + 53, x - 4, y + 27])
	p("6b3650", [x, y + 17, x, y + 53, x - 4, y + 27])


# Single-stroke drawn lettering shared by the enamel sign and porte cochère.
# The O's clipped corners echo the building's stair-step profile.
const NEON := {
	"H": [[-18, -24, -18, 24], [18, -24, 18, 24], [-18, -1, 18, -1]],
	"O": [[-9, -25, 9, -25, 18, -17, 18, 17, 9, 25, -9, 25, -18, 17, -18, -17, -9, -25]],
	"T": [[-19, -24, 19, -24], [0, -24, 0, 24]],
	"E": [[17, -24, -16, -24, -16, 24, 18, 24], [-16, -2, 10, -2]],
	"L": [[-15, -24, -15, 24, 18, 24]],
	"M": [[-23, 24, -23, -25, 0, 3, 23, -25, 23, 24]],
	"A": [[-19, 24, 0, -25, 19, 24], [-12, 9, 12, 9]],
	"R": [[-16, 24, -16, -24, 9, -24, 16, -16, 16, -6, 9, 1, -16, 1], [-1, 1, 19, 24]],
	"W": [[-24, -24, -13, 24, 0, -2, 13, 24, 24, -24]],
}


func _letter(ch: String, at: Vector2, size: float, width: float, hue: String) -> void:
	for path in NEON[ch]:
		var a := pts(path)
		for i in a.size():
			a[i] = a[i] * size + at
		for i in range(1, a.size()):
			l(hue, [a[i - 1].x, a[i - 1].y, a[i].x, a[i].y], width)
		# Round opaque bends. Leave the translucent corona as a single
		# pass to avoid doubling its intensity at a corner.
		if hue.length() == 6:
			for v in a:
				var k := width * .486
				var d := k * .48
				p(
					hue,
					[
						v.x - d,
						v.y - k,
						v.x + d,
						v.y - k,
						v.x + k,
						v.y - d,
						v.x + k,
						v.y + d,
						v.x + d,
						v.y + k,
						v.x - d,
						v.y + k,
						v.x - k,
						v.y + d,
						v.x - k,
						v.y - d
					]
				)


func _blade() -> void:
	# Blackened side face on an enamel blade, braced into the masonry.
	p("090815", [369, 207, 385, 219, 385, 558, 365, 587, 327, 609, 302, 589, 284, 548, 284, 215, 330, 171])
	p("35142b", [369, 203, 380, 218, 380, 561, 369, 576])
	l("7d2b3d", [379, 219, 379, 554, 368, 572], 3.)
	for y in [245, 354, 456, 563]:
		p("120d22", [365, y - 9, 383, y, 382, y + 6, 365, y + 12])
		l("84415a", [372, y - 7, 383, y], 1.7)
	p(
		"732844",
		[
			283,
			219,
			295,
			205,
			295,
			194,
			306,
			194,
			331,
			169,
			356,
			194,
			367,
			194,
			367,
			205,
			377,
			216,
			377,
			558,
			367,
			568,
			367,
			581,
			354,
			581,
			331,
			604,
			306,
			581,
			296,
			581,
			296,
			568,
			283,
			558
		]
	)
	p(
		"1b102a",
		[
			286,
			219,
			297,
			207,
			297,
			197,
			307,
			197,
			331,
			173,
			355,
			197,
			365,
			197,
			365,
			207,
			374,
			218,
			374,
			557,
			364,
			566,
			364,
			578,
			353,
			578,
			331,
			600,
			307,
			578,
			298,
			578,
			298,
			567,
			286,
			557
		]
	)
	l("c06b6a", [283, 219, 295, 205, 295, 194, 306, 194, 331, 169, 356, 194, 367, 194, 367, 205, 377, 216], 2.4)
	p("42172a", [294, 228, 331, 186, 367, 224, 367, 549, 331, 589, 294, 549])
	box("210e20", 295, 223, 71, 329)
	for y in [220., 286., 354., 422., 490., 557.]:
		l("541429", [294, y, 368, y], 1.5)
		l("0f0919", [295, y + 1.5, 366, y + 1.5], 1.5)
		for x in [292, 369]:
			box("944147", x - 1, y - 1, 2, 2)
	for i in 5:
		_letter("HOTEL"[i], V(331, 252 + 68 * i), 1., 13., "0b0817")
		_letter("HOTEL"[i], V(331, 252 + 68 * i), 1., 7., "542438")
	if blade_power > 0.:
		glow(V(327, 374), 160.0, Color(1., .012, .043, .39 * blade_power), 2.5)
		for x in [289., 372.]:
			l("f33a45", [x, 223, x, 549], 3.7)
			l("ffac7a", [x, 223, x, 549], 1.25)
		for dir in [-1., 1.]:
			var y: float = 386. + dir * 166.
			l("e52737", [290, y, 306, y + dir * 17, 355, y + dir * 17, 371, y], 3.)
			l("ff8653", [290, y, 306, y + dir * 17, 355, y + dir * 17, 371, y], 1.)
			l("ff7841", [316, y + dir * 18, 331, y + dir * 32, 345, y + dir * 18], 2.)
			glow(V(331, y + dir * 28.), 38., "ff24328c")
	for i in 5:
		var at := V(331., 252. + 68. * i)
		if _dead & (1 << i):
			continue
		glow(at, 87., "ff071caa", 1.18)
		for j in 2:
			glow(at + V((2 * j - 1) * 25., 0.), 91., "ff302859")
	for i in 5:
		if _dead & (1 << i):
			continue
		var at := V(331., 252. + 68. * i)
		_letter("HOTEL"[i], at, 1., 16., "fe28384b")
		_letter("HOTEL"[i], at, 1., 10., "ff2336")
		_letter("HOTEL"[i], at, 1., 6., "ff624a")
		_letter("HOTEL"[i], at, 1., 3.35, "fff0b7")
	for x in [301., 360.]:
		for i in 27:
			if _dead & (1 << mini(4, floori(i / 5.4))):
				continue
			var y := 226. + i * 12.5
			box("ff403c", x - 1.2, y - 1.2, 2.4, 2.4)
			box("ffd47a", x - .6, y - .6, 1.2, 1.2)


func _lobby() -> void:
	box("0a091a", 376, 646, 831, 120)
	# Marble plinths and amber lancets on both sides of the portico.
	for x in [458., 586., 998., 1126.]:
		p("222039", [x - 64, 669, x + 53, 669, x + 62, 718, x + 62, 767, x - 61, 767])
		p("18152b", [x - 50, 674, x + 61, 674, x + 27, 761, x - 57, 761])
		arch("08081e", x, 678, 95, 82)
		arch("9d4050", x, 682, 79, 78, Color("33182e"))
		arch("ffc16b", x, 684, 73, 76, Color("6b2630"))
		p("944043", [x - 36, 721, x + 24, 700, x + 35, 723, x - 36, 743])
		p(
			"30162f",
			[
				x - 36,
				730,
				x - 20,
				727,
				x - 16,
				734,
				x - 11,
				732,
				x - 8,
				724,
				x + 4,
				725,
				x + 6,
				735,
				x + 36,
				737,
				x + 36,
				755,
				x - 36,
				755
			]
		)
		for k in range(-2, 3):
			box("2b1428", x + 15 * k - 2, 706 if abs(k) == 2 else 694, 4, 62)
		box("33162b", x - 38, 715, 76, 4)
		box("0e0d21", x - 57, 750, 114, 17)
		box("63314a", x - 51, 750, 102, 2)
		# Clipped canvas awning and fringe.
		g("2a1832", "642235", [x - 35, 677, x + 35, 677, x + 52, 711, x - 52, 711])
		for i in range(-2, 3):
			p("391429", [x + i * 14 - 6, 678, x + i * 14 + 3, 678, x + i * 21 + 5, 710, x + i * 21 - 9, 710])
		box("231328", x - 52, 709, 104, 7)
		box("bb6554", x - 52, 709, 104, 1.6)
		for d in [-56, 56]:
			box("140f25", x + d - 6, 671, 12, 90)
			box("5d425f", x + d + 2, 684, 2, 66)
		glow(V(x, 742), 54., "ff9f5136", 1.3)
	# Recessed revolving lobby door.
	box("131023", 640, 664, 305, 102)
	g("ffc776", "ff6634", [679, 695, 909, 695, 909, 767, 679, 767])
	for x in [686., 723., 760., 823., 860., 897.]:
		g("7a3545", "34172d", [x - 14, 715, x + 14, 715, x + 14, 764, x - 14, 764])
		p("de8344", [x - 14, 716, x + 13, 716, x - 14, 733])
		box("2a1324", x - 16, 714, 4, 52)
		box("391830", x - 16, 748, 32, 3)
	for x in [678., 735., 847., 908.]:
		box("180d23", x - 7, 687, 14, 81)
		box("a8694a", x - 7, 719, 2, 43)
		box("ffb960", x + 5, 719, 2, 43)
	p("563144", [788, 713, 824, 726, 824, 766, 788, 762])
	p("db8445", [791, 721, 820, 731, 820, 759, 791, 756])
	box("34142b", 787, 718, 6, 44)
	box("ffdb8e", 787, 728, 2., 32)
	for i in 3:
		box("4e2942", 687 - i * 9, 756 + 4 * i, 212 + 18 * i, 4)
		box("c6785a", 687 - i * 9, 756 + 4 * i, 212 + 18 * i, 1)
	# A three-tier illuminated canopy with its underslung marquee lights.
	p("060818", [600, 677, 978, 677, 978, 703, 935, 721, 650, 721, 600, 703])
	g("c47d50", "693339", [617, 701, 968, 701, 926, 718, 658, 718])
	for i in 26:
		box("ffdf88", 633 + 12.5 * i, 709, 3.5, 2.5)
	box("311e3a", 602, 677, 380, 28)
	box("211937", 613, 673, 358, 37)
	g("15152d", "0a1424", [622, 670, 962, 670, 962, 710, 622, 710])
	box("b89068", 622, 670, 340, 2)
	box("887457", 622, 706, 340, 2)
	for i in 3:
		box("9a674e", 596 + i * 5, 683 + 7 * i, 39, 3)
		box("9a674e", 950 - i * 5, 683 + 7 * i, 39, 3)
	if marquee_power > 0.:
		glow(V(792, 692), 277., "16dccc83", .32)
		glow(V(792, 692), 178., "3cddf559", .21)
		l("42dfc8", [613, 675, 970, 675], 1.8)
		l("42dfc8", [613, 707, 970, 707], 1.5)
		for i in 3:
			box("77ffd4", 596 + i * 5, 683 + 7 * i, 39, 1.5)
			box("77ffd4", 950 - i * 5, 683 + 7 * i, 39, 1.5)
	for i in 7:
		var at := V(792. + (i - 3) * 42., 691.)
		_letter("MARLOWE"[i], at, .442, 4., "0e2930")
		if marquee_power > 0.:
			_letter("MARLOWE"[i], at, .442, 5., "51ffbe75")
			_letter("MARLOWE"[i], at, .442, 2.35, "bbfff2")
