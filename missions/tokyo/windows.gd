extends Node2D
## Life in the towers' rooms behind the rain. A few rooms are lit only by a
## television, whose cold light changes with every cut, and a few lights go
## on and off over the minutes; a cold tube stutters before it catches. All
## follow the stage clock. A night crew of cleaners works down one office
## building a floor at a time, switching on a bay's lights as they reach it
## and off again behind them. Every room is a slot the towers left dark, so
## a light that is off shows the painting through. Reduce flashes holds each
## television at a steady glow and lets the tubes catch at once.
const TVS := 6
const ROOMS := 8
# Where the bay shows between the near buildings at every zoom.
const VIEW := Rect2(8., 215., 512., 135.)
# Clear of the lamp post's lantern and the signal, through any parallax,
# and of the Ferris wheel in front of the rooms.
const CLEAR: Array[Rect2] = [
	Rect2(100., 180., 110., 140.), Rect2(392., 296., 36., 60.), Rect2(48., 292., 61., 64.)
]
var tvs: Array[Tv] = []
var lights := Lights.new()
var crew := Crew.new()


func _init() -> void:
	for i in TVS:
		var tv := Tv.new()
		tv.offset = i * 7.31 + 1.3
		tv.visible = false
		tvs.append(tv)
		add_child(tv)
	add_child(lights)
	add_child(crew)


static func scatter(x: float) -> float:
	return fposmod(sin(x * 91.3458 + 1.7) * 47453.5453, 1.)


## The haze painted over a slot after its row. The back row sits under the
## bay's veil; both rows sink into the low mist.
static func haze(rect: Rect2, layer: int) -> float:
	var y := rect.get_center().y
	var mist := .57 * clampf((y - 331.) / 148., 0., 1.)
	if layer > 0:
		return mist
	var veil := lerpf(.016, .39, clampf((y - 260.) / 195., 0., 1.))
	return 1. - (1. - veil) * (1. - mist)


## Take the uncovered dark slots the towers kept and give a few of them a
## television and a few a light. The choice depends only on the painting.
func choose(open: Array, screen: Rect2) -> void:
	var usable := []
	for each in open:
		var rect: Rect2 = each[0]
		if not VIEW.encloses(rect) or rect.intersects(screen.grow(6.)):
			continue
		if CLEAR.any(func(area: Rect2) -> bool: return area.intersects(rect)):
			continue
		usable.append(each)
	usable.sort_custom(func(a: Array, b: Array) -> bool: return _rank(a) < _rank(b))
	var rooms := []
	var hazes := []
	var shown := 0
	var taken: Array[Vector2] = []
	var bins := PackedByteArray()
	bins.resize(TVS)
	bins.fill(0)
	for each in usable:
		var rect: Rect2 = each[0]
		var centre := rect.get_center()
		if taken.any(func(other: Vector2) -> bool: return other.distance_to(centre) < 22.):
			continue
		# One television in each sixth of the skyline.
		var bin := clampi(int((centre.x - VIEW.position.x) / VIEW.size.x * TVS), 0, TVS - 1)
		if shown < TVS and bins[bin] == 0:
			bins[bin] = 1
			taken.append(centre)
			var tv := tvs[shown]
			tv.rect = rect
			tv.haze = haze(rect, each[4])
			tv.visible = true
			tv.queue_redraw()
			shown += 1
		elif rooms.size() < ROOMS and each[2] > .3:
			taken.append(centre)
			rooms.append(each)
			hazes.append(haze(rect, each[4]))
	for i in range(shown, TVS):
		tvs[i].visible = false
	lights.setup(rooms, hazes)


## Give the cleaners the building with the most office floors that show
## at least Crew.WORK dark windows nobody else is using, and send them down
## it a floor at a time. Takes the unlit slots the towers kept that nothing
## covers; the choice depends only on the painting.
func staff(open: Array, screen: Rect2) -> void:
	var used: Array[Rect2] = []
	for tv in tvs:
		if tv.visible:
			used.append(tv.rect.grow(.5))
	for room in lights.rooms:
		var rect: Rect2 = room.rect
		used.append(rect.grow(.5))
	var floors := {}
	for each in open:
		var rect: Rect2 = each[0]
		if not VIEW.encloses(rect) or rect.intersects(screen.grow(6.)):
			continue
		if CLEAR.any(func(area: Rect2) -> bool: return area.intersects(rect)):
			continue
		if used.any(func(area: Rect2) -> bool: return area.intersects(rect)):
			continue
		var key := Vector2i(each[6], each[7])
		if not floors.has(key):
			floors[key] = []
		floors[key].append(each)
	var counts := {}
	for key: Vector2i in floors:
		if floors[key].size() >= Crew.WORK:
			counts[key.x] = counts.get(key.x, 0) + 1
	var building := -1
	for each: int in counts:
		if building < 0 or counts[each] > counts[building]:
			building = each
	var chosen := []
	var hazes := []
	for key: Vector2i in floors:
		if key.x == building and floors[key].size() >= Crew.WORK:
			var row: Array = floors[key]
			row.sort_custom(func(a: Array, b: Array) -> bool: return a[0].position.x < b[0].position.x)
			chosen.append(row)
	chosen.sort_custom(func(a: Array, b: Array) -> bool: return a[0][7] < b[0][7])
	for row: Array in chosen:
		hazes.append(row.map(func(each: Array) -> float: return haze(each[0], each[4])))
	crew.setup(chosen, hazes)


