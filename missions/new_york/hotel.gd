extends "res://src/batch/plane.gd"
## The Marlowe. A narrow stepped crown, six storeys of joined suites and
## a lamp-lined porte cochère. All the stone and glass are retained meshes.
## Their cut-outs are shared with each suite in stage coordinates.
const Stone = preload("res://missions/new_york/hotel.gdshader")
const INK := "050919"
const BURNISH := "a37850"
const BRASS := "e4ae65"
const IVORY := "fff4cf"
const LAMPS := [573., 661., 939., 1027.]
const CANOPY := Rect2(680, 665, 240, 35)
const HEIGHT := 52.8
const DIRS := [-1., 1.]
var spills := PackedColorArray()
var blade_power := 1.
var marquee_power := 1.
var _lit := PackedColorArray()
var _dead := 0
var _scars := PackedVector2Array()
var _stone := ShaderMaterial.new()


func _init() -> void:
	_stone.shader = Stone
	material = _stone
	spills.resize(24)
	spills.fill(Color.BLACK)
	_lit.resize(24)
	_scars.resize(5)
	present(0., 0., -400., 63)


func reset() -> void:
	if _dead:
		_dead = 0
		blade_power = 1.
		marquee_power = 1.
		queue_redraw()


func strike(at: Vector2) -> String:
	var index := 4 if CANOPY.has_point(at) else -1
	for i in LAMPS.size():
		if Rect2(LAMPS[i] - 10., 677., 20., 37.).has_point(at):
			index = i
			break
	if index < 0 or _dead & (1 << index):
		return ""
	_dead |= 1 << index
	_scars[index] = at
	if index == 4:
		marquee_power = 0.
	else:
		# The wet street receives one quarter of this reflection per sconce.
		blade_power -= .25
	queue_redraw()
	return "neon"


## Reflect the four entrance lamps from left to right on the avenue.
func dark_lamps() -> int:
	return _dead & 15


func present(t: float, flash: float, sweep: float, power_mask: int) -> void:
	for i in 24:
		_lit[i] = spills[i] if power_mask & (1 << (i / 4)) else Color.BLACK
	_stone.set_shader_parameter("lamps", _lit)
	_stone.set_shader_parameter("hand", sweep)
	_stone.set_shader_parameter("lightning", flash)
	_stone.set_shader_parameter("clock", t)
	_stone.set_shader_parameter("marquee", marquee_power)


func _paint_plane() -> void:
	_roof()
	_wall()
	_lobby()
	for i in _scars.size():
		if _dead & (1 << i):
			_impact(_scars[i], i)


func _impact(at: Vector2, index: int) -> void:
	# Enamel flakes and broken glass show where the sign was punctured.
	for i in 5:
		var dir := Vector2.from_angle(i * TAU * .2 + .45 * sin(index * 3. + i))
		var tip := at + dir * (5. + 4. * sin(at.x + 2. * i))
		var joint := at.lerp(tip, .65) + dir.orthogonal() * .95
		l("392135", [at.x, at.y, joint.x, joint.y, tip.x, tip.y], 1.35)
		l("e5bad6a0", [joint.x, joint.y, tip.x, tip.y], .64)
	p("0b0815", [at.x - 2.4, at.y, at.x, at.y - 2., at.x + 2.4, at.y - .5, at.x + 1., at.y + 2.4, at.x - 2., at.y + 2.])
	l("ad7e78", [at.x + 1., at.y + 2.4, at.x - 2., at.y + 2.], .62)


