extends RefCounted
## The sky and the far town, behind everyone.
const Paper := preload("res://src/paint/paper.gd")


static func paint() -> Paper:
	var p := Paper.new()
	_sky(p)
	_moon(p)
	_streaks(p)
	_town(p)
	return p


static func _sky(p: Paper) -> void:
	# Deep at the top right, brightest low on the left where the moon is.
	var tone := func(at: Vector2) -> Paper.Tone:
		var u := clampf((at.x + 100.) / 1700., 0., 1.)
		var v := clampf(at.y / 260., 0., 1.)
		var top := Color("#2d3fa6").lerp(Color("#172a92"), smoothstep(.05, .5, u))
		top = top.lerp(Color("#2438a2"), smoothstep(.65, 1., u))
		var low := Color("#3f59d2").lerp(Color("#2642b8"), smoothstep(.2, .6, u))
		low = low.lerp(Color("#2d40ae"), smoothstep(.7, 1., u))
		return Paper.tone(top.lerp(low, smoothstep(0., 1., v)))
	p.field(Rect2(-400., -260., 2400., 860.), 24, 16, tone)


static func _moon(p: Paper) -> void:
	var at := Vector2(548., 57.)
	p.glow(at, 150., Paper.tone("#4b63dc"), 1., .34)
	# A crescent: one long arc and a tighter one that cuts it.
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var tip_a := Vector2(543.5, 30.)
	var tip_b := Vector2(572.5, 74.)
	var a0 := (tip_a - at).angle()
	var a1 := (tip_b - at).angle() - TAU
	for i in 25:
		var t := i / 24.
		var r := lerpf((tip_a - at).length(), (tip_b - at).length(), t)
		outer.append(at + Vector2(lerpf(r, 28.6, smoothstep(0., .12, minf(t, 1. - t))), 0.).rotated(lerpf(a0, a1, t)))
	var cut := Vector2(560.2, 47.6)
	var b0 := (tip_a - cut).angle()
	var b1 := (tip_b - cut).angle() - TAU
	if b0 - b1 > TAU:
		b1 += TAU
	for i in 25:
		var t := i / 24.
		var r := lerpf((tip_a - cut).length(), (tip_b - cut).length(), t)
		inner.append(cut + Vector2(r, 0.).rotated(lerpf(b0, b1, t)))
	p.shape(
		Paper.join([outer, Paper.flip(inner)]),
		Paper.ramp(Paper.tone("#f6e4d2"), Paper.tone("#e6c6c4"), 520., 34., 566., 84.)
	)


static func _streaks(p: Paper) -> void:
	var pale := Paper.tone("#5a72de")
	var faint := Paper.tone("#3b52c6")
	for s in [
		[[350, 146], [430, 135], [500, 116], [656, 94], [500, 123], [425, 142], pale, faint],
		[[762, 50], [845, 24], [930, -4], [985, -16], [945, 14], [850, 31], faint, pale],
		[[1385, 214], [1480, 190], [1600, 168], [1760, 150], [1610, 180], [1480, 202], faint, pale],
		[[-260, 60], [-160, 38], [-40, 24], [70, 22], [-40, 36], [-160, 54], faint, pale],
		[[1520, -70], [1640, -96], [1800, -110], [1650, -84], faint, faint],
	]:
		var out := PackedVector2Array()
		for q in s:
			if q is Array:
				out.append(Vector2(q[0], q[1]))
		p.shape(out, Paper.ramp(s[-2], s[-1], out[0].x, 0., out[0].x + 300., 0.))


## A flat-topped block seen on its corner: a moonlit face and a dark one.
static func _block(p: Paper, x: float, mid: float, end: float, top: float, foot: float, lit := "#6a75d8", dark := "#22318f", rise := .24) -> void:
	var left := (mid - x) * rise
	var right := (end - mid) * rise * 1.1
	p.shape([x, top + left, mid, top, mid, foot, x, foot], Paper.ramp(Paper.tone(lit), Paper.tone(lit).dim(.86), 0., top, 0., foot))
	p.shape([mid, top, end, top + right, end, foot, mid, foot], Paper.tone(dark))
	p.shape([x, top + left, mid, top, mid, top + 1.6, x, top + left + 1.6], Paper.tone("#a9b2ef"))


