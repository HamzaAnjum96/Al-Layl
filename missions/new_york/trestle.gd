extends "res://src/ink.gd"
## The photographer's side of the river. The masonry stays fixed, the short
## pendant reacts to gusts and its cut chain follows the mission clock.
const Breeze = preload("res://src/air/breeze.gd")
const P = preload("res://missions/new_york/projection.gd")
const Steel = preload("res://src/batch/plane.gd")
const HOOK := Vector2(205, 240)
const INK := "070822"
const IRON = preload("res://missions/new_york/trestle.gdshader")
const ARM := [135, 206, 144, 202, 225, 238, 226, 248, 219, 249, 137, 212]
const BRACE := [178, 188, 187, 184, 182, 224, 175, 222]
const SHADE := [
	-33,
	-23,
	-25,
	-28,
	-8,
	-35,
	-5,
	-40,
	5,
	-40,
	8,
	-35,
	25,
	-28,
	33,
	-23,
	30,
	-16,
	27,
	-16,
	17,
	23,
	20,
	25,
	14,
	32,
	6,
	34,
	0,
	45,
	-6,
	34,
	-14,
	32,
	-20,
	25,
	-17,
	23,
	-27,
	-16,
	-30,
	-16
]
const GLASS := [-24, -16, 0, -18, 24, -16, 14, 23, 0, 21, -14, 23]
var lit := true
var _fall := -1.
var _time := 0.
var _sway := .0
var _beam := Steel.new()
var _shade := Steel.new()
var _wet := ShaderMaterial.new()
var _crack := Vector2.ZERO
var _dents := PackedVector2Array()
var _chips := PackedVector2Array()
var _frame := PackedVector2Array()
var _post := PackedVector2Array()


func _ready() -> void:
	_wet.shader = IRON
	_beam.material = _wet
	_beam.draw.connect(_steelwork)
	add_child(_beam)
	_beam.show_behind_parent = true
	_shade.draw.connect(_lantern)
	add_child(_shade)
	_shade.position = _pendant()
	_post = PackedVector2Array(
		[
			V(-61, -80),
			V(88, -80),
			V(61, 261),
			V(56, 525),
			V(75, 649),
			V(105, 923),
			V(-72, 923),
			V(-80, 642),
			V(-55, 640),
			V(-40, 314)
		]
	)
	_frame = PackedVector2Array(
		[
			V(-350, -75),
			V(819, -75),
			V(623, 3),
			V(270, 139),
			V(157, 198),
			V(102, 244),
			V(60, 320),
			V(8, 339),
			V(-75, 316),
			V(-105, 242),
			V(-178, 189),
			V(-350, 116)
		]
	)


func reset() -> void:
	lit = true
	_fall = -1.
	_dents.clear()
	_chips.clear()
	_shade.visible = true
	_shade.queue_redraw()
	queue_redraw()


func hook_at() -> Vector2:
	return position + HOOK + V(0, 17).rotated(_sway)


func _pendant() -> Vector2:
	var f := clampf(_fall, 0., .64)
	return HOOK + V(0, 71).rotated(_sway) + V(-98. * f, 1290. * f * f)


func lamp_at() -> Vector2:
	return position + _pendant()


func _angle() -> float:
	return _sway + 1.61 * maxf(_fall, 0.)


func strike(at: Vector2) -> String:
	var pt := at - position
	var chain := (pt - HOOK).rotated(-_sway)
	if _fall < 0. and absf(chain.x) < 6. and chain.y >= 5. and chain.y < 31.:
		_fall = 0.
		queue_redraw()
		return "rope"
	if _fall < .64 and pt.distance_squared_to(_pendant()) < 46. * 46.:
		var d := (pt - _pendant()).rotated(-_angle())
		if lit and Geometry2D.is_point_in_polygon(d, pts(GLASS)):
			_crack = d
			lit = false
			_shade.queue_redraw()
			queue_redraw()
			return "lamp"
		if Geometry2D.is_point_in_polygon(d, pts(SHADE)):
			_chips.append(d)
			_shade.queue_redraw()
			return "metal"
	if (
		Geometry2D.is_point_in_polygon(pt, _post)
		or Geometry2D.is_point_in_polygon(pt, _frame)
		or Geometry2D.is_point_in_polygon(pt, pts(ARM))
		or Geometry2D.is_point_in_polygon(pt, pts(BRACE))
		or pt.distance_squared_to(HOOK) < 49.
	):
		_dents.append(pt)
		queue_redraw()
		return "metal"
	return ""


