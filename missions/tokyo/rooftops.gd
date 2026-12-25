extends Node2D
## Life on the near towers across the bay: steam from a rooftop cooling
## tower, leaning away on the wind and lit warm from the streets below,
## and the cold glare a lightning flash leaves on the glass towers. Both
## follow the stage clock and the storm, so a replay shows the same sky.
## The steam is a dozen billowy puffs redrawn each frame from a sprite
## baked when the scene loads; the glare is painted once and only changes
## opacity. The steam bends with the same gusts that slant the rain, and
## a gust climbs the column as a kink. The crane's hook swings on its rope
## in the same gusts, and a stray round that strikes its block sets it
## swinging hard. With reduced flashes the wind holds steady. The crane is
## left free to slew for the night, so its jib weathervanes, swinging
## slowly as the wind backs and veers, and the hook's trolley rides it.
## A lightning flash shines through the steam: the plume goes cold white,
## the street's warm light on its belly drowns, and each puff glows on the
## side that faces the strike. A stray round that holes a cooling tower's
## housing sets steam jetting from the hole, out of the side it struck,
## while the plume above thins; the jet dies away as the tower bleeds down.
## Roof, height of the plume, its rate in rises a second and its seed.
const PLUMES := [
	[Vector2(505., 291.), 44., .085, 2.3],
]
const PUFFS := 12
# The body of the plume, and the light it takes from the streets below and
# the sky above.
const BODY := Color(.6, .62, .78)
const UNDER := Color(1., .72, .62)
const OVER := Color(.84, .9, 1.)
## A flash's light through the vapour.
const COLD := Color(.9, .94, 1.)
## A cooling tower's housing round each plume's foot, fan stack and all,
## where a round can hole it; the most holes one shows; puffs in a jet;
## and seconds a holed tower takes to bleed down to a third.
const HOUSING := Rect2(-5.5, -3.4, 11., 5.9)
const HOLES := 4
const JETS := 16
const BLEED := 14.
const Breeze := preload("res://src/air/breeze.gd")
var glare := Glare.new()
var hook := Hook.new()
var _steam := Steam.new()


func _ready() -> void:
	_steam.sprites = Steam.billows()
	add_child(_steam)
	add_child(hook)
	add_child(glare)


## The stage time, how bright the storm is, whether flashes are reduced
## and where the storm's light comes from, on the towers' plane.
func present(t: float, flash: float, reduced := false, source := Vector2(300., 130.)) -> void:
	_steam.t = t
	_steam.steady = reduced
	_steam.flash = clampf(flash, 0., 1.)
	_steam.source = source
	_steam.queue_redraw()
	hook.present(t, reduced)
	glare.modulate.a = clampf(flash, 0., 1.)


## A stray round reaching the near roofs, arriving at a time: whether it
## holes a cooling tower. Steam jets from the hole once the round arrives.
## It changes nothing in the contract.
func pierce(at: Vector2, arrive: float) -> bool:
	for j in PLUMES.size():
		var off: Vector2 = at - PLUMES[j][0]
		if HOUSING.has_point(off):
			if _steam.holes.size() < HOLES:
				_steam.holes.append([j, off, arrive])
			return true
	return false


## Whole towers and a still hook for a new attempt.
func mend() -> void:
	hook.calm()
	_steam.holes.clear()


