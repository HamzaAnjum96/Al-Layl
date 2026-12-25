extends Node2D
## Curtains of heavier rain sweeping across the bay on the wind, between
## the far city and the low scud. Each hazes the city behind it, thickens
## and leans harder in a gust, and lights up when lightning flashes behind
## it. They are painted once; the wind only carries, leans and fades them,
## all on the stage clock, so a replay shows the same weather. Two curtains
## take turns, far enough apart that the city clears between them. With
## reduced flashes they hold still and steady.
const Breeze := preload("res://src/air/breeze.gd")
## The cloud base the curtains fall from, and how far they fall.
const TOP := 60.
const FALL := 390.
## The round the curtains travel before they come back in from the
## right, where they come back in, and how far the wind carries them for
## each step of its own drift.
const SPAN := 1800.
const RIGHT := 1000.
const PACE := 12.
## Each curtain's width, its density and where it starts on the bay.
const CURTAINS := [[300., .36, 520.], [230., .28, 1420.]]
## How far the rain leans from the wind, and how much more in a gust.
const LEAN := .085
const GUST := .06
var curtains: Array[Curtain] = []


func _init() -> void:
	for spec in CURTAINS:
		var curtain := Curtain.new()
		curtain.width = spec[0]
		curtain.density = spec[1]
		curtains.append(curtain)
		add_child(curtain)


## Where a curtain's middle is across the bay at a time.
static func middle(t: float, i: int) -> float:
	var start: float = CURTAINS[i][2]
	return RIGHT - fposmod(RIGHT - start - Breeze.drift(t) * PACE, SPAN)


## How hard the wind blows on a curtain, from nought in a lull to one in a
## gust.
static func gust(t: float, x: float) -> float:
	return clampf(Breeze.pulse(t, x), 0., 1.)


## How thick the curtains' haze is at a point in the squall's frame, as
## they stand now: nought in clear air.
func haze(at: Vector2) -> float:
	var sum := 0.
	for curtain in curtains:
		sum += curtain.haze(at - curtain.position, curtain.skew) * curtain.modulate.a
	return sum


## The stage time, the storm's brightness and whether flashes are reduced.
func present(t: float, flash: float, reduced := false) -> void:
	var time := 0. if reduced else t
	for i in curtains.size():
		var curtain := curtains[i]
		var x := middle(time, i)
		curtain.position = Vector2(x, TOP)
		var blow := .5 if reduced else gust(time, x + position.x)
		curtain.skew = LEAN + GUST * (blow - .5) * 2.
		var lit := clampf(flash, 0., 1.)
		var a := (.72 + .56 * (blow - .5)) * (1. + .8 * lit)
		curtain.modulate = Color(1. + .5 * lit, 1. + .55 * lit, 1. + .7 * lit, a)


## One curtain: a soft haze, coolest under the cloud and warmed by the city
## near the water, with long fibres of rain through it.
class Curtain:
	extends "res://missions/tokyo/batch.gd"
	const COOL := Color(.58, .63, .93)
	const WARM := Color(.74, .64, .88)
	const STRAND := Color(.78, .83, 1.)
	var width := 300.
	var density := .26

	## The haze across the curtain: a full core, fraying out to nought at
	## its edges.
	static func across(u: float) -> float:
		return 1. - smoothstep(.42, 1., absf(u))

	## The haze down the curtain, from the cloud base to the water.
	static func down(y: float) -> float:
		return smoothstep(0., 90., y) * (1. - .32 * smoothstep(220., FALL, y))

	## The haze at a point from the curtain's top middle, for how far it
	## leans.
	func haze(at: Vector2, slant: float) -> float:
		var y := at.y / cos(slant)
		var u := (at.x + y * sin(slant)) / (width * .5)
		if absf(u) >= 1. or y <= 0. or y >= FALL:
			return 0.
		return density * across(u) * down(y)

	func _paint_plane() -> void:
		var columns := 12
		var rows := [0., 30., 70., 120., 180., 250., 320., FALL]
		for r in rows.size() - 1:
			for c in columns:
				var quad := PackedVector2Array()
				var colors := PackedColorArray()
				for corner in [[c, r], [c + 1, r], [c + 1, r + 1], [c, r + 1]]:
					var u: float = corner[0] / float(columns) * 2. - 1.
					var y: float = rows[corner[1]]
					quad.append(V(u * width * .5, y))
					var tint := COOL.lerp(WARM, smoothstep(160., FALL, y))
					colors.append(Color(tint, density * across(u) * down(y)))
				shade_shape(quad, colors)
		# Broad streamers and long fibres of falling rain, thickest through
		# the middle and fraying at the edges.
		var rng := RandomNumberGenerator.new()
		rng.seed = 60317 + int(width)
		var streamers := roundi(width * .04)
		for i in streamers + roundi(width * .4):
			var broad := i < streamers
			var u := (rng.randf() + rng.randf() - 1.) * (.8 if broad else 1.05)
			var x := u * width * .5
			var w := rng.randf_range(6., 16.) if broad else rng.randf_range(.8, 2.6)
			var top := rng.randf_range(10., 140.)
			var bottom := minf(FALL, top + rng.randf_range(150., 300.))
			var a := (rng.randf_range(.12, .2) if broad else rng.randf_range(.1, .3)) * density * maxf(across(u), .35)
			var mid := lerpf(top, bottom, rng.randf_range(.35, .6))
			for span in [[top, 0., mid, a], [mid, a, bottom, 0.]]:
				shade_shape(
					PackedVector2Array([V(x - w * .5, span[0]), V(x + w * .5, span[0]), V(x + w * .5, span[2]), V(x - w * .5, span[2])]),
					PackedColorArray([Color(STRAND, span[1]), Color(STRAND, span[1]), Color(STRAND, span[3]), Color(STRAND, span[3])])
				)
