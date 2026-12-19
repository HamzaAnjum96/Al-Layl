extends "res://missions/tokyo/inn_plane.gd"
## Back walls, furniture and shallow reflections on the polished floors.
## Every room extends past its reveals so no gap opens on a pan.
const SPOTS := [1291, 1368, 1445]


func _paint_plane() -> void:
	_side_street()
	box("15132b", 925, 103, 620, 456)
	_suite()
	_lounge()
	_wash()


func _side_street() -> void:
	grad("0c0d22", "28335a", 1530, 12, 464, 767, 0)
	for j in 5:
		var y := 41 + j * 152
		grad("09081c", "21223c", 1538, y, 435, 68)
		for i in 4:
			var x := 1614 + i * 98
			grad("111327", "374366", x, y + 27, 60, 86)
			box("080a1a", x + 3, y + 31, 54, 79)
			var lit := (j + 2 * i) % 5 == 0
			grad(
				"482442" if lit else "131637", "d86535" if lit else "344772", x + 9, y + 33, 48, 75
			)
			if lit:
				glow(V(x + 33, y + 93), 65, "ff763979")
			box("100e25", x + 28, y + 31, 4, 78)
			for k in 7:
				box("130c233f", x + 9, y + 32 + k * 5, 47, 3)
			box("1a1730", x - 2, y + 110, 66, 8)
			box("59658c", x, y + 110, 60, 1)
		grad("292745", INK, 1549, y + 116, 435, 14)
		l("526092", [1550, y + 116, 1903, y + 116], 1.2)
		grad("383856", "12122d", 1559, y + 41, 37, 34, 0)
		dot("0a0c26", 1575, y + 59, 14.)
		for k in 4:
			var a := k * PI * .5
			l("343552", [1575, y + 59, 1575 + 11 * cos(a), y + 59 + 11 * sin(a)], 4.)
		for k in 6:
			box("343953", 1562, y + 47 + k * 4, 27, 1)
		for offset in [0, 5]:
			l(
				"1a1831",
				[1586 + offset, y + 75, 1586 + offset, y + 101, 1601 + offset, y + 116],
				2.5
			)
	post(1596, 19, 12, 743, "5e709a")


