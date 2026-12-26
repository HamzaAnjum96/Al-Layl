extends Node2D
## Layered bay haze. The clouds and steelwork drift in separate cuts.
const GRAIN = preload("res://missions/new_york/street_avenue.gd")
const Storm := preload("res://missions/tokyo/storm.gd")
const Marquee := preload("res://missions/tokyo/marquee.gd")
const Skysigns := preload("res://missions/tokyo/skysigns.gd")
const Searchlights := preload("res://missions/tokyo/searchlights.gd")
const Sparks := preload("res://missions/tokyo/sparks.gd")
const Roofs := preload("res://missions/tokyo/rooftops.gd")
const Wheel := preload("res://missions/tokyo/wheel.gd")
const Sight := preload("res://missions/tokyo/sight.gd")
const Breeze := preload("res://src/air/breeze.gd")
const Windows := preload("res://missions/tokyo/windows.gd")
## Seconds a stray round takes to cross the bay.
const FLIGHT := .7
## The sparks a round throws off steel, a neon tube, the screen's glass and
## a bulb.
const STEEL := Color(1., .74, .42)
## How long after the round arrives its strike is heard: on the expressway,
## the near towers and the far blocks.
const HEARD := [.3, .65, 1.1]
const TUBE := Color(1., .42, .78)
const PANEL := Color(.72, .86, 1.)
const BULB := Color(1., .86, .62)
const LAMP := Color(1., .3, .3)
var _cloud := ColorRect.new()
var _bay := Distance.new()
var _towers := Blocks.new()
var _beacon := Beacon.new()
var storm := Storm.new()
var airliner := preload("res://missions/tokyo/airliner.gd").new()
var airship := preload("res://missions/tokyo/airship.gd").new()
var scud := Scud.new()
var squall := preload("res://missions/tokyo/squall.gd").new()
var mist := preload("res://missions/tokyo/mist.gd").new()
var expressway := preload("res://missions/tokyo/expressway.gd").new()


func _ready() -> void:
	_cloud.position = Vector2(-430., -560.)
	_cloud.size = Vector2(2440., 1310.)
	_cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cover := ShaderMaterial.new()
	cover.shader = preload("res://missions/tokyo/viaduct_sky.gdshader")
	cover.set_shader_parameter("weather", GRAIN.aggregate())
	_cloud.material = cover
	# The airliner flies above the far ridge and behind the near towers,
	# and the airship cruises nearer, behind the near towers too. Curtains
	# of rain sweep across in front of the far city, the tower's top and
	# the aircraft. Low scud and rain shafts pass in front of them, and
	# behind the near towers. A bank of mist lies on the water along the
	# waterfront, and the expressway crosses in front of it, seen under the
	# viaduct between trains.
	for layer in [_cloud, storm, _bay, airliner, _beacon, airship, squall, scud, _towers, mist, expressway]:
		add_child(layer)


func present(t: float, drift: Vector2, reduced: bool) -> void:
	var time := t if not reduced else 0.
	_cloud.position = Vector2(-430., -560.) + drift * Vector2(22, 7)
	_cloud.material.set_shader_parameter("seconds", time)
	_bay.position = drift * Vector2(22, 7)
	storm.position = _bay.position
	storm.present(t, reduced)
	airliner.position = _bay.position
	airliner.present(t, reduced)
	# The airship is nearer than the far city, so the scope's drift moves it
	# a little less.
	airship.present(t, reduced, storm.flash, drift * Vector2(20, 6.7))
	_beacon.position = _bay.position
	squall.position = drift * Vector2(19, 6.5)
	squall.present(t, storm.flash, reduced)
	scud.position = drift * Vector2(17, 6) + Vector2(Scud.slide(time), 0.)
	# Lightning lights the scud from behind.
	scud.modulate = Color(1. + .5 * storm.flash, 1. + .5 * storm.flash, 1. + .7 * storm.flash, 1. + 2.4 * storm.flash)
	_beacon.modulate.a = .63 if reduced else .26 + .74 * pow(.5 + .5 * cos(t * 3.4), 6.)
	_towers.position = drift * Vector2(11, 4)
	expressway.present(t, drift, storm.flash, reduced)
	_bay.pulse(t, reduced)
	_bay.tower.present(t, reduced)
	_bay.marquee.present(t, reduced, _bay.tower.dim)
	_bay.signs.present(t, reduced, _bay.tower.dim)
	_bay.searchlights.present(t, reduced, _bay.tower.dim, storm.flash, squall, _bay.position - squall.position)
	# The blocks round the tower share its supply, so their windows dip with
	# its floodlights. The obstruction lamps, on their own planes, stay lit.
	var district := lerpf(1., _bay.tower.dim, .4)
	_bay.self_modulate = Color(district, district, district)
	_bay.rooms.modulate = _bay.self_modulate
	if _bay._choosing and not _towers._solid.is_empty():
		_bay.choose(_towers)
	_bay.rooms.present(t, reduced)
	_towers.pulse(t, reduced)
	_towers.billboard.present(t, reduced, _bay.tower.since)
	_towers.windows.present(t, reduced)
	# The steam glows on the side that faces the strike.
	_towers.rooftops.present(t, storm.flash, reduced, storm.centre() - _towers.position)
	_towers.jib.present(t)
	_towers.lift.present(t)
	_towers.monorail.present(t)
	_towers.crown.present(t)
	_towers.wheel.present(t, storm.flash, reduced)
	_towers.cracks.present(t)
	_towers.sparks.present(t, reduced)
	_bay.sparks.present(t, reduced)
	# The wheel's show and the screen's colour light the mist below them,
	# and a monorail train's windows glow in it as it glides through.
	var shine := Wheel.glow(t, reduced)
	var train: Vector2 = _towers.monorail.where(t)
	var gliding := not is_nan(train.y)
	mist.position = drift * mist.DRIFT
	var veil := mist.transform.affine_inverse()
	mist.present(
		t, reduced, storm.flash,
		PackedFloat32Array([
			(veil * (_towers.transform * _towers.wheel.transform * Wheel.HUB)).x,
			(veil * (_towers.transform * _towers.billboard.transform * _towers.billboard.RECT.get_center())).x,
			(veil * (_towers.transform * _towers.monorail.transform * Vector2(train.y if gliding else 0., 0.))).x,
		]),
		PackedColorArray([
			Color(shine, .3 * shine.a), Color(_towers.billboard.glass.tint, .18),
			mist.WINDOWS if gliding else Color(mist.WINDOWS, 0.),
		])
	)
	# The tower, the screen and the wheel lie mirrored in the expressway's
	# wet road, below wherever the drift has carried each of them.
	var road := expressway.transform.affine_inverse()
	expressway.mirror.present(
		PackedFloat32Array([
			(road * (_bay.transform * _bay.tower.transform * Vector2(Tower.AXIS, Tower.FOOT))).x,
			(road * (_towers.transform * _towers.billboard.transform * _towers.billboard.RECT.get_center())).x,
			(road * (_towers.transform * _towers.wheel.transform * Wheel.HUB)).x,
		]),
		PackedColorArray([
			Color(Tower.FLOOD, .62 * _bay.tower.dim),
			Color(_towers.billboard.glass.tint, .62),
			Color(shine, .62 * shine.a),
		])
	)


## A round that missed everything near may cross the bay, wherever the
## scope's drift has carried each plane. Between trains it can put out a
## lamp on the expressway or ring off its steel. On the near towers it can strike
## the crane's hook, a rooftop cooling tower, the hotel sign, the video
## screen, its ticker, a red lamp, the glass towers or the crane's steel. Behind them, where no tower
## hides it, it can strike a red lamp, the cinema's sign, a letter of the
## neon signs or the lattice tower's steel. Each throws sparks when the
## round arrives. It changes nothing in the contract. Answers the sound of
## the strike, {"cue", "at"} with the time it is heard, or {} for none.
func pierce(at: Vector2, t: float) -> Dictionary:
	var arrive := t + FLIGHT
	# The expressway is nearest: its lamps and steel take a round, and its
	# deck and traffic stop one.
	var road := (transform * expressway.transform).affine_inverse() * at
	var struck: Color = expressway.pierce(road, arrive)
	if struck.a > 0.:
		expressway.sparks.burst(road, arrive, struck)
		return heard(struck, arrive, 0)
	if expressway.covers(road, arrive):
		return {}
	var near := (transform * _towers.transform).affine_inverse() * at
	var tint: Color = _towers.pierce(near, t, arrive)
	if tint.a > 0.:
		_towers.sparks.burst(near, arrive, tint)
		return heard(tint, arrive, 1)
	if _towers.covered(Rect2(near, Vector2.ZERO).grow(.05), 0):
		return {}
	var far := (transform * _bay.transform).affine_inverse() * at
	tint = _bay.pierce(far, arrive)
	if tint.a > 0.:
		_bay.sparks.burst(far, arrive, tint)
		return heard(tint, arrive, 2)
	return {}


## The sound of a strike, by the tint of its sparks: steel rings, and glass,
## tubes, bulbs, panels and lamps break. Sound crosses the bay more slowly
## than the round, so it comes after the sparks, later from further off.
static func heard(tint: Color, arrive: float, plane: int) -> Dictionary:
	return {"cue": "tink" if tint == STEEL else "pop", "at": arrive + HEARD[plane]}


