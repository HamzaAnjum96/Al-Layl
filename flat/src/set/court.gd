extends RefCounted
## The courtyard: ground, stairs, the terrace on the right and the gate tower.
const Paper := preload("res://src/paint/paper.gd")
const GATE := Paper.GATE

const BASE := 746.          # where the walls meet the ground
const FOOT := Vector2(870., 753.)
const LANDING := Vector2(1452., 343.)
const RISERS := 15


## Each tread as (left, right, height), from the ground up. The last one is
## the landing. They widen as they climb.
static func treads() -> Array:
	var out := []
	var x := FOOT.x
	var rise := (FOOT.y - LANDING.y) / RISERS
	for i in RISERS:
		var w := 27. + 2.235 * i if i < RISERS - 1 else 60.
		out.append(Vector3(x, x + w, FOOT.y - rise * (i + 1)))
		x += w
	return out


## The coffee house's light on the ground, and the gate arch's.
static func spill(at: Vector2) -> float:
	var d := Vector2((at.x - 330.) / (460. if at.x < 330. else 900.), (at.y - 744.) / 96.)
	return clampf(1.08 - d.length(), 0., 1.)


static func ground() -> Paper:
	var p := Paper.new()
	var tone := func(at: Vector2) -> Paper.Tone:
		var v := clampf((at.y - 744.) / 120., 0., 1.)
		var u := smoothstep(-60., 1400., at.x)
		var back := Color("#4a58c0").lerp(Color("#2f3ca0"), u)
		var front := Color("#4856c0").lerp(Color("#2a3a9e"), u)
		var w := spill(at)
		var g := clampf(1. - Vector2((at.x - 1580.) / 260., (at.y - 742.) / 40.).length(), 0., 1.)
		# Beyond the light's edge the ground still blushes.
		return Paper.tone(back.lerp(front, v), Color("#8a6cbc").lerp(Color("#ffa078"), g), Vector4(.80 * w * w * (3. - 2. * w), 0., 0., g), 1.)
	p.field(Rect2(-400., 735., 2400., 30.), 72, 3, tone)
	p.field(Rect2(-400., 765., 2400., 60.), 72, 5, tone)
	p.field(Rect2(-400., 825., 2400., 325.), 36, 3, tone)
	# Behind the coffee house's corner the wall stands further back. The ground
	# there gets only what comes round it.
	p.field(Rect2(580., 717.4, 296., 18.), 16, 2, func(at: Vector2) -> Paper.Tone:
		return Paper.tone("#4450b2", Color("#564ba6").lerp(Color("#6f6ac4"), smoothstep(700., 790., at.x)), Vector4(.9, 0., 0., 0.), .6))
	# The light itself leaves the arch as one long wedge with a cut edge. It
	# goes from peach through rose to mauve, and it's paler up by the sill.
	var upper := [-90, 735, 700, 735, 880, 741, 1060, 744, 1230, 750, 1460, 790]
	var lower := [1360, 842, 1230, 832, 1060, 818, 880, 802, 700, 789, 520, 784, 350, 779, 180, 764, 40, 751, -90, 744.6]
	p.spread(Paper.join([upper, lower]), 34., func(at: Vector2) -> Paper.Tone:
		var base: Paper.Tone = tone.call(at)
		var away := maxf(0., at.x - 480.)
		var down := clampf((at.y - 748.) / (24. + away * .04), 0., 1.)
		var hot := Color("#ffa372").lerp(Color("#f29482"), down * .75)
		hot = hot.lerp(Color("#f4937c"), smoothstep(40., 200., away)).lerp(Color("#dd8b98"), smoothstep(190., 360., away)).lerp(Color("#ba82b0"), smoothstep(360., 560., away)).lerp(Color("#8f74c2"), smoothstep(560., 880., away))
		hot = hot.lerp(Color("#b07fae"), 1. - smoothstep(20., 210., at.x))
		var much := smoothstep(-80., 190., at.x) * (1. - .16 * smoothstep(200., 560., away)) * (1. - smoothstep(560., 940., away))
		return Paper.tone(base.cool, hot, Vector4(much, 0., 0., 0.), 1.))
	return p