func advance(dt: float) -> bool:
	if _fall >= 0. and _fall < .64:
		_fall += dt
		if _fall >= .64:
			lit = false
			return true
	return false


func _tilt(t: float) -> float:
	return .104 * Breeze.pulse(t - .36, HOOK.x) - .026 + .017 * sin(t * 3.21)


func present(t: float, drift: Vector2, flash := 0., express := Vector4.ZERO) -> void:
	position = drift * P.LENS * -1.6
	_time = t
	if _fall < .0:
		_sway = _tilt(t)
	var at := _pendant()
	_shade.visible = _fall < .64
	_shade.position = at
	_shade.rotation = _angle()
	_wet.set_shader_parameter("pendant", Vector4(at.x, at.y, float(lit), t))
	_wet.set_shader_parameter(
		"carriage", Vector4(express.x - position.x, express.y - position.x, express.z, flash)
	)
	queue_redraw()


# A cool top facet and a strip on the inward edge give each bolt
# a distinct response to the train and the suspended light.
func _head(x: float, y: float, r: float) -> void:
	var a := _beam
	a.p(
		"050519",
		[
			x - r,
			y - .7 * r,
			x + .7 * r,
			y - r,
			x + r,
			y + .8 * r,
			x + .1 * r,
			y + 1.4 * r,
			x - r,
			y + r
		]
	)
	a.g(
		"393857",
		"141832",
		[
			x - r * .95,
			y - .2 * r,
			x - r * .4,
			y - r,
			x + r * .5,
			y - r,
			x + r,
			y,
			x + r * .3,
			y + r,
			x - r * .7,
			y + r * .6
		]
	)
	a.p("905037", [x + .45 * r, y - .8 * r, x + r, y, x + .2 * r, y + r, x + .5 * r, y + .1 * r])
	a.l("8394ca", [x - .44 * r, y - .83 * r, x + .42 * r, y - .88 * r], .47)


