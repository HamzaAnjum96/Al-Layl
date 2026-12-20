extends Node2D
## A video screen on the face of the tower under the crane, across the bay.
## Three painted programmes take turns: a rain forecast, a soda advert and
## a koi pond. Each is a static plane, so a change is a cross-fade of
## opacity, with a bright refresh line wiping down the panel as the next
## one comes up. Each programme carries its own spill of coloured light
## onto the facade. The rotation follows the stage clock. With reduced
## flashes the fades are slower and there is no refresh line.
const RECT := Rect2(441., 255., 34., 27.)
const HOLD := 6.
const FADE := .55
const SLOW := 1.6
var programmes: Array = []
var scan := Scan.new()
var neon := Neon.new()
var fault := Neon.new()
var _frame := Frame.new()


func _ready() -> void:
	# Haze across the bay mutes the panel a little.
	modulate = Color(.9, .92, 1.)
	for kind in 3:
		var show := Programme.new()
		show.kind = kind
		programmes.append(show)
		add_child(show)
	add_child(_frame)
	add_child(scan)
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


class Face:
	extends "res://src/batch/plane.gd"

	func _rgb(top: Variant, bottom: Variant, axis := 1) -> void:
		g(top, bottom, [0., 0., RECT.size.x, 0., RECT.size.x, RECT.size.y, 0., RECT.size.y], axis)

	# Rows of LEDs read as fine dark lines through the scope.
	func _rows(alpha: float) -> void:
		var y := .55
		while y < RECT.size.y:
			box(Color(0., 0., .05, alpha), 0., y, RECT.size.x, .16)
			y += .75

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
		place(RECT.position)
		match kind:
			FORECAST:
				_forecast()
			SODA:
				_soda()
			KOI:
				_koi()
		_rows(.16)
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
			glow(V(1.5, 10.), 9., Color(1., .28, .66, .3), 2.4)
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
					_stroke(Color(TUBE, .5), pts_at, .85)
					_stroke(Color(1., .9, .96), pts_at, .3)
				elif not faulty:
					_stroke(Color(.42, .2, .34, .9), pts_at, .3)
		if faulty:
			glow(V(1.5, 10.), 4., Color(1., .3, .68, .35), 1.)
		place(Vector2.ZERO)