func _suite() -> void:
	# A narrow vestibule opens into cedar and rice paper.
	grad("441d2c", "ef9648", 920, 103, 200, 103)
	for i in 28:
		box("54202a98", 921 + i * 6, 105, 2.4, 91)
	box("241125", 972, 111, 77, 84)
	grad("a4452e", "ffce58", 978, 116, 67, 80)
	for j in 6:
		box("6021267b", 978, 119 + j * 12, 67, 1)
	# Each shoji sits in a deeper rebate above a cedar wainscot. The paper
	# is lit first so the lattice continues to silhouette against it.
	grad("b34b28", "ffbd68", 1070, 64, 460, 129)
	for x in [1160, 1268, 1444]:
		glow(V(x, 143), 86, "ffda81af", 1.04)
	for j in 7:
		var x := 1080 + j * 63
		grad("7b201c66", "de663200", x, 74, 10, 114, 0)
		for i in 5:
			var y := 79 + i * 22
			box("542328a8", x, y, 62, 1.3)
			box("fff9c92f", x, y + 1.3, 62, .78)
			box("85362773", x + 31, y, .88, 22)
			box("ffe9ba18" if (i + j) % 3 else "901d2717", x + 1, y + 1, 29, 21)
		box("612123a0", x, 71, 2., 117)
		box("ffecac58", x + 1.8, 71, .87, 106)
	# The light is behind the paper. Rafters block the high corners,
	# leaving narrow strips of light at the joints.
	for x in [1090, 1216, 1405, 1468]:
		g("43122faf", "81361b00", [x, 98, x + 36, 98, x + 7, 144, x - 4, 144])
		grad("63241e55", "df722c00", x, 98, 12, 79, 0)
	grad("3610283a", "42123000", 1081, 98, 69, 77, 0)
	grad("42123000", "36102861", 1433, 98, 80, 79, 0)
	# A high row of narrow carved transoms and a second visible ceiling.
	grad("240f23d0", "62273000", 1072, 68, 469, 64)
	box("411421", 1111, 77, 408, 3.5)
	box("6b261d", 1111, 97, 408, 2.2)
	box("e89a53", 1111, 99.2, 408, .76)
	for i in 47:
		box("531929cb", 1116 + i * 8.7, 80, 1.4, 17)
	for i in 8:
		var x := 1111 + i * 55
		box("431621", x, 79, 3, 18)
		box("d3794a", x + 3, 80, .8, 16)
	box("712426", 1112, 177, 401, 11)
	for i in 45:
		box("381732", 1116 + i * 9., 178, 4.2, 9)
	box("f7934d", 1112, 177, 400, 1.)
	grad("ac4923", "f3ab47", 928, 191, 610, 20)
	for x in range(927, 1550, 49):
		l("70302c67", [x, 192, x + (x - 1241) * .05, 210], .9)
	box("34102c", 928, 187, 603, 6)
	box("faaf62", 928, 193, 603, .94)
	# Long reflections of the two end lanterns broken by the planks.
	for x in [1086, 1177, 1485]:
		g("ffc266d8", "ff9d1933", [x, 194, x + 13, 194, x + 17, 211, x - 12, 211])
		box("fff5b88b", x - 3, 197, 17, .84)
		box("ffe67b9e", x + 3, 201, 17, .75)
		box("fffed791", x - 7, 204, 12, .7)
	place(V(-45, 0))
	oval("3b152679", 1368, 196, 112, 6)
	# Low table, seats, tea service and autumn ikebana.
	for x in [1292, 1428]:
		grad("472038", "261531", x, 147, 32, 39, 0)
		box("874038", x - 1, 146, 34, 2)
		grad("1d122d", "57222f", x + 4, 151, 24, 17)
		box("aa533a", x + 3, 151, 1.1, 17)
		box("ffbc66", x + 28, 150, .9, 17)
		box("301128", x + 10, 154, 12, 3)
		box("c56e43", x + 10, 157, 12, .6)
		box("30142b", x - 6, 172, 44, 7)
		for u in [x - 5, x + 30]:
			box("251329", u, 177, 4, 17)
	for x in [1326, 1400]:
		box("431528", x, 166, 6, 29)
		box("9c4833", x, 166, 1.6, 29)
		l("74272c", [x + 4, 195, x + 5, 207], 2.)
	box("422034", 1313, 163, 106, 7)
	box("a54630", 1317, 164, 99, 1.5)
	box("ffc161", 1314, 162, 101, .82)
	for i in 7:
		var x := 1334 + i * 9
		box("341527", x, 169, 1.35, 7)
		box("eda052", x + 1.35, 169, .45, 6)
	box("431426", 1331, 176, 71, 1.6)
	for x in [1326, 1405]:
		oval("5a251f", x, 162, 7, 1.2)
		box("672026", x - 3, 157, 6, 5)
		box("fff3bd", x - 3, 157, 6, 1)
	place(Vector2.ZERO)
	# Raked strips catch just the quiet edge of the light.
	for x in [1055, 1190, 1498]:
		glow(V(x, 187), 66, "ff922da8", .22)
	_wall_timber(1113, 66, 130)
	_wall_timber(1510, 66, 129)
	for x in [1189, 1497]:
		l("4d1322", [x, 70, x, 90], 1.8)
		wall_lamp(x, 96)
	wall_lamp(1092, 128)


func _wall_timber(x: int, y: int, h: int) -> void:
	grad("341328", "822f2a", x, y, 12, h, 0)
	box("ffae55", x + 11, y, 1, h)


