extends RefCounted
## The Marlowe's neighbours and the west bank are part of the same four
## retained plates as the skyline. Leave the open strip down the avenue
## pale and uninterrupted so the hotel corner remains a clean silhouette.
# Same columns as Skyline.BLOCKS. West bank up to the river y=648,
# avenue down to its pavement y=735. Only the roof trim is painted here.
const TERRACES := [
	[
		[-360, 498, 71, 150, 10, 21, 0],
		[-285, 481, 32, 167, 4, 23, 1],
		[-246, 519, 60, 129, 8, 18, 2],
		[-181, 494, 45, 154, 6, 22, 3],
		[-137, 471, 33, 177, 4, 25, 0],
		[-105, 508, 57, 140, 8, 20, 1],
		[-52, 495, 34, 153, 4, 21, 2],
		[1595, 454, 9, 281, 3, 21, 3],
		[1607, 405, 38, 330, 3, 25, 0],
		[1645, 438, 41, 297, 3, 22, 1],
		[1686, 363, 54, 372, 4, 28, 2],
		[1741, 449, 68, 286, 5, 22, 3],
		[1810, 391, 61, 344, 4, 26, 0]
	],
	[
		[-355, 553, 95, 95, 10, 10, 1],
		[-277, 533, 74, 115, 8, 12, 2],
		[-205, 477, 37, 171, 4, 19, 3],
		[-161, 533, 51, 115, 5, 12, 0],
		[-116, 516, 56, 132, 6, 14, 1],
		[-68, 537, 58, 111, 6, 12, 2],
		[1595, 504, 93, 231, 6, 15, 3],
		[1664, 536, 76, 199, 5, 13, 0],
		[1741, 391, 99, 344, 6, 22, 1],
		[1835, 325, 115, 410, 7, 27, 2]
	],
	[
		[-358, 555, 99, 93, 9, 8, 2],
		[-260, 580, 46, 68, 4, 6, 3],
		[-217, 548, 59, 100, 5, 9, 0],
		[-158, 576, 104, 72, 9, 6, 1],
		[-51, 546, 45, 102, 4, 9, 2],
		[1595, 390, 40, 345, 3, 20, 3],
		[1734, 509, 110, 226, 6, 13, 0],
		[1820, 251, 115, 484, 6, 28, 1]
	],
	[
		[-352, 564, 101, 84, 7, 6, 3],
		[-247, 591, 104, 57, 8, 4, 0],
		[-149, 604, 68, 44, 5, 3, 1],
		[-72, 568, 72, 80, 5, 6, 2],
		[1595, 512, 73, 223, 3, 11, 3],
		[1755, 323, 175, 412, 9, 21, 0]
	]
]


