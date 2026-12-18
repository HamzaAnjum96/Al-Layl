extends "res://src/batch/plane.gd"
## A roof-mounted cinema hoarding. One severed wire turns its other eyelet
## into the hinge. Losing both releases it from the current swing pose.
const ORIGIN := Vector2(230, 131)
const SIZE := Vector2(237, 107)
const PRINT_SCALE := Vector2(1., SIZE.y / 132.)
const HOOKS := [20., 217.]
const BEAM_Y := 53.
const GROUND := 648.
var _cuts := [INF, INF]
var _anchor := -1
var _released := INF
var _launch := Transform2D.IDENTITY
var _velocity := Vector2.ZERO
var _omega := 0.
var _print := Print.new()
var _contact := Contact.new()
var _drips := Drips.new()
var _damage := Damage.new()


func _ready() -> void:
	add_child(_contact)
	add_child(_print)
	_print.add_child(_drips)
	_print.add_child(_damage)
	reset()


func reset() -> void:
	_damage.holes.clear()
	_damage.queue_redraw()
	_cuts = [INF, INF]
	_released = INF
	_anchor = -1
	_contact.visible = false
	_print.position = ORIGIN
	_print.rotation = 0.
	_print.scale = PRINT_SCALE
	queue_redraw()


func _swing(t: float) -> Transform2D:
	if _anchor < 0:
		return Transform2D(0., ORIGIN)
	var age := maxf(0., t - _cuts[1 - _anchor])
	var hook := Vector2(HOOKS[_anchor], 0)
	var damped := exp(-2.24 * age) * (cos(6.5 * age) + .3446 * sin(6.5 * age))
	var angle := (1. if _anchor == 0 else -1.) * .98 * (1. - damped)
	return Transform2D(angle, ORIGIN + hook - hook.rotated(angle))


func _pose(t: float) -> Transform2D:
	if t < _released:
		return _swing(t)
	var dt := t - _released
	var center := _launch * (SIZE * .5)
	# Keep the velocity of the moving hinge after the second cut. Resolve
	# first contact at the lowest corner, then let it skid on the wet pavement.
	var landing := clampf(_launch.get_rotation() + _omega * .25, -1.38, 1.38)
	var corner := Vector2(signf(landing) * SIZE.x * .5, SIZE.y * .5)
	var height := GROUND - center.y - corner.rotated(landing).y
	var flight := (sqrt(_velocity.y * _velocity.y + 3120. * height) - _velocity.y) / 1560.
	var elapsed := minf(dt, flight)
	center += _velocity * elapsed + Vector2.DOWN * 780. * elapsed * elapsed
	var angle := lerpf(_launch.get_rotation(), landing, 1. - pow(1. - minf(dt / .5, 1.), 2.))
	if dt >= flight:
		var impact := center + corner.rotated(landing)
		var age := dt - flight
		var relax := clampf(age / .325, 0., 1.)
		angle = landing * (1. - relax * relax)
		center = impact - corner.rotated(angle)
		center.x = lerpf(center.x, impact.x - corner.rotated(landing).x, .8)
		var bounce := maxf(0., age - .325)
		center.y -= absf(sin(17. * bounce)) * 22. * exp(-9. * bounce)
	return Transform2D(angle, center - (SIZE * .5).rotated(angle))


func present(t: float, levels: Vector3) -> void:
	var pose := _pose(t)
	_print.transform = pose.scaled_local(PRINT_SCALE)
	if t >= _released:
		var center := pose * (SIZE * .5)
		var extent := (pose.x.abs() * SIZE.x + pose.y.abs() * SIZE.y) * .5
		_contact.position = Vector2(center.x, GROUND)
		_contact.scale.x = extent.x / (SIZE.x * .5)
		_contact.modulate.a = smoothstep(GROUND - 120., GROUND, center.y + extent.y)
		_contact.visible = _contact.modulate.a > 0.
	var warmed := clampf((pose.origin.y - 150.) / 140., 0., 1.) * levels.x
	_print.modulate = Color(.88 + .12 * warmed, .84 + .06 * warmed, .98 - .17 * warmed)
	_drips.modulate.a = .51 + .24 * sin(4.4 * t) + .14 * cos(11.8 * t)


func strike(at: Vector2, t: float) -> String:
	var contact := _pose(t).affine_inverse() * at
	if Rect2(Vector2.ZERO, SIZE).has_point(contact):
		_damage.holes.append(contact / PRINT_SCALE)
		_damage.queue_redraw()
		return "metal"
	for i in 2:
		var x: float = ORIGIN.x + HOOKS[i]
		if _cuts[i] == INF and absf(at.x - x) < 8.5 and at.y >= BEAM_Y and at.y <= ORIGIN.y:
			_cuts[i] = t
			if _anchor < 0:
				_anchor = 1 - i
			else:
				_launch = _swing(t)
				var dv := (_launch * (SIZE * .5) - _swing(t - .01) * (SIZE * .5)) * 100.
				_velocity = dv.limit_length(205.)
				_velocity.x *= .35
				_omega = clampf(
					(_launch.get_rotation() - _swing(t - .01).get_rotation()) * 100., -1., 1.
				)
				_released = t
			queue_redraw()
			return "rope"
	for x in [209, 479]:
		if Rect2(x, 42, 10, 191).has_point(at):
			return "metal"
	if Rect2(207, 41, 284, 14).has_point(at):
		return "metal"
	return ""