## Whole signs, whole glass, whole cooling towers, every lamp lit and a
## still hook for a new attempt.
func mend() -> void:
	_towers.billboard.mend()
	_towers.cracks.clear()
	_towers.rooftops.mend()
	_towers.sparks.clear()
	_towers.relight()
	_bay.marquee.mend()
	_bay.signs.mend()
	_bay.sparks.clear()
	_bay.relight()
	expressway.mend()


## Redraw the pieces that draw only what is in sight, or redraw only while
## it is, for a new crop of a frozen stage: the photograph after a result
## reframes the stage without presenting it.
func invalidate_view() -> void:
	airliner.queue_redraw()
	airship.wet.queue_redraw()
	expressway.invalidate_view()
	_towers.wheel.invalidate_view()
	_bay.searchlights.queue_redraw()
	_bay.signs.glints.queue_redraw()
	_bay.tower.shower.queue_redraw()
	_towers.billboard.glass.queue_redraw()


class City:
	extends "res://missions/tokyo/batch.gd"
	var rng := RandomNumberGenerator.new()
	## Obstruction lamps flash on their own planes, one per clock, so a
	## flash is only a change of opacity. Each lamp remembers how many
	## silhouettes had been painted, and anything painted after it that
	## covers it hides it.
	var warnings: Array = []
	var _solid: Array[Rect2] = []
	var _lamps: Array = []
	var _crown := 0.
	## A sample of the unlit window slots, for rooms whose lights change:
	## the slot, its row's tint and light, the facade's shade, which haze
	## was painted over it and how many silhouettes had been painted.
	var dark: Array = []
	var _layer := 0
	## Every unlit window slot, in the order the towers paint them, for the
	## cleaners working down one dark office floor after another: the same
	## as a dark slot's, then the building and the floor.
	var unlit: Array = []
	var _building := 0
	var _floor := 0
	## Lamps put out by stray rounds: where, and when each round arrives.
	var outages: Array[Vector3] = []
	var _out := 0

	## Light added over what lies behind, for sparks and glows.
	static func _additive() -> CanvasItemMaterial:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		return add

	func _init() -> void:
		for clock in beats():
			var lamps := Warning.new()
			lamps.clock = clock
			warnings.append(lamps)
			add_child(lamps)

	## Two thirds of the city's lamps share one clock. The rest drift.
	func beats() -> Array[Vector2]:
		return [Vector2(2., 0.), Vector2(2.17, .43)]

	func _draw() -> void:
		_solid.clear()
		_lamps.clear()
		dark.clear()
		unlit.clear()
		_layer = 0
		_building = 0
		super()
		_publish()

	func pulse(t: float, reduced: bool) -> void:
		for lamps in warnings:
			lamps.modulate.a = .5 if reduced else Warning.flash(t, lamps.clock)
		var n := 0
		for each in outages:
			n += int(each.z <= t)
		if n != _out:
			_out = n
			var gone := {}
			for each in outages:
				if each.z <= t:
					gone[Vector2(each.x, each.y)] = true
			for lamps in warnings:
				lamps.out = gone
				lamps.queue_redraw()

	## The red lamp that shows at a point, or INF.
	func lamp_at(at: Vector2) -> Vector2:
		for lamps in warnings:
			for each in lamps.lamps:
				var spot: Vector2 = each[0]
				if spot.distance_to(at) < 1.1 + .3 * each[1]:
					return spot
		return Vector2.INF

	## A stray round reaching this plane, and when it arrives: whether it
	## puts out a red lamp that shows.
	func pierce_lamp(at: Vector2, arrive: float) -> bool:
		var spot := lamp_at(at)
		if spot == Vector2.INF:
			return false
		outages.append(Vector3(spot.x, spot.y, arrive))
		return true

	func relight() -> void:
		outages.clear()
		_out = -1

	## Fixed per building and independent of the paint generator, so the
	## skyline itself does not change.
	static func lot(x: float) -> float:
		return fposmod(sin(x * 12.9898 + 4.1) * 43758.5453, 1.)

	func lamp(at: Vector2, size: float, building: float, own := false) -> void:
		var group := 0 if lot(building + 7.) < .68 else 1
		_lamps.append([at, size, -1 if own else _solid.size(), group])

	func solid(x: float, y: float, w: float, h: float) -> void:
		_solid.append(Rect2(x, y, w, h))

	## Whether anything painted after a slot covers part of it.
	func covered(rect: Rect2, after: int) -> bool:
		for i in range(after, _solid.size()):
			if _solid[i].intersects(rect):
				return true
		return false

	# Keep about three dark slots in ten, chosen by position so the paint
	# generator's sequence, and so the skyline, does not change.
	func _slot(rect: Rect2, tint: Color, lum: float, high: Color) -> void:
		if lot(rect.position.x * 3.1 + rect.position.y * 7.7) < .3:
			dark.append([rect, tint, lum, high, _layer, -1])
		unlit.append([rect, tint, lum, high, _layer, -1, _building, _floor])

	func visible_lamps() -> Array:
		var shown := []
		for each in _lamps:
			var at: Vector2 = each[0]
			var hidden := false
			for i in range(each[2], _solid.size()):
				if _solid[i].has_point(at):
					hidden = true
					break
			if not hidden:
				shown.append(each)
		return shown

	func _publish() -> void:
		for lamps in warnings:
			lamps.lamps.clear()
		for each in visible_lamps():
			warnings[each[3]].lamps.append(each)
		for lamps in warnings:
			lamps.queue_redraw()

	# Static window runs use short strips of vertex-coloured glass. Each
	# district has its own vanishing height and apparent storey size.
	func slab(x: float, y: float, w: float, base: Color, detail: float, crown := 0.) -> void:
		_crown = crown
		var rim := rng.randf_range(.16, .36) * w
		var e := x + w
		var face := base.lerp(Color("697ed7"), .42)
		var high := base.darkened(.2)
		var z := x + rim
		var q := rng.randi_range(0, 5)
		g(base, face, [x, y, e, y, e, 490, x, 490])
		g(high, base, [x, y, z, y, z, 490, x, 490])
		box("a2d6ff4a", e - .64, y, .64, 489 - y)
		# Fractured reflections in the glazing, behind the window strips.
		if q == 0 or q == 2:
			g("a796ff33", "a7def700", [z, y + w * .52, e, y + w * .07, e, y + w * .29, z, y + w * .95])
			g("3e6ace44", "3e6ace00", [z, y, e, y, e, y + w, z, y + w * 2.3], 0)
		var pitch := detail * rng.randf_range(4.2, 6.7)
		var rows := roundi(minf(171., 479. - y) / pitch)
		var cols := maxi(2, floori((w - rim - detail) / pitch))
		var step := (e - z - detail * 1.3) / cols
		var h := pitch * rng.randf_range(.28, .53)
		var cold := Color("b1dbff").lerp(Color("9e9cfa"), rng.randf())
		var warm := Color("ffe6b1").lerp(Color("ff8970"), rng.randf())
		var v := y + detail * 2.1
		var first := unlit.size()
		_building += 1
		for r in rows:
			_floor = r
			var tint := warm if rng.randf() < .31 else cold
			var lum := rng.randf_range(.13, 1.05) * (1. - smoothstep(331., 455., v))
			if q == 2 or q == 5:
				box(Color(high, .73), z, v - .67, e - z, h + 1.)
			if q == 0 and r % 3 == 0:
				box(Color(cold, .17), x, v - 1., w, detail)
			if q == 1 and r % 3 == 1:
				box(Color(tint, lum * .68), z + .8, v, e - z - 2., .93)
			else:
				for c in cols:
					var u := z + detail + c * step
					if rng.randf() > (.77 if q == 5 else .44):
						_slot(Rect2(u, v, step * (.86 if q == 5 else .49), h), tint, lum, high)
						continue
					var amount := lum * rng.randf_range(.42, 1.)
					var size := step * (.86 if q == 5 else .49)
					box(Color(tint, amount), u, v, size, h)
					if amount > .5 and h > 1.95:
						box(Color("fff4dd", amount * .69), u, v + h - .69, size, .69)
						if size > 3.:
							box(Color(high, .89), u + size * .54, v, .57, h)
			if rng.randf() > .65:
				box(Color(cold, lum * .48), x + rim * .45, v, 1.35 * detail, h)
			v += pitch
		if q == 4 and detail < 1.32 and (x < 251. or x > 520.):
			for f in 2:
				var u := x + w * f * .63
				var top := y - 12. * detail
				box(high, u, top, w * .34, y - top)
				box(base, u + w * .13, top - 3., w * .21, y - top + 4.)
				box(Color(cold, .36), u + w * .13, top, w * .21, .86)
				box(cold, u + w * .17, top, .81, 4.2)
				box(cold, u + w * .23, top, .81, 4.2)
				box("ff7c82", u + .3, top - .92, 1.6, 1.6)
				if crown > 0.:
					lamp(V(u + 1.1, top - .3), crown, x, true)
		if q in [0, 3, 4]:
			for c in range(1, cols, 2):
				box(Color(high, .71), z + c * step - .34, y, .8 * detail, 476. - y)
		if q == 3:
			box(Color(cold, .36), z + .5, y, 1.53, 465. - y)
		if detail >= 1.1 and q % 2 == 0:
			var lit := warm if q == 0 else cold
			var floor_y := y + pitch * (1 + q)
			box(Color(lit, .4), z + .8, floor_y, e - z - 2., 1.72)
			for i in cols:
				box(Color(lit, .86), z + i * step + detail, floor_y - .46, step * .63, 1.94)
			glow(V(z + .39 * w, floor_y), w * .68, Color(lit, .32), .34)
		_roof(x, y, w, detail, base, q)
		solid(x, y, w, 490. - y)
		# Medium-intensity lamps mark the parapet corners. The tallest
		# towers carry a second pair partway down their edges.
		if crown > 0. and not (q == 4 and detail < 1.32):
			lamp(V(x + 1.3, y - .55), crown, x, true)
			lamp(V(e - 1.7, y - .55), crown, x, true)
		if crown >= 1. and y < 250.:
			lamp(V(x + .5, y + 47.), crown * .8, x, true)
			lamp(V(e - .7, y + 47.), crown * .8, x, true)
		for each in _lamps:
			if each[2] < 0:
				each[2] = _solid.size()
		for each in dark:
			if each[5] < 0:
				each[5] = _solid.size()
		for i in range(first, unlit.size()):
			unlit[i][5] = _solid.size()
		_crown = 0.

	func _roof(x: float, y: float, w: float, d: float, c: Color, kind: int) -> void:
		var depth := rng.randf_range(3., 9.) * d
		var a := x + w * rng.randf_range(.17, .39)
		var h := y - depth
		var ink := c.darkened(.14)
		box("5985d373", x, y, w, .85)
		if kind <= 3:
			box(c, a, h, w * .45, depth)
			solid(a, h, w * .45, depth)
			box(ink, a, h, w * .13, depth)
			box(c, a + w * .32, h - 2.5, w * .08, 3.)
			if kind == 3:
				box("ffb47794", a + 2., h + 1., w * .34, .86)
		else:
			h = y
		if kind in [3, 5]:
			for i in 3:
				var n := x + 2. + i * w * .31
				box(c, n, y - 4.2, w * .22, 4.2)
				box(ink, n, y - 3., w * .13, 1.57)
		if rng.randf() < .54:
			return
		var mast := h - d * rng.randf_range(3., 18.)
		var px := a + w * .14
		box(c, px, mast, .88, h - mast)
		box(c, px + 3., lerpf(mast, h, .49), 1.12, (h - mast) * .51)
		if kind == 2:
			box(c, px - 2., mast + 3., 5.5, .8)
		if d > .87:
			glow(V(px, mast), 9., "ff345b93")
		box("ff7670", px - .5, mast - 1., 1.76, 1.62)
		if _crown > 0.:
			lamp(V(px + .38, mast - .2), _crown, x, true)


