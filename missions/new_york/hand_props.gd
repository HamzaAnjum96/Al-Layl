extends "res://src/ink.gd"
## An accessory has its own canvas item so the last pose can leave
## the grip and fall through the opening without repainting the guest.
enum { EMPTY, VIOLIN, MIRROR, CAMERA, NEWSPAPER, GLASS, WATCH, TRAY, HORN, FAN }
const DARK := Color("08081a")
const PALE := Color("ffebba")
const BRASS := Color("e8a258")
const KNOB := Vector2(0., -10.4)
const ROUGE_TIP := Vector2(.8, -5.08)

var kind := EMPTY
var activity := 0.
var accent := 0.
var page := 0.
var lift := 0.
var clock := 0.
var rim := Color.WHITE
var secondary := Transform2D.IDENTITY
var bow := Transform2D.IDENTITY
# A dropped object belongs to the floor until this attempt ends.
var dropped: bool:
	get:
		return is_finite(_released)
var _released := -INF
var _last := Transform2D.IDENTITY
var _loose_lid := Transform2D.IDENTITY

# Only a shot replays the ink as geometry. The same cutouts, line widths
# and nested transforms work before the first rendered frame and in a pause.
const SURFACES := ["", "wood", "metal", "metal", "paper", "glass", "metal", "metal", "metal", "paper"]
var _sampling := false
var _point := Vector2.ZERO
var _local := Vector2.ZERO
var _ink := ""
var _contact := ""


func surface(at: Vector2) -> String:
	if not visible or kind == EMPTY:
		return ""
	_point = transform.affine_inverse() * at
	_local = _point
	_contact = ""
	_ink = SURFACES[kind]
	_sampling = true
	_illustrate()
	_sampling = false
	return _contact


func struck(t: float, material_name: String) -> void:
	# Durable pieces leave the grip once. Fragile ones give way to the
	# stage's shards or scraps and cannot be hit again in empty air.
	release(t, true)
	if material_name in ["glass", "paper"]:
		hide()


func _pose(at: Transform2D) -> void:
	if _sampling:
		_local = at.affine_inverse() * _point
	else:
		draw_set_transform_matrix(at)


func fill_shape(poly: PackedVector2Array, tint: Color) -> void:
	if not _sampling:
		super(poly, tint)
	elif Geometry2D.is_point_in_polygon(_local, poly):
		_contact = _ink


func shade_shape(poly: PackedVector2Array, colors: PackedColorArray) -> void:
	if not _sampling:
		super(poly, colors)
	elif Geometry2D.is_point_in_polygon(_local, poly):
		_contact = _ink


func box(c: Variant, x: float, y: float, w: float, h: float) -> void:
	if not _sampling:
		super(c, x, y, w, h)
	elif Rect2(x, y, w, h).has_point(_local):
		_contact = _ink


func _disc(center: Vector2, radius: float, tint: Color) -> void:
	if not _sampling:
		draw_circle(center, radius, tint)
	elif center.distance_squared_to(_local) <= radius * radius:
		_contact = _ink


func dot(c: Variant, x: float, y: float, r: float) -> void:
	if _sampling:
		_disc(V(x, y), r, DARK)
	else:
		super(c, x, y, r)


func _stroke(a: Vector2, b: Vector2, tint: Color, width: float, aa := false) -> void:
	if not _sampling:
		draw_line(a, b, tint, width, aa)
		return
	var edge := b - a
	var extent := edge.length_squared()
	var along := edge.dot(_local - a)
	if extent > 0. and along >= 0. and along <= extent:
		if _local.distance_squared_to(a + edge * (along / extent)) <= .25 * width * width:
			_contact = _ink


func l(c: Variant, a: Array, w := 1.5) -> void:
	if not _sampling:
		super(c, a, w)
		return
	var line := pts(a)
	for i in range(1, line.size()):
		_stroke(line[i - 1], line[i], DARK, w)


func hold(at: Transform2D, item: int, t: float, key: Color) -> void:
	kind = item
	transform = at
	clock = t
	# Let metal echo the room light. A power cut takes its glint away.
	var level := smoothstep(.42, .94, maxf(key.r, key.b))
	modulate = Color("404376").lerp(Color.WHITE, level)
	show()
	queue_redraw()


