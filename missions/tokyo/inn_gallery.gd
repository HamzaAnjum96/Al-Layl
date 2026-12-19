extends "res://missions/tokyo/inn_plane.gd"
## The overhangs, plate glass and railings occlude the rooms. Their world
## positions stay fixed against the landing and the neighbouring stair.


var powered := true


func _paint_plane() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 200876
	_frames()
	_doors()
	_glass_rims()
	_rail(917, 1140, 175)
	_rail(1234, 1540, 175)
	_rail(917, 1538, 521)
	_roof(1044, 1561, 72, 45, rng)
	_roof(896, 1091, 110, 25, rng)
	_roof(894, 1561, 242, 26, rng)
	_roof(898, 1552, 414, 20, rng)
	_pine(rng)
	_sign()


func _frames() -> void:
	for x in [913, 1508]:
		grad("19142a", "352441", x, 101, 34, 458, 0)
		post(x + 3, 98, 16, 463, "775270")
		post(x + 25, 108, 7, 449, "454775")
		for i in 23:
			box("15132c", x + 19, 116 + i * 19, 7, .94)
	for y in [210, 389, 557]:
		grad("463656", INK, 911, y, 637, 7)
		box("18152e", 911, y + 6, 638, 4)
		box("8293b9", 912, y, 633, 1.1)
		box("fc976bd3", 953, y, 226, 1.1)
		box("fee7a4ba", 1246, y, 157, 1.1)
		box("fb8d7e9c", 1460, y, 34, 1.1)
		for x in [949, 1083, 1350, 1490]:
			box("fbb9617a", x, y - 4, 3.3, 10)
	post(1113, 58, 13, 153, "ffc472")
	post(1516, 59, 17, 150, "994a49")
	post(1346, 407, 8, 150, "646e8e")
	for y in [251, 420]:
		l("f4925c97", [944, y, 944, y + 124], 1.2)


func _doors() -> void:
	# Deep returns and a little of the opposite skyline in the glazing.
	for pair in [V(73, 209), V(244, 389), V(413, 556)]:
		var height: float = pair.y - pair.x
		var x := 1090 if pair.x < 140 else 945
		var y: float = pair.x
		var w := 1510 - x
		grad("0b081bb0", "170b2600", x, y, w, 23)
		grad("0e0927b0", "100d2500", x, y, 18, height, 0)
		grad("10091e00", "11091e96", 1495, y, 17, height, 0)
		box("3c224368", x, y, w, 5)
		box("171129", x, y, w, 3)
		box("0c1120", x, pair.y - 2, w, 2)
		box("ffe2c264", x, pair.y - 1, w, .85)
	for x in [1106, 1164, 1248, 1358, 1462, 1504]:
		box("42162d", x, 74, 4, 135)
		box("d38343", x, 76, 1, 132)
		box("ffe7908a", x + 4, 88, .84, 119)
	for x in [950, 1120, 1344, 1501]:
		box("130c23", x, 247, 5, 142)
		box("a82d53", x + 5, 260, 1, 127)
		box("f55564", x - 1, 271, .85, 97)
	box("f378884e", 953, 381, 547, 2)
	for x in [946, 1108, 1198, 1501]:
		post(x, 412, 5, 145, "61b1c9")
	box("0d273d", 940, 460, 414, 3)
	box("7eedef99", 941, 460, 412, .85)