class Distance:
	extends City
	## Two searchlights on the cinema's roof, behind the tower.
	var searchlights := Searchlights.new()
	var tower := Tower.new()
	## A cinema's rooftop sign with chasing bulbs, left of the tower.
	var marquee := Marquee.new()
	## Blade signs on two corners and a roof sign that lights letter by
	## letter, right of the tower.
	var signs := Skysigns.new()
	## Sparks from rounds that reach the sign.
	var sparks := Sparks.new()
	## A few rooms in the far blocks whose lights go on and off over the
	## minutes, like the near towers' rooms, under the tower and the signs.
	var rooms := Windows.Lights.new()
	## Where the far blocks show between the near towers, and how many of
	## their dark rooms have lights that change.
	const ROOMS_VIEW := Rect2(0., 215., 520., 135.)
	const ROOMS := 12
	## How far the scope's drift can carry this plane across the stage, and
	## across the near towers in front of it.
	const DRIFT := Vector2(22., 7.)
	const PAST := Vector2(4., 1.5)
	## The lamp post's lantern and arm and the signal, which no light that
	## changes may sit behind at any drift.
	const KEEP: Array[Rect2] = [Rect2(125., 200., 60., 100.), Rect2(0., 180., 200., 100.), Rect2(405., 310., 12., 43.)]
	## The veil painted over the blocks' windows: its middle, its reach
	## across and how much of it there is.
	const VEIL := Vector2(308., 312.)
	const VEIL_REACH := 234.
	const VEIL_RATIO := .49
	const VEIL_ALPHA := 127. / 255.

	func _init() -> void:
		super()
		add_child(tower)
		move_child(tower, 0)
		searchlights.material = _additive()
		add_child(searchlights)
		move_child(searchlights, 0)
		add_child(marquee)
		add_child(signs)
		sparks.material = _additive()
		sparks.size = 1.8
		add_child(sparks)
		add_child(rooms)
		move_child(rooms, 0)

	## How much of the veil lies over a slot: the light of the glow painted
	## over the windows, read off its rings where the slot's middle falls.
	static func haze(rect: Rect2) -> float:
		var r := ((rect.get_center() - VEIL) / Vector2(VEIL_REACH, VEIL_REACH * VEIL_RATIO)).length()
		var a := MIDDLE
		var from := 0.
		for ring: Vector2 in RINGS[2]:
			if r <= ring.x:
				return VEIL_ALPHA * lerpf(a, ring.y, (r - from) / (ring.x - from))
			a = ring.y
			from = ring.x
		return 0.

	## The dark rooms lit enough, in sight, uncovered by anything this plane
	## painted after them and clear of the lantern, the lamp arm and the
	## signal at any drift, waiting for the near towers to be painted.
	var _open: Array = []
	var _choosing := false

	func _publish() -> void:
		super()
		_open.clear()
		for each in dark:
			var rect: Rect2 = each[0]
			if each[2] <= .3 or not ROOMS_VIEW.encloses(rect) or covered(rect, each[5]):
				continue
			var reach := rect.grow_individual(DRIFT.x, DRIFT.y, DRIFT.x, DRIFT.y)
			if KEEP.any(func(area: Rect2) -> bool: return area.intersects(reach)):
				continue
			_open.append(each)
		_choosing = true

	## Give the rooms that no near tower can hide at any drift a light that
	## changes, a little apart. The choice depends only on the painting.
	func choose(near: City) -> void:
		_choosing = false
		var open := _open.filter(func(each: Array) -> bool:
			return not near.covered((each[0] as Rect2).grow_individual(PAST.x, PAST.y, PAST.x, PAST.y), 0))
		open.sort_custom(func(a: Array, b: Array) -> bool: return Windows._rank(a) < Windows._rank(b))
		var chosen := []
		var hazes := []
		for each in open:
			var centre: Vector2 = each[0].get_center()
			if chosen.any(func(other: Array) -> bool: return other[0].get_center().distance_to(centre) < 16.):
				continue
			chosen.append(each)
			hazes.append(haze(each[0]))
			if chosen.size() == ROOMS:
				break
		rooms.setup(chosen, hazes)

	func beats() -> Array[Vector2]:
		return [Vector2(2., .02), Vector2(1.91, .71)]

	## A stray round reaching the far blocks, and when it arrives: the tint
	## of its sparks if it strikes a red lamp, the cinema's sign, a neon
	## letter or the lattice tower's steel, or none.
	func pierce(at: Vector2, arrive: float) -> Color:
		if pierce_lamp(at, arrive):
			return LAMP
		if marquee.pierce(at, arrive):
			return BULB
		if signs.pierce(at, arrive):
			return TUBE
		if Tower.struck(at):
			return STEEL
		return Color.TRANSPARENT

	func _paint_plane() -> void:
		rng.seed = 38062
		for i in 113:
			var u := rng.randf_range(-399., 920.)
			var v := rng.randf_range(-242., 208.)
			box(Color(.68, .81, 1., rng.randf_range(.15, .47)), u, v, 1.4, 1.)
		# Last ridge of the city catches the hazy coloured light behind it.
		var far := RandomNumberGenerator.new()
		far.seed = 3648
		var x := -387.
		while x < 808.:
			var w := far.randf_range(11., 20.)
			var top := far.randf_range(228., 286.) + 13. * sin(x * .029)
			g("5369bc8b", "5369bc55", [x, top, x + w, top, x + w, 362., x, 362.])
			box("5369bc53", x + w * .2, top - 4., w * .54, 4.)
			if far.randf() < .38:
				box("5369bc76", x + w * .4, top - 14., .86, 10.)
				box("fa748bcd", x + w * .4, top - 15., 1.28, .96)
				if lot(x) < .6:
					lamp(V(x + w * .4 + .64, top - 14.6), .5, x)
			for i in 3:
				var h := top + 2. + i * 6.
				if int(x * 3.) % 3 == i:
					box("ebc1d366", x + w * .26, h, w * .48, 1.1)
				else:
					box("acace361", x + 1., h, w * .27, 1.22)
			x += w + far.randf_range(-1., 5.)
		glow(V(293, 293), 252., "ad98ff48", .35)
		x = -384.
		while x < 812.:
			var width := rng.randf_range(17., 35.)
			var y := rng.randf_range(255., 317.)
			var crown := .72 if y < 287. and lot(x) < .55 else 0.
			slab(x, y, width, Color("425aa5").lerp(Color("708cda"), rng.randf()), .78, crown)
			x += width - rng.randf_range(0., 2.)
		# The cinema's sign hides the lamps behind it.
		var sign_at := Marquee.FACE.grow(.6)
		solid(sign_at.position.x, sign_at.position.y, sign_at.size.x, sign_at.size.y)
		# So do the neon signs.
		for each: Rect2 in Skysigns.footprints():
			solid(each.position.x, each.position.y, each.size.x, each.size.y)
		glow(V(308, 312), 234., "697ee97f", .49)
		# The lattice hides the lamps of the blocks behind it.
		solid(308., 151., 6., 60.)
		solid(311. - 9.2, 205., 18.4, 16.)
		solid(311. - 20., 261., 40., 15.)
		for i in 15:
			var half := 5.2 + pow((i + 1) / 14., 2.45) * 36.
			solid(311. - half, 211. + i * 9.8, half * 2., 9.8)