## The crane's hook on its rope under the trolley. The gusts push it
## downwind and it sways back at its own slow beat. A round that strikes
## the block knocks it away from the side it hit, and the swing dies away
## over half a minute; a second knock adds to the first. It redraws only
## when it has moved.
class Hook:
	extends "res://src/ink.gd"
	## Where the trolley stands on the jib, as painted side on.
	const TROLLEY := Vector2(425.35, 229.)
	const ROPE := 17.1
	## Seconds a knock takes to die away to a third, the swing's beat and
	## the widest it may go.
	const DAMP := 6.
	const BEAT := 3.3
	const WIDEST := .5
	## How near the middle of the block a round must pass to strike it.
	const REACH := 2.1
	var t := 0.
	var steady := false
	## Each round that struck the block: when it arrives and how hard,
	## signed by the way it swings the hook.
	var knocks: Array[Vector2] = []
	var _drawn := Vector2.INF

	## Where the trolley is as the jib slews.
	static func trolley(at_time: float) -> Vector2:
		return Jib.turned(TROLLEY, at_time)

	## The rope's angle from plumb; positive swings the hook downwind.
	static func swing(at_time: float, still := false) -> float:
		if still:
			return 0.
		return (Steam.push(at_time - .6, TROLLEY.x) - 1.) * .26 + .035 * sin(at_time * TAU / 3.3)

	## Where the hook block hangs.
	static func block(at_time: float, still := false) -> Vector2:
		return trolley(at_time) + Vector2.DOWN.rotated(swing(at_time, still)) * ROPE

	## A knocked block swings out and back on its rope, dying away.
	static func knock(age: float, strength: float) -> float:
		if age < 0.:
			return 0.
		return strength * exp(-age / DAMP) * sin(age * TAU / BEAT)

	## The rope's angle from plumb as drawn: the wind's sway and any knocks.
	func angle(at_time: float) -> float:
		var sum := 0.
		for each in knocks:
			sum += knock(at_time - each.x, each.y)
		return swing(at_time, steady) + clampf(sum, -WIDEST, WIDEST)

	## The middle of the block as drawn.
	func centre(at_time: float) -> Vector2:
		var tilt := angle(at_time)
		return trolley(at_time) + Vector2.DOWN.rotated(tilt) * ROPE + Vector2(0., 1.1).rotated(tilt)

	## A stray round reaching the block, fired at a time and arriving at
	## another: whether it strikes. It knocks the block away from the side
	## it hits, harder the more it glances.
	func pierce(at: Vector2, fired: float, arrive: float) -> bool:
		var off := at - centre(fired)
		if off.length() > REACH:
			return false
		var glance := clampf(absf(off.x) / 1.5, 0., 1.)
		knocks.append(Vector2(arrive, (1. if off.x >= 0. else -1.) * (.14 + .24 * glance)))
		return true

	func calm() -> void:
		knocks.clear()
		_drawn = Vector2.INF
		queue_redraw()

	func present(at_time: float, still: bool) -> void:
		t = at_time
		steady = still
		var pose := Vector2(snappedf(angle(at_time), .002), snappedf(trolley(at_time).x, .02))
		if pose != _drawn:
			_drawn = pose
			queue_redraw()

	func _draw() -> void:
		var tilt := angle(t)
		var top := trolley(t)
		var end := top + Vector2.DOWN.rotated(tilt) * ROPE
		draw_line(top, end, Color("172762"), .69, true)
		draw_set_transform(end, tilt)
		box(Color("263969"), -1.5, -.4, 3., 3.)
		box(Color("1b2a5c"), -.4, 2.6, .8, .7)
		draw_set_transform(Vector2.ZERO)


## The tower crane's slewing parts: the jib and counter-jib, the cab, the
## counterweights and the ties to the tower head. Left free to slew for the
## night, the crane weathervanes: the wind holds the jib turned a little
## toward us, and it swings slowly as the wind backs and veers. Side on,
## it shortens and lengthens about the mast, darker the further it turns.
## The truss is painted once and only its width changes; its red lamps are
## redrawn where they have moved to, so they stay round. The mast stands
## still on the towers' own plane.
class Jib:
	extends Node2D
	## Where the mast meets the roof and the line through the mast the jib
	## turns about, in the towers' space.
	const CRANE := Vector2(453., 252.)
	const PIVOT := 454.95
	## How far the jib is turned from side on at rest, and how far the wind
	## swings it either way.
	const REST := .35
	const SWING := .28
	## Each red lamp: how far along from the mast and how high.
	const LAMPS := [Vector2(-64., -26.), Vector2(2., -37.), Vector2(27., -26.)]
	var truss := Truss.new()
	var lamps := Lamps.new()

	func _init() -> void:
		truss.position = Vector2(PIVOT, CRANE.y)
		add_child(truss)
		add_child(lamps)

	## How far the jib is turned from side on at a time.
	static func slew(at_time: float) -> float:
		return REST + .18 * sin(at_time * TAU / 127. + .4) + .1 * sin(at_time * TAU / 51. + 2.1)

	## How long the jib looks side on, from one at full length.
	static func span(at_time: float) -> float:
		return cos(slew(at_time))

	## Where a point on the jib, as painted side on in the towers' space,
	## shows at a time.
	static func turned(at: Vector2, at_time: float) -> Vector2:
		return Vector2(PIVOT + (at.x - PIVOT) * span(at_time), at.y)

	## Where the jib's steel is at a time, top chord to bottom.
	static func reach(at_time: float) -> Rect2:
		var from := turned(CRANE + Vector2(-66., 0.), at_time).x
		var to := turned(CRANE + Vector2(29., 0.), at_time).x
		return Rect2(from, CRANE.y - 26., to - from, 4.3)

	func present(at_time: float) -> void:
		var width := snappedf(span(at_time), .0005)
		if width == truss.scale.x:
			return
		truss.scale.x = width
		truss.modulate = Color.WHITE.darkened(.3 * sin(slew(at_time)))
		lamps.width = width
		lamps.queue_redraw()


