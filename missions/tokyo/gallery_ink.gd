extends "res://src/batch/plane.gd"
## The old izakaya, stair court and landing ironwork. All points are in
## stage space so the light on the steps also reaches the front balusters.
const INK := "090c25"
const BLUE := "536da6"
const NIGHT := "171934"
const BRASS := "e99a58"
const STEPS := [
	[Vector2(613, 758), Vector2(855, 557), 23],
	[Vector2(855, 557), Vector2(677, 470), 12],
	[Vector2(677, 470), Vector2(855, 390), 12],
	[Vector2(855, 390), Vector2(677, 301), 12],
	[Vector2(677, 301), Vector2(855, 211), 12],
	[Vector2(530, 492), Vector2(551, 492), 0],
	[Vector2(551, 492), Vector2(677, 470), 0],
	[Vector2(855, 557), Vector2(917, 557), 0],
	[Vector2(855, 390), Vector2(917, 390), 0],
	[Vector2(855, 211), Vector2(917, 211), 0]
]
const LAMPS := [Vector2(651, 276), Vector2(660, 393), Vector2(679, 615), Vector2(813, 483)]
# Rect, number of glazed leaves, illumination and treatment.
const SCREENS := [
	[Rect2(674, 150, 57, 40), 2, 1, 1],
	[Rect2(806, 130, 76, 77), 3, 2, 0],
	[Rect2(559, 259, 51, 69), 3, 2, 0],
	[Rect2(552, 356, 68, 51), 2, 0, 1],
	[Rect2(697, 225, 58, 74), 2, 0, 0],
	[Rect2(818, 322, 68, 63), 2, 1, 1],
	[Rect2(696, 363, 69, 101), 3, 1, 0],
	[Rect2(552, 534, 52, 80), 3, 1, 1],
	[Rect2(638, 535, 34, 56), 1, 2, 0],
	[Rect2(857, 464, 35, 89), 1, 2, 0],
	[Rect2(725, 643, 69, 109), 3, 0, 0]
]
var foreground := false
var _rng := RandomNumberGenerator.new()


func _paint_plane() -> void:
	_rng.seed = 417358
	if foreground:
		for piece in STEPS:
			_rail(piece[0], piece[1], piece[2])
		# Cast footplate and wet curb underneath the first riser.
		box("0a0b20", 601, 762, 38, 9)
		box("374064", 601, 762, 38, 2.)
		box("8d7d85", 604, 762, 31, .83)
		p("0a08237d", [604, 770, 642, 769, 678, 778, 617, 774])
		return
	_court()
	_houses()
	_paving()
	_hardware()
	_pots()
	for piece in STEPS:
		_stairs(piece[0], piece[1], piece[2])


func _strip(top: String, bottom: String, x: float, y: float, w: float, h: float, axis := 1) -> void:
	g(top, bottom, [x, y, x + w, y, x + w, y + h, x, y + h], axis)


func _court() -> void:
	# A step behind the tavern, a succession of side walls catches sky.
	for i in 3:
		var x := 494 + i * 18
		var y := 369 - i * 40
		var base := 731 + i * 14
		_strip("222951", "141634", x, y, 42, base - y)
		_strip("433662", "2b2448", x + 3, y, 9, base - y)
		box("141938", x - 3, y, 40, 4)
		box(BLUE, x - 3, y, 40, 1)
		for j in 4:
			var h := y + 9 + j * 89
			box("090e2b", x + 2, h, 13, 47)
			_strip("815673", "ffad65" if (i + j) % 2 else "794267", x + 3, h + 3, 10, 42)
			box("12152b", x + 3, h + 12, 11, 2)
			box("141633", x + 3, h + 26, 11, 2)
			box("141633", x - 1, h + 46, 19, 5)
			box("f6a078", x + 2, h + 46, 13, 1)
	# Small side roofs show undercuts at different heights along the alley.
	for y in [403, 521, 634]:
		p("161932", [489, y + 22, 554, y - 12, 578, y - 8, 489, y + 30])
		l("647dbe", [489, y + 21, 554, y - 13], 1.)
		l("a04750", [490, y + 27, 554, y - 5], 1.5)
		for i in range(5):
			var x := 494 + i * 9
			l("090e2b", [x, y + 27 - i * 4.6, x, y + 38 - i * 4.6], 2.)
	_strip("322044", "10132c", 520, 650, 38, 105)
	for i in 6:
		var x := 521 + i * 6
		box(INK, x, 645, 2.4, 106)
		box("5b3151", x + 1, 647, .75, 103)