func _steelwork() -> void:
	var a := _beam
	# Far side of the riveted arch. Its soffit recedes towards the
	# opposite lamp, with only a sliver of cool light on the steel.
	a.g("070822", "121136", [-350, -80, -29, -80, -39, 310, -180, 191, -350, 116])
	a.p("16183f", [-350, -23, -114, 112, -65, 164, -75, 177, -156, 104])
	for j in 9:
		var x := -350. + j * 34.
		var y := 61. + j * 15.
		a.p("141437", [x, y, x + 28, y + 13, x + 22, y + 26, x + 5, y + 17])
		a.l("272d57", [x + 7, y + 15, x + 21, y + 23], 1.75)
	a.p(INK, [-350, 88, -117, 191, -65, 219, -31, 276, -62, 326, -112, 242, -180, 191, -350, 116])
	a.l("3a427a", [-350, 104, -158, 191, -104, 230, -68, 305], 2.8)
	a.l("778bd2", [-346, 109, -232, 160], 1.05)
	a.p("101031", [-57, 243, -12, 300, 7, 917, -71, 928, -75, 668, -51, 588])
	a.l("373d72", [-56, 313, -55, 572], 3.)
	a.l("59699c", [-53, 341, -50, 421], 1.4)
	for j in 12:
		var y := 322. + j * 25.
		a.dot(INK, -39, y, 4.3)
		a.dot("363865", -41, y - 1., 2.3)
		a.dot("717da8", -42, y - 2., .92)
	a.g("070823", "101133", [-76, -80, 818, -80, 738, -25, 465, 25, 153, 149, 0, 272, -76, 329])
	a.p("121334", [-38, 163, 308, -34, 450, -36, 35, 169])
	for i in 18:
		var x := 26. + i * 37.
		var y := 181. - x * .368
		a.p("1c1b3d", [x, y, x + 27, y - 10, x + 17, y + 9, x + 6, y + 14])
		a.l("283263", [x + 4, y + 7, x + 25, y - 1], 1.1)
	a.p(
		"09091e",
		[-45, 216, 669, -47, 723, -23, 317, 111, 199, 163, 126, 203, 80, 262, 47, 331, -72, 285]
	)
	a.l("424085", [16, 210, 658, -32], 2.1)
	a.l("191c45", [25, 217, 658, -24], 9.)
	a.p(
		"171432",
		[19, 245, 614, 1, 653, -3, 296, 136, 218, 169, 157, 202, 112, 243, 70, 309, 12, 340]
	)
	a.l("0b081b", [58, 315, 101, 250, 144, 211, 222, 168, 296, 133, 621, 6], 15.)
	a.l("573245", [58, 315, 101, 250, 144, 211, 222, 168, 296, 133, 621, 6], 3.)
	a.l("cc7a41", [58, 315, 101, 250, 144, 211, 222, 168, 296, 133, 621, 6], 1.1)
	a.p("f6802d", [386, 94, 567, 17, 547, 34, 524, 40, 538, 33, 445, 71])
	for i in 15:
		var x := 151. + i * 30.
		var y := 207. - (x - 151.) * .49 + maxf(0., x - 221.) * .106
		a.l(INK, [x - 4, y - 7, x + 2, y + 4], 3.4)
	# Bolted angle along the soffit and three octagonal fishplates.
	for i in 18:
		var x := 95. + i * 24.
		var y := 229. - .405 * x
		_head(x, y, 2.6)
	for i in 3:
		var x := 206. + i * 157.
		var y := 229. - .405 * x
		a.p(
			"0b0c23",
			[
				x - 23,
				y - 8,
				x - 18,
				y - 15,
				x + 1,
				y - 22,
				x + 8,
				y - 20,
				x + 20,
				y + 5,
				x + 18,
				y + 10,
				x - 1,
				y + 18,
				x - 11,
				y + 16
			]
		)
		a.g(
			"2e315a",
			"100f27",
			[
				x - 21,
				y - 8,
				x - 17,
				y - 13,
				x + 3,
				y - 20,
				x + 9,
				y - 12,
				x + 17,
				y + 7,
				x - 3,
				y + 15,
				x - 9,
				y + 13
			]
		)
		a.l("424c7a", [x - 20, y - 10, x + 3, y - 19], 1.1)
		a.l("c96937", [x - 3, y + 15, x + 18, y + 7], 1.05)
		for col in [-1., 1.]:
			for row in [-1., 1.]:
				_head(x - 2 + col * 7. + row * 3.6, y - 2 + row * 9. - col * 2.85, 2.45)
	# A rolled web, deep flanges and a triangular gusset under the arch.
	a.g("070821", "191638", [-40, -60, 69, -60, 46, 268, 55, 560, 89, 924, -66, 924], 0)
	a.p("141531", [-28, -47, 42, -47, 28, 264, -14, 265])
	a.p("191c40", [-12, -54, 5, -53, 12, 249, -6, 229])
	a.p("090921", [34, -28, 54, -33, 40, 211, 31, 182])
	a.l("383a68", [57, -19, 45, 207], 2.)
	a.p("09091c", [-23, 80, 8, 96, 164, 175, 146, 207, 82, 261, 24, 270, -14, 263])
	a.g("1e2146", "100e26", [-20, 94, 150, 180, 139, 201, 91, 238, 66, 266, -11, 247])
	a.l("454572", [-16, 94, 149, 178], 1.87)
	a.p("0c0a1d", [7, 132, 117, 186, 63, 209, 30, 207, 5, 175])
	a.g("080921", "292345", [7, 136, 100, 184, 63, 202, 32, 201, 8, 177], 0)
	a.l("6c3631", [34, 202, 60, 204], 1.)
	for i in 9:
		_head(-7. + 17. * i, 112. + 8.54 * i, 3.7)
	for i in 5:
		_head(72. + 15. * i, 235. - 9.9 * i, 3.2)
	a.p("0b0b20", [-8, 240, 55, 248, 75, 661, 2, 652])
	a.g("1c1b3d", "0c0b24", [1, 255, 51, 257, 64, 674, 4, 672], 0)
	a.g("151636", "363652", [49, 265, 59, 266, 71, 656, 55, 649], 0)
	a.l("965237", [58, 289, 70, 661], 1.4)
	a.l("07051a", [3, 266, 10, 629], 5.)
	a.l("323860", [7, 271, 15, 633], 1.7)
	a.p("0a0922", [25, 263, 35, 267, 43, 620, 31, 615])
	a.l("323052", [34, 283, 40, 631], 1.25)
	for i in 15:
		var y := 277. + 25 * i
		for x in [15. + .025 * (y - 277.), 47. + .018 * (y - 277.)]:
			_head(x, y, 4.4)
	for at in [275., 604., 644.]:
		a.p(INK, [-30, at - 10, 71, at, 72, at + 22, -19, at + 18])
		a.g("292646", "0a0b28", [-30, at - 9, 63, at, 65, at + 15, -22, at + 10])
		a.l("483e69", [-18, at - 8, 72, at + 1], 1.45)
		a.l("db7236", [43, at - 2, 72, at + 1], 1.1)
		a.g("723834", "251635", [62, at, 70, at + 1, 69, at + 16, 64, at + 18], 0)
		for i in 4:
			_head(i * 19. - 5., at + 3. + i * 1.78, 3.3)
	a.g("18152f", "09091d", [-80, 642, 74, 655, 89, 766, -44, 800])
	a.p("07071c", [-40, 756, 92, 744, 105, 908, -10, 912])
	a.l("40355c", [-45, 752, 67, 743, 93, 745], 3.4)
	a.g("242041", "0b0a22", [-49, 661, 58, 669, 65, 739, -47, 750], 0)
	a.l("343860", [-46, 662, 57, 670], 1.3)
	for x in [-29, 13, 51]:
		_head(x, 686., 5.2)
		_head(x + 2, 723., 5.2)
	a.p("070717", BRACE)
	a.l("61506a", [186, 189, 182, 222], .85)
	a.g("15162c", "311c31", ARM)
	a.l("4a4567", [143, 203, 224, 239], .98)
	a.l("bd6133", [138, 211, 219, 247], 1.13)
	a.l("281a28", [139, 207, 218, 242], 1.7)
	_head(145, 208, 3.3)
	_head(179, 223, 3.2)
	a.dot("07071e", 205, 240, 6.85)
	_head(205, 239, 4.9)
	a._flush()