static func stairs() -> Paper:
	var p := Paper.new()
	var steps := treads()
	var out := PackedVector2Array([FOOT])
	for s in steps:
		out.append(Vector2(s.x, s.z))
		out.append(Vector2(s.y, s.z - 1.5))
	# The terrace runs on to the right, behind the tower's foot.
	out.append(Vector2(2000., 338.))
	out.append(Vector2(2000., BASE + 10.))
	out.append(Vector2(1500., BASE + 10.))
	var wall := Paper.ramp(Paper.tone("#6b74d9"), Paper.tone("#5061cc"), 900., 740., 1420., 420.)
	p.shape(out, wall)
	p.brush(out, wall.at, 90, 45, 1.02, 34., .5, .055)
	# A raking shade across the flank.
	p.shape([914, 754, 1176, 527, 1042, 756], Paper.ramp(Paper.tone("#3d4dbb"), Paper.tone("#4152c0"), 960., 750., 1170., 540.))
	p.shape([1240, 498, 1452, 372, 1556, 341, 1300, 756, 1186, 756], Paper.ramp(Paper.tone("#5a6bd5"), Paper.tone("#5163cf"), 1220., 740., 1480., 380.))
	# Rosy treads and a hairline down each riser.
	for i in steps.size():
		var s: Vector3 = steps[i]
		var thick := lerpf(7., 3.2, i / 14.)
		var right := s.y if i < steps.size() - 1 else 1510.
		p.shape([s.x - .8, s.z + 1.5, s.x + thick * 1.2, s.z - thick * .5, right, s.z - thick * .5 - 1.6, right, s.z + thick * .5 - 1.4, s.x - .8, s.z + thick * .6 + 1.4], Paper.tone("#d9b4cc", "#ffc0a0", Vector4(.4, 0., 0., 0.)))
		var foot := FOOT.y if i == 0 else float(steps[i - 1].z)
		p.shape([s.x - .8, s.z + 1.5, s.x + 1.2, s.z + 1.5, s.x + .9, foot, s.x - .4, foot], Paper.tone("#a7a4e4"))
	return p


static func arch() -> Paper:
	var p := Paper.new()
	p.shift(60.)
	var band := Paper.ramp(Paper.tone("#36389b"), Paper.tone("#2c3da2"), 0., 420., 0., 750.)
	var left := Paper.curve([1428, 536, 1441, 505, 1466, 470, 1503, 436, 1553, 409], 5)
	var right := Paper.curve([1553, 409, 1603, 432, 1645, 468, 1668, 503, 1680, 536], 5)
	p.shape(Paper.join([[1428, 758], left, right, [1680, 758]]), band)
	# The passage beyond, all lamplight, with a dark pier standing in it.
	var hot := Paper.ramp(Paper.tone("#38255c", "#fb9358", GATE), Paper.tone("#33225a", "#f3a07e", GATE), 0., 440., 0., 735.)
	var pink := Paper.ramp(Paper.tone("#38255c", "#f38a62", GATE), Paper.tone("#3a2a6a", "#c98bab", GATE), 0., 470., 0., 730.)
	p.shape(Paper.join([[1472, 740, 1472, 549], Paper.curve([1472, 549, 1483, 530, 1498, 512], 3), Paper.curve([1498, 512, 1512, 530, 1520, 552, 1521, 577], 4), [1517, 577, 1517, 740]]), hot)
	p.shape(Paper.join([[1545, 469], Paper.curve([1553, 463, 1590, 482, 1620, 512, 1634, 548], 4), [1634, 740, 1585, 740, 1585, 523], Paper.curve([1585, 523, 1579, 503, 1566, 485, 1545, 469], 4)]), pink)
	p.shape(Paper.join([Paper.curve([1498, 512, 1518, 489, 1545, 469], 4), Paper.curve([1545, 469, 1566, 485, 1579, 503, 1585, 523], 4), [1585, 740, 1517, 740, 1517, 577, 1521, 577], Paper.curve([1521, 577, 1520, 552, 1512, 530, 1498, 512], 4)]), Paper.ramp(Paper.tone("#20267a"), Paper.tone("#242f8c"), 0., 480., 0., 740.))
	# The sill's lit floor.
	p.shape([1472, 728, 1517, 728, 1517, 742, 1472, 740], Paper.tone("#38255c", "#ffb070", GATE))
	p.shape([1536, 723, 1634, 725, 1634, 736, 1535, 731], Paper.tone("#3a2a6a", "#eb9b90", GATE))
	return p


