extends "res://src/batch/plane.gd"
## Thumbnail silhouettes and calligraphic light. The crowns sit on the
## same moving plates as their windows, with a drifting veil of low cloud.
enum { SKY = 4, CLOUD, BEAM, FLASH, BLIMP }
var kind := SKY


func _paint_plane() -> void:
	match kind:
		SKY:
			_sky()
		CLOUD:
			_clouds()
		BEAM:
			_search()
		BLIMP:
			_blimp()
		FLASH:
			g("acbcffb0", "c8e7ff00", [0, 0, 1600, 0, 1600, 525, 0, 525])
			glow(Vector2(1221, 204), 591., "c8e7ff8f", .34)
		0:
			_far()
		1:
			_spires()
		2:
			_market()
		3:
			_tenements()


func _sky() -> void:
	g("02071c", "15204a", [0, 0, 1600, 0, 1600, 139, 0, 139])
	g("15204a", "442142", [0, 139, 1600, 139, 1600, 205, 0, 205])
	g("442142", "9f2539", [0, 205, 1600, 205, 1600, 257, 0, 257])
	g("9f2539", "2b3154", [0, 257, 1600, 257, 1600, 350, 0, 350])
	box("101632", 0, 350, 1600, 550)
	glow(V(217, 254), 270., "ff4220bd", .32)
	glow(V(1330, 257), 305., "ff375f9f", .29)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	for i in 65:
		var at := V(rng.randf() * 1600, rng.randf() * 174.)
		dot(Color(.57, .65, .91, rng.randf_range(.25, .55)), at.x, at.y, rng.randf_range(.42, 1.03))


func _clouds() -> void:
	# Staggered angles break up the long runs of the towers.
	for x in [-116., 1000.]:
		place(V(x, 8. if x < 0. else -17.), 0., V(1., 1.))
		g(
			"040922bb",
			"0c1637aa",
			[-30, 0, 760, -75, 728, -10, 608, 26, 432, 38, 295, 71, 193, 65, 106, 85, -30, 89]
		)
		g(
			"0b123700",
			"27366bce",
			[136, 110, 274, 68, 325, 66, 493, 27, 607, 32, 716, 24, 428, 66, 363, 68],
			0
		)
		g(
			"1a2456a1",
			"11163824",
			[74, 129, 230, 95, 172, 100, 375, 54, 226, 73, 153, 97, 62, 107],
			0
		)
		p("323e777f", [130, 99, 200, 91, 336, 67, 208, 97])
		g(
			"41477996",
			"10163847",
			[161, 137, 260, 121, 284, 121, 532, 78, 693, 73, 563, 98, 448, 94, 284, 136],
			0
		)
		p("333e7c5b", [204, 148, 381, 115, 368, 121, 474, 99, 359, 131])
		p("6973ac85", [489, 99, 535, 92, 555, 94, 606, 88, 547, 97])
		g(
			"2224508d",
			"070f2cbb",
			[
				38,
				171,
				224,
				139,
				275,
				140,
				353,
				126,
				329,
				135,
				460,
				117,
				507,
				123,
				673,
				81,
				705,
				118,
				552,
				145,
				497,
				141,
				392,
				167,
				107,
				179
			],
			0
		)
		p("491f438c", [86, 201, 135, 178, 242, 171, 421, 149, 273, 176, 334, 176, 208, 189])
		p("83506d8b", [37, 215, 208, 195, 318, 188, 406, 169, 347, 190, 208, 201])
		g(
			"ac4b578b",
			"461c5092",
			[226, 230, 361, 206, 433, 206, 597, 178, 497, 207, 538, 202, 449, 219, 378, 215],
			0
		)
		p("fd757977", [182, 245, 335, 226, 252, 241])
		p("d4456277", [489, 225, 554, 208, 633, 201, 688, 186, 666, 207, 597, 213])
	place(Vector2.ZERO)
	g(
		"24337234",
		"4c52888c",
		[60, 113, 235, 68, 378, 45, 565, -12, 690, -36, 653, -16, 371, 61, 238, 75],
		0
	)
	p("8788c766", [257, 64, 456, 24, 351, 52])
	g(
		"232b63b8",
		"1921548c",
		[970, 128, 1168, 79, 1292, 69, 1536, 26, 1376, 67, 1321, 70, 1141, 111],
		0
	)
	g("313162ae", "1e2d5988", [1671, 11, 1648, 68, 1382, 117, 1511, 79, 1457, 83, 1499, 70], 0)
	p("6472ac75", [1087, 152, 1245, 109, 1218, 122])
	p("9a5c7966", [1333, 144, 1496, 118, 1540, 118, 1599, 109, 1568, 126, 1502, 126])