func _houses() -> void:
	# The recessed centre bay is plaster over battens, interrupted by oak beams.
	_strip("191832", "322038", 642, 128, 289, 632)
	_strip("0e0f29", "2a213b", 638, 146, 161, 606, 0)
	for i in 4:
		var x := 656 + i * 66
		box("130f2580", x, 152, 13, 586)
		box("38273b", x + 2, 152, 1.3, 586)
	for i in range(146, 760, 20):
		box("08082048", 645, i, 270, .95)
		box("93738b18", 645, i + 1, 270, .6)
	for i in 13:
		var y := 163 + i * 46
		var x := 655 + _rng.randf_range(0., 167.)
		box("9084a010", x, y, 19, 12)
		box("15122538", x + 30, y + 8, 33, 4)
	# Vertical water stains and old scarf joints in the exposed cedar.
	for i in 12:
		var x := 673 + i * 9
		var y := 224 + i % 5 * 22
		_strip("4c26413c", "22112e10", x, y, 7, 310, 0)
		for j in 3:
			var top := y + j * 89 + sin(x + j) * 17.
			box("09092367", x, top, 1.2, 68)
			p("a96b681f", [x + 1, top, x + 3, top + 13, x + 1, top + 62])
			box("955e5531", x + 4, top + 34, .57, 31)
			box("09091c63", x + .4, top + 2, 8.5, 1.)
	# The back of each flight throws a contact shadow up the plasterwork.
	for segment in STEPS:
		var a: Vector2 = segment[0] + V(15, 12)
		var b: Vector2 = segment[1] + V(15, 12)
		if a.x < 600. or a.y > 710.:
			continue
		g("05061eac", "09082110", [a.x, a.y, b.x, b.y, b.x, b.y + 57, a.x, a.y + 57])
		for j in 8:
			var s := a.lerp(b, float(j) / 8.)
			l("07072069", [s.x, s.y, s.x + 3, s.y - 29], 2.)
	for y in [214, 398, 566]:
		_strip("090920da", "0c0a2400", 659, y, 259, 55)
		box("170f27", 671, y, 242, 8)
		box("744254", 689, y, 201, 1)
	# The two visible facets of the left-hand inn catch different light.
	_strip("192045", "0e1029", 536, 226, 84, 534)
	_strip("3b2c49", "171832", 617, 225, 52, 535, 0)
	_strip("141327", "191731", 795, 116, 132, 644)
	_strip("131330", "352443", 779, 121, 23, 637, 0)
	for x in range(542, 614, 7):
		box("090e257e", x, 230, 2, 517)
		box("6c6b9266", x + 1, 236, .66, 510)
	for x in range(800, 902, 9):
		box("754e572d", x, 124, 1, 628)
		box("090a275b", x + 2, 124, 2, 628)
	for j in range(232, 735, 14):
		l("0808206b", [619, j + 3, 667, j - 2], .79)
		l("68567547", [619, j + 4, 667, j - 1], .64)
	for y in [335, 494, 641]:
		box("100d25", 532, y, 136, 10)
		box("9e6c66", 539, y, 80, 1.3)
		g("0b0a23c0", "0b0a2300", [536, y + 9, 667, y + 9, 667, y + 46, 536, y + 46])
	for x in [538, 616, 661, 768, 796, 898]:
		var y := 226 if x < 640 else 127
		_strip("141326", "32203c", x, y, 11, 758 - y, 0)
		box("111029", x + 8, y, 3, 758 - y)
		box("605376", x + 2, y, 1.2, 754 - y)
		for h in [240, 406, 543, 701]:
			box("06071e", x - 1, h, 14, 7)
			box("66506a", x - 1, h, 14, 1.1)
	_strip("070a23", "221733", 811, 578, 112, 178, 0)
	for i in range(815, 918, 6):
		box("583144", i, 582, .7, 171)
	for cell in SCREENS:
		_screen(cell[0], cell[1], cell[2], cell[3])
	_roof(638, 808, 133, 39)
	_roof(527, 683, 231, 43)
	_roof(774, 925, 107, 28)
	_roof(543, 637, 343, 11)
	_roof(720, 812, 636, 15)


