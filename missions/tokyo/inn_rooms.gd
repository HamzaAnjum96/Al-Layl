extends "res://missions/tokyo/inn_plane.gd"
## Back walls, furniture and shallow reflections on the polished floors.
## Every room extends past its reveals so no gap opens on a pan.
const SPOTS := [1291, 1368, 1445]

# Velvet gathers at the tie, then falls forward. Vary both the nap and
# the spacing of the folds so the edges stay soft at full magnification.
const DRAPE := [
	# height, width, reflected light
	[0, 93, .43],
	[15, 91, .78],
	[28, 88, .94],
	[41, 81, .91],
	[56, 69, .8],
	[67, 55, .67],
	[76, 42, .42],
	[81, 44, .76],
	[99, 54, .98],
	[134, 59, .38]
]
const RIDGES := [0., .14, .35, .53, .79, 1.]


# Lamps and furnishings share this coordinate system. Camera movement
# continues in Photo mode even when the room simulation has stopped.
func _ready() -> void:
	set_notify_transform(true)
	_project_light()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_project_light()


func _project_light() -> void:
	var pose := global_transform
	material.set_shader_parameter("plane", Vector3(pose.origin.x, pose.origin.y, 1. / pose.x.x))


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
			_neighbour(x, y, j, i, lit)
		grad("292745", INK, 1549, y + 116, 435, 14)
		l("526092", [1550, y + 116, 1903, y + 116], 1.2)
		_condenser(y, j)
	post(1596, 19, 12, 743, "5e709a")


# Five different neighbours behind the eaves of the inn. Keep these
# values below the lightest window on the playable front elevation.
func _neighbour(x: float, y: float, j: int, i: int, lit: bool) -> void:
	var warm := "e39769" if lit else "5e6ca0"
	var shade := "461f35" if lit else "10112e"
	var style := (3 * j + i) % 4
	var drop := [8, 47, 29, 0][style] as int
	grad("111028ab", "13173600", x + 9, y + 33, 48, 54)
	if drop > 0:
		grad("1a1734", shade, x + 9, y + 33, 48, drop)
		for k in range(0, drop, 4):
			box(Color(warm, .48), x + 9, y + 33 + k, 47, .7)
		box("0d0d24", x + 9, y + 33 + drop, 48, 2)
		box(warm, x + 37, y + 34 + drop, 19, .5)
	if style == 3 or lit:
		p(shade, [x + 9, y + 33, x + 20, y + 33, x + 14, y + 87, x + 17, y + 108, x + 9, y + 108])
		grad(warm, shade, x + 50, y + 34, 7, 74, 0)
		box("101027", x + 15, y + 105, 38, 3)
		for k in 5:
			var h := 4 + (j * 19 + k * 7) % 12
			box("16112b", x + 29 + k * 4, y + 106 - h, 3, h)
	# A narrow reflection of the train cables in the top pane.
	p("9dbef51d", [x + 9, y + 44, x + 32, y + 33, x + 38, y + 33, x + 9, y + 50])
	box("100e25", x + 28, y + 31, 4, 78)
	box("100e25", x + 9, y + 86, 48, 2)
	box("090b2194", x - 4, y + 118, 73, 8)
	grad("252643", "100e22", x - 2, y + 110, 66, 8)
	box(warm, x, y + 110, 60, .85)
	box("b2bfff", x + 3, y + 110, 7 + j, .56)