## The doorway through the gate tower: the part people pass in front of, and
## what the gate comes down over.
static func gate_back() -> Paper:
	var p := Paper.new()
	p.shape([1500, -200, 1562, -206, 1562, 348, 1500, 346], Paper.tone("#241a4c"))
	p.shape([1506, 60, 1556, 60, 1556, 347, 1506, 345], Paper.ramp(Paper.tone("#2a1d52", "#8d3f58", GATE), Paper.tone("#2b1f58", "#ff9a58", GATE), 0., 90., 0., 345.))
	# The far jamb catches the light inside.
	p.shape([1506, 60, 1519, 60, 1515, 148, 1515, 345, 1506, 345], Paper.ramp(Paper.tone("#4a3a88", "#e07a58", GATE), Paper.tone("#4a3a88", "#ffb870", GATE), 0., 90., 0., 340.))
	return p


## The doorway's outline, from its left foot round to its right one.
static func _door() -> PackedVector2Array:
	var left := Paper.curve([1508, 146, 1510, 122, 1518, 97, 1531, 74], 5)
	var right := Paper.curve([1531, 74, 1543, 92, 1550, 113, 1553, 136], 5)
	return Paper.join([[1508, 344], left, right, [1553, 346]])


## What the crane's timber throws on the tower's lit face, moved down the
## moon's way.
static func _crane_shade(p: Paper, wall: PackedVector2Array) -> void:
	for timber in [[1446, 30, 1648, 7, 1648, 36, 1446, 59], [1476, 52, 1497, 50, 1600, 143, 1600, 166], [1553, 45, 1567, 43, 1600, 92, 1600, 112]]:
		var fallen := Paper.pts(timber)
		for i in fallen.size():
			fallen[i] += Vector2(15., 23.)
		for piece in Geometry2D.intersect_polygons(fallen, wall):
			if not Geometry2D.triangulate_polygon(piece).is_empty():
				p.shape(piece, Paper.ramp(Paper.tone("#4b58c0"), Paper.tone("#4450b8"), 0., 40., 0., 200.))


## The tower's lit face, cut away where the doorway stands.
static func gate_face() -> Paper:
	var p := Paper.new()
	var lit := Paper.ramp(Paper.tone("#7c88e2"), Paper.tone("#6470d2"), 1490., -170., 1560., 345.)
	var door := _door()
	var wall := Paper.join([[1500, -220, 1566, -242, 1566, 349], Paper.flip(door), [1500, 344]])
	p.shape(wall, lit)
	p.brush([1500, -215, 1552, -232, 1552, 66, 1500, 66], lit.at, 9, 61, 1.25, 16., .5)
	_crane_shade(p, wall)
	# A band of thinner plaster follows the arch, with its edge in the moon.
	p.shape(Paper.join([[1500, 344], [1500, 139], Paper.curve([1500, 139, 1503, 114, 1512, 86, 1531, 62], 5), Paper.curve([1531, 74, 1518, 97, 1510, 122, 1508, 146], 5), [1508, 344]]), Paper.ramp(Paper.tone("#5863c8"), Paper.tone("#525dc4"), 0., 80., 0., 340.))
	_merlons(p)
	# Where the rope goes in.
	p.shape([1523.6, 56, 1538, 53, 1538, 70, 1523.6, 72], Paper.tone("#1d1745"))
	p.shape([1523.6, 56, 1538, 53, 1538, 55.2, 1523.6, 58.2], Paper.tone("#a9b2f0"))
	return p


static func _merlons(p: Paper) -> void:
	var lit := Paper.ramp(Paper.tone("#838ee6"), Paper.tone("#7c88e2"), 0., -270., 0., -220.)
	p.shape([1500, -246, 1518, -252, 1518, -224, 1500, -218], lit)
	p.shape([1540, -260, 1566, -269, 1566, -240, 1540, -232], lit)
	p.shape([1500, -246, 1518, -252, 1518, -249.6, 1500, -243.6], Paper.tone("#bcc2f6"))
	p.shape([1540, -260, 1566, -269, 1566, -266.4, 1540, -257.4], Paper.tone("#bcc2f6"))


## The tower's far side gets only what comes up off the terrace.
static func _dusk(at: Vector2) -> Paper.Tone:
	var c := Color("#26359a").lerp(Color("#3547ae"), smoothstep(-40., 330., at.y))
	return Paper.tone(c.lerp(Color("#2a3590"), .6 * smoothstep(1610., 1790., at.x)))