func _roof(x: float, right: float, y: float, h: float) -> void:
	var count := roundi((right - x) / 10.)
	var w := (right - x) / count
	var top := y - h
	var slant := h * .42
	box("11122c", x + 6, y - 6, right - x - 9, 18)
	_strip("060824ed", "100d2800", x + 9, y + 12, right - x - 14, 19)
	p("1d2242", [x, y, x + slant, top, right - slant, top, right, y])
	if h > 30.:
		for side in [x + slant, right - slant]:
			var dir := -1 if side < x + (right - x) * .5 else 1
			p(
				"10142b",
				[
					side,
					top + 2,
					side + dir * 12,
					top,
					side + dir * 16,
					top - 9,
					side + dir * 6,
					top - 5,
					side,
					top - 5
				]
			)
			l("83a2e6", [side, top - 5, side + dir * 15, top - 8], 1.1)
			dot("2a3665", side + dir * 8, top - 5, 3.3)
			dot("8698bc", side + dir * 9, top - 6, 1.25)
	l("090c23", [x + slant - 7, top, right - slant + 6, top], 6.)
	l("7486c0", [x + slant - 7, top - 2.7, right - slant + 6, top - 2.7], 1.2)
	for i in count:
		var u := float(i) / count
		var a := x + w * i
		var b := x + slant + u * (right - x - slant * 2.)
		var c := b + (right - x - slant * 2.) / count
		var z := y - minf(26., h * .54) * pow(u - .5, 2.)
		g("293262", "0c1027", [a, z, b, top + 2, c, top + 2, a + w, z])
		l("0a0c28", [a, z, b, top + 2], 2.9)
		l("39497b", [a + 1.35, z, b + 1.35, top + 2], .7)
		if i % 3 == 1:
			l("576ca1", [a + 1, z - 3, lerpf(a, b, .58) + 2, lerpf(z, top, .58)], .83)
		if h > 30:
			for j in range(1, 4):
				var u1 := .24 * j
				var sx := lerpf(a, b, u1)
				var sy := lerpf(z, top + 2, u1)
				var ex := lerpf(a + w, c, u1)
				l("080e2a", [sx, sy, ex, sy], 1.1)
				l("566395", [sx, sy + .7, sx + 1.7, sy + .7], .62)
		box("211831", a - 1, z + 3, 7, y + 11 - z)
		box("42223a", a + 1, z + 5, 2, y + 8 - z)
		box("62304a", a - 1, y + 10, 7, 1.3)
		box(INK, a, z - 2, w, 7.)
		box(BLUE, a, z - 2, w, 1.4)
		dot("363e6d", a, z, 3.3)
		dot("121531", a + .6, z + .7, 2.3)
		if sin(a * .28) > .27:
			l("a0b7e7", [a - 1, z - 2, a + .6, z - 2.3], .72)
	l("080a21", [x + 2, y + 5, right - 1, y + 5], 3.)
	l("644764", [x + 2, y + 4, right - 1, y + 4], .84)
	l("08091e", [x + 4, y - 4, x + slant - 4, top - 5], 5.6)
	l("6c82c9", [x + 1, y - 5, x + slant - 6, top - 6], 1.4)


