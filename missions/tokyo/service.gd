extends "res://src/ink.gd"
## Rooftop cistern, the shop service drop and two step ballistic spill.
const BOX := Rect2(543, 389, 54, 83)
const TANK := Rect2(900, 31, 140, 81)
const MOUTH := Vector2(910, 95)
var breach := MOUTH
var broken := INF
var shorted := INF
var t := 0.
var pink := 1.
var quiet := false


func reset() -> void:
	broken = INF
	shorted = INF


func strike(at: Vector2, clock: float) -> String:
	if BOX.grow(3.).has_point(at):
		if shorted < INF:
			return "metal"
		shorted = clock
		return "cabinet"
	if TANK.has_point(at):
		if broken < INF:
			return "metal"
		breach = at
		broken = clock
		return "tank"
	return ""


func present(clock: float, levels: Vector3, reduced: bool) -> void:
	t = clock
	pink = levels.y
	quiet = reduced
	queue_redraw()


func _draw() -> void:
	var rim := Color("27517b").lerp(Color("ff66a1"), pink)
	# Cradle and drain. Dark, galvanized steel reflects the cyan sign on
	# the right, and catches pink light under the belly of the cylinder.
	for x in [909, 1015]:
		box("0c1024", x, 82, 15, 46)
		box("427199", x + 13, 114, 2, 14)
	l("151633", [909, 99, 938, 126, 1016, 99], 4.)
	l("091329", [1035, 65, 1055, 65, 1055, 122, 1063, 122], 8.)
	l("5788b6", [1035, 62, 1058, 62, 1058, 119, 1063, 119], 1.6)
	for y in [70, 106]:
		box("13203e", 1049, y, 12, 5)
	box("151931", 951, 21, 36, 11)
	box("56759d", 948, 21, 44, 3)
	g(
		"152542",
		"3b5c87",
		[900, 36, 911, 30, 1028, 30, 1039, 35, 1039, 108, 1024, 114, 910, 114, 900, 109],
		0
	)
	# Narrow highlights make the round brushed-metal volume turn.
	g("364974", "23385f", [902, 34, 914, 32, 930, 32, 930, 111, 905, 109, 902, 105], 0)
	g("273c6b", "536da0", [931, 33, 985, 33, 985, 112, 931, 112], 0)
	g("516e9d", "1e315d", [984, 33, 1025, 33, 1025, 111, 984, 112], 0)
	box("273a63", 1022, 34, 13, 74)
	box("a3edf8", 1035, 36, 2, 71)
	for y in [33, 53, 90, 109]:
		l("101435", [899, y, 905, y + 3, 1028, y + 3, 1041, y], 4.)
		l("85b8da", [899, y - 2, 905, y + 1, 1028, y + 1, 1041, y - 2], 1.3)
		l("b5eaff", [973, y + 1, 993, y + 1], 1.4)
	l(rim, [901, 108, 910, 113, 978, 113], 2.)
	# Water drop stencilled on the cistern. No interface glyphs above it.
	p("b5dafa", [969, 61, 975, 72, 975, 77, 971, 81, 966, 81, 962, 77, 962, 73])
	l("38517e", [964, 75, 965, 78, 968, 79], 1.5)
	if broken < INF:
		dot("b3d4e5", breach.x, breach.y, 5.)
		dot("081127", breach.x, breach.y, 3.6)
		l(
			"172445",
			[breach.x + 3, breach.y - 4, breach.x - 5, breach.y + 5, breach.x - 10, breach.y + 4],
			1.6
		)
		p("0d1632", [897, 88, 912, 95, 924, 89, 917, 98, 925, 102, 907, 104, 898, 100])
	# The two circuits travel along the parapet and down the brick pier.
	for i in 2:
		var c := PackedVector2Array()
		for j in 33:
			var f := j / 32.
			c.append(V(573 + f * 29 + 8 * i, 386 - 176 * f + 28 * sin(f * PI)))
		draw_polyline(c, Color("0b0a1c"), 5., true)
		draw_polyline(c, Color(rim, .44), 1.1, true)
		dot("110d26", 602 + 8 * i, 210, 6.)
		dot(rim, 602 + 8 * i, 210, 2.)
		l("0d0d26", [573 + 8 * i, 387, 573 + 8 * i, 399], 6.)
	l("111327", [578, 462, 578, 479, 566, 491, 566, 650], 10.)
	l("66688a", [581, 467, 581, 479, 569, 492, 569, 635], 1.4)
	p("0b0e22", [538, 388, 590, 388, 599, 399, 599, 476, 539, 476])
	g("465074", "282945", [543, 392, 592, 392, 592, 469, 543, 469])
	box("15192e", 547, 398, 41, 47)
	box("252842", 549, 400, 37, 43)
	l(rim, [542, 392, 592, 392, 592, 467], 2.2)
	for i in 4:
		box("0d1029", 553, 405 + i * 4, 28, 2)
		box("62647b", 553, 407 + i * 4, 28, .75)
	for i in 3:
		box("13122c", 550 + 11 * i, 425, 8, 11)
		box("afb4bc", 551 + 11 * i, 427, 6, 4)
	for x in [546, 588]:
		dot("87859d", x, 465, 1.25)
	p("eab476", [568, 447, 578, 462, 558, 462])
	l("472437", [569, 451, 566, 455, 570, 455, 567, 460], 1.6)
	if shorted < INF:
		_arcs(t - shorted)
	if broken < INF:
		_water(t - broken)


