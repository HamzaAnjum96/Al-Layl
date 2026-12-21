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
## swinging hard. With reduced flashes the wind holds steady.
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
const Breeze := preload("res://src/air/breeze.gd")
var glare := Glare.new()
var hook := Hook.new()
var _steam := Steam.new()


func _ready() -> void:
	_steam.sprites = Steam.billows()
	add_child(_steam)
	add_child(hook)
	add_child(glare)


func present(t: float, flash: float, reduced := false) -> void:
	_steam.t = t
	_steam.steady = reduced
	_steam.queue_redraw()
	hook.present(t, reduced)
	glare.modulate.a = clampf(flash, 0., 1.)


## The crane's hook on its rope under the trolley. The gusts push it
## downwind and it sways back at its own slow beat. A round that strikes
## the block knocks it away from the side it hit, and the swing dies away
## over half a minute; a second knock adds to the first. It redraws only
## when it has moved.
class Hook:
	extends "res://src/ink.gd"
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
	var _drawn := INF

	## The rope's angle from plumb; positive swings the hook downwind.
	static func swing(at_time: float, still := false) -> float:
		if still:
			return 0.
		return (Steam.push(at_time - .6, TROLLEY.x) - 1.) * .26 + .035 * sin(at_time * TAU / 3.3)

	## Where the hook block hangs.
	static func block(at_time: float, still := false) -> Vector2:
		return TROLLEY + Vector2.DOWN.rotated(swing(at_time, still)) * ROPE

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
		return TROLLEY + Vector2.DOWN.rotated(tilt) * ROPE + Vector2(0., 1.1).rotated(tilt)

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
		_drawn = INF
		queue_redraw()

	func present(at_time: float, still: bool) -> void:
		t = at_time
		steady = still
		var tilt := snappedf(angle(at_time), .002)
		if tilt != _drawn:
			_drawn = tilt
			queue_redraw()

	func _draw() -> void:
		var tilt := angle(t)
		var end := TROLLEY + Vector2.DOWN.rotated(tilt) * ROPE
		draw_line(TROLLEY, end, Color("172762"), .69, true)
		draw_set_transform(end, tilt)
		box(Color("263969"), -1.5, -.4, 3., 3.)
		box(Color("1b2a5c"), -.4, 2.6, .8, .7)
		draw_set_transform(Vector2.ZERO)


class Steam:
	extends "res://src/ink.gd"
	var t := 0.
	var steady := false
	var sprites: Array[ImageTexture] = []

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
		for j in PLUMES.size():
			var base: Vector2 = PLUMES[j][0]
			# The vent: a squat cooling tower with a lit fan deck.
			box(Color(.11, .12, .2), base.x - 5., base.y - 1.5, 10., 4.)
			box(Color(.26, .27, .4), base.x - 5.5, base.y - 2.2, 11., .9)
			glow(base + V(0., -2.), 4., Color(UNDER, .35), .5)
			for i in PUFFS:
				var each := puff(t, j, i, steady)
				var at: Vector2 = each[0]
				var r: float = each[1]
				var a: float = each[2]
				var p: float = each[3]
				if a < .004:
					continue
				var sprite := sprites[(i + j) % sprites.size()]
				# Each puff churns as it climbs and stretches on the wind.
				var turn := i * 1.9 + p * (2.4 if i % 2 else -2.)
				var stretch := Vector2(1. + .35 * p, 1. - .12 * p)
				draw_set_transform(at, turn, stretch)
				draw_texture_rect(sprite, Rect2(-r, -r, 2. * r, 2. * r), false, Color(BODY, a))
				draw_set_transform(at + V(0., .3 * r), turn, stretch * .8)
				var under := Color(UNDER, a * .55 * (1. - p))
				draw_texture_rect(sprite, Rect2(-r, -r, 2. * r, 2. * r), false, under)
				draw_set_transform(at + V(-.12 * r, -.34 * r), turn, stretch * .62)
				draw_texture_rect(sprite, Rect2(-r, -r, 2. * r, 2. * r), false, Color(OVER, a * .42))
		draw_set_transform(Vector2.ZERO)


## Cold streaks down the glass towers, shown only by lightning.
class Glare:
	extends "res://src/batch/plane.gd"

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