func _screen(rect: Rect2, leaves: int, light: int, slats: int) -> void:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	box("0c0b1c", x - 6, y - 6, w + 12, h + 12)
	_strip("644254", "322235", x - 6, y - 5, w + 12, 3)
	box("4d3239", x - 4, y - 2, 3, h + 4)
	g(
		"6a3e43",
		"211328",
		[x + w + 1, y - 3, x + w + 4, y - 5, x + w + 4, y + h + 4, x + w + 1, y + h]
	)
	var top: String = ["080a20", "622736", "c75d30"][light]
	var floor_glow: String = ["293065", "f08944", "ffd16b"][light]
	_strip(top, floor_glow, x, y, w, h)
	if light > 0:
		p(
			"ffcf6d46",
			[x + w, y + h * .15, x + w, y + h * .7, x + w * .63, y + h, x + w * .2, y + h]
		)
		_strip("160e25a7", "30072300", x, y, w, h * .42)
		_strip("43162398", "320c2100", x, y, w * .23, h, 0)
		_strip("320c2100", "43162376", x + w * .81, y, w * .19, h, 0)
		_strip("46132700", "46132797", x, y + h * .74, w, h * .26)
		if x == 696 or x == 806:
			# Painted bamboo on the two large paper screens.
			for j in 3:
				var u := x + 8. + j * 8.
				var base := y + h - 1
				var len := h * (.36 + .11 * (j % 2))
				var dx := 7. * (j - 1)
				p("59152773", [u - 1.9, base, u + dx, y + h - len, u + 1.2, base])
				for i in 4:
					var branch := V(u + dx * (1. - i * .112), base - len + i * len * .112)
					var bud := branch + V(6. - 12. * (i % 2), -5)
					l("6a1f2172", [branch.x, branch.y, bud.x, bud.y], .8)
					for k in 3:
						var tip := bud + V(8. - 6. * k, 5. - k * 2. + sin(k + i) * 3.)
						p(
							"4c152964",
							[
								bud.x,
								bud.y,
								tip.x,
								tip.y,
								lerpf(bud.x, tip.x, .5) + 1.79,
								bud.y - 1.9
							]
						)
	else:
		p("39599a66", [x, y + h * .32, x + w * .65, y, x + w, y, x, y + h * .82])
	if slats > 0:
		for j in range(0, int(h), 5):
			box("1a122b", x, y + j, w, 2.65)
			box("a8604d" if light else "27325f", x, y + j, w, .69)
	else:
		for j in range(1, 7):
			box("190c218f", x, y + h * j / 7., w, 1.1)
		for j in leaves:
			box("17092489", x + (j + .5) * w / leaves, y, 1.1, h)
	for j in range(leaves + 1):
		var p0 := x + j * w / leaves
		box("230e20", p0 - 1.9, y, 3.8, h)
		box("ba6541" if light > 0 else "444169", p0 + .95, y, .83, h)
	box(INK, x - 6, y + h, w + 12, 8)
	box(BRASS if light > 0 else BLUE, x - 5, y + h, w + 10, 1.1)
	if light > 0:
		glow(rect.get_center(), w * 1.22, "ff763246" if light == 1 else "ff933253", h / w)


func _paving() -> void:
	_strip("150f27", "1d2548", 528, 752, 385, 12)
	box("676991", 528, 753, 388, 1.2)
	for j in 21:
		var x := _rng.randf_range(535, 910)
		box("516c9f7e", x, 755 + _rng.randf() * 8, _rng.randf_range(8, 27), .56)
	p("d6946767", [614, 751, 666, 751, 711, 763, 640, 763])
	p("280f26", [549, 648, 606, 648, 606, 753, 549, 753])
	for x in range(554, 607, 6):
		box("0e0c1d", x, 650, 3, 103)
		box("663344", x + 1, 658, .85, 93)
	# Removable storm shutters are stacked vertically beside a small gate.
	for i in 2:
		var x := 643 + i * 39
		_strip("111329", "30345b", x, 655, 35, 98, 0)
		for y in range(657, 751, 5):
			box("0d0d23", x, y, 35, 2)
			box("a28fad55", x, y + 2, 32, .71)
		box("060822", x + 4, 685, 21, 7)
		box("816867", x + 6, 685, 18, .87)
	box("08091e", 609, 748, 112, 10)
	box("73596a", 609, 748, 112, 1.2)
	box("171c36", 609, 753, 112, 2.7)
	for i in 4:
		box("07091e", 536 + i * 21, 755, 17, 6)
		box("525786", 541 + i * 21, 755, 11, .7)


