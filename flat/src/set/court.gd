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
	var d := Vector2((at.x - 300.) / (430. if at.x < 300. else 860.), (at.y - 744.) / 92.)
	return clampf(1.08 - d.length(), 0., 1.)


static func ground() -> Paper:
	var p := Paper.new()
	var tone := func(at: Vector2) -> Paper.Tone:
		var v := clampf((at.y - 744.) / 160., 0., 1.)
		var u := clampf((at.x - 200.) / 1300., 0., 1.)
		var back := Color("#4a57c0").lerp(Color("#3a46a8"), u)
		var front := Color("#4250bd").lerp(Color("#2a389b"), u)
		var w := spill(at)
		var g := clampf(1. - Vector2((at.x - 1580.) / 260., (at.y - 742.) / 40.).length(), 0., 1.)
		# Beyond the light's edge the ground still blushes.
		return Paper.tone(back.lerp(front, v), Color("#9a78c2").lerp(Color("#ffa078"), g), Vector4(.85 * w * w * (3. - 2. * w), 0., 0., g), 1.)
	p.field(Rect2(-400., 735., 2400., 30.), 72, 3, tone)
	p.field(Rect2(-400., 765., 2400., 60.), 72, 5, tone)
	p.field(Rect2(-400., 825., 2400., 325.), 36, 3, tone)
	# The light itself leaves the arch as one long wedge with a cut edge. It
	# goes from peach through rose to mauve, and it's paler up by the sill.
	var upper := [-90, 735, 700, 735, 880, 741, 1060, 744, 1230, 752, 1450, 792]
	var lower := [1340, 838, 1230, 829, 1060, 816, 880, 802, 700, 790, 520, 784, 350, 779, 180, 764, 40, 751, -90, 744.6]
	p.spread(Paper.join([upper, lower]), 34., func(at: Vector2) -> Paper.Tone:
		var base: Paper.Tone = tone.call(at)
		var away := maxf(0., at.x - 480.)
		var down := clampf((at.y - 748.) / (24. + away * .04), 0., 1.)
		var hot := Color("#ffa672").lerp(Color("#ec9a86"), down * .75)
		hot = hot.lerp(Color("#e88f92"), smoothstep(40., 330., away)).lerp(Color("#b583b4"), smoothstep(260., 560., away)).lerp(Color("#8d76cc"), smoothstep(520., 860., away))
		hot = hot.lerp(Color("#b07fae"), 1. - smoothstep(20., 210., at.x))
		var much := smoothstep(-80., 190., at.x) * (1. - .42 * smoothstep(60., 620., away)) * (1. - smoothstep(560., 900., away))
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
	# A raking shade across the flank.
	p.shape([914, 754, 1176, 527, 1042, 756], Paper.ramp(Paper.tone("#3d4dbb"), Paper.tone("#4152c0"), 960., 750., 1170., 540.))
	p.shape([1240, 498, 1452, 372, 1500, 372, 1500, 410, 1300, 756, 1186, 756], Paper.tone("#5567d3"))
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


## The tower's lit face, cut away where the doorway stands.
static func gate_face() -> Paper:
	var p := Paper.new()
	var lit := Paper.ramp(Paper.tone("#7c88e2"), Paper.tone("#6470d2"), 1490., -170., 1560., 345.)
	var left := Paper.curve([1508, 146, 1510, 122, 1518, 97, 1531, 74], 5)
	var right := Paper.curve([1531, 74, 1543, 92, 1550, 113, 1553, 136], 5)
	p.shape(Paper.join([[1500, -220, 1566, -242, 1566, 349, 1553, 346], Paper.flip(right), Paper.flip(left), [1508, 344, 1500, 344]]), lit)
	_merlons(p)
	# Where the rope goes in.
	p.shape([1525, 57, 1537, 54.6, 1537, 69, 1525, 70.6], Paper.tone("#241a4c"))
	p.shape([1525, 57, 1537, 54.6, 1537, 56.6, 1525, 59], Paper.tone("#a9b2f0"))
	return p


static func _merlons(p: Paper) -> void:
	var lit := Paper.ramp(Paper.tone("#838ee6"), Paper.tone("#7c88e2"), 0., -270., 0., -220.)
	p.shape([1500, -246, 1518, -252, 1518, -224, 1500, -218], lit)
	p.shape([1540, -260, 1566, -269, 1566, -240, 1540, -232], lit)
	p.shape([1500, -246, 1518, -252, 1518, -249.6, 1500, -243.6], Paper.tone("#bcc2f6"))
	p.shape([1540, -260, 1566, -269, 1566, -266.4, 1540, -257.4], Paper.tone("#bcc2f6"))


## Its near part, which hides whoever has gone through.
static func gate_front() -> Paper:
	var p := Paper.new()
	p.shape([1553, 0, 1566, 0, 1566, 349, 1553, 346], Paper.ramp(Paper.tone("#757fdd"), Paper.tone("#6470d2"), 0., 0., 0., 345.))
	p.shape(Paper.join([[1553, 0], Paper.curve([1531, 74, 1543, 92, 1550, 113, 1553, 136], 5), [1553, 10]]), Paper.tone("#6e7ad9"))
	var dark := Paper.ramp(Paper.tone("#2b399d"), Paper.tone("#33429f"), 0., -60., 0., 350.)
	p.shape([1566, -242, 1786, -202, 1786, 350, 1566, 349], dark)
	for m in [[1566., 1596., -269., -238.], [1628., 1660., -257., -226.], [1692., 1724., -245., -214.], [1756., 1786., -233., -204.]]:
		p.shape([m[0], m[2], m[1], m[2] + 5.6, m[1], m[3] + 5., m[0], m[3]], dark)
	# A slot with a lamp somewhere behind it.
	p.shape([1652, 118, 1660, 104, 1668, 119, 1668, 186, 1652, 186], Paper.tone("#1a225f"))
	p.shape([1652, 146, 1668, 146, 1668, 186, 1652, 186], Paper.ramp(Paper.tone("#1a225f"), Paper.tone("#1a225f", "#f39358", GATE), 0., 138., 0., 176.))
	# The near corner's edge, sharp with moonlight.
	p.shape([1564.6, -241, 1567, -241.4, 1567, 349, 1564.6, 349], Paper.tone("#aab2f1"))
	# The terrace's lip under the tower.
	p.shape([1553, 344, 1800, 349, 2000, 337, 2000, 341, 1800, 353, 1553, 348.6], Paper.tone("#c9a9cc"))
	return p


## The crane beam over the gallery, with the wheel hung from its end.
static func crane() -> Paper:
	var p := Paper.new()
	var front := Paper.ramp(Paper.tone("#5a2c60"), Paper.tone("#452452"), 1430., 60., 1620., 40.)
	p.shape([1566, 118, 1590, 124, 1500, 44, 1476, 47], Paper.tone("#3a2050"))
	p.shape([1566, 118, 1566, 140, 1470, 58, 1476, 47], Paper.tone("#1a123c"))
	p.shape([1426, 28, 1636, 4, 1636, 30, 1426, 50], front)
	p.shape([1426, 50, 1636, 30, 1636, 38, 1440, 57, 1426, 56], Paper.tone("#17113a"))
	p.shape([1426, 28, 1636, 4, 1636, 6.4, 1426, 30.4], Paper.tone("#8a5a94"))
	# Iron strap and cheeks.
	p.shape([1448, 47, 1458, 46, 1458, 84, 1448, 84], Paper.tone("#141037"))
	return p