func _glass_rims() -> void:
	# Sunk brass tracks, thin wet side returns and catches on the moving
	# leaves. Reflections are drawn behind these, before the balcony rail.
	for item in [
		[1125, 1516, 80, 209, "ec9e5e"],
		[949, 1502, 248, 389, "ee5479"],
		[949, 1349, 418, 556, "63bddb"],
		[1353, 1501, 418, 556, "ada8c3"]
	]:
		var x: int = item[0]
		var w: int = item[1] - x
		var y: int = item[2]
		var lower: int = item[3]
		var hue := Color(item[4])
		box("100b25", x, y, w, 4.)
		box(Color(hue, .81), x, y + 4., w, .83)
		box(Color(hue, .55), x + 1, y + 4, .87, lower - y - 5)
		box(Color(hue, .46), x + w - 4, y + 8, .84, lower - y - 9)
		box("100b24", x, lower - 4, w, 4.)
		box(Color(hue, .76), x, lower - 4, w, .71)
		for i in 7:
			var offset := x + 6. + (w - 18.) * float(i) / 7.
			box("dab4be57", offset, y + 3, 10., .67)
			box("130b24", offset, y + 2, 1.2, 3)
	for x in [1120, 1344]:
		grad("ca8269", "6a2d44", x + 1., 313, 2, 17)
		for y in [310, 329]:
			box("281024", x - 1, y, 6, 4)
			box("ffb164", x + .75, y + .4, 2.4, .56)
			box("50213d", x - 1, y + 3, 5., 1)
	# Horizontal transom catches the red strip high in the lounge.
	grad("73152a00", "f3284848", 1133, 251, 372, 14)
	box("47112790", 1130, 265, 371, 2.2)
	box("ff575aca", 1130, 265, 371, .69)
	box("ff956a82", 1251, 265, 124, .82)
	for x in [1159, 1216, 1273, 1330, 1387, 1444]:
		box("120e2295", x, 253, 2, 12)
		box("fa797f65", x + 2, 255, .7, 8)


func _rail(start: int, end: int, y: int) -> void:
	var w := end - start
	for i in range(start, end, 11):
		box("14112aca", i, y + 7, 1.8, 28)
		box("e3a36a91", i + 1.8, y + 8, .66, 7)
		box("8c739487", i, y + 23, .55, 10)
	for i in range(start, end, 66):
		box(INK, i, y + 1, 4, 35)
		box("7d624e", i, y + 3, 1., 31)
		box("0b0c25", i - 1, y + 31, 6, 4)
	grad("322442", "0b0920", start, y, w, 4)
	box("0b0d23", end - 3, y + 1, 3, 35)
	box("241536", start, y + 7, w, 2.)
	box("8f7e8a", start, y + .1, w, 1.1)
	box("ffbd69b0", start + 7, y, w * .35, 1.1)
	for i in range(start + 12, end - 22, 33):
		var shine := absf(sin(i * .074))
		box(Color(.95, .91, .86, .64 * shine), i, y - .37, 2. + shine * 10., .7)
		oval("add1fccc", i + .84, y - .39, .81, .56)
	box("c5ddff94", end - w * .22, y, w * .21, 1.)
	box("e5b38b6d", start, y + 9, w, .73)


func _profile(t: float) -> float:
	# The upturned tips accelerate over the last few tiles.
	var u := absf(t * 2. - 1.)
	return -13. * u * u * u * u * u * u * u * u