## The lattice tower, painted once in pieces from the mast down, in front of
## the far city and under its obstruction lamps. A strike on the mast dims
## the floodlights and they stutter back; now and then a wave of light
## climbs the steel. Both only change the pieces' modulation.
class Tower:
	extends Node2D
	const FOOT := 358.
	## The tower's axis, and the floodlit orange of its steel.
	const AXIS := 311.
	const FLOOD := Color(1., .52, .22)
	const WAVE_FIRST := 13.
	const WAVE_GAP := 57.
	const RISE := 2.8
	# The floodlights after a strike: seconds after it, and their level.
	const DIP := [
		Vector2(0., 1.), Vector2(.035, 1.), Vector2(.07, .28), Vector2(.14, .62),
		Vector2(.19, .34), Vector2(.26, .8), Vector2(.33, .5), Vector2(.45, .9),
		Vector2(.6, .72), Vector2(.95, 1.),
	]
	var pieces: Array[Piece] = []
	## The floodlights' level after a strike. The cinema's sign next door
	## is on the same supply.
	var dim := 1.
	## Seconds since a strike on the mast, or INF. The video screen across
	## the bay is on the same grid.
	var since := INF
	## Lamps along the steel that light as the wave passes, one plane per
	## storey and one for the mast's collars. Off between waves.
	var glints: Array[Glint] = []
	var bloom := Bloom.new()
	var corona := Corona.new()
	## The rain the floodlights light, over the steel.
	var shower := Shower.new()
	var _rest := false

	func _init() -> void:
		var parts := [[Piece.BACK, 0], [Piece.MAST, 0], [Piece.CORE, 0]]
		for i in 15:
			parts.append([Piece.STOREY, i])
		parts.append_array([[Piece.ARCH, 0], [Piece.LIFT, 0], [Piece.TOP, 0], [Piece.DECK, 0]])
		for part in parts:
			var piece := Piece.new()
			piece.kind = part[0]
			piece.storey = part[1]
			pieces.append(piece)
			add_child(piece)
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		for i in range(-1, 15):
			var glint := Glint.new()
			glint.storey = i
			glints.append(glint)
		for light: CanvasItem in glints + [bloom, corona]:
			light.material = add
			light.visible = false
			add_child(light)
		shower.material = add
		add_child(shower)

	## The floodlights' level at an age after a strike on the mast.
	static func brownout(age: float) -> float:
		for i in range(1, DIP.size()):
			var b: Vector2 = DIP[i]
			if age < b.x:
				var a: Vector2 = DIP[i - 1]
				return lerpf(a.y, b.y, (age - a.x) / (b.x - a.x)) if age >= 0. else 1.
		return 1.

	## Seconds into the current wave of light, or -1 between waves.
	static func wave(t: float) -> float:
		if t < WAVE_FIRST:
			return -1.
		var into := fposmod(t - WAVE_FIRST, WAVE_GAP)
		return into if into < RISE + .5 else -1.

	## The height of the wave's crest, from below the foot to above the mast.
	static func crest(into: float) -> float:
		return lerpf(FOOT + 16., Storm.MAST.y - 16., smoothstep(0., RISE, into))

	## The lattice's half width at a height.
	static func half(y: float) -> float:
		if y < 211.:
			return 2.2
		return 3.17 + pow(minf(y - 211., 147.) / 137.2, 2.45) * 36.

	## Whether a point in the far blocks' space falls on the steel.
	static func struck(at: Vector2) -> bool:
		return at.y >= Storm.MAST.y and at.y <= FOOT and absf(at.x - Storm.MAST.x) < half(at.y) * .9

	func present(t: float, reduced: bool) -> void:
		var k := Storm.latest(t)
		var age := INF
		if Storm.on_tower(k) and not reduced:
			age = t - Storm.strike_time(k)
		dim = brownout(age)
		since = age
		var spark := Storm.bolt_level(age)
		corona.visible = spark > .004
		corona.modulate.a = minf(1., spark * 1.15)
		var into := wave(t)
		var fade := 0.
		var top := 0.
		if into >= 0.:
			fade = smoothstep(0., .4, into) * (1. - smoothstep(RISE - .2, RISE + .5, into))
			top = crest(into)
		shower.present(t, reduced, dim, fade, top)
		bloom.visible = fade > .004
		if bloom.visible:
			bloom.position = Vector2(Storm.MAST.x, top)
			bloom.scale = Vector2(clampf(.3 + half(top) / 14., .3, 3.), clampf(.5 + half(top) / 40., .5, 1.4))
			bloom.modulate.a = fade * dim
		for glint in glints:
			var lamp := fade * dim * exp(-pow((glint.height() - top) / 15., 2.))
			glint.visible = lamp > .01
			glint.modulate.a = minf(1., lamp * 1.25)
		if dim == 1. and fade == 0.:
			if not _rest:
				for piece in pieces:
					piece.modulate = Color.WHITE
				_rest = true
			return
		_rest = false
		for piece in pieces:
			var lift := fade * exp(-pow((piece.height() - top) / 22., 2.))
			piece.modulate = Color(dim * (1. + .5 * lift), dim * (1. + .42 * lift), dim * (1. + .3 * lift))


## One piece of the lattice tower, painted once in the tower's frame.
class Piece:
	extends "res://missions/tokyo/batch.gd"
	enum { BACK, MAST, CORE, STOREY, ARCH, LIFT, TOP, DECK }
	var kind := BACK
	var storey := 0

	## The height at which the climbing light reaches this piece.
	func height() -> float:
		match kind:
			BACK:
				return 250.
			MAST:
				return 181.
			CORE, LIFT:
				return 237.
			STOREY:
				return 215.9 + storey * 9.8
			ARCH:
				return 332.
			TOP:
				return 205.
		return 266.

	func _paint_plane() -> void:
		place(V(311., 0.))
		match kind:
			BACK:
				glow(V(0, 256), 93., "fd154444", 1.14)
				glow(V(0, 245), 44., "ff132237", 2.13)
			MAST:
				# Lightning mast, transmission collars and their floodlit undersides.
				g("db5868", "96243a", [-.78, 151, .78, 151, 2.6, 211, -2.6, 211], 0)
				l("ffe6a6", [-.2, 151, -.9, 210], .71)
				for i in 7:
					var y := 168. + i * 5.51
					var w := 1.39 + i * .42
					g("9e3d53", "ff8d44", [-w, y, w, y, w, y + 3.38, -w, y + 3.38])
					box("ffd67b", -w, y, .81, 3.38)
					box("ffad62", -w, y + 2.88, w * 2., .68)
					if i % 2 == 0:
						box("fff3b2", -w, y, w * 1.54, .75)
			CORE:
				# The shaded rear frame shows through the front lattice. The
				# central elevator stops at the lower observation deck.
				g("7d2441", "cb5033", [-1.7, 211, 1.7, 211, 4.2, 263, -4.2, 263], 0)
				l("ffa941", [-1., 211, -2., 263], 1.07)
			STOREY:
				_storey(storey)
			ARCH:
				for j in 12:
					var x := 3. * (j - 6)
					var y := 331. + x * x * .029
					var z := 331. + (x + 3.) * (x + 3.) * .029
					l("ff7249", [x, 329., x, y], .64)
					l("ff9256", [x, y, x + 3., z], 1.36)
			LIFT:
				for i in 4:
					var v := 221. + i * 9.82
					box("ffd393", -2.4, v, 4.8, .94)
			TOP:
				glow(V(0, 196), 28., "f960407b", 1.77)
				_deck(9.2, 207., 8)
			DECK:
				_deck(20., 263., 13)
		place(Vector2.ZERO)

	func _storey(i: int) -> void:
		var y := 211. + i * 9.8
		var a := 3.17 + pow(i / 14., 2.45) * 36.
		var b := 3.17 + pow((i + 1) / 14., 2.45) * 36.
		for side: float in [-1., 1.]:
			var u := a * side
			var v := b * side
			var rim := "ffc357" if side < 0. else "ef653e"
			l("8f2850", [u * .65, y, v * .65, y + 9.8], 1.85)
			l("ac4046", [u * .65, y, v * .65, y + 9.8], .77)
			if i < 12:
				l("b8334a", [u * .65, y, 0., y + 9.8], 1.48)
				l("f68133", [u * .65, y, 0., y + 9.8], .65)
				l(rim, [v * .65, y + 9.8, 0., y], .69)
			l("862643", [u, y, v, y + 9.8], 2.28)
			l(rim, [u - .42, y, v - .42, y + 9.8], .85)
			l("ea5645", [u, y, v * .65, y + 9.8], .49)
			l("ff8c33", [v, y + 9.8, u * .65, y], .58)
			if i >= 6:
				l("ffcb6c", [v, y + 9.8, u * .65, y], .23)
			# Solid gusset plates and alternating lights along the steel.
			p("bd4138", [u - 1., y - .98, u + 1., y - .98, u + 1., y + 1.2, u - .2, y + 1.85, u - 1., y + 1.])
			box("ffbf6a", u - .74, y - .55, 1.45, .83)
			if i % 2 == 1:
				box("ffeeab", u - .68, y - .46, .8, .79)
		if i < 12:
			l("ae3251", [-b, y + 9.8, b, y + 9.8], 1.21)
			l("ff7c31", [-b, y + 9.4, b, y + 9.4], .46)

	func _deck(w: float, y: float, panes: int) -> void:
		glow(V(0, y + 3), w * 2.95, "ff643999", .41)
		g("ed7540", "9e1b37", [-w, y, w, y, w - 3., y + 10., 3., y + 12., -w + 2., y + 9.])
		box("ffdc85", -w, y - .23, w * 2., .78)
		box("782442", -w + 1., y + 1.4, w * 2. - 2., 5.)
		box("ff9f50", -w + 1, y + 6.33, w * 2. - 2., .64)
		box("ffc95a", -w + 2, y + 8.3, w * 2. - 4., .89)
		# The roof lip, inset window band and shadow under the deck remain
		# legible through the high-power scope.
		box("9f2d3b", -w + .9, y - 1.65, w * 2. - 1.8, .44)
		p("69284978", [w * .32, y + 9.19, w - 2.8, y + 9.19, 3., y + 12.])
		var step := (w * 2. - 3.) / panes
		for j in panes:
			var x := -w + 1.75 + step * j
			box("a83335", x, y - 1.3, .45, 1.3)
			box("fd8746", x, y + 7.1, step * .44, .39)
			var dim := j >= panes * .64
			var start := "f3592d" if dim else "ffae3d"
			var end := "ffcb53" if dim else "fff5a8"
			g(start, end, [x, y + 1.62, x + step * .72, y + 1.62,
				x + step * .72, y + 5.85, x, y + 5.85])
			if j % 3 == 0:
				box("a64231", x, y + 3.67, step * .72, .47)
		if w > 12.:
			box("ffc566", -13., y - 1.2, 22., .52)
			box("ffda86", -16., y - 3., .41, 1.6)
			box("96354c", 16., y - 4., .46, 2.5)
		glow(V(-w * .4, y + 4), w, "ffac4266", .55)


