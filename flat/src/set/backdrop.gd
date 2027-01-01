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
	# Two washes laid side by side: a clear blue on the left, and from the moon
	# on a deep one. Both pale towards the roofs.
	var tone := func(at: Vector2) -> Paper.Tone:
		var y := at.y
		var near := Color("#2434a0").lerp(Color("#2b3dad"), smoothstep(-160., 0., y)).lerp(Color("#3149c1"), smoothstep(0., 100., y)).lerp(Color("#3a55cf"), smoothstep(100., 210., y))
		var deep := Color("#101f78").lerp(Color("#16298f"), smoothstep(-160., 0., y)).lerp(Color("#1c35a7"), smoothstep(0., 100., y)).lerp(Color("#2845bb"), smoothstep(100., 165., y)).lerp(Color("#3250ca"), smoothstep(165., 220., y))
		return Paper.tone(near.lerp(deep, smoothstep(425., 585., at.x)))
	p.field(Rect2(-400., -260., 2400., 260.), 60, 5, tone)
	p.field(Rect2(-400., 0., 2400., 240.), 60, 12, tone)
	p.field(Rect2(-400., 240., 2400., 360.), 12, 3, tone)


static func _moon(p: Paper) -> void:
	var at := Vector2(548., 57.)
	p.glow(at, 110., Paper.tone("#4b63dc"), 1., .12)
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
	var pale := Paper.tone("#5068dc")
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
static func _block(p: Paper, x: float, mid: float, end: float, top: float, foot: float, lit := "#6e79d8", dark := "#1f2f88", rise := .24) -> void:
	var left := (mid - x) * rise
	var right := (end - mid) * rise * 1.1
	p.shape([x, top + left, mid, top, mid, foot, x, foot], Paper.ramp(Paper.tone(lit), Paper.tone(lit).dim(.88), x, top, mid, foot))
	p.shape([mid, top, end, top + right, end, foot, mid, foot], Paper.ramp(Paper.tone(dark), Paper.tone(dark).dim(1.16), mid, top, end, foot))
	p.shape([x, top + left, mid, top, mid, top + 1.4, x, top + left + 1.4], Paper.tone("#98a2ec"))
	p.shape([mid, top, end, top + right, end, top + right + 1., mid, top + 1.2], Paper.tone(dark).dim(1.5))


static func _town(p: Paper) -> void:
	var dark := Paper.ramp(Paper.tone("#1b2984"), Paper.tone("#21328f"), 0., 160., 0., 260.)
	var deep := Paper.tone("#1a2a84")
	# Low roofs in the moon's shade.
	p.shape([-400, 196, -210, 190, -210, 212, -60, 206, -60, 260, -400, 260], dark)
	p.shape([250, 236, 330, 226, 330, 214, 452, 206, 520, 226, 600, 206, 600, 190, 698, 166, 731, 162, 752, 164, 815, 159, 905, 160, 905, 260, 250, 260], dark)
	p.shape([1330, 268, 1400, 262, 1400, 240, 1470, 236, 1470, 252, 1530, 250, 1530, 330, 1330, 330], deep)
	_block(p, 1392., 1424., 1462., 214., 330., "#4456bd", "#1f2d86")
	# Beyond the gate tower, for screens that reach so far.
	_tower(p, Vector2(1872., 96.), 300., .70, true)
	p.shape([1760, 262, 1834, 256, 1834, 246, 1900, 242, 1900, 254, 2000, 250, 2000, 360, 1760, 360], dark)
	_block(p, 1800., 1826., 1858., 232., 360., "#4f5fc6", "#1f2d86")
	_block(p, 1906., 1940., 1990., 218., 360., "#5a68cf", "#21308a")
	_block(p, -176., -132., -84., 150., 260.)
	# Two blocks set corner to corner, the nearer one lower.
	_block(p, 378.5, 419., 443., 177., 250., "#717cd9", "#1f2f86", .14)
	_block(p, 464., 490., 516., 196., 250., "#5d69cf", "#22338f")
	_last_tower(p)
	p.shape([804, 147, 819.5, 147, 820, 159, 803.5, 159], Paper.tone("#5c69cf"))
	_block(p, 565., 571., 581., 185., 232., "#4c5ac0", "#1f2f8a")
	_tower(p, Vector2(538.8, 115.5), 234., .605, true)
	_tower(p, Vector2(656.3, 28.), 210., 1., false)


