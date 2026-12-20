extends Node2D
## A video screen on the face of the tower under the crane, across the bay.
## Three painted programmes take turns: a rain forecast, a soda advert and
## a koi pond. Each is a static plane, so a change is a cross-fade of
## opacity, with a bright refresh line wiping down the panel as the next
## one comes up. Each programme carries its own spill of coloured light
## onto the facade and a bloom around the bezel. Through the scope the
## picture resolves into a grid of LEDs; at 1x the grid's mipmaps blend it
## into an even tint instead of stripes. The rotation follows the stage
## clock. With reduced flashes the fades are slower and there is no
## refresh line. Rain runs down the glass and drips off the bezel, and the
## rain falling in front of the panel catches its light.
const RECT := Rect2(441., 255., 34., 27.)
const HOLD := 6.
const FADE := .55
const SLOW := 1.6
# One LED cell, in panel units.
const PITCH := .75
var programmes: Array = []
var scan := Scan.new()
var glass := Glass.new()
var neon := Neon.new()
var fault := Neon.new()
var _frame := Frame.new()


func _ready() -> void:
	# Haze across the bay mutes the panel a little.
	modulate = Color(.9, .92, 1.)
	var grid := Face.led_grid()
	for kind in 3:
		var show := Programme.new()
		show.kind = kind
		show.grid = grid
		show.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		show.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		programmes.append(show)
		add_child(show)
	add_child(_frame)
	add_child(scan)
	add_child(glass)
	fault.faulty = true
	add_child(neon)
	add_child(fault)


static func turn() -> float:
	return HOLD + FADE


## The programme on screen, the one coming up and how far the change has got.
static func schedule(t: float, reduced := false) -> Vector3:
	var u := fposmod(t, turn() * 3.)
	var k := floori(u / turn())
	var into := u - k * turn()
	var lead := SLOW if reduced else FADE
	var change := smoothstep(turn() - lead, turn(), into)
	return Vector3(k, (k + 1) % 3, change)


func present(t: float, reduced: bool) -> void:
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
	fault.modulate.a = 1. if reduced else Neon.flicker(t)
	scan.visible = not reduced and change > 0. and change < 1.
	if scan.visible:
		scan.position.y = change * RECT.size.y
		scan.modulate.a = sin(PI * change)
	# The water takes its light from whatever is on screen.
	var spill: Color = Programme.SPILL[k].lerp(Programme.SPILL[next], change)
	glass.tint = Color(spill, 1.)
	glass.t = t
	glass.queue_redraw()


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


class Programme:
	extends Face
	enum { FORECAST, SODA, KOI }
	const SPILL := [Color(.36, .55, 1., .3), Color(1., .42, .62, .3), Color(.3, .86, .92, .26)]
	var kind := FORECAST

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
		_falloff(.14)
		_leds(.36)
		place(Vector2.ZERO)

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
	var t := 0.
	var tint := Color.WHITE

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
		for k in CURTAIN:
			var each := streak(t, k)
			var light: float = each[1]
			if light > .03:
				var foot: Vector2 = each[0]
				draw_line(foot - Vector2(WIND, 1.) * 2.4, foot, Color(lit, .8 * light), .26, true)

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
		draw_circle(at, r * 1.25, Color(0., 0., .05, .5 * amount), true, -1., true)
		draw_circle(at + Vector2(0., .22 * r), r * .74, Color(lit, .62 * amount), true, -1., true)
		draw_circle(at - Vector2(.32, .4) * r, r * .26, Color(1., 1., 1., .8 * amount), true, -1., true)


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
## it sits on its own plane and stutters on the stage clock.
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
			# spire's glass beside it.
			glow(V(1.5, 10.), 30., Color(1., .26, .6, .22), 2.3)
			glow(V(1.5, 10.), 13., Color(1., .3, .66, .42), 2.6)
			glow(V(-3.2, 10.), 12., Color(1., .36, .72, .2), 3.6)
			box("120a26", 0., 0., 3., 20.)
			for side in [[0., 0., 3., 0.], [3., 0., 3., 20.], [3., 20., 0., 20.], [0., 20., 0., 0.]]:
				_stroke(Color(TUBE, .55), side, .2)
			box("0c1438", 1.2, -1.6, .5, 1.6)
		for k in GLYPHS.size():
			var lit := not faulty and k != 1 or faulty and k == 1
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
		if faulty:
			glow(V(1.5, 10.), 9., Color(1., .3, .68, .4), 1.2)
		place(Vector2.ZERO)
