extends Node2D
## A video screen on the face of the tower under the crane, across the bay.
## Eight painted programmes take turns: a rain forecast, a soda advert, a
## koi pond, a lucky cat beckoning in the passers-by for a pachinko
## parlour, a rain radar whose loop marches the storm across the bay
## towards the city, a night aquarium where jellyfish hover and pulse, a
## summer fireworks display over a river, each burst lighting the water,
## and a ramen advert, chopsticks lifting the noodles out of a steaming
## bowl. Each is a static plane, so a change is a cross-fade of opacity; the
## cat's paw swings on a plane of its own, each jellyfish, each burst and
## its light in the river and each wisp of the ramen's steam is a plane,
## the noodles are drawn live, and
## each frame of the radar's loop is a plane, with a bright refresh line wiping down
## the panel as the next one comes up. Each programme carries its own spill of coloured light
## onto the facade and a bloom around the bezel. Through the scope the
## picture resolves into a grid of LEDs; at 1x the grid's mipmaps blend it
## into an even tint instead of stripes. The rotation follows the stage
## clock. With reduced flashes the fades are slower and there is no
## refresh line. Rain runs down the glass and drips off the bezel, and the
## rain falling in front of the panel catches its light. An amber news
## ticker runs along a band under the panel. The tower is on the lattice
## tower's grid: when lightning strikes the mast the picture tears, the
## panel and its ticker go dark, and the refresh line brings the picture
## back. With reduced flashes the screen rides the strike out. A round that
## misses everything near and crosses the bay to the panel holes the glass:
## the LEDs round it die, cracks run out from it and one row or column
## sticks on a single colour. It changes nothing in the contract.
const RECT := Rect2(441., 255., 34., 27.)
const Sight := preload("res://missions/tokyo/sight.gd")
const HOLD := 6.
const SHOWS := 8
const FADE := .55
const SLOW := 1.6
# One LED cell, in panel units.
const PITCH := .75
## The news ticker's band under the panel.
const BAND := Rect2(438., 288.2, 40., 4.16)
var programmes: Array = []
## The panel with no picture, under the programmes, and the tear across
## the picture as the supply surges.
var unlit := Unlit.new()
var tear := Tear.new()
## Holes from stray rounds, over the picture and under the rain.
var scar := Scar.new()
var scan := Scan.new()
var glass := Glass.new()
var ticker := Ticker.new()
var neon := Neon.new()
var fault := Neon.new()
## Each glyph of the hotel sign a stray round broke, and when it arrives.
var breaks: Array[Vector2] = []
var _frame := Frame.new()


func _ready() -> void:
	# Haze across the bay mutes the panel a little.
	modulate = Color(.9, .92, 1.)
	add_child(unlit)
	var grid := Face.led_grid()
	for kind in SHOWS:
		var show := Programme.new()
		show.kind = kind
		show.grid = grid
		show.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		show.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		programmes.append(show)
		add_child(show)
	tear.visible = false
	add_child(tear)
	add_child(scar)
	add_child(_frame)
	add_child(ticker)
	add_child(scan)
	glass.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(glass)
	fault.faulty = true
	add_child(neon)
	add_child(fault)


static func turn() -> float:
	return HOLD + FADE


## How hard a strike's surge tears the picture, and how far the panel has
## gone dark, by the seconds since the strike.
static func surge(since: float) -> Vector2:
	if since < 0. or since > 2.:
		return Vector2.ZERO
	var torn := smoothstep(.02, .05, since) * (1. - smoothstep(.14, .2, since))
	var out := smoothstep(.12, .2, since) * (1. - smoothstep(.95, 1.45, since))
	return Vector2(torn, out)


static func hashed(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.)


## A stray round that reaches the panel, in panel space, and when it arrives.
func pierce(at: Vector2, arrive: float) -> void:
	if scar.holes.size() < Scar.MOST:
		scar.holes.append(Vector3(at.x, at.y, arrive))
		scar.queue_redraw()


## A stray round reaching the hotel sign, and when it arrives: whether it
## breaks a glyph's tube.
func pierce_neon(at: Vector2, arrive: float) -> bool:
	var k := Neon.glyph(at)
	if k < 0:
		return false
	breaks.append(Vector2(k, arrive))
	return true


## A stray round reaching the news ticker, and when it arrives: whether it
## kills a stretch of its dots.
func pierce_ticker(at: Vector2, arrive: float) -> bool:
	if not BAND.grow(.4).has_point(at):
		return false
	ticker.dead.append(Vector2(clampf(at.x, BAND.position.x, BAND.end.x), arrive))
	ticker.queue_redraw()
	return true


## A fresh panel, ticker and sign for a new attempt.
func mend() -> void:
	scar.clear()
	breaks.clear()
	ticker.dead.clear()
	ticker.queue_redraw()


## The programme on screen, the one coming up and how far the change has got.
static func schedule(t: float, reduced := false) -> Vector3:
	var u := fposmod(t, turn() * SHOWS)
	var k := floori(u / turn())
	var into := u - k * turn()
	var lead := SLOW if reduced else FADE
	var change := smoothstep(turn() - lead, turn(), into)
	return Vector3(k, (k + 1) % SHOWS, change)


## Seconds since lightning struck the lattice tower's mast, or INF; never
## a strike with reduced flashes.
func present(t: float, reduced: bool, since := INF) -> void:
	var now := schedule(t, reduced)
	var k := int(now.x)
	var next := int(now.y)
	var change := now.z
	for i in programmes.size():
		programmes[i].visible = i == k or (i == next and change > 0.)
		programmes[i].modulate.a = 1.
	if change > 0.:
		# A later programme draws over the current one; the first one sits
		# under the last, so the last fades away to reveal it.
		if next > k:
			programmes[next].modulate.a = change
		else:
			programmes[k].modulate.a = 1. - change
	var lucky: Programme = programmes[Programme.LUCKY]
	if lucky.visible:
		lucky.beckon(t)
	var radar: Programme = programmes[Programme.RADAR]
	if radar.visible:
		radar.loop(t, reduced)
	var tank: Programme = programmes[Programme.JELLY]
	if tank.visible:
		tank.drift(t)
	var hanabi: Programme = programmes[Programme.HANABI]
	if hanabi.visible:
		hanabi.fire(t, reduced)
	var ramen: Programme = programmes[Programme.RAMEN]
	if ramen.visible:
		ramen.serve(t)
	var hit := surge(since)
	var live := 1. - hit.y
	if hit.y > 0.:
		for show in programmes:
			show.modulate.a *= live
	ticker.modulate.a = live
	tear.visible = hit.x > .01
	if tear.visible:
		tear.modulate.a = hit.x
		tear.position.y = (hashed(floorf(t * 30.)) - .5) * 5.
	# A round arriving jolts the picture for a few frames.
	var struck := scar.since(t)
	if not reduced and struck >= 0. and struck < .14:
		tear.visible = true
		tear.modulate.a = maxf(tear.modulate.a if hit.x > .01 else 0., 1. - struck / .14) * live
		tear.position.y = (hashed(floorf(t * 30.) + 7.) - .5) * 5.
	scar.present(t, live, reduced)
	var broken := 0
	for each in breaks:
		if each.y <= t:
			broken |= 1 << int(each.x)
	if broken != neon.broken:
		neon.broken = broken
		fault.broken = broken
		neon.queue_redraw()
		fault.queue_redraw()
	fault.modulate.a = 1. if reduced else Neon.flicker(t)
	scan.visible = not reduced and change > 0. and change < 1.
	if scan.visible:
		scan.position.y = change * RECT.size.y
		scan.modulate.a = sin(PI * change)
	# Back from the surge behind the refresh line.
	var back := smoothstep(.95, 1.45, since)
	if since > .95 and back < 1.:
		scan.visible = true
		scan.position.y = back * RECT.size.y
		scan.modulate.a = sin(PI * back)
	# The water takes its light from whatever is on screen.
	var spill: Color = Programme.SPILL[k].lerp(Programme.SPILL[next], change)
	spill = spill.lerp(Color(.16, .2, .36), hit.y)
	glass.tint = Color(spill, 1.)
	glass.t = t
	if Sight.shown(glass).intersects(Glass.REACH):
		glass.queue_redraw()
	ticker.present(t)