## A small one, a long way off. The moon finds only its near face.
static func _last_tower(p: Paper) -> void:
	var lit := Paper.tone("#4353be")
	var dark := Paper.tone("#1e3094")
	p.shape([745, 126, 750, 124.5, 750, 126.5, 755, 125, 755, 121.5, 760, 120, 760, 122, 763, 121, 763, 117, 768, 115.6, 768, 131, 750, 136.5, 745, 136.5], lit)
	p.shape([768, 115.6, 773, 117.5, 773, 120.5, 778, 122, 778, 119.5, 783, 121.5, 783, 124, 789, 122, 789, 134, 782, 136, 768, 131], dark)
	p.shape([750, 136.5, 768, 131, 768, 163, 750, 164.5, 751, 142], lit)
	p.shape([768, 131, 785, 136, 783, 142, 783, 162, 768, 163], dark)
	for c in [757., 765.]:
		p.shape([c - 2.4, 164, c - 2.4, 142.4, c, 138.4, c + 2.4, 141.6, c + 2.2, 163.6], Paper.ramp(Paper.tone("#1c2b8a"), Paper.tone("#2c3da8"), 0., 138., 0., 164.))


## A wind tower seen on its corner. A heavy crenellated head oversails a shaft
## that flares to meet it, and four tall slots are cut in the shaft. There's a
## lamp somewhere down inside: it lights the vanes between the slots, and dies
## away up them. Measured from the top of the near corner.
static func _tower(p: Paper, at: Vector2, foot: float, k: float, lean: bool) -> void:
	var put := func(list: Array) -> PackedVector2Array:
		var out := Paper.pts(list)
		for i in out.size():
			out[i] = at + out[i] * k
		return out
	var low := (foot - at.y) / k
	var fade := .84 if lean else 1.       # the smaller one stands further off
	var lit := Paper.ramp(Paper.tone("#5a69d0").dim(fade), Paper.tone("#6772d6").dim(fade), 0., at.y + 30. * k, 0., foot)
	var dark := Paper.ramp(Paper.tone("#21349c"), Paper.tone("#1c2b7e"), 0., at.y + 30. * k, 0., foot)
	# Shaft.
	p.shape(put.call([-49.3, 46, 0, 27, 0, low, -51.5, low, -45.7, 144, -43.7, 127, -43.2, 66, -45, 57]), lit)
	p.shape(put.call([0, 27, 47, 42, 42.8, 52, 40.4, 62, 41.7, 130, 43, low, 0, low]), dark)
	# What the head throws on it.
	p.shape(put.call([-49.3, 46, 0, 27, 0, 33.5, -46.4, 52]), Paper.ramp(Paper.tone("#3a48b0"), Paper.tone("#5160c6"), at.x - 30. * k, at.y + 36. * k, at.x - 26. * k, at.y + 47. * k))
	p.shape(put.call([0, 27, 47, 42, 44, 49, 0, 34]), Paper.tone("#182674"))
	# Head, left and right of the corner.
	var head := Paper.ramp(Paper.tone("#717dda").dim(fade), Paper.tone("#5e6bd0").dim(fade), at.x - 20. * k, at.y, at.x - 30. * k, at.y + 46. * k)
	p.shape(put.call([-55.5, 23.2, -45.8, 20.6, -45.8, 28.2, -35.8, 25.2, -35.8, 14, -25.8, 11.2, -25.8, 20.7, -13.8, 16, -13.8, 3.5, 0, 0, 0, 27.5, -49.3, 46.2, -55.5, 46.2]), head)
	p.shape(put.call([0, 0, 11.2, 3.3, 11.2, 14, 21.2, 17, 21.2, 7.8, 32.5, 12, 32.5, 23, 41.2, 25.4, 41.2, 15.8, 51.3, 19, 51.3, 41, 47, 42.6, 0, 27.5]), Paper.ramp(Paper.tone("#1b2876"), Paper.tone("#152063"), 0., at.y, 0., at.y + 42. * k))
	# Through the gaps on the dark side the next merlon shows its lit cheek.
	p.shape(put.call([11.8, 14.2, 21.2, 7.8, 21.2, 17]), Paper.tone("#4f5ecb"))
	p.shape(put.call([32.8, 23.1, 41.2, 15.8, 41.2, 25.4]), Paper.tone("#4f5ecb"))
	var rim := Paper.tone("#8f9ae8")
	for e in [[-55.5, 23.2, -45.8, 20.6], [-35.8, 14, -25.8, 11.2], [-13.8, 3.5, 0, 0]]:
		p.shape(put.call([e[0], e[1], e[2], e[3], e[2], e[3] + 1.1 / k, e[0], e[1] + 1.1 / k]), rim)
	# Slots, with a little of the lamp's red in their feet.
	var night := Paper.tone("#0f1550")
	for s in [[-34.6, -25., -29.8, 47.8, 129.6, 127.6, .2], [-18.4, -8.8, -13.8, 41.5, 125.2, 123.2, .75], [7.5, 15.8, 11.9, 41.5, 123.2, 125.2, .75], [23.8, 32.5, 28., 46.5, 127.4, 129.6, .3]]:
		var base := maxf(s[4], s[5])
		p.shape(put.call([s[0], s[4], s[0], s[3] + 8.3, s[2], s[3], s[1], s[3] + 8.3, s[1], s[5]]), night)
		var ember := Paper.tone(Color("#0f1550").lerp(Color("#8a4052"), s[6]))
		p.shape(put.call([s[0], s[4], s[0], base - 46., s[1], base - 46., s[1], s[5]]), Paper.ramp(night, ember, 0., at.y + (base - 44.) * k, 0., at.y + base * k))
	# The lit vanes.
	var vane := func(x0: float, x1: float, top: float, mid: float, base0: float, base1: float, off: Paper.Tone) -> void:
		var warm := Paper.tone("#d9735a")
		p.shape(put.call([x0, top, x1, top, x1, mid + 1.5, x0, mid + 1.5]), Paper.ramp(off, warm, 0., at.y + top * k, 0., at.y + mid * k))
		p.shape(put.call([x0, mid, x1, mid, x1, base1, x0, base0]), Paper.ramp(warm, Paper.tone("#ffa04c"), 0., at.y + mid * k, 0., at.y + (mid + 30.) * k))
	vane.call(-25., -18.4, 62., 84., 127.6, 125.2, Paper.tone("#5d6bd1").dim(fade))
	vane.call(15.8, 23.8, 56., 78., 125.2, 127.4, Paper.tone("#203298"))
	if lean:
		vane.call(-8.8, -1.6, 74., 96., 123.2, 121.6, Paper.tone("#5d6bd1").dim(fade))
	else:
		# The near corner only blushes.
		var calm := Paper.tone("#636fd4")
		var blush := Paper.tone("#c98699")
		p.shape(put.call([-8.8, 68, 0, 70, 0, 90, -8.8, 88]), [calm, calm, Paper.tone("#8277c0"), blush])
		p.shape(put.call([-8.8, 88, 0, 90, 0, 108, -8.8, 104]), [blush, Paper.tone("#8277c0"), calm, Paper.tone("#b57fa6")])
		p.shape(put.call([-8.8, 104, 0, 108, 0, 119, -8.8, 121]), [Paper.tone("#b57fa6"), calm, calm, calm])
	# Perch poles, each with a face that looks up and one that looks down.
	var poles := [[-61.8, 86.8, -27.4, 79.4, 5.4], [25.6, 76.2, 60., 83.4, 5.]]
	if not lean:
		poles.append_array([[-61.8, 116., -27.4, 107.8, 5.6], [25.6, 103.6, 59., 112., 5.]])
	for q in poles:
		var left: bool = q[0] < 0.
		var half: float = q[4] * .5
		p.shape(put.call([q[0], q[1], q[2], q[3], q[2], q[3] + half, q[0], q[1] + half]), Paper.tone("#9a8fdc" if left else "#6e66bd"))
		p.shape(put.call([q[0], q[1] + half, q[2], q[3] + half, q[2], q[3] + half * 1.8, q[0], q[1] + half * 2.1]), Paper.tone("#7a5c9e" if left else "#3a2f7c"))
