extends Node2D
## An advertising airship over the bay. It comes out from behind the inn,
## cruises slowly left under the moon and behind the crane's jib, comes
## about short of the lattice tower and cruises back behind the inn. An LED
## panel on each side of its envelope scrolls the name of an original
## harbour company, ミナトカイウン, in dot-matrix katakana. It carries a red
## beacon above and one below, a red light on its left side and a green one
## on its right, and a white light at its tail. The beacons beat; with
## reduced flashes they glow steadily. Lightning lights its envelope. The
## rain falling round the panel catches its light. It follows the stage
## clock, so a pause, a seek or a replay shows the same sky.
const Ticker := preload("res://missions/tokyo/billboard.gd").Ticker
const Sight := preload("res://missions/tokyo/sight.gd")
const Breeze := preload("res://src/air/breeze.gd")
const PERIOD := 240.
## When it first comes out from behind the inn, then how long it cruises
## out, comes about and cruises back.
const LEG := Vector4(6., 60., 10., 60.)
## Where it comes out from behind the inn and where it comes about.
const FROM := Vector2(590., 217.)
const TURN := Vector2(362., 213.)
## The inn's left edge, which hides the ship at either end of its run.
const INN := 527.5
## The envelope's length and depth.
const SIZE := Vector2(34., 9.4)
## How narrow it looks nose on, as it comes about.
const ROUND := .28
const HULL := Color(.075, .08, .17)
const CROWN := Color(.5, .6, .95, .32)
const BELLY := Color(1., .6, .42, .26)
const PORT := Color(1., .2, .16)
const STARBOARD := Color(.25, 1., .5)
const WHITE := Color(1., .97, .92)
const BEACON := 1.1
var hull := Hull.new()
var fins := Fins.new()
var panel := Board.new()
var lights := Lights.new()
## The rain round the panel, lit by it.
var wet := Wet.new()


func _init() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	wet.material = add
	for part in [hull, fins, panel, lights, wet]:
		add_child(part)


## Where the airship is at a time and which way it faces: its middle, then 1
## with its nose to the left, -1 to the right and between them as it comes
## about. Out of its run it waits behind the inn.
static func route(t: float) -> Vector3:
	var u := fposmod(t - LEG.x, PERIOD)
	if t < LEG.x or u >= LEG.y + LEG.z + LEG.w:
		return Vector3(FROM.x, FROM.y, 1.)
	if u < LEG.y:
		var at := FROM.lerp(TURN, u / LEG.y)
		return Vector3(at.x, at.y, 1.)
	if u < LEG.y + LEG.z:
		var k := (u - LEG.y) / LEG.z
		# It swings a little further out as it comes about.
		return Vector3(TURN.x - 5. * sin(PI * k), TURN.y - .6 * sin(PI * k), cos(PI * k))
	var at := TURN.lerp(FROM, (u - LEG.y - LEG.z) / LEG.w)
	return Vector3(at.x, at.y, -1.)


## How wide the envelope looks for which way it faces: its length side on,
## narrowing to its round section as it comes about, then mirrored.
static func width(facing: float) -> float:
	var across := 1. - facing * facing
	return (1. if facing >= 0. else -1.) * sqrt(facing * facing + ROUND * ROUND * across)


## Whether it is out from behind the inn at a time.
static func flying(t: float) -> bool:
	var u := fposmod(t - LEG.x, PERIOD)
	return t >= LEG.x and u < LEG.y + LEG.z + LEG.w


## Whether it is out from behind the inn, at least half of it in sight.
static func in_sight(t: float) -> bool:
	return flying(t) and route(t).x < INN


## Shows the airship at a time, carried by the scope's drift.
func present(t: float, reduced: bool, flash := 0., drift := Vector2.ZERO) -> void:
	visible = flying(t)
	if not visible:
		return
	var at := route(t)
	# A slow bob and pitch on the wind.
	position = Vector2(at.x, at.y + .5 * sin(t * .7)) + drift
	rotation = .018 * sin(t * .7 + 1.1)
	# As it comes about the envelope narrows to its round section, the
	# fins at the tail close in on its middle and the panel on its side
	# turns away. The text reads the right way round on either side.
	hull.scale.x = width(at.z)
	fins.scale.x = at.z
	panel.position = Vector2(Board.MIDDLE.x * at.z, Board.MIDDLE.y)
	panel.scale.x = absf(at.z)
	panel.modulate.a = smoothstep(.3, .65, absf(at.z))
	panel.present(t)
	lights.present(t, reduced, at.z)
	# The drops belong to the sky, which the scope's drift carries with the
	# ship, so the ship sails on through them.
	wet.present(t, reduced, transform.affine_inverse() * Transform2D(0., drift), at.z, panel.modulate.a)
	var lit := Color(1. + .7 * flash, 1. + .7 * flash, 1. + .9 * flash)
	hull.modulate = lit
	fins.modulate = lit