func _lounge() -> void:
	# Two booths sit in front of a recessed lacquer room. Lights rake the
	# velvet folds from the side and reflect back from the low stage.
	grad("210f28", "6f1d3c", 923, 233, 610, 147)
	for i in 29:
		var x := 933 + i * 21
		grad("2c1234a1", "6f254a0a", x, 240, 21, 125, 0)
		box("38102c7a", x, 243, 1., 122)
		box("c1435c3e", x + 1, 243, .7, 122)
	grad("251532", "a52e4c", 1140, 245, 349, 120)
	for i in 27:
		var x := 1142 + i * 13
		grad("3c1b3d5a", "5d204524", x, 248, 12, 114, 0)
		box("2410296b", x, 248, .83, 114)
	for x in [965, 1120, 1280, 1410]:
		box("280f2b", x, 248, 3., 117)
		box("ce3d5b8c", x + 3, 256, 1., 94)
	# The wall carries the colour behind each performer. Moving beams
	# live in a separate layer above the furnishings.
	glow(V(1342, 318), 155, "fa46665b", .73)
	glow(V(1065, 300), 94, "ff714578")
	grad("260c25", "561734", 942, 338, 569, 32)
	box("210d28", 942, 335, 569, 6)
	box("ee5a6c", 942, 336, 569, 1.25)
	box("ffab69ab", 990, 336, 131, 1)
	box("fa8a5e", 942, 363, 573, 1.6)
	grad("6d1736", "1e0d29", 924, 364, 618, 31)
	for x in [996, 1098, 1178, 1289, 1457]:
		g("fd25534f", "ef528300", [x, 365, x + 14, 365, x + 16, 392, x - 15, 392])
	oval("200a2261", 1260, 373, 96, 10)
	glow(V(1275, 372), 112, "ff654b99", .13)
	l("32132b", [1267, 374, 1280, 381, 1303, 385, 1328, 381, 1360, 386], 1.)
	for pos in [V(938, .73), V(1502, -.79), V(1130, .54)]:
		place(V(pos.x, 241), 0., V(pos.y, 1.))
		_velvet()
	place(Vector2.ZERO)
	# Ceiling returns, lacquer edging and a track of small spotlights.
	grad("140e26", "641431", 948, 239, 560, 16)
	box("fb4d4b", 1140, 253, 313, 1.35)
	box("ff9256", 1239, 253, 152, .7)
	grad("e4405118", "e4405100", 1140, 255, 313, 28)
	box("220f28", 1150, 260, 323, 5)
	box("cc354f", 1150, 261, 323, 1)
	for x in SPOTS:
		box("110c24", x, 247, 3, 15)
		grad("100e24", "71203b", x - 3, 260, 9, 7, 0)
		oval("f86956", x + 1, 267, 4.5, 1.8)
		oval("ffecd6", x + 1, 267, 2.7, .91)
		glow(V(x, 267), 18, "ff625fbe")
	for x in [983, 1048, 1365, 1430]:
		_couch(x)
	for x in [1054, 1324, 1438]:
		_table(x, x != 1054)
	box("1a0f27", 1058, 243, 2., 30.)
	box("e57250", 1059.8, 245, .54, 21.)
	box("22102a", 1054, 245, 10, 3)
	for i in 4:
		oval("ad4c47", 1059, 250 + i * 3.4, 1.85, 1.6)
		oval("401129", 1059, 250 + i * 3.4, .99, 1.1)


func _velvet() -> void:
	g("21102c", "621436", [0, 0, 92, 0, 80, 33, 66, 51, 42, 72, 38, 94, 43, 135, 0, 135], 0)
	for i in 6:
		var x := 8. + i * 13.
		var end := x * .40
		g("cc2954", "561034", [x, 0, x + 6, 0, x - 4, 34, end, 78, end - 6, 78, x - 10, 32], 0)
		g("7f163c", "2f102b", [end, 78, end + 5, 78, end + 12, 131, end + 2, 131])
		l("d82e4f86", [x + 5, 1, x - 4, 33, end, 77], 1.)
	box("d38553", 0, 75, 43, 3)
	l("ef8d4a", [41, 76, 50, 100], 1.4)
	p("d87046", [50, 95, 46, 106, 55, 106])


func _couch(x: int) -> void:
	g("631537", "1c1129", [x, 376, x + 1, 342, x + 6, 337, x + 61, 337, x + 65, 343, x + 65, 376])
	l("fb7567", [x + 1, 346, x + 5, 340, x + 58, 340, x + 64, 343], 1.1)
	for i in 4:
		box("2b0b28", x + 5 + i * 15, 345, 2, 14)
		oval("fb644f", x + 11 + i * 15, 351, 1, 1)
		grad("ac315442", "31153400", x + 5 + i * 15, 341, 14, 17)
		box("340d2686", x + 7 + i * 15, 353, 11, .43)
	grad("7a1838", "340c23", x, 361, 65, 10)
	box("200c22", x + 3, 371, 59, 5)
	box("761f3c", x + 4, 371, 56, .7)
	box("fa4c58", x, 361, 65, 1.2)