## The jib's truss, painted side on about the slewing line.
class Truss:
	extends "res://missions/tokyo/batch.gd"

	func _paint_plane() -> void:
		place(Vector2(Jib.CRANE.x - Jib.PIVOT, 0.))
		box("2d427e", -66, -26, 95, 1.1)
		box("2d427e", -66, -22.8, 95, 1.1)
		for i in 15:
			var u := -66. + 6.3 * i
			l("2a407e", [u, -25., u + 3.1, -22.], .61)
			l("2a407e", [u + 3.1, -22., u + 6.3, -25.], .61)
		box("435a92", 2, -27, 21, 2.6)
		box("263969", -6, -22, 7, 6)
		box("fab174", -5.46, -20.74, 2.93, 1.44)
		box("384d82", 21, -23., 8., 7.)
		box("263969", 22, -20., 7., 4.)
		l("324179", [-64, -25, 2, -36], .76)
		l("324179", [2, -36, 28, -26], .91)
		l("324179", [2, -36, -34, -26], .56)
		place(Vector2.ZERO)


## The crane's red lamps, where the slewing jib has carried them.
class Lamps:
	extends "res://src/ink.gd"
	var width := 1.

	func _draw() -> void:
		for each: Vector2 in Jib.LAMPS:
			var at := Vector2(Jib.PIVOT + (Jib.CRANE.x + each.x - Jib.PIVOT) * width, Jib.CRANE.y + each.y)
			glow(at, 6., "fd32507f")
			box("ff7f61", at.x - .72, at.y - 1., 1.42, 1.38)


## The scaffold and hoarding round the crane's site, on the tower under it,
## painted over the jib's cab and counterweights as they swing behind it.
class Site:
	extends "res://missions/tokyo/batch.gd"
	const AT := Vector2(437., 243.)

	func _paint_plane() -> void:
		place(AT)
		box("223567", 14., -15., 10., 17.)
		for i in 3:
			var y := -9. + 5.84 * i
			box("172156", 0., y, 42., 1.41)
			for j in 6:
				var x := 1. + j * 7.42
				box("1a316a", x, y - 4.38, 1.47, 4.38)
		l("2c4378", [1., -9., 14., -3.], .93)
		l("2c4378", [28., -9., 39., -3.], .93)
		box("7f573c", 1., -3., 40., 1.)
		box("ff9c54", 16., -3., 22., 1.12)
		glow(V(28., -2.), 23., "ff83698a", .41)
		place(Vector2.ZERO)