## The climbing light's bloom: a flat band of warm light across the steel,
## stretched to the lattice's width at the crest.
class Bloom:
	extends "res://missions/tokyo/batch.gd"

	func _paint_plane() -> void:
		glow(Vector2.ZERO, 30., Color(1., .7, .42, .26), .32)


## Lamps on one storey's gusset plates and a line of light along its girder,
## added over the steel while the wave of light passes.
class Glint:
	extends "res://missions/tokyo/batch.gd"
	var storey := 0

	func height() -> float:
		return 186. if storey < 0 else 211. + storey * 9.8

	func _paint_plane() -> void:
		place(V(311., 0.))
		var warm := Color(1., .8, .52, .55)
		var white := Color(1., .97, .88)
		if storey < 0:
			for i in 7:
				var y := 168. + i * 5.51
				var w := 1.39 + i * .42
				l(Color(white, .7), [-w, y + .4, w, y + .4], .45)
			glow(V(0., 151.), 7., warm)
			dot(white, 0., 151.4, .55)
		else:
			var y := 211. + storey * 9.8
			var a := 3.17 + pow(storey / 14., 2.45) * 36.
			var b := 3.17 + pow((storey + 1) / 14., 2.45) * 36.
			for side: float in [-1., 1.]:
				var u := a * side
				var v := b * side
				l(Color(1., .9, .72, .5), [u - .42, y, v - .42, y + 9.8], .42)
				# Plates behind a deck stay hidden.
				if not (y > 257. and y < 277.):
					glow(V(u, y), 6., warm)
					dot(white, u, y, .6)
			if storey < 12 and not (y + 9.4 > 257. and y + 9.4 < 277.):
				l(Color(1., .86, .6, .4), [-b, y + 9.4, b, y + 9.4], .4)
		place(Vector2.ZERO)


## The flare where a bolt meets the lightning rod.
class Corona:
	extends "res://missions/tokyo/batch.gd"

	func _paint_plane() -> void:
		var tip := Storm.MAST
		glow(tip, 42., Color(.62, .74, 1., .55))
		glow(tip + V(0., 14.), 20., Color(.85, .9, 1., .5), 3.2)
		glow(tip, 12., Color(1., 1., 1., .95))
		for spoke: Vector2 in [V(-5., -2.), V(4., -3.5), V(-3., 3.), V(5., 2.5)]:
			l(Color(.9, .94, 1., .8), [tip.x, tip.y, tip.x + spoke.x, tip.y + spoke.y], .45)
		dot(Color.WHITE, tip.x, tip.y, 1.1)