func _bruise(a, at: Vector2) -> void:
	a.dot("9f7967", at.x, at.y + .8, 2.24)
	a.dot("090719", at.x, at.y, 2.47)
	a.l("414361", [at.x - 1.3, at.y - .7, at.x + 1., at.y - 1.3], .61)


# Stop the splinters at the glazing bead. The break stays with
# the glass on its short trip to the pavement.
func _cracked() -> void:
	var a := _shade
	var bounds := pts(GLASS)
	for i in 8:
		var dir := Vector2.from_angle(.75 * i + .14 * sin(float(i) * 13.))
		var length := 8. + 5. * sin(i * 2.)
		for j in bounds.size():
			var hit = Geometry2D.segment_intersects_segment(
				_crack, _crack + dir * 65., bounds[j], bounds[(j + 1) % bounds.size()]
			)
			if hit != null:
				length = minf(length, _crack.distance_to(hit))
		if length < .65:
			continue
		var bend := _crack + dir.rotated(.24) * length * .54
		var end := _crack + dir * length
		a.p(
			"060719",
			[
				_crack.x,
				_crack.y,
				bend.x - dir.y * .78,
				bend.y + dir.x * .78,
				end.x,
				end.y,
				bend.x + dir.y * .46,
				bend.y - dir.x * .46
			]
		)
		a.l("a0b8ee", [_crack.x, _crack.y, bend.x, bend.y], .32)
		a.l("6683be", [bend.x, bend.y, end.x, end.y], .28)
	_bruise(a, _crack)