func _paint_plane() -> void:
	# Roof gantry, corrugated brackets and the two plain steel drops.
	for x in [209, 479]:
		box("090b23", x, 43, 10, 190)
		box("343157", x + 1, 44, 2, 185)
		box("4b305d", x + 8, 44, 1, 185)
		box("100e20", x - 6, 221, 22, 13)
		box("744352", x - 6, 221, 22, 2)
		var s := 1 if x < 300 else -1
		l("0f0d23", [x + 5, 87, x + 5 + s * 40, 46], 5.)
		l("30234e", [x + 5, 87, x + 5 + s * 40, 46], 1.)
	box("0a0c20", 204, 41, 290, 13)
	box("514163", 204, 41, 290, 2)
	box("241a39", 205, 44, 287, 4)
	for x in [214, 250, 447, 484]:
		dot("937989", x, 48, 1.4)
	for i in 2:
		var x: float = ORIGIN.x + HOOKS[i]
		box("1c162c", x - 4, 53, 8, 9)
		box("b6948b", x - 3, 54, 2, 7)
		var end := ORIGIN.y + 1. if _cuts[i] == INF else 74.
		l("0b0920", [x, 60, x, end], 3.1)
		l("9986a9", [x + .9, 60, x + .9, end], .93)
		if _cuts[i] == INF:
			box("100d22", x - 5, 108, 10, 24)
			box("865465", x - 4, 109, 8, 21)
			box("171325", x - 3, 110, 6, 18)
			box("bd9e71", x - 4, 109, 2, 21)
			dot("e2c49f", x, 116, 3.1)
			dot("120f28", x, 116, 1.7)
		else:
			l("4f435e", [x, 73, x - 3, 79], 1.4)


class Contact:
	extends "res://src/batch/plane.gd"

	func _paint_plane() -> void:
		g("08091acc", "08091a00", [-119, -1, 119, -1, 152, 12, -90, 12])
		glow(Vector2.ZERO, 150, "090918b2", .11)


class Damage:
	extends "res://src/batch/plane.gd"
	var holes := PackedVector2Array()

	func _paint_plane() -> void:
		for point in holes:
			place(point)
			p(
				"ffcd97",
				[1, 3, 0, 6, -1, 3, -5, 3, -2, 1, -4, -3, -1, -2, 0, -4, 1, -2, 5, -3, 3, 1]
			)
			dot("160c21", 0, 0, 2.55)
			l("ab6d68", [-.7, -2, 1, -1.7, 2, .25], .75)
			place(Vector2.ZERO)


class Drips:
	extends "res://src/batch/plane.gd"

	func _paint_plane() -> void:
		l("ffd6c1", [6, 2, 87, 2], .95)
		l("fac7ce", [102, 2, 139, 2], .75)
		l("ffc2c4", [185, 3, 223, 3], 1.12)
		l("e38aa0", [232, 28, 232, 87], .65)
		for x in [12, 30, 34, 109, 158, 165, 186, 203]:
			l("dae8ff7c", [x, 5, x, 6 + (x * 37) % 19], .47)
			dot("ffffff88", x, 6 + (x * 37) % 19, .56)


