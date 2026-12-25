extends Node2D
## An elevated expressway across the waterfront, seen under the catenary
## truss between trains. The near carriageway runs west, toward the left,
## with its headlamps leading; the far one runs east. Each lane is painted
## once over two repeats and slides along the deck, so a frame costs two
## transforms. The carriageway sits behind the traffic, the parapet, lamp
## standards and sign gantry in front of it. On the wet road every vehicle
## trails a lamp-lit mist of spray, red behind its tail lamps, and the far
## lane's lamps streak the asphalt under it. Rain glints as it falls
## through each lamp's light and splashes in its pool on the road. A
## decorated art truck runs west with its lamps chasing along its box; a
## car carrier runs east with new cars on both its decks, and so do a bus
## going back to its depot, its saloon dark and 回送 on its board, and a
## concrete mixer with its striped drum turning as it goes. Rain sparkles
## in every headlamp's beam as it sweeps over the drops ahead. Rain pours
## off the deck from scuppers under the near fascia and drips from its
## edge, falling past the piers. The lattice tower, the video screen and the
## Ferris wheel lie mirrored in the wet road under the traffic.
## Lightning flashes in the wet road and along the parapet's top. Everything follows the stage clock, so
## a pause, a seek or a replay shows the same traffic. A stray round that
## crosses under the truss between trains can put out a lamp, which takes
## its pool on the wet road with it, or ring off a lamp standard or the
## sign gantry, where it holes the sign. The deck, the parapet, the piers and the traffic stop any
## other round. It changes nothing in the contract.
const SLOPE := -.012
## The deck is drawn in its own units with the near parapet's foot at
## height zero at the origin, then scaled onto the stage.
const SIZE := 1.45
const ORIGIN := Vector2(0., 431.)
const LEVEL := 0.
const SPAN := 900.
const LEFT := -300.
const RIGHT := 560.
## Deck units a second: 36 and 31 stage pixels, about 85 km/h here.
const NEAR_SPEED := 25.
const FAR_SPEED := 21.5
const LAMPS := [-286., -242., -198., -154., -110., -66., -22., 22., 66., 110., 198., 242., 286., 330., 374., 418., 462., 506., 550.]
const PIERS := [-276., -230., -184., -138., -92., -46., 0., 46., 92., 138., 184., 230., 276., 322., 368., 414., 460., 506., 552.]
const GANTRY := 148.
## Where the piers vanish behind the viaduct's parapet.
const FOOT := 36.
## The stage x where the inn's wall starts to hide the expressway.
const INN := 505.
const Sparks := preload("res://missions/tokyo/sparks.gd")
const Sight := preload("res://missions/tokyo/sight.gd")
const Breeze := preload("res://src/air/breeze.gd")
## Sparks off a lamp's glass and off steel.
const GLASS := Color(.86, .93, 1.)
const STEEL := Color(1., .74, .42)
var deck := Carriageway.new()
## The lights across the bay mirrored in the wet road, under the traffic.
var mirror := Mirror.new()
var sheen := Sheen.new()
var gleam := Sheen.new()
var far := Lane.new()
var near := Lane.new()
var front := Parapet.new()
var glints := Glints.new()
var splashes := Splashes.new()
## The water pouring and dripping off the deck, in front of the piers.
var runoff := Runoff.new()
var sparks := Sparks.new()
## The art truck's marker lamps, on their own plane riding the near lane.
var chase := Chase.new()
## The mixer's turning stripes, on their own plane riding the far lane.
var mixers := Mixer.new()
## The rain in each lane's headlamp beams.
var beams_near := Beams.new()
var beams_far := Beams.new()
## Each lamp a stray round put out: its place along the deck and when the
## round arrives.
var outages: Array[Vector2] = []
## Each hole a round punched in the sign: where, and when it arrives.
var holes: Array[Vector3] = []
const HOLES := 6
var _dark := 0
var _holed := 0


func _ready() -> void:
	far.heading = 1.
	far.wheels = 2.5
	far.dim = .8
	far.seed = 70213
	near.seed = 51871
	near.advert = 0
	near.art = 1
	far.carrier = 0
	far.mixer = 1
	far.idle = true
	scale = Vector2(SIZE, SIZE)
	gleam.near = true
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sparks.material = add
	glints.material = add
	splashes.material = add
	for stamped in [splashes, chase]:
		stamped.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	chase.material = add
	chase.lane = near
	mixers.lane = far
	for beams in [beams_near, beams_far]:
		beams.material = add
	beams_near.lane = near
	beams_far.lane = far
	for part in [glints, splashes, chase, mixers, beams_near, beams_far, runoff]:
		part.road = self
	for part in [deck, mirror, sheen, splashes, far, near, front, runoff, glints, sparks, gleam]:
		part.visible = part != sheen and part != gleam
		add_child(part)
	near.add_child(chase)
	near.add_child(beams_near)
	far.add_child(mixers)
	far.add_child(beams_far)


## Height of the near parapet's foot at a point along the deck.
static func level(x: float) -> float:
	return Strip.level(x)


## Westbound offset along the deck; eastbound runs the other way.
static func slide(t: float, speed: float) -> float:
	return -fposmod(t * speed, SPAN)


## The lamps a stray round has put out by a time, one bit a lamp.
func dark(t: float) -> int:
	var out := 0
	for each in outages:
		if each.y <= t:
			out |= 1 << int(each.x)
	return out


## A stray round reaching the expressway, in its own units, and when it
## arrives: the tint of its sparks if it strikes a lamp's head, a lamp
## standard or the sign gantry, or none. A lamp already out rings like
## steel.
func pierce(at: Vector2, arrive: float) -> Color:
	for i in LAMPS.size():
		var x: float = LAMPS[i]
		var foot := level(x) - 1.75
		if Rect2(x - 4.25, foot - 12.4, 2.2, 1.35).has_point(at):
			if outages.any(func(each: Vector2) -> bool: return int(each.x) == i):
				return STEEL
			outages.append(Vector2(i, arrive))
			return GLASS
		var pole := absf(at.x - x) < .45 and at.y > foot - 11.4 and at.y < foot
		var arm := at.x > x - 3.3 and at.x < x + .3 and absf(at.y - (foot - 11.45)) < .4
		if pole or arm:
			return STEEL
	var base := level(GANTRY) - 1.75
	if Rect2(GANTRY - 7., base - 13.4, 14., 5.2).has_point(at):
		if holes.size() < HOLES:
			holes.append(Vector3(at.x, at.y, arrive))
		return STEEL
	var span := Rect2(GANTRY - 9.9, base - 14.8, 19.8, 6.8).has_point(at)
	var legs := absf(absf(at.x - GANTRY) - 9.) < .5 and at.y > base - 14.6 and at.y < base
	return STEEL if span or legs else Color.TRANSPARENT


## Whether the deck, the parapet, the piers or the traffic stop a round
## arriving at a time.
func covers(at: Vector2, arrive: float) -> bool:
	if at.x < LEFT - 60. or at.x > RIGHT + 60.:
		return false
	var height := level(at.x) - at.y
	if height <= 5.1 and height >= -4.4:
		return true
	for x: float in PIERS:
		var top := level(x) + 4.3
		if (absf(at.x - x) <= 2.3 and at.y >= top) or (absf(at.x - x) <= 3.7 and at.y >= top and at.y <= top + 1.8):
			return true
	return near.covers(at, slide(arrive, NEAR_SPEED)) or far.covers(at, -SPAN - slide(arrive, FAR_SPEED))


## The stretch of the deck in sight, in its own units: the screen's
## breadth less what the inn hides. From past to when none of it shows.
## The rain and the lamps that redraw every frame draw only here.
func sight() -> Vector2:
	var view := Sight.shown(self)
	if view.end.y < LEVEL - 32. or view.position.y > FOOT:
		return Vector2(INF, -INF)
	return Vector2(view.position.x, minf(view.end.x, (INN - position.x) / SIZE))


## Redraw everything that draws only what is in sight, for a new crop of a
## frozen stage.
func invalidate_view() -> void:
	for part in [glints, splashes, chase, mixers, beams_near, beams_far, runoff]:
		part.queue_redraw()


## Every lamp lit and no sparks for a new attempt.
func mend() -> void:
	outages.clear()
	holes.clear()
	sparks.clear()
	_dark = -1
	_holed = -1


func present(t: float, drift: Vector2, flash := 0., reduced := false) -> void:
	position = ORIGIN + drift * Vector2(8., 3.)
	var out := dark(t)
	if out != _dark:
		_dark = out
		for part in [deck, front]:
			part.dark = out
			part.queue_redraw()
		glints.dark = out
		splashes.dark = out
	var shown: Array[Vector2] = []
	for each in holes:
		if each.z <= t:
			shown.append(Vector2(each.x, each.y))
	if shown.size() != _holed:
		_holed = shown.size()
		front.holes = shown
		front.queue_redraw()
	var span := sight()
	glints.present(t, reduced, span)
	splashes.present(t, span)
	runoff.present(t, reduced, flash, span)
	sparks.present(t, reduced)
	for lit in [sheen, gleam]:
		lit.visible = flash > .002
		lit.modulate.a = clampf(flash, 0., 1.)
	var west := slide(t, NEAR_SPEED)
	near.position = Vector2(west, west * SLOPE)
	chase.present(t, reduced, west, span)
	beams_near.present(t, reduced, west, span)
	var east := -SPAN - slide(t, FAR_SPEED)
	far.position = Vector2(east, east * SLOPE)
	mixers.present(t, east, span)
	beams_far.present(t, reduced, east, span)