func _arcs(age: float) -> void:
	p("0b0a1d", [542, 421, 576, 403, 587, 426, 559, 442, 552, 471])
	l("829eb9", [542, 395, 534, 413, 534, 462, 540, 472], 3.)
	if age > 1.25:
		return
	if not quiet:
		glow(V(561, 418), 130., Color(1., .51, .16, .75 * exp(-3. * age)))
	for i in 49:
		var f := age - fmod(i * .179, .44)
		if f < 0. or f > .78:
			continue
		var dx := 185. * sin(i * 1.43)
		var dy := 285. * cos(i * 2.1) - 122.
		var a := V(567 + dx * f, 422 + dy * f + 690 * f * f)
		if a.y > 653.:
			continue
		var b := a - V(dx, dy + 1380 * f) * .025
		draw_line(a, b, Color("ffce77"), 1.5, true)
		dot("fff9d2", a.x, a.y, 1.25)


func _water(age: float) -> void:
	# Jet crests over the sign, catches on the awning and overtops its lip.
	if age > 3.:
		return
	# Local pressure release at the actual puncture. The lower seam opens after it.
	for j in 18:
		var u := age - fmod(.071 * j, .38)
		if u < 0. or u > .58:
			continue
		var tip := breach + V((-20. + 129. * sin(j * 1.747)) * u, -144. * u + 505. * u * u)
		var tail := tip - V(3. * sin(j * 1.747), -4. + 29. * u)
		draw_line(tail, tip, Color(.67, .89, 1., .81 - u), 1.84, true)
	age -= .046
	for i in 29:
		var path := PackedVector2Array()
		var flow := sin(i * 7.25) * .5 + .5
		var step := sin(i * 2.8 + t * 12.) * 2.
		for k in 27:
			var u := k / 26.
			if age < u * .46 or age > 1.37 + u * .46 + flow * .18:
				continue
			path.append(
				(
					MOUTH
					+ V(
						(-88. - 54. * flow) * u + step + u * 9. * sin(i * 2.412 + t * 6.7 + u * 5.),
						-135. * u + 462. * u * u
					)
				)
			)
		if path.size() >= 2:
			draw_polyline(path, Color(.51, .84, 1., .28 if i % 3 else .70), 1.9 + flow, true)
	var fill := smoothstep(.41, .58, age) * (1. - smoothstep(1.92, 2.16, age))
	if fill <= 0.:
		return
	var sag := smoothstep(.42, .74, age)
	var tip := 461. + sag * 26. + sin(age * 19.) * exp(-4. * absf(age - .74)) * 4.
	for i in 21:
		var u := i / 20.
		var x := 697 + 207. * u
		var y := lerpf(461., tip, sin(PI * u))
		var next := lerpf(461., tip, sin(PI * (u + .05)))
		var lip := [x, 421, x + 10.6, 421, x + 10.6, next, x, y]
		g(
			Color(.44, .88, 1., fill * .2),
			Color(.83, .95, 1., fill * (.29 + .18 * cos(2.61 * i))),
			lip
		)
		g("8d3368", "281334", [x, y, x + 10.6, next, x + 10.6, next + 6, x, y + 6])
		l(Color(.83, .95, 1., fill * .8), [x, y, x + 10.6, next], 1.7)
		var drop := fmod(u * 17.3 + t * 2.9, 1.)
		var splash := V(
			803. + (u - .5) * 144., 421. - drop * (1. - drop) * (37. + 81. * absf(sin(2. * i)))
		)
		draw_line(splash, splash + V(3, 5), Color(.81, .92, 1., fill * .78), 1.8, true)
	glow(V(799, 421), 111., Color(.44, .9, 1., .29 * fill), .33)
	for i in 53:
		var u := fmod(i * .712, 1.)
		var a := age - .546 - .111 * cos(i * 4.2)
		var w := 4. + 4. * sin(i * 1.41)
		var x := 689. + 227. * u
		var h := minf(184., maxf(0., a) * 493.)
		var off := maxf(0., a - 1.23) * 503.
		if h > off:
			var y := lerpf(461., tip, sin(PI * u))
			if 463. + h > y + off:
				draw_line(
					V(x, y + off),
					V(x + 11. * sin(i * 3.52 + t * 14.), 463 + h),
					Color(.59, .83, 1., .18 + .31 * u),
					w + .2
				)
		var f := fmod(a - .337, .36)
		if a > .337:
			var pos := V(x, 646) + V(277. * sin(i * 17.) * f, -412. * f + 1140. * f * f)
			draw_line(pos, pos + V(3, 7), Color(.81, .94, 1., .8 * fill), 2., true)
