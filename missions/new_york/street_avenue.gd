extends "res://src/batch/plane.gd"
## Fixed street architecture, steel and wet paving. All reflective strips
## derive from their source, without needing a second world viewport.
const TEXT := preload("res://art/Text.ttf")
const LAMPS := [Vector2(273, 689), Vector2(1348, 697)]
const GLOBES := [Vector2(54, 715), Vector2(186, 715)]
const STEAM := Vector2(1191, 822)
const HYDRANT := Vector2(355, 771)
const SIGN := Rect2(1412, 674, 176, 35)
var broken: Dictionary = {}
var blade := 1.
var marquee := 1.


func _label(text: String, at: Vector2, size: float, color: String) -> void:
	place(at, 0., Vector2.ONE * size / 40.)
	draw_string(TEXT, V(-198, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 396., 40, Color(color))
	place(Vector2.ZERO)


func _ripple(x: float, y: float, width: float, c: Color, length := 110.) -> void:
	# Flat brush strokes break each long pillar horizontally. The broad
	# base remains dim enough for moving chrome to glance over the paint.
	var haze := Color(c, c.a * .46)
	var fade := Color(c, 0.)
	g(haze, fade, [x - width * .63, y, x + width * .39, y, x + width * .85, y + length, x - width * 1.1, y + length])
	glow(V(x, y + 13), width * 1.4, Color(c, c.a * .38), .83)
	for j in 14:
		var depth := j / 14.
		var offset := sin(x * 17.17 + j * 14.14) * width * (.24 + depth * .25)
		var a := x + offset
		var b := y + length * depth
		var r := width * (.4 + .55 * sin(j * 68.39 + x * .02))
		var d := 1.9 + 2. * absf(cos(j * 2.008))
		var pen := Color(c, c.a * (1. - .72 * depth))
		p(pen, [a - r, b, a - .22 * r, b - d * .21, a + r, b + .5, a + .12 * r, b + d])


func _road() -> void:
	g("413d60", "231533", [0, 759, 1600, 759, 1600, 800, 0, 800])
	g("232441", "060b24", [0, 791, 1600, 791, 1600, 930, 0, 930])
	for x in range(-60, 1700, 65):
		var offset := (x - 817) * .033
		l("130e2c", [x, 759, x + offset, 788], 2.1)
		l("79749e8a", [x + 1.4, 759, x + offset + 1.4, 788], .8)
	l("cbc6e184", [0, 769, 1600, 769], .7)
	l("07091c", [0, 788, 1600, 788], 6.)
	l("8b8ba9", [0, 785, 1600, 785], 1.7)
	# Angled streetcar paint across the right-hand lane.
	for i in 7:
		var y := 798. + i * 16.
		var x := 1280. + i * 17.
		var w := 128. + i * 8.
		p("a5b0c877", [x, y, x + w, y, x + w + 12, y + 8 + i * .65, x + 9, y + 8 + i * .65])
	for x in range(-100, 1750, 183):
		p("c09859ad", [x, 849, x + 102, 849, x + 114, 851, x + 4, 851])
	_ripple(135., 792., 103., Color("649de3a3"))
	_ripple(527., 792., 75., Color("9579c775"))
	_ripple(918., 792., 46., Color("494bcc9a"))
	_ripple(1207., 792., 61., Color("577beb7a"))
	if blade > .001:
		g(Color("fa193788", .50 * blade), Color("e2372c", .02), [242, 760, 405, 760, 457, 793, 190, 793])
		_ripple(322., 790., 108., Color("ff1841", .87 * blade), 167.)
		_ripple(278., 790., 34., Color("ff6e51", .68 * blade), 118.)
	if marquee > .001:
		g(Color("8ffce1", .67 * marquee), Color("51c8bc", .14), [625, 760, 961, 760, 1052, 787, 543, 787])
		_ripple(794., 786., 152., Color("24ead1", .68 * marquee), 156.)
		_ripple(702., 786., 38., Color("c8ffb1", .57 * marquee), 132.)
		_ripple(873., 786., 42., Color("83fae8", .49 * marquee), 86.)
	for x in [454, 582, 1001, 1136]:
		_ripple(x, 786., 31., Color("ff8a3b83"), 77.)
	g("ffae4caa", "f38c3929", [730, 760, 875, 760, 909, 785, 698, 785])
	_ripple(790., 789., 70., Color("ff922aa2"), 111.)
	if not broken.has(&"diner"):
		_ripple(1500., 787., 104., Color("ff4c388d"), 120.)
	for i in 2:
		if not broken.has(i):
			_ripple(LAMPS[i].x, 790., 40., Color("ffd2809e"), 101.)
		if not broken.has(2 + i):
			_ripple(GLOBES[i].x, 790., 25., Color("1aff9d85"), 94.)
	for i in 128:
		var x := fposmod(1120. * i + sin(i * 9.3) * 190., 1610.)
		var y := 794. + fposmod(i * 43.53, 109.)
		var spread := 17. + 24. * sin(i * 2.3)
		p("090d26af", [x - 2 * spread, y, x, y - 1.1, x + spread, y, x + 2, y + 1.8])
		if i % 5 == 0:
			l("c1d6f666", [x - spread * .45, y + 2.1, x + spread * .2, y + 2.3], .86)
	# Front curb and a sewer grate catch the glow.
	p("08091e", [0, 896, 1600, 889, 1600, 927, 0, 927])
	l("4f5086", [0, 896, 1600, 889], 2.)
	place(STEAM, 0., V(1., .235))
	dot("817693", 0, 0, 46.)
	dot("080b26", 0, -1, 45.)
	dot("44405b", 0, 0, 40.)
	dot("0b0c20", 0, -1, 37.)
	for i in range(-6, 7):
		var a := sqrt(1190. - i * i * 25.)
		box("726885", i * 5., -a, 2., a * 2.)
	place(Vector2.ZERO)


func _el() -> void:
	# Rails and the front web of the elevated line. Keep every window
	# above the truss, including the blind and the lower sash.
	box("09091a", 0, 647, 1600, 18)
	g("424974", "15122b", [0, 649, 1600, 649, 1600, 660, 0, 660])
	box("7782a7", 0, 646, 1600, 1.4)
	box("191024", 0, 661, 1600, 3.)
	box("735481", 0, 664, 1600, .8)
	for i in 46:
		var x := i * 36.
		p("0b0e24", [x, 659, x + 13, 650, x + 20, 650, x + 8, 659])
		p("0b0e24", [x + 14, 650, x + 21, 650, x + 36, 659, x + 28, 659])
		if i % 2 == 1:
			box("151327", x + 17, 648, 6, 15)
			box("666184", x + 19, 651, 2, 2)
			box("61516e", x + 19, 657, 2, 2)
	for x in [223., 1377.]:
		place(V(x, 664))
		p("0c0e22", [-93, 0, -53, 0, -6, 42, 42, 0, 94, 0, 21, 50, 9, 63, 9, 116, -11, 116, -11, 62, -25, 46])
		box("17142c", -17, 0, 31, 116)
		g("594665", "302035", [-13, 0, -4, 0, -4, 105, -13, 105], 0)
		box("31223c", 10, 0, 3, 112)
		box("0f0e22", -23, 96, 41, 19)
		l("864958", [-23, 96, 18, 96], 1.7)
		for k in 6:
			box("915975", 4, 7 + k * 15., 2.1, 2.1)
		p("141127", [-85, 0, -21, 0, -18, 26, -65, 22])
	place(Vector2.ZERO)


func _shops() -> void:
	# Long-windowed zinc diner facing the intersection.
	g("201c3a", "452640", [1371, 664, 1600, 664, 1600, 774, 1371, 774])
	for i in 5:
		var x := 1395. + i * 46.
		g("fea85c", "f4713a", [x, 704, x + 40, 704, x + 40, 756, x, 756])
		p("793353", [x, 750, x + 8, 740, x + 32, 741, x + 40, 749, x + 40, 756, x, 756])
		p("ffe2a575", [x, 729, x + 29, 704, x + 40, 704, x + 40, 712, x, 742])
		if i % 2 == 1:
			box("643045", x + 19, 705, 1.4, 15)
			p("502442", [x + 8, 726, x + 16, 719, x + 23, 719, x + 31, 726])
			l("ffeba6", [x + 10, 727, x + 28, 727], 1.4)
			glow(V(x + 19, 727), 31., "ffbd519f")
		if i == 2 or i == 0:
			p("27152d", [x + 5, 753, x + 11, 742, x + 18, 740, x + 13, 733, x + 16, 726, x + 25, 726, x + 28, 731, x + 24, 738, x + 29, 744, x + 35, 753])
	box("26223b", 1376, 751, 224, 7)
	l("f9a366", [1382, 752, 1600, 752], 1.6)
	box("1a1327", 1393, 674, 207, 31)
	l("a35055", [1393, 676, 1600, 676], 2.)
	l("423552", [1393, 701, 1600, 701], 2.)
	if not broken.has(&"diner"):
		_label("D I N E R", V(1495, 696), 23., "ff7b50")
		l("ff583e", [1399, 687, 1432, 687], 2.)
		l("ff583e", [1560, 687, 1600, 687], 2.)
		glow(V(1495, 688), 147., "ff251977", .32)
	else:
		_label("D I N E R", V(1495, 696), 23., "59445a")
	p("231229", [1370, 747, 1395, 744, 1398, 779, 1361, 779])
	box("aa5638", 1369, 756, 22, 2)
	box("9a513b", 1368, 763, 24, 1)
	# Subway steps and station globes.
	g("303356", "17152e", [0, 665, 212, 665, 212, 765, 0, 765])
	for x in [0, 63, 126]:
		box("171127", x, 689, 51, 70)
		for y in range(691, 757, 7):
			l("353454", [x, y, x + 51, y], 1.5)
	box("0b0c25", 0, 720, 210, 50)
	p("212340", [0, 729, 86, 758, 114, 775, 0, 775])
	p("050718", [49, 778, 210, 778, 159, 746, 48, 746])
	for i in 12:
		box("2b2b4e", 6. + i * 16, 731, 3.8, 39)
	for i in 2:
		var at: Vector2 = GLOBES[i]
		box("110c22", at.x - 3.6, at.y, 7.2, 62)
		l("7e7493", [at.x - 2, 730, at.x - 2, 775], 1.)
		box("30334e", at.x - 6, 725, 12, 5)
		if not broken.has(i + 2):
			dot("008675", at.x, at.y, 11.6)
			glow(at, 58., "00feb28a")
			dot("74efbc", at.x, at.y, 10.2)
			dot("f3fdd7", at.x - 2, at.y - 2, 6.3)
			box("316e66", at.x - 11, at.y, 22, 1.)
	l("6a778c", [0, 732, 200, 732], 1.7)
	box("070a1b", 61, 730, 133, 27)
	l("f1dba4", [62, 730, 195, 730], 1.)
	_label("Subway", V(113, 750), 21., "fff2c8")
	dot("e47237", 174, 743, 9)
	_label("F", V(174, 747), 12., "fff1ca")
	p("0b0b1b", [0, 769, 217, 769, 234, 778, 0, 778])
	l("495785", [0, 770, 208, 770], 2.)


func _posts() -> void:
	for i in 2:
		place(LAMPS[i], 0., V(-1. if i == 0 else 1., 1.))
		var y: float = 784. - LAMPS[i].y
		p(
			"110d23",
			[
				-40,
				y,
				-40,
				y - 5,
				-37,
				y - 9,
				-35,
				-9,
				-34,
				-21,
				-22,
				-26,
				-13,
				-26,
				1,
				-14,
				2,
				-5,
				-2,
				-2,
				-2,
				-10,
				-14,
				-21,
				-24,
				-21,
				-31,
				-11,
				-30,
				y - 9,
				-26,
				y - 6,
				-26,
				y
			]
		)
		l("8e819e", [-31, -9, -31, y - 10], 1.3)
		l("ee9869", [-34, -10, -31, -19, -22, -24, -14, -24, -4, -15], 1.)
		p("0b0b21", [-15, 0, -9, -6, 0, -11, 11, -6, 16, -1])
		p("77769c", [-15, -1, -9, -6, -1, -10, 7, -7, -5, -5])
		if not broken.has(i):
			g("ffdf7f45", "ff944807", [-10, 0, 11, 0, 92, y, -101, y])
			g("ffcf6e4a", "ffbe7300", [-7, 0, 8, 0, 26, y, -43, y])
			glow(V(0, y), 128, "ffa64291", .21)
			glow(V(0, 0), 86., "ff8e24d8")
			glow(V(0, 0), 44., "ffdd7bd8", .65)
			p("fff6cd", [-11, -1, 11, -1, 7, 4, -6, 4])
		l("533b53", [-37, y - 9, -30, y - 9], 1.4)
	place(HYDRANT)
	# Fire hydrant and its crescent wet-edge highlights.
	p("230e24", [-16, 15, -15, 10, -9, 7, -9, -19, -6, -24, 6, -24, 10, -19, 10, 7, 16, 10, 16, 15])
	g("df5534", "811935", [-11, 10, -8, 3, -8, -18, -4, -24, 3, -24, 6, -21, 6, 7, 10, 10], 0)
	l("ffb379", [-10, -16, -8, -20, -4, -23, 3, -23], 1.5)
	box("270f27", -14, -15, 28, 3)
	box("fd8150", -14, -16, 24, 1)
	box("4a1530", -15, -9, 30, 10)
	box("ec5530", -15, -8, 6, 9)
	dot("86253d", 0, -4, 8)
	dot("220f23", 2, -3, 6)
	dot("f96b49", 0, -5, 3)
	place(Vector2.ZERO)


func _paint_plane() -> void:
	_road()
	_shops()
	_el()
	_posts()
