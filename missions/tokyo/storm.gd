extends "res://src/ink.gd"
## Lightning far out over the bay, between the cloud layer and the skyline,
## so the towers stand dark against it. Strikes follow a fixed timetable on
## the stage clock: a replay, pause or photo shows the same sky. Reduce
## flashes leaves one slow, dim glow and no bolt.
##
## Strikes go in threes: a bolt in open sky, then one down onto the lattice
## tower's lightning rod, which dims the tower's floodlights for a moment,
## then one that stays inside the cloud.
##
## Between strikes, sheet lightning flickers inside the cloud deck without
## a bolt or thunder: the light spreads through the cloud's own texture,
## and now and then a crawler runs along its base. Sheets keep clear of the
## strikes and are off with reduced flashes.
const FIRST := 23.
const GAP := 31.
const ROLL := 2.7
const PULSES := [Vector2(0., 1.), Vector2(.085, .55), Vector2(.21, .82), Vector2(.33, .3)]
# Cells in open sky between the skyline landmarks, clear of the moon, the
# lamp post and the HUD. Strikes on the tower use the mast instead.
const CELLS := [
	Vector2(252., 150.), Vector2(120., 165.), Vector2(484., 146.),
	Vector2(356., 152.), Vector2(190., 158.), Vector2(274., 148.),
]
# The tip of the tower's lightning rod in the bay's frame, and the cloud
# above it that lights up when the mast is struck.
const MAST := Vector2(311., 151.)
const OVER_MAST := Vector2(305., 104.)
const SHEET_FIRST := 7.
const SHEET_GAP := 10.5
const SHEET_PULSES := [Vector2(0., .55), Vector2(.11, 1.), Vector2(.27, .45), Vector2(.5, .3)]
const SHEET_PEAK := .8
# Inside the deck above the skyline; several sit behind the HUD at 1x and
# open up through the scope.
const SHEET_CELLS := [
	Vector2(560., 42.), Vector2(300., 96.), Vector2(700., 38.),
	Vector2(452., 58.), Vector2(222., 136.), Vector2(612., 118.),
]
var _light: Array[ImageTexture] = []
var flash := 0.
var sheet := 0.
var _k := -1
var _age := INF
var _quiet := false
var _n := -1
var _sheet_age := INF
var _bolt := 0.


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	# Upload both cloud profiles during scene setup, off the first strike.
	cloud_light(0)


static func strike_time(k: int) -> float:
	return FIRST + GAP * k + 7. * sin(k * 2.3)


# Sound takes longer from the further cells.
static func delay(k: int) -> float:
	return ROLL + .9 * fposmod(k * .618, 1.)


static func latest(t: float) -> int:
	var k := maxi(0, floori((t - FIRST) / GAP) + 1)
	while k > 0 and strike_time(k) > t:
		k -= 1
	return k if strike_time(k) <= t else -1


static func origin(k: int) -> Vector2:
	return OVER_MAST if on_tower(k) else CELLS[posmod(k, CELLS.size())]


static func on_tower(k: int) -> bool:
	return k >= 0 and k % 3 == 1


## A bolt's light at an age after it strikes: the return stroke and three
## restrikes down the same channel.
static func bolt_level(age: float) -> float:
	var level := 0.
	if age >= 0. and age < 1.3:
		for pulse in PULSES:
			if age >= pulse.x:
				level += pulse.y * exp(-(age - pulse.x) / .055)
	return level


static func sheet_origin(n: int) -> Vector2:
	return SHEET_CELLS[posmod(n * 5 + 2, SHEET_CELLS.size())]


static func sheet_time(n: int) -> float:
	return SHEET_FIRST + SHEET_GAP * n + 2.6 * sin(n * 1.9)


static func latest_sheet(t: float) -> int:
	var n := maxi(0, floori((t - SHEET_FIRST) / SHEET_GAP) + 1)
	while n > 0 and sheet_time(n) > t:
		n -= 1
	return n if sheet_time(n) <= t else -1


## A sheet that would fall within three seconds of a strike stays dark.
static func sheet_clear(n: int) -> bool:
	var at := sheet_time(n)
	var k := latest(at + 3.)
	return k < 0 or absf(strike_time(k) - at) > 3.


## The sheet's light at a moment: several soft surges, slower than a bolt.
static func sheet_level(t: float) -> float:
	var n := latest_sheet(t)
	if n < 0 or not sheet_clear(n):
		return 0.
	var age := t - sheet_time(n)
	if age > 1.3:
		return 0.
	var level := 0.
	for pulse in SHEET_PULSES:
		if age >= pulse.x:
			level += pulse.y * exp(-(age - pulse.x) / .09)
	return SHEET_PEAK * minf(level, 1.25)


# Light seen through cloud: a soft falloff broken up by billows. Baked once
# into two small textures owned by this sky. Release them with the scene.
func cloud_light(variant: int) -> ImageTexture:
	if _light.is_empty():
		for noise_seed in [4127, 9343]:
			var noise := FastNoiseLite.new()
			noise.seed = noise_seed
			noise.frequency = .05
			noise.fractal_octaves = 4
			var image := Image.create(128, 64, false, Image.FORMAT_RGBA8)
			for y in 64:
				for x in 128:
					var r := Vector2((x - 63.5) / 64., (y - 31.5) / 32.).length()
					var falloff := pow(1. - smoothstep(0., 1., r), 1.6)
					var billow := clampf(.5 + .9 * noise.get_noise_2d(x, y * 1.6), 0., 1.)
					image.set_pixel(x, y, Color(1., 1., 1., falloff * (.34 + .66 * billow * billow)))
			_light.append(ImageTexture.create_from_image(image))
	return _light[variant % _light.size()]