func _blimp() -> void:
	# No text or logo, just stripes catching the blue of the low cloud.
	var hull := "080e27"
	p(hull, [22, 0, 45, -18, 57, -18, 54, 18, 45, 18])
	p("253256", [39, -14, 44, -19, 57, -19, 56, -17])
	p(
		hull,
		[
			-56,
			0,
			-53,
			-7,
			-43,
			-13,
			-24,
			-16,
			4,
			-15,
			21,
			-12,
			47,
			-3,
			47,
			3,
			22,
			11,
			-3,
			15,
			-32,
			14,
			-48,
			9,
			-54,
			4
		]
	)
	p(
		"26345d",
		[-55, -2, -51, -10, -39, -15, -20, -17, 9, -15, 32, -8, 13, -11, -29, -12, -44, -10]
	)
	p("17244b", [-52, -3, -46, -8, -29, -11, 8, -11, 36, -5, 16, -7, -39, -5])
	p("40223d", [-53, 4, -36, 10, -22, 11, 10, 10, 28, 8, 7, 14, -20, 16, -41, 13])
	p("b57770", [-44, 11, -22, 14, 1, 13, -13, 15, -31, 14])
	p(hull, [-22, 14, 2, 14, -1, 20, -18, 20])
	for i in 5:
		box("ffaf68", -18 + i * 3.5, 16, 2., 1.8)
	box("050a22", 27, -2, 36, 3)
	dot("ff6f3e", 55, -18, 1.5)
	glow(V(54, -18), 10., "ff3b37a8")


func _search() -> void:
	# Broad reflected scattering, narrow ivory core. The city masks the source.
	g("c7e5ff00", "abcfffb4", [-112, -512, 109, -512, 16, -8, 0, 0, -6, -8])
	g("defbff00", "ecfcffd4", [-62, -475, 27, -475, 4, 0, -4, 0])
	g("c6daff00", "c6daffaf", [-81, -455, -75, -455, -4, 0, -6, 0])
	glow(V(0, -196), 65., "f8fcff6a", .22)


func _river() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1902
	for x in [-55., 990.]:
		place(V(x, 366))
		g("36436b", "0b1933", [0, 0, 675, 0, 675, 86, 0, 86])
		for i in 170:
			var y := rng.randf_range(2., 69.)
			var at := rng.randf_range(0., 642.)
			var w := rng.randf_range(7., 43.)
			p("6b89c048" if i % 4 == 0 else "0c173268", [at, y, at + w, y, at + w * .7, y + 1.8])
		# The riverside warehouses interrupt the luminous fog at street level.
		for i in 28:
			var start := 24. * i
			var deck := rng.randf_range(2., 16.)
			box("152040ac", start, -deck, 25, deck + 1.)
			box("1c2241b0", start + 12, -deck - 5, 8, 6)
			if i % 3 == 1:
				box("e1a567", start + 5, -deck + 2, 2.5, 1.7)
				box("ffcb8f", start + 9, -deck + 2, 2.5, 1.7)
			if i % 7 == 0:
				box("222a50", start + 4, -deck - 16, 3, 16)
				dot("f58870", start + 5, -deck - 16, 1.3)
		box("324165", 0, -2, 672, 3)
		for i in 17:
			var at := rng.randf_range(19., 657.)
			var hue := Color("ffb978" if i % 3 == 1 else "9acbff", .72)
			dot(hue, at, -.8, 1.5)
			glow(V(at, -1), 17., Color(hue, .23))
			for j in 9:
				var y := rng.randf_range(2., 51.)
				var w := rng.randf_range(2., 6. + y * .17)
				var dx := at + rng.randf_range(-1., 1.) * (1. + y * .21)
				p(Color(hue, .73 - y * .0109), [dx - w, y, dx + w, y, dx + w * .22, y + 1.8])
	place(Vector2.ZERO)
	# A suspension bridge crosses the gap between the two eastern piers.
	place(V(1294, 374))
	for side in [1., -1.]:
		place(V(1294, 374), 0., V(side, 1))
		for i in range(1, 7):
			var x := i * 11.
			var y := -7. - 45. * pow(x / 66., 2.)
			l("1d2547", [x, y, x, -4], 1.)
			dot("ecd2ab", x, y, 1.14)
		p("181f3d", [57, 41, 62, -59, 67, -59, 73, 39])
		box("293456", 59, -52, 11, 4)
		l("697e9c", [61, -58, 66, -58], 1.7)
		l("2f3d65", [66, -49, 77, -30, 93, -12, 110, -8], 1.8)
		l("151b35", [0, -7, 17, -11, 33, -20, 48, -31, 63, -53], 2.)
		dot("ff896b", 64, -61, 1.35)
		glow(V(64, -62), 10., "ff49358b")
	place(V(1294, 374))
	box("131832", -142, -6, 288, 8)
	box("455882", -142, -6, 288, 1.3)
	for i in 23:
		box("db9b63", -103 + i * 9, -5, 3, 1)
	place(Vector2.ZERO)


