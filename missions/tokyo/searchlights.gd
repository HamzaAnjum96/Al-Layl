extends "res://src/ink.gd"
## Two searchlights on the cinema's roof, right of its sign, sweep slow
## crossing arcs up to the cloud base, as for a premiere. Each beam is
## brightest at its lamp and fades as it climbs, lights a soft patch on the
## cloud base where it ends and catches the rain falling through it. They
## stand behind the lattice tower, so its steel cuts across them. They
## share the district's brownout when lightning strikes the tower, and a
## flash drowns them for a moment. Nothing in them flashes, so reduced
## flashes leave them sweeping. It follows the stage clock.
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
var _t := 0.
var _reduced := false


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


func present(t: float, reduced: bool, dim := 1., flash := 0.) -> void:
	_t = t
	_reduced = reduced
	var d := lerpf(1., dim, .8)
	modulate = Color(d, d, d, 1. - .55 * flash)
	queue_redraw()


func _draw() -> void:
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
				draw_polygon(
					PackedVector2Array([from, from + side * low * half, top + side * high * half, top]),
					PackedColorArray([Color(TINT, layer.y), Color(TINT, 0.), Color(TINT, 0.), Color(TINT, layer.y * .4)])
				)
		# The patch it lights on the cloud base.
		glow(top, 15., Color(TINT, .3), .32)
		glow(top + Vector2(0., .6), 6., Color(TINT, .32), .38)
		# The lamp's drum on the roof and its lens.
		draw_colored_polygon(PackedVector2Array([
			from - side * .75 - along * .35, from + side * .75 - along * .35,
			from + side * .62 + along * .55, from - side * .62 + along * .55
		]), Color(.36, .38, .5, .7))
		glow(from + along * .5, 2.4, Color(TINT, .55))
	# Rain glints where it falls through a beam.
	var slant := lean(_t, _reduced)
	var streak := Vector2(slant, 1.).normalized() * STREAK
	for k in DROPS:
		var at := drop(_t, k, slant)
		var lit := 0.
		for i in LAMPS.size():
			lit += light(_t, i, at)
		lit = minf(lit, 1.)
		if lit > .04:
			draw_polyline_colors(
				PackedVector2Array([at - streak, at - streak * .45, at]),
				PackedColorArray([Color(TINT, 0.), Color(TINT, .4 * lit), Color(TINT, .75 * lit)]),
				.2, true
			)