func release(t: float, startled: bool) -> void:
	if not visible:
		return
	if not startled:
		hide()
		return
	if not is_finite(_released):
		_released = t
		_last = transform
		if kind == TRAY and secondary.origin.y < -.01:
			_loose_lid = _last * secondary
		# Remove the fingertips crossing the accessory once, then the
		# same cached drawing spins freely until it falls below the sill.
		queue_redraw()
	var dt := t - _released
	if dt < 0. or dt > .63:
		hide()
		return
	var travel := V(17. * dt, (274. * dt - 18.) * dt)
	transform = _last.rotated_local(dt * (2.07 if kind == VIOLIN else 4.3))
	position = _last.origin + travel
	if kind == TRAY and _loose_lid != Transform2D.IDENTITY:
		# A lid already clear of the plate tumbles independently. Keep
		# its transform in tray space for the same drawing and picking.
		var loose := _loose_lid.rotated_local(-2.13 * dt)
		loose.origin += travel - V(18., 6.) * dt
		secondary = transform.affine_inverse() * loose
		queue_redraw()


# Stained maple with a dark cutaway waist. Bridge, scroll and bow are
# anchored in fiddle coordinates even when the player moves the lens.
func _violin() -> void:
	_pose(Transform2D.IDENTITY)
	p(
		DARK,
		[
			-7,
			-2,
			-5.2,
			-4.15,
			-1.7,
			-4.4,
			.4,
			-2.8,
			2.4,
			-2.42,
			4.6,
			-3.55,
			7.7,
			-3.33,
			9,
			-1.32,
			21,
			-1.72,
			22.8,
			-3.1,
			24.2,
			-2.4,
			24.6,
			-.28,
			21.5,
			1.,
			9,
			1.12,
			7.14,
			3.44,
			4.72,
			3.75,
			2.34,
			2.17,
			.45,
			2.55,
			-.91,
			4.18,
			-4.58,
			4.21,
			-7.3,
			2.4
		]
	)
	g(
		"a85435",
		"421427",
		[
			-6.5,
			-1.3,
			-4.93,
			-3.44,
			-1.85,
			-3.7,
			.21,
			-2.2,
			2.69,
			-1.91,
			4.61,
			-2.91,
			7.12,
			-2.74,
			8.62,
			-.84,
			7.33,
			2.6,
			4.94,
			3.,
			2.42,
			1.7,
			.27,
			2.,
			-1.32,
			3.45,
			-4.42,
			3.46,
			-6.5,
			2.13
		]
	)
	l(
		BRASS,
		[-6.2, -1.45, -4.93, -3.44, -1.85, -3.7, .21, -2.2, 2.69, -1.91, 4.61, -2.91, 7.12, -2.74],
		.41
	)
	p(DARK, [-6, -.78, -1.8, -1., .51, -.34, -2.3, .51, -6, .72])
	p("07061e", [5, -1.36, 21.7, -1.6, 20.8, -.17, 5, .65])
	l("d89766", [-1.91, -.21, 21.52, -1.03], .28)
	l("3b1032", [-.56, 2.02, .18, 1.21, 1.72, .91, 2.12, 1.41], .59)
	l("e1a459", [23.78, -.37, 24., -2.24, 22.99, -2.53], .51)
	for i in 2:
		dot(DARK, 19.78 + 1.52 * i, -2.13 - i * .48, .69)
	# Curve fingers over the neck. The bow crosses the strings along
	# its own axis, the frog reached by the sleeve in the foreground.
	if not is_finite(_released):
		_ink = "body"
		var peg := secondary.origin
		for i in 3:
			var h := peg.x - 1.32 + i * 1.09
			var tap := .43 * sin(clock * 9.81 + i * 1.74)
			l(DARK, [h + .29, .42, h - .29, -1.68 + tap, h + .12, -2.1 + tap], .87)
			dot("84668a", h + .12, -2.1 + tap, .26)
	_ink = "wood"
	_pose(bow)
	p(DARK, [-2., -1.38, 25., -1.16, 29., -1.84, 28.9, -.34, -1.87, -.54])
	p("463149", [-1., -1.35, 21., -1.08, 29., -1.84, 23., -.94])
	l("ffce82", [1., .13, 28.35, .13, 28.72, -1.2], .34)
	box(DARK, -1.7, -1.47, 3.33, 2.19)
	box(BRASS, -1.31, -1.42, .59, 1.68)