func _table(x: int, lit: bool) -> void:
	oval("180d24", x, 378, 16, 3)
	box("190e26", x - 2, 357, 4, 20)
	box("2f0e24", x - 24, 355, 48, 4)
	box("ff794d", x - 24, 355, 47, 1)
	if lit:
		glow(V(x, 348), 25, "ff442e9a")
		box("8b2a27", x - 1, 343, 2, 12)
		g("efa469", "ffecab", [x - 5, 337, x + 5, 337, x + 8, 346, x - 8, 346])
		box("ffc39b", x - 7, 345, 14, 1.7)
		box("9d4036", x - 4, 353, 8, 1.5)
		glow(V(x, 346), 11, "ffac734c")
	else:
		for k in 2:
			box("f74c56", x - 7 + 11 * k, 345, 6, 10)
			box("ffb277", x - 7 + 11 * k, 345, 6, 1)


func _wash() -> void:
	grad("0c3241", "369e98", 917, 399, 460, 148)
	grad("0b2c4c", "1a4e64", 917, 518, 443, 24)
	for i in 24:
		box("031c3877", 919 + i * 18, 411, 1, 126)
	for j in 8:
		box("0a2b4385", 918, 411 + j * 18, 442, 1)
	for x in [1001, 1220]:
		box("08132a", x - 50, 429, 100, 9)
		for z in [x - 43, x + 43]:
			l("0b1930", [z, 409, z, 430], 2.)
		glow(V(x, 451), 115, "42bcb479", .85)
		g("bbfff133", "3fd3dc04", [x - 42, 435, x + 42, 435, x + 95, 535, x - 95, 535])
		box("0db1b1", x - 47, 434, 94, 5)
		box("e3fffe", x - 46, 435, 92, 3)
		glow(V(x, 438), 78, "a2f8ffd9", .13)
	# Narrow wall pipes, a brass valve and the slotted kick plate.
	# Thin shadows under the shelf and behind the machines keep the
	# fluorescent wall from merging into the enamel.
	grad("11293c00", "061329ad", 951, 462, 248, 12)
	grad("091c2c9e", "0a233100", 1235, 466, 68, 14)
	for x in [1129, 1139]:
		grad("0c2b3c", "bddad8", x, 418, 2.7, 55, 0)
		for y in [445, 463]:
			box("102439", x - 1, y, 5., 2.3)
			box("81b8b8", x, y, 1.3, 1.7)
	box("1a394e", 1092, 446, 22, 8)
	box("071426", 1093, 447, 20, 6)
	for j in 6:
		box("8bbab8", 1094 + 3 * j, 448, 1.8, 4.)
	grad("092238", "185774", 919, 541, 457, 20)
	for i in 8:
		var x := 946 + i * 60
		l("4dd4e98f", [x, 542, x + (x - 1150) * .091, 558], 1.)
	for x in [1001, 1220]:
		glow(V(x, 550), 90, "7beefdb2", .064)
	for i in 6:
		_machine(954 + 41 * i, 474)
	# Open shelving, detergent and folded linen.
	box("0e2542", 1237, 463, 59, 5)
	box("8befef", 1237, 463, 59, 1)
	box("121f37", 1241, 468, 2, 11)
	box("121f37", 1291, 468, 2, 11)
	for i in 4:
		_bottle(1246 + i * 14, 462, (i + 1) % 3)
	for x in [1209, 1338]:
		grad("15223d", "49798b", x, 507, 6, 35, 0)
	box("0c2440", 1200, 503, 150, 6)
	box("84dadf", 1200, 503, 148, 1.5)
	box("0c2746", 1212, 534, 124, 3.)
	for i in 3:
		var y := 501 - i * 6
		var x := 1253 + i % 2 * 6
		grad("76adb5", "30748a", x, y - 5, 43, 6)
		oval("458395", x + 42, y - 2.5, 2.4, 2.7)
		box("225577", x + 4, y - 5, 2., 5.)
		box("4b8a9b", x + 7, y - 5, .98, 5)
		box("1b4d67", x + 36, y - 5, .77, 5)
		box("d9eff0", 1253 + i % 2 * 6, y - 5, 42, 1)
	p("21537a", [1309, 480, 1345, 480, 1340, 503, 1314, 503])
	box("84cdd5", 1308, 479, 38, 3)
	for i in 6:
		box("448fa5", 1314 + i * 4, 484, 2, 16)
	for x in [964, 1172]:
		_bottle(x, 473, 2)
	# A tiny night office with half-drawn blinds and a task lamp.
	grad("27172e", "b35a36", 1346, 405, 179, 148)
	for i in 6:
		grad("2f1638aa", "77334a00", 1367 + i * 26, 468, 21, 73, 0)
		box("f991471f", 1367 + i * 26, 468, .93, 66)
	grad("382235", "8e5137", 1347, 547, 179, 10)
	glow(V(1447, 516), 72, "fc9421b1")
	g("ffcf7783", "ff8c5b14", [1439, 518, 1454, 518, 1483, 536, 1410, 536])
	box("381934", 1446, 517, 3, 18)
	oval("622627", 1447, 535, 11, 2.)
	g("f99932", "ffcf61", [1439, 504, 1455, 504, 1462, 519, 1432, 519])
	box("fff0a7", 1436, 518, 22, 2)
	for i in 5:
		var x := 1439 + i * 4.
		l("96402964", [x, 505, x + (i - 2) * 3, 517], .55)
	glow(V(1447, 518), 28, "fbc35d7d")
	box("25172b", 1382, 535, 104, 6)
	box("1f1429", 1392, 541, 5, 14)
	box("1f1429", 1474, 541, 5, 14)
	for j in 3:
		box("6a3038", 1396 + j % 2 * 4, 530 - j * 4, 24, 4)
		box("d58948", 1396 + j % 2 * 4, 530 - j * 4, 23, 1)


