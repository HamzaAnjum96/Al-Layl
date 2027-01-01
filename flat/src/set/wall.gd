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
		return Paper.tone(Color("#3446b4").lerp(Color("#2c3da2"), u).lerp(Color("#2e40ab"), v * .6), null, Paper.DARK, 1.)
	p.field(Rect2(-400., 262., 1284., 498.), 48, 12, shade)
	p.field(Rect2(868., 364., 1132., 396.), 12, 6, shade)
	# The brush went over it once more, along the way the shadows fall.
	p.brush([500, 430, 800, 430, 1100, 668, 1040, 750, 590, 750, 560, 480], shade, 34, 40, .72, 42., .55, .07)
	p.brush([900, 388, 1420, 388, 1130, 575], shade, 20, 44, .72, 34., .55, .07)
	# The coffee house stands forward of it, up to a corner past the awning. Its
	# lamp warms the air along that side as far as the corner.
	p.field(Rect2(380., 326., 200., 434.), 14, 20, func(at: Vector2) -> Paper.Tone:
		var near := Color("#8f5394").lerp(Color("#7d66bc"), smoothstep(440., 505., at.y))
		var hot := near.lerp(Color("#5e51b2"), smoothstep(462., 512., at.x)).lerp(Color("#464db4"), smoothstep(512., 568., at.x))
		return Paper.tone("#3343a6", hot.darkened(.20 * smoothstep(444., 408., at.y)), Paper.CAFE, 1.))
	var lit := Paper.ramp(Paper.tone("#626dd4"), Paper.tone("#5a66ce"), 0., 225., 0., 300.)
	p.shape(Paper.join([PARAPET, [884, 191.8, 884, 268, -400, 268]]), lit)


static func _moonlight(p: Paper) -> void:
	# The left block, from the parapet down past the lamp. The lantern's pool
	# on it ends wherever the shader says it does.
	var left := func(at: Vector2) -> Paper.Tone:
		var v := clampf((at.y - 260.) / 480., 0., 1.)
		var u := smoothstep(-60., 90., at.x) * smoothstep(290., 440., at.y)
		var c := Color("#616dd2").lerp(Color("#5766cb"), v).lerp(Color("#7f76cb"), u * .55)
		# Between the posts the coffee house helps.
		var door := .85 * smoothstep(92., 132., at.x) * smoothstep(345., 425., at.y)
		return Paper.tone(c, "#fb9164", Vector4(.10 * u + door, 1., 0., 0.), 1.)
	p.field(Rect2(-400., 262., 660., 498.), 22, 14, left)
	p.brush([-396, 262, 92, 262, 92, 640, -396, 752], left, 34, 41, 1.05, 34., .5, .06)
	# Further along it falls slowly out of the moon's light.
	p.field(Rect2(-400., 236., 940., 96.), 36, 2, func(at: Vector2) -> Paper.Tone:
		return Paper.tone(Color("#616dd2").lerp(Color("#3c4db8"), smoothstep(270., 440., at.x)), "#fb9164", Paper.LANTERN if at.x < 260. else Paper.DARK, 1.),
		func(x: float) -> float: return lerpf(228., 240., clampf((x + 400.) / 540., 0., 1.)) if x < 140. else lerpf(240., 248., clampf((x - 140.) / 280., 0., 1.)))
	# Raking light over the bay. The bay's own corner ends it, and so does
	# whatever stands on the parapet behind.
	var rake := [436, 246.4, 555, 240, 555, 216, 884, 191.8, 884, 298, 838, 249, 790, 330, 676, 386, 646, 351, 601, 293, 601, 302, 530, 302]
	var high := Paper.ramp(Paper.tone("#6873d9"), Paper.tone("#5663cc"), 860., 200., 620., 380.)
	p.shape(rake, high)
	p.brush(rake, high.at, 46, 42, -.72, 26., .55, .065)
	# Past that corner it's half shade, and a long band of light comes out from
	# under the balcony and runs down to the stairs.
	var half := Paper.tone("#4455bf", null, Paper.DARK, 1.)
	p.shape([822, 262, 838, 249, 884, 298, 884, 380, 818, 425, 818, 300], Paper.ramp(Paper.tone("#394ab6", null, Paper.DARK, 1.), half, 850., 290., 850., 410.))
	var band := [818, 425, 884, 380, 1126, 580, 1126, 660, 1092, 660]
	var fall := Paper.ramp(half, Paper.tone("#5868d2", null, Paper.DARK, 1.), 840., 410., 960., 520.)
	p.shape(band, fall)
	p.brush(band, fall.at, 16, 43, .71, 20., .5, .06)
	# A cold corner at the foot of the wall, left of the pots.
	p.shape([-400, 660, -60, 588, 34, 520, 34, 760, -400, 760], Paper.tone("#4c5fcb", "#ee8a70", Vector4(.04, .8, 0., 0.), 1.))
	# Pale capping along the parapet.
	var cap := Paper.tone("#b9bdf4")
	p.shape([-400, 230, 80, 238, 190, 242, 310, 244.5, 420, 247, 420, 249.4, 310, 247.2, 190, 245, 80, 241, -400, 233], cap)
	p.shape([420, 247, 555, 240, 555, 242.6, 420, 249.4], cap)
	p.shape([555, 216, 884, 191.8, 884, 195., 558, 218.6, 558, 240, 555, 240], cap)
	# Merlons, nearer than the walkway: people pass behind them.
	_merlon(p, 78., 104., 132., 189., 240.)
	_merlon(p, 143., 171., 205., 201., 244., "#5562ca")
	_merlon(p, 358., 385., 418., 208., 249.)
	_merlon(p, -92., -62., -28., 184., 236.)
	_merlon(p, -262., -232., -198., 180., 234.)


