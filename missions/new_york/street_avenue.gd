extends "res://src/batch/plane.gd"
## Fixed street architecture, steel and wet paving. All reflective strips
## derive from their source, without needing a second world viewport.
const TEXT := preload("res://art/Text.ttf")
const LAMPS := [Vector2(295, 677), Vector2(1284, 678)]
const RAIL := 557.
const TRUSS := 571.
const POSTS := [218., 444., 1171., 1373.]
const HAUNCH := [0, 0, 105, 0, 87, 4, 60, 11, 45, 18, 32, 28, 23, 42, 12, 72, 0, 72]
const FRONTS := [
	Rect2(-20, 581, 230, 180),
	Rect2(218, 595, 120, 166),
	Rect2(338, 579, 110, 182),
	Rect2(448, 605, 88, 72),
	Rect2(1117, 594, 128, 167),
	Rect2(1245, 577, 137, 184),
	Rect2(1382, 591, 232, 170)
]
const BAY_WALL := Rect2(448., 677., 31., 83.)
const SCONCES := [573., 661., 939., 1027.]
var panes: Array[Rect2] = []
const GLOBES := [Vector2(54, 715), Vector2(186, 715)]
const STEAM := Vector2(1191, 822)
const HYDRANT := Vector2(355, 771)
const SIGN := Rect2(1412, 674, 176, 35)
var broken: Dictionary = {}
var blade := 1.
var marquee := 1.
var dark_lamps := -1


func _sconce(i: int) -> float:
	if blade <= 0. or (dark_lamps >= 0 and dark_lamps & (1 << i)):
		return 0.
	return 1. if dark_lamps >= 0 else blade


func spill(x: float) -> float:
	# Only local light can catch a taxi's passing windows. A dead lamp
	# removes its own glint, even while the shop next door remains lit.
	var power := marquee * (1. - smoothstep(35., 156., absf(x - 800.)))
	for i in SCONCES.size():
		power = maxf(power, _sconce(i) * .69 * (1. - smoothstep(0., 55., absf(x - SCONCES[i]))))
	for i in LAMPS.size():
		if not broken.has(i):
			power = maxf(power, .77 * (1. - smoothstep(0., 98., absf(x - LAMPS[i].x))))
	return power


