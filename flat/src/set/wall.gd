extends RefCounted
## The long wall, the bay window and everything painted flat on it.
## Numbers in the left half are 50 units right of where they land.
const Paper := preload("res://src/paint/paper.gd")

## The parapet people pass behind on the rampart.
const PARAPET := [-400, 230, 80, 238, 190, 242, 310, 244.5, 420, 247, 555, 240, 555, 216, 868, 193]

## The bay's openings: middle, point and sill of each.
const PANES := [Vector3(704., 279., 341.), Vector3(741.5, 273.5, 340.), Vector3(780.5, 272., 338.5)]


static func paint() -> Paper:
	var p := Paper.new()
	_mass(p)
	_moonlight(p)
	_bay(p)
	return p


static func _mass(p: Paper) -> void:
	# All of it in the moon's shade first.
	var shade := func(at: Vector2) -> Paper.Tone:
		var u := clampf((at.x - 300.) / 1000., 0., 1.)
		var v := clampf((at.y - 250.) / 500., 0., 1.)
		var c := Color("#3547b2").lerp(Color("#2c3c9f"), u).lerp(Color("#2f3fa6"), v * .6)
		# By the coffee house the air itself is warm.
		var near := smoothstep(650., 455., at.x) * smoothstep(230., 420., at.y)
		return Paper.tone(c, "#7a57b4", Vector4(near * .9, 0., 0., 0.), 1.)
	p.field(Rect2(-400., 262., 1268., 498.), 48, 12, shade)
	p.field(Rect2(868., 364., 1132., 396.), 12, 6, shade)
	var lit := Paper.ramp(Paper.tone("#626dd4"), Paper.tone("#5a66ce"), 0., 225., 0., 300.)
	p.shape(Paper.join([PARAPET, [868, 268, -400, 268]]), lit)


static func _moonlight(p: Paper) -> void:
	# The left block, from the parapet down past the lamp. The lantern's pool
	# on it ends wherever the shader says it does.
	var left := func(at: Vector2) -> Paper.Tone:
		var v := clampf((at.y - 260.) / 480., 0., 1.)
		var u := smoothstep(-40., 110., at.x) * smoothstep(300., 520., at.y)
		var c := Color("#626ed4").lerp(Color("#5766cb"), v).lerp(Color("#7a72cc"), u * .5)
		return Paper.tone(c, "#fb9164", Vector4(.10 * u, 1., 0., 0.), 1.)
	p.field(Rect2(-400., 262., 520., 498.), 13, 10, left)
	p.field(Rect2(120., 262., 298., 68.), 4, 2, left)
	# The next length of wall stands back, so the block's corner shades it.
	p.shape([418, 247, 420, 246, 556, 326, 418, 326], Paper.tone("#3b4cb7"))
	# Raking light over the bay and down past the awning's end.
	p.shape([418, 247, 555, 240, 555, 216, 868, 193, 868, 300, 838, 262, 790, 330, 676, 386, 586, 262, 456, 262], Paper.ramp(Paper.tone("#6873d9"), Paper.tone("#5663cc"), 860., 200., 620., 380.))
	# The balcony lets one band of moonlight through beneath it.
	p.shape([822, 372, 905, 372, 905, 402, 1048, 527, 1012, 600, 994, 585, 806, 424, 822, 414], Paper.ramp(Paper.tone("#4c5cc6", null, Paper.DARK, 1.), Paper.tone("#5a6ad2", null, Paper.DARK, 1.), 820., 400., 1030., 580.))
	# A cold corner at the foot of the wall, left of the pots.
	p.shape([-400, 660, -60, 588, 34, 520, 34, 760, -400, 760], Paper.tone("#4c5fcb", "#ee8a70", Vector4(.04, .8, 0., 0.), 1.))
	# Pale capping along the parapet.
	var cap := Paper.tone("#b9bdf4")
	p.shape([-400, 230, 80, 238, 190, 242, 310, 244.5, 420, 247, 420, 249.4, 310, 247.2, 190, 245, 80, 241, -400, 233], cap)
	p.shape([420, 247, 555, 240, 555, 242.6, 420, 249.4], cap)
	p.shape([555, 216, 868, 193, 868, 196.2, 558, 218.6, 558, 240, 555, 240], cap)
	# Merlons, nearer than the walkway: people pass behind them.
	_merlon(p, 78., 104., 132., 189., 240.)
	_merlon(p, 143., 171., 205., 201., 244.)
	_merlon(p, 358., 385., 418., 208., 249.)
	_merlon(p, -92., -62., -28., 184., 236.)
	_merlon(p, -262., -232., -198., 180., 234.)


static func _merlon(p: Paper, x: float, mid: float, end: float, top: float, foot: float) -> void:
	var lit := Paper.ramp(Paper.tone("#9ba3ea"), Paper.tone("#7d88dd"), 0., top, 0., foot)
	p.shape([x, top + 7, mid, top, mid, foot, x, foot - 2], lit)
	p.shape([mid, top, end, top + 9, end, foot - 2, mid, foot], Paper.ramp(Paper.tone("#3d4eb8"), Paper.tone("#5160c6"), 0., top, 0., foot))
	p.shape([x, top + 7, mid, top, mid, top + 2, x, top + 9], Paper.tone("#c6cbf6"))