func _hardware() -> void:
	for x in [532, 624, 789]:
		var y := 241 if x < 650 else 116
		_strip("362d4b", "090b21", x, y, 6, 747 - y, 0)
		box("68688b", x + .7, y, .89, 746 - y)
		for i in range(y + 13, 732, 85):
			box("0d0921", x - 2, i, 10, 6)
			box("656080", x - 2, i, 10, 1.1)
	# A pair of faded enamel housings, isolation valves, drain and cables.
	for j in 2:
		var x := 615 + j * 24
		_strip("171633", "282a4a", x, 363, 19, 35, 0)
		box("0b0b22", x + 2, 369, 14, 9)
		box("0b0c23", x + 4, 380, 9, 3)
		box("4a4161", x, 363, 20, 1.5)
		l("111023", [x + 7, 398, x + 7, 411], 3.)
		l("211830", [x + 2, 412, x + 10, 412], 3.)
		for h in range(388, 394, 2):
			box("0d0c24", x + 2, h, 12, 1.)
	# Roofline aerials, rusted brackets, phone wires.
	for x in [556, 565]:
		l(INK, [x, 208, x, 151], 2.7)
		l("6079a6", [x - .6, 205, x - .6, 151], .6)
	for i in 3:
		l(INK, [543, 151 + i * 10, 580, 151 + i * 10], 2.5)
		l("737eaa", [543, 150 + i * 10, 577, 150 + i * 10], .7)
	for i in 4:
		var prev := V(524, 351 + i * 5)
		for j in range(1, 11):
			var f := j * .1
			var s := V(524 + 242 * f, 351 + i * 5 - f * 136 + sin(PI * f) * (21 - i * 2))
			l("0a0b2499", [prev.x, prev.y, s.x, s.y], 1.3)
			prev = s
	for x in [676, 847]:
		var y := 271 if x < 700 else 173
		_strip("0e0b20", "443048", x - 8, y, 10, 746 - y, 0)
		box("140d23", x - 8, y, 3, 746 - y)
		box("90574a", x + 1, y, 1, 746 - y)
		for k in [312, 485, 591, 704]:
			box("0a0b21", x - 9, k, 13, 12)
			box("8b605d", x - 9, k, 13, 1.3)
			box("4c425d", x - 8, k + 4, 2.2, 4)
	for j in 3:
		var y: int = [211, 390, 557][j]
		p("0a0a22", [849, y + 8, 904, y + 8, 851, y + 51])
		l("583a46", [850, y + 48, 902, y + 8], 1.4)
		box(INK, 860, y + 14, 40, 8)
		l("100d24", [810, y + 12, 845, y + 45], 5.2)
		l("93614b", [810, y + 10, 846, y + 43], .86)
	for y in [304, 470]:
		for x in [628, 678]:
			box("05061b", x - 4, y - 6, 8, 17)
			box("634657", x - 3, y - 6, 5, 1.3)
			dot("ae755b", x, y + 3, 1.2)
		l("100d24", [675, y + 8, 716, y + 47], 5.)
		l("734b55", [675, y + 10, 716, y + 49], 1.)
		box(INK, 619, y + 4, 71, 11)
		box("9d6a59", 619, y + 4, 69, 1.1)
		l("090a24", [625, y + 13, 660, y + 50], 4.5)