## Rain falling through each lamp's light. A drop catches the light as a
## short streak that crosses the cone, brightest near the lamp, slanted
## with the rain and leaning further in a gust. Each fall takes a new line
## through the cone, so the pattern never repeats. A lamp a round has put
## out shows none. With reduced flashes the slant holds steady.
class Glints:
	extends "res://src/ink.gd"
	const DROPS := 13
	## Seconds a drop takes from the lamp's head to the wet road.
	const FALL := .78
	const DEPTH := 10.4
	const STREAK := 1.5
	## The street's rain, which leans left as it falls.
	const WIND := -.31
	const TINT := Color(.86, .93, 1.)
	## How far a lamp's lit rain reaches either side of its head.
	const BREADTH := 12.
	var dark := 0
	var road: Node2D = null
	var _t := 0.
	var _reduced := false
	## Each drop's key, the seconds its fall takes and where its first fall
	## starts, fixed for the stage, so a frame only works out the rest.
	var _keys := PackedFloat64Array()
	var _periods := PackedFloat64Array()
	var _starts := PackedFloat64Array()

	func _init() -> void:
		for i in LAMPS.size():
			for k in DROPS:
				var key := i * 7.31 + k * 1.93
				_keys.append(key)
				_periods.append(FALL * (.85 + .3 * Sparks.hashed(key + 2.2)))
				_starts.append(Sparks.hashed(key))

	## The time and whether flashes are reduced, then the stretch of deck
	## in sight: with no lit lamp in it there is nothing to redraw.
	func present(t: float, reduced: bool, span := Vector2(LEFT - 60., RIGHT + 60.)) -> void:
		_t = t
		_reduced = reduced
		if wants(span):
			queue_redraw()

	## Whether a lit lamp's rain reaches into a stretch of deck.
	func wants(span: Vector2) -> bool:
		for i in LAMPS.size():
			if not dark & 1 << i and seen(i, span):
				return true
		return false

	## Whether a lamp's lit rain reaches into a stretch of deck.
	static func seen(lamp: int, span: Vector2) -> bool:
		var x: float = LAMPS[lamp] - 3.15
		return x + BREADTH >= span.x and x - BREADTH <= span.y
	## How far the rain leans across the cone for each unit it falls.
	static func lean(t: float, x: float, reduced := false) -> float:
		if reduced:
			return WIND
		return -WIND * Breeze.flow(t, x) / .75

	## Where a lamp's drop is below its head at a time, and how brightly it
	## catches the light: zero outside the cone's fall.
	static func drop(t: float, lamp: int, k: int, slant: float) -> Vector3:
		var key := lamp * 7.31 + k * 1.93
		var period := FALL * (.85 + .3 * Sparks.hashed(key + 2.2))
		var run := t / period + Sparks.hashed(key)
		var phase := run - floorf(run)
		var u := Sparks.hashed(key + floorf(run) * 5.37) * 2. - 1.
		# Drops start just under the lantern, clear of its glare.
		var fall := .9 + phase * (DEPTH - .9)
		var spread := .45 + .5 * fall
		var light := (1. - u * u) / (1. + fall * fall / 40.) * smoothstep(0., .06, phase) * (1. - smoothstep(.82, 1., phase))
		return Vector3(u * spread + slant * fall, fall, light)

	## Each lamp's drops as drop() places them, worked out together and
	## drawn in one batch: bright at the drop, fading up its trail.
	func _draw() -> void:
		var span: Vector2 = road.sight() if road else Vector2(LEFT - 60., RIGHT + 60.)
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for i in LAMPS.size():
			if dark & 1 << i or not seen(i, span):
				continue
			var x: float = LAMPS[i]
			var head := Vector2(x - 3.15, LEVEL + SLOPE * x - 13.35)
			# The gust reaches each lamp at its own place along the stage.
			var slant := lean(_t, ORIGIN.x + SIZE * x, _reduced)
			var streak := Vector2(slant, 1.).normalized() * STREAK
			for k in DROPS:
				var j := i * DROPS + k
				var run := _t / _periods[j] + _starts[j]
				var phase := run - floorf(run)
				var light := smoothstep(0., .06, phase) * (1. - smoothstep(.82, 1., phase))
				if light < .03:
					continue
				var u := fposmod(sin((_keys[j] + floorf(run) * 5.37) * 12.9898 + 78.233) * 43758.5453, 1.) * 2. - 1.
				var fall := .9 + phase * (DEPTH - .9)
				light *= (1. - u * u) / (1. + fall * fall / 40.)
				if light < .03:
					continue
				var at := head + Vector2(u * (.45 + .5 * fall) + slant * fall, fall)
				var mid := at - streak * .45
				points.append(at - streak)
				points.append(mid)
				colors.append(Color(TINT, .275 * light))
				points.append(mid)
				points.append(at)
				colors.append(Color(TINT, .775 * light))
		if not points.is_empty():
			draw_multiline_colors(points, colors, .15, true)


## Rain splashing on the wet carriageway in each lamp's pool, under the
## traffic: a crown that flares and spreads in a sixth of a second and
## throws up two beads, brightest at the pool's heart. Each splash lands
## somewhere new. A lamp a round has put out lights none.
class Runoff:
	extends Node2D
	## The scuppers along the deck, each between two piers.
	const SPOUTS := [-202., -121., -19., 64., 122., 203., 259., 296., 347.]
	## How far below the parapet's foot the water leaves a scupper, and how
	## fast it is falling then.
	const LIP := 5.
	const V0 := 1.6
	## Gravity, in deck units of a little under a metre.
	const G := 10.4
	## Drops strung down each fall, and how far apart the fascia's drips
	## hang, and how long each swells before it lets go.
	const CLUMPS := 16
	const SHED := 11.
	const HANG := .45
	## Heavy water leans less in the wind than the rain does; drips lean
	## further than a stream.
	const BEND := .3
	const SWAY := .6
	const TINT := Color(.8, .88, 1.)
	var road: Node2D = null
	var _t := 0.
	var _reduced := false
	var _flash := 0.
	## The drips along the fascia's edge: where each hangs and the seconds
	## between its drops, clear of the piers and the scuppers.
	var _drips := PackedVector2Array()
	## Fixed for the stage, so a frame only works out the rest: each
	## scupper's lip, how hard it pours, its column, its drop to the parapet
	## and the seconds a clump takes to fall it, each clump's first start,
	## and each drip's edge and how far into its cycle it starts.
	var _lips := PackedVector2Array()
	var _pours := PackedFloat64Array()
	var _wholes := PackedFloat64Array()
	var _floors := PackedFloat64Array()
	var _periods := PackedFloat64Array()
	var _starts := PackedFloat64Array()
	var _edges := PackedVector2Array()
	var _leads := PackedFloat64Array()

	func _init() -> void:
		var j := 0
		var x := LEFT + 4.
		while x < RIGHT:
			var at := x + (Sparks.hashed(j * 2.71 + .4) - .5) * 5.
			if clear(at):
				_drips.append(Vector2(at, 3. + 1.6 * Sparks.hashed(j * 1.37 + 9.1)))
			x += SHED
			j += 1
		for s in SPOUTS.size():
			_lips.append(lip(s))
			_pours.append(flow(s))
			_wholes.append(column(s))
			_floors.append(depth(s))
			_periods.append(fall(s))
			for k in CLUMPS:
				_starts.append(Sparks.hashed(s * 5.13 + k * 1.37))
		for each in _drips:
			_edges.append(Vector2(each.x, Strip.level(each.x) + 4.4))
			_leads.append(Sparks.hashed(each.x * .731 + 3.3) * each.y)

	## The time, whether flashes are reduced and the lightning, then the
	## stretch of deck in sight: out of sight there is nothing to redraw.
	func present(t: float, reduced: bool, strike: float, span := Vector2(LEFT - 60., RIGHT + 60.)) -> void:
		_t = t
		_reduced = reduced
		_flash = strike
		if span.y >= span.x:
			queue_redraw()

	## Whether a drip can hang at a point on the fascia's edge: not over a
	## pier, whose cap would catch it, nor beside a scupper.
	static func clear(x: float) -> bool:
		return PIERS.all(func(pier: float) -> bool: return absf(x - pier) > 3.2) and SPOUTS.all(func(at: float) -> bool: return absf(x - at) > 2.5)

	## How hard a scupper pours, from a trickle to a gush.
	static func flow(s: int) -> float:
		return .45 + .55 * Sparks.hashed(s * 4.73 + 2.1)

	## Where a scupper's water leaves it.
	static func lip(s: int) -> Vector2:
		var x: float = SPOUTS[s]
		return Vector2(x, Strip.level(x) + LIP)

	## How far a scupper's water falls in one glassy column before it
	## breaks into drops.
	static func column(s: int) -> float:
		return 2.5 + 5. * flow(s)

	## How far a scupper's water falls before the viaduct's parapet hides
	## it, and the seconds that takes.
	static func depth(s: int) -> float:
		return FOOT - lip(s).y

	static func fall(s: int) -> float:
		return (-V0 + sqrt(V0 * V0 + 2. * G * depth(s))) / G

	## One of a scupper's drops at a time, given the lean of the rain: how
	## far across and below the lip it is, how fast it is falling, and how
	## brightly it catches the light, which is none while it is still part
	## of the column. Each fall takes a new line.
	static func clump(s: int, k: int, t: float, slant: float) -> Vector4:
		var period := fall(s)
		var key := s * 5.13 + k * 1.37
		var run := t / period + Sparks.hashed(key)
		var n := floorf(run)
		var age := (run - n) * period
		var down := V0 * age + .5 * G * age * age
		var gap := down - column(s)
		if gap <= -.4:
			return Vector4(slant * down, down, V0 + G * age, 0.)
		var u := Sparks.hashed(key + n * 2.93) * 2. - 1.
		var glint := .35 + .65 * Sparks.hashed(key + n * 4.07)
		var light := glint * (1. - .55 * down / depth(s)) * smoothstep(-.4, .6, gap)
		return Vector4(slant * down + u * .07 * maxf(gap, 0.), down, V0 + G * age, light)

	## A drip on the fascia's edge at a time: how far it has fallen and how
	## fast, or, while it still swells on the edge, how far through that it
	## is, as a fraction below zero.
	static func drip(x: float, period: float, t: float) -> Vector2:
		var age := fposmod(t + Sparks.hashed(x * .731 + 3.3) * period, period) - HANG
		if age < 0.:
			return Vector2(age / HANG, 0.)
		return Vector2(.5 * G * age * age, G * age)

	## Each scupper's column, its spray and its drops, then the drips, in
	## two batches. The water is pale with the city's light and whitens in a
	## flash. A streak is bright at its drop and fades up its trail.
	func _draw() -> void:
		var lines := sketch(road.sight() if road else Vector2(LEFT - 60., RIGHT + 60.))
		if not lines[0].is_empty():
			draw_multiline_colors(lines[0], lines[1], .26, true)
		if not lines[2].is_empty():
			draw_multiline_colors(lines[2], lines[3], .17, true)

	## What the runoff draws over a stretch of deck at the present time: the
	## columns and their shades, then the spray, drops, drips and beads and
	## theirs. Each clump falls as clump() says and each drip as drip()
	## says, in the same sums, with what is fixed for the stage kept.
	func sketch(span: Vector2) -> Array:
		var strike := clampf(_flash, 0., 1.)
		var lift := 1. + 2.2 * strike
		var glass := TINT.lerp(Color.WHITE, strike)
		var columns := PackedVector2Array()
		var shades := PackedColorArray()
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for s in SPOUTS.size():
			var at := _lips[s]
			if at.x + 4. < span.x or at.x - 4. > span.y:
				continue
			var slant := Glints.lean(_t, at.x, _reduced) * BEND
			var pour := _pours[s]
			var whole := _wholes[s]
			# The column, unbroken, wavering more the further it falls.
			var last := at
			for i in range(1, 7):
				var f := whole * i / 6.
				var sway := sin(_t * 8.3 + s * 2.1 + i * 1.3) * .06 * f / whole
				var next := at + Vector2(slant * f + sway, f)
				columns.append(last)
				columns.append(next)
				shades.append(Color(glass, minf((.52 - .22 * i / 6.) * (.65 + .35 * pour) * lift, 1.)))
				last = next
			# A faint rope of spray on down to the parapet.
			var floor := _floors[s]
			points.append(last)
			points.append(at + Vector2(slant * floor, floor))
			colors.append(Color(glass, minf(.07 * pour * lift, 1.)))
			var period := _periods[s]
			for k in CLUMPS:
				var key := s * 5.13 + k * 1.37
				var run := _t / period + _starts[s * CLUMPS + k]
				var n := floorf(run)
				var age := (run - n) * period
				var down := V0 * age + .5 * G * age * age
				var gap := down - whole
				if gap <= -.4:
					continue
				var u := fposmod(sin((key + n * 2.93) * 12.9898 + 78.233) * 43758.5453, 1.) * 2. - 1.
				var glint := .35 + .65 * fposmod(sin((key + n * 4.07) * 12.9898 + 78.233) * 43758.5453, 1.)
				var light := glint * (1. - .55 * down / floor) * smoothstep(-.4, .6, gap)
				var drop := Vector4(slant * down + u * .07 * maxf(gap, 0.), down, V0 + G * age, light)
				if drop.w > 0.:
					_streak(points, colors, at + Vector2(drop.x, drop.y), clampf(drop.z * .035, .25, 1.2), slant, Color(glass, minf(.55 * drop.w * lift, 1.)))
		for d in _drips.size():
			var each := _drips[d]
			if each.x < span.x or each.x > span.y:
				continue
			var edge := _edges[d]
			var age := fposmod(_t + _leads[d], each.y) - HANG
			var now := Vector2(age / HANG, 0.) if age < 0. else Vector2(.5 * G * age * age, G * age)
			if now.y <= 0.:
				# Swelling on the edge: a bead that grows until it lets go.
				points.append(edge)
				points.append(edge + Vector2(0., (1. + now.x) * .32))
				colors.append(Color(glass, minf(.26 * lift, 1.)))
				continue
			if now.x > FOOT - edge.y:
				continue
			var slant := Glints.lean(_t, each.x, _reduced) * SWAY
			var light := .36 * (1. - .5 * now.x / (FOOT - edge.y)) * lift
			_streak(points, colors, edge + Vector2(slant * now.x, now.x), clampf(now.y * .03, .2, .9), slant, Color(glass, minf(light, 1.)))
		return [columns, shades, points, colors]

	## A falling streak with its drop at the tip, its trail behind on the
	## slant: the bright half at the drop, a dimmer one above.
	static func _streak(points: PackedVector2Array, colors: PackedColorArray, tip: Vector2, length: float, slant: float, tint: Color) -> void:
		var back := Vector2(slant, 1.) * length
		points.append(tip - back)
		points.append(tip - back * .5)
		points.append(tip - back * .5)
		points.append(tip)
		colors.append(Color(tint, tint.a * .35))
		colors.append(tint)


