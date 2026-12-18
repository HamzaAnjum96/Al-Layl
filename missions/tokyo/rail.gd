extends Node2D
## Traffic on a separate line behind the street. Train damage travels with
## each car. The boom, the motor and the signal lights have separate hits.
const HUB := Vector2(1415, 605)
const LENGTH := 435.
const STEP := 975.
const RUN := 3 * STEP + 750.
const OPEN := -1.175
var power := Vector3.ONE
var _cars: Array[Coach] = []
var _track := Track.new()
var _boom := Boom.new()
var _drive := Drive.new()
var _signals: Array[Lens] = []
var _jam := -1.
var _jam_angle := 0.
var _run := -1


func _ready() -> void:
	add_child(_track)
	for i in 3:
		var car := Coach.new()
		car.serial = i
		add_child(car)
		_cars.append(car)
	for piece in [_boom, _drive]:
		piece.position = HUB
		add_child(piece)
	for i in 2:
		var lens := Lens.new()
		lens.position = Vector2(1296 + 46 * i, 466)
		add_child(lens)
		_signals.append(lens)
	present(0., false, false)


func reset() -> void:
	_track.reset()
	_jam = -1.
	_run = -1
	for lens in _signals:
		lens.broken = false
		lens.queue_redraw()
	_drive.holes.clear()
	_drive.queue_redraw()
	_boom.holes.clear()
	_boom.queue_redraw()
	present(0., false, false)


func present(t: float, locked: bool, reduced: bool) -> void:
	var trip := int(t >= 8.3)
	var elapsed := t - trip * 8.3
	if trip != _run:
		_run = trip
		for car in _cars:
			car.reverse = trip == 1
			car.holes.clear()
			car.queue_redraw()
	var closed := smoothstep(.69, 2.06, elapsed) - smoothstep(5.82, 7.1, elapsed)
	if locked:
		if _jam < 0.:
			_jam = t
			_jam_angle = _boom.rotation
		var k := (t - _jam) / .53
		_boom.rotation = lerpf(_jam_angle, 0., minf(1., k * k))
		if k > 1. and not reduced:
			_boom.rotation = -.05 * absf(sin(6. * k - 6.)) * exp(-3.3 * (k - 1.))
	else:
		_boom.rotation = OPEN * (1. - closed)
	var warning := locked or (elapsed > .2 and elapsed < 6.7)
	var blink := sin(t * 6.75)
	var red := 0.
	for i in 2:
		var intensity := .75 if reduced else smoothstep(-.35, .35, blink if i else -blink)
		_signals[i].light.visible = warning and not _signals[i].broken
		_signals[i].light.modulate.a = intensity
		if _signals[i].light.visible:
			red += intensity
	for car in _cars:
		var nose := 1945. - (elapsed - 2.2) * RUN / 3.5 + car.serial * STEP
		car.visible = nose <= 1945. and nose + STEP >= 1195.
		if car.visible:
			var travel := 1. if trip == 0 else -1.
			car.transform = Transform2D(Vector2(travel, 0), Vector2.DOWN, Vector2.ZERO)
			car.position = Vector2(nose if trip == 0 else 3140. - nose, 378.)
			car.material.set_shader_parameter("lighting", Vector3(power.y, power.z, red))
			car.material.set_shader_parameter("motion", Vector3(car.position.x, travel, t))


func strike(at: Vector2) -> String:
	var local := at - HUB
	var along := local.rotated(-_boom.rotation)
	if local.length() < 29. or Rect2(-30, -21, 57, 131).has_point(local):
		_drive.holes.append(local)
		_drive.queue_redraw()
		return "gate"
	if Rect2(-23, -10, LENGTH + 25, 20).has_point(along):
		_boom.holes.append(along)
		_boom.queue_redraw()
		return "gate"
	for lens in _signals:
		if lens.position.distance_to(at) < 20.:
			lens.broken = true
			lens.light.hide()
			lens.queue_redraw()
			return "glass"
	for angle in [-.74, .74]:
		if Rect2(-69, -11, 138, 22).has_point((at - Vector2(1319, 384)).rotated(angle)):
			return "metal"
	if Rect2(1310, 374, 18, 280).has_point(at):
		return "metal"
	return _strike_track(at)