func _condenser(y: float, j: int) -> void:
	var edge := ["7781ad", "ce726e", "615987", "596098", "5e89ba"][j] as String
	box("08091ebd", 1557, y + 47, 39, 35)
	grad("393954", "12122d", 1559, y + 41, 37, 34, 0)
	grad("454765", "171631", 1560, y + 42, 34, 32)
	box(edge, 1559, y + 41, 36, .96)
	box("c5d4ec9e", 1561, y + 41, 7 + j * 2, .65)
	dot("615472", 1575, y + 59, 14.7)
	dot("0a0c26", 1575, y + 58, 14.)
	for k in 5:
		var a := k * TAU / 5. + j * 1.3
		var r := Vector2.from_angle(a)
		var t := r.orthogonal()
		var c := V(1575, y + 58)
		fill_shape(
			PackedVector2Array(
				[c + r * 2., c + r * 10. + t * 6., c + r * 12.4, c + r * 8. - t * 2.]
			),
			Color("2c2c47")
		)
	dot("444566", 1575, y + 58, 3.1)
	for k in 9:
		box("19172c", 1561, y + 46 + k * 3, 28, 1.15)
		box(edge, 1561, y + 46 + k * 3, 28, .45)
	box("0b0e27", 1591, y + 45, 3.2, 22)
	box(edge, 1591, y + 46, 3.2, 5)
	box("101128", 1557, y + 75, 38, 2)
	box(edge, 1557, y + 75, 17, .66)
	for offset in [0, 5]:
		var tube := [1586 + offset, y + 75, 1586 + offset, y + 101, 1601 + offset, y + 116]
		l("0c0d27", tube, 3.2)
		l("383957", tube, 1.25)
		box(edge, 1585 + offset, y + 96, 3, 2)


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
	_screen_ink()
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
	_tea_service()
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


# A continuous landscape printed across the screens, behind the wooden ribs.
# The lower ridge and the pagoda fade into the same amber mist as the paper.
func _screen_ink() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 225
	# Block-printed sun and two bands of cloud run beneath the screen ribs.
	# Use transparent pigment so individual lamps still model the paper.
	oval("f1914661", 1232, 126, 17., 16.8)
	oval("cf2929e4", 1232, 126, 14.6, 14.5)
	oval("e84924b5", 1232, 125, 13.7, 13.8)
	for x in [1165, 1220, 1279, 1386, 1451]:
		var y := rng.randf_range(108., 127.)
		box("ffeda374", x, y, rng.randf_range(18., 37.), 1.3)
		box("ffdc9596", x-11, y + 2., rng.randf_range(10., 29.), .75)
	# The fine ink of the cranes at left and right broadens into the
	# much darker clusters of cedar needles on the near ridge.
	for bird: Vector2 in [V(1151, 133), V(1166, 126), V(1406, 121), V(1418, 129), V(1430, 124)]:
		var x := bird.x
		var y := bird.y
		p("78202bde", [x-5,y-1,x-1,y-1,x+1,y,x+4,y-4,x+6,y-5,x+1,y+2])
	for layer in 2:
		var y := 148. + 12. * layer
		var path := [1112., 177.]
		for j in 98:
			var x := 1112. + 4.1 * j
			var ridge := 10. * sin(x * .05 + layer) + 4. * sin(x * .11 - layer)
			path.append_array([x, y + ridge + rng.randf_range(-1.8, 1.8)])
		path.append_array([1509.7, 177.])
		g("a43525a0" if layer == 0 else "81302d8f", "cb502c14", path)
	l("8b201b86", [1211, 118, 1211, 146], .8)
	for i in 3:
		var y := 124 + i * 6
		var w := 7. + 2. * i
		p(
			"71221fd3",
			[
				1211 - w,
				y,
				1211 - 4,
				y + 1,
				1211,
				y - 3,
				1215,
				y + 1,
				1211 + w,
				y,
				1216,
				y + 3,
				1206,
				y + 3
			]
		)
		box("83241ec8", 1208 - i, y + 3, 6 + 2 * i, 3.)
	for group: int in [1132, 1160, 1183, 1251, 1432, 1452, 1492]:
		for i in 5:
			var x := group + rng.randf_range(-11., 11.)
			var h := rng.randf_range(13., 31.)
			var top := 177. - h
			l("6f2027bb", [x, top, x, 177.], .78)
			for tier in 5:
				var y := top + h * (.06 + tier * .165)
				var reach := (tier + 1.3) * .055 * h
				p("6a19289a", [x,y-2, x-reach,y+3, x-reach*.45,y+2, x,y+3, x+reach,y+4, x+1.,y])
	for i in 20:
		var x := rng.randf_range(1130., 1470.)
		box("ffed9869", x, rng.randf_range(143., 174.), rng.randf_range(7., 33.), .74)


