extends "res://missions/tokyo/inn_plane.gd"
## Back walls, furniture and shallow reflections on the polished floors.
## Every room extends past its reveals so no gap opens on a pan.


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
	grad("562335", "ffb749", 978, 116, 67, 80)
	for j in 6:
		box("6021267b", 978, 119 + j * 12, 67, 1)
	grad("934132", "ffc160", 1070, 64, 460, 129)
	for j in 7:
		var x := 1080 + j * 63
		for i in 5:
			var y := 79 + i * 23
			box("80342260", x, y, 62, 1.1)
			box("c0663173", x + 31, y, 1., 22)
			box("ffe9ba18" if (i + j) % 3 else "901d2717", x + 1, y + 1, 29, 21)
		box("78242672", x, 71, 2, 124)
	# An amber glow slides along the paper without flattening the lattice.
	for x in [1166, 1264, 1451]:
		glow(V(x, 147), 104, "ffcf6991", 1.18)
	grad("492130f0", "461f3100", 1072, 68, 469, 55)
	grad("ac4923", "f3ab47", 928, 191, 610, 20)
	for x in range(927, 1550, 49):
		l("70302c67", [x, 192, x + (x - 1241) * .05, 210], .9)
	box("34102c", 928, 187, 603, 6)
	box("faaf62", 928, 193, 603, .94)
	place(V(-45, 0))
	oval("3b152679", 1368, 196, 112, 6)
	# Low table, seats, tea service and autumn ikebana.
	for x in [1292, 1428]:
		grad("472038", "261531", x, 147, 32, 39, 0)
		box("874038", x - 1, 146, 34, 2)
		box("30142b", x - 6, 172, 44, 7)
		for u in [x - 5, x + 30]:
			box("251329", u, 177, 4, 17)
	for x in [1326, 1400]:
		box("431528", x, 166, 6, 29)
		box("9c4833", x, 166, 1.6, 29)
		l("74272c", [x + 4, 195, x + 5, 207], 2.)
	box("422034", 1313, 163, 106, 7)
	box("a54630", 1317, 164, 99, 1.5)
	for x in [1326, 1405]:
		oval("5a251f", x, 162, 7, 1.2)
		box("672026", x - 3, 157, 6, 5)
		box("fff3bd", x - 3, 157, 6, 1)
	_branches()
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


func _branches() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 70129
	var twigs := [V(1336, 108), V(1354, 121), V(1364, 98), V(1397, 103), V(1407, 120), V(1380, 115)]
	for i in twigs.size():
		var tip: Vector2 = twigs[i]
		var neck := V(1365, 143)
		var joint := neck.lerp(tip, .59) + V(3 - i, 5)
		l("49102a", [1366, 151, joint.x, joint.y, tip.x, tip.y], 1.24)
		for j in 7:
			var side := -1. if j % 2 else 1.
			var node := joint.lerp(tip, j / 7.)
			var bud := node + V(side * rng.randf_range(4., 10.), -rng.randf_range(4., 9.))
			l("571f28", [node.x, node.y, bud.x, bud.y], .72)
			p(
				"972033" if j % 3 else "d74424",
				[bud.x, bud.y, bud.x + 3, bud.y - 4, bud.x + 1, bud.y + 1, bud.x - 4, bud.y - 2]
			)
	g("482241", "20142b", [1355, 143, 1376, 143, 1371, 162, 1358, 162])
	box("83252d", 1353, 142, 25, 3.)
	l("f99143", [1374, 146, 1371, 159], 1.)


func _wall_timber(x: int, y: int, h: int) -> void:
	grad("341328", "822f2a", x, y, 12, h, 0)
	box("ffae55", x + 11, y, 1, h)


func _lounge() -> void:
	grad("321130", "9b2241", 923, 233, 610, 144)
	for i in 28:
		var x := 933 + i * 21
		grad("62133200", "f55b711c", x, 240, 10, 126)
		box("74143879", x + 11, 243, 1., 128)
	# Downstage, two colours cross the dark wall.
	g("ff224a85", "ff754b09", [1136, 240, 1167, 240, 1343, 376, 1228, 376])
	g("f8497900", "d259888f", [1213, 243, 1234, 243, 1155, 376, 1010, 376])
	glow(V(1174, 325), 146, "eb165b81", .89)
	glow(V(1355, 304), 148, "ee5a4c56")
	for x in [977, 1061, 1371, 1455]:
		box("3b102e", x, 337, 67, 27)
		box("d13355", x, 333, 67, 5)
	box("f54755", 925, 366, 594, 2.4)
	grad("1e112e", "841e45", 924, 370, 618, 25)
	for x in [996, 1098, 1178, 1289, 1457]:
		g("fd255326", "ef528300", [x, 369, x + 14, 369, x + 16, 392, x - 15, 392])
	glow(V(1209, 381), 129, "fd406469", .13)
	# Pleated velvet wings, drawn in to frame the stage.
	for pos in [V(938, 1), V(1502, -1)]:
		place(V(pos.x, 241), 0., V(pos.y, 1.))
		_velvet()
	place(Vector2.ZERO)
	for x in [982, 1047, 1370, 1435]:
		_couch(x)
	for x in [1065, 1324, 1438]:
		_table(x, x != 1065)
	# A free microphone hints at the music between songs.
	oval("130d26", 1268, 373, 17, 3)
	l("110c22", [1268, 373, 1266, 316], 2.6)
	l("ff9c91", [1267, 364, 1266, 320], .6)
	l("22122a", [1260, 317, 1280, 304], 2.3)
	l("1f1026", [1277, 305, 1290, 312], 3.4)
	dot("141026", 1291, 312, 3.3)
	l("e99184", [1290, 310, 1293, 311], .64)
	# Amber silk pendant above the seating area.
	box("401327", 1058, 235, 2, 43)
	glow(V(1059, 279), 73, "ff4828cd")
	dot("ff8745", 1059, 279, 16.6)
	dot("ffb950", 1059, 279, 13.2)
	for i in range(-3, 4):
		var w := sqrt(16.5 * 16.5 - i * i * 16.)
		l("df5529aa", [1059 - w, 279 + i * 4, 1059 + w, 279 + i * 4], .9)
	box("60202a", 1052, 262, 14, 3)
	box("61202a", 1052, 294, 14, 3)
	glow(V(1059, 279), 27, "ffd3769b")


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
	g("84103b", "260c2b", [x, 376, x + 1, 342, x + 6, 337, x + 61, 337, x + 65, 343, x + 65, 376])
	l("fe776c", [x + 1, 346, x + 5, 340, x + 58, 340, x + 64, 343], 1.1)
	for i in 4:
		box("2b0b28", x + 5 + i * 15, 345, 2, 14)
		oval("fb644f", x + 11 + i * 15, 351, 1, 1)
	grad("af1641", "460922", x, 361, 65, 10)
	box("fa4c58", x, 361, 65, 1.2)


