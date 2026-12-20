extends "res://missions/new_york/brownstone.gd"
## The Marlowe's fixtures and street entrance. Project the glass and brass
## contact areas along with the shapes that define them.
const Breeze = preload("res://src/air/breeze.gd")
const Stone = preload("res://missions/new_york/hotel.gdshader")
const LAMPS := [28., 294., 606., 859.]
const SIGN := [205, 452, 257, 435, 594, 435, 687, 453, 687, 481, 598, 501, 296, 501, 205, 480]
# Lay out the four pieces of the revolving door on the same plane as
# their hit polygons. Both the canopy and drum project from the masonry.
const DRUM := Transform2D(Vector2(.777, 0.), Vector2(0., .887), Vector2(100.35, 74.46))
const HOOD := Transform2D(Vector2(1.015, 0.), Vector2(0., .965), Vector2(-4., 33.7))
const SALONS := [102., 688., 795.]
const FIRST_SHADE := 20
const FIRST_PANE := FIRST_SHADE + 1
const LETTERS := {
	"M":
	[[-9, 9, -9, -9, -6, -9, 0, 3, 6, -9, 9, -9, 9, 9, 6, 9, 6, -5, 0, 8, -1, 8, -7, -5, -7, 9]],
	"A": [[-9, 9, -1, -9, 1, -9, 9, 9, 5, 9, -.6, -5, -7, 9], [-5, 3, 5, 3, 5, 4.5, -5, 4.5]],
	"R":
	[
		[
			-7,
			9,
			-7,
			-9,
			2,
			-9,
			6,
			-8,
			8,
			-5,
			7,
			-1,
			4,
			1,
			-5,
			1,
			-5,
			-.4,
			2,
			-.4,
			4,
			-2,
			4,
			-6,
			2,
			-7.6,
			-4,
			-7.6,
			-4,
			9
		],
		[0, 0, 4, 0, 9, 9, 5, 9]
	],
	"L": [[-7, -9, -4, -9, -4, 7.5, 3, 7.5, 6, 4, 6, 9, -7, 9]],
	"O":
	[
		[
			-2,
			-9,
			3,
			-9,
			7,
			-7,
			9,
			-3,
			9,
			3,
			6,
			8,
			2,
			9,
			-2,
			9,
			-2,
			7.6,
			2,
			7.6,
			5,
			4,
			5,
			-4,
			2,
			-7.6,
			-2,
			-7.6
		],
		[-2, -9, -2, -7.6, -5, -4, -5, 4, -2, 7.6, -2, 9, -6, 8, -9, 3, -9, -3, -7, -7]
	],
	"W":
	[
		[-10, -9, -6.5, -9, -2, 4, 1, -4, 2, -3, -2, 9, -4, 9],
		[-2, -9, 1.5, -9, 6, 4, 10, -9, 12, -9, 6, 9, 4, 9]
	],
	"E":
	[
		[
			-7,
			-9,
			6,
			-9,
			6,
			-5,
			3,
			-7.7,
			-4,
			-7.7,
			-4,
			-1,
			1,
			-1,
			3,
			-3,
			3,
			2,
			1,
			.4,
			-4,
			.4,
			-4,
			7.5,
			3,
			7.5,
			7,
			4,
			7,
			9,
			-7,
			9
		]
	]
}
const FEET := {"M": [-8, 7], "A": [-8, 7], "R": [-6, 7], "L": [-6], "W": [], "O": [], "E": [-6]}
const HEADS := {"M": [-8, 7], "A": [], "R": [-6], "L": [-6], "W": [-9, -1, 10], "O": [], "E": [-6]}

var spills := PackedColorArray()
var blade_power := 1.
var marquee_power := 1.
# Two fused branches flank a common feed. A dead branch still takes
# metal hits but cannot start the same loose letter swinging again.
var wings := Vector2.ONE
var sign_hits := PackedVector3Array()
var _clock := 0.
var _loose := PackedVector3Array()
var _hood_inverse := HOOD.affine_inverse()
var _fixtures: Array[PackedVector2Array] = []
var _scars := PackedVector2Array()
# Doors and the exhaust grille share the same dented steel response.
var _panels: Array[PackedVector2Array] = []
var _dents := PackedVector2Array()
var _brass := PackedVector2Array()
var _footprint := PackedVector2Array()
var _stone := ShaderMaterial.new()
var _drive := Vector2.RIGHT
var _jammed := false
# Only the front two leaves are exposed. The outer six lights stand still.
var _front_inverse := P.FRONT.inverse()
var _drum_inverse := DRUM.affine_inverse()


func _init() -> void:
	_stone.shader = Stone
	_stone.set_shader_parameter("clay", preload("res://missions/new_york/clay.png"))
	Escape.bind(_stone)
	material = _stone
	P.bind(_stone)
	_stone.set_shader_parameter("front_camera", P.FRONT)
	_stone.set_shader_parameter("side_camera", P.SIDE)
	_stone.set_shader_parameter("corner", P.WIDTH)
	spills.resize(P.COUNT)
	spills.fill(Color.BLACK)
	_brass = _project([333, 514, 450, 499, 566, 514, 566, 658, 333, 658], DRUM)
	_footprint = _project(PARAPET + [1222, -21, 1222, 670, 900, 670, 0, 670])
	for x in LAMPS:
		_fixtures.append(_project([x - 12, 519, x + 12, 519, x + 12, 573, x - 12, 573]))
	_fixtures.append(_project(SIGN, HOOD))
	for row in 3:
		for col in 5:
			var x := 170. + col * 140.
			var y := row * 142. + 115.
			_fixtures.append(
				_project([x - 10, y - 10, x + 10, y - 10, x + 10, y + 10, x - 10, y + 10])
			)
	# A visible brass lamp is always a separate shot from the glass behind it.
	for i in range(2, SALONS.size()):
		var x: float = SALONS[i]
		_fixtures.append(_project([x - 16, 539, x + 16, 539, x + 16, 563, x - 16, 563]))
	for x in SALONS:
		_fixtures.append(_project([x - 39, 497, x + 39, 497, x + 39, 601, x - 39, 601]))
	for deck in Escape.DECKS:
		_panels.append(_leaf(Escape.DOOR, deck - Escape.DOOR_HEIGHT, deck))
	_panels.append(_leaf(Escape.EXIT, Escape.EXIT_TOP, Escape.STEP_TOP))
	var v := Escape.VENT
	_panels.append(
		PackedVector2Array([
			P.wall(v.x - VENT_LIP, v.z - VENT_LIP, 1.),
			P.wall(v.y + VENT_LIP, v.z - VENT_LIP, 1.),
			P.wall(v.y + VENT_LIP, v.w + VENT_LIP, 1.),
			P.wall(v.x - VENT_LIP, v.w + VENT_LIP, 1.)
		])
	)
	# Cracks accumulate on separate panels. Mullions leave a metal impact
	# and shield the glass. Include the pressure plates on both side lights.
	for pair in [
		[341, 355],
		[361, 378],
		[383, 399],
		[405, 444],
		[456, 494],
		[501, 516],
		[522, 539],
		[545, 558]
	]:
		var x: int = pair[0]
		var y: int = pair[1]
		_fixtures.append(_project([x, 529, y, 529, y, 650, x, 650], DRUM))
	_scars.resize(_fixtures.size())
	present(0., 0., -400., true)