## Rain falling through the floodlights round the lattice tower catches
## their orange: short streaks, as bright over the steel as anywhere,
## fading off it into the night, brighter low down where the floodlights
## stand and round the two decks. They dim with the floodlights after a
## strike and brighten as the climbing light passes. Too fine to see
## through less than twice the scope's power, they are drawn only through
## more, at most thirty times a second and only while in sight. The drops
## belong to the sky: they slant with the street's rain, lean further in a
## gust and hold their slant with reduced flashes, and rounds pass through.
class Shower:
	extends Node2D
	## How far off the steel the floodlights reach into the rain, and how
	## far off it a drop can be lit at all.
	const REACH := 2.8
	const CUT := 5.5
	## The rain: how fast it falls, how far apart its lines stand, how far
	## past the light each line's rain reaches, the longest stretch a drop
	## runs before a new one starts, how many drops fall in each square
	## unit, how far a drop takes to come and go at a stretch's ends, and
	## how long its streak is.
	const FALL := 16.
	const COLUMN := 1.
	const MARGIN := 4.
	const STRETCH := 24.
	const DENSITY := .07
	const EASE := 2.
	const STREAK := 1.6
	## The street's rain, which leans left as it falls.
	const WIND := -.31
	## The floodlights' orange, a little paler in the water.
	const TINT := Color(1., .63, .33)
	## The rain is too fine to see through less of the scope than this,
	## and through less than SPARSE every other drop is enough.
	const FINE := 3.
	const SPARSE := 5.
	## Everywhere the lit rain can fall, streaks and all.
	const AREA := Rect2(Tower.AXIS - 54., 151. - 3., 108., Tower.FOOT - 151. + 6.)
	## Each drop, worked out once: its line's middle off the tower's axis,
	## its band's top and length, how fast it runs down the band, where in
	## its run it starts, and its key.
	static var _drops: Array[PackedFloat32Array] = []
	## How strongly the floodlights light the rain at each unit of height
	## from the mast's tip down past the foot.
	static var _levels := PackedFloat64Array()
	var t := 0.
	var reduced := false
	var dim := 1.
	var fade := 0.
	var top := 0.
	var _drawn := -INF
	var _calm := false
	var _on := false

	static func hashed(x: float) -> float:
		return fposmod(sin(x * 12.9898 + 78.233) * 43758.5453, 1.)

	## How far the rain leans across for each unit it falls. The gust
	## reaches the tower at its own place along the bay.
	static func lean(at: float, calm := false) -> float:
		if calm:
			return WIND
		return -WIND * Breeze.flow(at, Tower.AXIS) / .75

	## How strongly the floodlights light the rain at a height: more low
	## down where they stand and round the two decks, less up the mast,
	## and none below the foot. Read between whole units of a table made
	## once.
	static func height(y: float) -> float:
		var levels := heights()
		var u := clampf(y - 151., 0., levels.size() - 1.001)
		var i := int(u)
		return levels[i] + (levels[i + 1] - levels[i]) * (u - i)

	static func heights() -> PackedFloat64Array:
		if _levels.is_empty():
			for k in int(Tower.FOOT + 3. - 151.) + 2:
				var y := 151. + k
				var level := .45 + .4 * smoothstep(151., Tower.FOOT, y)
				level += .35 * exp(-pow((y - 268.) / 9., 2.)) + .25 * exp(-pow((y - 211.) / 6., 2.))
				_levels.append(minf(level, 1.) * (1. - smoothstep(Tower.FOOT - 2., Tower.FOOT + 3., y)))
		return _levels

	## How brightly the floodlights light the rain at a point: fully over
	## the steel, fading off it to nothing at CUT, by height.
	static func shine(at: Vector2) -> float:
		if at.y < 151. or at.y > Tower.FOOT + 3.:
			return 0.
		var off := maxf(0., absf(at.x - Tower.AXIS) - Tower.half(at.y))
		if off >= CUT:
			return 0.
		return exp(-off * off / (REACH * REACH)) * (1. - smoothstep(CUT - 1., CUT, off)) * height(at.y)

	## How far a drop can lean off its line across a stretch, in the
	## strongest gust.
	static func sway() -> float:
		return absf(WIND) / .75 * STRETCH * .5

	## Where the lit rain falls: in each line a little apart across the
	## tower, from MARGIN above where the light first reaches within a
	## drop's lean of the line to MARGIN below the foot, in equal stretches
	## no longer than STRETCH so that a drop leans only a little off its
	## line. As (line's middle off the axis, top, foot, drops in it).
	static func bands() -> Array[Vector4]:
		var out: Array[Vector4] = []
		var widest := Tower.half(Tower.FOOT) + CUT + sway()
		var lines := ceili(widest / COLUMN)
		for c in range(-lines, lines):
			var lo := c * COLUMN
			var hi := lo + COLUMN
			var near := 0. if lo < 0. and hi > 0. else minf(absf(lo), absf(hi))
			if near >= widest:
				continue
			var reach := near - sway()
			var first := 151.
			if reach >= 3.17 + CUT:
				first = 211. + 137.2 * pow((reach - CUT - 3.17) / 36., 1. / 2.45)
			elif reach >= 2.2 + CUT:
				first = 211.
			var top := first - MARGIN
			var foot := Tower.FOOT + MARGIN
			var pieces := ceili((foot - top) / STRETCH)
			var each := (foot - top) / pieces
			for k in pieces:
				out.append(Vector4(lo + COLUMN * .5, top + k * each, top + (k + 1) * each, maxf(1., roundf(each * COLUMN * DENSITY))))
		return out

	## Every drop of the lit rain, worked out once.
	static func drops() -> Array[PackedFloat32Array]:
		if _drops.is_empty():
			var lines := PackedFloat32Array()
			var tops := PackedFloat32Array()
			var lengths := PackedFloat32Array()
			var rates := PackedFloat32Array()
			var starts := PackedFloat32Array()
			var keys := PackedFloat32Array()
			var each := bands()
			for b in each.size():
				var band := each[b]
				for j in int(band.w):
					var key := b * 2.93 + j * 1.37 + 11.
					lines.append(band.x)
					tops.append(band.y)
					lengths.append(band.z - band.y)
					rates.append(FALL * (.85 + .3 * hashed(key + 4.1)) / (band.z - band.y))
					starts.append(hashed(key))
					keys.append(key)
			_drops.assign([lines, tops, lengths, rates, starts, keys])
		return _drops

	## Drop d at a time: it runs down its band, crossing its line half way
	## down, each run on a new place across the line. Answers its tip and
	## how far down the band it has fallen.
	static func drop(at: float, d: int, slant: float) -> Vector3:
		var each := drops()
		var u := at * each[3][d] + each[4][d]
		var cycle := floorf(u)
		var length := each[2][d]
		var fall := (u - cycle) * length
		var x := Tower.AXIS + each[0][d] + (hashed(each[5][d] + cycle * 3.71) - .5) * COLUMN + slant * (fall - length * .5)
		return Vector3(x, each[1][d] + fall, fall)

	## The drops the floodlights light at a time whose tip falls within a
	## view, every step'th of them, five numbers each: its tip, the tail of
	## its streak and how brightly it is lit. A drop eases in and out at its
	## stretch's ends. The same sums as drop() and shine(), run inline over
	## the whole rain.
	static func streaks(at: float, calm: bool, view: Rect2, step := 1) -> PackedFloat32Array:
		var slant := lean(at, calm)
		var each := drops()
		var lines := each[0]
		var tops := each[1]
		var lengths := each[2]
		var rates := each[3]
		var starts := each[4]
		var keys := each[5]
		var levels := heights()
		var last := levels.size() - 1.001
		var back := Vector2(slant, 1.) * STREAK
		var left := view.position.x
		var right := view.end.x
		var high := maxf(view.position.y, 151.)
		var low := minf(view.end.y, Tower.FOOT + 3.)
		var out := PackedFloat32Array()
		for d in range(0, lengths.size(), step):
			var u := at * rates[d] + starts[d]
			var cycle := floorf(u)
			var length := lengths[d]
			var fall := (u - cycle) * length
			var y := tops[d] + fall
			if y < high or y > low:
				continue
			var x := Tower.AXIS + lines[d] + (fposmod(sin((keys[d] + cycle * 3.71) * 12.9898 + 78.233) * 43758.5453, 1.) - .5) * COLUMN + slant * (fall - length * .5)
			if x < left or x > right:
				continue
			var off := absf(x - Tower.AXIS) - (2.2 if y < 211. else 3.17 + pow(minf(y - 211., 147.) / 137.2, 2.45) * 36.)
			if off >= CUT:
				continue
			var light := 1.
			if off > 0.:
				light = exp(-off * off / (REACH * REACH)) * (1. - smoothstep(CUT - 1., CUT, off))
			var v := clampf(y - 151., 0., last)
			var i := int(v)
			light = light * (levels[i] + (levels[i + 1] - levels[i]) * (v - i)) * smoothstep(0., EASE, fall) * smoothstep(0., EASE, length - fall)
			if light < .02:
				continue
			out.append(x)
			out.append(y)
			out.append(x - back.x)
			out.append(y - back.y)
			out.append(light)
		return out

	## Redraw at most thirty times a second while in sight and fine enough
	## to see, and once more to clear when the scope draws back.
	func present(at: float, calm: bool, level: float, wave: float, crest: float) -> void:
		t = at
		reduced = calm
		dim = level
		fade = wave
		top = crest
		if not Sight.shown(self).intersects(AREA):
			return
		if due(at, calm, get_global_transform_with_canvas().get_scale().x >= FINE):
			queue_redraw()

	## Whether to redraw now: at most thirty times a second, or at once when
	## reduced flashes changes, while fine enough to see, and once more to
	## clear when the scope draws back below it.
	func due(at: float, calm: bool, fine: bool) -> bool:
		if absf(at - _drawn) < 1. / 30. and calm == _calm:
			return false
		_drawn = at
		_calm = calm
		var was := _on
		_on = fine
		return fine or was

	## How brightly a streak shows: its light, by the floodlights' level,
	## lifted where the climbing light passes.
	func strength(light: float, y: float) -> float:
		var lift := 1.
		if fade > 0.:
			lift += 1.2 * fade * exp(-pow((y - top) / 22., 2.))
		return minf(1., light * dim * lift)

	## The lit drops in sight in one batch: bright at the drop, fading up
	## its trail.
	func _draw() -> void:
		var zoom := get_global_transform_with_canvas().get_scale().x
		if zoom < FINE:
			return
		var each := streaks(t, reduced, Sight.shown(self).grow(STREAK), 1 if zoom >= SPARSE else 2)
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		# strength(), inline.
		for k in range(0, each.size(), 5):
			var y: float = each[k + 1]
			var lift := 1.
			if fade > 0.:
				lift += 1.2 * fade * exp(-pow((y - top) / 22., 2.))
			var s := minf(1., each[k + 4] * dim * lift)
			if s < .02:
				continue
			var tip := Vector2(each[k], y)
			var tail := Vector2(each[k + 2], each[k + 3])
			var middle := (tip + tail) * .5
			points.append(tail)
			points.append(middle)
			points.append(middle)
			points.append(tip)
			colors.append(Color(TINT, .32 * s))
			colors.append(Color(TINT, .95 * s))
		if not points.is_empty():
			draw_multiline_colors(points, colors, .26, true)


class Beacon:
	extends "res://missions/tokyo/batch.gd"

	func _paint_plane() -> void:
		for pos in [V(311, 151), V(311, 201), V(291, 263), V(331, 263)]:
			glow(pos, 15., "ff402fde")
			dot("ffe994", pos.x, pos.y, .83)
			_flush()
			glass_glint(pos, 11., Color("ffaf7395"))


