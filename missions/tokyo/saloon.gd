extends "res://src/ink.gd"


## A long-wheelbase night saloon. The painted layers are retained separately
## so a failing neon circuit can take its own reflections with it.
class Coat:
	extends "res://src/batch/plane.gd"
	var paint_layer: Callable

	func _paint_plane() -> void:
		paint_layer.call(self)


const PARKED := Vector2(1010, 650)
const AXLES := [66., 266.]
const HUB := 105.
const TRAVEL := 8.
const BLACK := "050619"
const SHELL := [
	3,
	46,
	51,
	40,
	82,
	12,
	96,
	5,
	116,
	2,
	183,
	3,
	199,
	6,
	210,
	12,
	248,
	46,
	299,
	51,
	319,
	55,
	326,
	63,
	326,
	84,
	330,
	87,
	329,
	99,
	322,
	107,
	292,
	112,
	31,
	112,
	5,
	103,
	0,
	96,
	0,
	84,
	4,
	81
]
const PANES := [
	[73, 41, 95, 17, 102, 14, 97, 42],
	[101, 42, 106, 13, 119, 10, 145, 10, 145, 43],
	[153, 43, 152, 10, 181, 11, 193, 13, 202, 18, 230, 46],
	[205, 14, 211, 17, 244, 46, 237, 46]
]
const TAIL := Rect2(3, 56, 29, 16)
const NOSE := Rect2(300, 60, 27, 17)
var _body := Node2D.new()
var _rubber: Array[Coat] = []
var _spokes: Array[Coat] = []
var _pink: Array[Coat] = []
var _blue: Array[Coat] = []
var _rear: Array[Coat] = []
var _front: Array[Coat] = []
var _marks: Coat
var _puncture := Vector2.INF
var _sag := Vector2.ZERO
var _damage: Array[Vector2] = []
var _glass: Array[bool] = []
var _tail := true
var _lights := true
var _seconds := 0.


func _layer(parent: Node2D, painter: Callable) -> Coat:
	var piece := Coat.new()
	piece.paint_layer = painter
	parent.add_child(piece)
	return piece


func _ready() -> void:
	_layer(self, _shadow)
	_pink.append(_layer(self, _pool.bind(false)))
	_blue.append(_layer(self, _pool.bind(true)))
	_rear.append(_layer(self, _red_pool))
	_front.append(_layer(self, _beam))
	_layer(self, _contact)
	add_child(_body)
	_layer(_body, _enamel)
	_pink.append(_layer(_body, _rose))
	_blue.append(_layer(_body, _ice))
	_layer(_body, _trim)
	for i in 2:
		_rubber.append(_layer(_body, _tyre.bind(i)))
		_spokes.append(_layer(_body, _alloy))
		_spokes[i].position = V(AXLES[i], HUB)
		_layer(_body, _hubcap).position = _spokes[i].position
	_pink.append(_layer(_body, _rim_light.bind(false)))
	_blue.append(_layer(_body, _rim_light.bind(true)))
	_layer(_body, _rain)
	_marks = _layer(_body, _impacts)
	_rear.append(_layer(_body, _stop))
	_front.append(_layer(_body, _head))
	reset()


func reset() -> void:
	_tail = true
	_lights = true
	_damage.clear()
	_glass.clear()
	_puncture = Vector2.INF
	if _marks:
		_marks.queue_redraw()
	present(0., 0., Vector3.ONE, false)