## Its near part, which hides whoever has gone through.
static func gate_front() -> Paper:
	var p := Paper.new()
	var jamb := Paper.pts([1553, 0, 1566, 0, 1566, 349, 1553, 346])
	p.shape(jamb, Paper.ramp(Paper.tone("#757fdd"), Paper.tone("#6470d2"), 0., 0., 0., 345.))
	p.shape(Paper.join([[1553, 0], Paper.curve([1531, 74, 1543, 92, 1550, 113, 1553, 136], 5), [1553, 10]]), Paper.tone("#6e7ad9"))
	_crane_shade(p, jamb)
	var face := Paper.pts([1566, -242, 1781, -203, 1794, 351, 1566, 349])
	p.spread(face, 34., _dusk)
	p.brush(face, _dusk, 46, 62, -.95, 26., .62, .11)
	for m in [[1566., 1596., -269., -238.], [1628., 1660., -257., -226.], [1692., 1724., -245., -214.], [1752., 1781., -233., -204.]]:
		p.shape([m[0], m[2], m[1], m[2] + 5.6, m[1], m[3] + 5., m[0], m[3]], Paper.tone("#26359a"))
	# A course of stone stands out round the top.
	p.shape([1562, -101, 1785, -73, 1785, -60, 1562, -87], Paper.tone("#3a4bb0"))
	p.shape([1562, -101, 1785, -73, 1785, -70.6, 1562, -98.6], Paper.tone("#6676d2"))
	p.shape([1566, -86.5, 1784, -60, 1784, -52, 1566, -77], Paper.tone("#1c2980"))
	for i in 4:
		_pole(p, 1637. + i * 37., 74. + i * 2.6)
	_slot(p)
	_bare(p, Vector2(1594., 222.))
	# The foot leans out, and the top of it finds the sky.
	p.spread([1566, 319, 1793, 321, 1802, 352, 1566, 350], 30., func(at: Vector2) -> Paper.Tone: return Paper.tone(Color("#2b3ca4").lerp(Color("#2a3794"), smoothstep(1590., 1800., at.x))))
	p.shape([1566, 317.4, 1793, 319.4, 1793.6, 322, 1566, 320], Paper.tone("#5a6bce"))
	# The near corner's edge, sharp with moonlight.
	p.shape([1564.6, -241, 1567, -241.4, 1567, 349, 1564.6, 349], Paper.tone("#aab2f1"))
	# The terrace's lip under the tower.
	p.shape([1553, 344, 1800, 349, 2000, 337, 2000, 341, 1800, 353, 1553, 348.6], Paper.tone("#c9a9cc"))
	return p


## A mangrove pole built into the wall, its end sticking out.
static func _pole(p: Paper, x: float, y: float) -> void:
	p.shape([x - 1., y + 3., x + 15., y + 2., x + 20., y + 9., x + 3., y + 10.], Paper.tone("#1e2b86"))
	p.shape([x, y - 3.4, x + 16., y - 6.2, x + 16., y + .8, x, y + 3.2], Paper.tone("#3b1f4f"))
	p.shape([x, y - 3.4, x + 16., y - 6.2, x + 16., y - 4.8, x, y - 2.], Paper.tone("#6d4a86"))
	p.shape([x + 16., y - 6.2, x + 18.8, y - 5., x + 18.8, y + 1.4, x + 16., y + .8], Paper.tone("#5a3262"))


## A slot with a lamp somewhere behind it. We see the thickness of the wall on
## its far side.
static func _slot(p: Paper) -> void:
	p.shape([1650, 121, 1660, 103, 1670, 122, 1670, 189, 1650, 188], Paper.tone("#141b58"))
	p.shape([1650, 148, 1665, 148, 1665, 189, 1650, 188], Paper.ramp(Paper.tone("#141b58"), Paper.tone("#1a225f", "#e77f50", GATE), 0., 144., 0., 184.))
	p.shape([1665, 112.6, 1670, 122, 1670, 189, 1665, 189], Paper.ramp(Paper.tone("#3d4eb2"), Paper.tone("#4a5bc0", "#ffb674", GATE), 0., 126., 0., 184.))
	p.shape([1646, 188, 1674, 189.2, 1674, 193.4, 1646, 192], Paper.tone("#5869cb"))
	p.shape([1646, 192, 1674, 193.4, 1672, 198, 1649, 196.6], Paper.tone("#1e2b86"))


