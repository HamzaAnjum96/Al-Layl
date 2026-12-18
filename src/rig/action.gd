extends "res://src/ink.gd"
## One shot clock drives both the receiver and the detached brass. No tweens
## to advance through pause, rewind during focus changes or survive a restart.
const CUE := 0.33
const RELEASE := 0.066

var elapsed := INF
var lift := 0.
var _stroke := 0.
var _focus := 0.
var _weapon := Transform2D.IDENTITY
var _launch := Vector2.INF


func _init() -> void:
	visible = false


func sample(age: float, recovery: float, lens: float) -> void:
	_stroke = CUE - (recovery - age)
	if age < elapsed or age >= recovery:
		_launch = Vector2.INF
	elapsed = age
	visible = age < recovery and _stroke > -.13
	if not visible:
		lift = 0.
		return
	_focus = smoothstep(1., 1.3, lens)
	lift = smoothstep(-.13, .012, _stroke) * (1. - smoothstep(.202, .33, _stroke))
	modulate.a = smoothstep(-.13, -.047, _stroke) * (1. - smoothstep(.31, .33, _stroke))


func place(barrel: Transform2D, shoulder: float) -> void:
	# In magnification, catch just the upper edge of the receiver at the
	# bottom of the sight. Match the wide shot during a lens change.
	var close := Transform2D(-.17, Vector2(275. + shoulder, 1020. - 135. * lift))
	close = close.scaled_local(Vector2.ONE * 1.32)
	_weapon = barrel.interpolate_with(close, _focus)
	if _stroke >= RELEASE and _launch == Vector2.INF:
		_launch = _weapon * Vector2(88, -30)
	queue_redraw()


func _draw() -> void:
	draw_set_transform_matrix(_weapon)
	if _focus > 0.:
		# A cold strip of reflected sky, then the stock dropping into shadow.
		var shade := smoothstep(0., .68, _focus)
		p(
			Color("050617", shade),
			[
				-61,
				24,
				-9,
				-12,
				29,
				-36,
				145,
				-36,
				159,
				-24,
				189,
				-17,
				212,
				-8,
				246,
				34,
				278,
				84,
				-54,
				94
			]
		)
		g(
			Color("424673", shade),
			Color("12132f", shade),
			[0, -18, 29, -36, 145, -36, 159, -24, 142, -18, 4, -11]
		)
		p(Color("8e9acb", shade), [25, -33, 29, -36, 145, -36, 153, -30, 140, -34])
		p(Color("844253", shade), [154, -24, 189, -17, 212, -8, 197, -10, 172, -16, 149, -18])
		p(Color("ffad69", shade), [161, -22, 189, -17, 202, -12, 181, -17])
		g(
			Color("302848", shade),
			Color("0a081a", shade),
			[-38, 14, 16, -8, 185, -13, 207, -7, 241, 45, 92, 31, 53, 3]
		)
		p(Color("322858", shade), [3, -4, 189, -11, 164, -7, 39, -3])
		p(Color("1a1931", shade), [19, 4, 145, -2, 151, 5, 22, 16])
		p(Color("715765", shade), [29, 4, 116, -1, 89, 3])
		for j in 6:
			var slot := 155 + j * 7
			p(Color("07081b", shade), [slot, -5, slot + 4, -5, slot - 3, 11, slot - 7, 11])
		for y in [5, 9, 13]:
			l(Color("614057", shade), [191, y, 207, y + 3], 1.7)
		for x in [23, 137]:
			dot("46416a", x, -21, 4)
			dot("0a091f", x, -20, 3)
			l("666b96", [x - 2, -19, x + 2, -21], 1)
	_receiver()
	if _launch != Vector2.INF:
		_brass(_stroke - RELEASE)