func _roof() -> void:
	# A luminous mist behind the central spire. Its outline remains crisp.
	glow(V(800, 72), 92., "ffb15535", .91)
	# Setbacks get a lit upper lip and a shaded undercut. At the top a
	# cluster of fluted piers narrows into the central gilded needle.
	for tier in 7:
		var w: float = [244., 219., 180., 151., 109., 79., 53.][tier]
		var y: float = [133., 124., 115., 105., 94., 81., 65.][tier]
		var child: float = [219., 180., 151., 109., 79., 53., 28.][tier]
		g("233249", "050716", [800 - w, y, 800 + w, y, 800 + w, 141, 800 - w, 141])
		box("a78966", 800 - w, y, 2 * w, 1.4)
		box("f8c67c", 801 - w, y, 2 * w - 2, .7)
		for d in DIRS:
			var edge: float = 800 + d * w
			var inner: float = 800 + d * child
			p("080e1c", [inner, y + 2, edge, y + 2, edge, y + 6, inner, y + 12])
			p("030618", [inner, y + 1, inner + d * 7., y + 3, inner + d * 13, 140, inner, 140])
			box("344862", edge - 1.4, y + 2, 2., 140 - y)
			box("687687", edge - 1.4, y, 1., 7.)
			var count := floori((w - child - 5.) / 6.)
			for i in count:
				var x: float = edge - d * (5. + i * 6.)
				g("524137" if tier > 3 else "2c3949", "090b17", [x - 1.6, y + 4, x + 1.6, y + 4, x + 1.6, 140, x - 1.6, 140], 0)
				if tier > 2:
					g("ffd889", "733b27", [x - 1., y + 5, x + 1., y + 5, x + 1., y + 20, x - 1., y + 20])
			p("ffecaa", [edge, y - 1, edge - 2 * d, y - 1, inner, y, edge, y + 1])
			if tier > 2:
				glow(V((edge + inner) * .5, y + 2), 34., "ffad4056", .43)
	# Sharp silver-blue moon rims keep the silhouette legible against the sky.
	for d in DIRS:
		var tip: float = 800 + d * 27.
		p("0c1321", [800, 38, tip, 49, tip, 78, tip + d * 13., 112, 800, 103])
		p("68534a", [800, 37, tip, 48, tip, 50, 800, 42])
		p("ffe3a0", [800, 37, tip, 48, tip, 49, 800, 39])
		for i in 3:
			var x: float = 800. + d * (13. + i * 5.)
			var y: float = 46. + i * 2.
			g("fff2bd", "cd823d", [x - 1.3, y, x + 1.3, y, x + 1.3, 95, x - 1.3, 95])
			box("886540", x - 2., y, 1., 45.)
	# A projecting central shaft with bands of warm stone, pin-lit glass
	# and a sliver of ivory all the way up to the cap.
	p(INK, [784, 95, 788, 41, 793, 35, 793, 30, 799, 25, 801, 25, 807, 30, 807, 35, 812, 41, 816, 95])
	g("fffdd2", "cb8d49", [792, 91, 793, 40, 795, 35, 795, 30, 799, 23, 801, 23, 805, 30, 805, 35, 807, 40, 808, 91])
	for i in range(-2, 3):
		var x := 800. + i * 4.6
		var y := 32. + absf(i) * 6.
		box("56362c" if i % 2 == 0 else "946442", x - 1., y, 2., 60.)
		box(IVORY, x + .7, y, 1.2, 55.)
	l("ffdf82", [794, 31, 800, 26, 806, 31], 1.)
	l("ffdda1", [790, 42, 800, 36, 810, 42], 1.2)
	p("a56a3e", [797, 39, 799.6, 7, 800.4, 7, 803, 39])
	p("ffe19c", [797, 39, 799.6, 7, 800.4, 7, 800, 39])
	l(IVORY, [800, 7, 800, 37], 1.)
	glow(V(800, 43), 59., "ffb93862", 1.)
	glow(V(800, 15), 13., "ffc44572", 2.)
	# Great fan and matching wing ornaments. Relief reads in silhouette
	# even when one of the sky beams passes behind the cornice.
	for d in DIRS:
		_fan(800 + 116 * d, 137, 33, 28, .78)
	_fan(800., 137., 68., 64., 1.)
	# Deep projecting mahogany-bronze edge to the roof.
	g("39404a", INK, [556, 134, 1044, 134, 1042, 142, 558, 142])
	box("a57b4c", 556, 134, 488, 1.2)
	box("e7b26c", 556, 134, 488, .6)
	box("151424", 557, 137, 486, 1.2)
	p("fce9b272", [557, 134, 652, 133, 834, 134, 714, 135])


