extends "res://src/ink.gd"
## Two searchlights on the cinema's roof, right of its sign, sweep slow
## crossing arcs up to the cloud base, as for a premiere. Each beam is
## brightest at its lamp and fades as it climbs, lights a soft patch on the
## cloud base where it ends and catches the rain falling through it. They
## stand behind the lattice tower, so its steel cuts across them. They
## share the district's brownout when lightning strikes the tower, and a
## flash drowns them for a moment. A beam is only seen because the rain
## scatters its light, so it flares where a curtain of heavier rain sweeps
## through it. Nothing in them flashes, so reduced flashes leave them
## sweeping. It follows the stage clock.
const Sight := preload("res://missions/tokyo/sight.gd")
const Breeze := preload("res://src/air/breeze.gd")
## Each lamp on the roof: where it stands, the middle of its sweep and how
## far it swings either side, in radians from upright with right positive,
## and the rate and phase of the swing.
const LAMPS := [
	[Vector2(286.3, 282.3), .1, .24, .29, .6],
	[Vector2(289.3, 282.3), .14, .25, .23, 2.4],
]
## The cloud base the beams end on.
const BASE := 120.
## A beam's width at its lamp and at the cloud base.
const WIDTH := Vector2(.9, 11.)
const TINT := Color(.86, .91, 1.)
## The rain the beams light: how many drops fall through the space they
## sweep, how fast, and the length of a lit streak.
const DROPS := 150
const FALL := 34.
const STREAK := 2.
const SPACE := Rect2(246., BASE, 124., 162.3)
## The street's rain, which leans left as it falls.
const WIND := -.31
## Where along a beam the rain curtains are sampled, and the haze that
## lights a beam fully.
const SAMPLES := 24
const THICK := .25
var _t := 0.
var _reduced := false
## How much each beam flares at each sample from its lamp to the cloud,
## in the rain curtains sweeping through it.
var veiled: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _squall: Node2D
var _offset := Vector2.ZERO
## Each drop's pace through the space and where its first fall starts,
## fixed for the stage, so a frame only works out where each is.
var _paces := PackedFloat64Array()
var _starts := PackedFloat64Array()


func _init() -> void:
	for k in DROPS:
		var key := k * 1.37 + .5
		_paces.append(FALL * (.8 + .4 * hashed(key + 2.1)) / SPACE.size.y)
		_starts.append(hashed(key))


## Where a beam points at a time, in radians from upright, right positive.
static func aim(t: float, i: int) -> float:
	var lamp: Array = LAMPS[i]
	return lamp[1] + lamp[2] * sin(t * lamp[3] + lamp[4])


## Where a beam meets the cloud base at a time.
static func reach(t: float, i: int) -> Vector2:
	var from: Vector2 = LAMPS[i][0]
	return from + Vector2(tan(aim(t, i)), -1.) * (from.y - BASE)


## How much of a beam's light falls on a point at a time: most along its
## middle, none past its edge, and less the higher it climbs.
static func light(t: float, i: int, at: Vector2) -> float:
	var from: Vector2 = LAMPS[i][0]
	var rise := (from.y - at.y) / (from.y - BASE)
	if rise <= 0. or rise > 1.:
		return 0.
	var middle := from.x + tan(aim(t, i)) * (from.y - at.y)
	var across := absf(at.x - middle) / (lerpf(WIDTH.x, WIDTH.y, rise) * .5)
	if across >= 1.:
		return 0.
	return (1. - across * across) * lerpf(1., .35, rise)


static func hashed(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.)


## How far the rain leans across for each unit it falls.
static func lean(t: float, reduced := false) -> float:
	if reduced:
		return WIND
	return -WIND * Breeze.flow(t, SPACE.get_center().x) / .75


## Drop k of the rain falling through the space the beams sweep, at a time.
## Each fall takes a new line.
static func drop(t: float, k: int, slant: float) -> Vector2:
	var key := k * 1.37 + .5
	var u := t * FALL * (.8 + .4 * hashed(key + 2.1)) / SPACE.size.y + hashed(key)
	var cycle := floorf(u)
	var fall := (u - cycle) * SPACE.size.y
	var x := SPACE.position.x + SPACE.size.x * hashed(key + cycle * 4.13)
	return Vector2(x + slant * (fall - SPACE.size.y * .5), SPACE.position.y + fall)