func present(t: float, offset_x: float, power: Vector3, brake: bool) -> void:
	position = PARKED + Vector2.RIGHT * offset_x
	_seconds = t
	for i in _rubber.size():
		var age := t - _puncture[i]
		var fall := smoothstep(.02, .31, age)
		if age > .29 and age < 1.2:
			fall += .18 * sin((age - .29) * 18.) * exp(-5.8 * (age - .29))
		if not is_equal_approx(_sag[i], fall):
			_sag[i] = fall
			_rubber[i].queue_redraw()
		_spokes[i].rotation = offset_x / (28. - TRAVEL * fall)
	var pivot := V(AXLES[0], HUB)
	_body.rotation = asin((_sag.y - _sag.x) * TRAVEL / (AXLES[1] - AXLES[0]))
	_body.position = pivot - pivot.rotated(_body.rotation) + Vector2.DOWN * (_sag.x * TRAVEL)
	# The fixed shop signs fall away as the car pulls out of the light.
	for piece in _pink:
		piece.modulate.a = .78 * power.y * (1. - smoothstep(14., 240., offset_x))
	for piece in _blue:
		piece.modulate.a = power.z * (1. - smoothstep(38., 330., offset_x))
	for piece in _rear:
		piece.visible = _tail
		piece.modulate.a = .88 if brake else .52
	for piece in _front:
		piece.visible = _lights


func strike(at: Vector2) -> String:
	var q := _body.transform.affine_inverse() * (at - position)
	for i in 2:
		var local := q - V(AXLES[i], HUB)
		local.x /= 1. + .11 * _sag[i] * smoothstep(9., 19., local.y)
		if local.length() <= 28. and local.y <= 28. - _sag[i] * TRAVEL:
			if is_inf(_puncture[i]):
				_puncture[i] = _seconds
				return "tyre"
			return "metal"
	if not Geometry2D.is_point_in_polygon(q, pts(SHELL)):
		return ""
	var result := "metal"
	if _tail and TAIL.has_point(q):
		_tail = false
		for piece in _rear:
			piece.hide()
		result = "lamp"
	elif _lights and NOSE.has_point(q):
		_lights = false
		for piece in _front:
			piece.hide()
		result = "lamp"
	else:
		for pane in PANES:
			if Geometry2D.is_point_in_polygon(q, pts(pane)):
				result = "glass"
				break
	_damage.append(q)
	_glass.append(result == "glass")
	if _marks:
		_marks.queue_redraw()
	return result


func _shadow(a: Coat) -> void:
	a.glow(V(161, 122), 251, "040417e8", .19)
	a.glow(V(162, 125), 198, "020313", .12)
	a.p("040419a3", [11, 122, 221, 117, 328, 126, 288, 139, 91, 140, 48, 137])
	a.g("070719c3", "04041c00", [36, 131, 297, 131, 306, 185, 64, 185])
	for x in AXLES:
		a.glow(V(x, 133), 51, "020314", .24)
		a.glow(V(x, 140), 30, "07051ca8", .92)


func _contact(a: Coat) -> void:
	# The black silhouette of the undertray sits above the coloured puddles.
	# Broken slices of rim and sill are reflected below the contact patch.
	a.g("05041ad8", "07051820", [27, 108, 297, 108, 308, 119, 231, 122, 84, 122, 35, 118])
	a.glow(V(164, 116), 143., "010215de", .10)
	for x in AXLES:
		a.glow(V(x, 138), 54., "040416e2", .34)
		a.glow(V(x, 152), 43., "020318e3", .97)
		a.glow(V(x, 133), 34., "010314", .13)
		a.p(
			"04051be8",
			[x - 22, 133, x - 11, 130, x + 13, 130, x + 33, 133, x + 6, 135, x - 15, 135]
		)
		for j in 16:
			var angle := TAU * (j + .26) / 16.
			var cx: float = x + 18. * cos(angle) + 2. * sin(j * 7.6)
			var y := 157. + 14. * sin(angle)
			var width := 3.2 + 2. * sin(31. * j)
			a.p(
				Color("7380ab", .23 + .1 * cos(13. * j)),
				[
					cx - width,
					y,
					cx + width,
					y - .6,
					cx + width * .22,
					y + 1.35,
					cx - width * .85,
					y + 1.
				]
			)