func _fan(x: float, b: float, w: float, h: float, light: float) -> void:
	var bronze := Color("eeb268").darkened(1. - light)
	var glint := Color("fff0b1").darkened(1. - light)
	var count := 7 if w > 42 else 4
	for i in range(-count, count + 1):
		var a := float(i) / (count + 1) * 1.22
		var step := .67 / (count + 1)
		var u := V(x + sin(a) * w, b - cos(a) * h)
		var v := V(x + sin(a + step) * w, b - cos(a + step) * h)
		var z := V(x + sin(a - step) * w, b - cos(a - step) * h)
		p("080b18", [x, b, z.x, z.y, u.x, u.y - 3, v.x, v.y])
		g(
			bronze if i % 2 == 0 else bronze.darkened(.24),
			"40252a",
			[x + sin(a) * w * .15, b, z.x + 1, z.y + 1, u.x, u.y - .3, v.x - 1, v.y + 1]
		)
		p(glint, [u.x, u.y - 1., v.x - 1., v.y + 1., u.x, u.y + 2.])
	for j in 3:
		var y := b - h * .40 + j * h * .117
		var span := w * (1. - .16 * j)
		p("0d1223", [x - span, y - 4, x, y + h * .18, x + span, y - 4, x + span * .87, y + 5, x, b + 1., x - span * .87, y + 5])
		l(bronze, [x - span, y, x, y + h * .24, x + span, y], 1.2)
	p("1a1424", [x, b - h * .93, x + w * .071, b - h * .49, x, b, x - w * .071, b - h * .49])
	p(glint, [x, b - h * .98, x + w * .044, b - h * .52, x, b - 4, x - w * .044, b - h * .52])
	glow(V(x, b - h * .52), w * 1.35, Color(1., .58, .16, .19 * light), .73)


func _capital(x: float, y: float, high: bool) -> void:
	var w := 16. if high else 11.
	p(
		INK,
		[
			x - w,
			y,
			x + w,
			y,
			x + w - 2,
			y + 8,
			x + 5,
			y + 15,
			x + 4,
			y + 27,
			x,
			y + 35,
			x - 4,
			y + 27,
			x - 5,
			y + 15,
			x - w + 2,
			y + 8
		]
	)
	for d in DIRS:
		p("785035", [x, y + 2, x + d * w, y + 1, x + d * 4, y + 14, x + d * 3, y + 26, x, y + 31])
		p("251e26", [x, y + 3, x + d * (w - 2), y + 3, x, y + 13])
		l(BRASS, [x + d * (w - 1), y + 2, x, y + 11], .8)
	box(BRASS, x - w, y, w * 2, 1.7)
	p("ffc97c", [x, y + 10, x + 1.4, y + 16, x, y + 29, x - 1.4, y + 16])


func _wall() -> void:
	# Four deep bays. The brass fragments are overlaid with the live
	# colour of their own room by the stone shader.
	g("0b1020", "111c2f", [556, 138, 1044, 138, 1044, 654, 556, 654], 0)
	for c in 4:
		var x := 575. + 116. * c
		box("070c19", x - 3.5, 141, 108., 507)
		for r in 6:
			var y := 155. + 85. * r
			_opening(x, y)
			if r < 5:
				_spandrel(x, y + 59., c, r)
	for i in 5:
		_pier(567.5 + i * 116., i % 2 == 0, i in [0, 4])
	# Corners receive stronger moonlight on the wet north edge.
	for d in DIRS:
		var x: float = 800 + d * 241.
		box("26334a", x - 2.5, 138, 5, 508)
		box("516584", x + 1.2, 138, 1, 508)
		box("131729", x - .8, 138, 1, 508)
	# The pilaster caps sit in front of the incised shafts.
	for i in 5:
		_capital(567.5 + 116 * i, 127. if i == 2 else 132., i == 2)