class Print:
	extends "res://src/batch/plane.gd"
	const INK := "170f2b"
	const MILK := "ffdeb0"

	func _paint_plane() -> void:
		box("0c0b22", 0, 0, 237, 132)
		g("503252", "892941", [5, 5, 232, 5, 232, 126, 5, 126])
		g("c72d3a", "fd6c43", [8, 8, 229, 8, 229, 123, 8, 123])
		p("a7203b", [8, 54, 171, 8, 229, 8, 229, 13, 8, 91])
		p("dd2739", [8, 8, 160, 8, 8, 38])
		dot("ffb05c", 149, 60, 51.)
		dot("ffdd87", 149, 60, 48.)
		p("ffd071", [106, 77, 191, 42, 148, 64])
		p("ffb65f", [107, 44, 164, 17, 146, 30])
		# Distant rain and the stepped skyline against the disc.
		for i in 25:
			var x := 64 + i * 6
			var h := 10 + (i * 31 + 3) % 17
			box("912140", x, 107 - h, 5, h)
			if i % 3 == 0:
				box("862043", x + 1, 99 - h, .8, 10)
		p(
			"761b37",
			[78, 103, 92, 57, 90, 75, 96, 103, 91, 93, 84, 93, 86, 86, 90, 86, 89, 76, 80, 103]
		)
		box("671938", 86, 71, 9, 2)
		p(INK, [8, 104, 229, 88, 229, 123, 8, 123])
		for x in range(83, 221, 13):
			box("fc5e46", x, 101, 8, 2)
		# A traveller in a raincoat. Wind in the collar and an empty,
		# sharply cropped profile framed by the gold paper moon.
		p(
			INK,
			[
				127,
				48,
				134,
				38,
				167,
				36,
				177,
				47,
				169,
				66,
				157,
				71,
				143,
				72,
				134,
				64,
				135,
				58,
				129,
				57,
				132,
				52
			]
		)
		p("422249", [159, 45, 167, 42, 171, 47, 166, 62, 159, 68, 164, 54])
		p(
			INK,
			[
				118,
				35,
				134,
				36,
				144,
				18,
				163,
				22,
				178,
				30,
				175,
				42,
				195,
				53,
				174,
				51,
				145,
				46,
				111,
				36
			]
		)
		p("492040", [137, 33, 144, 20, 160, 23, 153, 29, 174, 35, 173, 40])
		p("f44433", [135, 33, 173, 40, 173, 43, 133, 36])
		p("781d3b", [142, 23, 149, 19, 164, 23, 144, 22, 140, 31])
		p(
			INK,
			[
				136,
				76,
				111,
				62,
				138,
				69,
				160,
				67,
				188,
				52,
				181,
				72,
				216,
				88,
				229,
				109,
				229,
				123,
				103,
				123,
				110,
				93
			]
		)
		p("442249", [159, 74, 185, 57, 168, 79, 196, 82, 178, 86, 194, 90, 157, 122, 131, 122])
		p("29183a", [144, 122, 177, 89, 158, 83, 190, 88, 173, 99, 168, 122])
		p("753048", [177, 68, 181, 72, 214, 88, 222, 101, 204, 90, 188, 88, 197, 85, 172, 76])
		p("f44c3d", [184, 75, 215, 88, 219, 95, 210, 89])
		p("e92831", [149, 72, 122, 76, 94, 66, 59, 82, 91, 74, 124, 87, 144, 83, 112, 100, 161, 79])
		p("ff8050", [133, 84, 148, 80, 157, 77, 117, 96])
		p("c02d39", [122, 82, 93, 79, 66, 94, 96, 84])
		for i in 29:
			var x := 14 + (i * 47) % 185
			var y := 38 + (i * 53) % 80
			l("ffc48747", [x, y, x + 6 + (i * 13) % 12, y - 19], .54)
		_title()
		# Typesetter's proof marks in the lower margin.
		for i in 15:
			box("be8981", 177 + i * 3, 112, 1 + (i % 3) * .45, 1. + i % 2)
			box("be8981", 177 + i * 3, 115, 1.8 - i % 2, .58)
		box("825568", 177, 117, 44, .32)
		for x in [3, 234]:
			for y in [3, 129]:
				dot("af7480", x, y, 1.25)

	func _title() -> void:
		# Custom brush lettering 雨の街, "City of Rain".
		p(INK, [11, 14, 64, 10, 77, 110, 17, 116])
		p("661831", [59, 11, 68, 10, 79, 109, 74, 109])
		p(MILK, [17, 20, 54, 16, 55, 20, 39, 22, 40, 43, 36, 46, 33, 22, 21, 24])
		p(MILK, [19, 27, 58, 22, 60, 41, 54, 47, 49, 41, 54, 41, 53, 26, 24, 30, 24, 47, 21, 45])
		for x in [26, 43]:
			for y in [31, 38]:
				p(MILK, [x, y, x + 6, y + 1, x + 4, y + 4])
		var ring := PackedVector2Array([V(42, 52)])
		for span in [[40, 63, 32, 73, 29, 63], [28, 51, 47, 47, 53, 55], [57, 62, 50, 68, 43, 69]]:
			var a := ring[-1]
			var curve := pts(span)
			for i in 12:
				ring.append(a.bezier_interpolate(curve[0], curve[1], curve[2], (i + 1.) / 12.))
		stroke(ring, Color(MILK), 3.5)
		p(MILK, [53, 64, 49, 69, 38, 70, 50, 64])
		# 街
		p(MILK, [25, 82, 36, 73, 38, 76, 28, 85])
		p(MILK, [25, 94, 37, 81, 39, 84, 35, 89, 36, 107, 32, 108, 31, 94])
		p(MILK, [40, 78, 55, 77, 54, 81, 40, 82])
		p(MILK, [44, 73, 49, 72, 50, 87, 46, 88])
		p(MILK, [39, 86, 56, 84, 56, 88, 39, 89])
		p(MILK, [40, 93, 55, 91, 55, 95, 40, 97])
		p(MILK, [45, 89, 49, 89, 50, 102, 46, 102])
		p(MILK, [39, 103, 56, 98, 56, 102, 40, 107])
		p(MILK, [57, 75, 66, 73, 67, 77, 58, 79])
		p(
			MILK,
			[57, 84, 68, 82, 68, 86, 65, 87, 66, 104, 62, 107, 56, 103, 61, 103, 60, 87, 57, 88]
		)