func _far() -> void:
	_river()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1998
	for v in [
		V(5, 207),
		V(70, 241),
		V(141, 218),
		V(200, 266),
		V(280, 221),
		V(368, 249),
		V(430, 198),
		V(487, 232),
		V(547, 237),
		V(1068, 224),
		V(1130, 191),
		V(1202, 223),
		V(1304, 257),
		V(1374, 240),
		V(1441, 201),
		V(1513, 207),
		V(1578, 219)
	]:
		place(v)
		var h := rng.randf_range(18., 68.)
		var w := rng.randf_range(10., 20.)
		box("2b2b4d", -w, -13, w * 2, 13)
		box("322d51", 4, -21, 5, 15)
		l("29274e", [-4, -12, -4, -h], 1.65)
		l("767aa9", [-w, -1, -w, -13, w, -13], 1.15)
		box("97728f", -w, -14, 2, 10)
		box("ce7b87", -w + 5, -9, 3, 2)
		if h > 37.:
			box("2c2a4e", -w * .49, -28, w, 16)
			l("795570", [-w * .49, -27., w * .51, -27.], 1.5)
			box("ff768b", -5., -h, 2, 2)
	place(Vector2.ZERO)
	# Far galleries against the last warm light on the cloud base.
	for at in [V(430, 198), V(1130, 191), V(134, 218), V(1512, 207)]:
		place(at, 0., Vector2(.8, 1. if at.x == 1130 else .66))
		p(
			"252444",
			[
				-34,
				0,
				-34,
				-16,
				-18,
				-16,
				-14,
				-36,
				-8,
				-36,
				0,
				-92,
				8,
				-36,
				14,
				-36,
				20,
				-14,
				34,
				-14,
				34,
				0
			]
		)
		p("605574", [-7, -19, 0, -91, 8, -18])
		box("cc8278", -17, -19, 34, 2)
		for x in range(-14, 16, 6):
			box("e2a274", x, -14, 2, 7)
		p("fbb175", [-3, -22, 0, -68, 1, -35])
		glow(V(0, -25), 24., "ffb24b67")
	place(Vector2.ZERO)