func _pots() -> void:
	# Two boards under the upper planters and a steel saddle for the lower one.
	box("0e0b1f", 669, 564, 50, 6)
	box("865561", 669, 564, 50, 1)
	box("18162c", 835, 555, 33, 6)
	box("976454", 836, 555, 32, 1.1)
	l("161026", [676, 587, 701, 570], 3.)
	l("885653", [676, 585, 701, 568], .81)
	for item in [
		V(623, 307), V(635, 469), V(689, 565), V(601, 751), V(814, 750), V(843, 559), V(537, 753)
	]:
		var x: float = item.x
		var y: float = item.y
		# Tall slender canes and fewer broad leaves make a distinct silhouette
		# against the lightbox, even before the scope comes up.
		var size := 15. + 6. * (.5 + .5 * sin(x))
		if x == 601:
			size = 24.
		if x == 843:
			size = 13.
		var w := size * .54
		box(INK, x - 16, y - 5, 33, 6)
		var base := V(x, y - size + 1)
		for i in 5:
			var side := (i - 2) * .5
			var rise := size * (2.46 - side * side + sin(i * .7 + x) * .29)
			var color := "354d3a" if i % 2 else "22383c"
			var edge := "90934a" if i % 2 else "637944"
			if x < 600 or x > 800:
				color = "1d3942"
				edge = "478176"
			var branch := base + V(3. * side, 0)
			for j in 5:
				var t := (j + 1) * .2
				var tip := base + V(side * size * (.2 + t * t * .76), -rise * t)
				l("384132", [branch.x, branch.y, tip.x, tip.y], 1.29 - .12 * j)
				l(edge, [branch.x, branch.y, branch.x + 1.3, branch.y], .62)
				branch = tip
				if j == 0:
					continue
				var a := (j % 2) * 2. - 1.
				var scale := size * _rng.randf_range(.47, .76)
				var arc := V((a + .3 * side) * scale, -.43 * scale)
				if j == 4:
					arc *= .83
					arc.y *= 1.66
				var end := branch + arc
				var mid := branch.lerp(end, .48) + V(0, -2.2)
				var side_leaf := arc.orthogonal().normalized() * 2.26 * signf(a)
				var hi := mid + side_leaf
				var lo := mid - side_leaf
				g(edge, color, [branch.x, branch.y, hi.x, hi.y, end.x, end.y, mid.x, mid.y])
				g(color, "0c1124", [branch.x, branch.y, mid.x, mid.y, end.x, end.y, lo.x, lo.y])
				if j > 2 and i % 2:
					l("d8c779b9", [mid.x, mid.y, end.x, end.y], .49)
		# Glazed earthenware. The foot, lip and waist reflect in different bands.
		var t := y - size
		g("733436", "17142f", [x - w, t, x + w, t, x + w * .61, y, x - w * .61, y], 0)
		p("28162daa", [x - w, t + 2, x + w, t + 2, x + w * .84, t + 7, x - w * .68, t + 4])
		p(
			"ce754782",
			[x - w * .81, t + 4, x - w * .56, t + 4, x - w * .41, y - 2, x - w * .6, y - 2]
		)
		_strip("a75946", "401c30", x - w - 1, t, w * 2 + 2, 3.6)
		box("d79d72", x - w - 1, t, w * .91, 1.1)
		box("322039", x - w * .65, y - 1, w * 1.3, 2.)
		box("bc6959", x - w * .71, y - 2, w * .68, .66)