func _tea_service() -> void:
	# Lacquer tray, a cast-iron kettle and celadon bowls.
	g("8c3d2e", "4f1e28", [1318, 160, 1414, 160, 1419, 163, 1313, 163])
	oval("2f0e2c", 1344, 161, 12, 1.7)
	l("381831", [1338, 153, 1339, 147, 1342, 145, 1346, 145, 1349, 147, 1350, 153], 1.1)
	p("30132c", [1339, 158, 1334, 155, 1331, 152, 1334, 152, 1340, 154])
	oval("2b1429", 1344, 156, 7.4, 5.)
	oval("7f3431", 1344, 152, 5., 1.5)
	oval("3a1526", 1344, 150, 1.8, 1.2)
	l("d87f42", [1338, 156, 1340, 154], .89)
	for x in [1326, 1392, 1405]:
		oval("39152a", x, 162, 6., 1.)
		g("44606b", "f4be71", [x - 4, 156, x + 4, 156, x + 2, 161, x - 2, 161], 0)
		oval("ffda98", x, 156, 4, 1.)
		oval("522328", x, 156, 3, .56)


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
	_painted_silk()
	_fans()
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
	_stage()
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
		# Retain the barrel when a bulb breaks. The moving cone, bright
		# aperture and its reflection are all supplied by the same pass.
		box("110c24", x + 2, 251, 2.5, 9)
		p("130f25", [x-6,265, x,255, x+11,255, x+6,267])
		g("29122d", "952d47", [x-4,264, x+1,256, x+9,256, x+5,267], 0)
		l("ff886c", [x+9,256,x+4,266], .74)
		l("bf525c", [x-4,263,x+1,256], .53)
		dot("1c142c", x+5, 259, 2.4)
		dot("f79774", x+5.4, 258.6, .71)
		oval("1a0c22", x, 266.4, 6., 2.2)
		oval("8b3141", x, 267., 4.8, 1.6)
		oval("30132c", x, 267., 4.2, 1.1)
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