func _mirror() -> void:
	l(DARK, [0, 1.56, 0, -6.1], 1.61)
	l(BRASS, [.4, 1.22, .4, -5.8], .38)
	_ink = "glass"
	_disc(V(0, -9.8), 5.05, DARK)
	_disc(V(0, -9.8), 4.56, Color("ac6849"))
	_disc(V(0, -9.8), 4.16, Color("260e27"))
	_disc(V(0, -9.8), 3.81, Color("656794"))
	# A narrow image of the dressing light sweeps across bevelled
	# silver. Stay within the metal bezel as the wrist turns.
	var rake := clampf((transform.get_rotation() - .25) * 5.6, -1., 1.)
	var lamp := V(0., -9.8)
	var bevel := lamp + V(.86, .51) * rake * 1.65
	var strip := V(1.46, -2.49)
	var edge := V(.39, .23)
	_stroke(bevel - strip, bevel + strip, Color("c6bcbb"), 1.04, true)
	_stroke(bevel - strip + edge * 2.36, bevel + strip + edge * 2.36, PALE, .29, true)
	if not _sampling:
		draw_arc(lamp, 3.26, .11, 1.86, 8, Color("95a5c0"), .35, true)
		var light := 1. - smoothstep(.13, .92, absf(rake))
		glass_glint(lamp + V(3., -3.3), 9.5, Color("ffeac4", .68 * light))
	if not _sampling:
		draw_arc(V(0, -9.8), 4.63, -2.89, -1.21, 8, PALE, .51, true)
	_ink = "metal"
	_pose(secondary)
	box("1c0923", -.82, -2.91, 1.91, 3.32)
	box(BRASS, -.68, -3.38, 1.61, 1.32)
	p("f63848", [-.52, -3.36, -.47, -4.56, ROUGE_TIP.x, ROUGE_TIP.y, .76, -3.36])
	l("ffb588", [-.38, -4.52, .67, -4.96], .28)


func _room_service() -> void:
	# A plated fish and lemon appear beneath the lid. The dome's turned
	# rim rides with the hand, the tray remains level on the palm.
	p(DARK, [-12.6,-2.1, 12.6,-2.1, 9,.75, -9,.75])
	p("ac6951", [-12,-2.1, 10,-2.1, 9,-.7, -9,-.7])
	l("ecd7b8", [-11.7,-2.1, 11.7,-2.1], .56)
	p("bda5a7", [-8.1,-3.57, 7.7,-3.57, 6.15,-2.31, -6.46,-2.31])
	p("6a2f39", [-5.82,-3.7, -3.52,-5.11, 1.4,-5.6, 5.54,-3.7])
	p("d68a59", [-5.13,-3.73, -2.65,-4.81, .88,-5.32, 2.55,-4.35])
	_disc(V(3.56,-4.37), 1.18, Color("ebb35a"))
	_stroke(V(-4.1,-3.8), V(-5.45,-6.1), Color("578277"), .88)
	_pose(secondary)
	p(DARK, [-9.2,-2.1, -8.64,-3.66, -7.52,-6.1, -5.26,-8.82, -.67,-10.5,
			3.22,-9.92, 6.6,-7.92, 8.38,-4.27, 9.3,-2.1])
	g("544768", "201931", [-8.1,-3.24, -7.03,-6.02, -4.96,-8.35, -.7,-9.81,
			3.2,-9.28, 6.1,-7.54, 7.78,-4.24, 7.87,-3.25])
	p("76657d", [.82,-9.66, 4.51,-8.25, 6.17,-6.1, 7.6,-3.27, 4.24,-3.27, 3.71,-6.23])
	l("a7afc1", [-7.93,-4.15, -6.96,-6.19, -4.85,-8.66, -.48,-9.91], .59)
	# A broad cool room band and a thin brass edge turn past each other.
	var tilt := clampf(secondary.get_rotation() / .38, 0., 1.)
	var x := lerpf(-4.31, 2.23, tilt)
	p("bd9d83", [x-.63,-7.29, x+.55,-8.15, x-.36,-5., x-.56,-3.3, x-1.67,-3.3])
	_stroke(V(x+.3,-7.66), V(x-.51,-4.31), PALE, .45, true)
	_stroke(V(-8.7,-2.72), V(8.49,-2.72), BRASS, .62)
	_stroke(V(-5.78,-2.7), V(1.53,-2.7), PALE, .39)
	_disc(KNOB, 1.55, DARK)
	_disc(KNOB, 1.07, BRASS)
	_disc(KNOB + V(-.32,-.39), .43, PALE)
	if not _sampling:
		var glint := 1. - smoothstep(.04,.46,absf(tilt - .53))
		glass_glint(V(x,-7.77), 10., Color("fff8d5", .56 * glint))