## The envelope and the gondola under it, painted once.
class Hull:
	extends "res://missions/tokyo/batch.gd"

	## The envelope's outline about its middle, nose to the left: full at
	## the nose, tapering to the tail.
	static func envelope() -> PackedVector2Array:
		var shape := PackedVector2Array()
		for i in 40:
			var a := TAU * i / 40.
			var x := -cos(a) * SIZE.x * .5
			var taper := 1. - .32 * smoothstep(0., 1., x / (SIZE.x * .5))
			shape.append(Vector2(x, sin(a) * SIZE.y * .5 * taper))
		return shape

	func _paint_plane() -> void:
		var shape: PackedVector2Array = envelope()
		var half := SIZE * .5
		g(HULL.lightened(.12), HULL.darkened(.2), Array(shape).reduce(func(acc: Array, v: Vector2) -> Array: return acc + [v.x, v.y], []))
		# Sky light along its crown and the city's warm light on its belly.
		var crown := PackedVector2Array()
		var belly := PackedVector2Array()
		for v in shape:
			crown.append(Vector2(v.x * .96, minf(v.y, 0.) * .98))
			belly.append(Vector2(v.x * .94, maxf(v.y, 0.) * .97))
		var colors := PackedColorArray()
		for v in crown:
			colors.append(Color(CROWN, CROWN.a * clampf(-v.y / half.y, 0., 1.) * clampf(1.2 - absf(v.x) / half.x, 0., 1.)))
		shade_shape(crown, colors)
		colors = PackedColorArray()
		for v in belly:
			colors.append(Color(BELLY, BELLY.a * clampf(v.y / half.y, 0., 1.)))
		shade_shape(belly, colors)
		# The seams of its gores.
		for y in [-.45, .45]:
			l(Color(.3, .36, .6, .22), [-half.x * .82, y * half.y, half.x * .75, y * half.y * .8], .12)
		# The gondola and its warm windows.
		g("262a44", "121427", [-6.4, half.y - .6, 2.6, half.y - .6, 2.2, half.y + 2.1, -5.6, half.y + 2.1])
		for i in 4:
			box(Color(1., .78, .5, .75), -5.2 + i * 1.75, half.y + .45, .9, .6)


## The fins above and below the tail, painted once. The two at its sides lie
## edge on, so the lights draw them as they turn.
class Fins:
	extends "res://missions/tokyo/batch.gd"
	const SHADE := Color(.052, .056, .12)

	## Where a fin meets the envelope and where its tip runs, from its
	## leading edge back: x along the airship, then the reach out from its
	## axis.
	const ROOT := Vector3(-8., .4, 2.1)
	const TIP := Vector3(-2.6, .2, 4.5)

	func _paint_plane() -> void:
		var tail := SIZE.x * .5
		for side in [-1., 1.]:
			p(SHADE, [tail + ROOT.x, side * ROOT.z, tail + TIP.x, side * TIP.z, tail + TIP.y, side * (TIP.z - .2), tail + ROOT.y, side * .5])


## The LED panel: the message rasterised once into a looping strip of dots
## in the ticker's lettering, stepped along a whole column at a time.
class Board:
	extends "res://src/ink.gd"
	const TEXT := "ミナトカイウン・"
	## The letter ト, which the ticker does not use.
	const TO := [[3, 0, 3, 10], [3, 4, 8, 6]]
	## The panel's face about its own middle, which sits a little forward
	## of the envelope's.
	const RECT := Rect2(-9.6, -2.15, 19.2, 4.3)
	const MIDDLE := Vector2(-1.2, -.2)
	const SCROLL := 14.
	const LIT := Color(.55, .95, 1.)
	var strip: ImageTexture
	var column := -1

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	## The strokes of a letter of the message.
	static func strokes(letter: String) -> Array:
		return TO if letter == "ト" else Ticker.GLYPHS[letter]

	## The whole message as one row of glyph cells, white where a dot is lit.
	static func dots() -> Image:
		var image := Image.create(TEXT.length() * Ticker.CELL, Ticker.CELL, false, Image.FORMAT_RGBA8)
		for k in TEXT.length():
			var lines := strokes(TEXT[k])
			for r in Ticker.DOTS:
				for c in Ticker.DOTS:
					if Ticker.lit(lines, c, r):
						image.set_pixel(k * Ticker.CELL + 1 + c, 1 + r, Color.WHITE)
		image.generate_mipmaps()
		return image

	## How many columns of dots show across the panel.
	static func shown() -> int:
		return roundi(RECT.size.x / RECT.size.y * Ticker.CELL)

	## The first column in view at a time, looping round the message.
	static func step(t: float) -> int:
		return posmod(floori(t * SCROLL), TEXT.length() * Ticker.CELL)

	func present(t: float) -> void:
		var now := step(t)
		if now != column:
			column = now
			queue_redraw()

	func _draw() -> void:
		if strip == null:
			strip = ImageTexture.create_from_image(dots())
		var frame := RECT.grow(.25)
		draw_rect(frame, Color(.03, .04, .09, .95))
		glow(Vector2.ZERO, RECT.size.x * .62, Color(.4, .8, 1., .16), .4)
		draw_texture_rect_region(strip, RECT, Rect2(column, 0., shown(), Ticker.CELL), LIT)