## A beam's outline at a time, widened by a factor for its soft sheath.
static func outline(t: float, i: int, spread := 1.) -> PackedVector2Array:
	var from: Vector2 = LAMPS[i][0]
	var top := reach(t, i)
	var side := (top - from).normalized().orthogonal()
	return PackedVector2Array([
		from + side * WIDTH.x * .5 * spread, top + side * WIDTH.y * .5 * spread,
		top - side * WIDTH.y * .5 * spread, from - side * WIDTH.x * .5 * spread
	])


## How much of a beam's light a haze scatters, from nought in clear air.
static func flare(haze: float) -> float:
	return clampf(haze / THICK, 0., 1.4)


## The stage time, whether flashes are reduced, the district's supply and
## the storm's brightness, then the rain curtains and how far their frame
## is from this one.
func present(t: float, reduced: bool, dim := 1., flash := 0., squall: Node2D = null, offset := Vector2.ZERO) -> void:
	_t = t
	_reduced = reduced
	_squall = squall
	_offset = offset
	var d := lerpf(1., dim, .8)
	modulate = Color(d, d, d, 1. - .55 * flash)
	for i in LAMPS.size():
		var samples := PackedFloat32Array()
		samples.resize(SAMPLES)
		var from: Vector2 = LAMPS[i][0]
		var top := reach(t, i)
		for k in SAMPLES:
			samples[k] = flare(squall.haze(from.lerp(top, k / float(SAMPLES - 1)) + offset)) if squall else 0.
		veiled[i] = samples
	if Sight.shown(self).intersects(bounds(t)):
		queue_redraw()


## Everything the beams light at a time: both beams, the patches they
## light on the cloud and the rain they sweep.
static func bounds(t: float) -> Rect2:
	var box := SPACE
	for i in LAMPS.size():
		var top := reach(t, i)
		box = box.expand(LAMPS[i][0]).expand(top - Vector2(16., 6.)).expand(top + Vector2(16., 6.))
	return box.grow(2.)


## The beams and their flares go in one batch of triangles, and the lit
## rain in one batch of streaks. The light adds, so the order is free.
func _draw() -> void:
	var xy := PackedVector2Array()
	var tints := PackedColorArray()
	var tri := PackedInt32Array()
	var clear := Color(TINT, 0.)
	for i in LAMPS.size():
		var from: Vector2 = LAMPS[i][0]
		var top := reach(_t, i)
		var along := (top - from).normalized()
		var side := along.orthogonal()
		# A wide soft sheath and a narrower core, each bright down its middle
		# and fading to nothing at its edges and toward the cloud.
		for layer: Vector2 in [Vector2(2.6, .14), Vector2(1., .4)]:
			var low := WIDTH.x * .5 * layer.x
			var high := WIDTH.y * .5 * layer.x
			for half in [1., -1.]:
				_quad(xy, tints, tri, from, from + side * low * half, top + side * high * half, top,
					Color(TINT, layer.y), clear, Color(TINT, layer.y * .4))
		# Where a curtain of heavier rain sweeps through, the beam flares.
		var samples: PackedFloat32Array = veiled[i]
		if samples.size() == SAMPLES and _any(samples):
			for layer: Vector2 in [Vector2(2.4, .1), Vector2(1.1, .3)]:
				for k in SAMPLES - 1:
					var a := samples[k]
					var b := samples[k + 1]
					if a <= 0. and b <= 0.:
						continue
					var u := k / float(SAMPLES - 1)
					var v := (k + 1) / float(SAMPLES - 1)
					var near := from.lerp(top, u)
					var far := from.lerp(top, v)
					var wide := lerpf(WIDTH.x, WIDTH.y, u) * .5 * layer.x
					var wider := lerpf(WIDTH.x, WIDTH.y, v) * .5 * layer.x
					var ca := Color(TINT, layer.y * a * lerpf(1., .45, u))
					var cb := Color(TINT, layer.y * b * lerpf(1., .45, v))
					for half in [1., -1.]:
						_quad(xy, tints, tri, near, near + side * wide * half, far + side * wider * half, far, ca, clear, cb)
		# The patch it lights on the cloud base.
		glow(top, 15., Color(TINT, .3), .32)
		glow(top + Vector2(0., .6), 6., Color(TINT, .32), .38)
		# The lamp's drum on the roof and its lens.
		draw_colored_polygon(PackedVector2Array([
			from - side * .75 - along * .35, from + side * .75 - along * .35,
			from + side * .62 + along * .55, from - side * .62 + along * .55
		]), Color(.36, .38, .5, .7))
		glow(from + along * .5, 2.4, Color(TINT, .55))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tri, xy, tints)
	# Rain glints where it falls through a beam: bright at the drop, fading
	# up its trail.
	var streak := Vector2(lean(_t, _reduced), 1.).normalized() * STREAK
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var each := glints()
	for k in range(0, each.size(), 3):
		var at := Vector2(each[k], each[k + 1])
		var lit: float = each[k + 2]
		var mid := at - streak * .45
		points.append(at - streak)
		points.append(mid)
		colors.append(Color(TINT, .2 * lit))
		points.append(mid)
		points.append(at)
		colors.append(Color(TINT, .575 * lit))
	if not points.is_empty():
		draw_multiline_colors(points, colors, .2, true)