func _ripples(a: Coat, x: float, width: float, tone: String, opacity: float) -> void:
	# Cluster broken streaks in a shallow pool, tapering with distance.
	for j in 34:
		var t := j / 34.
		var cx := x + sin(j * 73. + x) * width * .49
		var y := 135. + 65. * t + sin(j * 32.)
		var w := width * (.23 + .25 * cos(j * 17.) + .21 * sin(j * 1.4)) * (1. - t * .5)
		if w < 2.:
			continue
		var h := 1.15 + .62 * cos(j * 39.)
		var color := Color(tone, opacity * (.67 + .3 * sin(j * 9.)) * (1. - t))
		a.p(color, [cx - w, y, cx + w, y - .25, cx + w * .4, y + h, cx - w * .45, y + h * .9])
		a.p(
			color,
			[
				cx + w + 4.,
				y,
				cx + w + 12.,
				y - .3,
				cx + w + 10.,
				y + h * .56,
				cx + w + 3.,
				y + h * .4
			]
		)


func _pool(a: Coat, cold: bool) -> void:
	var c := "40c6fb" if cold else "ef238f"
	var x := 209. if cold else 107.
	a.glow(V(x, 150), 102, Color(c, .37), .43)
	a.glow(V(x, 125), 80, Color(c, .51), .12)
	_ripples(a, x, 57., c, .62)
	for j in 8:
		var cx := x + 22. * sin(j * 2.8)
		var y := 121. + 2. * j
		a.p(
			Color(c, .14 + .13 * cos(j * 7.)),
			[cx - 18., y, cx + 32., y - .4, cx + 14., y + .89, cx - 22., y + .78]
		)
	var dx := 1. if cold else -1.
	a.p(
		Color(c, .38),
		[164., 151, 164. + dx * 66., 150., 164. + dx * 42., 152., 164. + dx * 15., 152.]
	)
	a.p(
		Color(c, .26),
		[154., 157, 154. + dx * 74., 156., 154. + dx * 53., 158.3, 154. + dx * 14., 158.]
	)


func _red_pool(a: Coat) -> void:
	a.glow(V(7, 134), 101, "ff003e9e", .22)
	a.glow(V(15, 160), 57, "ff17478c", .89)
	_ripples(a, 13., 44., "ff344c", 1.)
	_ripples(a, 8., 23., "ff9870", .72)


func _beam(a: Coat) -> void:
	a.g("b9faff28", "9cecff00", [317, 64, 653, 94, 653, 163, 446, 143, 317, 75], 0)
	a.glow(V(453, 131), 196, "54bcff71", .18)
	a.glow(V(415, 130), 120, "dcfaff9b", .077)
	a.glow(V(339, 153), 86, "45baff6f", .59)
	_ripples(a, 379., 97., "89d7ff", .73)
	_ripples(a, 337., 47., "c2f1ff", .95)


func _enamel(a: Coat) -> void:
	a.p(BLACK, SHELL)
	a.g(
		"272846",
		"06051a",
		[
			4,
			47,
			52,
			41,
			84,
			12,
			99,
			6,
			119,
			3,
			184,
			4,
			199,
			7,
			209,
			13,
			248,
			47,
			319,
			56,
			324,
			62,
			4,
			58
		]
	)
	a.g("070716", "222541", [4, 55, 323, 61, 325, 83, 293, 99, 39, 99, 5, 85])
	a.p("090a1b", [5, 70, 73, 68, 164, 74, 325, 74, 325, 82, 297, 98, 39, 93, 4, 82])
	a.g(
		"212548",
		"0a091f",
		[7, 84, 74, 81, 216, 83, 323, 85, 327, 91, 323, 104, 297, 110, 35, 110, 7, 101]
	)
	a.p("0b0b25", [3, 91, 322, 95, 316, 103, 16, 103])
	a.p("323252", [16, 98, 174, 95, 310, 98, 221, 99, 68, 101])
	a.p("5a6297", [37, 104, 275, 104, 297, 108, 73, 106])
	a.p("7a89a9", [4, 47, 52, 41, 82, 13, 99, 6, 77, 22, 54, 43, 6, 49])
	a.p("5e6694", [103, 6, 119, 3, 181, 4, 198, 7, 151, 5])
	a.p("303259", [201, 9, 210, 13, 248, 46, 307, 52, 254, 50, 229, 44])
	a.g("686a94", "171735", [61, 45, 92, 14, 104, 9, 122, 7, 184, 8, 199, 11, 238, 49])
	a.p("020516", [65, 44, 94, 15, 104, 10, 120, 8, 182, 9, 196, 12, 235, 48])
	for pane in PANES:
		a.g("293665", "080c25", pane)
	a.p("040620", [117, 12, 126, 11, 114, 42, 103, 42])
	a.p("101131", [200, 20, 208, 24, 222, 44, 198, 43])
	a.p("394066", [249, 47, 315, 55, 321, 60, 245, 51, 219, 50])
	a.p("696e9f", [269, 50, 314, 55, 317, 57, 291, 55])
	a.p("151533", [6, 49, 101, 49, 265, 54, 323, 60, 234, 60, 129, 54, 7, 54])
	a.p("33203a", [4, 57, 31, 57, 27, 71, 4, 71])
	a.p("293151", [299, 61, 324, 62, 325, 74, 301, 73])