func _roof(left: int, right: int, base: int, rise: int, rng: RandomNumberGenerator) -> void:
	var n := roundi((right - left) / 14.5)
	var top := base - rise
	# Indigo undercroft and the shadow cast across the room.
	grad("0a0619e5", "0f0a2800", left + 36, base - 3, right - left - 72, 19)
	for j in range(left + 22, right - 12, 33):
		var y := base + _profile(float(j - left) / (right - left))
		p("110e29", [j, y - 10, j + 12, y - 10, j + 9, y + 8, j + 3, y + 8])
		box("67516b", j + 6, y, 3, 7)
	for j in n:
		var t := float(j) / n
		var u := float(j + 1) / n
		var x := lerpf(left, right, t)
		var x1 := lerpf(left, right, u)
		var dx := lerpf(left + 19, right - 19, t)
		var dx1 := lerpf(left + 19, right - 19, u)
		var a := top + _profile(t) * .72
		var b := top + _profile(u) * .72
		var c := base + _profile(u)
		var d := base + _profile(t)
		g("090b21", "161632", [dx, a, dx1, b, x1, c, x, d])
		var shaft := lerpf(x, dx, .33)
		var shoulder := lerpf(d, a, .33)
		l("0b0b25", [dx, a, shaft, shoulder], 2.8)
		l("0b0b25", [shaft, shoulder, x, d], 2.8)
		l("25274a", [dx + 1, a, shaft + 1, shoulder], 1.3)
		l("25274a", [shaft + 1, shoulder, x + 1, d], 1.3)
		var joint := .44 + .11 * (j % 2)
		var seam := lerpf(a, d, joint)
		var cross := lerpf(dx, x, joint)
		l("01041e91", [cross + 2, seam, cross + 11, seam], 1.)
		if j % 4:
			l("676c9370", [cross + 3, seam + 1, cross + 9, seam + 1], .73)
		# Curved glazed caps, interrupted by the shoulders of the next tile.
		# A pool of sky on a group of tiles reads more clearly than a
		# white streak on every rib, especially at phone scale.
		var pool := pow(.5 + .5 * sin(x * .041 + base * .037), 3.)
		var shine := rng.randf_range(.6, 1.) * pool
		var shoulder_lit := Color(.42, .55, .79, .09 + .51 * shine)
		g(
			Color(.18, .22, .42, .43),
			shoulder_lit,
			[dx + 1, a, dx + 4, a, x + 4, d - 2, x + 1, d - 2]
		)
		p("1a1935", [dx + 4, a, dx + 6, a, x + 8, d - 3, x + 4, d - 3])
		l(Color(.64, .81, 1., .12 + .59 * shine), [shaft + 1, shoulder, x + 1, d - 2], .72)
		l("4a486d", [dx + 1, a, dx1, b], 1.1)
		l("0c0a23", [x, d, x1, c], 5.)
		l("302848", [x, d - 2, x1, c - 2], 1.)
		oval("121027", x, d, 4.1, 3.6)
		oval("373450", x, d, 2.75, 2.8)
		oval("171326", x + .2, d + .35, 1.8, 1.9)
		oval("534053", x + .1, d + .4, .79, .79)
		if shine > .37:
			oval("bfcdf0", x - 1, d - 2, .87, .59)
			l("f1ba855e", [x + 2, d + 3, x + 2, d + 6], .65)
		# A raised ridge cap, wider on the uppermost roof.
		l("0e0d29", [dx, a - 4, dx1, b - 4], 7.)
		l("47426d", [dx, a - 6, dx1, b - 6], 1.4)
		l("6a4e6942", [dx + 2, a - 3, dx1 - 3, b - 3], 1.2)
		if shine > .59:
			l("fdad67af", [dx, a - 6, dx1, b - 6], 1.)
		if j % 3 == 0:
			l("16122d", [dx, a - 8, dx, a], 2.2)
	for v in [V(left, 1), V(right, -1)]:
		var x: float = v.x
		var dir: float = v.y
		var y := base + _profile(0.)
		var z := top + _profile(0.) * .72
		p(
			"0b0f2c",
			[x + dir * 24, z, x + dir * 13, z - 15, x + dir * 14, z, x - dir * 3, y - 7, x, y + 1]
		)
		l("676c9e", [x + dir * 13, z - 15, x + dir * 14, z, x - dir * 3, y - 7], 1.3)
		l("727fa8", [x, y, x + dir * 16, y + 4], 1.1)
		oval("907b8d", x, y, 4, 4)
		oval("13102b", x, y, 2.5, 2.5)
		# A little gilt mitsudomoe on the terminal tile.
		for i in 3:
			var q := Vector2.from_angle(i * TAU / 3.)
			oval("d29d73", x + q.x * 1.35, y + q.y * 1.35, .81, .81)
		oval("353254", x + dir * 16, z - 8, 4.5, 4.7)
		oval("16152b", x + dir * 16, z - 8, 3.4, 3.4)
		oval("776176", x + dir * 16, z - 8, 1.7, 1.7)
		l("aa9aa4", [x + dir * 14, z - 11, x + dir * 17, z - 12], .77)