func _strike_track(at: Vector2) -> String:
	if Rect2(1195, 276, 10, 377).has_point(at):
		return "metal"
	if at.x >= 1195.:
		for car in _cars:
			if car.visible:
				var point := car.transform.affine_inverse() * at
				if Rect2(0, 0, STEP, 228).has_point(point):
					car.holes.append(point)
					car.queue_redraw()
					return "glass" if point.y > 57. and point.y < 138. else "metal"
		return _track.impact(at)
	return ""


class Metal:
	extends "res://src/batch/plane.gd"
	const INK := "090c22"
	var holes: Array[Vector2] = []

	func strip(a: String, b: String, x: float, y: float, w: float, h: float, axis := 1) -> void:
		g(a, b, [x, y, x + w, y, x + w, y + h, x, y + h], axis)

	func chips() -> void:
		for hole in holes:
			star("e9bd9c", hole.x, hole.y, 5.4)
			dot(INK, hole.x, hole.y, 3.4)

	func bolt(x: float, y: float, r: float) -> void:
		dot(INK, x, y + 1., r + .7)
		dot("4b475c", x, y, r)
		dot("ebc087", x - r * .32, y - r * .4, r * .42)


class Track:
	extends Metal
	const LAMPS := [1458., 1649., 1840.]
	var dead: Dictionary = {}

	func reset() -> void:
		dead.clear()
		holes.clear()
		queue_redraw()

	func impact(at: Vector2) -> String:
		for lamp in LAMPS:
			if Rect2(lamp - 40, 429, 80, 16).has_point(at):
				dead[lamp] = true
				queue_redraw()
				return "glass"
		if Rect2(1398, 457, 572, 92).has_point(at):
			var panel := fposmod(at.x - 1398., 191.)
			if at.y >= 518. or (panel > 117. and panel < 131.):
				return "metal"
		if Rect2(1398, 457, 572, 61).has_point(at) or Rect2(1216, 457, 45, 69).has_point(at):
			holes.append(at)
			queue_redraw()
			return "glass"
		if Rect2(1195, 555, 780, 100).has_point(at) or Rect2(1378, 403, 578, 35).has_point(at):
			return "metal"
		return ""

	func _platform() -> void:
		# Open bays at the left leave a dark backdrop to the warning lights.
		strip("1d3354", "3c5375", 1195, 527, 792, 42)
		strip("27375d", "090d27", 1195, 559, 791, 42)
		strip("998789", "945348", 1195, 555, 792, 5)
		for j in 40:
			box("353257", 1195 + j * 20, 556, 1, 4)
			box("13203c", 1196 + j * 20, 562, 2, 37)
		# Single illuminated poster opposite the soda machines.
		strip("080e2b", "1e2540", 1214, 451, 50, 105)
		strip("5ab2cf", "25345f", 1217, 457, 44, 70)
		box("b6e7ef", 1218, 457, 42, 2)
		dot("cf9a7a", 1248, 477, 9)
		p("27466b", [1217, 511, 1234, 474, 1251, 501, 1261, 496, 1261, 518, 1217, 518])
		p("b8d4e0", [1228, 487, 1234, 474, 1241, 485, 1235, 483, 1234, 486, 1231, 484])
		for j in 4:
			box("c69070", 1222 + j * 8, 518, 6, 4)
		# A cantilevered canopy over three bays. Warm pools give way to
		# cold strips of glass in the gaps between fixtures.
		strip("191c38", "354567", 1398, 427, 576, 122)
		for i in 3:
			var x: float = LAMPS[i]
			var lit := not dead.has(x)
			var wall := "bd7863" if lit else "303b5e"
			strip(wall, "3a3454", x - 59, 442, 136, 99)
			strip("413452" if lit else "29385a", "161f43", x + 77, 442, 55, 99)
			for j in 4:
				var sx := x - 57 + j * 46
				box("111638", sx, 457, 44, 61)
				strip("748fae" if lit else "304268", "202244", sx + 2, 459, 40, 57)
				p("90e5e422", [sx + 2, 486, sx + 20, 460, sx + 38, 460, sx + 2, 512])
				box("121634", sx, 504, 44, 3)
				box("dec485" if lit else "425172", sx, 508, 44, 1)
			if lit:
				g("ffc37146", "d48b4400", [x - 35, 440, x + 35, 440, x + 123, 555, x - 86, 555])
			# A molded bench, with a shelter upright and triangular brace.
			box(INK, x - 25, 520, 73, 17)
			for seat in 3:
				var a := x - 24 + seat * 24
				strip("8a4554" if lit else "19315b", "26192f", a, 522, 22, 11)
				box("c57a52" if lit else "33486a", a, 532, 22, 3)
			for leg in [-20, 39]:
				box(INK, x + leg, 536, 5, 14)
			strip("9d8164" if lit else "34456c", "0d102a", x + 57, 431, 14, 120, 0)
			l("131632", [x + 30, 432, x + 62, 466], 6)
			l("181b36", [x + 63, 467, x + 102, 431], 6)
			box(INK, x + 53, 536, 22, 17)
		for at in holes:
			for j in 7:
				var end := at + Vector2.from_angle(.93 * j) * (6. + j * 1.38)
				l("b6d3e6", [at.x, at.y, end.x, end.y], .94)
		chips()
		g("4d5677", "181730", [1377, 419, 1414, 402, 1985, 402, 1985, 427, 1377, 427])
		box("7787a0", 1380, 417, 570, 1.4)
		strip("090c25", "201833", 1377, 424, 603, 12)
		for x in LAMPS:
			box(INK, x - 39, 428, 78, 13)
			if dead.has(x):
				box("343556", x - 35, 432, 70, 6)
			else:
				box("ff9854", x - 35, 432, 70, 6)
				box("ffe299", x - 34, 433, 68, 3)
				glow(V(x, 441), 122, "ff772a9d", .67)
				glow(V(x, 436), 82, "ffc960b5", .23)
		# Narrow anti-trespass railing on the retaining wall.
		for i in 14:
			var x := 1200 + i * 57
			box("09102b", x, 532, 5, 66)
			box("52597b", x, 532, 1, 61)
			for j in 4:
				box("101536", x + 11 + j * 11, 538, 2, 52)
		for y in [532, 569, 589]:
			strip("4d5d7b", "0c1030", 1195, y, 798, 5)
			box("080e24", 1195, y + 4, 798, 2)
		for x in LAMPS:
			if not dead.has(x):
				p("e4a16e", [x - 57, 532, x + 72, 532, x, 534])
				p("bf947c", [x - 27, 569, x + 62, 569, x, 570])

	func _paint_plane() -> void:
		_platform()
		# Keep the rails behind the car and the junction box. The signal
		# pole is in front of the train, painted by its own child.
		strip("222649", "090d28", 1195, 599, 790, 56)
		for i in 8:
			strip("323755", "0c112a", 1196 + 99 * i, 601, 97, 27)
			box("59709d", 1196 + 99 * i, 601, 97, 1.5)
			box("10132f", 1206 + 99 * i, 611, 43, 10)
			for j in 3:
				box("4f658a", 1210 + 99 * i, 613 + j * 3, 36, 1)
		for i in 31:
			box("3f4261", 1196 + i * 26, 637, 18, 13)
		for y in [626, 645]:
			strip("bdb7db", "282d56", 1195, y, 776, 7)
			box(INK, 1195, y + 5, 776, 4)
			box("719ff9", 1195, y, 776, 1)
		for i in 2:
			box("0b0e23", 1194, 314 + i * 12, 785, 2)
		for i in 8:
			l("121633", [1203 + i * 106, 314, 1213 + i * 106, 326], 1.4)
			box("97b4e8", 1212 + i * 106, 326, 15, .8)
		# The wires nose down to the contact strip over each support.
		for i in 48:
			var y := 274. + 36. * sin(PI * i / 48.)
			var y2 := 274. + 36. * sin(PI * (i + 1) / 48.)
			var x := 1195 + 16 * i
			l("12142d", [x, y, x + 16, y2], 2.)
			if i % 6 == 0:
				l("12142d", [x, y, x, 314], 1.)


