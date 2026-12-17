extends "res://src/batch/plane.gd"
## Thumbnail silhouettes and calligraphic light. The crowns sit on the
## same moving plates as their windows, with a drifting veil of low cloud.
enum { SKY = 4, CLOUD, BEAM, FLASH }
const MOON := Vector2(1354., 104.)
var kind := SKY


func _paint_plane() -> void:
	match kind:
		SKY:
			_sky()
		CLOUD:
			_clouds()
		BEAM:
			_search()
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
	g("080e32", "27356f", [0, 0, 1600, 0, 1600, 128, 0, 128])
	g("27356f", "682c62", [0, 128, 1600, 128, 1600, 187, 0, 187])
	g("682c62", "bd314e", [0, 187, 1600, 187, 1600, 298, 0, 298])
	g("bd314e", "424771", [0, 298, 1600, 298, 1600, 460, 0, 460])
	box("424771", 0, 460, 1600, 440)
	glow(V(197, 293), 338., "ff5039bd", .43)
	glow(V(1420, 290), 382., "fd2b56ae", .41)
	var rng := RandomNumberGenerator.new()
	rng.seed = 29141
	for i in 160:
		var at := V(rng.randf() * 1600, rng.randf() * 209.)
		if at.distance_to(MOON) < 65.:
			continue
		dot(Color(.77, .83, 1., rng.randf_range(.16, .53)), at.x, at.y, rng.randf_range(.53, 1.27))
	for at in [V(259, 151), V(560, 49), V(1274, 69), V(1505, 92), V(1093, 52)]:
		place(at)
		glow(Vector2.ZERO, 12., "9cbaff66")
		p("d6e6ffbd", [-4, 0, -1, -1, 0, -6, 1, -1, 4, 0, 1, 1, 0, 6, -1, 1])
	place(MOON, -.33)
	glow(Vector2.ZERO, 148., "839bff80")
	glow(V(-8, 9), 95., "ffb05c79")
	# The convex arc is elliptical. A second eccentric curve cuts the
	# inside edge, leaving very narrow points at both extremes.
	var rim := PackedVector2Array()
	var hues := PackedColorArray()
	for j in 53:
		var v := j / 52.
		var at := Vector2.from_angle(lerpf(-1.82, -5.51, v)) * 41.
		rim.append(at)
		hues.append(Color("fff8d1").lerp(Color("ffc78d"), v))
	for j in range(1, 36):
		var v := j / 36.
		var at := rim[52].bezier_interpolate(V(-28., 43.), V(-47., -9.), rim[0], v)
		rim.append(at)
		hues.append(Color("ffdd94"))
	shade_shape(rim, hues)
	glow(V(-25, 21), 41., "ffbd535e")
	place(Vector2.ZERO)


func _clouds() -> void:
	# Dark blades at the zenith, red-violet undersides over the avenues.
	g("02082d00", "2f498ba8", [-95, -46, 553, -76, 412, -16, 255, 23, 116, 73, 11, 91, -95, 127])
	p("2e459486", [-92, 125, 37, 75, 239, 36, 139, 66, 87, 79, 100, 81])
	p("6175c65f", [-41, 142, 98, 88, 171, 73, 110, 91])
	g("4561a928", "7382e2a6", [110, 134, 268, 88, 324, 84, 384, 72, 599, 31, 410, 76, 285, 112], 0)
	p("6f8fd866", [205, 121, 296, 98, 318, 98, 397, 79, 328, 105])
	p("af97ba73", [80, 178, 269, 135, 186, 162])
	g(
		"101333b3",
		"3e386777",
		[-180, 153, -37, 184, 94, 212, 228, 219, 146, 235, 44, 227, -145, 190],
		0
	)
	p("b05e8b9d", [-100, 214, 146, 242, 222, 235, 388, 235, 174, 254, 84, 251])
	p("ff7c756e", [-115, 247, 76, 257, 102, 253, 177, 259, 2, 262])
	g(
		"86407700",
		"383478b7",
		[338, 207, 475, 139, 678, 117, 917, 40, 787, 114, 645, 127, 554, 179, 467, 175],
		0
	)
	p("354387b2", [534, 115, 786, 34, 878, 28, 1021, 3, 806, 55])
	g(
		"36499277",
		"2c387554",
		[835, 27, 1000, 2, 1087, -21, 1442, -76, 1259, 5, 1240, 1, 1070, 27],
		0
	)
	p("4b5da494", [1099, 66, 1381, 7, 1274, 39])
	p("4257a3aa", [1068, 125, 1277, 86, 1217, 108, 1175, 108])
	g(
		"5266b084",
		"a89cb2bc",
		[1133, 169, 1288, 152, 1399, 148, 1589, 124, 1496, 146, 1340, 167, 1228, 168],
		0
	)
	p("c1bbff5c", [1155, 177, 1342, 168, 1379, 168, 1275, 174])
	g(
		"78396644",
		"192858d2",
		[1272, 232, 1357, 215, 1440, 211, 1554, 174, 1713, 162, 1712, 195, 1557, 220, 1489, 218],
		0
	)
	p("c7628d88", [1197, 254, 1312, 233, 1423, 237, 1508, 217, 1487, 232, 1359, 246, 1307, 243])
	p("ff7d7d92", [1250, 278, 1424, 262, 1366, 277])
	p("ff73818a", [1512, 241, 1675, 230, 1590, 249])
	g(
		"3456a04c",
		"14255aa0",
		[1413, 22, 1472, 2, 1651, -13, 1729, 46, 1543, 62, 1519, 57, 1371, 73, 1510, 35]
	)
	p("5162ae74", [1397, 81, 1635, 44, 1559, 64])