func _spires() -> void:
	# Vertical gold trim dissolves into the blue haze along the lower floors.
	for x in [235., 1389.]:
		var w := 91. if x < 500. else 97.
		var y := 226. if x < 500. else 194.
		place(V(x, y))
		glow(V(.47 * w, -33), 113., "ff874334")
		for i in [0, 1, 3, 7, 9, 10]:
			var u: float = w * .1 * i
			var height := 123. if i % 2 == 0 else 70.
			g("c9874fa9", "75436400", [u, 0, u + 1.35, 0, u + 1.35, height, u, height])
		box("101531", 0, 52, w, 5)
		box("684f65", 0, 52, w, 1)
		# Edge catches and the row of ventilators under the crown.
		for k in 12:
			box("936068", 2. + k * w / 12., 5., .9, 3.)
		box("cf985f", 0, 0, w, 1.3)
	place(Vector2.ZERO)

	# West: a ribbed brass radio tower, narrow copper needles and a pair
	# of side pylons bracketing the elevated exchange.
	place(V(280.5, 226), 0., Vector2(.91, .81))
	var shade := Color("1f204d")
	var blue := Color("465895")
	var gold := Color("f7af60")
	p(
		shade,
		[
			-49,
			0,
			-49,
			-12,
			-41,
			-12,
			-40,
			-37,
			-30,
			-37,
			-28,
			-50,
			-19,
			-50,
			-14,
			-85,
			-8,
			-86,
			0,
			-148,
			8,
			-86,
			14,
			-85,
			19,
			-50,
			29,
			-50,
			35,
			-30,
			41,
			-30,
			43,
			-12,
			49,
			-12,
			49,
			0
		]
	)
	g("272956", "534878", [-30, -.5, -30, -50, -14, -50, -8, -85, 0, -148, 0, -.5], 0)
	p("56649d", [-26, -51, -14, -51, -9, -82, -13, -43, -29, -43])
	p("323267", [10, -80, 16, -51, 27, -51, 27, -24, 14, -24])
	p("d58d60", [-6, -62, 0, -148, 3, -62])
	p("fff7ba", [-2, -79, 0, -134, 0, -79])
	p("354376", [-50, 0, -38, -70, -33, -36, -27, 0])
	p("202456", [25, 0, 38, -78, 43, -30, 49, 0])
	for dir in [-1., 1.]:
		for i in 4:
			var x: float = dir * (4. + i * 5.5)
			var h := 73. - i * 12.
			var ink := Color("f2a465") if i % 2 == 0 else Color("556fa9")
			g(ink, "63516a", [x - 1, -h, x + 1, -h - 12, x + 1, -8, x - 1, -8])
		l(blue, [dir * 38, -68, dir * 42, -26], 1.5)
		l(gold, [dir * 39, -53, dir * 39, -11], 1.65)
		l(blue, [dir * 42, -10, dir * 49, -10], 1.4)
		l("a5c7ee", [dir * 40, -9, dir * 24, -9], 1.4)
		g("ffc27e", "ffc27e00", [dir * 35, -7, dir * 36, -7, dir * 36, 83, dir * 35, 83])
	l("c0cff7", [-48, 0, -43, -11, -17, -11, 0, -26, 17, -11, 46, -11], 1.9)
	p(gold, [-16, -7, 0, -24, 16, -7, 0, -15])
	p("ffdda2", [-7, -6, 0, -14, 7, -6])
	box("957d87", -28, -3, 56, 2)
	glow(V(0, -27), 53., "ff956c68")
	for h in [150., 82.]:
		dot("fff4c3", 0, -h, 1.7)
		glow(V(0, -h), 12., "ff3c48d3")
	place(Vector2.ZERO)
	# East: stepped crown carrying a suspended blue-lit rotunda.
	place(V(1437.5, 194), 0., Vector2(.99, 1.03))
	p(
		"151a48",
		[
			-49,
			0,
			-45,
			-15,
			-36,
			-15,
			-36,
			-34,
			-23,
			-34,
			-23,
			-61,
			-18,
			-61,
			-13,
			-69,
			-4,
			-73,
			0,
			-132,
			5,
			-73,
			13,
			-69,
			18,
			-61,
			23,
			-61,
			23,
			-34,
			36,
			-34,
			36,
			-15,
			44,
			-15,
			49,
			0
		]
	)
	g(
		"413453",
		"26316b",
		[
			-46,
			0,
			-45,
			-14,
			-34,
			-14,
			-34,
			-34,
			-21,
			-34,
			-21,
			-60,
			-15,
			-60,
			-6,
			-72,
			0,
			-123,
			0,
			0
		],
		0
	)
	p("ffe5a5", [-5, -65, 0, -130, 1, -63])
	l("fdb071", [-17, -61, -10, -68, -2, -70, 11, -68], 2.)
	l("eb905b", [-36, -35, -24, -35, -24, -60, 22, -60], 1.65)
	box("202552", -20, -57, 39, 19)
	for j in 7:
		box("fab877" if j % 2 == 0 else "ffda8d", -17 + j * 5, -54, 2.5, 14.)
		box("9396ca", -33 + j * 10, -33, 2., 15.)
	l("d49372", [-36, -17, 34, -17], 1.8)
	l("f2b687", [-34, -30, -17, -30, -17, -37, 18, -37, 18, -30, 33, -30], 1.6)
	for j in 12:
		box("ce8e67" if j % 5 else "f9ae6e", -40 + j * 7, -11, 2.3, 9.)
	glow(V(0, -42), 38., "ffad768d")
	dot("ffeaba", 0, -134, 2.)
	glow(V(0, -134), 17., "ff144cbb")
	place(Vector2.ZERO)