## The beacons, the side light and the tail light.
class Lights:
	extends "res://src/ink.gd"
	var _t := 0.
	var _reduced := false
	var _facing := 1.

	## How brightly a beacon beats at a time: a short red pulse, or a
	## steady glow with reduced flashes.
	static func beat(t: float, reduced: bool, key := 0.) -> float:
		if reduced:
			return .55
		return .12 + .88 * pow(maxf(0., sin((t + key) * TAU * BEACON / 2.)), 10.)

	func present(t: float, reduced: bool, facing: float) -> void:
		_t = t
		_reduced = reduced
		_facing = facing
		queue_redraw()

	## Where a point on the airship shows as it comes about: x along it, y
	## down and z out of its near side.
	static func seen(at: Vector3, facing: float) -> Vector2:
		return Vector2(at.x * facing + at.z * sqrt(maxf(0., 1. - facing * facing)), at.y)

	## Its left side shows red and its right side green.
	static func side(facing: float) -> Color:
		return PORT if facing > 0. else STARBOARD

	func _draw() -> void:
		var half := SIZE * .5
		# The fins at its sides lie edge on: side on they show as a lit
		# edge along the tail, and they open out as it comes about.
		for side in [-1., 1.]:
			var edge := PackedVector2Array()
			for x in [half.x + Fins.ROOT.x, half.x + Fins.TIP.x, half.x + Fins.TIP.y, half.x + Fins.ROOT.y]:
				var reach: float = Fins.ROOT.z if x == half.x + Fins.ROOT.x or x == half.x + Fins.ROOT.y else Fins.TIP.z
				edge.append(seen(Vector3(x, 0., side * reach), _facing))
			var ends := Vector2(INF, -INF)
			for v in edge:
				ends = Vector2(minf(ends.x, v.x), maxf(ends.y, v.x))
			draw_line(Vector2(ends.x, .05), Vector2(ends.y, -.05), Color(Fins.SHADE.lightened(.3), .85), .5)
		# The fins above and below turn edge on as it comes nose or tail on.
		var edge_on := 1. - smoothstep(0., .3, absf(_facing))
		if edge_on > 0.:
			var x := (half.x + (Fins.TIP.x + Fins.TIP.y) * .5) * _facing
			for side in [-1., 1.]:
				draw_line(Vector2(x, side * Fins.ROOT.z * .8), Vector2(x, side * Fins.TIP.z), Color(Fins.SHADE.lightened(.3), .85 * edge_on), .5)
		var top := beat(_t, _reduced)
		var low := beat(_t, _reduced, .45)
		for each in [[Vector2(-2., -half.y - .25), top], [Vector2(-1.6, half.y + 2.35), low]]:
			var at: Vector2 = each[0]
			var level: float = each[1]
			at.x *= _facing
			glow(at, 1.2 + 2.6 * level, Color(PORT, .55 * level))
			draw_circle(at, .32, Color(PORT.lightened(.3), .4 + .6 * level))
		var light := side(_facing)
		var nav := seen(Vector3(-6.2, half.y + 1.3, 0.), _facing)
		glow(nav, 1.6, Color(light, .45))
		draw_circle(nav, .26, light.lightened(.3))
		var tail := seen(Vector3(half.x + .9, -.1, 0.), _facing)
		glow(tail, 1.5, Color(WHITE, .4))
		draw_circle(tail, .24, WHITE)