static func _merlon(p: Paper, x: float, mid: float, end: float, top: float, foot: float, dark := "#21327f") -> void:
	p.shape([x, top + 6, mid, top, mid, foot, x, foot - 2], Paper.ramp(Paper.tone("#8a8fdc"), Paper.tone("#7079d4"), x, top, mid, foot))
	p.shape([mid, top, end, top + 8, end, foot - 2, mid, foot], Paper.ramp(Paper.tone(dark), Paper.tone(dark).dim(1.14), mid, top, end, foot))
	p.shape([x, top + 6, mid, top, mid, top + 1.6, x, top + 7.6], Paper.tone("#b3b9f3"))
	p.shape([mid, top, end, top + 8, end, top + 9.2, mid, top + 1.4], Paper.tone(dark).dim(1.5))


## The front's paint. It runs straight down, so the pierced part can match it.
static func _timber() -> Paper.Ramp:
	return Paper.ramp(Paper.tone("#341f5a"), Paper.tone("#2c1a4e"), 0., 250., 0., 385.)


static func _bay(p: Paper) -> void:
	p.shift(-50.)
	var front := _timber()
	var side := Paper.ramp(Paper.tone("#1a1644"), Paper.tone("#141036"), 0., 255., 0., 395.)
	# Body, with a stile down its near edge and the panel set back from that.
	p.shape([724, 258, 855, 250, 855, 392, 726, 396], front)
	p.shape([855, 250, 881, 264, 880, 397, 855, 394], side)
	p.shape([724, 262, 738, 261, 738.6, 384, 725.6, 385], Paper.ramp(Paper.tone("#3b2361"), Paper.tone("#321d55"), 0., 262., 0., 385.))
	p.shape([738, 262, 740, 262, 740.4, 383, 738.6, 384], Paper.tone("#1f133d"))
	# Sill and feet.
	p.shape([725.4, 383, 855, 378, 855, 393, 757, 397, 736, 397, 725.6, 394], Paper.ramp(Paper.tone("#3a2258"), Paper.tone("#2b194c"), 725., 380., 855., 390.))
	p.shape([725.4, 383, 855, 378, 855, 379.6, 725.4, 384.6], Paper.tone("#5a3a80"))
	p.shape([725.6, 393, 757, 396.4, 855, 392, 855, 396.6, 757, 401, 736, 400], Paper.tone("#18113a"))
	p.shape([855, 378, 880, 387, 880, 396, 867, 398, 855, 397], Paper.tone("#1b1543"))
	p.shape([738, 399, 757, 401, 757, 425, 743, 426], Paper.ramp(Paper.tone("#1d1540"), Paper.tone("#281a4e"), 0., 400., 0., 424.))
	p.shape([836, 398, 868, 396, 866, 424, 848, 424, 846, 410], Paper.tone("#18123b"))
	# Cornice, and the shade it lays under itself.
	p.shape([724, 261, 855, 252, 855, 262, 800, 262, 738, 268, 724, 271], Paper.ramp(Paper.tone("#170f36"), Paper.tone("#2c1a4c"), 790., 257., 791., 269.))
	var cap := Paper.ramp(Paper.tone("#3a2468"), Paper.tone("#2f1c58"), 711., 240., 860., 250.)
	p.shape([711, 243, 855, 234, 855, 252.6, 725, 262, 711, 262], cap)
	p.grain([712, 245, 854, 236, 854, 251, 712, 260], cap, 6, 4)
	p.shape([855, 234, 889, 250, 889, 267, 881, 267, 855, 253], Paper.tone("#1e184a"))
	p.shape([711, 243, 855, 234, 855, 235.6, 711, 244.6], Paper.tone("#6a4f9c"))
	p.shape([855, 234, 889, 250, 889, 251.4, 855, 235.6], Paper.tone("#3a3280"))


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
	var front := _timber()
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
		p.shape([edges[i], w.z, edges[i + 1], w.z, edges[i + 1], 378.6, edges[i], 380.4], front)
		# The thickness of the board, seen down the left of each opening.
		p.line(run.slice(half, run.size()) + PackedVector2Array([run[0]]), 1.5, Paper.tone("#1a1138"))
	return p


## The pierced panel under them.
static func lattice(lit := true) -> Paper:
	var p := Paper.new()
	for w: Vector3 in PANES:
		for j in 3:
			for i in 3:
				p.diamond(Vector2(w.x - 10.6 + i * 10.6, w.z + 10.4 + j * 10.8), 4.1, 4.4, Paper.tone("#2b1c47", "#f59148", Paper.CAFE) if lit else Paper.tone("#1d1749"))
	return p