func _rose(a: Coat) -> void:
	# Warm shopfront rakes the boot, C-pillar and rear door.
	a.glow(V(76, 40), 82, "a10a693f", .47)
	a.p("fb447f", [3, 46, 51, 40, 81, 13, 97, 5, 116, 3, 90, 11, 55, 44, 4, 49])
	a.p("fff0c8", [7, 46, 43, 42, 13, 47])
	a.g("c92d88", "401039", [18, 48, 54, 42, 88, 13, 68, 41, 97, 45, 61, 49], 0)
	a.g("ff61b4", "6f285c", [71, 42, 97, 15, 83, 34, 97, 42])
	a.p("ac4363", [61, 40, 87, 17, 69, 41])
	a.g("973467", "351345", [107, 14, 128, 10, 109, 41, 101, 41], 0)
	a.p("c12a79", [133, 11, 136, 11, 116, 42, 111, 42])
	a.p("f3709d", [60, 45, 132, 46, 153, 47, 71, 48])
	a.g("b12165", "2e0b3b", [6, 49, 61, 47, 179, 52, 135, 55, 6, 54], 0)
	a.p("ff497f", [7, 53, 80, 53, 145, 55, 30, 55])
	a.g("771a54", "271137", [34, 60, 100, 60, 110, 92, 63, 77, 40, 74], 0)
	a.p("ce277967", [84, 60, 91, 60, 94, 73, 112, 92, 98, 85])
	a.g("481638", "211030", [114, 60, 133, 61, 148, 92, 114, 90], 0)
	a.p("dd3168", [5, 86, 111, 86, 48, 88, 6, 88])
	a.p("c42a74", [5, 99, 114, 104, 41, 106, 12, 103])


func _ice(a: Coat) -> void:
	# Cool vertical blade catches the sloping glass, then breaks up along
	# the compound curves of the front wing and lower sill.
	a.p("00b1f2", [99, 5, 121, 2, 183, 3, 198, 6, 213, 15, 188, 5, 139, 5])
	a.p("9effff", [111, 4, 122, 2, 173, 3, 145, 4])
	a.p("21659f", [145, 10, 145, 37, 140, 43, 132, 43])
	a.g("16c5ed", "122659", [160, 11, 177, 12, 157, 42, 153, 43, 153, 24])
	a.p("3475b9", [181, 12, 189, 13, 171, 44, 163, 44])
	a.p("55d5fb", [192, 14, 194, 15, 177, 44, 174, 44])
	a.p("3761a0", [203, 19, 230, 45, 209, 44, 194, 36])
	a.p("42dffa", [210, 14, 248, 46, 257, 48, 243, 47, 232, 37])
	a.p("94f3ff", [141, 47, 234, 47, 244, 51, 174, 49])
	a.g("1297dc", "173160", [148, 51, 234, 50, 285, 55, 314, 59, 191, 55], 0)
	a.p("6ce4ff", [216, 51, 281, 54, 309, 58, 281, 56, 226, 53])
	a.g("146297", "141c46", [161, 62, 198, 62, 183, 77, 148, 82])
	a.p("27bde992", [188, 62, 193, 62, 177, 75, 167, 80])
	a.g("2b8cc3", "11335b", [217, 62, 297, 64, 270, 67, 255, 72, 235, 84])
	a.p("27e9ff", [93, 87, 311, 87, 228, 89, 147, 89])
	a.g("0b4f8b", "090e24", [159, 92, 226, 92, 219, 101, 104, 104])
	a.p("46c3ef", [122, 105, 244, 104, 234, 107, 185, 107])