func _bottle(x: int, y: int, id: int) -> void:
	var color: String = ["0c3858", "91d7d2", "237b94"][id]
	var h := 15 + id * 3
	box(color, x - 5, y - h + 7, 10, h - 7)
	box(color, x - 3, y - h, 6, 9)
	box("19263e", x - 3, y - h, 6, 3)
	box("29aaaf" if id == 1 else "99cccb", x - 4, y - 9, 8, 6)
	p("282d4b56", [x + 1, y - 11, x + 5, y - 15, x + 5, y, x + 2, y])
	box("b0f9ebb0", x - 4, y - h + 8, .88, h - 9)
	box("e1fbf4", x - 2, y - h + 4, 1., 2)
	box("303051c0", x - 2, y - 7, 5, .8)
	box("2c456b", x - 1, y - 5, 2, .69)


func _machine(x: int, y: int) -> void:
	grad("83aaa6", "183354", x, y, 40, 66)
	grad("a3e1e931", "17334b07", x + 1, y + 13, 13, 42, 0)
	box("1a2e4d81", x + 1, y + 13, 1.4, 42)
	box("243551a3", x, y + 12, 40, .69)
	box("a6e2e7", x, y, 39, 1.7)
	box("0e3041", x + 1, y + 3, 37, 8)
	box("7cf9f9", x + 4, y + 6, 8, 1.6)
	for i in 4:
		box("a8eee2" if i < 3 else "f97d58", x + 20 + i * 4, y + 6, 2, 2)
	dot("0a192d", x + 20, y + 33, 18)
	dot("8caeb3", x + 20, y + 32, 16)
	# The washer's bright steel arc sits just under the reflected ceiling.
	var centre := V(x + 20, y + 33)
	for i in 28:
		var a := TAU * i / 28.
		var b := TAU * (i + 1) / 28.
		var light := .13 + .87 * pow(absf(cos(a + 1.13)), 6.)
		var hue := Color("0c2440").lerp(Color("e5fff2"), light)
		var r := Vector2.from_angle(a)
		var t := Vector2.from_angle(b)
		shade_shape(
			PackedVector2Array(
				[centre + 15. * r, centre + 17.3 * r, centre + 17.3 * t, centre + 15. * t]
			),
			PackedColorArray([hue.darkened(.49), hue, hue, hue.darkened(.55)])
		)
	dot("2f5b73", x + 20, y + 33, 14.7)
	dot("09213b", x + 20, y + 33, 13.1)
	p("579fb160", [x + 10, y + 27, x + 15, y + 22, x + 24, y + 22, x + 12, y + 41, x + 9, y + 37])
	l("b2fff481", [x + 17, y + 22, x + 22, y + 22], .71)
	box("b2fff462", x + 21, y + 43, .9, 1.2)
	oval("62b7d482", x + 14, y + 26, 3, 1.38)
	box("0f2a42", x + 32, y + 29, 4, 10)
	box("5896a5", x + 35, y + 29, 1, 9)
	box("122f49", x + 2, y + 56, 35, 8)
	for j in 2:
		box("337587", x + 7, y + 58 + j * 3, 26, .9)
	box("102740", x + 39, y + 2, 1, 65)