class Splashes:
	extends "res://src/ink.gd"
	const SPOTS := 9
	const LIFE := .16
	## How far the pool reaches along the road from its heart, and the
	## strip of road in view between the far parapet and the near one.
	const REACH := 6.
	const FAR := -4.2
	const NEAR := -1.9
	const TINT := Color(.86, .93, 1.)
	## A disc to stamp the flashes and beads with: far cheaper than a
	## smoothed circle, its mipmaps keep the smallest as faint as their size,
	## and the stamps batch into one draw.
	const BEAD := preload("res://missions/tokyo/bead.png")
	var dark := 0
	var road: Node2D = null
	var _t := 0.
	# Half a screen pixel, in the road's units, to soften each disc's edge.
	var _soft := .5
	## Each splash's key, the seconds between its landings and where its
	## first one falls in that, fixed for the stage.
	var _keys := PackedFloat64Array()
	var _periods := PackedFloat64Array()
	var _starts := PackedFloat64Array()

	func _init() -> void:
		for i in LAMPS.size():
			for k in SPOTS:
				var key := i * 5.17 + k * 3.41 + 11.
				_keys.append(key)
				_periods.append(.38 + .34 * Sparks.hashed(key))
				_starts.append(Sparks.hashed(key + 1.7))

	## The time, then the stretch of deck in sight: with no lit pool in it
	## there is nothing to redraw.
	func present(t: float, span := Vector2(LEFT - 60., RIGHT + 60.)) -> void:
		_t = t
		if wants(span):
			queue_redraw()

	## Whether a lit lamp's pool reaches into a stretch of deck.
	func wants(span: Vector2) -> bool:
		for i in LAMPS.size():
			if not dark & 1 << i and seen(i, span):
				return true
		return false

	## Whether a lamp's pool reaches into a stretch of deck.
	static func seen(lamp: int, span: Vector2) -> bool:
		var x: float = LAMPS[lamp] - 3.
		return x + REACH + 1.5 >= span.x and x - REACH - 1.5 <= span.y

	## Where a lamp's splash lands, along the road from the pool's heart
	## and in height above the parapet's foot, how far through its life it
	## is, and how brightly the pool lights it: zero once it has died.
	static func splash(t: float, lamp: int, k: int) -> Vector4:
		var key := lamp * 5.17 + k * 3.41 + 11.
		var period := .38 + .34 * Sparks.hashed(key)
		var run := t / period + Sparks.hashed(key + 1.7)
		var n := floorf(run)
		var age := (run - n) * period
		var u := Sparks.hashed(key + n * 2.93) * 2. - 1.
		var v := Sparks.hashed(key + n * 4.11)
		var light := (1. - u * u) * (1. - .55 * absf(v - .5))
		return Vector4(u * REACH, lerpf(FAR, NEAR, v), age / LIFE, light if age < LIFE else 0.)

	## Each lamp's splashes as splash() places them, worked out together:
	## the rings and crowns go in two batches, the flashes and beads as dots.
	func _draw() -> void:
		var span: Vector2 = road.sight() if road else Vector2(LEFT - 60., RIGHT + 60.)
		var rings := PackedVector2Array()
		var ring_light := PackedColorArray()
		var crowns := PackedVector2Array()
		var crown_light := PackedColorArray()
		_soft = .5 / maxf(get_global_transform_with_canvas().get_scale().x, .01)
		for i in LAMPS.size():
			if dark & 1 << i or not seen(i, span):
				continue
			var x: float = LAMPS[i]
			var heart := Vector2(x - 3., LEVEL + SLOPE * x)
			for k in SPOTS:
				var j := i * SPOTS + k
				var period := _periods[j]
				var run := _t / period + _starts[j]
				var n := floorf(run)
				var age := (run - n) * period
				if age >= LIFE:
					continue
				var key := _keys[j]
				var u := fposmod(sin((key + n * 2.93) * 12.9898 + 78.233) * 43758.5453, 1.) * 2. - 1.
				var v := fposmod(sin((key + n * 4.11) * 12.9898 + 78.233) * 43758.5453, 1.)
				var light := (1. - u * u) * (1. - .55 * absf(v - .5))
				if light < .03:
					continue
				var along := u * REACH
				var at := heart + Vector2(along, lerpf(FAR, NEAR, v) + SLOPE * along)
				var grown := age / LIFE
				var fade := light * (1. - grown) * (1. - grown)
				var wide := .2 + .9 * grown
				var crown := .38 * sin(PI * grown)
				# The drop's own flash as it lands, then the ring spreading.
				if grown < .35:
					_disc(at, .2, Color(TINT, .7 * light * (1. - grown / .35)))
				rings.append(at - Vector2(wide, 0.))
				rings.append(at + Vector2(wide, 0.))
				ring_light.append(Color(TINT, fade))
				for side: float in [-1., 1.]:
					crowns.append(at + Vector2(side * wide * .7, 0.))
					crowns.append(at + Vector2(side * wide, -crown))
					crown_light.append(Color(TINT, .85 * fade))
					var bead := at + Vector2(side * (.25 + .8 * grown), -1.7 * grown + 1.5 * grown * grown)
					_disc(bead, .085, Color(TINT, .8 * fade))
		if not rings.is_empty():
			draw_multiline_colors(rings, ring_light, .16, true)
			draw_multiline_colors(crowns, crown_light, .12, true)

	# The disc reaches 31 of the texture's 32 texels from its middle; half a
	# screen pixel round it keeps the smallest in sight on the wide view and
	# their edges smooth through the scope.
	func _disc(at: Vector2, r: float, tint: Color) -> void:
		var ext := Vector2.ONE * (r + _soft) * (32. / 31.)
		draw_texture_rect(BEAD, Rect2(at - ext, ext * 2.), false, tint)


class Strip:
	extends "res://missions/tokyo/batch.gd"
	## The lamps that are out, one bit a lamp.
	var dark := 0

	# These cores are 0.2 to 0.5 units in radius. Eight spokes preserve
	# the soft rim at 4×. Scale both rings by sqrt(PI / (2 * sqrt(2)))
	# so the octagons cover the same area as the original round lights.
	const RAYS := [
		Vector2(1.0539, 0.), Vector2(.7452, .7452),
		Vector2(0., 1.0539), Vector2(-.7452, .7452),
		Vector2(-1.0539, 0.), Vector2(-.7452, -.7452),
		Vector2(0., -1.0539), Vector2(.7452, -.7452),
	]

	# The lamps' halos already go out in one run of the texture, after the
	# bodies, so only the lines join the batch.
	func rings() -> bool:
		return false

	func lamp_core(at: Vector2, tint: Color, radius: float) -> void:
		var center := _xy.size()
		var outer := radius + FEATHER * (radius if radius < .5 else 1.)
		var clear := Color(tint, 0.)
		_xy.append(at)
		_tints.append(tint)
		for i in RAYS.size():
			var ray: Vector2 = RAYS[i]
			_xy.append(at + radius * ray)
			_xy.append(at + outer * ray)
			_tints.append(tint)
			_tints.append(clear)
			var j := center + 1 + 2 * i
			var k := center + 1 + 2 * ((i + 1) % RAYS.size())
			_tri.append_array(PackedInt32Array([center, j, k, j, j + 1, k, k, j + 1, k + 1]))


	static func level(x: float) -> float:
		return LEVEL + SLOPE * x

	# A band along the deck between two heights above the parapet foot.
	func band(top: float, bottom: float, upper: Variant, lower: Variant, a := LEFT - 60., b := RIGHT + 60.) -> void:
		var c := paint(upper)
		var d := paint(lower)
		shade_shape(
			PackedVector2Array([V(a, level(a) + top), V(b, level(b) + top), V(b, level(b) + bottom), V(a, level(a) + bottom)]),
			PackedColorArray([c, c, d, d])
		)


## Lights across the bay mirrored in the wet carriageway, under the
## traffic: the lattice tower's floodlit orange, the video screen's colour
## and the Ferris wheel's show. Each lies on the road below its source,
## wherever the scope's drift carries it, broken into streaks down the wet
## asphalt and brightest along the far parapet. Each is drawn once in
## white and tinted as its light changes, so a frame costs a few
## modulations.
class Mirror:
	extends Node2D
	## How far each reflection spreads either way along the road: the
	## tower's, the screen's and the wheel's.
	const HALVES := [24., 12., 19.]
	## The strip of wet road that shows, from the far parapet's foot to the
	## near parapet's top.
	const FAR := -4.3
	const NEAR := -1.75
	var pools: Array[Pool] = []

	func _init() -> void:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		for i in HALVES.size():
			var pool := Pool.new()
			pool.half = HALVES[i]
			pool.key = 17.3 * i + 5.
			pool.material = add
			pool.visible = false
			pools.append(pool)
			add_child(pool)

	## Where each source stands along the deck, and its light, with its
	## strength in the alpha.
	func present(places: PackedFloat32Array, tints: PackedColorArray) -> void:
		for i in pools.size():
			var pool := pools[i]
			pool.position = Vector2(places[i], Strip.level(places[i]))
			pool.modulate = tints[i]
			pool.visible = tints[i].a > .004


