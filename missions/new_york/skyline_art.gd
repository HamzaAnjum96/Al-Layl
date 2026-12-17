extends "res://src/batch/plane.gd"
## The far bank seen between the girder and the hotel. All the linework is
## retained, including the necklace of lamps. Only the river animates here.
const Air := preload("res://missions/new_york/skyline_air.gdshader")
const Water := preload("res://missions/new_york/skyline_water.gdshader")
enum { SKY = 4, CLOUD, MOON, FLASH, WATER, BRIDGE }
const MOON_AT := Vector2(335., 319.)
var kind := SKY
var blocks: Array = []
var bulbs: Array[Vector2] = []
var dark: Array[int] = []


func _ready() -> void:
	if kind == SKY or kind == WATER:
		var light := ShaderMaterial.new()
		light.shader = Air if kind == SKY else Water
		material = light


func _paint_plane() -> void:
	match kind:
		SKY:
			# Leave room for the wedge of sky above the slanted cornice,
			# without evaluating cloud noise behind the whole building.
			box("ffffff", 0, 0, 575, 760)
			box("ffffff", 575, 0, 1025, 122)
		CLOUD:
			_clouds()
		MOON:
			_crescent()
		FLASH:
			g("c5dbff28", "b7caffcd", [0, 100, 1600, 100, 1600, 665, 0, 665])
			glow(V(477, 390), 551., "c8e7ff8f", .54)
		WATER:
			box("ffffff", -8, 648, 602, 113)
		BRIDGE:
			bulbs.clear()
			_shore()
			_bridge()
		_:
			_roofs()
			if kind == 1:
				_spire()
			if kind == 3:
				g("8884f400", "ab80df54", [0, 520, 551, 520, 551, 648, 0, 648])


func _crescent() -> void:
	# Both arcs share their tips. A cool outer halo and warm thin rim
	# keep the silhouette solid through the long end of the lens.
	glow(MOON_AT, 188., "335fffa3")
	glow(MOON_AT, 107., "69c8ff93")
	glow(MOON_AT + V(-13., 13.), 67., "a3dbffb0")
	var radius := 41.5
	var alpha := -.63
	var sweep := acos(13. / radius)
	var outer := PackedVector2Array()
	var shades := PackedColorArray()
	for i in 129:
		var at := alpha + sweep + 2. * (PI - sweep) * i / 128.
		var point := MOON_AT + Vector2.from_angle(at) * radius
		var hue := Color("ddf6ff").lerp(Color("fffac5"), smoothstep(328., 360., point.y))
		outer.append(point)
		shades.append(hue)
	var inner := MOON_AT + Vector2.from_angle(alpha) * 26.
	for i in range(1, 96):
		var at := alpha - PI + sweep - 2. * sweep * i / 96.
		var point := inner + Vector2.from_angle(at) * radius
		outer.append(point)
		shades.append(Color("ffffff"))
	shade_shape(outer, shades)
	stroke(outer, Color("e3fbff96"), .54)
	# A pale line of cloud skims the lower tip.
	p("ffe3c278", [316, 357, 343, 350, 357, 351, 334, 355])
	p("fcf8dd62", [346, 348, 370, 344, 390, 338, 379, 343])