class Steam:
	extends "res://src/ink.gd"
	var t := 0.
	var steady := false
	## How bright the storm is, from nought to one, and where it lights
	## from.
	var flash := 0.
	var source := Vector2(300., 130.)
	## Each hole a round has made: its plume, where it is from the plume's
	## foot and when the round arrived.
	var holes: Array = []
	var sprites: Array[ImageTexture] = []

	## How hard a hole blows at an age after the round arrives, from one
	## to nought as the tower bleeds down.
	static func pressure(age: float) -> float:
		if age < 0.:
			return 0.
		return exp(-age / BLEED) * (1. - smoothstep(40., 55., age))

	## Where a jet's puff is, how big and how dense. It leaves the hole the
	## way the housing's face turns there, a round near the middle holing
	## the face toward us, so its jet is short; then it slows, swells and
	## rises, bent downwind.
	static func jet(at_time: float, base: Vector2, off: Vector2, arrive: float, i: int, still := false) -> Array:
		var age := at_time - arrive
		var force := pressure(age)
		var p := fposmod(age * 1.7 + i / float(JETS), 1.)
		var side := clampf(off.x / 4., -1., 1.)
		var reach := (3. + 13. * force) * (.25 + .75 * absf(side))
		var out := 1. - (1. - p) * (1. - p)
		var gust := 1. if still else push(at_time, base.x)
		var at := base + off + Vector2(signf(side) * reach * out - p * p * (4. + 4. * gust), -p * p * 7. - out * 1.2)
		var radius := .8 + (1.6 + 4. * force) * pow(p, .8)
		var alpha := .8 * force * smoothstep(0., .03, p) * pow(1. - p, 1.2)
		return [at, radius, alpha, p]

	## How much of a plume still leaves by the top, its holes bleeding the
	## rest.
	func vent(j: int, at_time: float) -> float:
		var lost := 0.
		for hole in holes:
			if hole[0] == j:
				lost = maxf(lost, pressure(at_time - hole[2]))
		return 1. - .55 * lost

	## How hard the wind has blown over the last moment, against the
	## average: more than one in a gust, less in a lull.
	static func push(at_time: float, x: float) -> float:
		return Breeze.displacement(at_time, 1.2, x) / (-.75 * 1.2)

	## Where a puff is, how big and how dense, by plume and puff.
	static func puff(at_time: float, plume: int, i: int, steady := false) -> Array:
		var spec: Array = PLUMES[plume]
		var base: Vector2 = spec[0]
		var height: float = spec[1]
		var p := fposmod(at_time * spec[2] + i / float(PUFFS) + spec[3], 1.)
		var rise := p * height
		# The wind shears the column more the higher it climbs, and more
		# in a gust.
		# Older puffs felt the wind a little earlier, so a gust kinks the
		# column and the kink climbs it.
		var gust := 1. if steady else lerpf(1., push(at_time - p / spec[2] * .35, base.x), .85)
		var lean := (-rise * .22 - rise * rise * .006) * gust + 1.6 * sin(p * 5.3 + i * 1.7 + spec[3])
		# Dense where it leaves the stack, thinning as it spreads.
		var radius := 3.5 + 15. * sqrt(p)
		var alpha := .78 * smoothstep(0., .06, p) * pow(1. - p, 1.6)
		return [base + Vector2(lean, -rise), radius, alpha, p]

	## A puff's body, its belly's share of the street's warm light, and its
	## lit side's colour and share of its density, at a flash's brightness.
	## A flash shines through the vapour and drowns the street's glow.
	static func shade(lit: float) -> Array:
		return [BODY.lerp(COLD, .75 * lit), 1. - .8 * lit, OVER.lerp(Color.WHITE, lit), .42 + .5 * lit]

	## Where a puff's lit side sits from its middle: the sky's light on its
	## top, swinging round to face the strike as a flash takes over.
	static func rim(at: Vector2, r: float, lit: float, from: Vector2) -> Vector2:
		return Vector2(-.12, -.34).lerp((from - at).normalized() * .36, lit) * r

	## Soft, lumpy balls of vapour: a flat middle with a broken edge.
	static func billows() -> Array[ImageTexture]:
		var made: Array[ImageTexture] = []
		for noise_seed in [3371, 8807, 1453]:
			var noise := FastNoiseLite.new()
			noise.seed = noise_seed
			noise.frequency = .09
			noise.fractal_octaves = 3
			var image := Image.create(48, 48, false, Image.FORMAT_RGBA8)
			for y in 48:
				for x in 48:
					var d := Vector2(x - 23.5, y - 23.5) / 23.5
					var lump := noise.get_noise_2d(x, y)
					var edge := 1. - smoothstep(.42 + .22 * lump, 1., d.length())
					var body := .62 + .38 * clampf(.5 + lump, 0., 1.)
					image.set_pixel(x, y, Color(1., 1., 1., edge * body))
			made.append(ImageTexture.create_from_image(image))
		return made

	func _draw() -> void:
		if sprites.is_empty():
			sprites = billows()
		var look := shade(flash)
		var body: Color = look[0]
		var over: Color = look[2]
		for j in PLUMES.size():
			var base: Vector2 = PLUMES[j][0]
			# The vent: a squat cooling tower louvred down its face, with a
			# fan stack on top and a lit fan deck.
			box(Color(.11, .12, .2), base.x - 5., base.y - 1.5, 10., 4.)
			for k in 5:
				box(Color(.17, .19, .31), base.x - 4.3 + k * 1.9, base.y - 1., .9, 3.)
			box(Color(.26, .27, .4).lerp(COLD, .4 * flash), base.x - 5.5, base.y - 2.2, 11., .9)
			box(Color(.15, .16, .26), base.x - 3., base.y - 3.1, 6., 1.)
			box(Color(.3, .31, .45).lerp(COLD, .4 * flash), base.x - 3.2, base.y - 3.4, 6.4, .45)
			glow(base + V(0., -2.), 4., Color(UNDER, .35), .5)
			for hole in holes:
				if hole[0] == j and t >= hole[2]:
					var off: Vector2 = hole[1]
					dot(Color(.03, .03, .07), base.x + off.x, base.y + off.y, .45)
			var bled := vent(j, t)
			for i in PUFFS:
				var each := puff(t, j, i, steady)
				var at: Vector2 = each[0]
				var r: float = each[1]
				var a: float = each[2] * bled
				var p: float = each[3]
				if a < .004:
					continue
				var sprite := sprites[(i + j) % sprites.size()]
				# Each puff churns as it climbs and stretches on the wind.
				var turn := i * 1.9 + p * (2.4 if i % 2 else -2.)
				var stretch := Vector2(1. + .35 * p, 1. - .12 * p)
				var rect := Rect2(-r, -r, 2. * r, 2. * r)
				# A flash shows up the thin, fading top of the column.
				draw_set_transform(at, turn, stretch)
				draw_texture_rect(sprite, rect, false, Color(body, minf(1., a * (1. + .8 * flash * p))))
				draw_set_transform(at + V(0., .3 * r), turn, stretch * .8)
				var under := Color(UNDER, a * .55 * (1. - p) * look[1])
				draw_texture_rect(sprite, rect, false, under)
				draw_set_transform(at + rim(at, r, flash, source), turn, stretch * .62)
				draw_texture_rect(sprite, rect, false, Color(over, a * look[3]))
			_jets(j, base, body, over, look[3])
		draw_set_transform(Vector2.ZERO)

	# Steam jetting from each hole in a plume's tower, over the plume, with
	# a burst as the round goes in.
	func _jets(j: int, base: Vector2, body: Color, over: Color, lit: float) -> void:
		for hole in holes:
			var arrive: float = hole[2]
			if hole[0] != j or t < arrive:
				continue
			var off: Vector2 = hole[1]
			var age := t - arrive
			if age < .8:
				var r := 1.5 + 6. * smoothstep(0., .8, age)
				draw_set_transform(base + off + V(clampf(off.x / 4., -1., 1.) * 3. * age, -3. * age), age * 2.)
				draw_texture_rect(sprites[0], Rect2(-r, -r, 2. * r, 2. * r), false, Color(body, .8 * (1. - smoothstep(.1, .8, age))))
			for i in JETS:
				var each := jet(t, base, off, arrive, i, steady)
				var a: float = each[2]
				if a < .004:
					continue
				var at: Vector2 = each[0]
				var r: float = each[1]
				var p: float = each[3]
				var rect := Rect2(-r, -r, 2. * r, 2. * r)
				var sprite := sprites[(i + 1) % sprites.size()]
				draw_set_transform(at, i * 2.3 + p * 2., Vector2(1. + .5 * (1. - p), 1.))
				draw_texture_rect(sprite, rect, false, Color(body, a))
				draw_set_transform(at + rim(at, r, flash, source), i * 2.3, Vector2(.7, .7))
				draw_texture_rect(sprite, rect, false, Color(over, a * lit))


## Cold streaks down the glass towers, shown only by lightning.
class Glare:
	extends "res://missions/tokyo/batch.gd"

	func _paint_plane() -> void:
		var cold := Color(.78, .86, 1., .55)
		# The curved glass spire catches it down its sunward third.
		for y: float in [262., 300., 334.]:
			glow(V(222. - _half(y) * .55, y), 3.2, cold, 7.)
		glow(V(222. + _half(240.) * .2, 252.), 2.2, Color(cold, .35), 6.)
		# Both prongs of the setback tower and the screen tower's edge.
		for x: float in [361., 385.]:
			glow(V(x, 290.), 2.6, cold, 9.)
		glow(V(439.5, 300.), 1.8, Color(cold, .45), 14.)

	# The spire's half-width at a height, as Blocks shapes its shell.
	func _half(y: float) -> float:
		return 20. * sqrt(1. - pow((y - 224. - 88.) / 99., 2.))
