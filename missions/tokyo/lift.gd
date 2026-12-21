extends "res://src/ink.gd"
## A lift in the glass spire: a lit cab running up and down the shaft in
## the tower's core, seen through the glazing, its counterweight passing
## the other way. It waits at a floor, then rides to another, easing away
## and easing in. The trips
## follow the stage clock and depend only on the painting, so a replay
## shows the same trips. The towers paint the dark shaft behind the ribs;
## this draws only the cab, its cables and its light, under the same haze
## as the rooms around it.
const Windows := preload("res://missions/tokyo/windows.gd")
## The shaft's middle and the top of its highest stop, in the towers'
## coordinates, and one storey of the spire.
const X := 228.5
const TOP := 239.
const STOREY := 5.
const CAB := Vector2(2.3, 3.1)
## Top speed, in stage units a second.
const SPEED := 12.
const TRIPS := 12
var stops := PackedFloat32Array()
## Each trip: when it starts, where from, where to, the wait before it and
## the ride.
var trips: Array = []
var cycle := 0.
var _t := 0.
var _at := -1.


static func hashed(n: float) -> float:
	return fposmod(sin(n * 78.233 + 3.1) * 43758.5453, 1.)


## A ride eases away and in, and is never shorter than a second.
static func ride_time(distance: float) -> float:
	return maxf(1.2, distance / SPEED * 1.5 + .4)


## Lay out the stops from the top of the shaft down to the lowest one
## nothing in front of the spire hides, and a round of trips between them
## that ends where it began.
func setup(lowest: float) -> void:
	stops.clear()
	trips.clear()
	cycle = 0.
	var y := TOP
	while y + CAB.y <= lowest:
		stops.append(y)
		y += STOREY
	visible = stops.size() > 2
	if not visible:
		return
	# Floors spread by the golden ratio, so trips long and short mix.
	var route: Array[int] = [stops.size() - 1]
	for k in range(1, TRIPS):
		var to := int(fposmod(k * .618034 + .41, 1.) * stops.size())
		if absi(to - route[-1]) < 2:
			to = (to + stops.size() / 2) % stops.size()
		route.append(to)
	route.append(route[0])
	for k in TRIPS:
		var from := stops[route[k]]
		var to := stops[route[k + 1]]
		var wait := 2.2 + 3.4 * hashed(k + 31.)
		var ride := ride_time(absf(to - from)) if from != to else 0.
		trips.append([cycle, from, to, wait, ride])
		cycle += wait + ride
	queue_redraw()


## The top of the cab.
func cab(at_time: float) -> float:
	if trips.is_empty():
		return TOP
	var u := fposmod(at_time, cycle)
	for trip in trips:
		var start: float = trip[0]
		var wait: float = trip[3]
		var ride: float = trip[4]
		if u >= start + wait + ride:
			continue
		var into := u - start
		if into < wait:
			return trip[1]
		return lerpf(trip[1], trip[2], smoothstep(0., 1., (into - wait) / ride))
	return trips[0][1]


func present(at_time: float) -> void:
	_t = at_time
	if not visible:
		return
	var now := snappedf(cab(at_time), .05)
	if now != _at:
		_at = now
		queue_redraw()


func _draw() -> void:
	if trips.is_empty():
		return
	var y := snappedf(cab(_t), .05)
	var lit := 1. - Windows.haze(Rect2(X - CAB.x * .5, y, CAB.x, CAB.y), 0)
	var top := stops[0] - 2.5
	var bottom := stops[-1] + CAB.y + .5
	var warm := Color(1., .8, .55)
	# The cab lights the shaft around it, more below than above.
	g(Color(warm, 0.), Color(warm, .3 * lit), [X - 1.7, y - 7., X + 1.7, y - 7., X + 1.7, y, X - 1.7, y])
	g(Color(warm, .36 * lit), Color(warm, 0.), [X - 1.7, y + CAB.y, X + 1.7, y + CAB.y, X + 1.7, y + CAB.y + 9., X - 1.7, y + CAB.y + 9.])
	# Hoist ropes from the machine room, and the counterweight's on the
	# other side of the shaft, the two passing at mid-height.
	var rope := Color(.55, .6, .78, .5 * lit)
	l(rope, [X - .35, top, X - .35, y], .22)
	l(rope, [X + .35, top, X + .35, y], .22)
	var weight := top + bottom - y - CAB.y
	box(Color(.12, .15, .3, .9), X + 1.05, weight, .6, 2.2)
	l(Color(rope, .35 * lit), [X + 1.35, top, X + 1.35, weight], .18)
	glow(V(X, y + CAB.y * .5), 9., Color(warm, .3 * lit), 1.3)
	glow(V(X, y + CAB.y * .5), 3.5, Color(1., .88, .66, .45 * lit), 1.2)
	# The cab's back wall faces the street: a lit box with a ceiling panel,
	# a handrail and a dark sill under a crosshead.
	var left := X - CAB.x * .5
	box(Color(1., .84, .58, lit), left, y, CAB.x, CAB.y)
	box(Color(1., .97, .88, lit), left + .3, y + .25, CAB.x - .6, .45)
	box(Color(.62, .45, .32, .6 * lit), left + .15, y + 1.85, CAB.x - .3, .22)
	box(Color(.25, .16, .16, .7 * lit), left, y + CAB.y - .35, CAB.x, .35)
	box(Color(.12, .12, .25, .9), left - .3, y - .25, CAB.x + .6, .25)