static func district(a: Node2D, depth: int, stone: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 902 + depth
	for b in TERRACES[depth]:
		var x: int = b[0]
		var y: int = b[1]
		var w: int = b[2]
		var face := stone.lerp(Color("6b7ec9"), rng.randf_range(.03, .24))
		var side := stone.darkened(.23)
		var rim := face.lightened(.21)
		var corner := x + w * (.35 if x > 0 else .7)
		a.p(stone, [x, y, corner, y - 4., x + w, y])
		a.p(side, [corner, y - 4, x + w, y, corner, y])
		a.box(side, x + w * .2, y - 10., w * .49, 11.)
		a.box(rim, x + w * .2, y - 10., w * .49, 1.)
		a.l(rim, [x, y, corner, y - 4], .85)
		if x == 1686 or x == -205:
			for i in 4:
				var length := w * (.58 - i * .12)
				a.box(stone, x + (w - length) * .5, y - 13 - i * 7, length, 8.)
				a.box(rim, x + (w - length) * .5, y - 13 - i * 7, length, 1.)
			a.box(side, x + w * .5, y - 51., 1., 23.)
			a.glow(Vector2(x + w * .5, y - 52), 6., "ff674ac9")
	if depth == 1:
		a.glow(Vector2(-191, 565), 161., "90a3ff79", .61)
		a.glow(Vector2(1696, 542), 227., "adbcffb1", 1.18)
	if depth == 3:
		_ironwork(a)
	if depth == 2:
		a.glow(Vector2(1701, 657), 152., "ff967fa5", .89)


static func _ironwork(a: Node2D) -> void:
	# Fire escapes, a roof tank and a canopy of overhead tram wires.
	var iron := "0c1337"
	var edge := "575b9d"
	for x in [1784., 1830.]:
		a.box(iron, x, 279., 4., 41.)
		a.l(edge, [x, 279, x, 320], 1.)
	a.l(iron, [1786, 282, 1830, 313], 3.)
	a.l(iron, [1830, 282, 1786, 313], 3.)
	a.g("424b8d", iron, [1776, 231, 1839, 231, 1839, 287, 1776, 287], 0)
	for j in 8:
		var x := 1779. + j * 7.3
		a.box("161840", x, 231., 1.5, 56.)
	for j in [237., 258., 279.]:
		a.box(iron, 1776., j, 63., 2.)
		a.box(edge, 1776., j, 21., .85)
	a.p(iron, [1771, 231, 1808, 216, 1844, 231])
	a.l("8394d6", [1771, 231, 1808, 216], 1.2)
	a.box(iron, 1751, 317, 190, 8)
	a.box(edge, 1751, 318, 190, 1.)
	for j in 4:
		var y := 387. + j * 83.
		a.box(iron, 1743., y + 12., 118., 7.)
		a.l(edge, [1743, y + 12, 1861, y + 12], 1.2)
		a.box(iron, 1743., y - 12., 118., 2.)
		for i in 17:
			a.box(iron, 1743 + i * 7, y - 11., 1.1, 24)
		a.l(iron, [1754, y + 16, 1840, y + 97], 4.)
		a.l(iron, [1772, y + 16, 1858, y + 97], 3.)
		for i in 10:
			var offset := 8.1 * i
			a.l(iron, [1756 + offset, y + 16 + offset, 1772 + offset, y + 16 + offset], 1.6)


static func avenue(a: Node2D) -> void:
	var iron := "0c1337"
	for j in 3:
		var line := PackedVector2Array()
		for i in 19:
			var t := i / 18.
			line.append(
				Vector2(
					1554. + 275. * t,
					272. + (55. + j * 13.) * t + (50. + j * 6.) * 4. * t * (1. - t)
				)
			)
		a.stroke(line, Color(iron), 1.3 if j != 0 else 3.)
	# Lamp glow dissolves into mist at the end of the street.
	a.g("8882cc", "292963", [1524, 725, 1930, 725, 1930, 779, 1524, 779])
	a.p("374587", [1556, 765, 1698, 724, 1710, 724, 1627, 765])
	a.p("1c214b", [1755, 722, 1930, 692, 1930, 773, 1779, 769])
	a.p("6e79a7", [1725, 724, 1843, 761, 1796, 760])
	a.g("4a4a91", "262651", [1579, 687, 1671, 715, 1671, 726, 1579, 755])
	a.p("2a2854", [1753, 677, 1855, 632, 1931, 673, 1931, 751, 1753, 725])
	for j in 5:
		var y := 718. + j * 6.
		a.p("adb5ef67", [1612, y + 19, 1669, y + 6, 1673, y + 8])
		a.p("1d224d", [1768, y + 2, 1811, y + 14, 1790, y + 12])
	a.glow(Vector2(1702, 704), 116., "be81afac", .73)
	for x in [1656., 1683., 1725., 1760.]:
		var h: float = absf(x - 1705.) * 1.42
		var floor_y := 724. + h * .29
		a.box("191e43", x - 1., floor_y - h, 2., h)
		a.box("101136", x - 2., floor_y - 7., 4., 8.)
		a.box("121136", x - 3.5, floor_y - h - 5., 7., 6.)
		a._bulb(Vector2(x, floor_y - h - 2.), h * .026 + .48)
		if not a.dark.has(a.bulbs.size() - 1):
			a.glow(Vector2(x, floor_y + 3), h * .35, "ff984e9b", .45)
			for i in 6:
				var w := 3. + 2.6 * sin(i * 1.35)
				var y := floor_y + i * 1.8
				a.p("fdbf7392", [x - w, y, x + .5, y - .8, x + w, y])