func _clouds() -> void:
	# Long angular brush strokes follow wind blowing off the river.
	g(
		"0d1c5364",
		"213d9d87",
		[
			-75,
			255,
			60,
			178,
			290,
			106,
			227,
			141,
			358,
			97,
			594,
			-4,
			654,
			6,
			602,
			99,
			294,
			197,
			116,
			197
		],
		0
	)
	p("1739938c", [0, 238, 227, 167, 207, 181, 478, 104, 342, 160, 117, 202])
	g(
		"1026657a",
		"3e64eda0",
		[
			90,
			288,
			265,
			223,
			307,
			220,
			453,
			176,
			557,
			135,
			604,
			132,
			433,
			210,
			387,
			212,
			295,
			242,
			274,
			240
		],
		0
	)
	p("3a6cd6b1", [224, 251, 350, 204, 320, 221, 479, 170, 389, 207, 375, 212])
	p("5e9bff6e", [309, 247, 478, 189, 413, 218, 342, 242])
	p("3f76ed56", [185, 292, 253, 258, 274, 259, 286, 252, 313, 251, 254, 272])
	g(
		"294ebf3c",
		"4381e483",
		[207, 306, 367, 262, 434, 236, 542, 201, 644, 205, 428, 250, 371, 270],
		0
	)
	p("74aeff45", [385, 252, 509, 216, 487, 228, 531, 218, 476, 241])
	p("1d48b362", [224, 333, 479, 252, 428, 273, 643, 222, 391, 308, 383, 297])
	g(
		"3550a926",
		"578afaa3",
		[2, 445, 185, 407, 260, 388, 320, 386, 535, 318, 498, 345, 310, 399, 175, 433],
		0
	)
	p("7998f778", [194, 433, 264, 409, 305, 406, 388, 377, 363, 391, 407, 378, 356, 399])
	p("7ea9ff59", [261, 439, 361, 401, 481, 370, 387, 407])
	p("273f8f33", [41, 471, 275, 424, 370, 407, 498, 361, 586, 370, 450, 412])
	var rng := RandomNumberGenerator.new()
	rng.seed = 4093
	for i in 53:
		var x := rng.randf_range(20., 588.)
		var y := rng.randf_range(154., 465.) - x * .26
		var w := rng.randf_range(24., 123.)
		var h := w * rng.randf_range(.24, .36)
		var col := Color("7aafff", rng.randf_range(.05, .21))
		p(col, [x, y, x + w * .54, y - h * .59, x + w, y - h, x + w * .43, y - h * .35])


func _roofs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1980 + kind * 7733
	var stone := Color(["55599f", "303a82", "222c61", "1a2358"][kind])
	for spec in blocks:
		if kind == 1 and spec[0] == 356:
			continue
		var w := float(spec[2])
		var portion := rng.randf_range(.43, .88)
		var cornice := w * portion
		var h := rng.randf_range(3., 13.)
		var x := float(spec[0]) + .5 * w
		var y := float(spec[1])
		var off := rng.randf_range(-w * .07, w * .07)
		var face := stone.lerp(Color("6167cb"), rng.randf_range(.04, .22))
		var side := stone.lerp(Color("1e246e"), .48)
		box(face, x - cornice * .5, y - h, cornice, h)
		box(side, x + cornice * .25, y - h, cornice * .25, h)
		box("a1b6f156", x - cornice * .5, y - h, cornice, .83)
		box(stone, x + off - cornice * .21, y - h - 3., cornice * .42, 3.)
		if spec[0] in [294, 74, 427, 186]:
			var spire := 19. if spec[0] == 294 else 12.
			p(face, [x - cornice * .38, y - h - 2, x, y - h - spire, x + cornice * .38, y - h - 2])
			p(side, [x, y - h - 2, x, y - h - spire, x + cornice * .38, y - h - 2])
			p("ffb587ab", [x - 1., y - h - 2, x, y - h - spire + 2, x + .4, y - h - 2])
			box("f7c894", x - cornice * .26, y - h - 3., cornice * .52, .88)
			box("ffceaa", x - .4, y - h - spire - 3., .85, 4.)
		if rng.randf() > .57 and h > 6.:
			for i in 4:
				box("fdba80ad", x + cornice * (-.4 + .14 * i), y - h + 3., 1.36, 2.15)
		if rng.randf() < .61:
			var height := rng.randf_range(6., 30.)
			var top := y - h - height
			box(side, x - .7, top, 1.4, height)
			box(face, x - 2., y - h - height * .66, 4., height * .66)
			box("bea4cb", x - .62, top, .64, height)
			box("ffc387", x - .8, top - .92, 1.6, 1.6)
			if height > 19.:
				glow(V(x, top), 8., "f45c68b6")
	# Fog sinks into the alleys at different rates.
	g("8084f600", "667fd542", [-18, 513, 528, 513, 528, 642, -18, 642])