func _camera() -> void:
	# Twin bellows with a side-mounted silver flash reflector.
	box(DARK, -11.1, -7.55, 12.22, 9.27)
	box("3a2940", -10.4, -6.62, 8.35, 7.5)
	box("846755", -8.8, -8.9, 3.2, 1.8)
	l("c9ad92", [-11, -6.78, -.1, -6.78], .55)
	for i in 4:
		var x := .83 * i - 1.26
		box("433343", x, -5.89, .87, 6.38)
		l(DARK, [x, -5.81, x - .52, -2.44, x, .36], .61)
	box(DARK, 1.98, -6.63, 2.93, 7.96)
	box("786369", 2.16, -6.39, .63, 6.47)
	box("acc8d7", 4.13, -5.52, .47, 4.46)
	_stroke(V(-2, -7), V(-1.5, -10), DARK, 1.1)
	_disc(V(-1.34, -11.45), 4.14, DARK)
	_disc(V(-1.34, -11.45), 3.62, Color("8889a3"))
	if not _sampling:
		draw_arc(V(-1.34, -11.45), 3.42, -2.93, -1.01, 8, PALE, .57, true)
	p("c4beae", [-.93, -11.39, -3.53, -14., -2.37, -14.88])
	p("585376", [-.94, -10.98, 1.87, -12.9, 2.05, -10.51, .68, -8.72])
	_disc(V(-1.34, -11.45), 1.18, Color("f6e6cc"))
	dot(DARK, -7.91, -4., 1.84)
	dot("b89468", -7.91, -4., 1.23)
	dot("574363", -7.91, -4., .77)
	var catch := smoothstep(.48, .86, lift)
	if not _sampling and catch > 0.:
		glass_glint(V(4.53, -4.05), 7.32, Color("b1daff", catch * .48))


func _paper() -> void:
	var turn := sin(page * PI)
	p(DARK, [-16, -10, -8, -8, 1.7, -12, .91, .62, -7, 4.7, -15.7, 2.33])
	p("936f65", [-15, -9, -8, -7, -7.3, 3.84, -14.8, 1.8])
	p("e8b569", [-15.5, -10., -8., -8., 1.7, -12., -7.97, -7.09])
	p("b89575", [-7.32, -7, .9, -10, -.12, -.1, -7, 3.3])
	l("352337", [-14.5, -7.3, -8.59, -5.56], 1.17)
	l("443249", [-6.32, -6.03, -.24, -8.91], .72)
	p("674351", [-6.12, -4.83, -3.12, -6.12, -3.06, -2.62, -6.12, -1.29])
	for i in 5:
		var y := -4.86 + i * 1.24
		l("53354a", [-14.03, y, -11.67, y + .6], .38)
		l("53354a", [-11.02, y + .77, -8.72, y + 1.44], .38)
		l("674351", [-2.46, y - 1.32, -.29, y - 2.23], .34)
	if turn > .01:
		# The new page peels up, curls back over the spine and settles.
		var x := lerpf(-14.8, .16, page)
		var y := -8.74 - 4.71 * turn
		var spine := V(-8., -8.)
		var corner := V(x, y)
		var fold := (corner - spine).orthogonal().normalized() * turn
		fill_shape(
			PackedVector2Array([spine, corner, corner + fold * 2.1, spine + fold * .58]),
			Color("b08964")
		)
		_stroke(spine, corner, Color("f9da98"), .27, true)
	if not is_finite(_released):
		_ink = "body"
		# Gloved thumbs reading the bottom edge.
		p(DARK, [.19, .71, -1.96, -.25, -2.57, -1.48, -1.76, -2.01, .24, -1.27])
		l("704d59", [-1.87, -1.74, -.25, -1.16], .32)