# Silk and gold leaf make one broad field behind the singer. Reserve
# the clear patch between the plum branches for her face and microphone.
func _painted_silk() -> void:
	grad("3e0c32", "c13a48", 960, 255, 164, 81)
	grad("85103700", "ff8747", 976, 262, 148, 57)
	grad("fc7445", "521432", 976, 317, 148, 19)
	glow(V(1075, 307), 78., "ffcf814d", .69)
	# Mountains in the mist. The head moves across almost empty silk
	# while narrow reflections below the horizon break up the wash.
	g("84243a", "d9414a", [982,326, 982,312, 1003,300, 1024,308,
		1035,307, 1064,321, 1080,325, 1095,319, 1123,309, 1123,327])
	g("40122e", "971736", [956,326, 956,310, 994,306, 1018,317,
		1045,322, 1051,326, 1082,327, 1114,316, 1124,314, 1124,330, 956,330])
	grad("b03246", "3c0d2e", 966, 325, 158, 11)
	for cloud in [[995,293,39],[1018,302,27],[1090,280,33],[979,275,45],[1008,318,43]]:
		var x: int = cloud[0]
		var y: int = cloud[1]
		var w: int = cloud[2]
		p("ffae6b69", [x,y, x+w*.83,y-1.4, x+w,y, x+w*.35,y+.7])
		box("ffc17872", x+w*.3, y+1.6, w*.56, .55)
	for i in 16:
		var x := 1014. + fposmod(39.71*i, 87.)
		box("ffb86673", x, 325.6 + fposmod(5.4*i, 8.), 17. - i*.7, .49)
	for x in [997,1031,1065,1099]:
		box("54112e7e", x, 255, 1., 80)
		box("ffb4557f", x+1., 255, .54, 80)
	# Lacquer bough with blossom sprays painted into the screen.
	p("2a102c", [968,301, 992,285, 1013,278, 1027,259, 1020,278,
		1045,275, 1037,278, 1013,281, 992,293, 975,312])
	p("421432", [970,265, 995,269, 1008,281, 995,272, 970,271])
	p("361125", [1123,256, 1109,271, 1101,271, 1082,287, 1102,274,
		1113,274, 1123,268])
	for twig in [[994,289,1001,291,1017,288],[1014,279,1034,283,1041,289],
			[989,268,1007,270,1018,263],[1100,272,1097,265,1085,258],
			[1117,268,1110,281,1112,289],[1110,274,1109,259,1104,256]]:
		l("39132b", twig, .94)
	for spray: Vector2 in [V(1003,290),V(1027,280),V(1012,266),V(1108,280),V(1095,267),V(1035,286)]:
		for i in 5:
			var angle := spray.x+2.39*i
			var tip := spray + Vector2.from_angle(angle)*V(4.,2.9)*sqrt(float(i))
			var hue := "ff976c" if i % 2 else "d52c4c"
			# Taper each blossom and leave air between the petals.
			for k in 5:
				var axis := Vector2.from_angle(k*TAU*.2+angle)
				var edge := tip + axis * (3.1 if i < 3 else 2.)
				var mid := tip.lerp(edge, .65)
				var half := axis.orthogonal() * 1.12
				fill_shape(PackedVector2Array([tip, mid+half, edge, mid-half]),Color(hue))
			oval("ffd19a", tip.x, tip.y, .72, .7)
	# The mounting recess and brass pin remain after the painted
	# folding fan comes down. Its leaves are drawn in front of this.
	grad("3a0c28", "741633", 1172, 267, 106, 68)
	for i in 13:
		var x := 1172. + i * 8.
		box("230c25", x, 267, 1.42, 68)
		box("c5465099", x+1.4, 268, .72, 66)
	for y in [267, 328]:
		box("2e0a24", 1170, y, 108, 3.4)
		box("e6864f99", 1170, y, 108, .87)
	dot("3c0c22", 1223, 330, 3.)
	dot("ffb264", 1223, 329.4, 1.15)


func _fans() -> void:
	var leaf := V(1415,335)
	var span := 51.
	var height := 46.
	var prior := leaf + V(-span,0.)
	for i in range(1, 21):
		var angle := PI + PI * i / 20.
		var next := leaf + Vector2.from_angle(angle)*V(span,height)
		var hue := "521336b8" if i % 2 == 0 else "250d2c9e"
		g(hue, "f9775924", [prior.x,prior.y, next.x,next.y, leaf.x,leaf.y])
		l("ed795487", [prior.x,prior.y, next.x,next.y], .87)
		l("f7866995" if i % 2 else "d8455358", [leaf.x,leaf.y,next.x,next.y], .64)
		for r: float in [.54, .82, .88]:
			var a := leaf.lerp(prior, r)
			var b := leaf.lerp(next, r)
			l("f2845774", [a.x,a.y,b.x,b.y], .52)
		var stud := leaf.lerp(prior, .94)
		oval("ffbc6da1", stud.x, stud.y, .76, .7)
		prior = next
	oval("461031", leaf.x, leaf.y, 8., 7.)
	oval("f4a554bc", leaf.x, leaf.y-1., 5., 4.)
	oval("671633", leaf.x, leaf.y, 4., 3.)