func _spire() -> void:
	# Brass setbacks, the illuminated drum and a single fine gold needle.
	place(V(381, 469))
	glow(V(0, -15), 87., "ff83ae48")
	var night := "273381"
	var bronze := "af7193"
	p(
		night,
		[
			-25,
			0,
			-25,
			-3,
			-19,
			-3,
			-19,
			-15,
			-14,
			-15,
			-14,
			-22,
			-8,
			-22,
			-5,
			-36,
			5,
			-36,
			8,
			-22,
			14,
			-22,
			14,
			-15,
			19,
			-15,
			19,
			-3,
			25,
			-3,
			25,
			0
		]
	)
	g("3354ae", "1c245e", [-25, -3, 25, -3, 25, 0, -25, 0], 0)
	box("c38bad", -19, -14, 38, 2)
	for i in 9:
		var x := -16. + 3.93 * i
		box("fff6b5" if i in [0, 4, 8] else "ffa35c", x, -13, 2.4, 7.8)
		g("dc8170c1", "ffaf4700", [x, -5, x + 2, -5, x + 2, 10, x, 10])
	box(night, -14.5, -21.5, 29, 6.4)
	for i in 7:
		box("ffaf6e", -13 + i * 3.9, -20, 2.55, 4.)
	box("f5b395", -20, -15.5, 40, 1.48)
	box("fdc98d", -14, -22, 28, 1.)
	g("d18096", "ffedd2", [-8, -22, -6, -33, -3, -36, 4, -36, 7, -31, 8, -22], 0)
	box("e1c8c8", -2.4, -43, 4.8, 8.85)
	box(bronze, -8.8, -30.6, 17.6, 1.3)
	p("fff2c3", [-1.06, -35, 0, -74, 1.06, -35])
	l("ffdab5", [0, -42, 0, -74], .91)
	box("fff1cb", -1., -74, 2., 2.)
	box("ffc170", -4.3, -40., 8.6, 1.2)
	box("ffb673", -4.3, -44., 8.6, .9)
	glow(V(0, -15), 29., "ffad639c")
	glow(V(0, -35), 15., "ffe78d77")
	glow(V(0, -73), 7., "fba5a7a0")
	for x in [-24., -15., 15., 24.]:
		g("ffbe808f", "ff8c2f00", [x, -3, x + 1., -3, x + 1., 62., x, 62.])
	place(Vector2.ZERO)


func _shore() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1701
	box("394382", -15., 639, 563, 9)
	for i in 43:
		var x := i * 13.
		var y := rng.randf_range(625., 641.)
		var w := rng.randf_range(10., 27.)
		g("292b6d", "504f96", [x, y, x + w, y, x + w, 642, x, 642])
		box("a8799d", x, y, w, .69)
		if i % 3 == 2:
			box("2b306f", x + w * .25, y - 5., 3., 5.)
			box("e4967c", x + w * .25, y - 5., .87, 5.)
		for j in 4:
			if rng.randf() > .41:
				box("ac9fca" if i % 3 == 0 else "ed9a77", x + j * 3.2, y + 3.6, 1.76, 1.59)
	box("9f69a1", -4, 645., 552, 1.6)
	glow(V(249., 640.), 318., "cf77c762", .12)
	glow(V(379., 643.), 169., "eda88b6c", .17)
	for i in 15:
		var x := 17. + 36. * i
		_bulb(V(x, 646.), 1.31 if i % 2 == 1 else 1.)
		box("e0a4aa", x + 8., 645., 2., 1.1)


func _bulb(at: Vector2, size: float, world := Vector2.INF) -> void:
	bulbs.append(at if world == Vector2.INF else world)
	if dark.has(bulbs.size() - 1):
		box("1b2756", at.x - size, at.y - size, size * 2., size * 2.)
		return
	glow(at, 11. * size, "ff763dc8")
	glow(at, 5. * size, "f9aa57ce")
	var diamond := PackedVector2Array(
		[at + V(0, -1.27 * size), at + V(size, 0), at + V(0, size * 1.27), at - V(size, 0)]
	)
	fill_shape(diamond, Color("fff3bb"))


func _deck(x: float) -> float:
	return 592. + x * .063


func _span(left: Vector2, right: Vector2, sag: float, width: float, count: int) -> void:
	var last := left
	for i in range(1, count + 1):
		var u := float(i) / count
		var end := left.lerp(right, u) + V(0, 4. * sag * u * (1. - u))
		if i < count:
			box("192459ba", end.x - .42, end.y, .72, _deck(end.x) - end.y)
			box("1c286ca4", end.x - 3.7, end.y + 3., .59, _deck(end.x) - end.y - 3.)
		l("16215d", [last.x, last.y, end.x, end.y], width)
		l("1d316abb", [last.x - 3, last.y + 2, end.x - 3, end.y + 2], width * .7)
		if i % 2 == 1:
			_bulb(end, width * .65)
		last = end