# The shade is a second batched mesh. Only a damaged pane, a dent
# or a reset changes the drawing. Sway and tumble move it as one.
func _lantern() -> void:
	var a := _shade
	var gold := "f99439" if lit else "545372"
	var brass := "93412e" if lit else "383354"
	var bead := "ffce6d" if lit else "8687ab"
	var rim := "ffedaf" if lit else "acc8fe"
	var oak := "34172b" if lit else "111330"
	a.g("110d26", "2b1426" if lit else "090922", SHADE)
	# Three panes of ribbed glass turn away from the central wick.
	a.g("f48e3b" if lit else "141634", "ffdd79" if lit else "2a305b", GLASS)
	a.g(
		"ffec92" if lit else "24234a",
		"ff961d" if lit else "141431",
		[-14, -17, 0, -18, 14, -17, 8, 22, 0, 21, -8, 22]
	)
	a.g(
		"fff2ac" if lit else "2b3059",
		"ffba4b" if lit else "151638",
		[-12, -12, 12, -12, 7, 19, -7, 19]
	)
	a.g(
		"ffd054" if lit else "6175a3",
		"ffc64200" if lit else "48457800",
		[23, -15, 15, -16, 10, 22, 13, 22]
	)
	if lit:
		a.g("fffbd1", "fffa9b", [-5, -10, 0, -14, 5, -10, 4, 7, 1, 12, -3, 9])
		a.p("dc672a", [-6, 18, -4, 15, 4, 15, 6, 18, 4, 21, -4, 21])
	else:
		a.g("0f1029", "101031", [-6, -10, 0, -14, 6, -10, 3, 5, 2, 14, -3, 14, -3, 5])
		a.p("817fb855", [-12, -6, 0, -17, 9, -17, -9, 5])
		a.p("bacdfb55", [-8, 9, 12, -11, 11, -4, -7, 15])
		_cracked()
	# Rolled copper canopy with a stepped vented crown.
	a.g("29192d", "0b0920", [-33, -23, -8, -35, 6, -35, 33, -23, 0, -26])
	a.p("3a2941", [-27, -26, -6, -34, 0, -33, -12, -28, -29, -24])
	a.p("4a3341", [0, -34, 7, -34, 26, -26, 8, -29])
	a.g(brass, oak, [-10, -34, -5, -39, 5, -39, 10, -34, 8, -32, -8, -32])
	a.l("09081e", [-7, -36, 7, -36], 1.85)
	a.l("6b5c70", [-5, -39, 5, -39], .69)
	a.l("ae9ebc", [6, -34, 24, -28], .65)
	a.p(INK, [-32, -23, 0, -28, 32, -23, 30, -17, 0, -20, -30, -17])
	for side in [-1., 1.]:
		a.place(Vector2.ZERO, 0., V(side, 1.))
		# Cast spars and the cut corners above each pane leave an
		# uninterrupted centre for the filament and the broken glass.
		a.p(oak, [13, -19, 16, -18, 10, 24, 7, 23])
		a.p("0b0a20", [13, -16, 15, -16, 9, 22, 7, 22])
		a.l(brass, [14, -15, 8.4, 22], .74)
		a.l(bead, [12.9, -14, 7.43, 20], .46)
		a.l(gold, [25, -15, 15, 22], .74)
		a.l(brass, [26.25, -13, 17, 20], .74)
		a.p(oak, [7, -19, 15, -11, 20, -16, 18, -19])
		a.p(brass, [10, -19, 15, -13, 19, -16, 17, -18])
		a.l(gold, [6, -18, 14, -10], .54)
		a.p(oak, [4, 22, 9, 15, 13, 21, 11, 25])
		a.l(brass, [3, 22, 9, 15], .75)
		a.p(brass, [-.1, -21, 31, -19, 29, -16, 0, -17.5])
		a.l(bead, [0, -19, 29, -17], .83)
		a.l("594962", [0, -27, 31, -22], .82)
		a.l("615165", [0, -33, 0, -28], .92)
		for i in 5:
			var x := 3.25 + 5.27 * i
			var y := -23.73 + .131 * x
			a.p(
				"050419",
				[x - 1.7, y - .77, x + 1.74, y - .44, x + 1.55, y + 1.53, x - 1.48, y + 1.27]
			)
			a.l(brass, [x - 1.3, y + 1.41, x + 1.38, y + 1.68], .52)
		a.p("0a0a1c", [0, 20.6, 20, 24, 17, 28, 0, 25])
		a.l(gold, [0, 21, 18, 24.22], .97)
		a.l(brass, [0, 25, 16.6, 27.8], .8)
		a.p(oak, [0, 26, 16, 29, 12, 32, 6, 34, 0, 33])
		a.p(brass, [0, 27, 14, 29, 8, 30, 2, 33])
		a.p(INK, [2, 27, 6, 27, 3, 34, 0, 36])
		a.l(gold, [0, 34, 6, 34], .57)
	a.place(Vector2.ZERO)
	a.p("5e4558", [0, 35, 5, 35, 0, 45, 1, 39])
	a.l("c9d5ff", [27, -21, 32, -22], .49)
	a.l(rim, [12, -18, 23, -17.6], .51)
	if lit:
		a.glow(V(0, -2), 54., Color("ff981577"))
		a.glow(V(0, -2), 22., Color("fff8bcee"))
		a._flush()
		a.glass_glint(V(-22, -17), 25., Color("ffdb8c87"))
	for at in _chips:
		_bruise(a, at)
	a._flush()