## Where the plaster has come away from the stones.
static func _bare(p: Paper, at: Vector2) -> void:
	var put := func(list: Array) -> PackedVector2Array:
		var out := Paper.pts(list)
		for i in out.size():
			out[i] += at
		return out
	p.shape(put.call([0, 6, 9, -1, 24, 2, 33, -4, 47, 3, 52, 14, 46, 22, 55, 33, 41, 41, 30, 38, 22, 47, 8, 42, 11, 30, -3, 24, 3, 15]), Paper.tone("#1f2d8c"))
	for s in [
		[4, 7, 18, 4, 18, 13, 5, 14.6], [20.4, 4.4, 36, 1, 37, 11, 20.6, 12.6], [39.4, 2.6, 46, 5, 49.6, 13, 39.6, 13.4],
		[5, 17, 11, 16.2, 12, 25, 1, 22.6], [13.6, 16, 30, 14.6, 30, 24, 14, 25.4], [32.4, 14.6, 46, 15.8, 44, 22, 46, 25, 32.6, 24.6],
		[14, 28, 24, 27.4, 24.6, 36, 13, 37.6], [27, 27.2, 47, 27.6, 51, 33, 41, 37.6, 27.4, 35.6], [12, 39.6, 22, 38.6, 20.6, 44, 11, 41.6]
	]:
		var tone: float = [1., 1.14, .9][int(s[0]) % 3]
		p.shape(put.call(s), Paper.tone("#3546aa").dim(tone))


## The timber the tower's lantern hangs from.
const HOOK := Vector2(1706., 181.)

static func bracket() -> Paper:
	var p := Paper.new()
	p.shape([1758, 178, 1764, 184, 1764, 249, 1758, 244], Paper.tone("#1c2980"))
	p.shape([1749.4, 219, 1749.4, 229, 1718, 184.6, 1725, 184], Paper.tone("#2c1740"))
	p.shape([1749.4, 219, 1725, 184, 1726.6, 184, 1749.4, 216.4], Paper.tone("#6d4a86"))
	p.shape([1694, 171, 1752, 176.6, 1752, 185.6, 1694, 180], Paper.ramp(Paper.tone("#4b2658"), Paper.tone("#3b1f4f"), 1694., 0., 1752., 0.))
	p.shape([1694, 171, 1752, 176.6, 1752, 178.2, 1694, 172.6], Paper.tone("#7d5896"))
	p.shape([1689.6, 172.2, 1694, 171, 1694, 180, 1689.6, 180.6], Paper.tone("#6a4580"))
	p.shape([1749, 170, 1758, 171, 1758, 244, 1749, 245], Paper.ramp(Paper.tone("#472353"), Paper.tone("#341b49"), 0., 170., 0., 245.))
	p.grain([1758, 172, 1758, 243, 1749, 244, 1749, 171], Paper.tone("#40204f"), 3, 66, .5, 2.2)
	p.shape([1749, 170, 1750.6, 170.2, 1750.6, 244.8, 1749, 245], Paper.tone("#6d4a86"))
	return p


## What its lantern does to the wall, and the edges it catches.
static func halo() -> Array[Paper]:
	var glow := Paper.new()
	glow.glow(Vector2.ZERO, 128., Paper.tone("#8a62b8"), 1., .62)
	glow.glow(Vector2.ZERO, 84., Paper.tone("#e2806a"), 1., .80)
	glow.glow(Vector2.ZERO, 46., Paper.tone("#ffab63"), 1., .62)
	var rims := Paper.new()
	rims.shape([1694, 178.6, 1746, 183.6, 1746, 185.2, 1694, 180.2], Paper.tone("#e08a62"))
	rims.shape([1718, 184.6, 1719.8, 184.4, 1749.4, 226, 1749.4, 229], Paper.tone("#d27a5c"))
	rims.shape([1749, 196, 1750.8, 196, 1750.8, 243, 1749, 244], Paper.tone("#d27a5c"))
	return [glow, rims]


## The crane over the gallery: a beam, a post and two braces, all mortised.
const CRANE := [
	[1412, 35, 1423, 25, 1646, 3, 1646, 35, 1428, 63, 1412, 56], [1476, 50, 1497, 48, 1600, 142, 1600, 172],
	[1599, 18, 1627, 18, 1627, 205, 1599, 194], [1553, 42, 1569, 40, 1602, 88, 1602, 112]
]