func _label(text: String, at: Vector2, size: float, color: String) -> void:
	place(at, 0., Vector2.ONE * size / 40.)
	draw_string(TEXT, V(-198, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 396., 40, Color(color))
	place(Vector2.ZERO)


func _ripple(x: float, y: float, width: float, c: Color, length := 110.) -> void:
	# Flat brush strokes break each long pillar horizontally. The broad
	# base remains dim enough for moving chrome to glance over the paint.
	var haze := Color(c, c.a * .33)
	var fade := Color(c, 0.)
	g(haze, fade, [x - width * .38, y, x + width * .48, y, x + width * .54, y + length, x - width * .71, y + length])
	glow(V(x, y + 13), width * 1.4, Color(c, c.a * .38), .83)
	for j in 26:
		var depth := j / 26.
		var offset := sin(x * 17.17 + j * 14.14) * width * (.36 + depth * .43)
		var a := x + offset
		var b := y + length * depth + sin(j * 47. + x * .06) * 2.
		var r := width * (.54 + .53 * sin(j * 68.39 + x * .02))
		var d := 1. + 1.96 * absf(cos(j * 2.008))
		var pen := Color(c, c.a * (1. - .72 * depth))
		p(pen, [a - r, b, a - .22 * r, b - d * .21, a + r, b + .5, a + .12 * r, b + d])
		if j % 4 == 1:
			box(Color(c, c.a * .45), a - .55 * r, b + 2.1, r * .65, 1.)


func _cold_pools() -> void:
	# Cold skylight grazes oily standing water between the two trolley
	# grooves. Layer the actual warm sources over it, in the same space.
	g("141f359a", "18294643", [484, 788, 1098, 788, 1163, 896, 408, 896])
	for x in [549., 682., 861., 1055.]:
		_ripple(x, 790., 28., Color("728caa42"), 112.)
	for x in [740., 929.]:
		_ripple(x, 793., 53., Color("4866914c"), 138.)
		_ripple(x + 17., 790., 16., Color("88b6e460"), 77.)
	for x in [626., 782., 980.]:
		p("05091873", [x - 13, 790, x + 12, 790, x + 42, 890, x - 38, 890])
	for i in 28:
		var x := 502. + fposmod(683.78 * i, 587.)
		var y := 790. + fposmod(i * 357.29, 100.)
		var w := 8. + 20. * absf(sin(i * 46.9))
		var color := "a3c7f156" if i % 4 == 1 else "6f93bb5d"
		p(color, [x - w, y, x + 5, y - 1.6, x + w * .84, y + .15, x, y + .6])
	for y in [829., 859.]:
		l("050917c8", [0, y, 1600, y - 3], 2.)
		l("4053708c", [0, y + 1.1, 1600, y - 1.9], .68)
		for i in 13:
			var x := fposmod(y * 35. + i * 848.9, 1600.)
			var a: float = y + 1.1 - x * .001875
			l("7892af6a", [x, a, x + 10. + i * 3, a - .1], .85)


func _road() -> void:
	g("252b3e", "101426", [0, 760, 1600, 760, 1600, 800, 0, 800])
	g("0e162a", "080b19", [0, 791, 1600, 791, 1600, 930, 0, 930])
	for x in range(-60, 1700, 65):
		var offset := (x - 817) * .033
		l("130e2c", [x, 762, x + offset, 788], 2.1)
		l("79749e8a", [x + 1.4, 762, x + offset + 1.4, 788], .8)
	l("7a92b374", [0, 769, 1600, 769], .7)
	l("07091c", [0, 788, 1600, 788], 6.)
	l("626686", [0, 785, 1600, 785], 1.7)
	# Angled streetcar paint across the right-hand lane.
	for i in 7:
		var y := 798. + i * 16.
		var x := 1280. + i * 17.
		var w := 128. + i * 8.
		p("8c99b23b", [x, y, x + w, y, x + w + 12, y + 8 + i * .65, x + 9, y + 8 + i * .65])
	_cold_pools()
	for x in range(-100, 1750, 183):
		p("90867863", [x, 849, x + 102, 849, x + 114, 851, x + 4, 851])
	for x in [125, 367, 613, 984, 1228, 1430]:
		_ripple(x, 786., 47., Color("6479a259"), 131.)
	if blade > .001:
		for i in SCONCES.size():
			var watt := _sconce(i)
			if watt <= 0.:
				continue
			var x: float = SCONCES[i]
			g(Color("ffb348", .31 * watt), Color("ffc17b", .07 * watt), [x - 13, 760, x + 13, 760, x + 46, 787, x - 41, 787])
			_ripple(x, 790., 28., Color("ffad4d", .60 * watt), 116.)
			_ripple(x - 4, 789., 9., Color("ffe082", .60 * watt), 71.)
	if marquee > .001:
		g(Color("ffad48", .7 * marquee), Color("ffc060", .09 * marquee), [680, 760, 920, 760, 962, 786, 641, 786])
		_ripple(801., 788., 119., Color("ff9c33", .56 * marquee), 148.)
		_ripple(743., 788., 38., Color("fbbb5b", .74 * marquee), 137.)
		_ripple(862., 788., 43., Color("ffad4a", .85 * marquee), 121.)
		for x in [719, 751, 843, 867, 882]:
			_ripple(x, 788., 11., Color("ffce76", .55 * marquee), 112.)
		g(Color("ffe183", .67 * marquee), Color("ff9927", .16 * marquee), [755, 760, 845, 760, 876, 784, 721, 784])
		_ripple(802., 789., 36., Color("ffd17b", .72 * marquee), 136.)
		_ripple(790., 789., 16., Color("fff4ad", .55 * marquee), 97.)
	if not broken.has(&"diner"):
		_ripple(1500., 787., 84., Color("ff8b3880"), 117.)
	for i in 2:
		if not broken.has(i):
			_ripple(LAMPS[i].x, 790., 24., Color("ffd785c6"), 116.)
			_ripple(LAMPS[i].x - 6., 790., 10., Color("ffdf949d"), 90.)
		if not broken.has(2 + i):
			_ripple(GLOBES[i].x, 790., 19., Color("6aa6ad74"), 94.)
	# Oblique puddles intercept the straight reflections. They share
	# their vanishing point with the sidewalk and the road stripes.
	for i in 11:
		var y := 790. + i * 9.4
		var x := fposmod(53. + i * 1271., 1400.)
		var k := 46. + fposmod(i * 71., 110.)
		p("05091885", [x - k, y, x + k, y - 3, x + 2 * k, y - 1, x, y + 2])
		l("8b9aba59", [x - .35 * k, y + 1, x + k, y + .3], .6)
	for i in 204:
		var x := fposmod(1120. * i + sin(i * 9.3) * 190., 1610.)
		var y := 794. + fposmod(i * 43.53, 109.)
		var spread := 17. + 24. * sin(i * 2.3)
		p("080d1e6b", [x - 2 * spread, y, x, y - 1.1, x + spread, y, x + 2, y + 1.8])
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
	# The lower edge touches the lintel. Only the two side runs need
	# haunches, keeping the long middle span clear of the floor below.
	box("080912", 0, RAIL, 1600, TRUSS - RAIL)
	g("252f46", "0d1020", [0, 559, 1600, 559, 1600, 567, 0, 567])
	box("8093b6", 0, 557, 1600, 1.)
	box("141629", 0, 568, 1600, 2.)
	box("3d3542", 0, 570, 1600, .8)
	for i in 67:
		var x := i * 24.
		p("090919", [x, 567, x + 10, 559, x + 13, 559, x + 4, 567])
		p("090919", [x + 11, 559, x + 15, 559, x + 24, 567, x + 20, 567])
		if i % 3 == 1:
			box("060715", x + 9, 558, 5, 12)
			box("555474", x + 10, 560, 1.6, 1.5)
			box("766152", x + 10, 565, 1.6, 1.5)
		if i % 7 == 3:
			var pool := spill(x)
			l(Color("91a8bf").lerp(Color("d3a467"), pool), [x, 557, x + 27, 557], .8)
			l(Color("485068").lerp(Color("936444"), pool), [x - 10, 569, x + 47, 569], .7)
	for x in POSTS:
		for direction in [-1., 1.]:
			place(V(x, TRUSS), 0., V(direction, 1.))
			p("080915", HAUNCH)
			p("16172a", [20, 9, 54, 4, 42, 11, 32, 19, 22, 32])
			l("28283d", [17, 44, 24, 30, 38, 17, 61, 8, 88, 3], 1.6)
			l("4d4250", [11, 73, 23, 42, 32, 28, 45, 18], 1.)
			for k in 4:
				box("594844", 19 + k * 5., 11 - k * 1.5, 1.5, 1.4)
		place(V(x, TRUSS))
		box("090914", -11, 0, 22, 203)
		g("383547", "121321", [-9, 0, -6, 0, -6, 185, -9, 185])
		box("24243a", 5, 0, 4, 184)
		box("060712", -15, 182, 30, 20)
		l("77513b", [-15, 182, 15, 182], 1.3)
		for k in 11:
			box("473d46", -4, k * 16. + 6, 1.4, 1.7)
			box("373545", 4, k * 16. + 6, 1.4, 1.7)
		p("151627", [-15, 185, -4, 185, -3, 201, -15, 201])
		l("242c45", [-18, 201, 18, 201], 2.)
	place(Vector2.ZERO)


func _facades() -> void:
	# Side streets keep smaller sashes, lower values and deeper shadows
	# than the lobby. Warm shopfronts alternate with unlit brickwork.
	panes.clear()
	for i in FRONTS.size():
		var facade: Rect2 = FRONTS[i]
		var x := facade.position.x
		var y := facade.position.y
		var w := facade.size.x
		g("15192b" if i % 2 == 0 else "101423", "231922", [x, y, x + w, y, x + w, facade.end.y, x, facade.end.y])
		box("080d19", x, y, w, 7)
		box("434057", x, y, w, 1.6)
		box("28283a", x, y + 8, w, 1.4)
		box("090b15", x + 3, y + 10, 3, facade.size.y - 10.)
		box("080e1c", x + w - 7, y + 10, 6, facade.size.y - 10.)
		var n := floori(w / 31.)
		for row in 2 if y < 592 else 1:
			var sy := y + 15. + row * 36.
			for j in n:
				var sx := x + (w - 12.) / n * (j + .5) + 6.
				var id := j + i * 13 + 5 * row
				var rect := Rect2(sx - 8, sy, 16, 24)
				box("060915", sx - 10, sy - 2, 20, 28)
				var on := id % 7 in [1, 4, 5]
				var lit := on and not broken.has(rect)
				if on:
					panes.append(rect)
				if lit:
					g("e29a4a" if id % 2 else "c88347", "633326", [sx - 8, sy, sx + 8, sy, sx + 8, sy + 24, sx - 8, sy + 24])
				else:
					box("182133", sx - 8, sy, 16, 24)
				if id % 4 == 1:
					box("1c1423", sx - 8, sy, 16, 7)
					l("694436", [sx - 7, sy + 8, sx + 7, sy + 8], .9)
				if lit and id % 3 == 2:
					p("3a2330", [sx - 8, sy, sx - 3, sy, sx - 5, sy + 14, sx - 2, sy + 24, sx - 8, sy + 24])
				box("090b15", sx - 1, sy, 2, 24)
				box("0d0d19", sx - 8, sy + 12, 16, 2)
				box("413139", sx - 11, sy + 25, 22, 1.6)
		if i == 3:
			# Recessed transformer cabinet is a separate, shootable layer.
			# The lintel and its shutter jamb stop outside the cabinet.
			box("080b17", x, 658., w, 19.)
			box("393449", x, 661., w, 2.)
			box("493638", x, 673., w, 1.)
			box("100f1c", BAY_WALL.position.x, BAY_WALL.position.y, BAY_WALL.size.x, BAY_WALL.size.y)
			for k in 15:
				box("222134", 455., 680. + k * 5., 21., 2.)
			l("37405a", [477., 677., 477., 759.], 1.)
			p("0a0a14", [453, 677, 477, 677, 455, 710])
			continue
		if i in [0, 6]:
			continue
		var left := x + 6.
		var right := x + w - 6.
		var top := 677. if i % 2 else 669.
		var cols := floori(w / 26.)
		var sx := (w - 14.) / cols
		box("090b17", left, top - 4, w - 12, 91)
		for j in cols:
			var a := left + 2. + j * sx
			var pane := Rect2(a, top + 17, sx - 4, 747 - top - 17)
			var lit := (i + j) % 4 != 0
			if lit:
				panes.append(pane)
			if lit and not broken.has(pane):
				_ripple(a + sx * .5, 790., 15., Color("fda45e63"), 77.)
				g("ce8144", "35202a", [a, top + 17, a + sx - 4, top + 17, a + sx - 4, 747, a, 747])
				p("f0c6803b", [a, top + 21, a + sx - 4, top + 21, a, top + 46])
			else:
				box("1a1d2b", a, top + 17, sx - 4, 747 - top - 17)
			box("120f1e", a, top + 36, sx, 2)
			if j % 3 == 1:
				box("19111d", a, 731, sx, 16)
				box("19111d", a + 2, 725, 6, 9)
				box("19111d", a + 4, 722, 2, 4)
		p("1b1623", [left, top - 3, right, top - 3, right + 5, top + 13, left - 5, top + 13])
		for j in range(cols * 2):
			var a := left + j * sx * .5
			var drift := (a - left) * 10. / w - 5.
			p("58302a" if j % 2 and i % 2 else "272030", [a, top - 2, a + sx * .5, top - 2, a + sx * .5 + drift, top + 13, a + drift, top + 13])
		box("0b0d18", left - 5, top + 13, w - 2, 7)
		l("795139", [left - 4, top + 19, right + 4, top + 19], 1.)
		l("523b37", [left, 750, right, 750], 1.3)
	# Two staggered iron escape ladders and the shadows of their slats.
	for anchor in [74, 1309]:
		for k in 2:
			var x: float = anchor - 51. + k * 13.
			var y: float = 617. + k * 35.
			box("060917", x, y, 75, 4.)
			box("080b158f", x, y + 4, 80, 4.)
			l("080914", [x, y - 12, x + 75, y - 12], 1.3)
			for j in 12:
				box("080914", x + 6 * j, y - 12, 1.3, 12)
			l("47323a", [x + 2, y, x + 66, y], .85)
			if k == 0:
				for j in 8:
					l("070a16", [x + 18 + j * 4, y + j * 4, x + 38 + j * 4, y + j * 4], 2.)
				l("070a16", [x + 16, y, x + 51, y + 35], 2.)
				l("070a16", [x + 36, y, x + 71, y + 35], 2.)


func strike(at: Vector2) -> String:
	if at.y >= 760. or BAY_WALL.has_point(at):
		return "stone"
	if Rect2(1376, 674, 224, 30).has_point(at):
		return "metal"
	for x in POSTS:
		var delta := V(absf(at.x - x), at.y - TRUSS)
		if delta.x < 11. or Geometry2D.is_point_in_polygon(delta, pts(HAUNCH)):
			return "metal"
	for pane in panes:
		if pane.has_point(at) and not broken.has(pane):
			broken[pane] = true
			queue_redraw()
			return "window"
	for facade in FRONTS:
		if facade.has_point(at):
			return "stone"
	return ""


func _shops() -> void:
	# Long-windowed zinc diner facing the intersection.
	g("0d1120", "281720", [1371, 664, 1600, 664, 1600, 774, 1371, 774])
	for i in 5:
		var x := 1395. + i * 46.
		var pane := Rect2(x, 704., 40., 47.)
		panes.append(pane)
		if broken.has(pane):
			box("0f101c", x, 704., 40., 47.)
			star("615451", x + 19, 724, 6.)
			continue
		_ripple(x + 20., 790., 16., Color("ffac505d"), 87.)
		g("e8a761", "8a492b", [x, 704, x + 40, 704, x + 40, 756, x, 756])
		p("4e2629", [x, 750, x + 8, 740, x + 32, 741, x + 40, 749, x + 40, 756, x, 756])
		p("fcd89d36", [x, 729, x + 29, 704, x + 40, 704, x + 40, 712, x, 742])
		if i % 2 == 1:
			box("331b26", x + 19, 705, 1.4, 15)
			p("160e1a", [x + 8, 726, x + 16, 719, x + 23, 719, x + 31, 726])
			l("ffeba6", [x + 10, 727, x + 28, 727], 1.4)
			glow(V(x + 19, 727), 31., "ffbd519f")
		if i == 0:
			p(
				"130e19",
				[
					x + 3,
					752,
					x + 11,
					740,
					x + 18,
					739,
					x + 15,
					728,
					x + 11,
					728,
					x + 14,
					725,
					x + 16,
					721,
					x + 26,
					722,
					x + 28,
					725,
					x + 35,
					727,
					x + 26,
					729,
					x + 29,
					734,
					x + 26,
					734,
					x + 25,
					739,
					x + 21,
					739,
					x + 28,
					743,
					x + 32,
					752
				]
			)
			l("9a5138", [x + 17, 721, x + 26, 722], 1.1)
		elif i == 2:
			p("130e19", [x + 2, 752, x + 9, 744, x + 18, 738, x + 13, 737, x + 12, 731, x + 15, 724, x + 22, 723, x + 27, 728, x + 27, 735, x + 22, 740, x + 28, 741, x + 37, 752])
			dot("130e19", x + 26, 726, 5.)
		if i == 1 or i == 3:
			box("48232a", x + 5, 744, 8, 5)
			l("ffc970", [x + 4, 743, x + 13, 743], .8)
			box("241220", x - 2, 749, 43, 3)
	box("151122", 1376, 751, 224, 7)
	l("c38752", [1382, 752, 1600, 752], 1.6)
	box("1a1327", 1393, 674, 207, 31)
	l("714442", [1393, 676, 1600, 676], 2.)
	l("423552", [1393, 701, 1600, 701], 2.)
	if not broken.has(&"diner"):
		_label("DINER", V(1505, 696), 20., "ffae54")
		l("ff9e45", [1399, 687, 1432, 687], 2.)
		l("ff9e45", [1560, 687, 1600, 687], 2.)
		glow(V(1495, 688), 147., "ff6a1970", .32)
	else:
		_label("DINER", V(1505, 696), 20., "59445a")
	p("231229", [1370, 747, 1395, 744, 1398, 779, 1361, 779])
	box("aa5638", 1369, 756, 22, 2)
	box("9a513b", 1368, 763, 24, 1)
	# Subway steps and station globes.
	g("141a2c", "111322", [0, 665, 212, 665, 212, 765, 0, 765])
	for x in [0, 63, 126]:
		box("171127", x, 689, 51, 70)
		for y in range(691, 757, 7):
			l("222438", [x, y, x + 51, y], 1.5)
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
			dot("135358", at.x, at.y, 11.6)
			glow(at, 58., "62c1d975")
			dot("c2d7b3", at.x, at.y, 10.2)
			dot("f3fdd7", at.x - 2, at.y - 2, 6.3)
			box("41464c", at.x - 11, at.y, 22, 1.)
	l("6a778c", [0, 732, 200, 732], 1.7)
	# Enamel and brass station plate, seated in the old iron balustrade.
	box("070a1b", 55, 730, 132, 28)
	box("916f49", 58, 732, 126, 24)
	g("202331", "090c16", [59, 733, 183, 733, 183, 755, 59, 755])
	l("d7ac71", [60, 732, 181, 732], .8)
	for x in [66., 176.]:
		p("cb9855", [x - 3., 744, x, 740, x + 3., 744, x, 748])
		l("7f5d47", [x - 4., 738., x + 4., 738.], .75)
		l("7f5d47", [x - 4., 750., x + 4., 750.], .75)
	_label("SUBWAY", V(121, 750), 16., "f6e4bd")
	p("0b0b1b", [0, 769, 217, 769, 234, 778, 0, 778])
	l("495785", [0, 770, 208, 770], 2.)


func _posts() -> void:
	for i in 2:
		place(LAMPS[i], 0., V(-1. if i == 0 else 1., 1.))
		var y: float = 784. - LAMPS[i].y
		p(
			"110d23",
			[-40, y, -40, y - 5, -37, y - 9, -35, -9, -34, -21, -22, -26, -13, -26, 1, -14, 2, -5, -2, -2, -2, -10, -14, -21, -24, -21, -31, -11, -30, y - 9, -26, y - 6, -26, y]
		)
		l("8e819e", [-31, -9, -31, y - 10], 1.3)
		l("ee9869", [-34, -10, -31, -19, -22, -24, -14, -24, -4, -15], 1.)
		p("0b0b21", [-15, 0, -9, -6, 0, -11, 11, -6, 16, -1])
		p("77769c", [-15, -1, -9, -6, -1, -10, 7, -7, -5, -5])
		if not broken.has(i):
			g("ffdf7f32", "ff944807", [-10, 0, 11, 0, 92, y, -101, y])
			g("ffcf6e46", "ffbe7300", [-7, 0, 8, 0, 26, y, -43, y])
			glow(V(0, y), 128, "ffae508c", .21)
			glow(V(0, 0), 86., "ff9e39cd")
			glow(V(0, 0), 44., "ffcd7ed8", .65)
			p("fff6cd", [-11, -1, 11, -1, 7, 4, -6, 4])
		l("533b53", [-37, y - 9, -30, y - 9], 1.4)
	place(HYDRANT)
	# Fire hydrant and its crescent wet-edge highlights.
	p("230e24", [-16, 15, -15, 10, -9, 7, -9, -19, -6, -24, 6, -24, 10, -19, 10, 7, 16, 10, 16, 15])
	g("973828", "431421", [-11, 10, -8, 3, -8, -18, -4, -24, 3, -24, 6, -21, 6, 7, 10, 10], 0)
	l("ffb379", [-10, -16, -8, -20, -4, -23, 3, -23], 1.5)
	box("270f27", -14, -15, 28, 3)
	box("fd8150", -14, -16, 24, 1)
	box("4a1530", -15, -9, 30, 10)
	box("cb4627", -15, -8, 6, 9)
	dot("86253d", 0, -4, 8)
	dot("220f23", 2, -3, 6)
	dot("c14d2e", 0, -5, 3)
	place(Vector2.ZERO)


func _paint_plane() -> void:
	_road()
	_facades()
	_shops()
	_el()
	_posts()