func _velvet() -> void:
	var warp := [0., .23, .48, .58, .86, 1.]
	var face := [
		Color("1c0b23"),
		Color("531032"),
		Color("a41542"),
		Color("ea3657"),
		Color("581034"),
		Color("1c0b23")
	]
	for i in RIDGES.size() - 1:
		var fold: float = float(RIDGES[i + 1]) - RIDGES[i]
		for j in DRAPE.size() - 1:
			var top: Array = DRAPE[j]
			var hem: Array = DRAPE[j + 1]
			for k in warp.size() - 1:
				var a: float = RIDGES[i] + fold * warp[k]
				var b: float = RIDGES[i] + fold * warp[k + 1]
				var xy := PackedVector2Array(
					[
						V(top[1] * a, top[0]),
						V(top[1] * b, top[0]),
						V(hem[1] * b, hem[0]),
						V(hem[1] * a, hem[0])
					]
				)
				shade_shape(
					xy,
					PackedColorArray(
						[
							face[k].darkened(1. - top[2]),
							face[k + 1].darkened(1. - top[2]),
							face[k + 1].darkened(1. - hem[2]),
							face[k].darkened(1. - hem[2])
						]
					)
				)
	# Silk cord and a fringed brass tassel.
	for j in [0, 2]:
		l("c05637", [1, 74 + j, 21, 77 + j, 35, 76 + j, 43, 74 + j], 1.7)
		l("ffc878", [5, 74 + j, 28, 76.3 + j], .63)
	l("f79751", [36, 75, 46, 81, 51, 88, 54, 97], 1.)
	l("af4633", [34, 76, 43, 84, 45, 94], .82)
	oval("fac169", 54, 96, 3.4, 2.3)
	g("f69951", "a6382c", [52, 98, 56, 98, 62, 109, 51, 111], 0)
	l("ffde96", [54, 98, 56, 109], .94)


func _stage() -> void:
	# Scalloped inlay on the lower rail, behind the microphone and booths.
	for j in 3:
		for i in 12:
			var x := 1147. + 21. * i + 10.5 * (j % 2)
			var y := 350. + j * 6.1
			for r in [4., 6.9, 9.9]:
				var prev := V(x - r, y)
				for k in range(1, 9):
					var next: Vector2 = V(x, y) + Vector2.from_angle(PI + PI * k * .125) * r
					l("ef775426", [prev.x, prev.y, next.x, next.y], .36)
					prev = next
	# In the far wall a line of brass fins catches the stage lights.
	for i in 19:
		var x := 1168 + i * 15
		box("ff996345", x, 330 - i % 3 * 3, .81, 5 + i % 3 * 3)
	for x in [1054, 1324, 1438]:
		g("d945586f", "ff375600", [x - 12, 366, x + 10, 366, x + 17, 392, x - 22, 392])
		oval("ff4a6538", x, 375, 40, 5.)
		box("ff9d8363", x - 13, 375, 27, .86)
		box("ff7f8652", x + 3, 378, 18, .63)
		box("ffd49736", x - 16, 382, 17, .7)
	for i in 10:
		var x := 993. + i * 52.
		l("1709229c", [x, 365, x + (x - 1240.) * .078, 391], .67)
	# Projected outline of the raised stage on the glossy floor.
	g("43132d", "2d1335", [1191, 364, 1340, 364, 1352, 381, 1176, 381])
	grad("fb45594b", "69133300", 1191, 365, 150, 15)
	for i in 9:
		var x := 1193 + 16 * i
		l("120a2287", [x, 365, x + (x - 1265.) * .17, 381], .49)
		l("fa8c7129", [x+1, 365, x + (x - 1265.) * .17 + 1, 381], .43)
	grad("100a20", "25132a", 1176, 381, 176, 6)
	box("fe844ba3", 1176, 381, 176, .87)
	box("ffb49076", 1252, 381, 49, .98)
	for x in [1206, 1230, 1254, 1278, 1302, 1326]:
		oval("ff916180", x, 385, 1.4, .74)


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
	oval("140a219f", x, 379, 30, 3.)
	oval("170c22", x, 377, 13, 2.3)
	oval("cc5268", x, 376, 9, .64)
	box("64213a", x - 1, 359, .79, 16)
	g("4b182b", "db6341", [x - 20, 353, x + 20, 353, x + 24, 355, x - 24, 355])
	for j in [-1, 1]:
		var u: int = x + j * 14
		oval("2c0e228f", u, 354, 6, .93)
		oval("ffc090", u, 353.5, 3, .63)
		l("ffc6a6", [u, 348, u, 353], .43)
		g("ffccc0ab", "fa4e6ade", [u - 5, 342, u + 5, 342, u, 349])
		box("ffe6bc", u - 5, 342, 10, .6)
		l("ffdfae", [u - 3, 344, u, 348], .48)
		if j == 1:
			l("cb914d", [u + 3, 344, u + 6, 339], .48)
			oval("af1a30", u + 4, 342, 1.5, 1.5)