func _stairs(a: Vector2, b: Vector2, n: int) -> void:
	# A few pixels of the far balustrade are visible behind the stringer.
	var back := V(-6, -3)
	var u := a + back
	var v := b + back
	if n > 0:
		l("201329", [u.x, u.y - 34, v.x, v.y - 34], 2.6)
		l("4f3648", [u.x, u.y - 35.1, v.x, v.y - 35.1], .7)
		l("996250", [u.x, u.y - 35, a.x, a.y - 35], 1.3)
		l("996250", [v.x, v.y - 35, b.x, b.y - 35], 1.3)
		for j in range(n + 1):
			var z := u.lerp(v, float(j) / n)
			l("160f25", [z.x, z.y, z.x, z.y - 34], 1.)
	# Wet top plane and the dark, projecting nose of each wooden tread.
	p("0b0b20", [u.x, u.y, v.x, v.y, b.x, b.y + 13, a.x, a.y + 13])
	if n > 0:
		for j in n:
			var q := a.lerp(b, float(j) / n)
			var f := a.lerp(b, float(j + 1) / n)
			var lo := minf(q.x, f.x)
			var w := absf(q.x - f.x)
			var y := lerpf(q.y, f.y, .46)
			var warm := sin(lo * .034 + y * .026) > .13
			_strip("0b081f", "2d2033", lo - 2, y, w + 4, 11)
			# Each tread projects past the darker riser.
			p("5c4452", [lo - 4, y - 4, lo + w - 3, y - 4, lo + w + 1, y, lo - 1, y])
			l("896479", [lo - 2, y - 3, lo + w - 3, y - 3], .63)
			box("6e4149" if warm else "483853", lo - 1, y - .3, w + 2, 2.)
			l("d68b5d" if warm else "7883a8", [lo - 1, y - 1, lo + w, y - 1], .79)
			if warm:
				l("ffcb83", [lo + 1, y - 1, lo + w * .37, y - 1], .91)
			l("150d22", [lo, y + 5, lo + w, y + 5], 1.)
	else:
		l("523247", [a.x, a.y, b.x, b.y], 4.)
		l("f7aa71", [a.x, a.y - 1.9, b.x, b.y - 1.9], 1.15)
	g("34213d", "100f28", [a.x, a.y + 3, b.x, b.y + 3, b.x, b.y + 14, a.x, a.y + 14], 0)
	l("724857", [a.x, a.y + 4, b.x, b.y + 4], 2.)
	l("060923", [a.x, a.y + 12, b.x, b.y + 12], 4.)
	l("51334a", [a.x, a.y + 14, b.x, b.y + 14], .85)
	if n > 0:
		for j in range(1, n, 3):
			var z := a.lerp(b, (j + .5) / n)
			dot("100c21", z.x, z.y + 8, 1.74)
			dot("a05c47", z.x - .5, z.y + 7.55, .6)


func _rail(a: Vector2, b: Vector2, n: int) -> void:
	var count := roundi(absf(b.x - a.x) / 9.8)
	var side := (b - a).normalized().orthogonal()
	for i in range(count + 1):
		var s := a.lerp(b, float(i) / count)
		if i % 5 == 0 or i == count:
			box("090820", s.x - 2.3, s.y - 37, 4.5, 47)
			box("775059", s.x + 1, s.y - 37, .95, 46)
			_strip("b28059", "271930", s.x - 2.83, s.y - 31, 5.61, 3.2)
			box("865650", s.x - 2.67, s.y - 7, 5.3, 1.1)
			box("6c4d55", s.x - 2.35, s.y - 26, .79, 18)
			box("060619", s.x - 3.6, s.y + 1, 7, 9)
			box("905962", s.x - 3.6, s.y + 1, 7, 1.)
			box("b48374", s.x - .7, s.y + 5, 1.4, 1.3)
		else:
			box("080820", s.x - .9, s.y - 35, 1.8, 36)
			box("534055", s.x + .47, s.y - 34, .62, 34)
	# Offset the gleam just enough to avoid bleaching a slender rail.
	for h in [35., 10., 0.]:
		var p0 := a + V(0, -h)
		var p1 := b + V(0, -h)
		var width := 4.59 if h == 35. else 1.51
		l("090820", [p0.x, p0.y, p1.x, p1.y], width)
		var d := side * signf(b.x - a.x) * width * .42
		var rim := "995e54" if h == 35. else "54415a"
		l(rim, [p0.x + d.x, p0.y + d.y, p1.x + d.x, p1.y + d.y], 1.06 if h == 35. else .62)
		if h == 35.:
			l("512639", [p0.x - d.x, p0.y - d.y, p1.x - d.x, p1.y - d.y], .69)
			for i in 4:
				var p2 := p0.lerp(p1, _rng.randf_range(.01, .9)) + d
				var end := p2 + (p1 - p0) * _rng.randf_range(.01, .07)
				l("ffd78b", [p2.x, p2.y, end.x, end.y], .93)
	if n > 0:
		l("162341", [a.x, a.y + 7, b.x, b.y + 7], 1.)
