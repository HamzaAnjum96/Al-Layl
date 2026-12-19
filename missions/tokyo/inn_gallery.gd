extends "res://missions/tokyo/inn_plane.gd"
## The overhangs, plate glass and railings occlude the rooms. Their world
## positions stay fixed against the landing and the neighbouring stair.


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
	var n := roundi((right - left) / 13.)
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
		g("0e0f29", "292246", [dx, a, dx1, b, x1, c, x, d])
		var shaft := lerpf(x, dx, .33)
		var shoulder := lerpf(d, a, .33)
		l("0b0b25", [dx, a, shaft, shoulder], 2.8)
		l("0b0b25", [shaft, shoulder, x, d], 2.8)
		l("414374", [dx + 1, a, shaft + 1, shoulder], 1.3)
		l("414374", [shaft + 1, shoulder, x + 1, d], 1.3)
		var joint := .44 + .11 * (j % 2)
		var seam := lerpf(a, d, joint)
		var cross := lerpf(dx, x, joint)
		l("01041e91", [cross + 2, seam, cross + 11, seam], 1.)
		if j % 4:
			l("757ba16b", [cross + 3, seam + 1, cross + 9, seam + 1], .73)
		p("40357652", [dx + 2, a + 2, dx + 6, a + 2, x + 7, d - 4, x + 3, d - 4])
		# Light rides the last curve of each rounded tile.
		var brilliance := rng.randf_range(.05, .75)
		l(Color(.63, .75, .98, brilliance), [shaft + 1, shoulder, x + 1, d], 1.)
		l("52547b", [dx + 1, a, dx1, b], 1.2)
		l("0e102c", [x, d, x1, c], 5.)
		l("3c3658", [x, d - 2, x1, c - 2], 1.)
		oval("14132c", x, d, 4.1, 3.6)
		oval("494867", x, d, 2.75, 2.8)
		oval("241938", x + .2, d + .35, 1.8, 1.9)
		if j % 4 == 0:
			oval("d6defa", x - 1, d - 2, .92, .75)
			l("f1ba8572", [x + 2, d + 3, x + 2, d + 6], .83)
		# A raised ridge cap, wider on the uppermost roof.
		l("0e0d29", [dx, a - 4, dx1, b - 4], 7.)
		l("575582", [dx, a - 6, dx1, b - 6], 1.4)
		l("6a4e6942", [dx + 2, a - 3, dx1 - 3, b - 3], 1.2)
		if j % 6 == 1:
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


func _pine(rng: RandomNumberGenerator) -> void:
	# Keep the trunk left of the two people meeting at the landing.
	place(V(-35, 0))
	p(
		"170e1b",
		[
			927,
			196,
			952,
			184,
			962,
			164,
			956,
			144,
			963,
			126,
			981,
			114,
			994,
			110,
			1001,
			96,
			988,
			82,
			987,
			72,
			991,
			61,
			998,
			51,
			1010,
			49,
			1002,
			61,
			997,
			72,
			1001,
			81,
			1016,
			96,
			1007,
			112,
			998,
			121,
			978,
			129,
			971,
			143,
			976,
			165,
			967,
			186,
			978,
			196
		]
	)
	for seg in [
		[961, 187, 970, 166, 964, 146, 968, 134, 985, 121],
		[989, 120, 1003, 110, 1009, 96, 995, 77],
		[997, 88, 992, 74, 999, 59, 1006, 54]
	]:
		l("594036", seg, 1.42)
	l("b06b3b", [974, 169, 973, 144, 978, 131, 994, 122, 1005, 116], 1.6)
	l("54657b", [941, 189, 957, 179, 960, 164, 956, 144, 963, 127], 1.3)
	for seg in [
		[986, 119, 977, 97, 956, 90, 943, 76, 941, 65],
		[978, 101, 964, 83, 955, 71],
		[1008, 107, 1028, 92, 1045, 89, 1064, 73, 1091, 69, 1104, 54],
		[1028, 91, 1038, 80, 1033, 62],
		[992, 73, 982, 55, 970, 49],
		[993, 63, 1008, 49, 1034, 46, 1053, 35]
	]:
		l("141221", seg, 5.2)
		l("5a3728", seg, 1.32)
	for pad in [
		V(940, 61),
		V(962, 71),
		V(953, 80),
		V(1021, 62),
		V(1070, 70),
		V(1101, 49),
		V(973, 46),
		V(1050, 31),
		V(1003, 33)
	]:
		_needles(pad.x, pad.y, rng)
	place(Vector2.ZERO)
	for i in range(4):
		var x := 926 + i * 15
		var y := 205 + rng.randf_range(-4., 2.)
		var h := rng.randf_range(8., 20.)
		p(
			"19172a",
			[
				x - 15,
				210,
				x - 14,
				y - h * .61,
				x - 3,
				y - h,
				x + 14,
				y - h * .72,
				x + 24,
				y + 5,
				x + 14,
				210
			]
		)
		p("3c3450", [x - 14, y - h * .61, x - 3, y - h, x + 14, y - h * .72, x + 5, y - h * .45])
		l("c38957", [x - 4, y - h, x + 14, y - h * .72, x + 18, y - h * .4], .91)
	for i in 33:
		var x := rng.randf_range(924., 997.)
		var h := rng.randf_range(2., 12.)
		var a := x + rng.randf_range(-10., 10.)
		p("334334" if i % 2 else "122730", [x, 209, a, 206 - h, x + 2, 209])
		if i % 3:
			l("b8a749", [a, 206 - h, lerpf(a, x, .45), 207 - h * .61], .69)