func _draw() -> void:
	_illustrate()


func _illustrate() -> void:
	var now := activity
	match kind:
		VIOLIN:
			_violin()
		MIRROR:
			_mirror()
		GLASS:
			p(DARK, [-5, -10, 5, -10, .5, -5, .52, .66, 3, 2, -3, 2, -.54, .65, -.55, -5])
			var brim := now * 1.21
			p("c74f45", [-3.4 + brim, -9. + brim, 3.22, -9.5, 0, -5.72])
			l(PALE, [-5, -10, 4.67, -10], .39)
			l(BRASS, [4.64, -9.75, .26, -5.2, .28, -2.3], .31)
			dot("811338", 1.79, -8.84, .94)
			l(DARK, [1.67, -8.93, 3.78, -12.17], .21)
		NEWSPAPER:
			_paper()
		CAMERA:
			_camera()
		WATCH:
			box("685457", -2.31, 7.21, 4.31, 2.16)
			var dial := V(0., 8.23)
			dot("825454", dial.x, dial.y, 1.92)
			dot("dfb374", dial.x, dial.y, 1.52)
			dot("1c1529", dial.x, dial.y, 1.14)
			_stroke(dial, dial + V(.48, -.83), PALE, .24)
			var glint := pow(now, 8.) * maxf(0., accent)
			if not _sampling and glint > .02:
				glass_glint(dial, 5.91, Color(rim, glint * .69))
		TRAY:
			_room_service()
		HORN:
			p(
				DARK,
				[
					4,
					-3,
					9,
					-2,
					13,
					9,
					17,
					19,
					21,
					12,
					25,
					14,
					21,
					25,
					16,
					28,
					11,
					27,
					6,
					17,
					8,
					11,
					7,
					.87,
					4,
					.6
				]
			)
			g(
				"7e462a",
				"dc964e",
				[
					4,
					-2,
					8.65,
					-1.4,
					16,
					21,
					18,
					23,
					21,
					14,
					23.77,
					15.9,
					20.33,
					25,
					16.66,
					26.4,
					12.43,
					24.16,
					8.2,
					.11
				]
			)
			p("f6ca71", [17.2, 10, 26.6, 12, 24.35, 17, 21, 16.9])
			l(PALE, [20, 10.82, 26.16, 12.37], .52)
			l("ffe3a0", [4, -1.95, 8.55, -1.4, 13.31, 11.42], .34)
			for i in 6:
				var at := V(8.73 + .87 * i, 3.56 + 2.26 * i)
				_disc(at, 1.18, DARK)
				_disc(at, .65, BRASS)
			if not is_finite(_released):
				_ink = "body"
				p(DARK, [8, 6.1, 6.8, 5.2, 8.21, 3.88, 10.1, 5.14, 9.45, 6.44])
				p(DARK, [10.92, 12.44, 10.21, 10.66, 13.51, 10.42, 14.12, 11.88, 13.16, 13.44])
		FAN:
			var sector := lerpf(.23, .43, now)
			for i in 7:
				var a := Vector2.from_angle(-2.81 + i * sector) * 12.
				var b := a.rotated(sector + .013)
				fill_shape(
					PackedVector2Array([Vector2.ZERO, a, b]),
					Color("aa3347") if i % 2 else Color("67194a")
				)
				_stroke(a, b, BRASS, .55, true)
				_stroke(a * .87, b * .87, BRASS, .29, true)
				_stroke(a * .04, a * .98, Color("390f32"), .36, true)
				_disc((a + b) * .31, .53, BRASS)