func _pier(pos: Vector2, k: float) -> void:
	place(pos, 0., Vector2.ONE * k)
	var dark := "101941"
	var blue := "24366d"
	var light := "674f81"
	# Visible side faces and the narrow inner slot between the two piers.
	for dx in [-9., 9.]:
		p(dark, [dx - 5, 0, dx + 4, 0, dx + 5, 77, dx + 9, 127, dx - 9, 127, dx - 5, 77])
		p(blue, [dx - 5, 0, dx - 1, 0, dx - 1, 78, dx + 1, 125, dx - 9, 125, dx - 5, 77])
		box(light, dx - 5.1, 0., .91, 68.)
		box(blue, dx - 3.5, -4., 6.5, 4.)
		box(dark, dx - 1.3, -8., 2.62, 5.)
		box(light, dx - 2.6, -8., 5.2, .72)
		box("e4a587", dx - 6., 1., 10., 1.)
		box("5465b4", dx - 5., 4., 8., 1.)
	box(dark, -7, 7, 14, 5)
	box("243677", -5, 10, 12, 1.)
	p(dark, [-7, 13, 7, 13, 7, 23, 0, 15, -7, 25])
	box(dark, -17, 82, 34, 5)
	box(blue, -17, 82, 34, 1.3)
	l("202b5c", [-6, 29, 6, 38, -6, 49, 6, 58], 1.25)
	l("202c62", [6, 29, -6, 38, 6, 49, -6, 58], 1.25)
	box(dark, -19, 111., 38, 12.)
	box(blue, -20., 110., 40, 2.5)
	box("272260", -22., 122., 44., 8.)
	glow(V(0., 119.), 37., "394cbb5a", .66)
	for dx in [-9., 9.]:
		_bulb(V(dx, -7.), .92, pos + V(dx, -7.) * k)
	place(Vector2.ZERO)


func _bridge() -> void:
	var west := V(163, 529)
	var east := V(357, 590)
	var bank := V(443, 605)
	var dark := "0f1d51"
	_span(V(-92, 572), west, 32., 1.52, 30)
	_span(west, east, 29.6, 1.42, 25)
	_span(east, bank, 12., .95, 12)
	_span(bank, V(579, 618), 5., .75, 14)
	_pier(west, 1.08)
	_pier(east, .49)
	_pier(bank, .36)
	# Double truss under the walkway. The span and the interval between
	# rail lights narrow as they approach the right bank.
	p(dark, [-10, _deck(-10), 545, _deck(545), 545, _deck(545) + 5, -10, _deck(-10) + 16])
	p("222c6c", [-10, _deck(-10), 545, _deck(545), 545, _deck(545) + 2, -10, _deck(-10) + 6])
	p("bd809e", [-10, _deck(-10), 545, _deck(545), 545, _deck(545) + .64, -10, _deck(-10) + 1.4])
	var x := -7.
	var i := 0
	while x < 545.:
		var u := clampf((x + 10.) / 555., 0., 1.)
		var w := lerpf(19., 5., u)
		var h := lerpf(18., 4., u)
		var y := _deck(x)
		p("253573", [x, y + h * .42, x + w * .44, y + h * .82, x + w * .89, y + h * .42])
		p("1c2865", [x, y + h * .55, x + w * .38, y + h * .89, x, y + h * .91])
		box(dark, x, y - h * .6, 1.17 - u * .65, h * .69)
		if i % 2 == 0:
			_bulb(V(x, y - .5 * h), 1.74 - .97 * u)
		if i % 3 == 0:
			box("eb9d76", x + w * .22, y - .97, w * .39, 1.)
		x += w
		i += 1
	# The near bank takes the weight of the massive riveted footing.
	p("122350", [138, 657, 162, 655, 189, 659, 190, 667, 139, 667])
	p("293f75", [138, 657, 150, 658, 151, 668, 139, 666])
	p("142353", [134, 666, 195, 666, 198, 671, 135, 671])
	l("5363a3", [136, 669, 196, 670], .84)
	glow(V(165, 671), 66., "162260bb", .175)