static func _rank(each: Array) -> float:
	var rect: Rect2 = each[0]
	return scatter(rect.position.x * .37 + rect.position.y)


func present(t: float, reduced: bool) -> void:
	for tv in tvs:
		if tv.visible:
			tv.modulate = tv.light(t, reduced)
	lights.present(t, reduced)
	crew.present(t, reduced)


## A room lit only by its television. Painted once in white; each frame sets
## the set's colour and strength.
class Tv:
	extends "res://src/batch/plane.gd"
	const PALETTE := [
		Color(.55, .68, 1.), Color(.78, .86, 1.), Color(.5, .8, 1.),
		Color(1., .86, .72), Color(.62, .95, .86),
	]
	var rect := Rect2()
	var haze := 0.
	var offset := 0.

	static func scatter(x: float) -> float:
		return fposmod(sin(x * 91.3458 + 1.7) * 47453.5453, 1.)

	func _paint_plane() -> void:
		if not rect.has_area():
			return
		var a := 1. - haze
		var p := rect.position
		var s := rect.size
		# The set lights the whole room, the ceiling most.
		box(Color(1., 1., 1., .5 * a), p.x, p.y, s.x, s.y)
		box(Color(1., 1., 1., .3 * a), p.x, p.y, s.x, s.y * .35)
		glow(rect.get_center(), maxf(s.x, s.y) * 2.6, Color(1., 1., 1., .09 * a), .7)

	## A new shot every second or so, each with its own light, and a slight
	## shimmer within the shot.
	func light(t: float, reduced: bool) -> Color:
		if reduced:
			return Color(PALETTE[0], .62)
		var shot := floorf((t + .35 * sin(t * .53 + offset)) / 1.3 + offset)
		var pick := scatter(shot * 1.37 + offset)
		var tint: Color = PALETTE[0] if pick < .45 else PALETTE[int(pick * 10.) % PALETTE.size()]
		var level := .42 + .58 * scatter(shot * 2.11 + offset * 3.)
		level *= 1. + .07 * sin(t * 23. + offset) + .05 * sin(t * 37.7 + offset * 2.)
		return Color(tint, clampf(level, 0., 1.))


## Rooms whose lights go on and off over the minutes, painted like the
## towers' own windows. Redrawn only when a room changes.
class Lights:
	extends "res://missions/tokyo/batch.gd"
	const STUTTER := .09
	var rooms: Array[Dictionary] = []
	var _state := PackedByteArray()

	static func scatter(x: float) -> float:
		return fposmod(sin(x * 91.3458 + 1.7) * 47453.5453, 1.)

	func setup(chosen: Array, hazes: Array) -> void:
		rooms.clear()
		for i in chosen.size():
			var each: Array = chosen[i]
			var tint: Color = each[1]
			rooms.append({
				"rect": each[0], "tint": tint, "lum": each[2], "high": each[3], "haze": hazes[i],
				"period": 70. + 90. * scatter(i * 3.7 + 11.),
				"phase": scatter(i * 5.3 + 2.),
				"duty": .35 + .4 * scatter(i * 1.9 + 7.),
				"tube": tint.b > tint.r,
			})
		_state.resize(rooms.size())
		_state.fill(255)
		queue_redraw()

	## Whether a room's light is on. A tube flickers on, off, on, off and on
	## over its first half second.
	static func lit(room: Dictionary, t: float, reduced: bool) -> bool:
		var period: float = room.period
		var u := fposmod(t / period + room.phase, 1.)
		if u >= room.duty:
			return false
		var since := u * period
		if room.tube and not reduced and since < STUTTER * 5.:
			return int(since / STUTTER) % 2 == 0
		return true

	func present(t: float, reduced: bool) -> void:
		var changed := false
		for i in rooms.size():
			var on := int(lit(rooms[i], t, reduced))
			if _state[i] != on:
				_state[i] = on
				changed = true
		if changed:
			queue_redraw()

	func _paint_plane() -> void:
		for i in rooms.size():
			if _state[i] != 1:
				continue
			var room := rooms[i]
			var rect: Rect2 = room.rect
			var amount: float = room.lum * .8 * (1. - room.haze)
			box(Color(room.tint, amount), rect.position.x, rect.position.y, rect.size.x, rect.size.y)
			if amount > .5 and rect.size.y > 1.95:
				box(Color("fff4dd", amount * .69), rect.position.x, rect.end.y - .69, rect.size.x, .69)
			if rect.size.x > 3.:
				box(Color(room.high, .89), rect.position.x + rect.size.x * .54, rect.position.y, .57, rect.size.y)