func _tank(pos: Vector2, scale_factor: float) -> void:
	place(pos, 0., Vector2.ONE * scale_factor)
	for dir in [-1., 1.]:
		l("0a0d1e", [dir * 17, -40, dir * 18, 0], 4.)
		l("131535", [dir * 17, -25, -dir * 17, 0], 2.5)
		l("303654", [dir * 15, -22, -dir * 15, -2], .8)
	box("0a0d1e", -25, -76, 50, 50)
	g("211d3a", "1a1837", [-25, -76, -4, -76, -4, -26, -25, -26], 0)
	for i in 7:
		box("968199" if i == 0 else "3a3260", -24 + i * 4, -74, 1, 43)
	for y in [-74, -63, -39, -29]:
		box("090e2b", -27, y, 54, 2.7)
		box("a56369", -27, y, 14, 1)
	p("151332", [-32, -76, 0, -96, 31, -76])
	p("33355f", [-32, -76, 0, -96, -6, -76])
	l("ca9896", [-33, -76, -2, -96, 6, -90], 1.2)
	box("080e24", -2, -100, 4, 5)
	place(Vector2.ZERO)


func _market() -> void:
	_tank(V(68, 513), .95)
	_tank(V(1548, 452), .89)
	for v in [V(284, 467), V(390, 521), V(483, 457), V(1172, 482), V(1425, 452)]:
		place(v)
		box("12152c", -13, -13, 30, 13)
		box("171837", -7, -29, 5, 29)
		l("404467", [-5, -32, -5, -63], 1.1)
		box("ffa47e", -6, -62, 3, 3)
		l("444375", [-20, -51, 9, -51], 1.6)
		l("444375", [-14, -45, 4, -45], 1.5)
	place(Vector2.ZERO)


func _tenements() -> void:
	_tank(V(190, 621), .76)
	_tank(V(1278, 571), 1.27)
	for i in [
		V(16, 584), V(140, 584), V(254, 621), V(465, 609), V(1171, 605), V(1376, 571), V(1515, 615)
	]:
		place(i)
		box("0a0e22", -18, -18, 37, 20)
		l("2f3254", [-18, -6, -18, -18, 20, -18], 1.45)
		for d in [-1, 1]:
			box("0b1027", d * 11 - 4, -31, 8, 14)
			box("131632", d * 11 - 5, -35, 10, 5)
			l("404475", [d * 11 - 5, -35, d * 11 + 5, -35], 1.4)
	place(Vector2.ZERO)
	# Recessed stair landings and their shadows pick out the nearer brick walls.
	for loc in [V(15, 584), V(232, 621), V(1471, 615)]:
		place(loc)
		for j in 3:
			var y := j * 45. + 10.
			box("04081da8", -11, y + 16, 62, 9)
			box("070d21", -8, y, 58, 4)
			box("3b4361", -8, y, 58, 1)
			for k in 7:
				box("0b0e21", k * 8 - 4, y - 12, 1.7, 12)
			l("0c1028", [-8, y - 12, 49, y - 12], 2.)
			l("2b2e4e", [-6, y - 13, 28, y - 13], 1.)
			l("080b1f", [43, y + 4, -1, y + 45], 6.)
			l("343555", [39, y + 3, -1, y + 40], 1.)
	place(Vector2.ZERO)