class Boom:
	extends Metal

	func _paint_plane() -> void:
		box(INK, -16, -7, LENGTH + 19, 15)
		strip("ffecac", "a54a28", -14, -6, LENGTH + 14, 11)
		for i in 8:
			var x := 22 + i * 52
			p("13162e", [x, -6, x + 26, -6, x + 22, 5, x - 4, 5])
			box("595571", x, -5, 25, 1.5)
			box("ffb83c", x + 27, -2, 13, 4)
		for x in [63, 219, 375]:
			strip("141631", "654140", x, -8, 18, 16)
			box("de372a", x + 2, -5, 14, 10)
			box("ff9470", x + 3, -4, 12, 3)
		box("fff6ccac", 3, -6, LENGTH - 6, 1)
		box(INK, LENGTH - 6, -7, 7, 15)
		chips()


class Drive:
	extends Metal

	func _paint_plane() -> void:
		# Portal in front of the mouth of the tunnel. It conceals the
		# discontinuity where the moving carriage passes behind the shops.
		place(Vector2(-364, -329))
		strip("24305b", "0b0f28", 0, 66, 148, 272)
		for i in 7:
			box("0d1535", 0, 74 + i * 13, 145, 1)
		strip("394670", "141331", 0, 61, 160, 13)
		box("818acc", 0, 61, 155, 1.8)
		strip("1a223e", "060c2b", 141, 0, 12, 369, 0)
		box("425289", 141, 1, 1.5, 362)
		for y in [0, 35, 88, 192, 247, 341, 363]:
			strip("495477", "10112b", 138, y, 18, 6)
		p("101029", [153, 32, 172, 44, 153, 44])
		l("121635", [153, 58, 168, 44], 3.)
		place(Vector2.ZERO)
		# Pole, enamel chevrons, junction housing and concrete footing.
		place(Vector2(-96, -221))
		strip("575476", INK, -9, -12, 18, 270, 0)
		box("7feafd", -9, 10, 1.9, 233)
		for i in 7:
			strip("efae45", "86402b", -9, 18 + i * 34, 18, 17, 0)
			box("e9e2a4", -9, 18 + i * 34, 3, 17)
		for y in [48, 136, 198, 226]:
			strip("586988", "0c1028", -12, y, 24, 7)
		strip("22406a", INK, -17, 223, 34, 41)
		box("31aac9", -14, 225, 4, 33)
		strip("443455", INK, -23, 257, 46, 11)
		for angle in [.74, -.74]:
			place(Vector2(-96, -221), angle)
			box(INK, -68, -11, 136, 22)
			strip("ffd976", "ce682a", -66, -9, 132, 18)
			for i in 3:
				box("121228", -48 + i * 40, -9, 16, 18)
			box("fff8c3bd", -66, -9, 132, 1.6)
			for x in [-57, 57]:
				bolt(x, 0, 2.)
		place(Vector2(-96, -221))
		bolt(0, 0, 6.)
		place(Vector2.ZERO)
		p("0a0c259c", [-39, 105, 25, 104, 80, 121, -34, 114])
		strip("6e6c81", "07081b", -36, 95, 68, 14)
		box("ed9465", -36, 96, 65, 1)
		strip("112344", INK, -27, 6, 50, 89, 0)
		box("3398be", -27, 7, 3, 87)
		for x in [-27, 17]:
			strip("ffbe5f", "963f36", x, 25, 7, 54, 0)
		strip("33324f", "080a22", -17, 20, 31, 67)
		for i in 5:
			box(INK, -12, 56 + i * 4, 21, 3)
			box("636382", -12, 56 + i * 4, 21, 1)
		for x in [-12, 10]:
			bolt(x, 81, 1.6)
		g("71566b", "1c2040", [-30, -18, -22, -27, 14, -27, 26, -14, 26, 19, 17, 27, -30, 27])
		box("65ebff", -30, -16, 2, 37)
		dot("100d24", 0, 2, 24)
		p("efb371", [-25, -25, -21, -28, 14, -28, 19, -23, 15, -24, -17, -24])
		for j in 4:
			box("39456a", -27, -10 + j * 7, 4, 1)
		dot("716b73", 0, 0, 22)
		dot("be915d", 0, -1, 20)
		dot("6e4437", 0, 1, 18)
		dot("191830", 0, 0, 15)
		for k in 6:
			var at := Vector2.from_angle(TAU * k / 6.) * 11.
			bolt(at.x, at.y, 1.45)
		bolt(0, 0, 6.)
		# Weatherproof conduit, service label and screws on the motor.
		l("090923", [-24, 11, -31, 24, -31, 52, -23, 61], 4)
		l("435174", [-25, 11, -31, 24, -32, 51], 1.2)
		box("c89057", -11, 34, 18, 13)
		box("221931", -9, 35, 14, 5)
		for z in 3:
			box("553945", -8, 41 + z * 1.5, 12 - z, .8)
		for y in [30, 80]:
			bolt(20, y, 1.25)
		chips()