## The night's cleaners, never seen. They work along one dark office floor
## after another, from the top down and back across each floor below:
## they switch on the next bay's lights a little before they leave the
## last, so a bright patch walks along the floor with its light spilling
## into the bays beside it. Then the floor goes dark while they move down.
## When the bottom floor is done they rest before starting at the top
## again. The cold tubes flicker as they catch, at once with reduced
## flashes. Redrawn only when a bay changes.
class Crew:
	extends "res://missions/tokyo/batch.gd"
	## The fewest dark windows a floor needs, how often the crew moves on to
	## the next bay, how long each bay's lights stay on, the walk down to
	## the next floor and the rest before the next round of the building.
	const WORK := 3
	const STEP := 7.
	const HOLD := 11.
	const STAIRS := 6.
	const REST := 24.
	## Where the round stands when the stage clock starts.
	const START := 3.
	const STUTTER := .09
	## Office light: cold tubes, whatever the floor's own windows show.
	const OFFICE := Color(.86, .95, 1.)
	## How far apart two bays can be and still share light.
	const SPILL := 2.6
	var bays: Array[Dictionary] = []
	var cycle := 0.
	var _state := PackedByteArray()

	## Each floor's dark windows from left to right, and the haze over each.
	func setup(floors: Array, hazes: Array) -> void:
		bays.clear()
		var at := 0.
		for f in floors.size():
			var row: Array = floors[f]
			var order := range(row.size())
			# Back across the floor below.
			if f % 2 == 1:
				order.reverse()
			for k in order.size():
				var each: Array = row[order[k]]
				var tint: Color = each[1]
				bays.append({
					"rect": each[0], "tint": tint.lerp(OFFICE, .6), "high": each[3],
					"haze": hazes[f][order[k]], "floor": f, "on": at + k * STEP,
				})
			at += (row.size() - 1) * STEP + HOLD + STAIRS
		cycle = at + REST
		_state.resize(bays.size())
		_state.fill(255)
		queue_redraw()

	## Whether the crew has a bay's lights on. A tube flickers on, off, on,
	## off and on over its first half second.
	func on(i: int, t: float, reduced: bool) -> bool:
		if cycle <= 0.:
			return false
		var since := fposmod(t + START, cycle) - float(bays[i].on)
		if since < 0. or since >= HOLD:
			return false
		if not reduced and since < STUTTER * 5.:
			return int(since / STUTTER) % 2 == 0
		return true

	## 2 for a lit bay, 1 for a dark one beside a lit bay on its floor,
	## which the light spills into, else 0.
	func state(i: int, t: float, reduced: bool) -> int:
		if on(i, t, reduced):
			return 2
		var rect: Rect2 = bays[i].rect
		for j in [i - 1, i + 1]:
			if j < 0 or j >= bays.size() or bays[j].floor != bays[i].floor:
				continue
			var other: Rect2 = bays[j].rect
			if absf(other.get_center().x - rect.get_center().x) < rect.size.x * SPILL and on(j, t, reduced):
				return 1
		return 0

	func present(t: float, reduced: bool) -> void:
		var changed := false
		for i in bays.size():
			var look := state(i, t, reduced)
			if _state[i] != look:
				_state[i] = look
				changed = true
		if changed:
			queue_redraw()

	func _paint_plane() -> void:
		for i in bays.size():
			if _state[i] == 0 or _state[i] == 255:
				continue
			var bay := bays[i]
			var rect: Rect2 = bay.rect
			var clear: float = 1. - bay.haze
			var lit := _state[i] == 2
			var amount := (.95 if lit else .32) * clear
			box(Color(bay.tint, amount), rect.position.x, rect.position.y, rect.size.x, rect.size.y)
			if lit:
				# The ceiling's tubes, brightest through the glass, and the
				# floor's light on the wet facade round the window.
				box(Color("f6fcff", amount * .85), rect.position.x, rect.position.y, rect.size.x, minf(.6, rect.size.y * .3))
				glow(rect.get_center(), maxf(rect.size.x, rect.size.y) * 2.4, Color(bay.tint, .13 * clear), .75)
			if rect.size.x > 3.:
				box(Color(bay.high, .89), rect.position.x + rect.size.x * .54, rect.position.y, .57, rect.size.y)