func _pine(rng: RandomNumberGenerator) -> void:
	# Space between the pads is as important as the needles. Keep clear of
	# the landing, the first lantern and the people below the eaves.

	_bough([976, 98, 4, 999, 74, 3.8, 1036, 73, 3, 1063, 61, 2, 1094, 56, .4])
	_bough([1038, 72, 2.3, 1046, 60, 1.8, 1040, 49, .3])
	_bough([944, 123, 4, 927, 97, 3, 881, 95, 2.5, 855, 87, 1.8, 840, 76, .4])
	_bough([885, 95, 2.3, 873, 80, 1.7, 875, 67, .3])
	_bough([966, 85, 4, 947, 61, 3, 930, 58, 2, 918, 42, .5])
	_bough([935, 60, 1.8, 944, 49, 1.2, 943, 41, .5])
	_bough([968, 72, 3.5, 991, 56, 2.4, 1010, 53, 1.3, 1025, 42, .5])
	_bough(
		[
			917,
			194,
			15,
			937,
			172,
			11,
			931,
			142,
			10,
			944,
			122,
			8.6,
			968,
			110,
			7,
			977,
			96,
			6,
			965,
			75,
			5,
			966,
			58,
			4,
			982,
			47,
			3,
			1001,
			35,
			2,
			1002,
			23,
			.7
		]
	)
	_bough([970, 81, 2.4, 983, 69, 1.5, 1004, 66, .2])
	_bough([982, 47, 2.4, 976, 34, 1.8, 957, 24, .2])
	_bough([933, 163, 5, 927, 179, 5, 896, 197, .8])
	_bough([932, 165, 5, 944, 183, 5, 966, 198, 2])

	_bough([882, 95, 2, 853, 98, 1.5, 833, 90, .35])
	_bough([868, 94, 1.2, 843, 95, 1.1, 824, 85, .25])

	_bough([925, 51, 1.4, 900, 55, 1, 873, 43, .3])
	# A little exposed heartwood and the old pruning knots.
	p("502737", [925, 170, 923, 141, 929, 132, 928, 146, 932, 155])
	p("78312b", [933, 165, 927, 143, 935, 130, 936, 134, 933, 142, 935, 156])
	p("211326", [929, 157, 934, 159, 939, 180, 955, 185, 923, 192, 918, 186, 927, 174])
	p("512130", [928, 181, 931, 162, 934, 176, 947, 186, 931, 180, 924, 188])
	l("a05b3a", [930, 174, 931, 179, 938, 183], .64)
	p("663838", [934, 128, 944, 121, 958, 115, 943, 124])
	p("65372c", [946, 130, 958, 119, 969, 114, 964, 119])
	p("662626", [973, 104, 978, 95, 977, 101, 970, 111, 963, 112])
	l("b06343", [968, 110, 974, 104], .64)
	l("b4552d", [931, 159, 930, 142, 934, 136], .94)
	oval("080a20", 932, 144, 2.3, 3.1)
	oval("894530", 931, 143, 1, 1.5)
	for pad in [
		[1044, 47, 38, 10],
		[1083, 55, 37, 11],
		[1021, 41, 34, 9],
		[904, 40, 43, 11],
		[945, 37, 20, 6],
		[996, 66, 28, 9],
		[845, 78, 52, 12],
		[878, 70, 31, 10],
		[970, 23, 33, 10],
		[1013, 26, 57, 16],
		[988, 29, 30, 10]
	]:
		_needles(pad[0], pad[1], pad[2], pad[3], rng)

	# Split basalt and moss on the edge of the roof.
	p("101328", [903, 210, 923, 184, 971, 186, 991, 210])
	for stone in [[934, 23, 28], [915, 17, 20], [966, 26, 23], [991, 15, 13], [939, 19, 9]]:
		var x: float = stone[0]
		var r: float = stone[1]
		var t: float = 210 - stone[2]
		var left := x - r
		var right := x + r
		g("332440", "0a0c23", [left, 210, left + 3, t + 8, x - 3, t, right - 5, t + 4, right, 210])
		p("473442", [left + 3, t + 8, x - 3, t, right - 5, t + 4, x + 1, t + 6, x - 4, t + 10])
		p("24304f", [left, 210, left + 3, t + 8, x - 4, t + 10, left + 9, 210])
		p("191e39", [left, 210, left + 6, t + 12, x - 7, t + 10, x + 7, 210])
		p("39253b", [right - 5, t + 4, right - 1, 208, x + 3, t + 8])
		if t < 194:
			l("465a79", [left + 4, t + 10, x - 5, t + 10], .78)
			p("161127", [x - 1, t + 8, x + 4, t + 10, x, 210, x + 1, t + 11])
		l("78819e", [left + 1, 206, left + 3, t + 8, x - 3, t], .76)
		l("c37338", [x - 3, t, right - 5, t + 4, right - 3, t + 8], .93)
		for i in int(r * .37):
			var u := x - r * .56 + i * 3.2
			var v := t + 3 + sin(i * .9 + x) * 1.3
			oval("162a2c", u, v, 3.3, 2.7)
			oval("414a36", u + 1, v - 1, 3.5, 1.4)
			if i % 3:
				oval("969250", u + 1, v - 2.2, 1.3, .53)
			if i % 5 == 1:
				p("2b3936", [u - 3, v + 1, u, v - 8, u + .4, v - 2, u + 4, v - 6, u + 2, v + 2])
				l("a99760", [u, v - 7, u + .35, v - 5], .49)