func _search() -> void:
	# Broad reflected scattering, narrow ivory core. The city masks the source.
	g("c7e5ff00", "abcfffb4", [-112, -512, 109, -512, 16, -8, 0, 0, -6, -8])
	g("defbff00", "ecfcffd4", [-62, -475, 27, -475, 4, 0, -4, 0])
	g("c6daff00", "c6daffaf", [-81, -455, -75, -455, -4, 0, -6, 0])
	glow(V(0, -196), 65., "f8fcff6a", .22)


func _far() -> void:
	# Long-distance roof silhouettes merge with the fog.
	for v in [
		V(3, 265),
		V(62, 293),
		V(107, 309),
		V(177, 310),
		V(251, 245),
		V(311, 218),
		V(359, 268),
		V(1278, 237),
		V(1320, 321),
		V(1376, 351),
		V(1435, 283),
		V(1578, 218)
	]:
		place(v)
		box("343264", -10, -15, 21, 15)
		box("393869", 4, -21, 5, 15)
		l("3f3665", [-4, -15, -4, -41], 1.55)
		l("969acf", [-9, -8, -9, -14, 3, -14], 1.15)
		box("c27b95", -11, -14, 1.5, 10)
		box("ca819a", -7, -11, 3, 2)
	place(Vector2.ZERO)
	# A distant obelisk with a split viewing gallery over the eastern rooftops.
	place(V(1278, 237))
	p(
		"373462",
		[
			-22,
			0,
			-22,
			-16,
			-14,
			-16,
			-12,
			-39,
			-8,
			-39,
			0,
			-87,
			8,
			-39,
			12,
			-39,
			14,
			-16,
			22,
			-16,
			22,
			0
		]
	)
	p("8670a4", [-4, -16, 0, -87, 6, -16])
	box("cf98a1", -15, -21, 30, 3)
	box("7e669f", -7, -24, 14, 7)
	box("febf8b", -6, -21, 11, 2)
	place(Vector2.ZERO)


func _spires() -> void:
	# West: a ribbed brass radio tower, narrow copper needles and a pair
	# of side pylons bracketing the elevated exchange.
	place(V(149, 242), 0., Vector2(1., .82))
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
	place(V(1466, 260))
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
		"4d6bac",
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
	p("c1d7ff", [-5, -65, 0, -130, 1, -63])
	l("8fb5ed", [-17, -61, -10, -68, -2, -70, 11, -68], 2.)
	l("94b6e6", [-36, -35, -24, -35, -24, -60, 22, -60], 1.65)
	box("202552", -20, -57, 39, 19)
	for j in 7:
		box("fab877" if j % 2 == 0 else "819ed6", -17 + j * 5, -54, 2.5, 14.)
		box("9396ca", -33 + j * 10, -33, 2., 15.)
	l("d49372", [-36, -17, 34, -17], 1.8)
	l("f2b687", [-34, -30, -17, -30, -17, -37, 18, -37, 18, -30, 33, -30], 1.6)
	for j in 12:
		box("748ec0" if j % 5 else "f9ae6e", -40 + j * 7, -11, 2.3, 9.)
	glow(V(0, -42), 38., "ffad768d")
	dot("ffeaba", 0, -134, 2.)
	glow(V(0, -134), 17., "ff144cbb")
	place(Vector2.ZERO)


func _tank(pos: Vector2, scale_factor: float) -> void:
	place(pos, 0., Vector2.ONE * scale_factor)
	for dir in [-1., 1.]:
		l("121334", [dir * 17, -40, dir * 18, 0], 4.)
		l("131535", [dir * 17, -25, -dir * 17, 0], 2.5)
		l("4d5482", [dir * 15, -22, -dir * 15, -2], .8)
	box("121334", -25, -76, 50, 50)
	g("322950", "1a1837", [-25, -76, -4, -76, -4, -26, -25, -26], 0)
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
	_tank(V(42, 456), .78)
	_tank(V(1543, 439), .85)
	for v in [V(248, 470), V(278, 425), V(1379, 463), V(1444, 463)]:
		place(v)
		box("151935", -10, -12, 20, 12)
		box("151935", -7, -29, 5, 29)
		l("6f73ad", [-5, -32, -5, -83], 1.)
		box("d29395", -6, -81, 3, 4)
		l("464574", [-20, -71, 9, -71], 1.6)
		l("464574", [-14, -65, 4, -65], 1.5)
	place(Vector2.ZERO)


func _tenements() -> void:
	for i in [V(15, 561), V(95, 561), V(224, 622), V(1376, 563), V(1423, 563), V(1515, 582)]:
		place(i)
		box("0e1229", -18, -18, 37, 20)
		l("383764", [-18, -6, -18, -18, 20, -18], 1.45)
		for d in [-1, 1]:
			box("131633", d * 11 - 4, -31, 8, 14)
			box("16183b", d * 11 - 5, -35, 10, 5)
			l("505285", [d * 11 - 5, -35, d * 11 + 5, -35], 1.6)
	place(Vector2.ZERO)