## The rain the beams light at the present time, three numbers a drop:
## where it is and how brightly it is lit. Each drop is where drop() puts
## it and lit as light() and flare() say, in the same sums, with each
## beam's slope worked out once a frame instead of once a drop. Heavier
## rain in a curtain catches more of the light.
func glints() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var slant := lean(_t, _reduced)
	var count := LAMPS.size()
	var xs := PackedFloat64Array()
	var ys := PackedFloat64Array()
	var slopes := PackedFloat64Array()
	for i in count:
		var from: Vector2 = LAMPS[i][0]
		xs.append(from.x)
		ys.append(from.y)
		slopes.append(tan(aim(_t, i)))
	var half := SPACE.size.y * .5
	for k in DROPS:
		var u := _t * _paces[k] + _starts[k]
		var cycle := floorf(u)
		var fall := (u - cycle) * SPACE.size.y
		var x := SPACE.position.x + SPACE.size.x * fposmod(sin((k * 1.37 + .5 + cycle * 4.13) * 12.9898 + 78.233) * 43758.5453, 1.)
		var at := Vector2(x + slant * (fall - half), SPACE.position.y + fall)
		var lit := 0.
		for i in count:
			var high := ys[i]
			var rise := (high - at.y) / (high - BASE)
			if rise <= 0. or rise > 1.:
				continue
			var across := absf(at.x - (xs[i] + slopes[i] * (high - at.y))) / (lerpf(WIDTH.x, WIDTH.y, rise) * .5)
			if across < 1.:
				lit += (1. - across * across) * lerpf(1., .35, rise)
		if lit > .04 and _squall:
			lit *= 1. + .6 * flare(_squall.haze(at + _offset))
		lit = minf(lit, 1.)
		if lit > .04:
			out.append(at.x)
			out.append(at.y)
			out.append(lit)
	return out


## A quad from a beam's spine out to its edge, as draw_polygon() would fan
## it: lit along the spine, clear at the edge.
static func _quad(xy: PackedVector2Array, tints: PackedColorArray, tri: PackedInt32Array, a: Vector2, b: Vector2, c: Vector2, d: Vector2, lit_a: Color, clear: Color, lit_d: Color) -> void:
	var n := xy.size()
	xy.append(a)
	xy.append(b)
	xy.append(c)
	xy.append(d)
	tints.append(lit_a)
	tints.append(clear)
	tints.append(clear)
	tints.append(lit_d)
	tri.append(n)
	tri.append(n + 1)
	tri.append(n + 2)
	tri.append(n)
	tri.append(n + 2)
	tri.append(n + 3)


static func _any(samples: PackedFloat32Array) -> bool:
	for each in samples:
		if each > 0.:
			return true
	return false