func _trim(a: Coat) -> void:
	# Steel belt line, chrome rubbing strip and recessed door pulls.
	a.p("8491ac", [66, 43, 230, 46, 237, 49, 133, 47, 67, 46])
	a.p("3a3c63", [98, 42, 103, 14, 105, 13, 101, 42])
	a.l("484664", [148, 11, 149, 43], 1.5)
	a.l("080719", [68, 47, 82, 64, 104, 90, 113, 100, 148, 100, 149, 66, 147, 48], 1.)
	a.l("070719", [149, 100, 218, 100, 223, 96, 226, 82, 226, 53], 1.35)
	a.p("020618", [3, 56, 115, 56, 303, 60, 301, 64, 151, 61, 36, 60, 3, 61])
	a.p("9198b9", [2, 55, 127, 56, 303, 60, 282, 61, 39, 57, 3, 57])
	a.p("fcddd5", [56, 55, 118, 56, 91, 57, 52, 56])
	a.p("aca9ae", [3, 83, 325, 84, 328, 86, 2, 85])
	a.p("04051a", [94, 90, 262, 89, 248, 93, 92, 93])
	a.p("626687", [100, 90, 164, 89, 222, 89, 119, 91])
	for x in [96, 163]:
		a.p("040316", [x - 4, 61, x + 15, 61, x + 13, 67, x, 67])
		a.p("9096b2", [x - 4, 61, x + 14, 61, x + 14, 64, x - 3, 64])
		a.p("dbefff", [x - 3, 61, x + 10, 61, x + 5, 62, x - 2, 62])
		a.dot("aca2b0", x + 15, 67, 1.3)
	# Mirror on the front wing; above it the bright upper lip of the bonnet.
	a.p("030516", [211, 51, 216, 44, 212, 41, 216, 36, 228, 36, 232, 40, 228, 44, 220, 45, 219, 51])
	a.p("3e4574", [213, 40, 217, 36, 227, 36, 230, 39, 220, 38])
	a.p("a2ddec", [215, 38, 218, 36, 225, 36, 222, 37])
	a.p("6d567b", [1, 85, 32, 85, 30, 94, 1, 92])
	a.p("2b3154", [298, 86, 330, 85, 327, 95, 298, 96])
	a.p("99aed1", [299, 86, 329, 86, 330, 89, 302, 88])
	a.p("16182e", [298, 91, 329, 92, 328, 96, 299, 95])
	a.p("b77031", [303, 76, 325, 76, 325, 79, 302, 79])
	a.p("251425", [4, 73, 29, 73, 28, 77, 4, 77])
	for x in AXLES:
		# Two highlights run along the lip of each arch.
		a.p(
			"040519",
			[
				x - 30,
				110,
				x - 29,
				92,
				x - 22,
				83,
				x - 13,
				77,
				x,
				74,
				x + 13,
				77,
				x + 22,
				83,
				x + 29,
				92,
				x + 30,
				110
			]
		)
		for j in 3:
			var edge := PackedVector2Array()
			for i in 27:
				var theta: float = PI + float(i) * PI / 26.
				var v := Vector2.from_angle(theta)
				edge.append(V(x, HUB) + v * (32. - 1.35 * j))
			a.stroke(edge, Color(["08071c", "576390", "101128"][j]), [3., 1.35, 1.][j])