## One light's reflection: a soft glow along the far edge of the road and
## streaks running down the wet asphalt toward the near parapet, fading
## out to either side. White; its modulation carries the light.
class Pool:
	extends Node2D
	var half := 20.
	var key := 0.

	## The streaks, each a key along the reflection: where it lies across
	## it from 0 to 1, how wide it is, how far down the road it runs, and
	## how bright it is.
	static func streaks(half: float, key: float) -> Array[Vector4]:
		var count := int(half * 1.1)
		var out: Array[Vector4] = []
		for i in count:
			var u := (i + .5 + (Sparks.hashed(key + i * 3.1) - .5) * .8) / count
			var envelope := pow(sin(PI * clampf(u, 0., 1.)), 1.5)
			out.append(Vector4(
				u, .6 + .7 * Sparks.hashed(key + i * 5.7),
				(.45 + .55 * Sparks.hashed(key + i * 7.9)) * (Mirror.NEAR - Mirror.FAR),
				envelope * (.35 + .65 * Sparks.hashed(key + i * 2.3))
			))
		return out

	func _draw() -> void:
		var xy := PackedVector2Array()
		var tints := PackedColorArray()
		var tri := PackedInt32Array()
		# The glow along the far edge, fading toward the near parapet and to
		# either side, its edges following the road's slope.
		var columns := 12
		for j in columns + 1:
			var x := -half + 2. * half * j / columns
			var a := .5 * pow(sin(PI * j / columns), 2.)
			xy.append(Vector2(x, Mirror.FAR + .05 + SLOPE * x))
			xy.append(Vector2(x, Mirror.NEAR + SLOPE * x))
			tints.append(Color(1., 1., 1., a))
			tints.append(Color(1., 1., 1., 0.))
			if j > 0:
				var b := xy.size() - 4
				tri.append_array(PackedInt32Array([b, b + 2, b + 1, b + 1, b + 2, b + 3]))
		# Each streak is soft at both sides and fades down the road.
		for streak in streaks(half, key):
			var x := -half + 2. * half * streak.x
			var top := Mirror.FAR + .05 + SLOPE * x
			var side := streak.y * .5
			var b := xy.size()
			xy.append_array(PackedVector2Array([
				Vector2(x - side, top), Vector2(x, top), Vector2(x + side, top),
				Vector2(x - side, top + streak.z), Vector2(x, top + streak.z), Vector2(x + side, top + streak.z),
			]))
			tints.append_array(PackedColorArray([
				Color(1., 1., 1., 0.), Color(1., 1., 1., streak.w), Color(1., 1., 1., 0.),
				Color(1., 1., 1., 0.), Color(1., 1., 1., 0.), Color(1., 1., 1., 0.),
			]))
			tri.append_array(PackedInt32Array([b, b + 1, b + 4, b, b + 4, b + 3, b + 1, b + 2, b + 5, b + 1, b + 5, b + 4]))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tri, xy, tints)


## The wet carriageway and the far parapet, behind the traffic.
class Carriageway:
	extends Strip

	func _paint_plane() -> void:
		band(-5.1, -4.3, "2c3d7a", "26366f")
		band(-5.1, -4.75, "7f95d899", "7f95d830")
		band(-4.3, -1.5, "16204f", "1b2758")
		_flush()
		# The lamps shine on the wet asphalt, and the traffic lights a thin
		# haze over the deck.
		for i in LAMPS.size():
			if dark & 1 << i:
				continue
			var x: float = LAMPS[i]
			glow(V(x - 3., level(x) - 2.9), 6., Color(.78, .87, 1., .32), .3)
		for i in 20:
			var x := LEFT + i * 45.
			glow(V(x, level(x) - 5.), 36., Color(.6, .7, 1., .1), .28)


## The sky's flash on the wet road and the far parapet's rounded top,
## under the traffic; or, in front of everything, along the near parapet's.
class Sheen:
	extends Strip
	var near := false

	func _paint_plane() -> void:
		if near:
			band(-1.75, -1.3, Color(.88, .93, 1., .55), Color(.88, .93, 1., .1))
			return
		band(-4.3, -1.5, Color(.72, .8, 1., .34), Color(.72, .8, 1., .12))
		band(-5.1, -4.75, Color(.86, .92, 1., .5), Color(.86, .92, 1., .2))