func _wash() -> void:
	grad("0c3241", "369e98", 917, 399, 460, 148)
	grad("0b2c4c", "1a4e64", 917, 518, 443, 24)
	for i in 24:
		box("031c3877", 919 + i * 18, 411, 1, 126)
	for j in 8:
		box("0a2b4385", 918, 411 + j * 18, 442, 1)
	# Bevels on glazed subway tile are strongest close to each strip light.
	for y in [448, 466, 484, 502, 520]:
		for x in [1001, 1220]:
			grad("64bdc200", "b7f3e24c", x - 64, y, 64, .81, 0)
			grad("b7f3e24c", "64bdc200", x, y, 64, .81, 0)
	grad("13223900", "11243d8d", 1270, 418, 76, 127, 0)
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
	# Painted service bands sit above the dials, below the reflection
	# of the tile. Each wash is the same machine with a separate load.
	for i in 6:
		var x := 954 + 41 * i
		box("192b4896", x + .5, 486.6, 38., 1.)
		grad("57d8ca", "ffce80" if i % 2 else "5aaacd", x + .5, 487.6, 38., 1.2, 0)
		box("112137", x + 26, 494., 7., 2.5)
		box("efa559", x + 26, 494., 7., .52)
	# Open shelving, detergent and folded linen.
	g("0b273c83", "15274400", [1238, 466, 1295, 466, 1312, 494, 1242, 494])
	g("0c243e83", "10294708", [1205, 504, 1344, 504, 1350, 540, 1213, 540])
	g("0e2341ab", "0d41541f", [1199, 476, 1207, 484, 1207, 540, 1199, 540])
	box("0e2542", 1237, 463, 59, 5)
	box("8befef", 1237, 463, 59, 1)
	box("121f37", 1241, 468, 2, 11)
	box("121f37", 1291, 468, 2, 11)
	for i in 4:
		_bottle(1246 + i * 14, 462, (i + 1) % 3)
	for x in [1209, 1338]:
		grad("15223d", "49798b", x, 507, 6, 35, 0)
	g("367c8e", "9ae2e3", [1208, 499, 1343, 499, 1350, 503, 1200, 503])
	box("0c2440", 1200, 503, 150, 6)
	box("84dadf", 1200, 503, 148, 1.5)
	box("0c2746", 1212, 534, 124, 3.)
	_linen()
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
	# Rim light on the desk and a pool of lamplight beneath the blind.
	grad("37162d9a", "71212700", 1347, 483, 159, 43)
	grad("42152b", "a74326", 1356, 492, 5., 53, 0)
	l("ffb5628a", [1361, 492, 1361, 542], .67)
	box("25172b", 1382, 535, 104, 6)
	box("e79757", 1385, 535, 99, 1.)
	box("ffffa0", 1437, 535, 20, .73)
	grad("522236", "22192e", 1396, 541, 79, 12)
	box("1f1429", 1392, 541, 5, 14)
	box("1f1429", 1474, 541, 5, 14)
	for j in 3:
		box("6a3038", 1396 + j % 2 * 4, 530 - j * 4, 24, 4)
		box("d58948", 1396 + j % 2 * 4, 530 - j * 4, 23, 1)