## The rain round the panel, lit by its dots: streaks that fall through the
## panel's light on the slant of the rain, brightest beside the panel and
## fading into the dark round it. The drops belong to the sky, not the
## ship, so it sails on through them. With reduced flashes the slant holds
## steady.
class Wet:
	extends Node2D
	## How far the panel's light reaches into the rain round it, and the
	## margin round the panel it can light at all.
	const REACH := 3.4
	const AROUND := Vector2(5., 8.)
	## The band of sky the drops fall through, how fast and how far apart
	## their lines stand, and how long their streaks are.
	const BAND := Vector2(197., 235.)
	const SPEED := 18.
	const COLUMN := 1.15
	const DROPS := 2
	const STREAK := 1.6
	## The street's rain, which leans left as it falls.
	const WIND := -.31
	## The rain is too fine to see through less of the scope than this, so
	## it isn't drawn.
	const FINE := 2.
	var _t := 0.
	var _reduced := false
	var _facing := 1.
	var _shine := 1.
	## From the sky's frame into the ship's.
	var _sky := Transform2D()
	var _drawn := -INF
	var _on := false

	## The time, whether flashes are reduced, the sky's frame seen from the
	## ship, which way the ship faces and how brightly its panel shows. It
	## redraws at most thirty times a second, only in sight and only where
	## the scope makes the rain big enough to see, and clears once when it
	## goes.
	func present(t: float, reduced: bool, sky: Transform2D, facing: float, shine: float) -> void:
		_t = t
		_reduced = reduced
		_sky = sky
		_facing = facing
		_shine = shine
		var fine := (
			shine > .01 and get_global_transform_with_canvas().get_scale().x >= FINE
			and Sight.shown(self).intersects(zone(facing))
		)
		if (fine and absf(t - _drawn) >= 1. / 30.) or (_on and not fine):
			_drawn = t
			queue_redraw()
		_on = fine

	## The panel's face in the ship's frame as it faces.
	static func face(facing: float) -> Rect2:
		var middle := Vector2(Board.MIDDLE.x * facing, Board.MIDDLE.y)
		var half := Board.RECT.size * .5 * Vector2(absf(facing), 1.)
		return Rect2(middle - half, half * 2.)

	## Where the panel can light the rain, streaks and all.
	static func zone(facing: float) -> Rect2:
		return face(facing).grow_individual(AROUND.x, AROUND.y, AROUND.x, AROUND.y)

	## How brightly the panel lights a drop at a point in the ship's frame:
	## fully in front of its face, fading with the distance from it.
	static func catch(at: Vector2, facing: float) -> float:
		var area := face(facing)
		if not zone(facing).has_point(at):
			return 0.
		var gap := Vector2(
			maxf(0., maxf(area.position.x - at.x, at.x - area.end.x)),
			maxf(0., maxf(area.position.y - at.y, at.y - area.end.y))
		)
		return exp(-gap.length_squared() / (REACH * REACH))

	## How far the rain leans across for each unit it falls. The gust
	## reaches the ship at its own place along the bay.
	static func lean(t: float, x: float, reduced := false) -> float:
		if reduced:
			return WIND
		return -WIND * Breeze.flow(t, x) / .75

	static func mix(n: float) -> float:
		return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.)

	## Drop k on line c at a time, in the sky's frame: it falls down the
	## band and crosses its line half way down, and each fall takes a new
	## place along it.
	static func drop(t: float, c: int, k: int, slant: float) -> Vector2:
		var span := BAND.y - BAND.x
		var key := c * 3.17 + k * 1.31
		var u := t * SPEED * (.85 + .3 * mix(key + 4.1)) / span + mix(key)
		var cycle := floorf(u)
		var fall := (u - cycle) * span
		var x := (c + mix(key + cycle * 3.71)) * COLUMN
		return Vector2(x + slant * (fall - span * .5), BAND.x + fall)

	## The drops on the lines that cross the panel's light, in one batch:
	## bright at the drop, fading up its trail.
	func _draw() -> void:
		if _shine <= .01 or get_global_transform_with_canvas().get_scale().x < FINE:
			return
		var area := zone(_facing)
		var to_sky := _sky.affine_inverse()
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for corner in [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]:
			var at: Vector2 = to_sky * corner
			lo = lo.min(at)
			hi = hi.max(at)
		var slant := lean(_t, (lo.x + hi.x) * .5, _reduced)
		var reach := absf(slant) * (BAND.y - BAND.x) * .5 + COLUMN
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		var span := BAND.y - BAND.x
		for c in range(floori((lo.x - reach) / COLUMN) - 1, ceili((hi.x + reach) / COLUMN) + 1):
			for k in DROPS:
				# drop()'s sums, skipping the drops above or below the light
				# before placing them across their lines.
				var key := c * 3.17 + k * 1.31
				var u := _t * SPEED * (.85 + .3 * mix(key + 4.1)) / span + mix(key)
				var cycle := floorf(u)
				var fall := (u - cycle) * span
				var y := BAND.x + fall
				if y < lo.y or y > hi.y:
					continue
				var foot := Vector2((c + mix(key + cycle * 3.71)) * COLUMN + slant * (fall - span * .5), y)
				var tip: Vector2 = _sky * foot
				var light := catch(tip, _facing) * _shine
				if light < .02:
					continue
				var tail: Vector2 = _sky * (foot - Vector2(slant, 1.) * STREAK)
				var middle := (tip + tail) * .5
				points.append(tail)
				points.append(middle)
				points.append(middle)
				points.append(tip)
				colors.append(Color(Board.LIT, .2 * light))
				colors.append(Color(Board.LIT, .55 * light))
		if not points.is_empty():
			draw_multiline_colors(points, colors, .22, true)