## One carriageway of traffic, painted over two repeats of the span.
class Lane:
	extends Strip
	enum { CAR, WAGON, VAN, TRUCK, BUS, TAXI }
	const BODIES := ["10173a", "1c2140", "2b3150", "3d4462", "151b44", "262040"]
	# Taxis: the deep indigo of the newer cabs, black and a fleet's yellow.
	const CABS := ["1f2a5c", "121521", "b8932e"]
	var heading := -1.
	## Which truck in each repeat carries a lit advertising panel, or -1.
	var advert := -1
	## Where each advertising truck's panel starts and ends, for the tests.
	var panels: Array[Vector2] = []
	## Which truck in each repeat is a decorated art truck, or -1. It runs
	## only in the westbound lane, its cab leading.
	var art := -1
	## Which truck in each repeat is a car carrier, or -1, and where each
	## one's trailer starts and ends, for the tests.
	var carrier := -1
	var loads: Array[Vector2] = []
	## Whether the lane's buses run out of service, back to the depot, and
	## where each one's 回送 board stands, for the tests.
	var idle := false
	var boards: Array[Rect2] = []
	## Which truck in each repeat is a concrete mixer, or -1, and each
	## mixer's drum: where the middle of its head and of its mouth stand.
	var mixer := -1
	var drums: Array[Vector4] = []
	## Every headlamp on the lane's plane, and the road under it: x, y, road.
	var heads: Array[Vector3] = []
	## The drum's widest radius.
	const DRUM := 1.45
	## The new cars' paint: white, silver, red, blue, black and champagne.
	const CARGO := ["e9edf6", "b6c0d6", "c4304c", "2f5fb5", "1b2032", "d8cfb8"]
	## The art truck's marker lamps in the lane's space: where each one is,
	## its place along its row and which row, for the Chase plane.
	var bulbs: Array[Vector4] = []
	## Where each art truck's box starts and ends, for the tests.
	var murals: Array[Vector2] = []
	## Height of the wheels above the parapet foot.
	var wheels := .3
	var dim := 1.
	var seed := 0
	## Each gap's drop along the deck under the lane's headlamps: its rate
	## and where its first fall starts, two numbers a gap, kept once the
	## beams first ask (Beams.constants()).
	var gaps := PackedFloat64Array()
	var _glows := []
	var _cores := []
	## What was painted and where, in order, for the tests.
	var kinds: Array[int] = []
	var starts: Array[float] = []
	var lengths: Array[float] = []
	## How tall each kind stands above its wheels, roof lamp and all.
	const HEIGHTS := [3.1, 3.55, 3.1, 4.9, 4.3, 3.8]

	## Whether a vehicle stands at a point on the deck when the lane has
	## slid along it by a shift.
	func covers(at: Vector2, shift: float) -> bool:
		var x := at.x - shift
		for i in kinds.size():
			var start: float = starts[i]
			var length: float = lengths[i]
			if x < start or x > start + length:
				continue
			var base := level(start + length * .5) - wheels + shift * SLOPE
			if at.y <= base and at.y >= base - HEIGHTS[kinds[i]]:
				return true
		return false

	func _paint_plane() -> void:
		_glows.clear()
		_cores.clear()
		kinds.clear()
		starts.clear()
		lengths.clear()
		panels.clear()
		bulbs.clear()
		murals.clear()
		loads.clear()
		boards.clear()
		drums.clear()
		heads.clear()
		for copy in 2:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			var x := LEFT + copy * SPAN + rng.randf_range(6., 40.)
			var end := LEFT + (copy + 1) * SPAN - 14.
			var saloons := 0
			var trucks := 0
			while true:
				var roll := rng.randf()
				var kind := CAR if roll < .5 else WAGON if roll < .64 else VAN if roll < .76 else TRUCK if roll < .92 else BUS
				# Every third saloon is a taxi.
				if kind == CAR:
					kind = TAXI if saloons % 3 == 1 else CAR
					saloons += 1
				var length: float = [rng.randf_range(6.2, 7.6), 7., 5.6, rng.randf_range(12., 17.), 16.5, 6.8][kind]
				if x + length > end:
					break
				kinds.append(kind)
				starts.append(x)
				lengths.append(length)
				_vehicle(
					kind, x, length, rng, kind == TRUCK and trucks == advert, kind == TRUCK and trucks == art,
					kind == TRUCK and trucks == carrier, kind == TRUCK and trucks == mixer
				)
				if kind == TRUCK:
					trucks += 1
				x += length + rng.randf_range(15., 96.)
		# Bodies first, then every lamp's halo in one run of the texture,
		# then the bright cores.
		_flush()
		for each in _glows:
			glow(each[0], each[1], each[2], each[3])
		for each in _cores:
			lamp_core(each[0], each[1], each[2])

	func _vehicle(
		kind: int, x: float, length: float, rng: RandomNumberGenerator, lit_panel := false, decorated := false,
		loaded := false, mixing := false
	) -> void:
		var base := level(x + length * .5) - wheels
		var nose := x if heading < 0. else x + length
		var tail := x + length if heading < 0. else x
		var lit := Color(.62, .74, 1., .42 * dim)
		var lamp_h := 1.25
		match kind:
			CAR:
				var body := Color(BODIES[rng.randi() % BODIES.size()])
				box(_dim(body), x, base - 2.1, length, 2.1)
				var cab := x + length * (.32 if heading < 0. else .18)
				box(_dim(body.darkened(.3)), cab, base - 3.1, length * .5, 1.05)
				box(lit, cab + .25, base - 3.1, length * .5 - .5, .32)
				box(Color(.5, .62, .95, .3 * dim), x, base - 2.1, length, .3)
			WAGON:
				# A long, raked windscreen and a square hatch. Both lanes
				# share this profile, measured forward from the rear lamps.
				var paintwork := Color(BODIES[rng.randi() % BODIES.size()]).lerp(Color("7183ae"), .42)
				var sill := base - 2.
				var roof := base - 3.55
				var hatch := tail + heading * .26
				var pillar := tail + heading * 4.3
				box(_dim(paintwork), x, sill, length, 2.)
				p(_dim(Color("18234a")), [tail, sill, hatch, roof, pillar, roof, nose - heading, sill])
				box(lit, minf(hatch, pillar), roof + .21, absf(hatch - pillar), .72)
				for offset in [1.6, 3.2]:
					box(_dim(Color("131c43")), tail + heading * offset - .12, roof, .24, 1.1)
				l(_dim(Color("c9dcff")), [hatch, roof, pillar, roof], .23)
				l(lit, [pillar, roof, nose - heading, sill], .38)
				lamp_h = 1.5
			VAN:
				var body := Color("c9d0e4" if rng.randf() < .5 else "39406a")
				box(_dim(body.darkened(.45)), x, base - 3.1, length, 3.1)
				box(lit, x + .2, base - 3.1, length - .4, .34)
				var glass := x + (.4 if heading < 0. else length - 2.)
				box(Color(.46, .58, .9, .55 * dim), glass, base - 2.8, 1.6, .9)
				lamp_h = 1.3
			TRUCK:
				var cab_len := 3.
				var cab_x := x if heading < 0. else x + length - cab_len
				var box_x := x + cab_len + .35 if heading < 0. else x
				var box_len := length - cab_len - .35
				var side := Color("5a6da4") if rng.randf() < .6 else Color("8a6a5c")
				if decorated:
					_dekotora(cab_x, cab_len, box_x, box_len, base)
				else:
					box(_dim(Color("2f3d74")), cab_x, base - 3.7, cab_len, 3.7)
					var screen := cab_x + (.3 if heading < 0. else cab_len - 1.5)
					box(Color(.55, .68, 1., .5 * dim), screen, base - 3.4, 1.2, 1.)
				if lit_panel:
					_advert(box_x, base, box_len)
				elif loaded:
					_carrier(box_x, box_len, base)
				elif mixing:
					_mixer(box_x, box_len, base)
				elif not decorated:
					g(_dim(side.lightened(.12)), _dim(side.darkened(.35)), [box_x, base - 4.9, box_x + box_len, base - 4.9, box_x + box_len, base - .7, box_x, base - .7])
					box(Color(.72, .82, 1., .55 * dim), box_x, base - 4.9, box_len, .36)
				box(_dim(Color("141a3c")), box_x, base - .7, box_len, .7)
				# Side marker lamps along the sill, and clearance lamps at the
				# top corners: amber ahead, red behind.
				var count := floori(box_len / 2.6)
				for i in count:
					var u := box_x + .9 + i * (box_len - 1.8) / maxf(1., count - 1.)
					_cores.append([V(u, base - .95), Color(1., .7, .26, dim), .24])
					_glows.append([V(u, base - .95), 1.3, Color(1., .6, .2, .32 * dim), 1.])
				if mixing:
					# Amber on the cab's roof, red at the top of the ladder.
					var roof := cab_x + (.35 if heading < 0. else cab_len - .35)
					var ladder := box_x + box_len - .35 if heading < 0. else box_x + .35
					_cores.append([V(roof, base - 3.85), Color(1., .74, .3, dim), .26])
					_cores.append([V(ladder, base - 4.55), Color(1., .2, .24, dim), .26])
				elif not decorated:
					var top_front := box_x if heading < 0. else box_x + box_len
					var top_back := box_x + box_len if heading < 0. else box_x
					var top := base - (3.4 if loaded else 4.75)
					_cores.append([V(top_front + heading * .3, top), Color(1., .74, .3, dim), .26])
					_cores.append([V(top_back - heading * .3, top), Color(1., .2, .24, dim), .26])
				lamp_h = 1.5
			TAXI:
				# A saloon with its lamp on the roof, and the red vacancy sign
				# glowing behind the windscreen when it is free.
				var paint := Color(CABS[rng.randi() % CABS.size()])
				box(_dim(paint), x, base - 2.1, length, 2.1)
				var cab := x + length * (.3 if heading < 0. else .2)
				var roof_len := length * .5
				box(_dim(paint.darkened(.35)), cab, base - 3.1, roof_len, 1.05)
				box(lit, cab + .25, base - 3.1, roof_len - .5, .32)
				box(Color(.5, .62, .95, .3 * dim), x, base - 2.1, length, .3)
				var andon := V(cab + roof_len * .5, base - 3.45)
				box(_dim(Color("2a2a3a")), andon.x - .7, andon.y + .2, 1.4, .25)
				_cores.append([andon, Color(1., .93, .72, dim), .34])
				_glows.append([andon, 1.6, Color(1., .86, .55, .45 * dim), .55])
				if (int(x * 7.) % 3) != 0:
					var screen := V(cab + (.35 if heading < 0. else roof_len - .35), base - 2.55)
					_cores.append([screen, Color(1., .24, .2, dim), .2])
					_glows.append([screen, 1.1, Color(1., .2, .18, .5 * dim), 1.])
			BUS:
				box(_dim(Color("8a98c6")), x, base - 4.3, length, 4.3)
				box(lit, x, base - 4.3, length, .4)
				box(_dim(Color("3557a6")), x, base - 1.3, length, .55)
				if idle:
					_out_of_service(x, length, base)
				else:
					# A warm band of passenger windows with dark pillars.
					box(Color(1., .89, .68, .9 * dim), x + 1.3, base - 3.6, length - 2.6, 1.25)
					for i in range(1, 8):
						box(_dim(Color("6d7aa8")), x + 1.3 + i * (length - 2.6) / 8. - .15, base - 3.6, .3, 1.25)
					var sign_x := x + .4 if heading < 0. else x + length - 2.6
					box(Color(1., .55, .2, dim), sign_x, base - 4.05, 2.2, .42)
					_glows.append([V(x + length * .5, base - 3.), length * .7, Color(1., .8, .55, .22 * dim), .3])
				lamp_h = 1.4
		var head := V(nose - heading * .3, base - lamp_h)
		var rear := V(tail + heading * .3, base - lamp_h - .1)
		heads.append(Vector3(head.x, head.y, base))
		# Spray off the wheels hangs behind the vehicle, lit by the deck
		# lamps; heavy vehicles throw more of it.
		var heavy := kind == TRUCK or kind == BUS
		var mist := 4.2 + length * .42
		var behind := V(tail - heading * (2.4 + length * .12), base - 1.1)
		_glows.append([behind, mist, Color(.74, .8, .98, (.21 if heavy else .12) * dim), .42])
		# The tail lamps glow red through it.
		_glows.append([rear + V(-heading * 2.2, .5), 4.4, Color(1., .16, .22, .2 * dim), .55])
		# Each headlamp throws a short beam down the road ahead.
		_glows.append([head + V(heading * 7.2, .15), 9.5, Color(1., .96, .88, .42 * dim), .26])
		_glows.append([head, 2.7, Color(1., .97, .9, .95 * dim), 1.])
		_glows.append([rear, 3., Color(1., .1, .18, .78 * dim), 1.])
		# On the far lane the wet asphalt between the wheels and the near
		# parapet shows each lamp again, drawn out toward the viewer.
		if wheels > 1.:
			_glows.append([V(head.x, base + .9), 1.5, Color(1., .95, .85, .34 * dim), 2.6])
			_glows.append([V(rear.x, base + .9), 1.5, Color(1., .14, .2, .3 * dim), 2.6])
		_cores.append([head, Color(1., .99, .95, dim), .5])
		_cores.append([rear, Color(1., .3, .32, dim), .42])

	func _dim(c: Color) -> Color:
		return Color(c.darkened(1. - dim), c.a)

	# A bus running back to its depot: its saloon dark, the deck lamps in
	# its glass, one light over the driver, and 回送, out of service, in
	# amber dots on the board behind its door.
	func _out_of_service(x: float, length: float, base: float) -> void:
		var top := base - 3.6
		var bay := (length - 2.6) / 8.
		box(_dim(Color("1a2244")), x + 1.3, top, length - 2.6, 1.25)
		box(Color(.62, .74, 1., .26 * dim), x + 1.3, top, length - 2.6, .14)
		var first := x + 1.3 if heading < 0. else x + length - 1.3 - bay
		box(Color(1., .86, .62, .5 * dim), first, top, bay, 1.25)
		for i in range(1, 8):
			box(_dim(Color("6d7aa8")), x + 1.3 + i * bay - .15, top, .3, 1.25)
		var board := Rect2(first - heading * bay * 1.25 + (bay - 2.6) * .5, top + .2, 2.6, .85)
		boards.append(board)
		box(_dim(Color("0b0d18")), board.position.x, board.position.y, board.size.x, board.size.y)
		var amber := Color(1., .62, .16, dim)
		var cell := .62
		var from := V(board.get_center().x - cell - .11, board.get_center().y - cell * .5)
		for glyph in 2:
			for stroke: Rect2 in (KAI if glyph == 0 else SOU):
				box(amber, from.x + stroke.position.x * cell, from.y + stroke.position.y * cell, stroke.size.x * cell, stroke.size.y * cell)
			from.x += cell + .22
		_glows.append([board.get_center(), 2.4, Color(1., .58, .14, .3 * dim), .45])

	# 回 and 送 as LED strokes in a unit cell.
	const KAI: Array[Rect2] = [
		Rect2(0., 0., 1., .15), Rect2(0., .85, 1., .15), Rect2(0., 0., .15, 1.), Rect2(.85, 0., .15, 1.),
		Rect2(.3, .3, .4, .13), Rect2(.3, .57, .4, .13), Rect2(.3, .3, .13, .4), Rect2(.57, .3, .13, .4),
	]
	const SOU: Array[Rect2] = [
		Rect2(.02, .04, .16, .14), Rect2(0., .34, .22, .12), Rect2(.1, .34, .12, .44), Rect2(.12, .84, .88, .14),
		Rect2(.42, 0., .12, .14), Rect2(.78, 0., .12, .14), Rect2(.34, .18, .62, .12), Rect2(.28, .44, .72, .12),
		Rect2(.6, .18, .12, .4), Rect2(.38, .56, .2, .14), Rect2(.3, .68, .14, .12), Rect2(.72, .56, .2, .2),
	]

	## How wide a mixer's drum is at a point along it, from its head (0) to
	## its mouth (1), as a share of its widest: a domed head, then a long
	## cone to the mouth.
	static func girth(u: float) -> float:
		u = clampf(u, 0., 1.)
		if u < .32:
			return .58 + .42 * sin(u / .32 * PI * .5)
		return 1. - .6 * pow((u - .32) / .68, 1.2)

	## A point on the near face of a drum: along it, from its head (0) to
	## its mouth (1), and round it, from its underside (-1) to its top (1).
	static func on_drum(drum: Vector4, u: float, round: float) -> Vector2:
		var head := Vector2(drum.x, drum.y)
		var mouth := Vector2(drum.z, drum.w)
		var up := (mouth - head).orthogonal().normalized()
		if up.y > 0.:
			up = -up
		return head.lerp(mouth, u) + up * DRUM * girth(u) * round

	# A concrete mixer: its drum tilted up from a pedestal behind the cab to
	# its mouth over the rear wheels, where it rides on rollers under a
	# hopper, with the chute below and a ladder up the back. The water tank
	# sits under the drum's head. The drum is painted plain, lit from the
	# deck lamps above; its stripes turn on the Mixer plane.
	func _mixer(x: float, length: float, base: float) -> void:
		var forward := heading > 0.
		var head := V(x + length - .35 if forward else x + .35, base - 2.3)
		var mouth := V(x + 1.45 if forward else x + length - 1.45, base - 3.65)
		var drum := Vector4(head.x, head.y, mouth.x, mouth.y)
		drums.append(drum)
		var steel := _dim(Color("39436a"))
		var back := -heading
		# The water tank and the pedestal under the head.
		var tank := head.x + back * 2.2
		box(_dim(Color("5d6a96")), minf(tank, head.x + back * .4), base - 1.75, 1.8, 1.05)
		box(Color(.7, .8, 1., .3 * dim), minf(tank, head.x + back * .4), base - 1.75, 1.8, .2)
		var foot := head.x + back * .9
		p(steel, [foot - .7, base - .7, foot + .7, base - .7, foot + .45, base - 1.7, foot - .45, base - 1.7])
		# The rear frame rising to the rollers under the mouth.
		var under := on_drum(drum, .9, -1.)
		for leg in [-.75, .75]:
			l(steel, [under.x + leg, base - .7, under.x + leg * .3, under.y + .15], .32)
		box(steel, under.x - .8, base - 1.25, 1.6, .22)
		for roller in [-.45, .45]:
			dot(_dim(Color("1d2440")), under.x + roller, under.y + .12, .3)
		# The drum: three bands round it, darkest underneath, catching the
		# deck lamps above its middle.
		var rows := [-1., -.25, .5, 1.]
		var tones := [Color("66718f"), Color("a2abc6"), Color("d5dcec"), Color("b9c1d8")]
		var steps := 12
		for r in 3:
			for i in steps:
				var u0 := float(i) / steps
				var u1 := float(i + 1) / steps
				var quad := PackedVector2Array([
					on_drum(drum, u0, rows[r]), on_drum(drum, u1, rows[r]),
					on_drum(drum, u1, rows[r + 1]), on_drum(drum, u0, rows[r + 1]),
				])
				var low: Color = _dim(tones[r])
				var high: Color = _dim(tones[r + 1])
				shade_shape(quad, PackedColorArray([low, low, high, high]))
		# The domed head, and the collar round the mouth.
		var cap := PackedVector2Array()
		var axis := (mouth - head).normalized()
		var up := axis.orthogonal()
		if up.y > 0.:
			up = -up
		for i in 9:
			var angle := lerpf(-PI * .5, PI * .5, i / 8.)
			cap.append(head + up * DRUM * girth(0.) * sin(angle) - axis * .42 * cos(angle))
		fill_shape(cap, _dim(Color("a3adc9")))
		var crown := on_drum(drum, 0., 1.)
		var brow := on_drum(drum, 0., -.2)
		l(_dim(Color("d9e0f0")), [crown.x, crown.y, brow.x, brow.y], .18)
		var rim_top := on_drum(drum, 1., 1.06)
		var rim_foot := on_drum(drum, 1., -1.06)
		l(steel, [rim_top.x, rim_top.y, rim_foot.x, rim_foot.y], .42)
		# The hopper over the mouth and the chute below it, falling back.
		var lip := on_drum(drum, 1., 1.)
		p(steel, [lip.x - .4, lip.y + .05, lip.x + .4, lip.y + .05, lip.x + .85, base - 4.85, lip.x - .85, base - 4.85])
		box(Color(.7, .8, 1., .35 * dim), lip.x - .85, base - 4.85, 1.7, .16)
		var spout := on_drum(drum, 1., -.6)
		l(steel, [spout.x, spout.y, spout.x + back * 1.25, base - 2.05], .36)
		l(_dim(Color("8590b4")), [spout.x, spout.y - .17, spout.x + back * 1.25, base - 2.22], .12)
		# The ladder up the back.
		var rail := mouth.x + back * 1.1
		for side in [-.2, .2]:
			l(steel, [rail + side, base - .7, rail + side, base - 4.5], .1)
		for i in 6:
			var y := base - 1.1 - i * .6
			l(steel, [rail - .2, y, rail + .2, y], .08)

	# A car carrier's open trailer: two decks on slim posts, each loaded nose
	# to tail with new cars in mixed paint, lit by the deck lamps. The paint
	# is chosen by place, so the traffic's sequence is unchanged.
	func _carrier(x: float, length: float, base: float) -> void:
		loads.append(Vector2(x, x + length))
		var frame := _dim(Color("3b4566"))
		var lower := base - .95
		var upper := base - 3.25
		box(frame, x, upper, length, .3)
		box(frame, x, lower, length, .25)
		var posts := maxi(2, floori(length / 3.3) + 1)
		for i in posts:
			box(frame, x + i * (length - .3) / float(posts - 1), upper, .3, lower - upper)
		var slots := maxi(1, floori((length - .4) / 3.7))
		var pitch := (length - .4) / slots
		for deck in 2:
			var floor_y := lower if deck == 0 else upper
			for i in slots:
				var paint := Color(CARGO[(i * 3 + deck * 5 + int(absf(x))) % CARGO.size()])
				_cargo(x + .2 + i * pitch + (pitch - 3.3) * .5, floor_y, paint)

	# One new car on a deck: a low body, its glasshouse catching the deck
	# lamps, and dark wheels.
	func _cargo(x: float, floor_y: float, paint: Color) -> void:
		var body := floor_y - .95
		box(_dim(paint.darkened(.25)), x, body, 3.3, .8)
		box(Color(paint.lightened(.3), .5 * dim), x, body, 3.3, .2)
		p(_dim(paint.darkened(.45)), [x + .55, body, x + 1.05, body - .55, x + 2.35, body - .55, x + 2.85, body])
		box(Color(.62, .74, 1., .38 * dim), x + 1.1, body - .48, 1.2, .3)
		for wheel in [x + .7, x + 2.6]:
			dot(_dim(Color("0b0e1c")), wheel, floor_y - .18, .3)

	# An advertising truck's box: a lit panel with the soda from the video
	# screen, its can on a hot magenta to orange sweep, its name and a line
	# of copy, framed in light. It glows into the spray round it.
	func _advert(x: float, base: float, length: float) -> void:
		var top := base - 4.9
		var bottom := base - .7
		panels.append(Vector2(x, x + length))
		var hot := Color("ff3d8b")
		var warm := Color("ff9a3d")
		shade_shape(
			PackedVector2Array([V(x, top), V(x + length, top), V(x + length, bottom), V(x, bottom)]),
			PackedColorArray([hot, warm, warm, hot])
		)
		box("ffd0e4", x, top, length, .24)
		box("ffd0e4", x, top, .24, bottom - top)
		box("ffd0e4", x + length - .24, top, .24, bottom - top)
		# Sparkles over the sweep, as on the screen.
		for i in 5:
			var at := V(x + length * (.12 + .17 * i), top + .9 + fposmod(i * 1.37, 1.6))
			dot(Color(1., 1., 1., .45), at.x, at.y, .16 + fposmod(i * .23, .14))
		var can := x + length * .7
		box("f1f5fc", can, top + .55, 1.25, 2.6)
		box("c7d2ea", can, top + .55, 1.25, .3)
		box("e8264d", can, top + 1.35, 1.25, .85)
		box("ffd84a", can + .32, top + 1.5, .6, .55)
		box("ffffffa0", can + .2, top + .9, .22, 2.)
		box("ffffff", x + .9, top + .75, length * .42, .62)
		box("8c1446", x + .9, top + 1.37, length * .42, .12)
		box("ffffffc8", x + .9, top + 1.85, length * .28, .42)
		_glows.append([V(x + length * .5, base - 2.8), length * .72, Color(1., .38, .6, .32 * dim), .42])
		_glows.append([V(x + length * .5, base - 2.8), length * .4, Color(1., .5, .55, .22 * dim), .7])

	# The art truck, a dekotora, cab leading west: lacquered red under a
	# chrome visor, its lit name board on the roof and chrome stacks
	# behind, and a box painted with a great wave under the moon in a
	# chrome frame. Its marker lamps go to the Chase plane.
	func _dekotora(cab_x: float, cab_len: float, x: float, length: float, base: float) -> void:
		murals.append(Vector2(x, x + length))
		var top := base - 4.9
		var bottom := base - .7
		g("1d2d78", "0b1438", [x, top, x + length, top, x + length, bottom, x, bottom])
		# The moon in its halo with a band of cloud across it.
		var moon := V(x + length * .7, base - 3.5)
		glow(moon, 2.4, Color(1., .86, .5, .42))
		dot("ffe7a1", moon.x, moon.y, .95)
		dot("fff6d8", moon.x - .28, moon.y - .26, .42)
		box("1d2d78", moon.x - 1.55, moon.y + .22, 2.5, .24)
		box("24358a", moon.x - .35, moon.y - .5, 1.9, .18)
		# Petals drift across the sky.
		for i in 7:
			var at := V(x + .7 + fposmod(i * 2.37, length * .5), top + .65 + fposmod(i * 1.21, 1.6))
			dot("ffb8d8", at.x, at.y, .06 + fposmod(i * .05, .06))
		# A great wave rolls along the foot, its crest curling over in foam.
		var crest := PackedVector2Array()
		for i in 25:
			var u := length * i / 24.
			crest.append(V(x + u, base - 2.3 - .42 * sin(u * 1.35) - .22 * sin(u * 3.1 + 1.)))
		var swell := crest.duplicate()
		swell.append(V(x + length, bottom))
		swell.append(V(x, bottom))
		fill_shape(swell, Color("2b66c0"))
		stroke(crest, Color("e9f4ff"), .2)
		for i in 3:
			var curl := V(x + length * (.16 + .31 * i), base - 2.92 + .08 * i)
			var claw := PackedVector2Array()
			for j in 10:
				claw.append(curl + Vector2.from_angle(-PI * .5 + PI * 1.3 * j / 9.) * (.42 - .016 * j))
			stroke(claw, Color("f4faff"), .15)
			dot("f4faff", claw[claw.size() - 1].x, claw[claw.size() - 1].y, .1)
		# The chrome frame and the belt that carries the sill lamps.
		box("e6eeff", x, top, length, .18)
		box("98a8cc", x, top + .18, length, .08)
		box("e6eeff", x, top, .16, bottom - top)
		box("e6eeff", x + length - .16, top, .16, bottom - top)
		box("dfe7f7", x, base - 1.8, length, .22)
		# The cab: lacquer, a gold pinstripe, the windscreen and the visor.
		g("b32a4e", "4f0b1f", [cab_x, base - 3.7, cab_x + cab_len, base - 3.7, cab_x + cab_len, bottom, cab_x, bottom])
		box("f3d27a", cab_x, base - 2.25, cab_len, .14)
		box(Color(.55, .68, 1., .5), cab_x + .3, base - 3.4, 1.2, 1.)
		p("c9d6f0", [cab_x - .6, base - 3.98, cab_x + 2.3, base - 3.98, cab_x + 2.3, base - 3.72, cab_x - .3, base - 3.58])
		box("ffffff", cab_x - .6, base - 3.98, 2.9, .07)
		# The name board, lit amber with dark strokes for its characters.
		box("2a160c", cab_x + .45, base - 4.95, 2.2, 1.)
		box("ffb840", cab_x + .55, base - 4.85, 2., .8)
		for i in 3:
			box("7a2c0c", cab_x + .78 + i * .6, base - 4.75, .13, .6)
			box("7a2c0c", cab_x + .67 + i * .6, base - 4.52, .35, .1)
		_glows.append([V(cab_x + 1.55, base - 4.45), 2.6, Color(1., .72, .3, .4), .55])
		# Chrome stacks rise behind the cab.
		for i in 2:
			var stack := cab_x + cab_len - .52 + i * .28
			box("9fb0d0", stack, base - 5.9 + i * .25, .2, 2.3)
			box("f2f6ff", stack + .04, base - 5.9 + i * .25, .06, 2.3)
		# Marker lamps: a row along the roof edge, a row on the belt, a
		# column down the tail, a row under the visor and three over the
		# name board.
		var n := floori(length / .8)
		for i in n:
			bulbs.append(Vector4(x + .3 + i * (length - .6) / (n - 1), top - .02, i, Chase.TOP))
		var m := floori(length / 1.05)
		for i in m:
			bulbs.append(Vector4(x + .45 + i * (length - .9) / (m - 1), base - 1.69, i, Chase.SILL))
		for i in 4:
			bulbs.append(Vector4(x + length - .34, base - 4.35 + i * .7, i, Chase.TAIL))
		for i in 5:
			bulbs.append(Vector4(cab_x - .35 + i * .6, base - 3.62, i, Chase.VISOR))
		for i in 3:
			bulbs.append(Vector4(cab_x + .9 + i * .6, base - 5.02, i, Chase.CROWN))
		# Their light hangs in the spray round the truck.
		_glows.append([V(x + length * .5, base - 2.6), length * .8, Color(.9, .55, 1., .2), .45])
		_glows.append([V(cab_x + cab_len * .5, base - 3.2), 4.2, Color(1., .66, .3, .2), .6])