func _tyre(a: Coat, index: int) -> void:
	var crush := _sag[index]
	# Only the lower sidewall bends. The rim stays circular and rigid.
	var tread := PackedVector2Array()
	for i in 80:
		var v := Vector2.from_angle(TAU * i / 80.) * 28.
		v.x *= 1. + .11 * crush * smoothstep(9., 19., v.y)
		v.y = minf(v.y, 28. - TRAVEL * crush)
		tread.append(v + V(AXLES[index], HUB))
	a.fill_shape(tread, Color("101127"))
	a.dot("050518", AXLES[index], HUB, 22. - crush * 2.5)
	if crush > .02:
		var x: float = AXLES[index]
		var y := HUB + 28. - TRAVEL * crush
		var w := 22. * crush
		a.p("111328", [x - w, y, x - w * .73, y - 5., x + w * .73, y - 5., x + w, y])
		a.p("443b5d", [x - w, y, x - w * .78, y - 2.1, x - w * .29, y])
	a.dot("8389b0", AXLES[index], HUB, 19.)
	a.dot("11152c", AXLES[index], HUB, 17.7)
	a.dot("323456", AXLES[index], HUB, 16.)


func _alloy(a: Coat) -> void:
	for i in 12:
		var spoke := Vector2.from_angle(TAU * i / 12.)
		var rim := spoke * 16.
		var side := spoke.orthogonal()
		a.fill_shape(
			PackedVector2Array(
				[spoke * 4., rim - side * 3., rim + side * 2.8, spoke * 5. + side * 2.]
			),
			Color("101125")
		)
		a.fill_shape(
			PackedVector2Array(
				[spoke * 4., rim + side * 1.65, rim + side * 3.5, spoke * 6. + side]
			),
			Color("8993b4")
		)
	a.dot("d0d8eb", 11., -10., 1.)
	a.dot("07071d", 11., -10., .64)
	a.dot("13162f", 0, 0, 9.)
	a.dot("8a95ad", 0, 0, 7.5)
	a.dot("282741", 0, 0, 6.)


func _hubcap(a: Coat) -> void:
	a.p("8fa5c3", [0, -5, 4, -3, 3, 2, 0, 5, -3, 2, -4, -3])
	a.p("e1d8c8", [0, -5, 4, -3, 0, 0, -4, -3])
	a.p("b3caff39", [-16, -3, -10, -13, -4, -16, 11, -12, 1, -10])
	a.l("bcd6e3", [-13, -13, -8, -16, -2, -18, 4, -18], 1.7)
	a.l("453159", [-19, 12, -23, 6, -24, 0, -23, -6], 1.6)
	a.l("737fad", [8, 18.5, 17, 14, 21, 8], 1.1)
	a.l("625378", [-16, 11, -11, 16, -3, 19], 1.3)


func _rim_light(a: Coat, cold: bool) -> void:
	var tone := "5adaff" if cold else "ff568e"
	var x := 266. if cold else 66.
	var side := 1. if cold else -1.
	a.glow(V(x, 73), 63., Color(tone, .16), .45)
	a.l(Color(tone, .64), [x - 3, 74, x + side * 10., 75.6, x + side * 18., 79.5], 1.32)
	a.l(Color(tone, .55), [x + side * 20., 91, x + side * 24., 99, x + side * 24., 106], 1.27)
	a.p(Color(tone, .27), [x - 15, 100, x - 9, 91, x + 2, 89, x + 13, 95, x, 93])
	a.l(Color(tone, .75), [x + side * 11., 91, x + side * 16., 97, x + side * 18., 104], 1.16)
	a._flush()
	a.glass_glint(V(x + side * 10., 75.), 18., Color(tone, .63))
	if cold:
		a.glow(V(171, 21), 61., "2fadff41", .43)
		a.glow(V(225, 56), 86., "1e95ff61", .14)
		a.glass_glint(V(199, 49), 36., Color("8eeaff"))
		a.glass_glint(V(298, 54), 18., Color("b3faff"))
		a.glass_glint(V(163, 4), 36., Color("88ffffb0"))
	else:
		a.glow(V(77, 40), 65., "e5266d62", .43)
		a.glow(V(55, 55), 55., "ff1d7b53", .27)
		a.glass_glint(V(37, 43), 33., Color("ff7a9f"))
		a.glass_glint(V(93, 55), 21., Color("ff85c7"))