func _opening(x: float, y: float) -> void:
	var b := y + HEIGHT
	# Both openings share a backlit transom and one polished projecting sill.
	p("080a19", [x - 3, y - 13, x + 104, y - 13, x + 103, y - 1, x - 2, y - 1])
	box("574333", x - 2, y - 12, 105, 1.)
	box("121624", x - 2, y - 10, 105, 9.)
	box("28303b", x, y - 9, 101, 6.7)
	for i in 6:
		var a := x + i * 16.833
		p("070811b0", [a, y - 10, a + 16.8, y - 10, a + 8.4, y - 6, a + 4, y - 5])
		p("392b29", [a, y - 2, a + 8.4, y - 6.6, a + 16.8, y - 2, a + 8.4, y - 4])
		box("0a0d1c", a - 1., y - 9.5, 2., 8.)
	box("060819", x - 2., y - 2., 105., 2.)
	box("493e3b", x, y - 1., 101., .65)
	box("070a14", x - 1., y, 103, HEIGHT)
	# Different reveals, identical depth. The slim companion sash belongs
	# to the same apartment as the wider opening on its left.
	for k in 2:
		var a := x if k == 0 else x + 70.
		var z := x + 64.8 if k == 0 else x + 101.
		p("202c42", [a - 2.1, y - 1, a, y, a, b, a - 2.1, b + 2.])
		p("111122", [z + 1.65, y - 1, z, y, z, b, z + 1.65, b + 2.])
		box("3b3640", z + .4, y, .6, HEIGHT)
	box("543f33", x + 66.7, y - 10, 1., HEIGHT + 10.)
	# Small, asymmetric patches of sky shine back in the pooling water.
	p("020619", [x - 5, b + 4, x + 105, b + 4, x + 100, b + 10, x - 3, b + 8])
	g("2f3b50", "1b2338", [x - 2, b, x + 103, b, x + 106, b + 4, x - 5, b + 4])
	box("4c5a6a", x - 5, b + 3., 111, 1.25)
	box("86633d", x - 3, b + 5.1, 107, .7)
	var offset := sin(x * .87 + y * .61) * 18.
	p("8fa1af6b", [x + 20 + offset, b + 1, x + 67 + offset, b + .3, x + 55 + offset, b + 1.7, x + 21 + offset, b + 2.])
	p("ffedd854", [x + 54 - offset, b + 2.3, x + 76 - offset, b + 1., x + 82 - offset, b + 1.3, x + 76 - offset, b + 2.1])
	box("b9c9d4", x + 53 + offset * 2., b + 2.45, 6., .53)


func _spandrel(x: float, y: float, c: int, r: int) -> void:
	# Bronze intaglio pressed into the recessed shadow line.
	box("141b2c", x - 2, y + 1, 105, 10)
	box("050a18", x + 1, y + 2, 99, 7)
	for d in DIRS:
		var a: float = x + 50.5 + d * 10.
		p("465162", [a, y + 8, a + d * 5, y + 4, a + d * 35, y + 4, a + d * 36, y + 4.8, a + d * 6, y + 5])
		p("53382c", [a + d * 14, y + 7, a + d * 25, y + 6, a + d * 37, y + 6.5])
		for j in 3:
			var k: float = x + 50.5 + d * (j * 4.)
			p("936442" if (r + c) % 2 == 0 else "51516a", [k, y + 9, k + d * 4, y + 3, k + d * 7, y + 3, k + d * 4, y + 7])
	box("15192a", x - 2, y + 11, 105, 2.)
	box("3c4555", x - 1, y + 11, 103, .8)