## The art truck's marker lamps, on their own plane riding the westbound
## lane so the lane stays painted once. The roof row's colours flow back
## from the cab to the tail, the belt's lamps wig-wag amber and green, the
## tail column burns red, the visor amber and the name board's crown
## green. With reduced flashes every lamp holds a steady glow.
class Chase:
	extends "res://src/ink.gd"
	enum { TOP, SILL, TAIL, VISOR, CROWN }
	const COLOURS := [Color(1., .7, .24), Color(.36, 1., .52), Color(1., .34, .64), Color(.38, .7, 1.)]
	## Colour steps a second along the roof row.
	const FLOW := 2.6
	## Seconds between the belt's swaps.
	const SWAP := .45
	var lane: Lane = null
	var road: Node2D = null
	var _t := 0.
	var _reduced := false
	var _from := 0.
	var _to := 0.

	## Light the lamps for a time; only those over the stretch of deck in
	## sight draw, and with none there nothing redraws.
	func present(t: float, reduced: bool, shift: float, span := Vector2(LEFT - 60., RIGHT + 60.)) -> void:
		_t = t
		_reduced = reduced
		_from = span.x - 2. - shift
		_to = span.y + 2. - shift
		if wants():
			queue_redraw()

	## Whether any of the truck's lamps is over the stretch of deck in
	## sight.
	func wants() -> bool:
		if lane == null:
			return false
		for bulb in lane.bulbs:
			if bulb.x >= _from and bulb.x <= _to:
				return true
		return false

	## A lamp's colour at a time, with its brightness in the alpha.
	static func shine(t: float, bulb: Vector4, reduced := false) -> Color:
		var k := int(bulb.z)
		match int(bulb.w):
			TOP:
				var step := k if reduced else k - floori(t * FLOW)
				return COLOURS[posmod(step, COLOURS.size())]
			SILL:
				var colour: Color = COLOURS[k % 2]
				if reduced:
					return Color(colour, .8)
				return Color(colour, 1. if posmod(k + floori(t / SWAP), 2) == 0 else .22)
			TAIL:
				return Color(1., .2, .22)
			VISOR:
				return COLOURS[0]
		return COLOURS[1]

	## The lamps' glows, then their hot cores stamped from one soft disc:
	## the light adds, so the cores can follow all the glows and each kind
	## batches into a single draw.
	func _draw() -> void:
		if lane == null:
			return
		if road:
			var span: Vector2 = road.sight()
			_from = span.x - 2. - lane.position.x
			_to = span.y + 2. - lane.position.x
		var cores := PackedVector2Array()
		var tints := PackedColorArray()
		for bulb in lane.bulbs:
			if bulb.x < _from or bulb.x > _to:
				continue
			var c := shine(_t, bulb, _reduced)
			var at := Vector2(bulb.x, bulb.y)
			glow(at, 1.05, Color(c, .62 * c.a))
			cores.append(at)
			tints.append(Color(c.lightened(.25), c.a))
		var ext := Vector2.ONE * (.14 + .5 / maxf(get_global_transform_with_canvas().get_scale().x, .01)) * (32. / 31.)
		for i in cores.size():
			draw_texture_rect(Splashes.BEAD, Rect2(cores[i] - ext, ext * 2.), false, tints[i])