class Lamp:
	extends Metal

	func _paint_plane() -> void:
		glow(Vector2.ZERO, 88, "f21a25ef")
		glow(Vector2.ZERO, 47, "ff2a18ef")
		glass_glint(Vector2.ZERO, 92, Color("ff252fca"))
		dot("ff411e", 0, 0, 12)
		dot("ff945a", 0, 0, 9)
		dot("fff29c", -1, -1, 6)


class Lens:
	extends Metal
	var broken := false
	var light := Lamp.new()

	func _ready() -> void:
		add_child(light)

	func _paint_plane() -> void:
		dot("0e112a", 0, 1, 22)
		dot("676589", 0, -1, 19)
		dot("090822", 0, 0, 18)
		dot("691831", 0, 0, 13)
		dot("371024", 0, 2, 11)
		p("ff827366", [-10, -4, 0, -10, 7, -8, 0, -6, -9, 0])
		g("304069", "090a21", [-20, -6, -17, -19, 15, -19, 20, -6, 13, -11, -11, -11])
		if broken:
			star(INK, 0, 0, 14)
			l("ffa192", [1, -7, 5, 1, 1, 4, 3, 12], .9)


class Coach:
	extends Metal
	## Rolled steel, cadmium-red lacquer and sodium carriage light.
	var serial := 0
	var reverse := false

	func _init() -> void:
		material = ShaderMaterial.new()
		material.shader = preload("res://missions/tokyo/rail.gdshader")

	func _paint_plane() -> void:
		box("0a0e24", 34, 200, 908, 33)
		for x in [75, 752]:
			_running_gear(x)
		for x in [271, 396, 535]:
			strip("343758", INK, x, 206, 116, 30)
			for i in 15:
				box("11132c", x + 8 + 7 * i, 216, 4, 14)
		if serial > 0:
			box("0a0b22", -15, 34, 36, 166)
			for k in 4:
				box("2e3355", -10 + k * 6, 45, 3, 151)
		for x in [206, 574]:
			g("3a4665", "161933", [x, -5, x + 12, -14, x + 150, -14, x + 162, -4, x + 162, 9, x, 9])
			for i in 30:
				box(INK, x + 12 + 4 * i, -9, 2, 13)
		if serial == 1:
			l(INK, [432, 0, 562, -35, 468, -52], 7)
			l("787d99", [455, -52, 554, -52], 4)
			l(INK, [447, 0, 552, -35], 3)
			l("a7b9cc", [442, -4, 562, -36], 1)
			for x in [420, 471, 565]:
				box(INK, x, -9, 12, 16)
				for j in 3:
					box("39436d", x - 2, -9 + j * 4, 16, 2)
		g("a4bdcd", "121633", [10, 36, 18, 12, 38, 0, 935, 0, 963, 14, 968, 38])
		g("5c6580", "263053", [20, 12, 957, 12, 967, 26, 10, 26])
		box("15132b", 10, 27, 958, 180)
		strip("8c97a6", "1a213d", 10, 23, 958, 12)
		strip("2d2c4e", "738097", 10, 38, 958, 113)
		box("151831", 10, 49, 958, 94)
		strip("687388", "1d2443", 10, 145, 958, 62)
		strip("ff6e52", "a31f3e", 10, 149, 958, 25)
		box("ff9980", 10, 150, 958, 2)
		box("901a38", 10, 173, 958, 5)
		box("391c39", 10, 178, 958, 2)
		for i in 4:
			box("7c738d", 10, 182 + i * 5, 958, 2)
			box("11132b", 10, 184 + i * 5, 958, 1)
		box("baa296", 10, 205, 958, 2)
		box("18162c", 10, 207, 958, 5)
		box("b7c1cf", 10, 25, 958, 1.6)
		for x in [131, 313, 446, 689, 820]:
			_glass(x, 62, 118 if x != 131 else 67)
		for x in [207, 574]:
			_door(x)
		if serial == 0:
			_cab()
		else:
			_glass(28, 62, 90)
		_indicator(697)
		for x in [128, 939]:
			box("3b3857", x, 37, 2, 161)
			box("9d9bac", x - 1, 37, 1, 160)
		if serial == 2:
			dot("151128", 957, 163, 13)
			dot("ff1846", 957, 163, 8)
			glow(V(957, 163), 87, "ff103cce")
			dot("ffa65c", 957, 163, 5)
		for at in holes:
			if at.y <= 57. or at.y >= 138.:
				continue
			for j in 6:
				var end := at + Vector2.from_angle(1.13 * j) * (7. + float(j % 3) * 4.)
				l("e8f9fed6", [at.x, at.y, end.x, end.y], 1.1)
		chips()

	func _running_gear(x: int) -> void:
		for axle in [x + 28, x + 121]:
			dot("0a0b22", axle, 225, 23)
			dot("423a50", axle, 225, 21)
			dot("161530", axle, 225, 18)
		p("070c23", [x, 208, x + 148, 208, x + 138, 239, x + 10, 239])
		strip("40425c", "131331", x + 15, 214, 121, 14)
		for pos in [x + 18, x + 109]:
			strip("545169", "10152e", pos, 210, 22, 27)
			bolt(pos + 10, 224, 6.)
		for j in 3:
			box("474965", x + 54, 228 + j * 4, 42, 1.9)

	func _glass(x: int, y: int, w: int) -> void:
		g(
			"13142d",
			"ad968c",
			[
				x - 5,
				y,
				x,
				y - 6,
				x + w,
				y - 6,
				x + w + 5,
				y,
				x + w + 5,
				y + 76,
				x + w,
				y + 80,
				x,
				y + 80,
				x - 5,
				y + 76
			]
		)
		box("0c1029", x - 4, y - 3, w + 8, 82)
		strip("fff3af", "c05b43", x, y, w, 74)
		strip("fff0b6", "b4564d", x + 6, y + 16, w - 12, 45)
		box("fffdd3", x + 5, y + 3, w - 10, 6)
		box("985150", x, y + 13, w, 2)
		if w > 93:
			# Coat rail, adverts and seats seen through opposite windows.
			box("91524d", x + 7, y + 21, 40, 28)
			if (x + serial) % 3 == 0:
				strip("ffcf89", "ffa368", x + 8, y + 22, 38, 25)
				box("bf473b", x + 8, y + 23, 38, 4)
				dot("d16852", x + 27, y + 36, 7)
			else:
				strip("903f45", "f9966d", x + 8, y + 22, 38, 25)
				p(
					"773343",
					[x + 8, y + 46, x + 24, y + 29, x + 32, y + 41, x + 39, y + 36, x + 45, y + 46]
				)
				p("fce2a4", [x + 19, y + 34, x + 24, y + 29, x + 29, y + 36, x + 24, y + 34])
				box("ffc997", x + 10, y + 24, 10, 1.8)
			strip("643348", "271f37", x + 52, y + 22, 60, 29)
			box("ae775f", x + 54, y + 23, 57, 3)
			box("613849", x + 81, y + 22, 3, 27)
			box("653245", x + 46, y + 8, 4, 66)
			box("fee190", x + 47, y + 9, 1, 64)
			strip("ffae74", "341d35", x + 5, y + 53, w - 10, 20)
			box("833148", x + 5, y + 57, w - 10, 17)
			for j in 4:
				box("59213a", x + 28 + j * 21, y + 57, 2, 17)
		else:
			box("753449", x, y + 27, w, 47)
			strip("edb570", "3f2c41", x + 5, y + 31, w - 10, 31)
		if w > 32:
			for j in floori(w / 28.):
				var sx := x + 12 + j * 26
				box("4a2e43", sx, y + 12, 2, 14)
				p(
					"351d33",
					[
						sx,
						y + 23,
						sx + 2,
						y + 23,
						sx + 8,
						y + 34,
						sx + 6,
						y + 36,
						sx - 6,
						y + 36,
						sx - 7,
						y + 34
					]
				)
				p("f9c895", [sx + 1, y + 26, sx + 5, y + 33, sx - 4, y + 33])
				box("ffd098", sx + 3, y + 18, .8, 4.)
		box("0b1029", x, y + 13, w, 3)
		box("bc917e", x, y + 16, w, 1)
		p("f8d59825", [x, y + 42, x + w * .55, y, x + w * .91, y, x, y + 68])

	func _door(x: int) -> void:
		box(INK, x, 39, 97, 173)
		for k in 2:
			var sx := x + k * 46 + 3
			strip("a29da2", "525371", sx, 42, 44, 158, 0)
			_glass(sx + 7, 62, 30)
			strip("ff6f4d", "c6243d", sx, 150, 44, 27)
			box("832034", sx, 177, 44, 2)
			box("39304a", sx + 10, 184, 23, 11)
			box("ffeab2", sx + 13, 186, 16, 2)
		box("958b93", x + 3, 201, 90, 3)
		box("e6c5ab", x + 4, 204, 89, 1.7)

	func _indicator(x: int) -> void:
		# Dotted orange destination board, hand lettered 新宿.
		box(INK, x, 23, 93, 28)
		box("430f26", x + 5, 26, 82, 21)
		for segment in [
			[11, 28, 13, 31],
			[6, 32, 20, 32],
			[9, 32, 11, 37],
			[17, 32, 15, 37],
			[6, 37, 20, 37],
			[13, 37, 13, 45],
			[7, 40, 19, 40],
			[12, 40, 7, 45],
			[14, 40, 18, 44],
			[20, 45, 22, 38, 22, 31, 28, 29],
			[22, 36, 29, 36],
			[26, 36, 26, 45],
			[42, 28, 44, 31],
			[34, 34, 34, 31, 52, 31, 52, 34],
			[40, 34, 33, 41],
			[37, 37, 37, 45],
			[41, 35, 52, 35],
			[47, 35, 45, 38],
			[42, 45, 42, 38, 51, 38, 51, 45],
			[42, 41, 51, 41],
			[42, 44, 51, 44]
		]:
			for i in range(0, segment.size(), 2):
				segment[i] = x + (93 - segment[i] if reverse else segment[i])
			l("ffb94c", segment, 1.5)
		for j in 3:
			box("f64d3c", x + (12 if reverse else 63), 31 + j * 5, 18, 2)

	func _cab() -> void:
		g(
			"526282",
			"171733",
			[0, 49, 14, 20, 33, 13, 87, 13, 115, 19, 126, 31, 126, 211, 100, 219, 0, 201],
			0
		)
		p("0b1023", [0, 51, 10, 36, 87, 36, 112, 43, 113, 140, 92, 153, 0, 140])
		g("748bb4", "151733", [7, 54, 14, 45, 88, 45, 88, 143, 5, 131])
		p("6b94b679", [7, 86, 53, 45, 87, 45, 7, 117])
		g("ec9a5c", "67475d", [93, 47, 108, 50, 108, 137, 93, 142])
		p("151630", [5, 110, 30, 108, 46, 115, 88, 122, 88, 143, 5, 131])
		for x in [25, 65]:
			l("121330", [x, 115, x + 17, 70], 3.)
			l("121330", [x + 8, 67, x + 21, 78], 2.)
		p("dc2a42", [0, 140, 88, 149, 126, 149, 126, 178, 93, 179, 0, 170])
		p("ef7868", [0, 140, 89, 149, 126, 149, 126, 151, 88, 151, 0, 142])
		for k in 3:
			l("767388", [3, 176 + k * 7, 93, 185 + k * 7], 2.)
		g("ffe89a00", "ffd68765", [-344, 185, 5, 141, 15, 165, -254, 257], 0)
		for x in [17, 72]:
			dot(INK, x, 156, 15)
			dot("ffc08c", x, 156, 11)
			glow(V(x, 156), 141, "ffb75dd9", .65)
			dot("ffffdc", x, 156, 8)