func _needles(x: float, y: float, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(27., 56.)
	var h := rng.randf_range(10., 17.)
	oval("07122c", x, y + 1, w * .96, h)
	for k in 11:
		var off := float(k - 5) / 5.
		var j := x + off * w
		var b := y - h * .5 * (1. - off * off)
		oval("162230", j, b + 7, w * .14, 6.)
		for n in 6:
			var tip := j + sin((j + n) * 2.8) * 8.
			var t := b + 3.5 + sin(1.83 * (j + n)) * 5.
			p("22393c" if n % 2 else "405645", [j - 1, b + 8, tip, t, j + 1, b + 8])
			l("8389547c", [j, b + 6, tip, t], .57)
	for j in 19:
		var t := (j - 9) / 9.
		var u := sqrt(maxf(0., 1. - t * t))
		var a := x + w * t
		var b := y - h * u + rng.randf_range(-4., 4.)
		var d := rng.randf_range(2., 8.)
		oval("132038", a, b + 4, d, d * .71)
		p("324136", [a - d, b + 2, a - 3, b - 2, a + 2, b - 1, a + d, b + 3, a + 3, b + 5])
		if j % 3:
			l("697849", [a - d, b + 1, a - 1, b - 2], 1.24)
		var shade := "576443" if j % 3 else "839447"
		for k in 3:
			var tip := a + rng.randf_range(-6., 6.)
			var rise := b - rng.randf_range(1., 6.)
			p(shade, [a - 1.4, b + 2, tip, rise, a + 1.3, b + 1])
			if k % 2:
				l("c3af51", [tip, rise, a, b - .4], .89)
		var low := b + rng.randf_range(5., 12.)
		p("203847", [a - 3, b + 4, a, low + 2, a + 6, b + 3])
		l("3e5944", [a + 4, low - 2, a, low], .8)
		if j % 4 == 0:
			l("f5b34e", [a, b - 1, a + 4, b - 3], 1.14)
			l("fff2ba", [a + 1, b - 1.2, a + 2.8, b - 2.9], .67)


func _sign() -> void:
	for y in [245, 354]:
		box("100a20", 1505, y, 55, 9)
		box("945569", 1509, y, 41, 2)
		l("452645", [1509, y + 31, 1539, y], 5.)
	grad("16162e", "652239", 1518, 226, 62, 164, 0)
	grad("302039", "7b1529", 1522, 228, 53, 159)
	box("351226", 1525, 231, 46, 153)
	grad("782533", "491328", 1527, 234, 42, 147, 0)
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
	for j in 4:
		glow(V(1548, 255 + j * 36), 25, "ff702851")