func _pier(x: float, broad: bool, outside: bool) -> void:
	var width := 7.4 if broad else 5.25
	g("26354b", "080a19", [x - width, 137, x + width, 137, x + width, 646, x - width, 646], 0)
	box("080b17", x - width, 138, 1.2, 507)
	box("364255", x + width - 1.45, 138, 1., 509)
	box("52617a", x - width + 1.5, 144, .67, 497)
	if broad:
		box("26374e", x - 2., 141, 4., 499)
		box("080d20", x - 1.5, 141, 1.4, 499)
		box("704f3c", x + 1.2, 141, .95, 499)
	else:
		box("171d2d", x - 2, 141, 4., 500)
	for j in 6:
		var y := 150. + j * 85.
		p("42536a", [x - 3, y, x + .8, y, x - .5, y + 9, x - 3, y + 17])
		p("1a2b42", [x + 1, y + 32, x + 4, y + 19, x + 4, y + 64, x + 2, y + 73])
		if outside or x == 799.5:
			p("73553f", [x - 3.5, y - 3, x + 4, y - 3, x, y + 4.])
			p("d6af72", [x - 2., y - 3, x + 3, y - 3, x, y])
			box("9b845e", x + 3.1, y, .65, 27.)
		# Narrow bevels, lit for a fraction of a floor each.
		p("7388a062", [x - 3.1, y + 31, x - 2.4, y + 27, x - 2.4, y + 52, x - 3.1, y + 63])


# Single-stroke drawn lettering on the face of the lobby canopy.
# The O's clipped corners echo the building's stair-step profile.
const NEON := {
	"O": [[-9, -25, 9, -25, 18, -17, 18, 17, 9, 25, -9, 25, -18, 17, -18, -17, -9, -25]],
	"E": [[17, -24, -16, -24, -16, 24, 18, 24], [-16, -2, 10, -2]],
	"L": [[-15, -24, -15, 24, 18, 24]],
	"M": [[-23, 24, -23, -25, 0, 3, 23, -25, 23, 24]],
	"A": [[-19, 24, 0, -25, 19, 24], [-12, 9, 12, 9]],
	"R": [[-16, 24, -16, -24, 9, -24, 16, -16, 16, -6, 9, 1, -16, 1], [-1, 1, 19, 24]],
	"W": [[-24, -24, -13, 24, 0, -2, 13, 24, 24, -24]],
}


func _letter(ch: String, at: Vector2, size: float, width: float, hue: String) -> void:
	for path in NEON[ch]:
		var a := pts(path)
		for i in a.size():
			a[i] = a[i] * size + at
		for i in range(1, a.size()):
			l(hue, [a[i - 1].x, a[i - 1].y, a[i].x, a[i].y], width)
		# Round opaque bends. Leave the translucent corona as a single
		# pass to avoid doubling its intensity at a corner.
		if hue.length() == 6:
			for v in a:
				var k := width * .486
				var d := k * .48
				p(
					hue,
					[
						v.x - d,
						v.y - k,
						v.x + d,
						v.y - k,
						v.x + k,
						v.y - d,
						v.x + k,
						v.y + d,
						v.x + d,
						v.y + k,
						v.x - d,
						v.y + k,
						v.x - k,
						v.y + d,
						v.x - k,
						v.y - d
					]
				)