## The mixers' drums turning as they go: the spiral fins' stripes wind
## along each drum like a barber's pole, bending round its curve, lighter
## on top under the deck lamps. Drawn in the far lane's space over its
## paint; only a drum over the deck in view draws.
class Mixer:
	extends "res://src/ink.gd"
	## Turns a second, how far along the drum a stripe winds in a turn and
	## how much of that the stripe covers.
	const TURN := .22
	const PITCH := 3.3
	const WIDTH := .34
	const STRIPE := Color("2453b8")
	const STEPS := 10
	var lane: Lane = null
	var road: Node2D = null
	var _t := 0.
	var _from := 0.
	var _to := 0.
	var _shown := false
	## Which drums were in sight, the time and the lane's brightness the
	## stripes last drew at, and how many pixels on screen a unit was then.
	var _seen := 0
	var _drawn := -INF
	var _dim := 1.
	var _scale := 1.

	func present(t: float, shift: float, span := Vector2(LEFT - 60., RIGHT + 60.)) -> void:
		_t = t
		_from = span.x - 2. - shift
		_to = span.y + 2. - shift
		var seen := 0
		if lane != null:
			for i in lane.drums.size():
				var drum: Vector4 = lane.drums[i]
				if maxf(drum.x, drum.z) >= _from and minf(drum.x, drum.z) <= _to:
					seen |= 1 << i
		_shown = seen != 0
		if stale(t, seen):
			_seen = seen
			queue_redraw()

	## Whether the stripes want drawing again at a time, with these drums in
	## sight. They creep along a drum by little more than a pixel a second on
	## the wide view, so only once they have crept a quarter of a pixel on
	## screen, when a drum comes into sight or goes, or when the lane dims.
	func stale(t: float, seen: int) -> bool:
		if seen != _seen:
			return true
		return seen != 0 and (absf(t - _drawn) * TURN * PITCH * _scale >= .25 or lane.dim != _dim)

	static func stripes(drum: Vector4, t: float, dim := 1.) -> Array:
		var head := Vector2(drum.x, drum.y)
		var mouth := Vector2(drum.z, drum.w)
		var step := PITCH / head.distance_to(mouth)
		var half := WIDTH * step * .5
		var turned := fposmod(t * TURN, 1.) * step
		var bands := []
		var k := -1
		while k * step - turned - half - step * .25 < 1.:
			var centre := k * step - turned
			k += 1
			# Where the stripe runs off the head or the mouth, it ends in a
			# point on the rim.
			var angles: Array[float] = []
			for i in STEPS + 1:
				angles.append(lerpf(-PI * .5, PI * .5, float(i) / STEPS))
			for rim in [-(centre + half), 1. - (centre - half)]:
				var angle: float = TAU * rim / step
				if absf(angle) < PI * .5:
					angles.append(angle)
			angles.sort()
			var near_edge := PackedVector2Array()
			var far_edge := PackedVector2Array()
			var near_light := PackedColorArray()
			var far_light := PackedColorArray()
			var tips := PackedVector2Array()
			var tip_light := PackedColorArray()
			for angle in angles:
				var wind := centre + step * angle / TAU
				var a := maxf(wind - half, 0.)
				var b := minf(wind + half, 1.)
				var round := sin(angle)
				var light := Color(STRIPE * (lerpf(.5, 1.12, (round + 1.) * .5) * dim), 1.)
				if b - a > .0005:
					near_edge.append(Lane.on_drum(drum, a, round))
					far_edge.append(Lane.on_drum(drum, b, round))
					near_light.append(light)
					far_light.append(light)
				elif absf(b - a) <= .0005:
					tips.append(Lane.on_drum(drum, a, round))
					tip_light.append(light)
			if near_edge.size() < 2:
				continue
			var outline := PackedVector2Array()
			var lights := PackedColorArray()
			# A tip before the first full step starts the outline; one after
			# the last ends the near edge.
			for i in tips.size():
				if tips[i].distance_to(near_edge[0]) < tips[i].distance_to(near_edge[-1]):
					outline.append(tips[i])
					lights.append(tip_light[i])
			outline.append_array(near_edge)
			lights.append_array(near_light)
			for i in tips.size():
				if tips[i].distance_to(near_edge[0]) >= tips[i].distance_to(near_edge[-1]):
					outline.append(tips[i])
					lights.append(tip_light[i])
			far_edge.reverse()
			far_light.reverse()
			outline.append_array(far_edge)
			lights.append_array(far_light)
			bands.append([outline, lights])
		return bands

	func _draw() -> void:
		if lane == null:
			return
		_drawn = _t
		_dim = lane.dim
		_scale = get_global_transform_with_canvas().get_scale().x
		if road:
			var span: Vector2 = road.sight()
			_from = span.x - 2. - lane.position.x
			_to = span.y + 2. - lane.position.x
		for drum in lane.drums:
			if maxf(drum.x, drum.z) < _from or minf(drum.x, drum.z) > _to:
				continue
			for band in stripes(drum, _t, lane.dim):
				draw_polygon(band[0], band[1])