## Ragged scud under the cloud deck, lit from below by the city, and grey
## rain shafts hanging from it. The plane is painted once over two repeats
## and slides, so a frame costs one transform.
class Scud:
	extends "res://missions/tokyo/batch.gd"
	const SPAN := 1460.
	const SPEED := 4.6
	const LEFT := -520.

	static func slide(t: float) -> float:
		return -fposmod(t * SPEED, SPAN)

	func _paint_plane() -> void:
		for copy in 2:
			var rng := RandomNumberGenerator.new()
			rng.seed = 51217
			var x := LEFT + copy * SPAN
			# Shafts first, so the scud they hang from draws over them.
			for i in 3:
				_shaft(x + rng.randf_range(80., 380.) + i * SPAN / 3., rng.randf_range(36., 82.), rng.randf_range(.08, .13))
			for i in 4:
				var at := V(x + rng.randf_range(0., 300.) + i * SPAN / 4., rng.randf_range(148., 252.))
				_wisp(at, rng.randf_range(130., 270.), rng.randf_range(9., 19.), rng)

	# A soft band of falling rain, thickest below the cloud and leaning
	# with the wind.
	func _shaft(x: float, w: float, peak: float) -> void:
		var tint := Color(.6, .66, .95)
		var across := [0., .62, 1., .62, 0.]
		var rows := [[70., 0.], [165., .85], [262., 1.], [375., .74]]
		for r in rows.size() - 1:
			for c in across.size() - 1:
				var quad := PackedVector2Array()
				var colors := PackedColorArray()
				for corner in [[c, r], [c + 1, r], [c + 1, r + 1], [c, r + 1]]:
					var y: float = rows[corner[1]][0]
					var lean := -(y - 70.) * .085
					quad.append(V(x + lean + (corner[0] - 2.) * w * .5, y))
					colors.append(Color(tint, peak * across[corner[0]] * rows[corner[1]][1]))
				shade_shape(quad, colors)

	# A torn, stretched band of cloud: a strip whose edges fade out, with
	# its thickness and density varying along its length. The top is in
	# shadow and the underside takes the warm light of the city below.
	func _wisp(at: Vector2, length: float, thick: float, rng: RandomNumberGenerator) -> void:
		var steps := 28
		var seed_a := rng.randf_range(0., TAU)
		var seed_b := rng.randf_range(0., TAU)
		var shade := Color(.4, .44, .8)
		var body := Color(.69, .73, 1.)
		var under := Color(1., .77, .9)
		var prev: Array = []
		for i in steps + 1:
			var k := i / float(steps)
			var u := (k - .5) * length
			var taper := pow(maxf(0., 1. - pow(2. * k - 1., 2.)), .6)
			var torn := .55 + .45 * sin(k * 17. + seed_a) * sin(k * 7.3 + seed_b)
			var h := thick * taper * (.7 + .45 * torn)
			var c := at + V(u, sin(k * 5.1 + seed_b) * thick * .35)
			var a := .25 * taper * clampf(torn + .25, 0., 1.)
			var column := [
				[c + V(0., -h * 1.15), Color(shade, 0.)],
				[c + V(0., -h * .45), Color(shade, a * .7)],
				[c, Color(body, a)],
				[c + V(0., h * .5), Color(under, a * .75)],
				[c + V(0., h), Color(under, 0.)],
			]
			if not prev.is_empty():
				for j in 4:
					shade_shape(
						PackedVector2Array([prev[j][0], column[j][0], column[j + 1][0], prev[j + 1][0]]),
						PackedColorArray([prev[j][1], column[j][1], column[j + 1][1], prev[j + 1][1]])
					)
			prev = column


## Red obstruction lamps on one flash clock. Painted once; a flash is
## only a change of the plane's opacity.
class Warning:
	extends "res://missions/tokyo/batch.gd"
	var lamps: Array = []
	var clock := Vector2(2., 0.)
	## Lamps a stray round put out, by where they stand.
	var out := {}

	## About thirty flashes a minute, as medium-intensity red lamps flash.
	## Each one swells, holds and fades instead of snapping on and off.
	static func flash(t: float, beat: Vector2) -> float:
		var u := fposmod(t / beat.x + beat.y, 1.) * beat.x
		return smoothstep(0., .2, u) * (1. - smoothstep(.55, 1.05, u))

	func _paint_plane() -> void:
		var lit := lamps.filter(func(each): return not out.has(each[0]))
		# All the halos first, so they draw as two runs of one texture.
		for each in lit:
			glow(each[0], 13. * each[1], Color(1., .1, .19, .5))
		for each in lit:
			glow(each[0], 4.2 * each[1], Color(1., .27, .27, .96))
		_flush()
		for each in lit:
			var at: Vector2 = each[0]
			dot(Color(1., .86, .8), at.x, at.y, .86 * each[1])