func _lobby() -> void:
	# Brass threshold and two recessed salons below the granite belt course.
	box(INK, 556, 643, 488, 119)
	for i in 3:
		box("1c293d", 556, 643 + i * 6, 488, 4)
		box("516175", 556, 643 + i * 6, 488, .85)
		box(BURNISH, 563, 646 + i * 6, 474, .7)
	for x in [617., 983.]:
		_salon(x)
	for i in LAMPS.size():
		_sconce(LAMPS[i], i)
	# Interior steps, revolving door and the slanted panes either side.
	g("ac5e25", "ffe7a7", [682, 702, 918, 702, 918, 760, 682, 760])
	for d in DIRS:
		for i in 3:
			var x: float = 800. + d * (50. + i * 26.)
			g("bc6932", "432427", [x - 11, 705, x + 11, 705, x + 11, 755, x - 11, 755])
			p("f4a14d", [x - 11, 706, x + 11, 706, x + 11, 711, x - 11, 726])
			p("ffe79c32", [x + 10, 719, x + 10, 730, x - 10, 749, x - 10, 743])
			box("2e1921", x - 13, 703, 3, 52)
			box("4e2a23", x - 11, 741, 22, 3)
			box(BRASS, x + 10, 704, 1, 48)
		var jamb: float = 800 + d * 37.
		box("231620", jamb - 4, 708, 8, 47)
		box("faac4e", jamb - 4, 708, 1., 46)
		p("8d4931", [800, 706, jamb - 4. * d, 718, jamb - 4. * d, 752, 800, 755])
		p("ffcf7d", [800, 712, jamb - 7. * d, 720, jamb - 7. * d, 749, 800, 751])
		p("e19950", [800, 712, jamb - 7. * d, 720, jamb - 7. * d, 727, 800, 737])
		box("ac6222", jamb - 14 * d, 731, 2.5, 11)
		box("ffefb2", jamb - 14 * d, 731, .8, 11)
		l("9d6335", [800 + d * 5, 745, jamb - d * 8, 743], 1.)
	box("59321e", 798, 704, 4, 51)
	box("ffe780", 798, 706, 1, 47)
	for j in 3:
		box("53403b", 689 - 6 * j, 754 + 3 * j, 222 + 12 * j, 3)
		box("efaa6c", 689 - 6 * j, 754 + 3 * j, 222 + 12 * j, 1)
	_canopy()


func _salon(x: float) -> void:
	box("384052", x - 38, 664, 76, 96)
	box("060914", x - 37, 666, 74, 94)
	g("d27635", "722b24", [x - 30, 675, x + 30, 675, x + 30, 749, x - 30, 749])
	p("713322", [x - 30, 676, x + 30, 676, x + 30, 684, x - 30, 724])
	p("fcb45e", [x - 24, 690, x + 25, 690, x + 12, 728, x - 16, 728])
	glow(V(x, 705), 39., "ff9b3868", 1.6)
	# Shadow of curtain folds and the tops of easy chairs.
	p("341a22", [x - 30, 677, x - 7, 677, x - 22, 717, x - 12, 749, x - 30, 749])
	p("402127", [x + 30, 677, x + 9, 677, x + 23, 717, x + 15, 749, x + 30, 749])
	p(
		"2b1421",
		[
			x - 25,
			735,
			x - 21,
			728,
			x - 14,
			726,
			x - 7,
			729,
			x - 2,
			740,
			x + 8,
			739,
			x + 13,
			731,
			x + 21,
			729,
			x + 28,
			733,
			x + 30,
			749,
			x - 28,
			749
		]
	)
	l("412123", [x, 682, x, 701], 1.25)
	p("ffde88", [x - 6, 702, x + 6, 702, x + 9, 713, x - 9, 713])
	p("fff5c0", [x - 3, 702, x + 3, 702, x + 6, 713, x - 6, 713])
	for k in [-1., 1.]:
		var a: float = x + k * 11.
		box("241624", a - 1.4, 674, 2.8, 77)
		box("714536", a + .6, 674, .8, 77)
	for y in [674., 688., 722., 748.]:
		box("402524", x - 31, y, 62, 2.4)
		box("b18555", x - 31, y, 62, .65)
	p("ffecb81f", [x + 12, 691, x + 18, 691, x - 13, 746, x - 24, 746])
	p("ffecb824", [x + 24, 691, x + 25.5, 691, x - 4, 746, x - 7, 746])
	box("1c2035", x - 35, 750, 70, 12)
	box("69483b", x - 35, 750, 70, 2.)
	l("cc8a50", [x - 30, 670, x + 30, 670], .8)