func present(t: float, reduced: bool) -> void:
	_quiet = reduced
	var k := latest(t)
	var age := t - strike_time(k) if k >= 0 else INF
	var level := 0.
	if age < 1.3:
		if reduced:
			level = .2 * smoothstep(0., .35, age) * (1. - smoothstep(.35, 1.2, age))
		else:
			level = bolt_level(age)
	var n := -1 if reduced else latest_sheet(t)
	var lit := 0. if reduced else sheet_level(t)
	if level == _bolt and k == _k and lit == sheet and n == _n:
		return
	_k = k
	_age = age
	_n = n
	_sheet_age = t - sheet_time(n) if n >= 0 else INF
	sheet = lit
	# Everything lit by the storm follows the brighter of the two; a sheet
	# deep in the cloud reaches the street more faintly than a bolt.
	flash = maxf(level, .6 * lit)
	_bolt = level
	queue_redraw()


func centre() -> Vector2:
	# Reflect the active source, including the first sheet before any bolt.
	return position + (sheet_origin(_n) if .6 * sheet > _bolt else origin(_k))


func _draw() -> void:
	if sheet > .002:
		_draw_sheet()
	if _bolt < .002 or _k < 0:
		return
	var at := origin(_k)
	# Light inside the cloud deck, then a broad lift of the whole bay sky.
	glow(at, 290., Color(.62, .7, 1., .52 * _bolt))
	glow(at + V(70, 90), 560., Color(.3, .36, .72, .3 * _bolt))
	if _quiet or _k % 3 == 2 or _age > .3:
		return
	if on_tower(_k):
		_strike_mast()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (_k + 3)
	var path := PackedVector2Array([at + V(18, -46)])
	var p := path[0]
	for i in 15:
		p += V(rng.randf_range(-9., 9.) - 1.6, rng.randf_range(11., 19.))
		path.append(p)
	var fork := PackedVector2Array([path[5]])
	var q := path[5]
	for i in 6:
		q += V(rng.randf_range(2., 11.), rng.randf_range(7., 13.))
		fork.append(q)
	var core := minf(1., _bolt * 1.3)
	for line in [path, fork]:
		draw_polyline(line, Color(.5, .62, 1., .26 * core), 6., true)
		draw_polyline(line, Color(.93, .96, 1., core), 1.3 if line == path else .8, true)


# The leader steps down out of the cloud, and the return stroke meets the
# lightning rod on top of the tower. Its swing narrows to the rod. Returns
# the channel, then a fork and a twig off it.
static func leader(k: int) -> Array[PackedVector2Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (k + 3)
	var start := MAST + Vector2(-34., -146.)
	var path := PackedVector2Array([start])
	for i in range(1, 15):
		var u := i / 15.
		var swing := (1. - u * u) * 8.
		path.append(start.lerp(MAST, u) + Vector2(rng.randf_range(-swing, swing), rng.randf_range(-2., 2.)))
	path.append(MAST)
	var fork := PackedVector2Array([path[4]])
	for i in 6:
		fork.append(fork[-1] + Vector2(rng.randf_range(-12., -4.), rng.randf_range(6., 11.)))
	var twig := PackedVector2Array([path[9]])
	for i in 4:
		twig.append(twig[-1] + Vector2(rng.randf_range(4., 10.), rng.randf_range(4., 9.)))
	return [path, fork, twig]


func _strike_mast() -> void:
	var lines := leader(_k)
	var core := minf(1., _bolt * 1.3)
	for line in lines.slice(1):
		draw_polyline(line, Color(.5, .62, 1., .2 * core), 4., true)
		draw_polyline(line, Color(.9, .94, 1., .7 * core), .6, true)
	draw_polyline(lines[0], Color(.5, .62, 1., .3 * core), 7., true)
	draw_polyline(lines[0], Color(.95, .97, 1., core), 1.6, true)


func _draw_sheet() -> void:
	var at := sheet_origin(_n)
	var light := cloud_light(_n)
	var size := V(430., 215.) * (1. + .12 * fposmod(_n * .37, 1.))
	draw_texture_rect(light, Rect2(at - size * .5, size), false, Color(.72, .8, 1., sheet))
	glow(at + V(0., 14.), 120., Color(.8, .86, 1., .4 * sheet), .55)
	# Every third sheet sends a crawler along the cloud base at its peak.
	if _n % 3 != 0 or _sheet_age < .08 or _sheet_age > .34:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 6151 * (_n + 5)
	var side := -1. if _n % 2 else 1.
	var path := PackedVector2Array([at + V(-side * 70., -4.)])
	for i in 14:
		path.append(path[-1] + V(side * rng.randf_range(9., 17.), rng.randf_range(-4., 4.5)))
	var branch := PackedVector2Array([path[6]])
	for i in 5:
		branch.append(branch[-1] + V(side * rng.randf_range(5., 11.), rng.randf_range(2., 7.)))
	var core := minf(1., sheet * 1.6)
	for line in [path, branch]:
		draw_polyline(line, Color(.55, .65, 1., .22 * core), 5., true)
		draw_polyline(line, Color(.9, .94, 1., .75 * core), .9 if line == path else .6, true)