func _receiver() -> void:
	# Lift and rotate, draw back to the rear stop, run home, lock.
	var turn := smoothstep(-.018, .037, _stroke) * (1. - smoothstep(.226, .293, _stroke))
	var pull := smoothstep(.018, .078, _stroke) * (1. - smoothstep(.155, .245, _stroke))
	var x := 61. - 58. * pull
	box("030516", 33, -32, 94, 20)
	p("564258", [57, -15, 120, -15, 126, -18, 124, -13, 57, -12])
	p("b36848", [107, -15, 120, -15, 126, -18, 121, -14])
	# A glimpse of brass before it clears the port.
	if _stroke < RELEASE:
		var bx := 96. - 9. * pull
		g(
			"ffce72",
			"76313a",
			[bx - 17, -27, bx + 16, -27, bx + 21, -23, bx + 16, -19, bx - 17, -19]
		)
		p("ffdc78", [bx - 17, -27, bx + 11, -27, bx + 15, -24, bx - 17, -25])
	g("777fa4", "17152e", [x, -31, x + 56, -31, x + 56, -17, x, -17])
	p("c0d3f2", [x + 1, -30, x + 55, -30, x + 55, -28, x + 13, -27])
	box("13152b", x + 50, -31, 3, 14)
	p("925556", [x + 30, -19, x + 56, -20, x + 56, -17, x + 10, -17])
	box("100f29", x - 11, -33, 22, 22)
	for i in 4:
		l("4b4e78", [x - 9 + i * 5, -30, x - 11 + i * 5, -23], 2)
	# The foreshortened handle sweeps out towards the camera.
	var pivot := V(x, -23)
	var end := pivot + V(-19. - 13. * sin(turn * PI), 24. - 42. * turn)
	draw_line(pivot, end, Color("07071a"), 13., true)
	draw_line(pivot - V(0, 2), end - V(0, 2), Color("5a6083"), 5., true)
	draw_line(pivot - V(0, 4), end - V(0, 4), Color("a1b2d9"), 1.4, true)
	var radius := 13. + 2. * sin(turn * PI)
	dot("030519", end.x, end.y, radius)
	dot("575c8c", end.x - 1, end.y - 2, radius - 2.)
	dot("15142e", end.x, end.y + 1, radius - 3.)
	dot("070617", end.x + 2, end.y + 3, radius - 5.)
	dot("cbddf1", end.x - 6, end.y - 7, 2.2)
	glass_glint(end + V(-6, -7), 14., Color("9fdeff", sin(turn * PI) * .84))
	l("ac6448", [end.x + 6, end.y + 8, end.x + 10, end.y + 3], 2.)


func _brass(t: float) -> void:
	# Short parabolic flight; the case clears the lower edge before lock.
	var pos := _launch + V(-486. * t, t * (16000. * t - 3330.))
	if pos.y > 942.:
		return
	# Fine speed lines catch the strongest light only on release.
	if t < .065:
		draw_set_transform(pos)
		var tail := V(486, 3330. - 32000. * t) * t * .46
		var tint := Color("f7ad54", .48 * (1. - t / .065))
		draw_line(V(-9, 16), V(-9, 16) + tail, tint, 1.75, true)
		draw_line(V(3, 20), V(3, 20) + tail * .6, tint, 1.1, true)
	var roll := -.2 - 34. * t
	var tilt := .79 * sin(25. * t - .48)
	var size := 1.06 + .14 * sin(PI * t / .264)
	var scale_x := sqrt(1. - tilt * tilt)
	var pose := Transform2D(roll, pos).scaled_local(V(scale_x, 1.) * size)
	draw_set_transform_matrix(pose)
	p("26112a", [-25, -9, 11, -8, 17, -5, 25, -5, 25, 5, 17, 5, 11, 8, -25, 9])
	g("fff19c", "bf5422", [-24, -8, 10, -7, 16, -4, 24, -4, 24, 4, 16, 4, 10, 7, -24, 8])
	p("7b3132", [-24, 2, 9, 1, 16, 0, 24, 1, 24, 4, 16, 4, 10, 7, -24, 8])
	p("df8431", [-24, 6, 8, 5, 15, 3, 23, 3, 10, 7, -24, 8])
	p("fff5bc", [-24, -5, 9, -5, 16, -3, 24, -3, 24, -2, 15, -2, 11, -3, -24, -2])
	box("703037", -21, -8, 3, 16)
	box("eba049", -17, -7, 1.8, 14)
	box("ffe98b", -25, -8, 3, 16)
	# The primer and hollow mouth trade places as the axis tumbles.
	if absf(tilt) > .05:
		var base := tilt > 0.
		var cap := pose.translated_local(V(-25 if base else 25, 0))
		draw_set_transform_matrix(cap.scaled_local(V(absf(tilt) / scale_x, 1.)))
		dot("40192a", 0, 0, 9 if base else 5)
		dot("ffcf73", 0, 0, 8 if base else 4)
		dot("713134", 0, 0, 4 if base else 3)
		if base:
			dot("f8a34c", 0, 0, 2.6)
	var glint := pow(maxf(0., cos(roll * 2.)), 4.)
	if glint > .02:
		var at := pose * V(-9, -4)
		draw_set_transform(at)
		glow(Vector2.ZERO, 39., Color("ffad38", glint * .7))
		glass_glint(Vector2.ZERO, 36., Color("fffccc", glint))