func _sconce(x: float, index: int) -> void:
	var on := (_dead & (1 << index)) == 0
	g("263752", "0b0a18", [x - 12, 661, x + 12, 661, x + 12, 762, x - 12, 762], 0)
	box("3c3940", x - 10, 664, 2, 92)
	box("56402f", x + 9, 664, 1.4, 92)
	p("473930", [x - 9, 677, x, 671, x + 9, 677, x + 7, 710, x, 721, x - 7, 710])
	p("09091a", [x - 7, 678, x, 673, x + 7, 678, x + 6, 710, x, 719, x - 6, 710])
	if on:
		glow(V(x, 694), 49., "ff962c86", 1.45)
		g("ffd279", "ffa03044", [x - 4, 707, x + 4, 707, x + 11, 760, x - 11, 760])
		g("ffc968", "ffffdb", [x - 5, 682, x + 5, 682, x + 4, 707, x, 711, x - 4, 707])
		box("ffffcd", x - 2.4, 681, 4.8, 26)
	else:
		p("36323a", [x - 5, 682, x + 5, 682, x + 4, 707, x, 711, x - 4, 707])
	for d in DIRS:
		l(BURNISH, [x + 5 * d, 682, x + 4 * d, 707], .85)
		l(BRASS if on else BURNISH, [x + 7 * d, 679, x, 676], .85)
	box(BRASS, x - 7, 681, 14, 1.35)
	box(BURNISH, x - 5, 707, 10, 1.25)
	box("4c3d3b", x - 12, 753, 24, 2)
	box("090916", x - 12, 757, 24, 5)


func _canopy() -> void:
	# Slender gilded fascia above a shaded underside with individual
	# bulbs. The name is part of this geometry even with the power cut.
	var on := marquee_power > 0.
	p(INK, [674, 670, 690, 663, 910, 663, 926, 670, 926, 699, 895, 714, 705, 714, 674, 699])
	g("503529", "c89354" if on else "201820", [680, 697, 920, 697, 895, 711, 705, 711])
	for i in 16:
		var x := 692. + i * 14.4
		l("754231", [x, 699, 800. + (x - 800.) * .82, 711], .84)
	for y in [704, 710]:
		var count := 27 if y == 704 else 24
		var w := 219. if y == 704 else 189.
		for i in count:
			var x := 800. - w * .5 + i * w / (count - 1)
			box(IVORY if on else "473436", x - 1.5, y - 1.25, 3., 2.5)
	if on:
		glow(V(800, 704), 193., "ffac3980", .28)
		for x in [726., 775., 825., 874.]:
			glow(V(x, 707), 52., "ffbc527d", .32)
	# Polished enamel and brushed-metal fillets.
	box("090b12", 676, 667, 248, 33)
	g("443233", "17101b", [681, 668, 919, 668, 919, 697, 681, 697])
	box("281e1c", 680, 666, 240, 2.4)
	box("251d24", 685, 662, 230, 5)
	for y in [664, 668, 696, 700]:
		var w := 110. if y == 664 else 120.
		box(BRASS, 800 - w, y, w * 2., 1.4)
		box("ffebae" if on else BURNISH, 800 - w, y, w * 2., .65)
	for d in DIRS:
		for i in 3:
			var x: float = 800. + d * (111. + i * 3.)
			box(BURNISH, x, 671, 1.2, 23.)
		for j in 3:
			var x: float = 800 + d * 104.
			l(BRASS, [x, 674 + j * 5, x - d * 11, 682 + j * 5], .85)
	if on:
		glow(V(800, 682), 153., "ffb73d44", .20)
	p("fdd7821f", [687, 670, 730, 670, 703, 694, 680, 694])
	p("fdd78212", [839, 670, 909, 670, 888, 694, 839, 694])
	for i in 7:
		var at := V(800. + 26.5 * (i - 3), 682.)
		var ch := "MARLOWE"[i]
		_letter(ch, at, .32, 3.4, "341f19")
		if on:
			_letter(ch, at, .32, 3.4, "ffa93850")
			_letter(ch, at, .32, 1.6, "ffedb7")
		else:
			_letter(ch, at, .32, 1.6, "8d7147")