static func _bay(p: Paper) -> void:
	p.shift(-50.)
	var front := Paper.ramp(Paper.tone("#3a2258"), Paper.tone("#2e1c4c"), 0., 240., 0., 400.)
	var side := Paper.tone("#17123a")
	# The shade it throws down the wall.
	p.shape([726, 392, 880, 396, 902, 420, 760, 420], Paper.tone("#2a3a9b"))
	# Body.
	p.shape([724, 258, 855, 250, 855, 392, 726, 396], front)
	p.shape([855, 250, 881, 264, 880, 397, 855, 394], side)
	# Sill and feet.
	p.shape([726, 384, 855, 379, 855, 398, 757, 402, 736, 400, 725, 395], Paper.tone("#3b2150"))
	p.shape([855, 379, 880, 388, 880, 396, 867, 398, 855, 398], Paper.tone("#1b1440"))
	p.shape([736, 398, 757, 401, 757, 425, 741, 426], Paper.tone("#241640"))
	p.shape([836, 398, 868, 396, 866, 424, 848, 424, 846, 410], Paper.tone("#1a1338"))
	# Cornice.
	p.shape([711, 243, 855, 234, 855, 252, 725, 262, 711, 262], Paper.ramp(Paper.tone("#4a2a68"), Paper.tone("#3a2159"), 711., 240., 860., 250.))
	p.shape([855, 234, 889, 250, 889, 267, 881, 267, 855, 252], Paper.tone("#1d1645"))
	p.shape([711, 243, 855, 234, 855, 236, 711, 245], Paper.tone("#7253a0"))
	p.shape([740, 268, 850, 261, 850, 266, 740, 273], Paper.tone("#2a1746"))


## The bay's openings: its three panes, lit or dark.
static func panes(lit := true) -> Paper:
	var p := Paper.new()
	var hot := Paper.ramp(
		Paper.tone("#33224f", "#f47b3f", Paper.CAFE), Paper.tone("#2b1c47", "#fb9d4d", Paper.CAFE), 0., 275., 0., 345.
	)
	var cold := Paper.ramp(Paper.tone("#1b1546"), Paper.tone("#221a50"), 0., 275., 0., 345.)
	for pane in openings():
		p.shape(pane, hot if lit else cold)
	return p


## Their outlines on the stage, clockwise from the point at the top.
static func openings() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for w: Vector3 in PANES:
		var c := w.x
		var t := w.y
		var half := PackedVector2Array([Vector2(c, t)])
		half.append_array(Paper.curve([c + 1.5, t + 4, c + 6, t + 10, c + 13.5, t + 17], 4))
		half.append_array(Paper.curve([c + 13.5, t + 17, c + 10, t + 20, c + 8, t + 24.5], 3))
		half.append(Vector2(c + 14.5, t + 28.))
		half.append(Vector2(c + 14.5, w.z))
		var other := PackedVector2Array()
		for i in range(half.size() - 1, 0, -1):
			other.append(Vector2(2. * c - half[i].x, half[i].y + (.6 if half[i].y > t + 26. else 0.)))
		out.append(Paper.join([half, other]))
	return out


## The front of the bay round those openings. Somebody can pass behind it.
static func screen() -> Paper:
	var p := Paper.new()
	var front := Paper.ramp(Paper.tone("#3a2258"), Paper.tone("#2e1c4c"), 0., 240., 0., 400.)
	var cuts := openings()
	var edges := [688., 722.7, 761., 797.]
	for i in 3:
		var w: Vector3 = PANES[i]
		var run := cuts[i]
		# Over the top of an opening and down both its sides.
		var half := run.size() / 2
		var ring := PackedVector2Array([Vector2(edges[i], 262.), Vector2(edges[i + 1], 262.), Vector2(edges[i + 1], w.z)])
		for k in range(half, -1, -1):
			ring.append(run[k])
		for k in range(run.size() - 1, half, -1):
			ring.append(run[k])
		ring.append(Vector2(edges[i], w.z + .6))
		p.shape(ring, front)
		p.shape([edges[i], w.z, edges[i + 1], w.z, edges[i + 1], 381., edges[i], 383.], front)
	p.shape([690, 268, 800, 261, 800, 266, 690, 273], Paper.tone("#2a1746"))
	return p


## The pierced panel under them.
static func lattice(lit := true) -> Paper:
	var p := Paper.new()
	for w: Vector3 in PANES:
		for j in 3:
			for i in 3:
				p.diamond(Vector2(w.x - 10.6 + i * 10.6, w.z + 10.4 + j * 10.8), 4.1, 4.4, Paper.tone("#2b1c47", "#f59148", Paper.CAFE) if lit else Paper.tone("#1d1749"))
	return p