class Blocks:
	extends City
	## Where the crane's mast meets the roof.
	const CRANE := Roofs.Jib.CRANE
	## The video screen on the tower under the crane, in front of the
	## tower's own lamps.
	var billboard := preload("res://missions/tokyo/billboard.gd").new()
	## Steam off the near roofs and lightning glare on the glass towers.
	var rooftops := preload("res://missions/tokyo/rooftops.gd").new()
	## Televisions and lights going on and off in the towers' rooms, under
	## the lamps, the screen and the steam.
	var windows := preload("res://missions/tokyo/windows.gd").new()
	## The lift in the glass spire's core, over the rooms.
	var lift := preload("res://missions/tokyo/lift.gd").new()
	## Panes of the spire cracked by stray rounds, over the lift.
	var cracks := preload("res://missions/tokyo/cracks.gd").new()
	## The crane's slewing jib over the rooms, and the scaffold on its site
	## over the jib.
	var jib := Roofs.Jib.new()
	var site := Roofs.Site.new()
	## Sparks from stray rounds, over everything on the towers.
	var sparks := Sparks.new()
	## The monorail across the waterfront, over the rooms behind it and
	## under the crane.
	var monorail := preload("res://missions/tokyo/monorail.gd").new()
	## The LED ring round the glass spire's crown, under its red lamp.
	var crown := preload("res://missions/tokyo/crown.gd").new()
	## The Ferris wheel's turning rim and its lights, over the rooms behind
	## it and its A-frame, under the red lamps.
	var wheel := Wheel.new()
	# How many silhouettes had been painted when the spire was done, and
	# when the setback towers were.
	var _spire_after := 0
	var _setbacks_after := 0

	func _init() -> void:
		super()
		add_child(billboard)
		add_child(rooftops)
		add_child(windows)
		add_child(lift)
		add_child(cracks)
		add_child(jib)
		add_child(site)
		move_child(windows, 0)
		move_child(lift, 1)
		move_child(cracks, 2)
		move_child(jib, 3)
		move_child(site, 4)
		add_child(monorail)
		move_child(monorail, 3)
		add_child(crown)
		move_child(crown, 4)
		sparks.material = _additive()
		add_child(sparks)
		add_child(wheel)
		move_child(wheel, site.get_index() + 1)
		cracks.occluded = func(rect: Rect2, glass: int) -> bool:
			return covered(rect, _spire_after if glass == 0 else _setbacks_after)

	## A stray round reaching the towers, fired at a time and arriving at
	## another: the tint of its sparks if it strikes the crane's hook, a
	## cooling tower, the hotel sign, the video screen, its ticker, a red
	## lamp, the glass of the spire or the setback towers or the crane's
	## steel, or none.
	func pierce(at: Vector2, fired: float, arrive: float) -> Color:
		if rooftops.hook.pierce(at, fired, arrive):
			return STEEL
		if rooftops.pierce(at, arrive):
			return STEEL
		if billboard.pierce_neon(at, arrive):
			return TUBE
		if billboard.RECT.has_point(at):
			billboard.pierce(at - billboard.RECT.position, arrive)
			return PANEL
		if billboard.pierce_ticker(at, arrive):
			return PANEL
		if pierce_lamp(at, arrive):
			return LAMP
		if cracks.pierce(at, arrive):
			return PANEL
		if crane(at, arrive):
			return STEEL
		return Color.TRANSPARENT

	## Whether a point falls on the crane's mast or, where it has slewed to
	## at a time, its jib.
	static func crane(at: Vector2, at_time := 0.) -> bool:
		return Rect2(CRANE.x, CRANE.y - 37., 3.9, 75.).has_point(at) or Roofs.Jib.reach(at_time).has_point(at)

	# Hand the rooms nothing later covers to the windows.
	func _publish() -> void:
		super()
		var open := []
		for each in dark:
			if not covered(each[0], each[5]):
				open.append(each)
		windows.choose(open, billboard.RECT.merge(billboard.BAND))
		var free := []
		for each in unlit:
			if windows.VIEW.encloses(each[0]) and not covered(each[0], each[5]):
				free.append(each)
		windows.staff(free, billboard.RECT.merge(billboard.BAND))
		# The lift stops only where nothing in front of the spire hides the
		# cab or the light it throws down the shaft.
		var lowest: float = lift.TOP
		var y: float = lift.TOP
		while y + lift.CAB.y <= windows.VIEW.end.y:
			if covered(Rect2(lift.X - 1.9, y - 1., 3.8, lift.CAB.y + 10.), _spire_after):
				break
			lowest = y + lift.CAB.y
			y += lift.STOREY
		lift.setup(lowest)

	func _paint_plane() -> void:
		rng.seed = 24908
		var x := -385.
		while x < 710.:
			var w := rng.randf_range(31., 58.)
			var y := rng.randf_range(269., 327.)
			if x < 340 and x + w >= 276:
				y += 77.
			var crown := 1. if y < 300. and lot(x) < .72 else 0.
			slab(x, y, w, Color("162458").lerp(Color("304991"), rng.randf()), 1.11, crown)
			x += w - rng.randf_range(0., 4.)
		glow(V(319, 338), 195., "608cf747", .69)
		glow(V(227, 288), 124., "6986e055", .52)
		glow(V(-46, 303), 142., "e07cad59", .37)
		_crane(CRANE)
		for b in [V(95, 228), V(211, 279), V(360, 289), V(437, 243), V(-209, 209)]:
			slab(b.x, b.y, 42., Color("1a316a"), 1.12, 1.)
		_glass_spire(V(222, 224))
		_setbacks(V(357, 265))
		_site(V(437, 243))
		g("586bb904", "5f66c364", [-406, 260, 715, 260, 715, 455, -406, 455])
		_layer = 1
		x = -388.
		while x < 640.:
			var w := rng.randf_range(37., 68.)
			var y := rng.randf_range(296., 365.)
			if x < 353. and x + w > 273.:
				y = maxf(y, 337.)
			slab(x, y, w, Color("111945").lerp(Color("1e3574"), rng.randf()), 1.34)
			x += w - 4.
		glow(V(252, 351), 100., "ffa0696c", .29)
		glow(V(352, 380), 161., "73cdff68", .44)
		glow(V(221, 333), 126., "597ae45f", .36)
		glow(V(151, 368), 157., "998af854", .46)
		glow(V(330, 365), 264., "548cff68", .38)
		glow(V(410, 341), 124., "ff7b6c42", .43)
		_wheel_frame()
		_waterfront()
		for i in [-124, 9, 218, 277, 482]:
			glow(V(i, 391), 57., "87acf350", 1.33)
		g("5361a400", "4d66a991", [-408, 331, 655, 331, 655, 479, -408, 479])

	# The Ferris wheel's A-frame, painted with the towers so the
	# waterfront's rooflines hide its feet. Its turning parts and lights are
	# on planes of their own over the towers.
	func _wheel_frame() -> void:
		var hub := Wheel.HUB
		for side: float in [-1., 1.]:
			var foot := hub + Vector2(side * Wheel.SPLAY, Wheel.FEET - hub.y)
			p("1c2b62", [hub.x - .5, hub.y, hub.x + .5, hub.y, foot.x + .8, foot.y, foot.x - .8, foot.y])
			# The edge that faces the city catches its glow.
			l("41599ccc", [hub.x + side * .4, hub.y + 3., foot.x + side * .7, foot.y], .22)
		for y: float in [354., 381., 407.]:
			var half := Wheel.SPLAY * (y - hub.y) / (Wheel.FEET - hub.y)
			box("1a285c", hub.x - half, y - .35, half * 2., .7)

	# Distant rooflines seen between trains. The traffic at the foot of
	# the offices has almost merged into thin bands of coloured mist.
	func _waterfront() -> void:
		var x := -385.
		while x < 650.:
			var w := rng.randf_range(23., 44.)
			var y := rng.randf_range(351., 393.)
			var a := x + w * .33
			g("1c30627c", "30408a", [x, y, x + w, y, x + w, 479., x, 479.])
			solid(x, y, w, 479. - y)
			box("2e467691", a, y - 5., w * .45, 5.)
			box("18256071", a, y - 7., 2., 3.)
			for j in 6:
				var v := y + j * 5.6
				var color := "90bbfec3" if j % 3 else "ff9d70d9"
				for i in 4:
					if rng.randf() > .42:
						continue
					var u := x + w * (.12 + .19 * i)
					box(color, u, v + 3., w * .14, 1.34)
			if rng.randf() > .52:
				box("ffe5aec7", a, y + 9., w * .56, .92)
				glow(V(a + 9., y + 9.), w, "fe877270", .32)
			x += w + rng.randf_range(-6., 5.)
		glow(V(242., 416.), 189., "627df17c", .34)
		glow(V(343., 427.), 147., "f8828769", .28)
		glow(V(143., 432.), 119., "f8885264", .22)

	# The mast. The slewing jib with its lamps, and the hook hanging from
	# its trolley, are on planes of their own, so the jib can weathervane.
	# The jib's solid here is the widest the jib ever shows.
	func _crane(anchor: Vector2) -> void:
		place(anchor)
		box("2d427e", 0, -37, 3.9, 75)
		box("6082ac", 3., -37, .76, 21.)
		place(Vector2.ZERO)
		solid(anchor.x, anchor.y - 37., 3.9, 75.)
		solid(anchor.x - 66., anchor.y - 26., 95., 4.3)

	# The west tower is a curved glass shell. Counter-rotating ribs
	# follow its circumference, so the windows wrap to either side.
	func _glass_spire(anchor: Vector2) -> void:
		lamp(anchor + V(.5, -3.), 1., anchor.x)
		for i in 28:
			var y := i * 5.
			var a := 20. * sqrt(1. - pow((y - 88.) / 99., 2.))
			solid(anchor.x - a, anchor.y + y, a * 2., 5.1)
		place(anchor)
		for i in 28:
			var y := i * 5.
			var a := 20. * sqrt(1. - pow((y - 88.) / 99., 2.))
			var b := 20. * sqrt(1. - pow((y - 83.) / 99., 2.))
			g("122253", "435695", [-a, y, a, y, b, y + 5.1, -b, y + 5.1], 0)
			box("172559", -a, y, a * 2., .68)
			for j in 8:
				var lit := posmod(5 * j * j + i * i, 17) < 5
				var c := "95caffbb" if lit else "181d518a"
				if lit and i % 5 == 1:
					c = "ff9b5fc3"
				box(c, a * (.23 * j - .91), y + 1., a * .144, 1.29)
			_shaft(anchor, y)
			g("9ae5ff0a", "a7e4ff37", [a * .19, y, a * .68, y, b * .68, y + 5., b * .19, y + 5.], 0)
			l("7296ce", [a, y, b, y + 5.1], .48)
			for j in 4:
				for side: float in [-1., 1.]:
					var phase := i * .21 * side + j * PI * .5
					var next := phase + .21 * side
					var u := a * sin(phase)
					var w := b * sin(next)
					if cos(phase) > 0.:
						l("709dd476", [u, y, w, y + 5.], .56)
		box("152657", -6., -2.7, 13., 2.7)
		# The crown's LED ring is a node of its own; this is its housing.
		box("1c2a5e", -9., 1., 19., .94)
		glow(V(18., 66.), 28., "5985f66a", 3.)
		glow(V(-19., 96.), 31., "f060922f", 1.95)
		glow(V(4., 48.), 13., "7ecfff58", 3.)
		place(Vector2.ZERO)
		_spire_after = _solid.size()

	# The lift shaft in the spire's core, a storey at a time behind the
	# glass, with the machine room over it.
	func _shaft(anchor: Vector2, y: float) -> void:
		var x: float = lift.X - anchor.x
		var top: float = lift.TOP - anchor.y - 2.5
		if y + 5.1 <= top:
			return
		var from := maxf(y, top)
		box("0a1233a8", x - 1.9, from, 3.8, y + 5.1 - from)
		box("3d5aa038", x - 1.9, from, .3, y + 5.1 - from)
		box("3d5aa038", x + 1.6, from, .3, y + 5.1 - from)
		if from > y:
			box("141f4a", x - 2.3, from - 2., 4.6, 2.)
			box("ff9b5f90", x - 1.2, from - 1.3, 2.4, .5)

	# The two prongs catch different reflections of the moon.
	func _setbacks(anchor: Vector2) -> void:
		for i in 2:
			solid(anchor.x + i * 24., anchor.y + 2., 17., 77.)
			solid(anchor.x + i * 24. + 2., anchor.y - 4., 13., 35.)
			solid(anchor.x + i * 24. + 5., anchor.y - 9., 7., 6.)
		solid(anchor.x, anchor.y + 27., 41., 51.)
		place(anchor)
		for i in 2:
			var x := i * 24.
			g("122354", "2d4991", [x, 2., x + 17., 2., x + 17., 79., x, 79.], 0)
			box("253d81", x + 2., -4., 13., 35.)
			box("192456", x + 5., -9., 7., 6.)
			box("7898da", x + 2., -4., 13., 1.29)
			box("7ac3f6", x + 16., 2., .79, 76.)
			box("a5d4ff", x + 11., -3., 1., 5.)
			box("151d51", x + 2., -4., 4., 44.)
			for j in 4:
				var y := j * 7.4 + 4.
				var col := "78aff5ac" if j % 3 == i else "111d48ba"
				box(col, x + 2., y, 12.5, 1.59)
			for j in 4:
				box("689adc7d", x + 2.3 + j * 3.74, 3., .77, 25.)
			glow(V(x + 10., 2.), 13., "4291ff89")
			glow(V(x + 6., -10.), 7., "ff3e647d")
			box("ff6f6f", x + 6., -10., 1.4, 1.8)
		g("172456", "2a508e", [0., 27., 41., 27., 41., 78., 0., 78.], 0)
		for j in 8:
			var y := 29. + 5.7 * j
			for i in 8:
				var c := "94cbffab" if posmod(i * 7 + j * j, 13) < 5 else "1c2155"
				box(c, 2. + i * 4.8, y, 2.8, 1.94)
		box("6882c6", 0., 27., 41., 1.3)
		box("14204dbe", 0., 27., 8., 51.)
		box("102658", 0., 41., 41., 3.3)
		box("ffb584", 16., 42., 24., 1.23)
		glow(V(25., 42.), 19., "ff705b6c", .39)
		place(Vector2.ZERO)
		_setbacks_after = _solid.size()

	# The site's scaffold is painted on its own plane over the slewing jib.
	func _site(anchor: Vector2) -> void:
		solid(anchor.x, anchor.y - 15., 42., 17.)