class Face:
	extends "res://src/batch/plane.gd"
	var grid: ImageTexture

	## One LED cell: a round emitter in a dark mask, with mipmaps so a
	## distant panel averages to an even tint.
	static func led_grid() -> ImageTexture:
		var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		for y in 8:
			for x in 8:
				var d := Vector2(x - 3.5, y - 3.5).length()
				image.set_pixel(x, y, Color(0., 0., .04, smoothstep(2.5, 3.8, d)))
		image.generate_mipmaps()
		return ImageTexture.create_from_image(image)

	func _rgb(top: Variant, bottom: Variant, axis := 1) -> void:
		g(top, bottom, [0., 0., RECT.size.x, 0., RECT.size.x, RECT.size.y, 0., RECT.size.y], axis)

	# The LED mask over the whole picture, in panel space.
	func _leds(alpha: float) -> void:
		if grid == null:
			return
		var cell := PITCH / 8.
		place(RECT.position, 0., Vector2(cell, cell))
		draw_texture_rect(grid, Rect2(Vector2.ZERO, RECT.size / cell), true, Color(1., 1., 1., alpha))
		place(RECT.position)

	# The picture is brightest in the middle, as a backlit panel is.
	func _falloff(alpha: float) -> void:
		var w := RECT.size.x
		var h := RECT.size.y
		var dark := Color(0., 0., .04, alpha)
		var clear := Color(0., 0., .04, 0.)
		g(dark, clear, [0., 0., w, 0., w, 4., 0., 4.])
		g(clear, dark, [0., h - 5., w, h - 5., w, h, 0., h])
		g(dark, clear, [0., 0., 4., 0., 4., h, 0., h], 0)
		g(clear, dark, [w - 4., 0., w, 0., w, h, w - 4., h], 0)

	# Light bleeding past the bezel into the wet air, falling off outwards.
	func _bloom(tint: Color, width: float, alpha: float) -> void:
		var a := RECT.position - Vector2.ONE
		var b := RECT.end + Vector2(1., 1.2)
		var o := Vector2(width, width)
		var lit := Color(tint, alpha)
		var gone := Color(tint, 0.)
		var corners := [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
		var outer := [a - o, Vector2(b.x + o.x, a.y - o.y), b + o, Vector2(a.x - o.x, b.y + o.y)]
		for i in 4:
			var j := (i + 1) % 4
			shade_shape(
				PackedVector2Array([corners[i], corners[j], outer[j], outer[i]]),
				PackedColorArray([lit, lit, gone, gone])
			)

	func _stroke(c: Variant, points: Array, width: float) -> void:
		for i in range(0, points.size() - 2, 2):
			l(c, [points[i], points[i + 1], points[i + 2], points[i + 3]], width)

	# A hard-edged ellipse, so a shape keeps its edge under the LED mask.
	func _oval(c: Variant, at: Vector2, rx: float, ry: float) -> void:
		var rim := PackedVector2Array()
		for i in 28:
			rim.append(at + Vector2.from_angle(TAU * i / 28.) * Vector2(rx, ry))
		fill_shape(rim, paint(c))

	# A rounded bar from one end to the other.
	func _capsule(c: Variant, a: Vector2, b: Vector2, r: float) -> void:
		var along := (b - a).angle()
		var rim := PackedVector2Array()
		for i in 13:
			rim.append(b + Vector2.from_angle(along - PI * .5 + PI * i / 12.) * r)
		for i in 13:
			rim.append(a + Vector2.from_angle(along + PI * .5 + PI * i / 12.) * r)
		fill_shape(rim, paint(c))


class Programme:
	extends Face
	enum { FORECAST, SODA, KOI, LUCKY, RADAR, JELLY, HANABI, RAMEN }
	const SPILL := [
		Color(.36, .55, 1., .3), Color(1., .42, .62, .3), Color(.3, .86, .92, .26), Color(1., .5, .26, .3),
		Color(.3, .62, .9, .26), Color(.5, .45, 1., .28), Color(.88, .62, .7, .26), Color(1., .36, .2, .3)
	]
	## The ramen advert's name, ラーメン, as strokes in a cell 2.6 wide and
	## 3.3 tall, one list a character, and where it sits on the panel.
	const RAMEN_NAME := [
		[[.55, .25, 2.05, .25], [.3, 1.15, 2.35, 1.15, 2.05, 2.35, .9, 3.3]],
		[[.15, 1.7, 2.45, 1.7]],
		[[2.25, .15, 1.85, 1.5, .35, 3.25], [.65, 1.05, 2.45, 2.75]],
		[[.45, .55, 1., 1.15], [.35, 3.2, 1.65, 2.6, 2.5, .85]],
	]
	const RAMEN_LABEL := Rect2(1.4, 1.3, 11.9, 3.6)
	## The middle of the ramen bowl's rim, the rim's half-width and
	## half-depth, and the broth's inside it, a little lower.
	const BOWL := Vector2(18., 15.6)
	const LIP := Vector2(12.2, 3.1)
	const SOUP := Vector2(11.2, 2.55)
	const BROTH := Vector2(18., 16.05)
	## The fireworks programme's name, 花火, as strokes in a cell 2.6 wide
	## and 3.3 tall, one list a character.
	const HANABI_NAME := [
		[[.1, .55, 2.5, .55], [.75, .1, .75, 1.], [1.85, .1, 1.85, 1.], [1., 1.25, .3, 2.25], [.62, 1.85, .62, 3.3],
			[2.25, 1.45, 1.1, 2.25], [1.4, 1.3, 1.4, 3.05, 2.5, 3.05, 2.5, 2.6]],
		[[.35, 1., .7, 1.75], [2.25, .95, 1.85, 1.75], [1.3, .1, 1.3, 1.9, .15, 3.3], [1.3, 1.9, 2.55, 3.3]],
	]
	## Where the name sits on the panel, clear of the bursts.
	const LABEL := Rect2(1.2, 1.2, 6.4, 4.)
	## The top of the far bank's embankment, and the river's edge under it.
	const BANK := 17.6
	const WATER := 18.2
	## The aquarium's name, クラゲ, as strokes in a cell 2.6 wide and 3.3
	## tall, one list a character.
	const KURAGE := [
		[[1.1, 0., .2, 1.5], [.7, .55, 2.5, .55, 2.15, 1.9, .9, 3.3]],
		[[.5, .1, 2.1, .1], [.1, 1.2, 2.5, 1.2, 2.2, 2.4, 1., 3.3]],
		[[1., 0., .1, 1.7], [.55, .95, 2.6, .95], [1.75, .95, 1.75, 2., .75, 3.3], [2.55, -.35, 2.75, .2], [3., -.45, 3.2, .1]],
	]
	## The coast of the radar's map, the land below it and an island out in
	## the bay, in panel space.
	const COAST := [
		0., 4., 6.5, 4., 7.2, 5.6, 6.2, 7.4, 7.8, 9.6, 10.6, 11.2, 12.2, 13.8, 15.6, 15.2,
		19.4, 17.6, 24.2, 18.2, 28.6, 20.4, 34., 20.8,
	]
	const ISLAND := [25.5, 8.2, 27.8, 7.6, 29.2, 8.8, 27.6, 10.1, 25.8, 9.7]
	## Where the city is on the radar's map.
	const HOME := Vector2(12.2, 16.4)
	var kind := FORECAST
	## The lucky cat's raised paw, on its own plane under the LED mask.
	var paw: Paw = null
	## The radar's loop, a plane a frame under the LED mask.
	var echoes: Array[Echo] = []
	## The aquarium's jellyfish, a plane each under the LED mask.
	var jellies: Array[Jelly] = []
	## The fireworks: each shell's burst and its light in the river are a
	## plane each, and the climbing shells and the pops are drawn live, all
	## under the LED mask.
	var bursts: Array[Burst] = []
	var ripples: Array[Ripple] = []
	var launch: Launch = null
	## The ramen's chopsticks and noodles, drawn live, and its steam, a
	## plane each wisp, all under the LED mask.
	var lift: Lift = null
	var wisps: Array[Wisp] = []

	func _ready() -> void:
		if kind == LUCKY:
			paw = Paw.new()
			paw.position = RECT.position + Paw.ELBOW
			add_child(paw)
		if kind == RADAR:
			for frame in Echo.FRAMES:
				var echo := Echo.new()
				echo.frame = frame
				echo.visible = frame == 0
				echoes.append(echo)
				add_child(echo)
		if kind == JELLY:
			for i in Jelly.SWARM.size():
				var jelly := Jelly.new()
				jelly.home = RECT.position + Jelly.SWARM[i][0]
				jelly.size = Jelly.SWARM[i][1]
				jelly.tint = Jelly.SWARM[i][2]
				jelly.key = i * .37
				jelly.position = jelly.home
				jellies.append(jelly)
				add_child(jelly)
		if kind == HANABI:
			for i in Burst.SALVO.size():
				var ripple := Ripple.new()
				ripple.slot = i
				ripple.position = RECT.position + Vector2(Burst.SALVO[i][0].x, WATER)
				ripple.visible = false
				ripples.append(ripple)
				add_child(ripple)
			for i in Burst.SALVO.size():
				var burst := Burst.new()
				burst.slot = i
				burst.home = RECT.position + Burst.SALVO[i][0]
				burst.position = burst.home
				burst.visible = false
				bursts.append(burst)
				add_child(burst)
			launch = Launch.new()
			add_child(launch)
		if kind == RAMEN:
			lift = Lift.new()
			add_child(lift)
			for i in Wisp.PLUMES.size():
				var wisp := Wisp.new()
				wisp.slot = i
				wisp.visible = false
				wisps.append(wisp)
				add_child(wisp)
		# The LED mask lies over the picture and anything moving on it.
		var mask := Mask.new()
		mask.grid = grid
		add_child(mask)

	## Curl the paw forward and lift it back, foreshortened as it tips
	## towards the street.
	func beckon(t: float) -> void:
		if paw == null:
			return
		var curl := Paw.curl(t)
		paw.rotation = .2 * curl - .05
		paw.scale = Vector2(1., 1. - .3 * curl)

	## Let the aquarium's jellyfish hover, beat and sway for a time.
	func drift(t: float) -> void:
		for jelly in jellies:
			jelly.drift(t)

	## Climb, burst, burn and fade each shell for a time, and light the
	## river under each burst. Reduced flashes bloom a burst in slowly with
	## no pop of white.
	func fire(t: float, reduced := false) -> void:
		for i in bursts.size():
			bursts[i].fire(Burst.age(t, i) - Burst.RISE, reduced)
			ripples[i].visible = bursts[i].visible
			ripples[i].modulate.a = bursts[i].modulate.a * .8
		launch.t = t
		launch.reduced = reduced
		launch.queue_redraw()

	## Lift the noodles and let the steam rise for a time.
	func serve(t: float) -> void:
		lift.t = t
		lift.queue_redraw()
		for wisp in wisps:
			wisp.rise(t)

	## Step the radar's loop on to the frame for a time. With reduced
	## flashes it holds the latest frame.
	func loop(t: float, reduced := false) -> void:
		var shown := Echo.FRAMES - 1 if reduced else Echo.frame_at(t)
		for i in echoes.size():
			echoes[i].visible = i == shown

	func _paint_plane() -> void:
		var middle := RECT.get_center()
		glow(middle, 66., SPILL[kind], .8)
		glow(middle + V(0., 30.), 34., Color(SPILL[kind], SPILL[kind].a * .6), 1.4)
		var bloom: Color = SPILL[kind].lightened(.25)
		_bloom(bloom, 7., .2)
		_bloom(bloom, 2.4, .42)
		place(RECT.position)
		match kind:
			FORECAST:
				_forecast()
			SODA:
				_soda()
			KOI:
				_koi()
			LUCKY:
				_lucky()
			RADAR:
				_radar()
			JELLY:
				_tank()
			HANABI:
				_river()
			RAMEN:
				_ramen()
		place(Vector2.ZERO)

	# Fireworks over a river on a summer night: the sky warmer toward the
	# city, the smoke of the shells hanging in it, a low skyline on the far
	# bank with its windows lit and lanterns along the embankment, the river
	# catching all of it, and the name in warm light. The bursts, their
	# light in the water and the climbing shells are drawn over it.
	func _river() -> void:
		_rgb("060a24", "2a1c47")
		glow(V(17., BANK), 20., Color(1., .55, .45, .14), .35)
		for each in [[V(10.5, 9.), 7., .07], [V(21.5, 7.), 8., .06], [V(28., 11.5), 5., .05], [V(15., 13.5), 9., .05]]:
			glow(each[0], each[1], Color(.66, .6, .86, each[2]), .5)
		# The far bank's skyline, its windows and a tower's red lamp.
		var x := 0.
		var k := 0
		while x < RECT.size.x:
			var w := 1.6 + 2.2 * fposmod(k * .618 + .2, 1.)
			var h := .9 + 2.6 * fposmod(k * .382 + .55, 1.)
			box("0b0c22", x, BANK - h, w + .05, h)
			for j in int(w / .7):
				for row in int(h / .6):
					if fposmod(k * 7.1 + j * 3.3 + row * 1.9, 1.) < .3:
						box(Color(1., .82, .55, .55), x + .25 + j * .7, BANK - h + .3 + row * .6, .26, .2)
			x += w
			k += 1
		box("0b0c22", 30.6, BANK - 5.2, .7, 5.2)
		dot(Color(1., .25, .3, .9), 30.95, BANK - 5.4, .22)
		# The embankment, with paper lanterns strung along it.
		box("120f2a", 0., BANK, RECT.size.x, WATER - BANK)
		for i in 15:
			var at := V(1.1 + i * 2.3, BANK + .15)
			glow(at, .9, Color(1., .6, .3, .3), 1.)
			dot(Color(1., .7, .4, .95), at.x, at.y, .2)
		# The river: dark water broken by ripples that catch the sky, and the
		# lanterns drawn out in it.
		g("0d1338", "03051a", [0., WATER, RECT.size.x, WATER, RECT.size.x, RECT.size.y, 0., RECT.size.y])
		for i in 15:
			for j in 5:
				var y := WATER + .5 + j * 1.25
				box(Color(1., .62, .32, .3 - .05 * j), 1.1 + i * 2.3 - .35 + .25 * sin(i + j * 2.), y, .7 - .1 * j, .16)
		for i in 22:
			var at := V(fposmod(i * 5.31, 32.) + 1., WATER + 1. + fposmod(i * 3.17, 7.5))
			box(Color(.55, .62, 1., .1), at.x, at.y, 1.2 + fposmod(i * .7, 1.6), .12)
		# The name, with a warm haze round its strokes.
		for pass_ink in [[Color(1., .55, .3, .24), .78], [Color("ffe9c2"), .3]]:
			for k_char in HANABI_NAME.size():
				for stroke_at in HANABI_NAME[k_char]:
					var at := []
					for i in range(0, stroke_at.size(), 2):
						at.append_array([LABEL.position.x + .3 + k_char * 3. + stroke_at[i], LABEL.position.y + .35 + stroke_at[i + 1]])
					_stroke(pass_ink[0], at, pass_ink[1])

	# A bowl of ramen on a counter under a red sunburst: a black lacquer
	# bowl with a red band, golden broth with chashu, a halved egg, naruto,
	# nori, bamboo shoots and spring onion, and the name in warm light. The
	# chopsticks, the noodles they lift and the steam are drawn over it.
	func _ramen() -> void:
		_rgb("a3241a", "300807")
		# The sunburst's rays, cut to the panel.
		var frame := PackedVector2Array([V(0., 0.), V(RECT.size.x, 0.), RECT.size, V(0., RECT.size.y)])
		for k in 12:
			var a := TAU * k / 12. + .13
			var wedge := PackedVector2Array([BOWL, BOWL + Vector2.from_angle(a) * 60., BOWL + Vector2.from_angle(a + TAU / 24.) * 60.])
			for piece in Geometry2D.intersect_polygons(wedge, frame):
				fill_shape(piece, Color(1., .66, .4, .1))
		glow(BOWL + V(0., -1.5), 12., Color(1., .8, .5, .32), .7)
		# The counter, and the bowl's shadow on it.
		g("4a2210", "1e0c06", [0., 23.4, RECT.size.x, 23.4, RECT.size.x, RECT.size.y, 0., RECT.size.y])
		box(Color(1., .7, .45, .28), 0., 23.4, RECT.size.x, .25)
		_oval(Color(0., 0., 0., .4), V(18.3, 25.), 10.5, 1.3)
		# The bowl: black lacquer on a low foot, deep below its rim, with a
		# red band round it under the rim and a white fret on the band.
		box("120606", 13., 23.2, 10., 1.8)
		var body := PackedVector2Array()
		for k in 25:
			body.append(BOWL + Vector2(cos(PI * k / 24.) * LIP.x, sin(PI * k / 24.) * 8.4))
		fill_shape(body, paint("1d0c0b"))
		var sheen := PackedVector2Array()
		for k in 9:
			var a := 2.05 + .8 * k / 8.
			sheen.append(BOWL + Vector2(cos(a) * LIP.x * .9, sin(a) * 8.4 * .9))
		for k in 9:
			var a := 2.85 - .8 * k / 8.
			sheen.append(BOWL + Vector2(cos(a) * LIP.x * .78, sin(a) * 8.4 * .8))
		fill_shape(sheen, Color(1., .88, .82, .14))
		var band := PackedVector2Array()
		for k in 25:
			var a := PI * k / 24.
			band.append(BOWL + Vector2(cos(a) * LIP.x, sin(a) * LIP.y))
		for k in 25:
			var a := PI - PI * k / 24.
			band.append(BOWL + Vector2(cos(a) * (LIP.x - .3), sin(a) * LIP.y + 2.1))
		fill_shape(band, paint("c8181d"))
		var fret := []
		for k in 23:
			var a := PI * (k + .5) / 23.
			var at := BOWL + Vector2(cos(a) * (LIP.x - .2), sin(a) * LIP.y + 1.05 + (.45 if k % 2 == 0 else -.45))
			fret.append_array([at.x, at.y])
		l("f6e8cf", fret, .22)
		# Inside the rim: the dark far wall over the broth.
		_oval("2c0f0c", BOWL, LIP.x, LIP.y)
		_oval("b5762a", BROTH, SOUP.x, SOUP.y)
		_oval("d9a046", BROTH + V(0., .3), SOUP.x - .7, SOUP.y - .45)
		for i in 16:
			var u := Glass.hashed(i * 2.3 + .4)
			var v := Glass.hashed(i * 4.1 + 1.7)
			var at := BROTH + Vector2((u * 2. - 1.) * (SOUP.x - 1.6), (v * 2. - 1.) * (SOUP.y - .8))
			dot(Color(1., .9, .62, .55), at.x, at.y, .16 + .14 * Glass.hashed(i * 7.7))
		# Nori standing at the back.
		p("0e2216", [23.2, 9.7, 27.2, 10.5, 26.6, 15.2, 22.7, 14.7])
		p("16321f", [25.1, 10.9, 28.7, 12.1, 28., 16.1, 24.6, 15.5])
		l("2e5a3b", [25.1, 10.9, 28.7, 12.1], .22)
		l("2a5236", [23.2, 9.7, 27.2, 10.5], .2)
		# Two slices of chashu at the left, the nearer over the farther.
		_oval("5c2618", V(13.5, 14.9), 2.9, 1.3)
		_oval("cd8e70", V(13.5, 14.8), 2.4, 1.)
		_oval("6e3020", V(11.1, 16.3), 3.3, 1.55)
		_oval("d99a7c", V(11.1, 16.2), 2.8, 1.2)
		_stroke(Color("f6dcc4"), [9.3, 16.3, 10.3, 15.6, 11.8, 15.7, 12.6, 16.4, 11.6, 16.8, 10.5, 16.5], .22)
		# Naruto, its pink spiral wound in.
		_oval("fbf5ee", V(16.9, 14.4), 1.35, .72)
		var swirl := []
		for k in 19:
			var a := TAU * 1.5 * k / 18.
			var r := .12 + .92 * k / 18.
			swirl.append_array([16.9 + cos(a) * r, 14.4 + sin(a) * r * .52])
		l("f05a8a", swirl, .2)
		# A marinated egg cut in half, its yolk soft in the middle.
		for at: Vector2 in [V(15.4, 17.5), V(18.3, 17.7)]:
			_oval("efd8b0", at, 1.75, 1.05)
			_oval("ee9612", at + V(.1, -.05), 1.05, .62)
			_oval("ffc94a", at + V(.15, -.1), .58, .33)
			dot(Color(1., 1., 1., .7), at.x - .9, at.y - .4, .2)
		# Bamboo shoots, and spring onion over everything.
		for each in [[V(24.6, 17.9), V(26.4, 17.2)], [V(25.3, 18.4), V(27.2, 17.8)], [V(23.9, 18.6), V(25.6, 18.5)]]:
			_capsule("c99a52", each[0], each[1], .24)
		for i in 12:
			var at := V(15.2 + 4.8 * Glass.hashed(i * 3.3 + .9), 15. + 1.2 * Glass.hashed(i * 5.9 + .2))
			dot("3f9f45", at.x, at.y, .3)
			dot("b4e690", at.x, at.y, .12)
		# Noodles curling in the broth where the chopsticks go in.
		for i in 5:
			var path := []
			for j in 7:
				path.append_array([20.2 + i * .9 + .35 * sin(j * 1.6 + i), 16. + j * .3 + .1 * i])
			l("f2c96a", path, .3)
		# The rim: red lacquer, catching the light along its front.
		var rim := PackedVector2Array()
		for k in 41:
			rim.append(BOWL + Vector2.from_angle(TAU * k / 40.) * LIP)
		stroke(rim, paint("d8362b"), .42)
		var lit := PackedVector2Array()
		for k in 13:
			var a := PI * (.2 + .45 * k / 12.)
			lit.append(BOWL + Vector2(cos(a), sin(a)) * (LIP + V(.05, .05)))
		stroke(lit, Color(1., .66, .55, .6), .16)
		# The name, with a warm haze round its strokes.
		for pass_ink in [[Color(1., .45, .2, .3), .85], [Color("fff1d6"), .32]]:
			for k_char in RAMEN_NAME.size():
				for stroke_at in RAMEN_NAME[k_char]:
					var at := []
					for i in range(0, stroke_at.size(), 2):
						at.append_array([RAMEN_LABEL.position.x + .2 + k_char * 3. + stroke_at[i], RAMEN_LABEL.position.y + .15 + stroke_at[i + 1]])
					_stroke(pass_ink[0], at, pass_ink[1])

	# A night aquarium: a deep blue tank under shafts of light, flecks
	# hanging in the water, a dim floor and the name in pale neon. The
	# jellyfish are planes of their own.
	func _tank() -> void:
		_rgb("0c3170", "020820")
		glow(V(17., -1.), 18., Color(.45, .7, 1., .3), .55)
		for i in 3:
			var x := 2.5 + i * 11.
			p(Color(.6, .82, 1., .08), [x, 0., x + 4.2, 0., x + 9.5, RECT.size.y, x + 2.4, RECT.size.y])
		for i in 26:
			var at := V(fposmod(i * 7.31, 33.) + .5, 2. + fposmod(i * 4.77, 21.))
			dot(Color(.82, .92, 1., .22 + fposmod(i * .37, .3)), at.x, at.y, .1 + fposmod(i * .13, .12))
		g("1a3a72", "081634", [0., 24.6, 34., 23.9, 34., 27., 0., 27.])
		for i in 5:
			var x := 1.5 + i * 7.3
			l(Color("3b5fa8"), [x, 25.6, x + .4, 24.2 - fposmod(i * .7, .8), x + .9, 24.6], .3)
		for pass_ink in [[Color(.3, .8, 1., .4), 1.15], [Color("e6fbff"), .48]]:
			for k in KURAGE.size():
				for stroke_at in KURAGE[k]:
					var at := []
					for i in range(0, stroke_at.size(), 2):
						at.append_array([24.1 + k * 3. + stroke_at[i], 1.7 + stroke_at[i + 1]])
					_stroke(pass_ink[0], at, pass_ink[1])

	# A rain radar over the bay: the sea under a faint grid, the coast, an
	# island and the city's mark, a header with the time and the scale of
	# rain along the foot. The echoes and the time are the Echo planes.
	func _radar() -> void:
		_rgb("0c2a5e", "071a40")
		for x in range(6, 34, 7):
			box("ffffff12", x, Echo.MAP.position.y, .25, Echo.MAP.size.y)
		for y: float in [9., 15., 21.]:
			box("ffffff12", 0., y, RECT.size.x, .25)
		var land := pts(COAST)
		land.append(V(RECT.size.x, Echo.MAP.end.y))
		land.append(V(0., Echo.MAP.end.y))
		fill_shape(land, Color("1d3b3c"))
		stroke(pts(COAST), Color("5d86b8"), .35)
		var island := pts(ISLAND)
		fill_shape(island, Color("1d3b3c"))
		island.append(island[0])
		stroke(island, Color("5d86b8"), .3)
		dot("ffffff", HOME.x, HOME.y, .95)
		dot("ff3355", HOME.x, HOME.y, .6)
		box("050c26", 0., 0., RECT.size.x, Echo.MAP.position.y)
		box("6a86c4", 0., Echo.MAP.position.y - .3, RECT.size.x, .3)
		# A cloud with a falling drop, and the programme's title.
		dot("eaf1ff", 2.1, 2.2, .95)
		dot("eaf1ff", 3.4, 1.8, 1.2)
		box("eaf1ff", 1.5, 2.1, 3.2, 1.05)
		dot("4aa8ff", 5.7, 2.6, .55)
		p("4aa8ff", [5.7, 1.2, 6.25, 2.5, 5.15, 2.5])
		for i in 3:
			box("c9d6f5", 7.6 + i * 3.4, 1.5, 2.6, .9)
		box("050c26", 0., Echo.MAP.end.y, RECT.size.x, RECT.size.y - Echo.MAP.end.y)
		for i in Echo.RAIN.size():
			box(Echo.RAIN[i], 1. + i * 3.9, 24.4, 3.5, 1.5)
		box("c9d6f5", 21.8, 24.7, 4.2, .8)
		box("c9d6f5", 27., 24.7, 5.4, .8)

	# The weather: an umbrella and the character for rain over a ticker.
	func _forecast() -> void:
		_rgb("1f4cab", "0b1f5e")
		glow(V(10., 13.), 11., Color(.5, .75, 1., .3))
		var dome := PackedVector2Array()
		for i in 17:
			dome.append(V(10.5, 13.) + Vector2.from_angle(PI + PI * i / 16.) * 7.2)
		for i in 4:
			var a := 17.7 - i * 3.6
			dome.append(V(a - 1.8, 12.1))
			dome.append(V(a - 3.6, 13.))
		fill_shape(dome, Color("f4f8ff"))
		for i in 3:
			l("b9cdf2", [10.5 + (i - 1) * 3.6, 13., 10.5 + (i - 1) * 1.4, 5.9], .32)
		_stroke("f4f8ff", [10.5, 13., 10.5, 21., 10.2, 21.9, 9.4, 22.1, 8.8, 21.5], .75)
		for i in 7:
			var x := 2.5 + i * 2.6
			l(Color(.75, .88, 1., .55), [x + 1.1, 1.5 + (i % 3) * 1.4, x, 4.4 + (i % 3) * 1.4], .3)
		var ink := Color("f4f8ff")
		_stroke(ink, [18.6, 5.6, 30.4, 5.6], 1.05)
		_stroke(ink, [24.5, 5.6, 24.5, 19.6], 1.05)
		_stroke(ink, [19.3, 8.4, 19.3, 19.9], 1.05)
		_stroke(ink, [19.3, 8.4, 29.8, 8.4, 29.8, 19.2, 28.7, 18.5], 1.05)
		for dot_at in [V(21., 11.), V(21., 14.6), V(26.8, 11.), V(26.8, 14.6)]:
			_stroke(ink, [dot_at.x, dot_at.y, dot_at.x + 1.1, dot_at.y + 1.2], .9)
		box("071442", 0., 23., RECT.size.x, 4.)
		box("e0263f", 1., 23.8, 4.4, 2.4)
		for i in 3:
			box("ffffffd8", 1.6 + i * 1.3, 24.6, .8, .8)
		for i in 9:
			box("dbe6ffc0", 6.6 + i * 3., 24.7, 2. + (i % 3) * .3, .6)

	# A soda can tilted over a hot magenta to orange sweep, with its name.
	func _soda() -> void:
		_rgb("ff3d8b", "ff9a3d", 0)
		glow(V(24., 13.), 14., Color(1., .95, .8, .35))
		for i in 9:
			var at := V(18. + fposmod(i * 4.7, 13.), 24. - fposmod(i * 7.3, 21.))
			dot(Color(1., 1., 1., .5), at.x, at.y, .35 + fposmod(i * .37, .45))
		place(RECT.position + V(24., 13.5), -.26)
		g("f1f5fc", "8b99bd", [-4.5, -8., 4.5, -8., 4.5, 8., -4.5, 8.], 0)
		box("c7d2ea", -4.5, -8.6, 9., .9)
		box("7d8bb0", -3.8, -9.1, 7.6, .55)
		box("e8264d", -4.5, -2.6, 9., 5.)
		box("ffffff", -4.5, -2.6, 9., .45)
		box("ffffff", -4.5, 1.95, 9., .45)
		box("ffd84a", -2.6, -1.4, 5.2, 2.6)
		box("ffffffa0", -3.4, -7.4, .9, 14.6)
		place(RECT.position)
		var outline := Color("8c1446")
		var ink := Color("ffffff")
		for pass_ink in [[outline, 1.7], [ink, .85]]:
			var c: Color = pass_ink[0]
			var w: float = pass_ink[1]
			_stroke(c, [2.4, 4.2, 3.2, 5.9], w)
			_stroke(c, [6.8, 3.6, 6.4, 6.4, 4.6, 8.9], w)
			_stroke(c, [7.9, 6.3, 11.5, 6.3], w)
			_stroke(c, [14., 3.4, 12.6, 6.4], w)
			_stroke(c, [13.4, 4.4, 16., 4.4, 14.2, 9.2], w)
			_stroke(c, [13.5, 6.5, 15., 7.3], w)
			_stroke(c, [16.5, 3.1, 16.9, 4.1], w * .7)
			_stroke(c, [17.4, 2.9, 17.8, 3.9], w * .7)
		for i in 2:
			box("ffffffd0", 2.6, 12. + i * 1.9, 9. - i * 3., .62)
		star("fffbe0", 31., 4., 1.2)
		star("fffbe0", 18.6, 20.5, .8)
		star("fffbe0", 31.5, 22., .7)

	# Koi circling under ripples, a lily pad at the edge.
	func _koi() -> void:
		_rgb("0f5c76", "0a2349")
		for i in 4:
			var r := 3. + i * 3.4
			var ring := PackedVector2Array()
			for j in 33:
				ring.append(V(12., 15.) + Vector2.from_angle(TAU * j / 32.) * Vector2(r, r * .62))
			stroke(ring, Color(.55, .9, 1., .5 - i * .1), .35)
		dot("2c8f5a", 28.5, 21.5, 3.)
		p("0f5c76", [28.5, 21.5, 31.8, 20.2, 31.8, 22.4])
		dot("3fae70", 27.8, 21., 1.1)
		_fish(V(18.5, 12.5), -.55, 1.2, Color("ff7426"), Color("fff7ee"))
		_fish(V(8., 20.), 2.7, .8, Color("fff7ee"), Color("ff3b2e"))

	func _fish(at: Vector2, angle: float, size: float, skin: Color, patch: Color) -> void:
		place(RECT.position + at, angle, Vector2(size, size))
		p(skin.darkened(.15), [-6.2, 0., -9., -2.7, -8.1, 0., -9., 2.7])
		p(skin, [7., 0., 5.5, -1.6, 2., -2.1, -2., -1.6, -5., -.7, -6.5, 0., -5., .7, -2., 1.6, 2., 2.1, 5.5, 1.6])
		p(skin.darkened(.1), [1.6, -1.9, -.4, -3.6, -1., -1.8])
		p(skin.darkened(.1), [1.6, 1.9, -.4, 3.6, -1., 1.8])
		dot(patch, 3.6, -.4, 1.)
		dot(patch, -1.2, .5, 1.3)
		dot(patch, -4., -.2, .7)
		dot("1a0d10", 5.6, -.8, .3)
		place(RECT.position)

	# A calico lucky cat on crimson, a gold coin against its chest, the
	# character for fortune and a stack of coins beside it. Its raised
	# paw is the Paw plane.
	func _lucky() -> void:
		_rgb("c8182f", "5a0517")
		glow(V(13.5, 15.), 16., Color(1., .78, .32, .5))
		glow(V(28., 21.), 9., Color(1., .84, .4, .3))
		var fur := Color("fbf6ee")
		var shade := Color("e8dbc6")
		var pink := Color("ff9fb4")
		var ink := Color("2a1717")
		var gold := Color("ffd54a")
		var rim := Color("a8700f")
		# The body sits on the bottom of the frame, round as a bean.
		_oval(fur, V(13.5, 22.4), 7.4, 6.3)
		p(shade, [18.2, 17.8, 20.9, 22.4, 19.6, 26.9, 16.8, 27.6])
		_oval("f2a03f", V(9.4, 23.6), 1.9, 1.5)
		_oval("2e2424", V(11.6, 20.6), 1.1, .8)
		_oval(fur, V(10.5, 26.5), 2.2, 1.)
		_oval(fur, V(16.5, 26.5), 2.2, 1.)
		for toe in [9.8, 11.2, 15.8, 17.2]:
			l(shade, [toe, 26., toe, 27.], .3)
		# A gold koban against the chest, the other paw over it.
		_oval(rim, V(18.4, 21.3), 2.7, 3.9)
		_oval(gold, V(18.4, 21.3), 2.25, 3.45)
		for i in 3:
			box("d9a321", 17., 19.6 + i * 1.3, 2.8, .32)
		box("fff4b8", 17.2, 18.5, .55, 1.5)
		_oval(fur, V(16.2, 24.4), 1.5, 1.25)
		# Ears, then the head over them.
		p(fur, [7.5, 9.8, 8.2, 3.3, 12.1, 6.6])
		p(fur, [14.9, 6.6, 18.8, 3.3, 19.5, 9.8])
		p(pink, [8.6, 8.6, 9., 4.8, 11.1, 6.9])
		p(pink, [15.9, 6.9, 18., 4.8, 18.4, 8.6])
		_oval(fur, V(13.5, 11.3), 6.9, 5.5)
		_oval("f2a03f", V(17.1, 7.9), 2.1, 1.4)
		_oval("f2a03f", V(9.6, 7.4), 1.2, .8)
		# Round gold eyes with slit pupils, a pink nose and a small mouth.
		for eye in [V(11., 10.9), V(16., 10.9)]:
			_oval(ink, eye, 1.45, 1.5)
			_oval(gold, eye, 1.05, 1.1)
			box(ink, eye.x - .22, eye.y - .95, .44, 1.9)
			dot("ffffff", eye.x + .45, eye.y - .5, .28)
		p("ff7f99", [12.9, 12.5, 14.1, 12.5, 13.5, 13.2])
		_stroke(ink, [12.3, 13.5, 12.9, 14.1, 13.5, 13.6, 14.1, 14.1, 14.7, 13.5], .38)
		dot(Color(1., .55, .66, .55), 9.7, 13.2, .75)
		dot(Color(1., .55, .66, .55), 17.3, 13.2, .75)
		# A red collar and its bell.
		p("d61a2c", [7.7, 15.7, 19.3, 15.7, 18.8, 17.2, 13.5, 17.8, 8.2, 17.2])
		_oval(rim, V(13.5, 18.1), 1.45, 1.35)
		_oval(gold, V(13.5, 18.), 1.2, 1.1)
		box("8a5a00", 12.9, 18.3, 1.2, .3)
		dot("fff6c0", 13.1, 17.6, .3)
		# Fortune, in gold.
		var fortune := [
			[1.5, 0., 2.2, 1.],
			[.2, 2.5, 3.2, 2.5, .6, 6.2],
			[1.9, 4.6, 1.9, 10.8],
			[2.2, 5.8, 3.4, 7.],
			[4.4, .3, 9.2, .3],
			[5.1, 1.6, 5.1, 4.],
			[5.1, 1.6, 8.5, 1.6, 8.5, 4.],
			[5.1, 4., 8.5, 4.],
			[4.5, 5.2, 4.5, 10.8],
			[4.5, 5.2, 9.2, 5.2, 9.2, 10.8],
			[4.5, 8., 9.2, 8.],
			[6.85, 5.2, 6.85, 10.8],
			[4.5, 10.8, 9.2, 10.8],
		]
		for pass_ink in [[Color("4a0412"), 1.35], [gold, .8]]:
			for stroke_at in fortune:
				var at := []
				for i in range(0, stroke_at.size(), 2):
					at.append_array([23.2 + stroke_at[i], 3.2 + stroke_at[i + 1]])
				_stroke(pass_ink[0], at, pass_ink[1])
		# A stack of coins.
		for i in 3:
			var y := 24.7 - i * 1.5
			_oval(rim, V(28., y), 3.7, 1.35)
			_oval(gold, V(28., y - .15), 3.3, 1.)
			box("fff4b8", 26.2, y - .5, 1.6, .25)
		star("fff6c8", 22.4, 16.3, .9)
		star("fff6c8", 32.3, 17.8, .7)
		star("fff6c8", 3.2, 23., .8)
		star("fff6c8", 2.4, 3.2, .6)


## The lucky cat's raised paw, painted about its elbow. Only the plane's
## turn and squash change as it beckons, so it is never repainted.
class Paw:
	extends Face
	const ELBOW := Vector2(8.6, 16.5)
	## Beckons a little more than once a second.
	const RATE := 1.15

	## How far the paw has curled: forward quickly, back slowly.
	static func curl(t: float) -> float:
		var u := fposmod(t * RATE, 1.)
		return smoothstep(0., .32, u) - smoothstep(.32, 1., u)

	func _paint_plane() -> void:
		var fur := Color("fbf6ee")
		var pink := Color("ff9fb4")
		_capsule(fur, V(0., 0.), V(-2.4, -6.6), 1.75)
		l("e6d8c3", [-1.3, -.4, -2.9, -5.2], .45)
		_oval(fur, V(-2.6, -7.5), 2.2, 2.)
		# The pads face the street.
		_oval(pink, V(-2.6, -7.), .95, .8)
		for toe in [V(-3.9, -8.4), V(-2.6, -9.), V(-1.3, -8.4)]:
			dot(pink, toe.x, toe.y, .38)


## A jellyfish on the aquarium's programme, painted once about its bell: a
## glowing dome with four pale rings and a frilled rim, frilled oral arms
## and long trailing tentacles. It hovers, beats and sways: only the
## plane's place, squash and skew change, so it is never repainted.
class Jelly:
	extends Face
	## Each jellyfish's bell on the panel, its size and its tint.
	const SWARM := [
		[Vector2(10., 10.5), 1., Color("ff7ad1")],
		[Vector2(21.6, 12.8), .72, Color("6fe3ff")],
		[Vector2(28.6, 18.), .5, Color("b394ff")],
	]
	## Beats a second.
	const RATE := .55
	var home := Vector2.ZERO
	var size := 1.
	var tint := Color.WHITE
	var key := 0.

	## How hard the bell is squeezed at a time: a quick beat and a slow
	## release.
	static func pulse(t: float, key: float) -> float:
		var u := fposmod(t * RATE + key, 1.)
		return smoothstep(0., .18, u) - smoothstep(.18, 1., u)

	## Where the bell is, how it is squeezed and how far the tentacles
	## lean, at a time: it rises a little on each beat and sinks back.
	func drift(t: float) -> void:
		var beat := pulse(t, key)
		position = home + Vector2(.6 * sin(t * .23 + key * 5.), 1.1 * sin(t * .31 + key * 3.) - .9 * beat) * size
		scale = Vector2(1. - .14 * beat, 1. + .1 * beat)
		skew = .14 * sin(t * .9 + key * 4.)

	func _paint_plane() -> void:
		var s := size
		var c := tint
		glow(V(0., 2. * s), 8.5 * s, Color(c, .26), 1.25)
		# Tentacles trail from the rim, thinning as they go.
		for i in 7:
			var root := V((i - 3.) * s * .95, .3 * s)
			var path := []
			for j in 9:
				path.append_array([root.x + .5 * s * sin(j * .9 + i * 1.7), root.y + j * 1.4 * s])
			l(Color(c.lightened(.35), .5 - .05 * absf(i - 3.)), path, .14 * s + .06)
		# Oral arms, frilled and paler, hang from the middle.
		for i in 3:
			var path := []
			for j in 7:
				var wave := .45 * s * sin(j * 1.3 + i * 2.)
				path.append_array([(i - 1.) * .7 * s + wave, .4 * s + j * .85 * s])
			l(Color(c.lightened(.6), .55), path, .45 * s)
		# The bell: brightest at the crown, with a scalloped rim.
		var bell := PackedVector2Array()
		var shades := PackedColorArray()
		for k in 21:
			var a := PI + PI * k / 20.
			bell.append(V(cos(a) * 3.6 * s, sin(a) * 2.9 * s))
			shades.append(Color(c.lightened(.35 + .4 * absf(sin(a))), .6 + .25 * absf(sin(a))))
		for k in 9:
			var x := (3.6 - k * .9) * s
			bell.append(V(x - .45 * s, (.5 if k % 2 == 0 else .15) * s))
			shades.append(Color(c, .7))
		shade_shape(bell, shades)
		# Four pale rings in the bell, and the rim catching the light.
		for i in 4:
			var at := V((i - 1.5) * 1.25 * s, -1.05 * s + absf(i - 1.5) * .35 * s)
			var ring := PackedVector2Array()
			for k in 13:
				ring.append(at + Vector2.from_angle(TAU * k / 12.) * .45 * s)
			stroke(ring, Color(1., .96, 1., .7), .16 * s)
		var crown := PackedVector2Array()
		for k in 21:
			var a := PI + PI * k / 20.
			crown.append(V(cos(a) * 3.6 * s, sin(a) * 2.9 * s))
		stroke(crown, Color(c.lightened(.7), .8), .2 * s)


## One shell's burst over the river, painted at its full spread: a
## chrysanthemum's trails with bright tips and, for one, a pistil of a
## second colour; a peony's stars; or a willow's long gold trails drooping.
## It bursts as a tight ball, flies out, burns, sinks and fades. Each shell
## is fired again on its own period, all from the stage clock.
class Burst:
	extends Face
	enum { KIKU, BOTAN, YANAGI }
	## Each shell: where it bursts on the panel, how wide, its kind, its
	## colour and its pistil's, how often it is fired and when.
	const SALVO := [
		[Vector2(12.2, 7.8), 4.4, KIKU, Color("ff5a86"), Color(0., 0., 0., 0.), 3.9, 0.],
		[Vector2(23., 6.6), 4., KIKU, Color("6fe8ff"), Color(0., 0., 0., 0.), 4.3, 1.5],
		[Vector2(17.2, 5.6), 5.2, YANAGI, Color("ffc35a"), Color(0., 0., 0., 0.), 5.6, 3.1],
		[Vector2(27.6, 9.8), 3., BOTAN, Color("8dff86"), Color(0., 0., 0., 0.), 3.5, .8],
		[Vector2(7.6, 10.4), 3.2, KIKU, Color("c690ff"), Color("fff1b0"), 4.7, 2.3],
	]
	## Seconds a shell takes to climb, and its stars to fly out.
	const RISE := .75
	const SPREAD := .5
	## How long each kind's stars burn, and how fast they sink.
	const LIFE := [1.7, 1.3, 3.]
	const DROOP := [.8, .8, .3]
	var slot := 0
	var home := Vector2.ZERO

	## Seconds since a shell was last fired.
	static func age(t: float, i: int) -> float:
		return fposmod(t + SALVO[i][6], SALVO[i][5])

	## How bright a burst is a time after it bursts: at once, or blooming in
	## slowly with reduced flashes, then fading as its stars burn out.
	static func light(a: float, kind: int, reduced: bool) -> float:
		var life: float = LIFE[kind]
		if a < 0. or a >= life:
			return 0.
		var fade := 1. - smoothstep(life * .3, life, a)
		return fade * smoothstep(0., .6, a) * .8 if reduced else fade

	## How far the stars have flown out, from a tight ball to full spread.
	static func spread(a: float) -> float:
		var u := clampf(a / SPREAD, 0., 1.)
		return .18 + .82 * (1. - (1. - u) * (1. - u) * (1. - u))

	## The box a shell's stars fill at full spread, about where it bursts.
	static func reach(i: int) -> Rect2:
		var r: float = SALVO[i][1]
		if SALVO[i][2] == YANAGI:
			return Rect2(-.8 * r, -.5 * r, 1.6 * r, 1.9 * r)
		return Rect2(-r, -r, 2. * r, 2. * r)

	func fire(a: float, reduced: bool) -> void:
		var kind: int = SALVO[slot][2]
		var lit := light(a, kind, reduced)
		visible = lit > 0.
		if not visible:
			return
		var s := spread(a)
		scale = Vector2(s, s)
		position = home + Vector2(0., DROOP[kind] * a * a)
		modulate.a = lit

	## Star k of n spread evenly over a sphere, seen from the front: where it
	## lies on the panel within a unit circle, and how far toward the
	## viewer it is, from -1 behind to 1 in front.
	static func sphere(k: int, n: int, turn: float) -> Vector3:
		var z := 1. - 2. * (k + .5) / n
		var across := Vector2.from_angle(k * 2.39996 + turn) * sqrt(1. - z * z)
		return Vector3(across.x, across.y, z)

	func _paint_plane() -> void:
		var each: Array = SALVO[slot]
		var r: float = each[1]
		var c: Color = each[3]
		var pistil: Color = each[4]
		var hot := c.lightened(.55)
		match int(each[2]):
			KIKU:
				glow(V(0., 0.), r * 1.2, Color(c, .16), 1.)
				for k in 30:
					var star := sphere(k, 30, slot * 1.3)
					var dir := Vector2(star.x, star.y)
					var tip := r * (.9 + .1 * fposmod(k * .618, 1.))
					var near := .7 + .3 * star.z
					var a := dir * r * .24
					var b := dir * tip * .55
					var m := dir * tip * .82
					var e := dir * tip
					l(Color(c, .2 * near), [a.x, a.y, b.x, b.y], .12)
					l(Color(c, .5 * near), [b.x, b.y, m.x, m.y], .15)
					l(Color(hot, .85 * near), [m.x, m.y, e.x, e.y], .18)
					dot(Color(hot, .95 * near), e.x, e.y, .25)
					dot(Color(1., 1., 1., .9 * near), e.x, e.y, .11)
				if pistil.a > 0.:
					for k in 18:
						var star := sphere(k, 18, slot + .5)
						dot(Color(pistil, .6 + .3 * star.z), star.x * r * .42, star.y * r * .42, .2)
			BOTAN:
				glow(V(0., 0.), r * 1.2, Color(c, .2), 1.)
				for k in 44:
					var star := sphere(k, 44, slot * .7)
					var at := Vector2(star.x, star.y) * r * (.94 + .06 * fposmod(k * .618, 1.))
					var near := .65 + .35 * star.z
					dot(Color(c, .9 * near), at.x, at.y, .3)
					dot(Color(hot, .95 * near), at.x, at.y, .14)
			YANAGI:
				glow(V(0., .3 * r), r, Color(c, .14), 1.)
				for k in 18:
					var star := sphere(k, 18, .09)
					var dir := Vector2(star.x, star.y)
					var near := []
					var far := []
					for j in 11:
						var u := j / 10.
						var at := dir * r * .8 * (1. - (1. - u) * (1. - u)) + Vector2(0., r * .55 * u * u)
						if j <= 5:
							near.append_array([at.x, at.y])
						if j >= 5:
							far.append_array([at.x, at.y])
					l(Color(hot, .6), near, .15)
					l(Color(c, .38), far, .12)
					dot(Color(hot, .9), far[far.size() - 2], far[far.size() - 1], .17)


## A burst's light in the river under it, broken on the ripples, narrower
## and dimmer the deeper it reaches.
class Ripple:
	extends Face
	var slot := 0

	## The box the light fills under the river's edge.
	static func reach(i: int) -> Rect2:
		var r: float = Burst.SALVO[i][1]
		return Rect2(-.38 * r - .5, 0., .76 * r + 1., 8.1)

	func _paint_plane() -> void:
		var each: Array = Burst.SALVO[slot]
		var r: float = each[1]
		var c: Color = each[3]
		glow(V(0., 3.8), 1.5, Color(c, .16), 2.4)
		for j in 10:
			var w := r * (.62 - .045 * j) * (.7 + .5 * fposmod(j * .618 + slot * .37, 1.))
			var shift := .5 * sin(j * 2.3 + slot)
			box(Color(c.lightened(.25), .6 - .045 * j), shift - w * .5, .45 + j * .82, w, .2)


## The shells climbing from the far bank on their trails, slowing as they
## go, and a pop of white light as each bursts. Reduced flashes keep the
## climb and drop the pop. Drawn live while the fireworks are on screen.
class Launch:
	extends "res://src/ink.gd"
	## How long a burst's pop lasts.
	const POP := .16
	var t := 0.
	var reduced := false

	## How bright a burst's pop is a time after it bursts; none with
	## reduced flashes.
	static func pop(since: float, reduced: bool) -> float:
		if reduced or since < 0. or since >= POP:
			return 0.
		return 1. - since / POP

	## Where a climbing shell is on the panel, part way into its climb.
	static func climb(i: int, u: float) -> Vector2:
		var top: Vector2 = Burst.SALVO[i][0]
		var rise := 1. - (1. - u) * (1. - u)
		return Vector2(top.x + .18 * sin(u * 9. + i), lerpf(Programme.BANK, top.y, rise))

	func _draw() -> void:
		var o := RECT.position
		for i in Burst.SALVO.size():
			var a := Burst.age(t, i)
			if a < Burst.RISE:
				var u := a / Burst.RISE
				var head := o + climb(i, u)
				var tail := o + climb(i, maxf(0., u - .22))
				draw_line(tail, head, Color(1., .78, .5, .45 * (1. - .5 * u)), .16, true)
				dot(Color(1., .93, .8, .95), head.x, head.y, .14)
			else:
				var k := pop(a - Burst.RISE, reduced)
				if k > 0.:
					glow(o + Burst.SALVO[i][0], 1.5 + 2.5 * k, Color(1., .97, .9, .75 * k), 1.)


## The chopsticks over the ramen, lifting a mouthful of noodles out of the
## broth and lowering it again. They turn about where they are held, past
## the panel's corner. The strands hang from their tips into the broth,
## crinkled, and straighten as they are drawn up. Drawn live each frame.
class Lift:
	extends "res://src/ink.gd"
	## Where each chopstick is held, behind the bezel, and its tip at rest.
	const HELD := [Vector2(34.4, 1.3), Vector2(34.6, 2.5)]
	const REST := [Vector2(22.5, 8.9), Vector2(23.2, 9.9)]
	## How far they turn up at the top of a lift, and how long a lift takes.
	const TURN := .23
	const CYCLE := 3.4
	const STRANDS := 7
	const NOODLE := Color("f6d27c")
	var t := 0.

	## How far the chopsticks are lifted at a time, from 0 to 1: up, held,
	## lowered and rested.
	static func raise(at_time: float) -> float:
		var u := fposmod(at_time, CYCLE) / CYCLE
		return smoothstep(0., .34, u) * (1. - smoothstep(.56, .9, u))

	## Each chopstick's tip at a time, on the panel.
	static func tips(at_time: float) -> Array:
		var r := raise(at_time)
		var out := []
		for i in 2:
			var held: Vector2 = HELD[i]
			out.append(held + (REST[i] - held).rotated(TURN * r))
		return out

	## Each strand at a time, from the chopsticks' tips down into the
	## broth, on the panel.
	static func strands(at_time: float) -> Array:
		var r := raise(at_time)
		var ends: Array = tips(at_time)
		var top: Vector2 = ends[0].lerp(ends[1], .5) + Vector2(-.1, .3)
		var crinkle := lerpf(.4, .14, r)
		var out := []
		for i in STRANDS:
			var s := i / (STRANDS - 1.)
			var from := top + Vector2((s - .5) * .8, 0.)
			var into := Programme.BROTH + Vector2(2.6 + 4.2 * s, .5 + .45 * sin(i * 2.3))
			var path := PackedVector2Array()
			for j in 15:
				var v := j / 14.
				var at := from.lerp(into, v)
				at.x += crinkle * sin(v * 19. + i * 1.9) * sin(PI * v)
				path.append(at)
			out.append(path)
		return out

	func _draw() -> void:
		var o := RECT.position
		for path: PackedVector2Array in strands(t):
			var placed := PackedVector2Array()
			for at in path:
				placed.append(o + at)
			draw_polyline(placed, Color("b9852f"), .42, true)
			draw_polyline(placed, NOODLE, .26, true)
		var ends: Array = tips(t)
		for i in 2:
			var held: Vector2 = o + HELD[i]
			var tip: Vector2 = o + ends[i]
			var side := (tip - held).normalized().orthogonal()
			fill_shape(PackedVector2Array([held + side * .3, tip + side * .14, tip - side * .14, held - side * .3]), Color("a8662f"))
			draw_line(held + side * .12, tip + side * .05, Color("e7b07a"), .1, true)


## A wisp of steam off the ramen, painted once at its full height. It rises
## from the broth, sways, spreads and fades, and comes round again.
class Wisp:
	extends Face
	## Each wisp: where on the broth it rises from, and the share of its rise
	## it has made at the start of the clock.
	const PLUMES := [[Vector2(16.4, 14.3), 0.], [Vector2(19.6, 13.9), .27], [Vector2(22.8, 14.4), .55], [Vector2(26., 14.1), .8]]
	const LIFE := 2.9
	const RISE := 4.6
	const HEIGHT := 5.
	var slot := 0

	## How far through its rise a wisp is at a time, from 0 to 1.
	static func age(at_time: float, i: int) -> float:
		return fposmod(at_time / LIFE + PLUMES[i][1], 1.)

	## How much of a wisp shows part way through its rise.
	static func shown(u: float) -> float:
		return smoothstep(0., .25, u) * (1. - smoothstep(.5, .85, u))

	func rise(at_time: float) -> void:
		var u := age(at_time, slot)
		position = RECT.position + PLUMES[slot][0] + Vector2(.8 * sin(at_time * .9 + slot * 2.1) * u, -RISE * u)
		scale = Vector2(1. + .45 * u, 1. + .2 * u)
		modulate.a = shown(u)
		visible = modulate.a > .01

	## The farthest a wisp reaches from where it is placed, unscaled.
	static func reach() -> Rect2:
		return Rect2(-1.5, -HEIGHT - .4, 3., HEIGHT + .8)

	func _paint_plane() -> void:
		# A soft S of vapour.
		for pass_ink in [[Color(1., .95, .9, .1), 1.4], [Color(1., .97, .94, .16), .7], [Color(1., 1., 1., .14), .28]]:
			var path := []
			for j in 11:
				path.append_array([.7 * sin(j * .75 + slot), -HEIGHT * j / 10.])
			l(pass_ink[0], path, pass_ink[1])


## One frame of the radar's loop: the band of echoes on the storm's front,
## heavier at its heart, with showers ahead of it and behind, all clipped
## to the map, and the time it was taken. Frame by frame the band crosses
## the bay from the open sea to the city and its heart grows heavier; the
## loop holds the latest frame a moment before it starts again.
class Echo:
	extends Face
	const FRAMES := 6
	const STEP := .55
	const LAST := 1.3
	## How far the band's heart moves from frame to frame: off the open sea
	## and over the city by the last.
	const STRIDE := Vector2(-3.6, 1.55)
	## The map, between the header and the scale, in panel space.
	const MAP := Rect2(0., 4., 34., 19.6)
	## Rain from light to torrential, as the radar paints it.
	const RAIN := [Color("a0d2ff"), Color("2f62ff"), Color("faf000"), Color("ff9900"), Color("ff2800")]
	## The segments of each digit, top first and clockwise, then the bar.
	const STROKES := ["abcdef", "bc", "abged", "abgcd", "fgbc", "afgcd", "afgedc", "abc", "abcdefg", "abfgcd"]
	var frame := 0

	## The frame on screen at a time.
	static func frame_at(t: float) -> int:
		var u := fposmod(t, FRAMES * STEP + LAST)
		return mini(floori(u / STEP), FRAMES - 1)

	## Where the band's heart is in a frame, and the way it travels.
	static func heart(f: int) -> Vector2:
		return Vector2(30.5, 8.5) + STRIDE * f

	static func heading() -> Vector2:
		return STRIDE.normalized()

	## The rain a frame shows at a point of the map: nought where it is dry,
	## up to the heaviest of the scale.
	static func level(f: int, at: Vector2) -> int:
		var heaviest := -1
		for each in bands(f):
			if Geometry2D.is_point_in_polygon(at, each[0]):
				heaviest = maxi(heaviest, each[1])
		return heaviest

	## Each echo a frame shows, unclipped: its outline and its level.
	static func bands(f: int) -> Array:
		var made := []
		var across := heading().orthogonal()
		var depth := 3 + mini(f, 2)
		for k in depth:
			var size: float = [1., .72, .45, .28, .14][k]
			made.append([_blob(heart(f) + heading() * k * .35, across, 8.5 * size, 2.8 * size + .3, k + f * 1.3), k])
		for k in 3:
			var shower := heart(f) + heading() * (5. - k * 4.5) + across * (k * 3. - 4.)
			made.append([_blob(shower, across, 1.6, 1.1, f + k * 2.1), 0])
		return made

	static func _blob(at: Vector2, along: Vector2, length: float, width: float, key: float) -> PackedVector2Array:
		var rim := PackedVector2Array()
		var side := along.orthogonal()
		for i in 24:
			var a := TAU * i / 24.
			var wobble := 1. + .16 * sin(3. * a + key) + .1 * sin(5. * a + 2. * key)
			rim.append(at + (along * cos(a) * length + side * sin(a) * width) * wobble)
		return rim

	func _paint_plane() -> void:
		place(RECT.position)
		var map := PackedVector2Array([MAP.position, V(MAP.end.x, MAP.position.y), MAP.end, V(MAP.position.x, MAP.end.y)])
		for each in bands(frame):
			for piece in Geometry2D.intersect_polygons(each[0], map):
				fill_shape(piece, Color(RAIN[each[1]], .88))
		# The time each frame was taken, five minutes apart.
		var minutes := 15 + 5 * frame
		var x := 20.2
		for n in [2, 3, -1, minutes / 10, minutes % 10]:
			if n < 0:
				box("eaf1ff", x + .1, 1., .5, .5)
				box("eaf1ff", x + .1, 2.5, .5, .5)
				x += .9
				continue
			_digit(n, x, .5)
			x += 2.6
		place(Vector2.ZERO)

	func _digit(n: int, x: float, y: float) -> void:
		var w := 1.9
		var h := 3.
		var bar := .5
		var ink := Color("eaf1ff")
		for segment in STROKES[n]:
			match segment:
				"a":
					box(ink, x, y, w, bar)
				"b":
					box(ink, x + w - bar, y, bar, h * .5 + bar * .5)
				"c":
					box(ink, x + w - bar, y + h * .5 - bar * .5, bar, h * .5 + bar * .5)
				"d":
					box(ink, x, y + h - bar, w, bar)
				"e":
					box(ink, x, y + h * .5 - bar * .5, bar, h * .5 + bar * .5)
				"f":
					box(ink, x, y, bar, h * .5 + bar * .5)
				"g":
					box(ink, x, y + h * .5 - bar * .5, w, bar)


## The LED mask and the backlight's falloff, over a programme and anything
## that moves on it.
class Mask:
	extends Face

	func _paint_plane() -> void:
		place(RECT.position)
		_falloff(.14)
		_leds(.36)
		place(Vector2.ZERO)


## The panel's black bezel and a faint reflection across its glass.
class Frame:
	extends Face

	func _paint_plane() -> void:
		place(RECT.position)
		var w := RECT.size.x
		var h := RECT.size.y
		box("080d2a", -1., -1., w + 2., 1.)
		box("080d2a", -1., h, w + 2., 1.2)
		box("080d2a", -1., 0., 1., h)
		box("080d2a", w, 0., 1., h)
		box("5f78c470", -1., -1., w + 2., .3)
		p("ffffff0d", [w * .55, 0., w * .78, 0., w * .3, h, w * .07, h])
		# Brackets tie it back to the facade.
		for x: float in [3., w - 4.]:
			box("0c1438", x, h + 1.2, 1., 1.6)
		place(Vector2.ZERO)


## Rain on the panel and in front of it. Runs of water cling to the glass,
## then let go and slide, three or four times on the way down. Each wipes
## the beads in its path and leaves a trail that thins behind it, and drips
## off the bezel's lip when it gets there, as the lip does by itself now and
## then. The rain falling in front of the panel catches its light. All of
## it follows the stage clock and takes the colour of the programme on
## screen. It is redrawn each frame from a few dozen small strokes.
class Glass:
	extends "res://src/ink.gd"
	const RUNS := 5
	const BEADS := 16
	# Where the lip gathers water of its own, across the panel.
	const LIPS := [5.5, 16.8, 29.2]
	const CURTAIN := 22
	# The slant of the rain, as it falls across the rest of the mission.
	const WIND := -.31
	# A drip leaves the panel's light after falling this far below the lip.
	const DRIP := 10.
	const GRAVITY := 30.
	# How long a run's trail takes to thin away once it reaches the lip.
	const THIN := 1.4
	## Everything the water on the glass and the rain in front of it can
	## cover; out of sight, it does not redraw.
	const REACH := Rect2(RECT.position.x - 25., RECT.position.y - 32., RECT.size.x + 50., RECT.size.y + 62.)
	## A disc to stamp the beads with: far cheaper than a smoothed circle,
	## and its mipmaps keep the smallest beads as faint as their size.
	const BEAD := preload("res://missions/tokyo/bead.png")
	var t := 0.
	var tint := Color.WHITE
	# Half a screen pixel, in the panel's units, to soften each bead's edge.
	var _soft := .5

	static func hashed(x: float) -> float:
		return fposmod(sin(x * 12.9898) * 43758.5453, 1.)

	## Where run i is at a time: its key, the height its trail starts from,
	## its head and how long since it reached the lip (negative before).
	static func run(at_time: float, i: int) -> Dictionary:
		var length := 4.4 + 2.6 * hashed(i * 3.7 + .5)
		var u := at_time / length + hashed(i * 1.9 + .2)
		var cycle := floorf(u)
		var into := (u - cycle) * length
		var key := cycle * 7.13 + i * 31.7
		var cross := length * (.5 + .2 * hashed(key + 4.1))
		var top := 1.5 + 7. * hashed(key + 2.3)
		var head := lerpf(top, RECT.size.y, slip(clampf(into / cross, 0., 1.), key))
		return {key = key, top = top, head = head, past = into - cross}

	## How far down a run has got, from 0 to 1, as its time passes: it
	## clings, then lets go and slides, three or four times.
	static func slip(u: float, key: float) -> float:
		var steps := 3 + int(hashed(key + 8.8) < .5)
		var k := mini(floori(u * steps), steps - 1)
		var into := u * steps - k
		var done := 0.
		var total := 0.
		for j in steps:
			var reach := .55 + hashed(key + j * 1.3)
			total += reach
			if j < k:
				done += reach
			elif j == k:
				done += reach * smoothstep(.4 + .3 * hashed(key + j * 2.1), 1., into)
		return done / total

	## Where run i crosses a height: each keeps to its own lane of the
	## panel and wanders as it finds its way down.
	static func across(key: float, i: int, y: float) -> float:
		var lane := RECT.size.x / RUNS
		var x := (i + .2 + .6 * hashed(key + 5.5)) * lane
		x += .7 * sin(y * .31 + key) + .25 * sin(y * 1.07 + key * 1.7)
		return clampf(x, 1., RECT.size.x - 1.)

	## How much of a run's trail is left.
	static func trail(r: Dictionary) -> float:
		return 1. - smoothstep(0., THIN, r.past)

	## Bead b: where it sits on the glass, its size and how much of it has
	## gathered. Beads form, sit and run off in a loop of their own.
	static func bead(at_time: float, b: int) -> Array:
		var length := 6. + 5. * hashed(b * 4.3 + .7)
		var u := at_time / length + hashed(b * 2.7 + .1)
		var cycle := floorf(u)
		var phase := u - cycle
		var key := cycle * 3.97 + b * 17.3
		var at := Vector2(1. + (RECT.size.x - 2.) * hashed(key), 1.2 + (RECT.size.y - 2.4) * hashed(key + 1.1))
		var amount := smoothstep(0., .3, phase) * (1. - smoothstep(.85, 1., phase))
		return [at, .24 + .2 * hashed(key + 2.2), amount]

	## How much a trail covers a spot on the glass, wiping its bead.
	static func cover(runs: Array, at: Vector2) -> float:
		var most := 0.
		for i in runs.size():
			var r: Dictionary = runs[i]
			if at.y < r.top - .6 or at.y > r.head + .6:
				continue
			if absf(across(r.key, i, at.y) - at.x) < 1.1:
				most = maxf(most, trail(r))
		return most

	## Streak k of the rain falling in front of the panel: its foot and how
	## much of the panel's light it catches.
	static func streak(at_time: float, k: int) -> Array:
		var span := 76.
		var u := at_time * (34. + 10. * hashed(k * 5.1 + .3)) / span + hashed(k * 2.9 + .6)
		var cycle := floorf(u)
		var fall := (u - cycle) * span
		var centre := RECT.get_center()
		var x := centre.x - 28. + 56. * hashed(cycle * 3.3 + k * 7.7) - WIND * span * .5
		var at := Vector2(x + WIND * fall, centre.y - span * .5 + fall)
		var off := (at - centre) / Vector2(30., 24.)
		return [at, exp(-1.6 * off.length_squared())]

	func _draw() -> void:
		_soft = .5 / maxf(get_global_transform_with_canvas().get_scale().x, .01)
		var lit := tint.lightened(.45)
		var o := RECT.position
		var runs := []
		for i in RUNS:
			runs.append(run(t, i))
		for b in BEADS:
			var each := bead(t, b)
			var amount: float = each[2] * (1. - cover(runs, each[0]))
			if amount > .02:
				_drop(o + each[0], each[1], lit, amount)
		for i in RUNS:
			_run(runs[i], i, lit)
		for s in LIPS.size():
			var length := 1.9 + 1.2 * hashed(s * 6.1 + .9)
			var u := t / length + hashed(s * 3.3 + .4)
			var hang := length * .7
			var x: float = o.x + LIPS[s] + .8 * (hashed(floorf(u) + s * 9.1) - .5)
			_fall(x, (u - floorf(u)) * length - hang, .32, lit, hang)
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for k in CURTAIN:
			var each := streak(t, k)
			var light: float = each[1]
			if light > .03:
				var foot: Vector2 = each[0]
				points.append(foot - Vector2(WIND, 1.) * 2.4)
				points.append(foot)
				colors.append(Color(lit, .8 * light))
		if not points.is_empty():
			draw_multiline_colors(points, colors, .26, true)

	# A trail with a dark edge where the water bends the light away, then
	# the drop at its head, or hanging from the lip and falling.
	func _run(r: Dictionary, i: int, lit: Color) -> void:
		var o := RECT.position
		var key: float = r.key
		var top: float = r.top
		var head: float = r.head
		var left := trail(r)
		if left > 0. and head - top > .4:
			var line := PackedVector2Array()
			var edge := PackedVector2Array()
			var shades := PackedColorArray()
			var darks := PackedColorArray()
			for j in 8:
				var y := lerpf(top, head, j / 7.)
				var x := across(key, i, y)
				line.append(o + Vector2(x, y))
				edge.append(o + Vector2(x + .3, y))
				var strength := left * lerpf(.15, 1., j / 7.)
				shades.append(Color(lit, .6 * strength))
				darks.append(Color(0., 0., .05, .55 * strength))
			draw_polyline_colors(edge, darks, .42, true)
			draw_polyline_colors(line, shades, .34, true)
		if r.past < 0.:
			_drop(o + Vector2(across(key, i, head), head), .62, lit, 1.)
		else:
			_fall(o.x + across(key, i, RECT.size.y), r.past - .25, .45, lit, .25)

	# A drop hangs under the lip and swells, then falls out of the light.
	func _fall(x: float, since: float, size: float, lit: Color, hang: float) -> void:
		var lip := RECT.end.y + 1.2
		if since < 0.:
			var swell := clampf(1. + since / hang, 0., 1.)
			_drop(Vector2(x, lip + size * .7), size * lerpf(.45, 1., swell), lit, swell)
			return
		var fall := .5 * GRAVITY * since * since
		if fall > DRIP:
			return
		var at := Vector2(x, lip + size + fall)
		var fade := 1. - smoothstep(DRIP * .35, DRIP, fall)
		var blur := maxf(size * 2., GRAVITY * since * .04)
		draw_line(at - Vector2(0., blur), at, Color(lit, .8 * fade), size * .7, true)

	# A bead of water: a dark rim where it bends the light away, the
	# picture it gathers low in its belly and a pinpoint glint on top.
	func _drop(at: Vector2, r: float, lit: Color, amount: float) -> void:
		_disc(at, r * 1.25, Color(0., 0., .05, .5 * amount))
		_disc(at + Vector2(0., .22 * r), r * .74, Color(lit, .62 * amount))
		_disc(at - Vector2(.32, .4) * r, r * .26, Color(1., 1., 1., .8 * amount))

	# The texture's disc reaches 31 of its 32 texels from the middle; half a
	# screen pixel round it keeps the smallest beads in sight on the wide
	# view and their edges smooth through the scope.
	func _disc(at: Vector2, r: float, tint: Color) -> void:
		var ext := Vector2.ONE * (r + _soft) * (32. / 31.)
		draw_texture_rect(BEAD, Rect2(at - ext, ext * 2.), false, tint)


## An amber news ticker along a band under the panel, as on the LED news
## bands of Tokyo's towers: a heavy rain warning, a warning of lightning and
## word that the last trains are running. The glyphs are strokes drawn on
## dot centres of an eleven-dot grid, rasterised once when the scene loads
## into a strip that loops. The band steps along it a whole column at a
## time, as an LED band does, and only redraws when it steps.
class Ticker:
	extends "res://src/ink.gd"
	const TEXT := "大雨ケイホウ・カミナリニチュウイ・シュウデンウンテンチュウ・   "
	# A glyph's cell is eleven dots and a dot of space round it.
	const CELL := 13
	const DOTS := 11
	const SPEED := 28.
	const AMBER := Color(1., .63, .18)
	const GLYPHS := {
		"大": [[0, 3, 10, 3], [5, 0, 5, 4, 1, 10], [6, 5, 10, 10]],
		"雨": [[0, 0, 10, 0], [5, 0, 5, 9], [1, 2, 1, 10], [1, 2, 9, 2, 9, 10], [3, 4, 3, 5], [3, 7, 3, 8], [7, 4, 7, 5], [7, 7, 7, 8]],
		"ケ": [[4, 0, 1, 5], [3, 3, 10, 3], [7, 3, 7, 6, 3, 10]],
		"イ": [[9, 0, 1, 6], [6, 3, 6, 10]],
		"ホ": [[0, 3, 10, 3], [5, 0, 5, 10], [3, 6, 1, 9], [7, 6, 9, 9]],
		"ウ": [[5, 0, 5, 1], [1, 2, 1, 5], [1, 2, 9, 2, 9, 5, 5, 10]],
		"カ": [[0, 3, 9, 3, 9, 9, 7, 10], [5, 0, 5, 4, 1, 10]],
		"ミ": [[2, 0, 8, 2], [3, 4, 7, 5], [1, 7, 9, 10]],
		"ナ": [[0, 4, 10, 4], [6, 0, 6, 6, 2, 10]],
		"リ": [[2, 1, 2, 6], [8, 0, 8, 6, 4, 10]],
		"ニ": [[2, 2, 8, 2], [0, 9, 10, 9]],
		"チ": [[8, 0, 2, 2], [0, 5, 10, 5], [5, 1, 5, 7, 2, 10]],
		"ュ": [[2, 5, 7, 5, 7, 9], [1, 9, 9, 9]],
		"シ": [[1, 1, 3, 2], [0, 4, 2, 5], [1, 10, 10, 3]],
		"テ": [[1, 1, 9, 1], [0, 4, 10, 4], [5, 4, 5, 7, 2, 10]],
		"デ": [[0, 2, 7, 2], [0, 5, 8, 5], [4, 5, 4, 7, 1, 10], [8, 0, 8, 1], [10, 0, 10, 1]],
		"ン": [[1, 1, 3, 3], [1, 10, 10, 2]],
		"・": [[5, 5, 5, 5]],
		" ": [],
	}
	## A stretch a stray round killed: the dots across it stay dark as the
	## text scrolls through, but for a few stuck on.
	const DEAD := 3.2
	var strip: ImageTexture
	var column := -1
	## Each stretch killed by a stray round: where, and when it arrives.
	var dead: Array[Vector2] = []
	var _now := 0.
	var _killed := 0

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	## Whether a glyph's strokes light the dot at a column and row.
	static func lit(strokes: Array, c: int, r: int) -> bool:
		var at := Vector2(c, r)
		for each in strokes:
			for i in range(0, maxi(each.size() - 2, 1), 2):
				var a := Vector2(each[i], each[i + 1])
				var ab := Vector2(each[mini(i + 2, each.size() - 2)], each[mini(i + 3, each.size() - 1)]) - a
				var u := clampf((at - a).dot(ab) / maxf(ab.length_squared(), .0001), 0., 1.)
				if at.distance_to(a + ab * u) < .68:
					return true
		return false

	## The whole message as one row of glyph cells, white where a dot is lit.
	static func dots() -> Image:
		var image := Image.create(TEXT.length() * CELL, CELL, false, Image.FORMAT_RGBA8)
		for k in TEXT.length():
			var strokes: Array = GLYPHS[TEXT[k]]
			for r in DOTS:
				for c in DOTS:
					if lit(strokes, c, r):
						image.set_pixel(k * CELL + 1 + c, 1 + r, Color.WHITE)
		image.generate_mipmaps()
		return image

	## The first column in view: whole steps, looping round the message.
	static func step(at_time: float) -> int:
		return posmod(floori(at_time * SPEED), TEXT.length() * CELL)

	## How many stretches are dead by a time.
	func killed(at_time: float) -> int:
		var n := 0
		for each in dead:
			n += int(each.y <= at_time)
		return n

	func present(at_time: float) -> void:
		_now = at_time
		var now := step(at_time)
		var n := killed(at_time)
		if now != column or n != _killed:
			column = now
			_killed = n
			queue_redraw()

	func _draw() -> void:
		if strip == null:
			strip = ImageTexture.create_from_image(dots())
		# The band's light on the wet facade, its dark housing, then the dots.
		glow(BAND.get_center(), 26., Color(1., .55, .16, .13), .2)
		box(Color(.05, .03, .05, .94), BAND.position.x - .5, BAND.position.y - .45, BAND.size.x + 1., BAND.size.y + .9)
		var shown := Rect2(maxi(column, 0), 0., BAND.size.x / BAND.size.y * CELL, CELL)
		draw_texture_rect_region(strip, BAND, shown, AMBER)
		var dot := BAND.size.y / CELL
		for k in dead.size():
			if dead[k].y > _now:
				continue
			var x := dead[k].x
			var wide := DEAD * (.75 + .5 * Glass.hashed(x * 3.1 + k))
			var gap := Rect2(x - wide * .5, BAND.position.y, wide, BAND.size.y).intersection(BAND)
			box(Color(.05, .03, .05, .97), gap.position.x, gap.position.y, gap.size.x, gap.size.y)
			for i in 3:
				var c := floorf((gap.position.x - BAND.position.x) / dot + Glass.hashed(x + i * 7.3) * gap.size.x / dot)
				var r := 1. + floorf(Glass.hashed(x * 1.7 + i * 2.9) * DOTS)
				box(AMBER, BAND.position.x + c * dot + dot * .15, BAND.position.y + r * dot + dot * .15, dot * .7, dot * .7)
		box(Color(.36, .26, .3, .6), BAND.position.x - .5, BAND.position.y - .45, BAND.size.x + 1., .18)


## Where stray rounds reached the panel. Each round crushes the glass
## round a hole, with cracks running out from it, and kills the LED module
## behind it. Every other module shows torn data instead of going dark.
## The driver the module feeds sticks on one colour from there to the
## panel's edge, and a few LEDs on the module's rim short on and off.
## A hole shows only once its round arrives.
class Scar:
	extends "res://src/ink.gd"
	const MOST := 6
	## LEDs along the side of one module of the panel.
	const MODULE := 8
	const STUCK: Array[Color] = [Color(1., .26, .88), Color(.3, 1., .52)]
	const NOISE: Array[Color] = [
		Color(1., .26, .88), Color(.3, 1., .52), Color(.92, .95, 1.),
		Color(.36, .9, 1.), Color(1., .78, .3), Color(0., 0., .02),
	]
	var holes: Array[Vector3] = []
	var live := 1.
	var _shown := -1
	var _level := -1.
	var _sparks: Array[Sputter] = []

	func _ready() -> void:
		for k in MOST:
			var spark := Sputter.new()
			spark.visible = false
			add_child(spark)
			_sparks.append(spark)

	## How many rounds have arrived by a time.
	func arrived(t: float) -> int:
		var n := 0
		for hole in holes:
			n += int(hole.z <= t)
		return n

	## Seconds since the latest round arrived, or -1 before the first.
	func since(t: float) -> float:
		var latest := -INF
		for hole in holes:
			if hole.z <= t:
				latest = maxf(latest, hole.z)
		return t - latest if latest > -INF else -1.

	func clear() -> void:
		holes.clear()
		_shown = 0
		for spark in _sparks:
			spark.aim(Rect2(), 0)
			spark.visible = false
		queue_redraw()

	## The module behind a hole, in the panel's parent space.
	func module(k: int) -> Rect2:
		var side := MODULE * PITCH
		var corner := (Vector2(holes[k].x, holes[k].y) / side).floor() * side
		return Rect2(RECT.position + corner, Vector2(side, side)).intersection(RECT)

	func present(t: float, light: float, reduced: bool) -> void:
		var n := arrived(t)
		var level := snappedf(light, .05)
		if n != _shown or level != _level:
			if n != _shown:
				for k in MOST:
					_sparks[k].aim(module(k) if k < n else Rect2(), k)
			_shown = n
			_level = level
			live = light
			queue_redraw()
		for k in MOST:
			_sparks[k].visible = (
				k < n and not reduced and light > .5
				and Glass.hashed(floorf(t * 12.) * 1.37 + k * 17.3) > .62
			)

	func _draw() -> void:
		var n := mini(_shown, holes.size())
		for k in n:
			_module(k)
		for k in n:
			_crack(RECT.position + Vector2(holes[k].x, holes[k].y), k)

	# The LEDs behind the hole and the line its driver feeds.
	func _module(k: int) -> void:
		var tile := module(k)
		var at := Vector2(holes[k].x, holes[k].y)
		var key := k * 7.31 + at.x * .37 + at.y * .91
		var tint: Color = STUCK[k % 2]
		if k % 2 == 0:
			var row := RECT.position.y + floorf(at.y / PITCH) * PITCH
			draw_rect(Rect2(tile.end.x, row, RECT.end.x - tile.end.x, PITCH), Color(tint, .6 * live))
		else:
			var column := RECT.position.x + floorf(at.x / PITCH) * PITCH
			draw_rect(Rect2(column, tile.end.y, PITCH, RECT.end.y - tile.end.y), Color(tint, .55 * live))
		draw_rect(tile, Color(.008, .01, .026, .96))
		var cells := Vector2i((tile.size / PITCH - Vector2(.01, .01)).ceil())
		for j in cells.y:
			var lane := Glass.hashed(key + j * 5.9)
			for i in cells.x:
				var cell := Rect2(tile.position + Vector2(i, j) * PITCH, Vector2(PITCH, PITCH)).intersection(tile)
				var roll := Glass.hashed(key + i * 3.7 + j * 11.3)
				if k % 2 == 1:
					# Torn data: each row runs one colour from a random column.
					if i >= int(lane * cells.x * .8):
						var c: Color = NOISE[int(lane * 61.) % NOISE.size()]
						draw_rect(cell.grow(-.08), Color(c, (.5 + .35 * roll) * live))
				elif roll > .94:
					# A few LEDs of a dead module still glow faintly.
					draw_rect(cell.grow(-.1), Color(STUCK[int(roll * 97.) % 2], .4 * live))

	# The glass over it: crushed white round the hole, cracks running out in
	# a few jagged steps and a broken web between them.
	func _crack(at: Vector2, k: int) -> void:
		var key := k * 7.31 + at.x * .37 + at.y * .91
		var crack := Color(.84, .9, 1.)
		for i in 7:
			var a := TAU * (i + Glass.hashed(key + i * 3.1) * .6) / 7.
			var length := 3. + 7. * Glass.hashed(key + i * 5.3)
			var p := at
			for j in 3:
				a += (Glass.hashed(key + i * 2.2 + j) - .5) * .55
				var q := _inside(p + Vector2.from_angle(a) * length / 3.)
				draw_line(p, q, Color(crack, .46 - .1 * j), .24 - .05 * j, true)
				p = q
			if Glass.hashed(key + i * 9.7) < .6:
				var from := TAU * i / 7. + .2
				draw_arc(at, 2.4 + 1.2 * Glass.hashed(key + i), from, from + .7, 5, Color(crack, .26), .15, true)
		draw_circle(at, 1.35, Color(.8, .86, 1., .16))
		draw_circle(at, .85, Color(.88, .92, 1., .3))
		draw_circle(at, .6, Color(.75, .82, .98, .65))
		draw_circle(at, .38, Color(0., 0., 0., 1.))

	static func _inside(p: Vector2) -> Vector2:
		return p.clamp(RECT.position + Vector2(.2, .2), RECT.end - Vector2(.2, .2))


## A few LEDs on the rim of a shot module, shorting on and off.
class Sputter:
	extends "res://src/ink.gd"
	var cells := PackedVector2Array()

	func aim(tile: Rect2, k: int) -> void:
		cells.clear()
		if tile.has_area():
			var key := k * 13.7 + tile.position.x * .53 + tile.position.y * .29
			var span := Vector2i((tile.size / PITCH - Vector2(.01, .01)).ceil())
			for i in 3:
				var u := int(Glass.hashed(key + i * 4.1) * span.x)
				var v := int(Glass.hashed(key + i * 6.7) * span.y)
				match int(Glass.hashed(key + i * 8.3) * 4.):
					0:
						v = 0
					1:
						v = span.y - 1
					2:
						u = 0
					_:
						u = span.x - 1
				cells.append(tile.position + Vector2(u, v) * PITCH)
		queue_redraw()

	func _draw() -> void:
		for c in cells:
			draw_rect(Rect2(c, Vector2(PITCH, PITCH)).grow(-.08), Color(1., .97, .9, .9))


## The panel with no picture: dark LEDs behind wet glass.
class Unlit:
	extends Face

	func _paint_plane() -> void:
		place(RECT.position)
		_rgb("070a18", "04050d")
		place(Vector2.ZERO)


## The picture tearing as the supply surges: torn bands of colour and a
## slice of the picture's light, jolted up and down from frame to frame.
class Tear:
	extends Face

	func _paint_plane() -> void:
		place(RECT.position)
		var w := RECT.size.x
		for band in [[4., 1.6, "6ff4ff"], [9.5, .6, "ffffff"], [13., 3.2, "ff4fd2"], [19.5, 1., "fff1a6"], [22.5, .5, "7d9bff"]]:
			var y: float = band[0]
			var h: float = band[1]
			box(Color(band[2], .85), 0., y, w, h)
			box(Color(band[2], .35), w * .3, y - .6, w * .7, .6)
		for i in 26:
			var at := V(fposmod(i * 7.31, w), 3. + fposmod(i * 5.17, RECT.size.y - 6.))
			box(Color(1., 1., 1., .5), at.x, at.y, .6, .35)
		place(Vector2.ZERO)


## The refresh line that runs down the panel between programmes.
class Scan:
	extends Face

	func _paint_plane() -> void:
		place(RECT.position)
		g("ffffff00", "f2f7ffd0", [0., -1.4, RECT.size.x, -1.4, RECT.size.x, 0., 0., 0.])
		box("ffffff", 0., 0., RECT.size.x, .4)
		g("f2f7ff90", "ffffff00", [0., .4, RECT.size.x, .4, RECT.size.x, 2.4, 0., 2.4])
		place(Vector2.ZERO)


## A vertical neon sign for a hotel, hung from a block between the glass
## tower and the lattice tower. The middle character's tube is failing:
## it sits on its own plane and stutters on the stage clock. A stray round
## breaks a character's tube for good, and the glow round the sign fades
## with each one lost.
class Neon:
	extends Face
	const AT := Vector2(241.8, 298.5)
	const GLYPHS := [
		[[.1, 1.5, 1.9, 1.5], [1., .4, 1., 5., .75, 4.7], [.55, 2.8, .15, 4.], [1.45, 2.8, 1.85, 4.]],
		[[.35, .8, 1.65, .8], [.05, 2.1, 1.95, 2.1], [1.05, 2.1, 1., 3.6, .45, 4.9]],
		[[.6, .6, .55, 3., .1, 4.9], [1.35, .5, 1.35, 4.6, 1.95, 3.9]],
	]
	const TUBE := Color(1., .3, .68)
	var faulty := false
	## A bit for each character whose tube is broken.
	var broken := 0

	## Which character's tubes a point in the towers' space falls on, or -1.
	static func glyph(at: Vector2) -> int:
		var p := at - AT
		if p.x < -.3 or p.x > 3.3:
			return -1
		for k in GLYPHS.size():
			var top := 1.2 + k * 6.2
			if p.y >= top - .6 and p.y < top + 5.6:
				return k
		return -1

	## The failing tube drops out in a short stutter every few seconds.
	static func flicker(t: float) -> float:
		var u := fposmod(t, 7.3)
		for gap in [Vector2(0., .06), Vector2(.14, .22), Vector2(.31, .34), Vector2(.6, 1.05)]:
			if u >= gap.x and u < gap.y:
				return .12
		return 1.

	func _paint_plane() -> void:
		place(AT)
		if not faulty:
			# The tubes light the rain around the sign and the edge of the
			# spire's glass beside it, less with each one broken.
			var left := 0
			for k in GLYPHS.size():
				left += int(broken & (1 << k) == 0)
			var halo := (left + 1.) / (GLYPHS.size() + 1.)
			glow(V(1.5, 10.), 30., Color(1., .26, .6, .22 * halo), 2.3)
			glow(V(1.5, 10.), 13., Color(1., .3, .66, .42 * halo), 2.6)
			glow(V(-3.2, 10.), 12., Color(1., .36, .72, .2 * halo), 3.6)
			box("120a26", 0., 0., 3., 20.)
			for side in [[0., 0., 3., 0.], [3., 0., 3., 20.], [3., 20., 0., 20.], [0., 20., 0., 0.]]:
				_stroke(Color(TUBE, .55), side, .2)
			box("0c1438", 1.2, -1.6, .5, 1.6)
		for k in GLYPHS.size():
			var lit := (not faulty and k != 1 or faulty and k == 1) and broken & (1 << k) == 0
			for stroke_at in GLYPHS[k]:
				var pts_at := []
				for i in range(0, stroke_at.size(), 2):
					pts_at.append_array([.5 + stroke_at[i], 1.2 + k * 6.2 + stroke_at[i + 1]])
				if lit:
					_stroke(Color(TUBE, .16), pts_at, 1.9)
					_stroke(Color(TUBE, .55), pts_at, .95)
					_stroke(Color(1., .9, .96), pts_at, .32)
				elif not faulty:
					_stroke(Color(.42, .2, .34, .9), pts_at, .3)
		if faulty and broken & 2 == 0:
			glow(V(1.5, 10.), 9., Color(1., .3, .68, .4), 1.2)
		place(Vector2.ZERO)