# The folded linen and towel drape across the front of the table while
# the basket sits further back. Cool highlights follow the folds.
func _linen() -> void:
	oval("122842a9", 1284, 502, 39, 2.8)
	for i in 3:
		var y := 502 - i * 6
		var x := 1253 + i % 2 * 6
		var edge := "14748a" if i == 1 else "174c75"
		grad("7abcbf", "347087", x, y - 6, 43, 6)
		oval("448395", x + 42, y - 3, 2.4, 3)
		oval(edge, x + 1, y - 3, 2., 2.7)
		box(edge, x, y - 4, 9, 1.)
		box("142844af", x + 1, y - .7, 40, .7)
		for stripe in [x + 6, x + 34]:
			box(edge, stripe, y - 6, 1.5, 5.4)
			box(edge, stripe + 3, y - 6, .68, 5.3)
		box("cdebe8", x, y - 6, 42, .9)
		box("97d5ce", x + 15, y - 5, 15, .39)
	oval("122842c8", 1329, 502, 22, 2)
	g("1c6984", "143354", [1308, 480, 1345, 480, 1340, 502, 1314, 502])
	g("7bc2ca59", "2d627500", [1308, 480, 1329, 480, 1330, 502, 1314, 502], 0)
	for i in 7:
		var x := 1313 + i * 4
		l("132949", [x, 483, x + (1327 - x) * .21, 499], 1.65)
	for i in 3:
		box("438392", 1311 + i, 485 + i * 5, 33 - i * 2, 1.5)
	oval("0a1930", 1327, 480, 19, 2.8)
	g(
		"3f90a1",
		"1b4960",
		[1312, 480, 1313, 476, 1317, 475, 1318, 471, 1326, 474, 1332, 473, 1338, 478, 1341, 480]
	)
	l("91ccc9", [1313, 476, 1317, 475, 1319, 472, 1326, 474], .9)
	grad("a0d9d5", "306888", 1307, 479, 39, 3.)
	p("0c2938ad", [1321, 481, 1338, 481, 1343, 504, 1325, 506])
	g(
		"c8e9dc",
		"4e7e8c",
		[1321, 480, 1325, 476, 1334, 476, 1336, 479, 1337, 505, 1330, 507, 1327, 505, 1322, 506]
	)
	g("5f999d", "2f5571", [1326, 478, 1326, 505, 1321, 506], 0)
	l("265874", [1322, 501, 1327, 500, 1331, 502, 1336, 501], 1.03)
	l("2e6176", [1322, 503, 1327, 502, 1331, 504, 1336, 503], .49)
	box("d3eeea", 1322, 479, 13, .85)
	l("ecfff5bd", [1335, 481, 1336, 499], .67)


func _bottle(x: int, y: int, id: int) -> void:
	var color: String = ["0c3858", "91d7d2", "237b94"][id]
	var h := 15 + id * 3
	oval("12314e91", x + 2, y, 7, .86)
	p(
		color,
		[x - 5, y - h + 7, x - 2, y - h + 4, x + 3, y - h + 4, x + 5, y - h + 7, x + 5, y, x - 5, y]
	)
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
	# Different amounts of fabric behind convex glass. The same tube is
	# reflected further left in each successive machine.
	if x % 3 != 2:
		var h := 35 + x % 3 * 3
		g(
			"21506b",
			"0c233d",
			[
				x + 8,
				y + 34,
				x + 12,
				y + h,
				x + 17,
				y + h - 2,
				x + 22,
				y + h + 2,
				x + 26,
				y + h - 1,
				x + 32,
				y + 32,
				x + 30,
				y + 40,
				x + 24,
				y + 44,
				x + 16,
				y + 44,
				x + 10,
				y + 40
			]
		)
		l("77d8e560", [x + 12, y + h, x + 17, y + h - 2, x + 21, y + h + 2], .84)
	var slip := clampf((1060. - x) * .032, -3., 3.)
	var u := x + 20. + slip
	g(
		"8ce8ec77",
		"4284a500",
		[u - 6, y + 24, u, y + 22, u + 6, y + 24, u - 7, y + 39, u - 8, y + 31]
	)
	l("b7fff9b4", [u - 5, y + 24, u, y + 23, u + 5, y + 24], .87)
	l("65b7d0a3", [x + 20, y + 45, x + 25, y + 44, x + 28, y + 41], .56)
	oval("9ddbe2af", u - 5, y + 26, 1.8, .94)
	box("0f2a42", x + 32, y + 29, 4, 10)
	box("5896a5", x + 35, y + 29, 1, 9)
	box("122f49", x + 2, y + 56, 35, 8)
	for j in 2:
		box("337587", x + 7, y + 58 + j * 3, 26, .9)
	box("102740", x + 39, y + 2, 1, 65)