func _chain() -> void:
	# Alternating links read as wire at street scale and separate
	# under magnification. Leave a broken link on the bracket.
	var hot := Color("fba24c") if lit and _fall < 0. else Color("828cc2")
	draw_set_transform(HOOK, _sway)
	var count := 5 if _fall < 0. else 1
	for i in count:
		var y := 6.42 + i * 5.92
		if i % 2 == 0:
			var c := V(0, y)
			draw_arc(c, 3.9, 0., TAU, 12, Color("090920"), 2.6, true)
			draw_arc(c, 3.72, .27, 1.52, 6, hot, .82, true)
			draw_arc(c, 3.9, -2.89, -1.84, 6, Color("645471"), .63, true)
		else:
			draw_line(V(0, y - 4.8), V(0, y + 4.72), Color("130c21"), 3.7, true)
			draw_line(V(.78, y - 3.7), V(.78, y + 3.4), hot, .79, true)
	draw_set_transform(Vector2.ZERO)


# A narrow highlight swells at the drip rail. Its first velocity
# is the eave's tangential velocity at release rather than the
# current sway, so the lamp never drags a falling bead along.
func _rain_beads() -> void:
	if _fall >= 0.:
		return
	for side in [-1., 1.]:
		var edge := V(30. * side, 54.)
		var period: float = 1.79 + side * .39
		var phase := fposmod(_time + side * .27, period)
		var start := HOOK + edge.rotated(_sway)
		var tint := Color("ffdc8a") if lit else Color("abaee6")
		var size := .21 + .76 * smoothstep(0., period, phase)
		dot(tint, start.x, start.y + .5, size)
		if phase > .44:
			continue
		var release := _time - phase
		var angle := _tilt(release)
		var spin := .10248 * cos(release * 1.83) + .06099 * cos(release * 3.21)
		var offset := edge.rotated(angle)
		var at := (
			HOOK + offset - offset.orthogonal() * spin * phase + V(-85., 1022.) * phase * phase
		)
		var streak := V(-.38 * phase, 1.87 + phase * 14.)
		draw_line(at - streak, at, Color(tint, .37 * (1. - phase * 2.2)), 1., true)
		dot(Color(tint, 1. - phase * 2.2), at.x, at.y, .76 - phase)


func _rays(side: float, power: float) -> void:
	# Split the fan into a lit core and two softer edges.
	var strips := [1., 4., 8., 16., 21.]
	var project := [8., 30., 51., 103., 145.]
	var cover := [0., .046, .124, .098, 0.]
	var floor_light := Color(1., .34, .12, 0.)
	for i in 4:
		shade_shape(
			pts(
				[
					strips[i] * side,
					7.,
					strips[i + 1] * side,
					7.,
					project[i + 1] * side,
					215.,
					project[i] * side,
					215.
				]
			),
			PackedColorArray(
				[
					Color(1., .64, .28, cover[i] * power),
					Color(1., .64, .28, cover[i + 1] * power),
					floor_light,
					floor_light
				]
			)
		)
	g(
		Color(1., .82, .4, .061 * power),
		Color(1., .46, .21, 0.),
		[12 * side, 7, 17 * side, 7, side * 87, 181, side * 65, 185]
	)


func _draw() -> void:
	_chain()
	_rain_beads()
	for at in _dents:
		_bruise(self, at)
	if _fall >= .64:
		return
	var pos := _pendant()
	if lit:
		var brightness := .97 + .03 * sin(_time * 13.)
		glow(pos, 222., Color(1., .298, .063, .41 * brightness))
		glow(pos + V(0, 52.), 94., Color(1., .42, .096, .21 * brightness), 1.78)
		# Each pane throws a fan through rain. The iron strips break
		# the light, leaving two shafts that turn as the shade tilts.
		draw_set_transform(pos, _angle())
		for d in [-1., 1.]:
			_rays(d, brightness)
		glow(Vector2.ZERO, 109., Color(1., .46, .12, .71 * brightness))
		glow(Vector2.ZERO, 65., Color(1., .55, .18, .56 * brightness))