func _table(x: int, lit: bool) -> void:
	oval("180d24", x, 378, 16, 3)
	box("190e26", x - 2, 357, 4, 20)
	box("2f0e24", x - 24, 355, 48, 4)
	box("ff794d", x - 24, 355, 47, 1)
	if lit:
		glow(V(x, 348), 34, "ff442eeb")
		box("8b2a27", x - 1, 343, 2, 12)
		g("ff8d58", "fff389", [x - 5, 337, x + 5, 337, x + 8, 346, x - 8, 346])
		glow(V(x, 346), 13, "ffba7790")
	else:
		for k in 2:
			box("f74c56", x - 7 + 11 * k, 345, 6, 10)
			box("ffb277", x - 7 + 11 * k, 345, 6, 1)


func _wash() -> void:
	grad("082441", "2395a3", 917, 399, 460, 148)
	grad("0b2c4c", "1a4e64", 917, 518, 443, 24)
	for i in 24:
		box("031c3877", 919 + i * 18, 411, 1, 126)
	for j in 8:
		box("0a2b4385", 918, 411 + j * 18, 442, 1)
	for x in [1001, 1220]:
		box("08132a", x - 50, 429, 100, 9)
		for z in [x - 43, x + 43]:
			l("0b1930", [z, 409, z, 430], 2.)
		glow(V(x, 438), 114, "2de3eead", .64)
		g("bbfff133", "3fd3dc04", [x - 42, 435, x + 42, 435, x + 95, 535, x - 95, 535])
		box("0db1b1", x - 47, 434, 94, 5)
		box("e3fffe", x - 46, 435, 92, 3)
		glow(V(x, 438), 78, "a2f8ffd9", .13)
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
		grad("81c8ce", "38878d", 1253 + i % 2 * 6, y - 5, 43, 6)
		box("d9eff0", 1253 + i % 2 * 6, y - 5, 42, 1)
	p("21537a", [1309, 480, 1345, 480, 1340, 503, 1314, 503])
	box("84cdd5", 1308, 479, 38, 3)
	for i in 6:
		box("448fa5", 1314 + i * 4, 484, 2, 16)
	dot("10152a", 1325, 448, 14)
	dot("afe2da", 1325, 448, 11)
	l("093145", [1325, 439, 1325, 448, 1330, 445], 1.3)
	for x in [964, 1172]:
		_bottle(x, 473, 2)
	# A tiny night office with half-drawn blinds and a task lamp.
	grad("4f2737", "de8346", 1359, 405, 168, 148)
	grad("382235", "8e5137", 1365, 547, 161, 10)
	for j in 10:
		grad("21152e", "653645", 1367, 417 + j * 7, 155, 6.5)
		box("f39346", 1367, 423 + j * 7, 155, 1.)
	for x in [1384, 1493]:
		box("532032", x, 415, 1, 86)
	box("1b1127", 1493, 491, 2, 15)
	oval("e18453", 1493, 506, 1.8, 3)
	glow(V(1447, 516), 65, "ffad27d1")
	box("381934", 1446, 517, 3, 18)
	oval("622627", 1447, 535, 11, 2.)
	g("f99932", "ffcf61", [1439, 504, 1455, 504, 1462, 519, 1432, 519])
	box("fff0a7", 1436, 518, 22, 2)
	glow(V(1447, 518), 28, "fbc35df1")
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


func _machine(x: int, y: int) -> void:
	grad("4e9db1", "154365", x, y, 40, 66)
	box("a6e2e7", x, y, 39, 1.7)
	box("0e3041", x + 1, y + 3, 37, 8)
	box("7cf9f9", x + 4, y + 6, 8, 1.6)
	for i in 4:
		box("a8eee2" if i < 3 else "f97d58", x + 20 + i * 4, y + 6, 2, 2)
	dot("0a192d", x + 20, y + 33, 18)
	dot("6aafb9", x + 20, y + 32, 16)
	dot("2f5b73", x + 20, y + 33, 14.7)
	dot("09213b", x + 20, y + 33, 13.1)
	oval("62b7d481", x + 14, y + 26, 4, 2)
	box("0f2a42", x + 32, y + 29, 4, 10)
	box("5896a5", x + 35, y + 29, 1, 9)
	box("122f49", x + 2, y + 56, 35, 8)
	for j in 2:
		box("337587", x + 7, y + 58 + j * 3, 26, .9)
	box("102740", x + 39, y + 2, 1, 65)