## Rain falling through each headlamp's beam. The drops keep their places
## over the road, so as a vehicle drives on its beam sweeps over them and
## each one catches the light as a short streak while the beam is on it:
## brightest close to the lamp and in the beam's heart, slanted with the
## street's rain and leaning further in a gust. Each fall takes a new line.
## The plane rides its lane, so a nearer vehicle hides the rain in a
## further lane's beams. With reduced flashes the slant holds steady.
class Beams:
	extends "res://src/ink.gd"
	## How far ahead of its lamp a beam lights the rain, the gap between
	## drops along the road, how high above the lamp they start and how
	## fast they fall.
	const REACH := 11.
	const GAP := .34
	const ABOVE := 3.4
	const SPEED := 13.
	const STREAK := 1.3
	const TINT := Color(1., .97, .9)
	## How far above and below a lamp's height every beam's light reaches,
	## over its whole length: cone() gives -.85 and 2.39 at its far end.
	const HIGH := -.86
	const LOW := 2.4
	## The first gap along the deck whose drop's constants are kept, and how
	## many are, enough for any beam over the deck and either side of it.
	const FIRST := -1300
	const GAPS := 3300
	var lane: Lane = null
	var road: Node2D = null
	var _t := 0.
	var _shift := 0.
	var _reduced := false

	## The time, whether flashes are reduced, how far the lane has slid and
	## the stretch of deck in sight: with no lamp's beam in it there is
	## nothing to redraw.
	func present(t: float, reduced: bool, shift: float, span := Vector2(LEFT, RIGHT)) -> void:
		_t = t
		_shift = shift
		_reduced = reduced
		if wants(span):
			queue_redraw()

	## Whether any of the lane's beams lights rain over a stretch of deck,
	## the streaks leaning a little past the beam's reach.
	func wants(span: Vector2) -> bool:
		if lane == null:
			return false
		var wider := span + Vector2(-3., 3.)
		for head in lane.heads:
			if seen(head.x + _shift, wider):
				return true
		return false

	## Whether a beam from a lamp at a place along the deck lights any rain
	## over a stretch of it.
	static func seen(at: float, span: Vector2) -> bool:
		return at + REACH >= span.x and at - REACH <= span.y

	## The beam's heart a distance ahead of its lamp, below the lamp's
	## height, and half its depth there.
	static func cone(ahead: float) -> Vector2:
		return Vector2(.07 * ahead, .3 + .12 * ahead)

	## Every lit drop at a time on a lane slid along the deck by a shift:
	## where its streak starts and ends on the lane's plane, how bright it
	## is, the drop's place along the deck and the gap it falls through.
	## Only beams lighting rain over a stretch of deck count.
	static func drops(lane: Lane, t: float, shift: float, reduced := false, span := Vector2(LEFT, RIGHT)) -> Array:
		var lit := []
		if lane == null:
			return lit
		var forward := lane.heading
		for head in lane.heads:
			var at := head.x + shift
			if not seen(at, span):
				continue
			var slant := Glints.lean(t, ORIGIN.x + SIZE * at, reduced)
			var streak := Vector2(slant, 1.).normalized() * STREAK
			var top := head.y - ABOVE
			var depth := head.z - top
			var a := at + forward * .3
			var b := at + forward * REACH
			for n in range(ceili(minf(a, b) / GAP) - 2, floori(maxf(a, b) / GAP) + 3):
				# Each gap along the deck has its own drop, fixed to the road
				# rather than the vehicle.
				var key := n * 3.71 + lane.seed * .013
				var period := depth / SPEED * (.85 + .3 * Sparks.hashed(key + 4.1))
				var run := t / period + Sparks.hashed(key + 1.3)
				var phase := run - floorf(run)
				var fall := phase * depth
				var x := (n + Sparks.hashed(key + floorf(run) * 2.9) - .5) * GAP + slant * fall
				var ahead := (x - at) * forward
				if ahead < .3 or ahead > REACH:
					continue
				var shape := cone(ahead)
				var off := (top + fall - head.y - shape.x) / shape.y
				if absf(off) >= 1.:
					continue
				var light := (1. - off * off) / (1. + ahead * ahead / 40.) * lane.dim
				light *= smoothstep(0., .06, phase) * (1. - smoothstep(.92, 1., phase))
				if light < .04:
					continue
				var end := Vector2(x - shift, top + fall)
				lit.append([end - streak, end, light, x, n])
		return lit

	## Each gap's rate and where its first fall starts, as drops() works
	## them out, two numbers a gap from FIRST. They are fixed for the stage,
	## so the lane keeps them.
	static func constants(of: Lane) -> PackedFloat64Array:
		if of.gaps.is_empty():
			var kept := PackedFloat64Array()
			kept.resize(GAPS * 2)
			for i in GAPS:
				var key := (FIRST + i) * 3.71 + of.seed * .013
				kept[i * 2] = .85 + .3 * Sparks.hashed(key + 4.1)
				kept[i * 2 + 1] = Sparks.hashed(key + 1.3)
			of.gaps = kept
		return of.gaps

	## The streaks drops() lights, five numbers each: where the streak starts
	## and ends on the lane's plane and how bright it is. The same sums in
	## the same order, with each gap's constants kept and the drops falling
	## above or below every beam skipped before they are placed.
	static func streaks(of: Lane, t: float, shift: float, reduced := false, span := Vector2(LEFT, RIGHT)) -> PackedFloat32Array:
		var out := PackedFloat32Array()
		if of == null:
			return out
		var kept := constants(of)
		var forward := of.heading
		var salt := of.seed * .013
		for head in of.heads:
			var at := head.x + shift
			if not seen(at, span):
				continue
			var slant := Glints.lean(t, ORIGIN.x + SIZE * at, reduced)
			var streak := Vector2(slant, 1.).normalized() * STREAK
			var top := head.y - ABOVE
			var depth := head.z - top
			var a := at + forward * .3
			var b := at + forward * REACH
			for n in range(ceili(minf(a, b) / GAP) - 2, floori(maxf(a, b) / GAP) + 3):
				var key := n * 3.71 + salt
				var i := n - FIRST
				var rate: float
				var start: float
				if i >= 0 and i < GAPS:
					rate = kept[i * 2]
					start = kept[i * 2 + 1]
				else:
					rate = .85 + .3 * Sparks.hashed(key + 4.1)
					start = Sparks.hashed(key + 1.3)
				var period := depth / SPEED * rate
				var run := t / period + start
				var cycle := floorf(run)
				var phase := run - cycle
				var fall := phase * depth
				var below := top + fall - head.y
				if below <= HIGH or below >= LOW:
					continue
				var x := (n + fposmod(sin((key + cycle * 2.9) * 12.9898 + 78.233) * 43758.5453, 1.) - .5) * GAP + slant * fall
				var ahead := (x - at) * forward
				if ahead < .3 or ahead > REACH:
					continue
				var shape := Vector2(.07 * ahead, .3 + .12 * ahead)
				var off := (below - shape.x) / shape.y
				if absf(off) >= 1.:
					continue
				var light := (1. - off * off) / (1. + ahead * ahead / 40.) * of.dim
				light *= smoothstep(0., .06, phase) * (1. - smoothstep(.92, 1., phase))
				if light < .04:
					continue
				var end := Vector2(x - shift, top + fall)
				var from := end - streak
				out.append(from.x)
				out.append(from.y)
				out.append(end.x)
				out.append(end.y)
				out.append(light)
		return out

	func _draw() -> void:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		# The streaks lean a little past the beam's reach.
		var span: Vector2 = road.sight() + Vector2(-3., 3.) if road else Vector2(LEFT, RIGHT)
		var each := streaks(lane, _t, _shift, _reduced, span)
		for k in range(0, each.size(), 5):
			var from := Vector2(each[k], each[k + 1])
			var to := Vector2(each[k + 2], each[k + 3])
			var light: float = each[k + 4]
			# Bright at the drop, dimmer up its trail.
			var mid := from.lerp(to, .5)
			points.append(from)
			points.append(mid)
			colors.append(Color(TINT, .4 * light))
			points.append(mid)
			points.append(to)
			colors.append(Color(TINT, light))
		if not points.is_empty():
			draw_multiline_colors(points, colors, .16, true)


## The near parapet, deck fascia and piers, the lamp standards and a sign
## gantry, all in front of the traffic.
class Parapet:
	extends Strip
	## Holes punched in the sign, each ringed with bare metal.
	var holes: Array[Vector2] = []

	func _paint_plane() -> void:
		for x: float in PIERS:
			var top := level(x) + 4.3
			g("1a2660", "26387a", [x - 2.3, top, x + 2.3, top, x + 2.3, FOOT, x - 2.3, FOOT])
			box("3e5aa880", x + 1.55, top, .6, FOOT - top)
			box("1f2b69", x - 3.7, top, 7.4, 1.8)
		band(0., 4.4, "28397e", "17235a")
		band(3.9, 4.4, "4b66b48c", "4b66b48c")
		# Scuppers under the fascia, where the deck's water pours out.
		for x: float in Runoff.SPOUTS:
			var under := level(x) + 4.3
			box("10183f", x - .34, under, .68, Runoff.LIP - 4.3)
			box("5d78c08c", x - .34, under, .16, Runoff.LIP - 4.3)
		band(-1.75, 0., "34477f", "293a72")
		band(-1.75, -1.35, "93aae8aa", "93aae860")
		# Parapet panels, and an expansion joint over every pier.
		for i in 79:
			var x := LEFT + 2. + i * 11.
			box("24336a", x, level(x) - 1.75, .28, 1.75)
		for x: float in PIERS:
			box("121b48", x - .2, level(x), .4, 4.4)
		for i in LAMPS.size():
			var x: float = LAMPS[i]
			var foot := level(x) - 1.75
			l("2a3a74", [x, foot, x, foot - 11.2], .58)
			l("2a3a74", [x + .2, foot - 11.2, x - 3.1, foot - 11.7], .46)
			# A lamp put out keeps its broken, dark lantern.
			box("39456e" if dark & 1 << i else "dde9ff", x - 3.95, foot - 12., 1.6, .55)
		_gantry(GANTRY)
		for each in holes:
			# Bare metal where the paint flaked off round the hole, with a
			# chip or two torn out of the rim.
			dot(Color("bccbc5", .9), each.x, each.y, .25)
			for k in 2:
				var chip := Vector2.from_angle(TAU * Sparks.hashed(each.x * 3.1 + each.y * 1.7 + k * 4.3))
				dot(Color("bccbc5", .75), each.x + chip.x * .27, each.y + chip.y * .27, .08)
			dot("040b08", each.x + .02, each.y + .02, .15)
		_flush()
		for i in LAMPS.size():
			if dark & 1 << i:
				continue
			var x: float = LAMPS[i]
			var head := V(x - 3.15, level(x) - 1.75 - 11.6)
			glow(head, 5.2, Color(.86, .93, 1., .75))
			glow(head + V(0., 8.5), 11., Color(.7, .82, 1., .17), .55)
		glow(V(GANTRY, level(GANTRY) - 12.), 13., Color(.82, .94, .86, .22), .6)
		# Delineators along the parapet pick up the lamps.
		for i in 96:
			var x := LEFT + 4. + i * 9.
			lamp_core(V(x, level(x) - 1.55), Color(1., .86, .64, .42), .2)

	# A green direction sign over the carriageway, lit from its walkway.
	func _gantry(x: float) -> void:
		var foot := level(x) - 1.75
		for side: float in [-1., 1.]:
			l("2a3a74", [x + side * 9., foot, x + side * 9., foot - 14.2], .7)
		box("2c3c76", x - 9.6, foot - 14.6, 19.2, .9)
		box("34478a", x - 9.6, foot - 13.75, 19.2, .35)
		g("1f7451", "145a3d", [x - 7., foot - 13.4, x + 7., foot - 13.4, x + 7., foot - 8.2, x - 7., foot - 8.2])
		box("d3e2e0d8", x - 7., foot - 13.4, 14., .3)
		box("d3e2e0d8", x - 7., foot - 8.5, 14., .3)
		box("d3e2e0d8", x - 7., foot - 13.4, .3, 5.2)
		box("d3e2e0d8", x + 6.7, foot - 13.4, .3, 5.2)
		# Two lines of place names and a route shield, too far to read.
		for i in 4:
			box("e6eeeab8", x - 5.6 + i * 2.1, foot - 12.4, 1.5, .55)
		for i in 3:
			box("e6eeeab8", x - 5.6 + i * 2.3, foot - 10.8, 1.7, .55)
		box("2a6fd0", x + 3.2, foot - 12.5, 2.6, 1.9)
		box("f1f6f0", x + 3.75, foot - 11.95, 1.5, .3)
		l("f1f6f0", [x + 3.4, foot - 9.6, x + 5.9, foot - 9.6], .4)
		box("f2f5ff", x - 4., foot - 14.05, 1.1, .4)
		box("f2f5ff", x + 2.9, foot - 14.05, 1.1, .4)