static func _town(p: Paper) -> void:
	var dark := Paper.tone("#1e2c86")
	var deep := Paper.tone("#1a2679")
	# Low roofs in the moon's shade.
	p.shape([-400, 196, -210, 190, -210, 212, -60, 206, -60, 260, -400, 260], dark)
	p.shape([250, 236, 330, 226, 330, 214, 452, 206, 520, 226, 600, 206, 600, 190, 700, 168, 760, 162, 905, 158, 905, 260, 250, 260], dark)
	p.shape([1330, 268, 1400, 262, 1400, 240, 1470, 236, 1470, 252, 1530, 250, 1530, 330, 1330, 330], deep)
	_block(p, 1392., 1424., 1462., 214., 330., "#4456bd", "#1f2d86")
	_block(p, -176., -132., -84., 150., 260.)
	_block(p, 378., 419., 443., 177., 250.)
	_block(p, 464., 490., 516., 197., 250., "#5f6bd0")
	_tower(p, Vector2(537., 0.), 115., 232., .62, [0., .75, .9, .86, .0])
	_tower(p, Vector2(657., 0.), 28., 208., 1., [.0, .95, .55, .0, .9])
	_block(p, 684., 713., 727., 174., 200.)
	_block(p, 804., 819., 830., 147., 170., "#5260c6")
	# A last small tower a long way off.
	p.shape([745, 134, 768, 116, 790, 126, 790, 164, 745, 168], Paper.tone("#3b4bb6"))
	p.shape([768, 116, 790, 126, 789, 164, 768, 166], dark)
	for x in [751., 758.5, 766.]:
		p.shape([x, 141, x + 2.4, 136, x + 4.6, 140, x + 4.6, 164, x, 165], deep)


## A wind tower on its corner, crenellated, with tall slots in both faces. The
## town's lamps show warm through some of them.
static func _tower(p: Paper, at: Vector2, top: float, foot: float, k: float, glow: Array) -> void:
	var x := at.x
	var lit := Paper.ramp(Paper.tone("#7681dd"), Paper.tone("#6571d3"), 0., top, 0., foot)
	var dark := Paper.ramp(Paper.tone("#23328f"), Paper.tone("#1d2b83"), 0., top, 0., foot)
	var edge := Paper.tone("#aab3f0")
	# Shaft.
	p.shape([x - 38 * k, top + 48 * k, x, top + 36 * k, x, foot, x - 50 * k, foot, x - 44 * k, top + 120 * k], lit)
	p.shape([x, top + 36 * k, x + 42 * k, top + 50 * k, x + 41 * k, foot, x, foot], dark)
	# Head: a shallow band that oversails the shaft, with merlons.
	p.shape(
		[x - 55 * k, top + 46 * k, x, top + 30 * k, x, top + 26 * k + 24 * k, x - 48 * k, top + 48 * k + 16 * k, x - 55 * k, top + 46 * k + 18 * k], lit
	)
	p.shape(
		[x, top + 30 * k, x + 52 * k, top + 44 * k, x + 52 * k, top + 62 * k, x + 44 * k, top + 62 * k, x, top + 50 * k], dark
	)
	for m in [[-55., -45., 27.], [-35., -25., 18.], [-13., 0., 4.]]:
		var a: float = m[0] * k
		var b: float = m[1] * k
		var y: float = top + m[2] * k
		p.shape([x + a, y + 3 * k, x + b, y, x + b, top + (30. - m[1] * .29) * k + 2., x + a, top + (30. - m[0] * .29) * k + 2.], lit)
		p.shape([x + a, y + 3 * k, x + b, y, x + b, y + 1.3, x + a, y + 3 * k + 1.3], edge)
	for m in [[0., 12., 4.], [21., 31., 14.], [42., 52., 23.]]:
		var a: float = m[0] * k
		var b: float = m[1] * k
		var y: float = top + m[2] * k
		p.shape([x + a, y, x + b, y + 3 * k, x + b, top + (30. + m[1] * .27) * k + 2., x + a, top + (30. + m[0] * .27) * k + 2.], dark)
	# Slots. The light stands low in them.
	var n := 0
	for s in [[-34., -25., 74., 160.], [-18., -8., 66., 156.], [8., 17., 66., 156.], [25., 34., 74., 158.]]:
		var a: float = x + s[0] * k
		var b: float = x + s[1] * k
		var y: float = top + (s[2] - 14.) * k
		var z: float = top + (s[3] - 32.) * k
		var c := (a + b) * .5
		var night := Paper.tone("#141d5c")
		p.shape([a, y + 7 * k, c, y - 3 * k, b, y + 7 * k, b, z, a, z + 2 * k], night)
		var w: float = glow[n]
		if w > 0.:
			var hot := Paper.tone(Color("#141d5c").lerp(Color("#f79a5e"), w))
			p.shape(
				[a, y + 36 * k, b, y + 36 * k, b, z, a, z + 2 * k], Paper.ramp(night, hot, 0., y + 32 * k, 0., z - 18 * k)
			)
		n += 1
	# Perch poles.
	for q in [[-62., -28., 86.], [-62., -28., 116.]]:
		p.shape([x + q[0] * k, top + (q[2] + 1.) * k, x + q[1] * k, top + (q[2] - 7.) * k, x + q[1] * k, top + (q[2] - 1.) * k, x + q[0] * k, top + (q[2] + 6.) * k], Paper.tone("#8f86cf"))
	for q in [[24., 60., 74.], [24., 60., 102.]]:
		p.shape([x + q[0] * k, top + q[2] * k, x + q[1] * k, top + (q[2] + 9.) * k, x + q[1] * k, top + (q[2] + 14.) * k, x + q[0] * k, top + (q[2] + 6.) * k], Paper.tone("#4c4796"))