static func crane() -> Paper:
	var p := Paper.new()
	var front := Paper.ramp(Paper.tone("#5a2f62"), Paper.tone("#3d2050"), 1420., 60., 1640., 30.)
	var post := Paper.ramp(Paper.tone("#4a2656"), Paper.tone("#371c4b"), 0., 20., 0., 200.)
	var under := Paper.tone("#160f35")
	var edge := Paper.tone("#8a629c")
	# The short strut, furthest back.
	p.shape([1553, 42, 1567, 40, 1602, 91, 1602, 112], Paper.tone("#2b173f"))
	p.shape([1567, 40, 1569, 40, 1602, 88, 1602, 91], Paper.tone("#5d3b74"))
	# The post, pinned to the tower.
	p.shape([1619, 20, 1627, 22, 1627, 206, 1619, 199], Paper.tone("#1b123a"))
	p.shape([1599, 20, 1619, 18, 1619, 199, 1599, 194], post)
	p.grain([1618, 22, 1618, 196, 1600, 192, 1600, 24], post, 6, 71, .55, 3.)
	p.shape([1599, 20, 1601, 20, 1601, 194.6, 1599, 194], Paper.tone("#77538e"))
	# The long brace.
	p.shape([1470, 50, 1478, 50, 1600, 162, 1600, 172], under)
	var brace := Paper.ramp(Paper.tone("#5a2f62"), Paper.tone("#43234f"), 1480., 50., 1600., 160.)
	p.shape([1476, 50, 1497, 48, 1600.4, 141.6, 1600.4, 164], brace)
	p.grain([1480, 51, 1600, 160, 1600, 145, 1496, 50], brace, 6, 72, .55, 3.)
	p.shape([1497, 48, 1500, 48, 1600.4, 139, 1600.4, 141.6], edge)
	for q in [Vector2(1490., 57.), Vector2(1607., 152.)]:
		p.disc(q, 2.4, Paper.tone("#1b123a"), 1., 8)
	# The beam.
	p.shape([1446, 50, 1646, 27, 1646, 35, 1446, 58.6], under)
	p.shape([1446, 25.7, 1646, 2.8, 1646, 28, 1446, 51], front)
	p.grain([1450, 27, 1644, 5, 1644, 27, 1450, 49], front, 15, 73, .6, 3.2)
	p.shape([1446, 25.7, 1646, 2.8, 1646, 5, 1446, 28], edge)
	p.shape([1646, 2.8, 1650, 4, 1650, 35, 1646, 35], under)
	# An iron strap holds it to the post.
	p.shape([1605, 5, 1613, 4, 1613, 40, 1605, 41], Paper.tone("#120d2f"))
	p.shape([1605, 5, 1606.6, 4.8, 1606.6, 40.8, 1605, 41], Paper.tone("#4d3f7c"))
	# Its end: a collar, and the tenon through it.
	p.shape([1412.6, 35.4, 1417, 34.2, 1417, 54.6, 1412.6, 54.2], Paper.tone("#9a6aa4"))
	p.shape([1417, 34.2, 1427, 33, 1427, 53.6, 1417, 54.6], front)
	p.shape([1412.6, 54.2, 1417, 54.6, 1427, 53.6, 1427, 57, 1417, 58.4], under)
	p.shape([1423.6, 25.8, 1428.6, 23.8, 1428.6, 59.8, 1423.6, 59], Paper.tone("#9a6aa4"))
	p.shape([1428.6, 23.8, 1442.6, 22.2, 1442.6, 58.2, 1428.6, 59.8], Paper.ramp(Paper.tone("#673768"), Paper.tone("#4e2858"), 0., 22., 0., 59.))
	p.grain([1430, 25, 1442, 24, 1442, 57, 1430, 58], Paper.tone("#5a2f60"), 5, 74, .55, 3.)
	p.shape([1423.6, 25.8, 1428.6, 23.8, 1442.6, 22.2, 1442.6, 24, 1428.6, 25.6, 1423.6, 27.6], Paper.tone("#b287ba"))
	p.shape([1423.6, 59, 1428.6, 59.8, 1442.6, 58.2, 1442.6, 62, 1428.6, 63.8], under)
	# The staple under the beam, and the eye in it.
	p.shape([1445, 50, 1449.4, 49.6, 1449.4, 67, 1445, 67], Paper.tone("#1a1338"))
	p.shape([1457, 48.6, 1461.4, 48.2, 1461.4, 67, 1457, 67], Paper.tone("#1a1338"))
	p.shape([1445, 62.6, 1461.4, 62.6, 1461.4, 67.6, 1445, 67.6], Paper.tone("#1a1338"))
	p.shape([1445, 50, 1446.4, 49.9, 1446.4, 67.6, 1445, 67.6], Paper.tone("#6a5692"))
	return p