# Smoothly tapered limbs. Keep the moonlit and lantern-lit edges on
# opposite faces of the curve, even where the trunk twists back on itself.
func _bough(knots: Array) -> void:
	var points: Array[Vector3] = []
	for i in range(0, knots.size(), 3):
		points.append(Vector3(knots[i], knots[i + 1], knots[i + 2]))
	var prev: Array[Vector2] = []
	for i in points.size() - 1:
		var p0 := points[maxi(0, i - 1)]
		var p1 := points[i]
		var p2 := points[i + 1]
		var p3 := points[mini(points.size() - 1, i + 2)]
		for j in range(0 if i == 0 else 1, 7):
			var t := j / 6.
			var s := p1.cubic_interpolate(p2, p0, p3, t)
			var tangent := p1.cubic_interpolate(p2, p0, p3, t + .001) - s
			var n := V(-tangent.y, tangent.x).normalized()
			var v := V(s.x, s.y)
			var warm := clampf(.5 + .7 * n.dot(V(.77, .63)), 0., 1.)
			var lc := Color("7394b6").lerp(Color("342535"), warm * .77)
			var rc := Color("27162d").lerp(Color("ff9c4a"), warm * (.84 + .16 * sin(0.26 * s.y)))
			var cur: Array[Vector2] = []
			for f in [-1., -.88, -.58, .22, .75, .9, 1.]:
				cur.append(v + n * s.z * f)
			if prev:
				var shades := [
					lc, Color("302035"), Color("0b0a20"), Color("261322"), Color("612723"), rc
				]
				for k in shades.size():
					var a := prev[k]
					var b := cur[k]
					var c := cur[k + 1]
					var d := prev[k + 1]
					p(shades[k], [a.x, a.y, b.x, b.y, c.x, c.y, d.x, d.y])
			prev = cur