func _rain(a: Coat) -> void:
	# Beads on the belt line and droplets tracking down the tinted windows.
	for j in 38:
		var x := 9. + fposmod(73.47 * j, 285.)
		var y := 54. + x * .017 + 1.8 * sin(j * 17.)
		var h := .6 + .52 * cos(j * 13.)
		a.p("ddf6ffaf", [x - h, y, x + h, y - .43, x + .37, y + h * .6])
	for j in 27:
		var x := 103. + fposmod(61.91 * j, 99.)
		var y := 18. + 10. * (1. + cos(32. * j))
		var h := .47 + .43 * sin(j * 9.)
		a.p("bddbff8a", [x - h, y, x, y - h, x + h, y, x - 1., y + 3.8 * h])
	# A distant line of warm lamps is reflected below the shop signs.
	for j in 10:
		var x := 109. + 10. * j
		var y := 76. + 2.3 * sin(j * .67)
		a.p("ffe6b686", [x - 1.5, y, x + 2., y - .47, x + .83, y + .72, x - 1., y + .61])


func _stop(a: Coat) -> void:
	a.glow(V(11, 63), 56, "ff003d90")
	a.glow(V(14, 62), 69, "ff145756", .22)
	a.p("ed0538", [3, 56, 31, 57, 29, 70, 4, 70])
	a.p("ff5044", [3, 58, 30, 59, 28, 66, 3, 66])
	a.p("ffdd99", [4, 59, 30, 60, 29, 62, 3, 62])
	a.p("ff9571", [4, 64, 29, 64, 28, 66, 4, 66])
	a.p("80042f", [9, 56, 12, 56, 11, 70, 9, 70])
	a._flush()
	a.glass_glint(V(7, 61), 46, Color("ff6b59"))


func _head(a: Coat) -> void:
	a.glow(V(323, 68), 85, "34bfffbd")
	a.glow(V(323, 68), 51, "e6ffffe9")
	a.p("d5fbff", [300, 60, 324, 61, 326, 74, 303, 73])
	a.p("ffffff", [308, 62, 325, 62, 325, 71, 308, 71])
	a.p("80d6ff", [301, 69, 325, 70, 326, 74, 302, 73])
	a.p("71aad9", [306, 61, 308, 61, 309, 74, 307, 73])
	a._flush()
	a.glass_glint(V(323, 66), 118, Color("73e1ff"))
	a.glass_glint(V(323, 66), 65, Color("ffffff"))


func _impacts(a: Coat) -> void:
	for i in _damage.size():
		var q := _damage[i]
		if _glass[i]:
			for pane in PANES:
				var glass := pts(pane)
				if not Geometry2D.is_point_in_polygon(q, glass):
					continue
				# A splinter stops at its own rubber reveal.
				for j in 9:
					var d := Vector2.from_angle(TAU * j / 9. + q.x + .24 * sin(17. * j))
					var tip := q + d * (9. + 4. * sin(13. * j + q.y))
					if not Geometry2D.is_point_in_polygon(tip, glass):
						for k in glass.size():
							var cut: Variant = Geometry2D.segment_intersects_segment(
								q, tip, glass[k - 1], glass[k]
							)
							if cut is Vector2:
								tip = cut
								break
					if q.distance_to(tip) < 3.:
						continue
					var fracture := q.lerp(tip, .57) + d.orthogonal()
					a.stroke(PackedVector2Array([q, fracture, tip]), Color("b4dcffc1"), .74)
					if j % 3 == 0:
						var shard := q.lerp(tip, .41) - d.orthogonal()
						a.fill_shape(PackedVector2Array([q, fracture, shard]), Color("d6f7ff82"))
				break
		a.dot("a3bad6", q.x, q.y + .6, 2.65)
		a.dot("060315", q.x, q.y, 2.35)