func _leaf(span: Vector2, top: float, bottom: float) -> PackedVector2Array:
	# The steel frame's outer edge. The set-back leaf lies inside it.
	var outline := PackedVector2Array()
	for corner in [
		Vector2(span.x - 2.6, top - 2.6),
		Vector2(span.y + 2.6, top - 2.6),
		Vector2(span.y + 2.6, bottom),
		Vector2(span.x - 2.6, bottom)
	]:
		outline.append(P.wall(corner.x, corner.y, 1.2))
	return outline


func contains(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(at, _footprint)


func reset() -> void:
	_jammed = false
	if not sign_hits.is_empty():
		sign_hits.clear()
		_loose.clear()
		wings = Vector2.ONE
		queue_redraw()
	if not _dents.is_empty():
		_dents.clear()
		queue_redraw()
	if _dead or not _mains:
		_mains = true
		_dead = 0
		blade_power = 1.
		marquee_power = 1.
		queue_redraw()


func cut_power() -> void:
	if _mains:
		_mains = false
		blade_power = 0.
		marquee_power = 0.
		spills.fill(Color.BLACK)
		queue_redraw()


func dark_lamps() -> int:
	return _dead & 15 if _mains else 15


func present(t: float, flash: float, sweep: float, powered: bool) -> void:
	if not powered:
		cut_power()
	# Symmetry every quarter turn keeps the two back leaves behind the two
	# near leaves without sorting or rebuilding the hotel mesh each frame.
	if _mains and not _jammed:
		_drive = Vector2.from_angle(fposmod(.11 + t * .406, PI * .5))
	_clock = t
	_stone.set_shader_parameter("wings", wings)
	_stone.set_shader_parameter("rotor", _drive)
	_stone.set_shader_parameter("mains", float(_mains))
	_stone.set_shader_parameter("damage", _dead & 0xfffff)
	_stone.set_shader_parameter("canopy", marquee_power)
	_stone.set_shader_parameter("lamps", spills)
	_stone.set_shader_parameter("clock", t)
	_stone.set_shader_parameter("draft", Vector2(Breeze.pulse(t, 510.), Breeze.pulse(t, 1190.)))
	_stone.set_shader_parameter("hand", sweep)
	_stone.set_shader_parameter("lightning", flash)


func _moving_brass(at: Vector2) -> bool:
	var world := _front_inverse * Vector3(at.x, at.y, 1.)
	var plane := Vector2(world.x, world.y) / world.z
	var local := _drum_inverse * plane
	var dx := local.x - 450.
	if absf(dx) >= 45. or local.y < 529. or local.y > 650.:
		return false
	# A shot through a revolving pane trips the motor. Its fracture stays
	# in the struck pane even when the lights subsequently go out.
	_jammed = true
	if absf(dx) <= 5.:
		return true
	# Unfold the nearer of the two overlapping vanes using the same
	# foreshortening as the vertex shader. Test the push handle and frame.
	var width := _drive.x if dx > 0. else _drive.y
	var near := _drive.y if dx > 0. else _drive.x
	var r := absf(dx) / maxf(.001, width)
	var stretch := 1. + near * DRUM.x.x * r * .00365
	var y := ((plane.y - 576.) / stretch + 576. - DRUM.origin.y) / DRUM.y.y
	return (
		(r >= 42. and r <= 46.1)
		or (r <= 46. and (absf(y - 519.) < 2.6 or absf(y - 649.) < 2.6))
		or (absf(r - 35.) < 1.7 and absf(y - 589.) < 12.4)
		or (r >= 35. and r <= 44. and absf(absf(y - 589.) - 11.) < 1.25)
	)


func _trip(at: Vector2) -> String:
	if not _mains:
		_dents.append(at)
		queue_redraw()
		return "metal"
	var world := _front_inverse * Vector3(at.x, at.y, 1.)
	var q := _hood_inverse * (Vector2(world.x, world.y) / world.z)
	var side := 0 if q.x < 378.5 else (1 if q.x > 471.5 else -1)
	if side >= 0 and not wings[side]:
		return "metal"
	if side < 0:
		_dead |= 1 << 4
		_scars[4] = at
		marquee_power = 0.
	else:
		wings[side] = 0.
		_dents.append(at)
	sign_hits.append(Vector3(at.x, at.y, _clock))
	var slot := roundi((q.x - 425.) / 31.)
	var x := 425. + slot * 31.
	if absi(slot) <= 3 and absf(q.x - x) < 12. and absf(q.y - 452.) < 12.:
		_loose.append(Vector3(slot, x, _clock))
		_stone.set_shader_parameter("hinge_" + str(side + 1), Vector2(x, _clock))
	queue_redraw()
	return "neon"


func strike(at: Vector2) -> String:
	if Geometry2D.is_point_in_polygon(at, _brass) and _moving_brass(at):
		return "metal"
	for i in _fixtures.size():
		if not Geometry2D.is_point_in_polygon(at, _fixtures[i]):
			continue
		if _dead & (1 << i):
			return "glass" if i >= FIRST_PANE else "metal"
		if i == 4:
			return _trip(at)
		_dead |= 1 << i
		_scars[i] = at
		if i < 4 and _mains:
			blade_power -= .25
		queue_redraw()
		if i >= FIRST_PANE:
			return "glass"
		return "lamp" if i >= FIRST_SHADE else "neon"
	if Geometry2D.is_point_in_polygon(at, _brass):
		return "metal"
	for panel in _panels:
		if Geometry2D.is_point_in_polygon(at, panel):
			_dents.append(at)
			queue_redraw()
			return "metal"
	return ""


func _paint_plane() -> void:
	_wall()
	_lobby()
	_return_wall()
	_flush()
	for i in _scars.size():
		if _dead & (1 << i):
			var pos := _scars[i]
			if i >= FIRST_SHADE:
				for k in 9:
					var v := Vector2.from_angle(k * .69 + i) * (.89 + .24 * sin(k * 8.))
					var elbow := pos + v * 8.
					draw_line(pos, elbow, Color("b1e2ffcf"), .57, true)
					draw_line(
						elbow,
						elbow + v.rotated(.55 * sin(2.6 * k)) * 7.,
						Color("d3e9ffd6"),
						.48,
						true
					)
			for k in 6:
				var v := Vector2.from_angle(k * 1.047 + i) * (.82 + .26 * sin(k))
				draw_line(pos, pos + v * 6., Color("130f1f"), 1.3, true)
				draw_line(pos + v * 4., pos + v * 7., Color("ffcc9a77"), .58, true)
			draw_circle(pos, 2.85, Color("090919"), true, -1, true)
	for pos in _dents:
		# A bright crater in the paint, ringed by a dark bruise.
		draw_circle(pos, 1.45, Color("0b0915"), true, -1, true)
		draw_arc(pos, 1.35, -2.4, .3, 7, Color("b9a2a8"), .55, true)


func _letter(ch: String, x: float, y: float, on: bool) -> void:
	var hi := "fffbd5" if on else "bea378"
	var lo := "ffbb5d" if on else "543d50"
	for shape in LETTERS[ch]:
		var a: Array = []
		for i in range(0, shape.size(), 2):
			a.append(x + shape[i])
			a.append(y + shape[i + 1])
		var shadow := a.duplicate()
		for i in range(0, shadow.size(), 2):
			shadow[i] += 1.45
			shadow[i + 1] += 1.57
		g("080721", "74351e" if on else "110c21", shadow)
		for i in range(0, shadow.size(), 2):
			shadow[i] -= 1.1
			shadow[i + 1] -= .69
		g("ffe690" if on else "796455", "934328" if on else "413144", shadow)
		g(hi, lo, a)
	for k in FEET[ch]:
		box(lo, x + k - 3., y + 8., 6., 1.16)
	for k in HEADS[ch]:
		box(hi, x + k - 3., y - 9.1, 6., 1.14)


func _lobby_masonry() -> void:
	var x := 0.
	var w := P.WIDTH
	_flush()
	g("291730", "72404e", [x, 434, x + w, 434, x + w, 670, x, 670])
	_submit(DRESSED)
	g("060825c4", "07091c02", [x, 434, x + w, 434, x + w, 491, x, 491])
	for j in 11:
		var y := 440. + j * 20.
		box("190c2297", x, y, w, 1.7)
		box("ba71634e", x, y + 1.7, w, .75)
		for i in 18:
			box("260e264a", x + i * 49.5 + j % 2 * 21, y + 1, 1., 19.)
	box("271831", x, 614, w, 56)
	box("60384c", x, 616, w, 3)
	box("b47274", x, 618, w, 1)
	box("191429", x, 662, w, 8)
	box("653b49", x, 661, w, 2)
	for i in 12:
		var b := x + i * w / 12.
		box("0f0922", b + 1., 619, 1., 42)
		box("57374b", b + 2., 620, .8, 41)


func _lobby() -> void:
	_lobby_masonry()
	for x in SALONS:
		_salon(x)
	# Heavy stone piers and glazed tiles frame the recessed porte cochere.
	for x in [28., 178., 294., 606., 742., 859.]:
		g("261331", "694057", [x - 25, 435, x + 24, 435, x + 24, 661, x - 25, 661], 0)
		box("1a112c", x + 18, 435, 6, 230)
		box("905f63", x - 22, 435, 2, 230)
		g("2b1d33", "57314a", [x - 17, 445, x + 16, 445, x + 16, 620, x - 17, 620], 0)
		box("183148", x - 25, 444, 49, 15)
		box("709097", x - 25, 444, 49, 1.5)
		box("c68f68", x - 26, 457, 52, 2)
		box("281428", x - 22, 611, 44, 52)
		box("4b3549", x - 20, 614, 39, 45)
		box("674152", x - 24, 660, 48, 5)
		for h in [465., 600., 614., 660.]:
			box("c28667", x - 22, h, 44, 1.)
	# The stone piers have a dark fluted recess at the foot of each fan.
	for x in [178., 742.]:
		g("170e25", "472739", [x - 15, 463, x + 15, 463, x + 12, 611, x - 12, 611])
		for j in range(-2, 3):
			var h := 78. - 9. * absf(j)
			box("4f2d44", x + j * 5. - 2., 606. - h, 4., h)
			box("8e5355", x + j * 5. - 2., 606. - h, 1., h)
			box("be7153", x + j * 5. - 2., 601., 4., 2.)
		p("803f3d", [x - 4, 510, x, 472, x + 4, 510, x, 524])
		p("ffad59", [x, 488, x, 520, x - 2., 510])
		for d in DIRS:
			l("9c604a", [x + 11 * d, 466, x + 11 * d, 512, x + 4 * d, 527], 1.6)
	# Edge sconces are set into the masonry outside the canopy.
	for i in [0, 3]:
		_lantern(LAMPS[i], i)
	# Deep shadow behind the portico. The fan lights pick out the
	# revolving brass door and the marble wall inside.
	g("140c23", "87454a", [201, 466, 655, 466, 655, 662, 201, 662])
	g("5b304600", "ff9b4289", [220, 481, 660, 481, 638, 630, 266, 614])
	g("15102aab", "37263813", [201, 472, 279, 488, 241, 661, 201, 661], 0)
	for x in [216., 311., 578., 637.]:
		box("301b2c", x, 494, 2., 166)
		box("c885665f", x + 2., 500, 1.5, 157)
		box("281627", x + 12., 500, 1.3, 154)
		for y in [504., 580., 608., 653.]:
			box("492336", x + 2., y, 10., 2.)
			box("b87355", x + 3., y + 2, 9., .8)
	for i in 4:
		box("ffd58d35", 252. + i * 2.2, 500., 1., 110.)
		box("ffab5c33", 623. + i * 2.2, 495., .75, 72.)
	# Enamel columns, dark reveal and the pool along the brass threshold.
	g("190f27", "723647", [337, 508, 565, 508, 565, 658, 337, 658])
	g("451932", "ff9d48", [345, 512, 552, 512, 566, 658, 333, 658])
	for side in DIRS:
		var a: float = 450. + side * 101.
		g("693039", "2f1529", [a - 9, 506, a + 9, 506, a + 10, 660, a - 10, 660], 0)
		box("bb6140", a - 7, 508, 2., 147.)
		box("ec9455", a + 7, 536, 1., 121.)
		box("321326", a - 13, 644, 26., 18.)
		box("fba351", a - 13, 644, 26., 1.7)
		box("311629", a - 12, 504, 24., 22.)
		box("db7b36", a - 11, 524, 22., 2.2)
	g("1d0e1ed8", "48162200", [328, 501, 573, 501, 568, 556, 332, 556])
	_flush()
	_layout = DRUM
	_foyer()
	_flush()
	_layout = Transform2D.IDENTITY
	for d in DIRS:
		var x: float = 450. + d * 156
		_lantern(x, 1 if d < 0 else 2)
		_palm(450. + d * 174., 666.)
	_flush()
	_layout = HOOD
	_marquee()
	_flush()
	_layout = Transform2D.IDENTITY


# A gramophone silhouetted in the river salon and a reading lamp at the
# near corner. None of these street-level lights are upstairs clue props.
func _phonograph(x: float) -> void:
	# Mahogany cabinet, turntable and a record on the felt.
	g("3c1227", "210f21", [x - 24, 574, x + 17, 574, x + 17, 596, x - 24, 596])
	box("792732", x - 21, 578, 34., 11.)
	for i in 9:
		box("2a1025", x - 19 + i * 3.7, 578, 2.1, 11.)
	l("d77a39", [x - 24, 574, x + 19, 574], 1.35)
	box("240e26", x - 22, 571, 28, 3.)
	box("ab5636", x - 19, 571, 23, 1.1)
	box("160f23", x - 9., 569, 2., 3.)
	l("231028", [x + 14, 573, x + 14, 559, x + 10, 556, x + 10, 551], 3.8)
	l("c27338", [x + 15.6, 570, x + 15.6, 558, x + 11.6, 554, x + 11.6, 550], .87)
	l("421428", [x + 14, 564, x + 7, 561, x - 3, 567, x - 3, 570], 1.6)
	# Flared copper horn and rolled scalloped lip.
	g("522030", "e26e29", [x - 13, 531, x + 12, 546, x + 13, 558, x - 3, 554, x - 17, 562], 0)
	p("ffb247", [x - 11, 538, x + 11, 547, x + 11, 549, x - 12, 541])
	p("872832", [x - 17, 550, x + 10, 552, x + 7, 554, x - 15, 557])
	p(
		"532337",
		[
			x - 20,
			530,
			x - 11,
			532,
			x - 7,
			538,
			x - 6,
			548,
			x - 10,
			557,
			x - 16,
			562,
			x - 22,
			558,
			x - 25,
			550,
			x - 25,
			538
		]
	)
	g(
		"1e1026",
		"963029",
		[
			x - 20,
			532,
			x - 12,
			534,
			x - 9,
			542,
			x - 9,
			549,
			x - 13,
			556,
			x - 18,
			558,
			x - 23,
			553,
			x - 24,
			540
		]
	)
	p("231026", [x - 14, 539, x - 11, 542, x - 11, 549, x - 15, 554, x - 19, 553, x - 18, 542])
	l(
		"ffcc6c",
		[x - 23, 533, x - 20, 530, x - 11, 532, x - 7, 538, x - 6, 548, x - 10, 557, x - 16, 562],
		1.24
	)
	l("dc8c41", [x - 22, 558, x - 25, 550, x - 25, 538], .82)


func _library(x: float) -> void:
	for shelf in 4:
		var y := 538. + 13. * shelf
		box("31132b", x - 28., y - 12., 19., 12.)
		box("7c3430", x - 27., y - 1., 19., 1.8)
		for j in 4:
			var a := x - 26. + j * 4.
			var h := 7. + 3. * sin(j * 1.82 + shelf * .71)
			box("65313c" if j % 2 == 1 else "952938", a, y - h, 3., h - .85)
			box("d97639", a, y - h + 1.6, 3., .7)
	# A stack of folios by the fluted silk shade.
	for i in 3:
		var y := 589. - 3.7 * i
		var a := x - 26. + i * 2.4
		box("42102b", a, y, 14., 4.)
		box("d18a54", a + .4, y + .72, 12., 2.5)
	box("6a2832", x - 11., 590., 22., 3.)
	box("270f23", x - 1.9, 553., 3.8, 38.)
	box("ce6835", x - .8, 557., 1.23, 32.)
	p("812933", [x, 574, x + 4, 580, x + 3, 588, x, 590, x - 4, 586, x - 5, 579])
	p("fff1ad", [x - 3, 579, x - 1, 577, x - 1, 582, x - 2, 584])
	var lit := _active(FIRST_SHADE)
	g(
		"fffbc7" if lit else "965249",
		"ff9b29" if lit else "5c2236",
		[x - 9, 540, x + 9, 540, x + 17, 561, x - 16, 561]
	)
	for i in range(-2, 3):
		var a := x + i * 5.2
		p(
			"fff8bb" if lit else "703741",
			[x + i * 3.25 - 1., 541, x + i * 3.25 + 1., 541, a + 2., 560, a - 2., 560]
		)
		box("6b2631", a + .5, 561., .68, 3.)
	box("b85433", x - 16, 560.5, 33., 1.5)
	box("602031", x - 1., 537., 2., 3.)
	l("6d2735", [x + 9, 561, x + 9, 568], .53)
	p("6a2232", [x + 9, 567, x + 11, 571, x + 7, 571])
	if lit:
		glow(V(x, 552), 49., "ffb53781")
		g("ffdb7320", "ffe57280", [x - 10, 561, x + 11, 561, x + 23, 592, x - 24, 592])
	else:
		box("111139b0", x - 39, 498, 78, 106)


func _arrangement(x: float) -> void:
	# A spray of lilies in a tall cut-glass vase.
	for i in 8:
		var a := x + 19. * sin(i * 1.74)
		var y := 549. + i * 2.8 + 6. * cos(i * 2.71)
		var stem := V(a - x, y - 581.)
		var n := stem.orthogonal().normalized()
		var mid := V(x, 581.) + stem * .53 + n * (i % 2 * 3. - 1.5)
		l("241634", [x, 581, mid.x, mid.y, a, y], 1.05)
		for j in DIRS:
			var leaf := mid + V(j * 8., -6.)
			var flank := V(1.2, j * 1.6)
			fill_shape(
				PackedVector2Array([mid, leaf + flank, leaf + V(j * 4., -4.), leaf - flank]),
				Color("222138")
			)
		var shade := "8c192e" if i % 3 else "d53432"
		p(
			shade,
			[
				a - 5,
				y - 3,
				a - 1,
				y - 2,
				a + 3,
				y - 6,
				a + 5,
				y - 4,
				a + 3,
				y + 1,
				a,
				y + 2,
				a - 3,
				y + 1
			]
		)
		p("ffae54", [a - 3, y - 4, a, y - 2, a + 1, y + 1])
	g(
		"462535",
		"171129",
		[x - 9, 572, x + 8, 572, x + 10, 579, x + 6, 592, x - 6, 592, x - 10, 579],
		0
	)
	p("df7d3a", [x - 5, 574, x - 2, 574, x - 3, 588])
	l("fdaf54", [x - 9, 573, x + 8, 573], 1.4)
	l("a4473a", [x - 6, 590, x + 6, 590], 1.8)


func _salon(x: float) -> void:
	_opening(x, 495.)
	box("140c21", x - 41, 495, 83, 112)
	g("451726", "812431", [x - 39, 497, x + 39, 497, x + 39, 605, x - 39, 605])
	g("ba4526", "ffbd58", [x - 36, 507, x + 35, 507, x + 35, 598, x - 36, 598])
	g("ffb14d14", "ffdc6fcf", [x - 14, 519, x + 11, 519, x + 26, 588, x - 23, 588])
	# Picture frame and oak dado beyond the salon curtains.
	for d in DIRS:
		l("ab4926", [x + 15 * d, 531, x + 26 * d, 531, x + 26 * d, 577, x + 13 * d, 577], 1.5)
		box("ae40274d", x + 14 * d, 531, 2., 46.)
	box("9f452d", x - 32, 580, 64, 4.)
	# Portiere with a cinched waist, gold braid and tassel.
	for d in DIRS:
		var a: float = x + 38 * d
		var b: float = x + 17 * d
		var waist: float = x + 29 * d
		g("331327", "a32130", [a, 498, b, 498, waist, 559, x + 12 * d, 602, a, 603], 0)
		p("38122a", [a, 498, b + 9 * d, 498, waist + 4 * d, 559, x + 21 * d, 601, a, 603])
		p("ce5934", [b, 498, b + 4 * d, 498, waist, 559])
		p("9c2833", [waist, 559, x + 24 * d, 602, x + 16 * d, 601])
		l("ffac62", [b, 498, waist, 559, x + 14 * d, 598], 1.1)
		l("e48642", [a, 555, waist, 558, waist + d * 2, 569], 1.4)
		p("ffbd55", [waist + d * 2, 567, waist + d * 4, 573, waist, 573])
		p("180f29ac", [a, 498, a - 5 * d, 499, a - 4 * d, 600, a, 600])
	if x > 760.:
		_library(x)
	elif x < 180.:
		_phonograph(x)
	else:
		_arrangement(x + 2.)
	# Fluted transom carries the hotel's fan in each window.
	box("291429", x - 39, 497, 78, 25.)
	g("8f3326", "fc9141", [x - 32, 499, x + 32, 499, x + 32, 521, x - 32, 521])
	for i in range(-3, 4):
		var a := x + i * 9.
		box("542032", a - 3.9, 500., 7.6, 20.)
		box("da7242", a - 3.9, 500., .87, 16.)
	g("301025", "572538", [x - 17, 500, x + 17, 500, x + 25, 521, x - 25, 521])
	_shell(x, 521., 1.08, _mains)
	box("241227", x - 42, 521, 84, 4)
	box("ad6039", x - 42, 525, 84, 1.3)
	box("2b1029", x - 39, 592, 78, 10.)
	box("ffc55d", x - 39, 592, 78, 1.)
	box("20102a", x - 42, 601, 84, 8)
	box("ad6962", x - 44, 605, 88, 2)
	_flush()
	p("fff9b81f", [x + 30, 511, x + 36, 501, x + 37, 542, x + 7, 600, x - 14, 600])
	p("9bd7ff19", [x + 28, 501, x + 34, 501, x - 21, 600, x - 26, 600])
	_submit(9)


func _lantern(x: float, i: int) -> void:
	var on := _active(i)
	var y := 547.
	var k := 1.22 if i in [1, 2] else .74
	if on:
		g("ff8d338a", "ffc46500", [x - 6, 548, x + 6, 548, x + 27, 654, x - 25, 654])
		g("ffc36702", "ff8b5498", [x - 15, 474, x + 16, 474, x + 6, 547, x - 6, 547])
		glow(V(x, y), 87. * k, "ff702356", 1.4)
		glow(V(x - 4, y - 3), 56. * k, "ff9e283c", 1.4)
	g("120c21", "452333", [x - 6, 523, x + 7, 523, x + 5, 568, x - 6, 568])
	p(
		INK,
		[
			x - 16 * k,
			y - 12 * k,
			x,
			y - 24 * k,
			x + 16 * k,
			y - 12 * k,
			x + 12 * k,
			y - 10 * k,
			x + 6 * k,
			y + 14 * k,
			x,
			y + 26 * k,
			x - 6 * k,
			y + 14 * k,
			x - 12 * k,
			y - 10 * k
		]
	)
	p("9e573b", [x - 14 * k, y - 12 * k, x, y - 23 * k, x + 13 * k, y - 12 * k])
	p("3a1520", [x, y - 21 * k, x + 13 * k, y - 12 * k, x - 5 * k, y - 12 * k])
	g(
		"ffa42f" if on else "623141",
		"ffe27a" if on else "291434",
		[
			x - 10 * k,
			y - 10 * k,
			x + 10 * k,
			y - 10 * k,
			x + 4.5 * k,
			y + 11 * k,
			x - 4.5 * k,
			y + 11 * k
		]
	)
	if on:
		p(
			"fffdd8",
			[
				x - 4 * k,
				y - 10 * k,
				x + 6 * k,
				y - 10 * k,
				x + 1 * k,
				y + 11 * k,
				x - 2 * k,
				y + 11 * k
			]
		)
		glow(V(x, y), 29. * k, "ff9b31a9")
		glow(V(x, y), 14. * k, "fff8a6a7")
	l("9d4843", [x - 6 * k, y - 11 * k, x - 3 * k, y + 12 * k], 1.3 * k)
	l("9d4843", [x + 7 * k, y - 11 * k, x + 4 * k, y + 12 * k], 1.1 * k)
	for yy in [-12., 11.]:
		var span := 15. if yy < 0. else 7.
		box("2c1429", x - span * k, y + yy * k, 2 * span * k, 2.7)
		box("c47743", x - span * k, y + yy * k, 2 * span * k, .9)
	box("25102a", x - 1.6, y - 29. * k, 3.2, 10 * k)
	box("d38c47", x - 1., y - 29 * k, 1., 5.)
	# Socket, brass finials and a narrow bracket, lit from the inside.
	p(
		"221124",
		[x - 6 * k, y + 15 * k, x + 6 * k, y + 15 * k, x + 3 * k, y + 21 * k, x - 3 * k, y + 21 * k]
	)
	for d in DIRS:
		l(
			"211127",
			[
				x + 11 * d * k,
				y + 20 * k,
				x + 13 * d * k,
				y + 24 * k,
				x + 9 * d * k,
				y + 27 * k,
				x,
				y + 26 * k
			],
			2.1 * k
		)
		l("ce703d", [x + 10 * d * k, y + 26 * k, x + 3 * d * k, y + 25 * k], .84 * k)
		l("261029", [x + d * 8 * k, y - 20 * k, x + d * 2 * k, y - 14 * k], 1.5 * k)
	p("ef8e39", [x - 4 * k, y + 16 * k, x - .4 * k, y + 16 * k, x - 1 * k, y + 24 * k])
	l("ffc05a", [x - 12 * k, y - 14 * k, x, y - 15 * k, x + 11 * k, y - 14 * k], 1.1 * k)
	box("1e1028", x - 4 * k, y - 27 * k, 8 * k, 3 * k)
	box("be7543", x - 4 * k, y - 27 * k, 7 * k, .83 * k)
	p("1e1027", [x - 3 * k, y - 28 * k, x, y - 34 * k, x + 3 * k, y - 28 * k])
	if on:
		l("fff9b2", [x - 9 * k, y - 11 * k, x - 6 * k, y - 11 * k], 1.48 * k)


# The chandelier hangs in the stairwell beyond the revolving glass. Its
# deepest tier is longer in the centre. A few bright cuts carry at 1×.
func _crystal(x: float) -> void:
	box("281429", x - 1., 510., 2., 22.)
	for i in 3:
		var y := 529. + i * 10.4
		var w := 21. - 6. * i
		box("632434", x - w - 2., y, w * 2. + 4., 4.)
		box("f2a955", x - w - 2., y, w * 2. + 4., .84)
		g("ff9a31", "fff8b0", [x - w, y + 3, x + w, y + 3, x + w - 2, y + 12, x - w + 2, y + 12])
		for j in range(-4 + i, 5 - i):
			var a := x + j * w / (4 - i) * .91
			var foot := y + 9. + absf(cos(float(j) * 1.2)) * 4.
			p(
				"f99535",
				[a - 1.8, y + 3, a + 1.8, y + 3, a + .93, foot, a, foot + 2, a - 1.84, foot - 2]
			)
			p(
				"fffad4",
				[
					a - 1.6,
					y + 3.8,
					a + 1.1,
					y + 4,
					a + .68,
					foot - .72,
					a,
					foot + 1,
					a - 1.43,
					foot - 1
				]
			)
	p("fff9be", [x - 4, 562, x + 4, 562, x, 572])
	if _mains:
		glow(V(x, 546), 53., "ffab2687")
		glow(V(x, 550), 19., "fff6b258")


func _foyer() -> void:
	g("452037", "df662f", [334, 506, 566, 506, 566, 661, 334, 661])
	# Receding ceiling, inner edge of the mezzanine, walnut and lit spandrels.
	p("4f1c25", [398, 512, 527, 512, 508, 530, 428, 530])
	for x in [347., 366., 433., 445., 507., 523., 548.]:
		g("77242b", "fa9738", [x, 521, x + 9, 519, x + 9, 637, x, 637], 0)
		box("542134", x + 6., 522, 2., 111.)
		box("e78e3b", x + 7., 524, 1., 106.)
		box("521425", x - 2., 530, 12., 5.)
		box("d4914a", x - 1., 530, 10., 1.)
	p("47162d", [453, 517, 508, 517, 504, 633, 453, 633])
	g("4f1929", "ffaf49", [457, 526, 501, 526, 501, 620, 457, 620])
	g("b44425", "ffc351", [504, 538, 549, 525, 549, 627, 504, 627], 0)
	for i in 7:
		var x := 502. + i * 7.
		box("ffc877", x, 538., 2., 79.)
		box("803433", x + 2., 538., 1.6, 79.)
	# Broad marble treads rise from right to left. The light that spills
	# through the stairwell cuts across them and falls into the street.
	for i in 10:
		var y := 587. + 4.6 * i
		var x := 480. - 3.5 * i
		var w := 57. + i * 4.
		box("8c3f30", x, y, w, 4.8)
		box("e88240", x, y + .6, w, 1.3)
		p("9f2330", [x + 8, y, x + 33, y, x + 30, y + 5., x + 5., y + 5.])
		box("f68b36", x + 8, y, 25, .82)
	l("642031", [516, 602, 550, 547], 3.1)
	l("ffd376", [515, 600, 548, 547], 1.13)
	for i in 6:
		box("752631", 520. + i * 5., 596. - i * 8., 2., 37.)
	g("f4792900", "ffd867c4", [456, 550, 501, 555, 536, 634, 403, 634])
	g("ffe085", "c64828", [338, 631, 560, 631, 564, 663, 334, 663])
	# Perspective checkerboard beneath the spindle.
	for row in 4:
		var a := float(row) / 4.
		var b := float(row + 1) / 4.
		var y := 631. + 31. * a * a
		var h := 631. + 31. * b * b
		var old := 15. + a * 8.
		var end := 15. + b * 8.
		for j in range(-5 + row % 2, 5, 2):
			p(
				"83302dba",
				[450 + j * old, y, 450 + (j + 1) * old, y, 450 + (j + 1) * end, h, 450 + j * end, h]
			)
	p("fff19d74", [473, 630, 499, 630, 458, 661, 383, 661])
	# Reception desk, reading lamp, service bell and wall of brass keys.
	g("502035", "af4333", [366, 521, 436, 515, 436, 600, 366, 600], 0)
	for i in 6:
		for j in 5:
			var a := 370. + i * 11.
			var b := 538. + j * 9.
			box("461228", a, b, 8., 6.)
			box("ed9456", a, b + 6., 8., .9)
			if (i + j * 7) % 5 < 2:
				box("ffc254", a + 2, b + 1., 2.5, 4.)
	p("451334", [349, 583, 441, 580, 441, 635, 349, 637])
	g("9c3731", "4e192a", [353, 592, 436, 590, 436, 627, 353, 629], 0)
	for x in range(355, 435, 10):
		box("bc5341", x, 593, 1.3, 30.)
	for y in [581., 586., 626.]:
		box("ffc474", 349, y, 92, 1.7)
	p("af512c", [414, 581, 417, 576, 421, 574, 425, 576, 428, 581])
	box("ffcc6b", 420, 572, 2., 4.)
	box("ffc179", 417, 576., 5., 1.6)
	box("321526", 390, 563, 3., 18)
	box("f7be6c", 391, 564, 1., 16)
	p("ffad41", [386, 556, 397, 556, 404, 569, 380, 569])
	p("fffbd7", [388, 556, 395, 556, 398, 569, 384, 569])
	box("fff1ac", 380, 568, 24, 1.5)
	if _mains:
		glow(V(393, 568), 25., "ffae4399")
		glow(V(480, 604), 48., "ffb32a6a")
	_crystal(476.)
	# A short faceted curve carries reflections around the bent glass.
	for i in 16:
		var x := 336. + i * 14.25
		var curve := 1. - pow((x - 450.) / 114., 2.)
		var curve_b := 1. - pow((x + 14.25 - 450.) / 114., 2.)
		var a := 514. - curve * 13.
		var b := 514. - curve_b * 13.
		var c: Color = Color("180e22").lerp(Color("e99032"), .77 * pow(sin(i * .78 + .53), 8.))
		p(c, [x, a, x + 14.3, b, x + 14.3, b + 15, x, a + 15])
		l("6a2d21", [x, a - 2.6, x + 14.3, b - 2.6], 6.)
		l("ffc55d", [x, a - 4.1, x + 14.3, b - 4.1], 1.6)
		l("ef9960", [x, a, x + 14.3, b], 1.45)
		l("8b5432", [x, a + 11, x + 14.3, b + 11], 1.2)
		l("ffcb74", [x, a + 13, x + 14.3, b + 13], 1.25)
		if i in [1, 5, 10, 13]:
			box("ffb83a", x + 1, a + 2., 2.6, 8.)
			box("f9edac", x + 3, a + 4., 1.1, 5.)
		l("2b1a2e", [x, a + 15, x + 14.3, b + 15], 3.7)
	for d in DIRS:
		for i in 4:
			var dx: float = d * (48. + 21. * i)
			var x: float = 450. + dx
			var h := 517. + .0009 * dx * dx
			var bottom := 661. - absf(dx) * .06
			box("100b1e", x - 4, h, 8, bottom - h)
			box("a35133", x - 1., h, 1.8, bottom - h)
			box("ffbc6c", x - 2.5, h + 5, 1., bottom - h - 8)
			if i < 3:
				p("ffd7633c", [x, h + 2, x + 19 * d, h + 4, x + 19 * d, h + 25, x, bottom - 28])
				l("a54a2e", [x, bottom - 12, x + 19 * d, bottom - 14], 4.)
		for i in 3:
			var mullion: float = 450. + d * (51. + i * 21.)
			p(
				"fff0aa42",
				[mullion, 579, mullion + 16 * d, 548, mullion + 16 * d, 555, mullion, 593]
			)
			box("ffe48f", mullion - 1.5, 586. + 14 * sin(i), 1, 8.)
	_flush()
	for wing in 4:
		_turnstile()
		_submit(2 + wing)
	box("11081b", 445, 515, 10, 138)
	box("dd863f", 447, 516, 2, 137)
	box("ffc36f", 451, 515, 1.3, 136)
	for i in 3:
		var j := 7. * i
		box("60303b", 333 - j, 658 + i * 4, 234 + 2 * j, 4)
		box("ffb760", 333 - j, 658 + i * 4, 234 + 2 * j, 1.8)
		box("ffe8af", 413 - j, 658 + i * 4, 72 + 2 * j, .9)
	if _mains:
		glow(V(466, 638), 86., "ffb22b35", .81)
		glow(V(476, 655), 111., "ffee8241", .26)
	g("f54019", "721429", [402, 658, 498, 658, 520, 670, 380, 670])
	for d in DIRS:
		l("f49e38", [450 + d * 45., 658, 450 + d * 65., 670], 2.)
	for j in 3:
		var h := 661. + 4. * j
		var w := 54. + 7. * j
		box("61192d97", 450. - w, h, w * 2., 1.1)


# Paint in a half-open pose. The vertex shader rotates all four leaves
# around the centre post with the same sine and cosine used for picking.
func _turnstile() -> void:
	g("5f30418a", "eeab502d", [450, 519, 494, 519, 494, 650, 450, 650], 0)
	p("fff3a943", [451, 526, 493, 537, 493, 558, 451, 543])
	p("e3ecff4a", [453, 570, 485, 522, 490, 522, 453, 603])
	p("ffe5be84", [455, 610, 492, 549, 492, 556, 455, 616])
	box("28102a", 492, 518, 4.1, 135.)
	box("e38f48", 492, 519, 1.7, 130.)
	box("fff5ac", 492, 526, .78, 48.)
	for y in [519., 649.]:
		box("351626", 450, y - 2.4, 46., 5.2)
		box("ce743c", 450, y - 1.6, 45., 1.45)
		box("ffef94", 450, y - 2.4, 43., .9)
	for y in [578., 600.]:
		box("582734", 485, y - 1.25, 9, 2.5)
		box("f9ca83", 485, y - 1.25, 9, .86)
	box("341b26", 483.3, 576.6, 3.4, 24.6)
	box("fff6ae", 484.7, 577., 1.1, 24.)
	box("cf8445", 483.6, 590., 2., 8.)
	p("8e283979", [450, 652, 496, 652, 492, 661, 459, 661])


func _palm(x: float, b: float) -> void:
	p("0d0c21a0", [x - 20, b - 2, x + 15, b - 3, x + 48, b + 4, x - 23, b + 4])
	_flush()
	for i in 19:
		var y := b - 50.
		var angle := sin(i * 1.61 + x) * 1.42
		var h := 24. + 18. * absf(cos(i * .89 - x))
		var w := h * sin(angle)
		var a := h * cos(angle)
		var root := V(x, y)
		var mid := root + V(w * .46, -a * .72)
		var end := root + V(w, -a + absf(w) * .22)
		var tip := end + V(w * .15, h * .17)
		var tint: Color = Color("08132b").lerp(Color("294157"), .83 * absf(sin(i)))
		var across := (root - end).orthogonal().normalized() * 3.1
		fill_shape(PackedVector2Array([root, mid + across, end, mid - across]), tint)
		fill_shape(PackedVector2Array([end, end + V(-signf(w) * 3.2, 1.), tip]), tint)
		for j in range(1, 5):
			var vein := mid.lerp(end, j * .18)
			var length := absf(w) * .17 + 3. - j
			fill_shape(
				PackedVector2Array(
					[vein, vein + V(signf(w) * 2.5, 1.), vein + V(signf(w) * 4., length)]
				),
				tint
			)
		l("111528", [x, y, mid.x, mid.y, end.x, end.y], 1.4)
		if i % 3 == 0:
			l("ec965f", [mid.x, mid.y - 1, end.x, end.y], .88)
	_submit(8)
	p(
		"0e0b1f",
		[
			x - 23,
			b - 51,
			x + 23,
			b - 51,
			x + 21,
			b - 44,
			x + 13,
			b - 10,
			x + 16,
			b,
			x - 16,
			b,
			x - 13,
			b - 10,
			x - 21,
			b - 44
		]
	)
	g("282238", "13213a", [x - 18, b - 44, x + 17, b - 44, x + 10, b - 8, x - 11, b - 8], 0)
	p("ae5942", [x - 19, b - 43, x - 16, b - 44, x - 11, b - 11, x - 13, b - 8])
	p("ffe07a", [x + 20, b - 45, x + 17, b - 44, x + 12, b - 17, x + 14, b - 24])
	box("ac663c", x - 22, b - 51, 44, 2)
	box("f1ae6d", x - 23, b - 52, 46, 1.)
	box("914734", x - 14, b - 8, 28, 1.6)
	g("091126", "2d2948", [x - 14, b - 8, x + 14, b - 8, x + 19, b, x - 19, b], 0)
	for j in 5:
		var k := -15. + j * 6.8
		l("dc845a73", [x + k, b - 41, x + k * .62, b - 10], .87)
	p("e985484a", [x + 8, b - 43, x + 14, b - 43, x + 9, b - 9, x + 6, b - 9])
	l("a75c3d", [x - 16, b - 4, x + 15, b - 4], 1.2)
	l("fab664", [x + 6, b - 6, x + 12, b - 6], 1.)
	l("432330", [x - 23, b - 47, x, b - 46, x + 24, b - 47], 2.6)
	l("ec8d43", [x - 23, b - 47, x, b - 46, x + 24, b - 47], .75)
	_flush()
	# Arching fronds are formed from individual curved, tapered blades.
	for i in 9:
		var d := -1. if i % 2 else 1.
		var root := V(x, b - 49.)
		var spread := d * (34. - i * 3.3)
		var crown := root + V(spread * .53, -21. - i * 3.45)
		var tip := root + V(spread, -6. - i * 4.6)
		var spine := root
		for j in range(1, 8):
			var f := j / 7.
			var pos := root.lerp(crown, f).lerp(crown.lerp(tip, f), f)
			var bend := (pos - spine).orthogonal().normalized()
			var edge := bend * (1.1 + 2.2 * sin(PI * f))
			var sheen := "815337" if i % 3 == 0 else "343247"
			fill_shape(PackedVector2Array([spine, pos + edge, pos - edge]), Color("0e1125"))
			fill_shape(PackedVector2Array([spine, pos + edge, pos]), Color(sheen))
			l("222035", [spine.x, spine.y, pos.x, pos.y], 1.94)
			if j == 4 or j == 5:
				l("f9b25a", [spine.x, spine.y - 1.1, pos.x, pos.y - 1.1], .76)
			spine = pos
	_submit(8)


# Scalloped glass fan in a bronze setting, repeated at the main entrance,
# the awning and in the smaller salons. Use broad facets at street scale.
func _shell(x: float, y: float, r: float, on: bool) -> void:
	for i in range(-3, 4):
		var a := i * .34
		var ca := V(sin(a - .157), -cos(a - .157))
		var cb := V(sin(a + .157), -cos(a + .157))
		var mid := V(sin(a), -cos(a))
		var u := V(x, y) + mid * 1.95 * r
		var rim := 15.9 * r
		var tip := u + mid * rim
		var lft := u + ca * rim * .86
		var rgt := u + cb * rim * .86
		var tint := Color("ffc668" if on else "92583c")
		fill_shape(PackedVector2Array([u, lft, tip]), tint)
		fill_shape(PackedVector2Array([u, rgt, tip]), Color("cd7940" if on else "492437"))
		if on:
			fill_shape(PackedVector2Array([tip, lft, tip.lerp(u, .45)]), Color("ffef99"))
	p("402336", [x - 5 * r, y, x, y - 6 * r, x + 5 * r, y])
	p("ffe699" if on else "8a453b", [x - 3 * r, y, x, y - 4 * r, x + 3 * r, y])


func _branch(x: float) -> bool:
	return _active(4) and (wings.x > 0. if x < 378.5 else (wings.y > 0. if x > 471.5 else true))


func _marquee() -> void:
	var on := _active(4)
	p("070922", SIGN)
	p("192438", [205, 452, 257, 435, 257, 469, 205, 480])
	g("0b2543", "070819", [257, 435, 594, 435, 594, 469, 257, 469])
	p("0d1128", [594, 435, 687, 453, 687, 481, 594, 469])
	# The inlaid enamel face catches the scalloped tops of the
	# nearest globes and the narrow ribs of the copper backing.
	for i in 32:
		var x := 262.75 + i * 10.5
		if _branch(x):
			g("f2914600", "ffc57393", [x - 1., 455., x + 1., 455., x + 6., 468., x - 6., 468.])
	# Gilded raised ribs on the sloping end pieces of the awning.
	for d in DIRS:
		var start := 257. if d < 0. else 594.
		for i in 6 if d < 0. else 10:
			var x: float = start + d * i * 9.5
			var y := i * (2.9 if d < 0. else 1.74)
			var bottom := 469. + i * (1.92 if d < 0. else 1.28)
			box("1d3953", x - 2, 436. + y, 4., bottom - y - 436.)
			box("98604f", x - 1, 436. + y, 1.4, bottom - y - 436.)
			p("cb7644", [x - 2, 445 + y, x, 441 + y, x + 2, 445 + y, x, 452 + y])
	for a in [[205, 452, 257, 435, 594, 435, 687, 453], [205, 480, 257, 469, 594, 469, 687, 481]]:
		l("100f27", a, 8.)
		l("7d4a32", a, 4.)
		l("f4c170", a, 1.65)
	# Reflected blue sky traverses the enamel behind raised gold lettering.
	p("a5e0ed1e", [258, 437, 304, 437, 265, 467, 258, 467])
	p("6d97b124", [508, 437, 590, 437, 553, 467, 458, 467])
	p("abf4f718", [593, 437, 593, 447, 564, 467, 558, 467])
	for x in [312., 539.]:
		box("653539", x, 437, 1.6, 29.)
		box("d9a15f", x, 447, 1., 10.)
		p("e69b58", [x - 1.8, 452, x + .45, 449, x + 3, 452, x + .45, 455])
	for y in [439., 465.]:
		box("764537", 260., y, 330., 1.2)
	l("fff7ac", [208, 452, 257, 435, 347, 435], 1.42)
	l("ffcb76", [264, 437, 270, 437, 274, 433, 299, 433, 303, 437, 309, 437], 1.)
	l("ffcb76", [542, 437, 548, 437, 552, 433, 577, 433, 581, 437, 587, 437], 1.)
	_flush()
	for i in 7:
		var x := 425. + (i - 3) * 31.
		var band := 6
		for hit in _loose:
			if hit.x == i - 3:
				_submit(6)
				band = 14 if i in [2, 3, 4] else (15 if i < 2 else 16)
				for d in DIRS:
					box("85503c", x + d * 7. - 1.4, 443., 2.8, 2.8)
					box("010318", x + d * 7. - 1.2, 443., 2.4, 2.1)
				_flush()
		_letter("MARLOWE"[i], x, 452., _branch(x))
		if band != 6:
			_submit(band)
	for x in [286., 565.]:
		_shell(x, 462., 1.19, _branch(x))
	_submit(6)
	if on:
		glow(V(431, 453), 185., "ff97241d", .22)
		glow(V(450, 512), 243., "ff742440", .45)
	p("33142b", [210, 480, 257, 469, 594, 469, 682, 481, 595, 501, 294, 501])
	for i in 12:
		var a := i / 12.
		var z := (i + 1) / 12.
		var x := 216. + a * 462.
		var e := 216. + z * 462.
		var y := 472. + .18 * maxf(0., absf(x - 438.) - 165.)
		var t := 472. + .18 * maxf(0., absf(e - 438.) - 165.)
		var light := 1. - absf(2. * a - 1.)
		var lit := _branch((x + e) * .5)
		var c1 := Color("bf5422").lerp(Color("ffbe51"), light) if lit else Color("23213b")
		var c2 := Color("ff8123").lerp(Color("fff9b3"), light) if lit else Color("393249")
		g(c1, c2, [x + 2, y, e - 2, t, 295. + 296. * z - 2, 498, 295. + 296. * a + 2, 498])
	# Backlit glazing, radiating brass ribs, and a row of small globes
	# mounted on a dark lip. The ends share the fans’ fused branches.
	l("903225", [243, 486, 648, 486], 2.)
	for span in [[246., 383.], [383., 490.], [490., 644.]]:
		var tint := "ffcc76" if _branch((span[0] + span[1]) * .5) else "68465d"
		l(tint, [span[0], 487, span[1], 487], 1.)
	for d in DIRS:
		for j in 3:
			var x: float = 444. + d * (62. + j * 13.)
			l("933723" if _branch(x) else "150f27", [444., 500., x, 471.], 1.4)
		if _branch(444. + d * 91.):
			l("ffdb84", [444., 499., 444. + d * 91., 471.], .92)
	box("2a162a", 257., 469., 337., 7.)
	box("c0542e", 257., 475., 337., 1.)
	for i in 32:
		var x := 262.75 + i * 10.5
		if _branch(x):
			p("f47626", [x - 3, 472, x, 469, x + 3, 472, x, 476])
			p(
				"fff7be",
				[x - 1.8, 471, x + 1.6, 471, x + 2, 473, x + .9, 474.5, x - 1., 474.5, x - 2, 473]
			)
		else:
			box("594153", x - 1.5, 471, 3, 2.8)
	if on:
		_flush()
		for i in 32:
			var x := 262.75 + i * 10.5
			if not _branch(x):
				continue
			g("fff6aeb2", "ff9d3300", [x - 2, 472, x + 2, 472, x + 6, 485, x - 6, 485])
			p("fffdec", [x - 3.3, 472.2, x, 471.4, x + 3.3, 472.2, x, 473.6])
			if i % 5 == 0:
				p("ffdf92af", [x, 465, x + 1.4, 472, x, 479, x - 1.4, 472])
				p("fffbc3cc", [x - 17, 472, x, 471., x + 17, 472, x, 473.])
		_submit(7)
		for i in 3:
			var x := 425. + (i - 1) * 112.
			if _branch(x):
				glow(V(x, 477), 99., "ff85184c", .42)
				glow(V(x, 472), 93., "ffe29d87", .07)
		glow(V(445, 497), 199., "ff962443", .33)
		glow(V(444, 501), 134., "ffde7473", .087)