func _needles(x: float, y: float, w: float, h: float, rng: RandomNumberGenerator) -> void:
	# Lay in the shadow of the full pad before painting individual sprays.
	# The flat dark undersides and broken tops are what give niwaki their
	# characteristic silhouettes. Keep groups of needles together in value.
	var sprays: Array[Vector3] = []
	var count := ceili(w * .37)
	oval("060b1f", x, y + 1, w * .97, h * .63)
	oval("11202e", x, y - 1, w * .92, h * .54)
	for i in count + 1:
		var t := 2. * i / count - 1.
		var r := sqrt(1. - .96 * t * t)
		var u := x + t * w
		var v := y - h * r * .71 + sin(i * 1.4) * 1.36 + sin(i * .57) * 1.44
		var size := 4.4 + rng.randf_range(1., 4.) * r
		oval("080f22", u, v + size * .61, size * 1.22, size * .74)
		sprays.append(Vector3(u, v, size))
	for spray in sprays:
		var u := spray.x
		var v := spray.y
		var size := spray.z
		oval("142735", u, v + size * .23, size, size * .56)
		if (u - x) > .35 * w:
			var y0 := v + size * 1.21
			p(
				"7f4c32",
				[
					u + size * .31,
					y0 - 1.8,
					u + size * .83,
					y0 - 2.,
					u + size * .21,
					y0,
					u - size * .45,
					y0 - .16
				]
			)
	for spray in sprays:
		var u := spray.x
		var v := spray.y
		var size := spray.z
		var t := (u - x) / w
		var light := .51 + .34 * sin(u * .26) + .14 * sin(u * .62)
		var sheen := Color("65917c").lerp(Color("d2bc60"), .5 + .47 * t)
		for j in 8:
			var side := rng.randf_range(-1., 1.)
			var a := u + side * size
			var b := v + absf(side) * size * .29 + rng.randf_range(-2., 2.)
			var c := a + side * 3. + t * 1.4
			var d := b - rng.randf_range(1.8, 4.4)
			var tone := Color("18303a").lerp(Color("587042"), light * rng.randf_range(.47, 1.))
			g(tone, "142b36", [a - 2.6, b + 4, c, d, a + 2.5, b + 3])
			if j % 2:
				p(tone.lerp(sheen, light), [a - 1, b + 1, c, d, a + .69, b + .7])
			if j == 3 and light > .72:
				l("eedb93c5", [a, b - .3, c, d], .47)
		if light > .59:
			p("6a724c", [u - 4, v + 2, u - 1, v - .8, u + 3, v + 1, u - 1, v + .6])


func _sign() -> void:
	for y in [245, 354]:
		box("100a20", 1505, y, 55, 9)
		box("945569", 1509, y, 41, 2)
		l("452645", [1509, y + 31, 1539, y], 5.)
	grad("16162e", "652239", 1518, 226, 62, 164, 0)
	grad("302039", "7b1529", 1522, 228, 53, 159)
	box("351226", 1525, 231, 46, 153)
	grad("782533", "491328", 1527, 234, 42, 147, 0)
	if powered:
		glow(V(1548, 306), 61, "fa281958", 2.23)
	for x in [1524, 1573]:
		l("ff5b36", [x, 231, x, 384], 2.4)
		l("ffceb1", [x, 232, x, 383], 1.)
	for y in [230, 385]:
		l("ff7154", [1525, y, 1572, y], 2.3)
		l("ffcfb0", [1525, y, 1572, y], .87)
	# Hand-bent katakana: karaoke.
	for glyph in [
		[1535, 250, 1560, 249, 1558, 263, 1555, 267, 1551, 265],
		[1549, 241, 1546, 255, 1541, 263, 1536, 267],
		[1539, 277, 1557, 277],
		[1535, 284, 1561, 284, 1558, 294, 1551, 301, 1543, 303],
		[1535, 320, 1561, 319],
		[1554, 312, 1554, 338, 1548, 337],
		[1552, 320, 1545, 329, 1535, 334],
		[1542, 349, 1540, 357, 1535, 363],
		[1541, 356, 1561, 356],
		[1554, 357, 1552, 365, 1549, 371, 1543, 375]
	]:
		l("ff3923ba", glyph, 5.4)
		l("ffc588", glyph, 3.2)
		l("fffeec", glyph, 1.7)
	if powered:
		for j in 4:
			glow(V(1548, 255 + j * 36), 25, "ff702851")
