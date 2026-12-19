extends "res://src/ink.gd"
## An empty, idling night cab. The far boot, the near fenders and their
## puddle highlights use the same lamp and puncture state as the hit test.


class Coat:
	extends "res://src/batch/plane.gd"
	var paint_layer: Callable

	func _paint_plane() -> void:
		paint_layer.call(self)


const BLACK := "06061a"
const Grain := preload("res://missions/new_york/street_avenue.gd")
const MIRROR := Vector2(291, 692)
const AERIAL := Vector2(258, 663)
const MAST := Vector2(-11, -27)
const PANES := [
	[96, 705, 110, 674, 119, 666, 198, 665, 205, 673, 214, 704],
	[214, 668, 234, 668, 243, 703, 222, 704],
	[243, 668, 260, 669, 265, 674, 281, 701, 253, 703],
	[270, 670, 275, 672, 299, 701, 291, 701]
]
const CENTERS := [Vector2(234, 764), Vector2(322, 749), Vector2(91, 762)]
const RADII := [Vector2(15, 30), Vector2(11, 25), Vector2(14, 26)]
const SHELL := [
	66,
	722,
	70,
	712,
	94,
	703,
	110,
	668,
	119,
	661,
	149,
	660,
	162,
	660,
	165,
	645,
	196,
	645,
	201,
	660,
	254,
	663,
	270,
	666,
	278,
	674,
	298,
	699,
	342,
	704,
	350,
	713,
	352,
	742,
	343,
	750,
	333,
	752,
	309,
	757,
	257,
	768,
	217,
	773,
	206,
	777,
	107,
	777,
	77,
	777,
	64,
	766,
	60,
	756,
	65,
	752
]
const BULBS := [
	Rect2(66, 723, 39, 23),
	Rect2(171, 723, 46, 23),
	Rect2(161, 644, 41, 16),
	Rect2(339, 710, 12, 20)
]
const TREAD := 7.
const HAZARD := 2.4
var lights := Vector4.ONE
var alarm_at := -INF
var panic := 0.
var _spill := Vector3.ONE
var _missing := -INF
var _body := Node2D.new()
var _paint := ShaderMaterial.new()
var _aerial: Coat
var _bent := INF
var _mirror: Coat
var _reflection: Coat
var _start_angle := 0.
var _start_scale := 1.
var _mirror_start := Vector2.ZERO
var _mirror_end := Vector2.ZERO
var _hazard: Coat
var _tires: Array[Coat] = []
var _caps: Array[Coat] = []
var _damage: Array[Vector2] = []
var _glass: Array[int] = []
var _hits := Vector4i.ZERO
var _lamps: Array[Coat] = []
var _blink: Coat
var _chips: Coat
var _drips: Coat
var _time := 0.
var _flat := Vector3.INF
var _ride := Vector3.ZERO


func _layer(parent: Node2D, painter: Callable) -> Coat:
	var piece := Coat.new()
	piece.paint_layer = painter
	parent.add_child(piece)
	return piece


func _ready() -> void:
	_layer(self, _shadow)
	for i in 3:
		var tyre := _layer(self, _tyre.bind(i))
		tyre.position = CENTERS[i]
		_tires.append(tyre)
		if i < 2:
			var cap := _layer(self, _hub.bind(i))
			cap.position = CENTERS[i]
			_caps.append(cap)
	add_child(_body)
	var shell := Sprite2D.new()
	shell.texture = preload("res://missions/tokyo/taxi.svg")
	shell.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shell.position = V(56, 656)
	shell.centered = false
	shell.scale = V(302, 123) / shell.texture.get_size()
	_paint.shader = preload("res://missions/tokyo/taxi.gdshader")
	_paint.set_shader_parameter("grain", Grain.aggregate())
	shell.material = _paint
	_body.add_child(shell)
	_layer(_body, _roof)
	_aerial = _layer(_body, _mast)
	_aerial.position = AERIAL
	for i in 4:
		_lamps.append(_layer(_body, _lamp.bind(i)))
	_blink = _layer(_body, _flasher)
	_hazard = _layer(_body, _turn_left)
	_drips = _layer(_body, _drops)
	_chips = _layer(_body, _impacts)
	_reflection = _layer(self, _wet_mirror)
	_mirror = _layer(self, _mirror_face)
	reset()
	present(0., -900., 1.)


func spill(levels: Vector3) -> void:
	_spill = levels


func reset() -> void:
	_damage.clear()
	_glass.clear()
	_hits = Vector4i.ZERO
	_flat = Vector3.INF
	_ride = Vector3.ZERO
	_missing = -INF
	_bent = INF
	alarm_at = -INF
	panic = 0.
	_spill = Vector3.ONE
	lights = Vector4.ONE
	if _chips:
		_chips.queue_redraw()
		present(0., -900., 1.)


func present(t: float, train_x: float, lantern: float) -> void:
	_time = t
	if not _drips:
		return
	_paint.set_shader_parameter("seconds", t)
	_paint.set_shader_parameter("train_x", train_x)
	_paint.set_shader_parameter("shop", _spill)
	_paint.set_shader_parameter("lantern", lantern)
	_paint.set_shader_parameter("roof", lights.z)
	for i in 3:
		var age := t - _flat[i]
		var sag := smoothstep(.01, .34, age)
		if age > .32 and age < 1.3:
			sag += .16 * sin((age - .32) * 18.) * exp(-5. * (age - .32))
		_ride[i] = TREAD * sag
		_tires[i].scale.y = 1. - _ride[i] / RADII[i].y
		_tires[i].scale.x = 1. + .082 * sag
		_tires[i].position.y = CENTERS[i].y + _ride[i]
		if i < 2:
			_caps[i].position.y = _tires[i].position.y
			_caps[i].modulate = Color("d9cacc").lerp(Color("9b96bb"), 1. - _spill.x)
	var far := (_ride.x + _ride.y) * .36
	_body.rotation = atan2(far - _ride.z * .8, 151.)
	var hub := Vector2(84., 750.)
	_body.position = hub - hub.rotated(_body.rotation) + Vector2.DOWN * _ride.z * .8
	for i in 4:
		_lamps[i].visible = lights[i] > .5
	var alarm := t - alarm_at
	panic = 1. - smoothstep(.26, .40, fmod(alarm, .8)) if alarm < HAZARD else 0.
	_hazard.modulate.a = panic * lights.x
	_blink.modulate.a = lights.y * (panic if alarm < HAZARD else smoothstep(.47, .73, sin(t * 5.3)))
	_drips.queue_redraw()
	# Fold the radio mast around its socket. Let the spring settle even
	# when another shot lands on a different part of the cab.
	var age_aerial := maxf(0., t - _bent)
	var spring := maxf(0., age_aerial - .22)
	_aerial.rotation = (
		-1.09 * smoothstep(0., .22, age_aerial) + .19 * sin(27. * spring) * exp(-7. * spring)
	)
	_fall(t)


func _fall(t: float) -> void:
	if is_inf(_missing):
		_reflection.hide()
		_mirror.scale = Vector2.ONE
		_mirror.position = _body.transform * MIRROR
		_mirror.rotation = _body.rotation
		return
	var u := clampf((t - _missing) / .49, 0., 1.)
	var rebound := clampf((t - _missing - .49) / .19, 0., 1.)
	var height := 131. if _mirror_start.y < 750. else 51.
	_mirror.position = (
		_mirror_start.lerp(_mirror_end, u)
		+ V(11. * rebound, height * u * (u - 1.) + 29. * rebound * (rebound - 1.))
	)
	_mirror.rotation = _start_angle * (1. - u) + 5.7 * u + .72 * rebound
	_mirror.scale.y = lerpf(_start_scale, .58, rebound)
	_reflection.position = V(_mirror.position.x, 783.)
	_reflection.visible = u > .51
	_reflection.modulate.a = smoothstep(.6, 1., u)


func silhouette() -> PackedVector2Array:
	var line := _body.transform * pts(SHELL)
	var outline := PackedVector2Array()
	for j in line.size():
		outline.append(line[j])
		var corner := [20, 18, 23].find(j)
		if corner < 0:
			continue
		for i in 11:
			var ang := lerpf(.34, 2.8, i * .1)
			outline.append(_tires[corner].transform * (Vector2.from_angle(ang) * RADII[corner]))
	return transform * outline


func strike(at: Vector2) -> String:
	var local := transform.affine_inverse() * at
	var q := _body.transform.affine_inverse() * local
	if is_inf(_bent) and q.y < 662.:
		var point := Geometry2D.get_closest_point_to_segment(q, AERIAL, AERIAL + MAST)
		if point.distance_to(q) < 2.:
			_bent = _time
			_trigger()
			return "metal"
	if Rect2(-10, -6, 20, 13).has_point(_mirror.transform.affine_inverse() * local):
		return _knock_mirror()
	for i in 3:
		var hit: Vector2 = _tires[i].transform.affine_inverse() * local
		if i < 2:
			hit.x = maxf(hit.x, minf(0., hit.x + 4.2))
		var point: Vector2 = hit / RADII[i]
		if point.length_squared() <= 1. and (i != 2 or q.y > 773.):
			_trigger()
			if is_inf(_flat[i]):
				_flat[i] = _time
				return "tyre"
			return "metal"
	if not Geometry2D.is_point_in_polygon(q, pts(SHELL)):
		return ""
	_trigger()
	return _pierce(q)


func _knock_mirror() -> String:
	var attached := is_inf(_missing)
	if not attached and _time - _missing < .68:
		return "metal"
	_start_angle = _mirror.rotation
	_start_scale = _mirror.scale.y
	_missing = _time
	_mirror_start = _mirror.position
	_mirror_end = V(359, 778) if attached else _mirror_start + V(24., 0.)
	if attached:
		_trigger()
	return "glass" if attached else "metal"


func _pierce(q: Vector2) -> String:
	var kind := "metal"
	for i in BULBS.size():
		if lights[i] > .5 and BULBS[i].has_point(q):
			lights[i] = 0.
			_lamps[i].hide()
			kind = "lamp"
			break
	var glass := -1
	for i in PANES.size():
		if Geometry2D.is_point_in_polygon(q, pts(PANES[i])):
			_hits[i] += 1
			if _hits[i] <= 2:
				kind = "glass"
				glass = i
			else:
				return "metal"
			break
	_damage.append(q)
	_glass.append(glass)
	_chips.queue_redraw()
	return kind


func _trigger() -> void:
	if _time - alarm_at >= HAZARD:
		alarm_at = _time


func _shadow(a: Coat) -> void:
	a.glow(V(208, 770), 179, "010113f7", .18)
	a.glow(V(124, 779), 108, "010216e8", .15)
	a.glow(V(290, 764), 103, "020217cd", .14)
	a.glow(V(232, 782), 61, "05031ae9", .21)
	a.glow(V(320, 763), 41, "05031ad2", .24)
	# Keep unlit suspension behind the arches at all wheel compressions.
	a.p("030418", [69, 762, 228, 748, 337, 732, 337, 751, 250, 767, 210, 774, 73, 774])
	a.dot("040418", 233, 747, 19.)
	a.dot("05041b", 322, 736, 16.)
	a.p("0d0a20", [301, 748, 311, 736, 311, 756, 296, 758])
	for i in 3:
		var base: Vector2 = CENTERS[i] + V(0, RADII[i].y)
		a.glow(base, 38, "030314", .29)
		a.glow(base, 24, "010114", .14)
		a.glow(base + V(0, 15), 24, "050520d9", .92)
		a.glow(base + V(-4, -.5), 33, "010112f3", .086)


func _ring(a: Coat, r: float, outer: float, colors: Array) -> void:
	var n := 48
	for j in n:
		var b := Vector2.from_angle(TAU * j / n)
		var d := Vector2.from_angle(TAU * (j + 1) / n)
		var first := _chrome(colors, b)
		var second := _chrome(colors, d)
		a.shade_shape(
			PackedVector2Array([b * r, b * outer, d * outer, d * r]),
			PackedColorArray([first, first, second, second])
		)


func _chrome(colors: Array, spoke: Vector2) -> Color:
	var p := (.5 + .5 * (spoke.y * .96 - spoke.x * .28)) * (colors.size() - 1)
	var j := clampi(floori(p), 0, colors.size() - 2)
	return Color(colors[j]).lerp(Color(colors[j + 1]), p - j)


func _tyre(a: Coat, i: int) -> void:
	var half: Vector2 = RADII[i]
	var ratio := half.x / half.y
	a.place(V(-4.2 if i < 2 else 0., 0), 0, V(ratio, 1))
	var r := half.y
	a.dot("040319", 0, 0, r)
	if i == 2:
		_ring(a, r * .88, r * .96, ["10081f", "08091d", "210f25", "180e23"])
		return
	for j in range(2, 15):
		var dir := Vector2.from_angle(PI * j / 16.)
		a.l("24234371", [r * dir.x - 1, r * dir.y - 1, r * dir.x + 6, r * dir.y], .47)
	a.place(V(0, 0), 0, V(ratio, 1))
	a.dot("090920", 0, 0, r)
	_ring(a, r * .84, r * .96, ["0c0a20", "202349", "10142b", "20203a", "08091d"])
	_ring(a, r * .77, r * .81, ["121332", "364065", "101633", "151635"])
	_ring(a, r * .68, r * .75, ["050414", "0b091b", "222140", "0f0d23"])


func _hub(a: Coat, i: int) -> void:
	# Only the rubber compresses. The rigid chrome cap follows the axle.
	var half: Vector2 = RADII[i]
	var r := half.y
	a.place(V(.3, 0), 0, V(half.x / r, 1.))
	a.dot("080819", 0, 0, r * .66)
	_ring(
		a,
		r * .602,
		r * .677,
		["372139", "8c625e", "fff1bd", "ca8684", "77455c", "bd8a86", "ffbf86", "fff7c9"]
	)
	_ring(
		a,
		r * .509,
		r * .598,
		["2d2436", "5b3143", "c67948", "7e4a42", "594156", "573549", "1c192b"]
	)
	_ring(a, r * .324, r * .493, ["4a3237", "cf8668", "641d29", "8e5a56", "f8ba7c", "ffeebd"])
	for j in 12:
		var spoke := Vector2.from_angle(TAU * j / 12.) * r
		var offset := spoke.orthogonal() * .06
		var q := spoke * .405
		a.fill_shape(
			PackedVector2Array([q - offset, q - spoke * .056, q + offset, q + spoke * .057]),
			Color("171028")
		)
	_ring(a, r * .243, r * .328, ["c48a70", "815251", "39243e", "ca8e63", "56354e", "b47a53"])
	a.dot("302439", 0, 0, r * .242)
	a.dot("b3764c", 0, 0, r * .17)
	a.dot("ffd58d", -.8, r * .042, r * .115)
	a.dot("fff7d4", -r * .098, r * .092, r * .048)
	for j in 5:
		var point := Vector2.from_angle(TAU * j / 5.) * r * .215
		a.dot("fee0a2", point.x, point.y, .5)


func _mast(a: Coat) -> void:
	a.l("110e27", [0, 0, MAST.x, MAST.y], 1.12)
	a.l("9db9fc82", [-1, -2, MAST.x, MAST.y + .4], .39)
	a.dot("383751", MAST.x, MAST.y, .73)
	a.dot("17152b", 0, 0, 1.45)


func _roof(a: Coat) -> void:
	a.p("211d37", [159, 660, 165, 645, 196, 645, 203, 661])
	a.p("462642", [164, 658, 166, 646, 194, 646, 197, 658])
	a.l("826275", [162, 659, 199, 659], .89)
	a.p("71475a", [194, 646, 198, 648, 203, 660, 196, 659])


func _wet_mirror(a: Coat) -> void:
	a.glow(V(0, 0), 26, "09051df0", .24)
	a.glow(V(0, 4), 19, "342d55a4", .44)
	a.l("231b38ed", [-10, 1, 10, 1], 1.45)
	a.l("f5b97793", [-5, 4, 3, 4], .54)
	a.l("35435fac", [-9, 6, 5, 6], .66)


func _mirror_face(a: Coat) -> void:
	a.p("0c0819", [-9, 9, -8, 1, -10, -2, -8, -5, 3, -6, 9, -3, 9, 1, 7, 3, -4, 5, -6, 9])
	a.g("755d73", "1b1329", [-9, -2, -7, -5, 2, -6, 7, -3, 8, 0, 1, 2, -7, 2])
	a.p("443e69", [-6, -3, 2, -4, 6, -1, 6, 1, -6, 2])
	a.p("ffb35b", [-10, -3, -8, -5, 3, -6, 8, -3, 1, -4])
	a.l("f3f4e2", [-5, -4, 0, -5], .65)
	a.p("967793", [-6, -2, -1, -3, -3, 1, -5, 2])
	a.l("df8392", [-5, 3, 5, 2], .53)


func _drops(a: Coat) -> void:
	if _hits.x >= 2:
		return
	for i in 12:
		var u := fmod(_time * (.31 + .19 * fmod(4.53 * i, 1.)) + i * .81, 1.)
		var x := 122. + fmod(i * 33.4, 77.) + sin(i * 9.) * 6. * u
		var y := 671. + 29. * smoothstep(.22, 1., u)
		var trail := smoothstep(.47, 1., u) * 12.
		var hue := Color("93ceff", .68 * sin(PI * u))
		a.l(Color(hue, hue.a * .5), [x, y, x + .17 * trail, y - trail], .29)
		a.l(hue, [x - .12, y, x + .17, y + .65], .65)


func _lamp(a: Coat, i: int) -> void:
	if i < 2:
		var x := 69. if i == 0 else 173.
		var center := V(x + 16, 734)
		# A separate red layer for each side, including its grazing light
		# in the deep bumper and the wet paint above the tail housing.
		a.glow(center, 75, "ff002fb6", .78)
		a.glow(center, 44, "ff0a1fe3", .88)
		a.glow(center, 31, "ff350cee", .44)
		a.glow(center + V(0, -15), 29, "ff3039b5", .17)
		a.glow(center + V(0, 17), 29, "ff120ede", .11)
		for j in 3:
			var y := 726. + 6. * j
			var k := 11. if i == 0 else 24.
			a.box("dd0823", x, y - .67, 35, 5)
			a.box("ff401b", x, y - .15, 35, 3.65)
			a.box("ff7834", x + .3, y + .3, 33, 2.6)
			a.box("ffcf8c", x + 1, y + .98, 31, 1.04)
			a.box("b3011e", x + k, y - .54, 1.6, 4.54)
			for b in 8:
				a.box("f93f284e", x + b * 4. + 2., y, .23, 3.)
		a.p("ff202081", [x, 751, x + 16, 750, x + 34, 751, x + 30, 754, x + 6, 753])
		a.l("ff7054", [x + 3, 751, x + 31, 751], 1.1)
		a.l("ff493fbd", [x + 2, 762, x + 33, 763], .6)
		a.l("ff574577", [x + 5, 718, x + 31, 718], .68)
		a.glow(V(152, 702), 23, "ff110d75", .3)
		a.l("ff322f", [142, 702, 161, 702], .86)
		a._flush()
		a.glass_glint(center, 73., Color("ff3938"))
		a.glow(center, 18, "fff35877", .63)
		a.glass_glint(center + V(-6, 1), 41., Color("ff88764a"))
	elif i == 2:
		a.glow(V(181, 650), 54, "ff8f22dc", .72)
		a.glow(V(181, 650), 34, "ffbc32ac", .38)
		a.p("ffaa34", [165, 646, 195, 646, 197, 658, 163, 658])
		a.p("ffed85", [166, 646, 194, 646, 195, 657, 164, 657])
		a.p("ffb532", [195, 646, 197, 647, 201, 658, 197, 658])
		a.l("fffabf", [168, 647, 193, 647], .69)
		a.l(BLACK, [169, 649, 174, 649], .87)
		a.l(BLACK, [171.5, 649, 171.5, 655], .87)
		a.l(BLACK, [175, 655, 177.5, 649, 180, 655], .87)
		a.l(BLACK, [176, 653, 179, 653], .65)
		a.l(BLACK, [182, 649, 186, 655], .87)
		a.l(BLACK, [182, 655, 186, 649], .87)
		a.l(BLACK, [189, 649, 189, 655], .87)
	else:
		a.glow(V(346, 718), 52, "ffa54087", .58)
		a.glow(V(347, 718), 18, "fff389bf")
		a.glow(V(376, 746), 77, "ffeabc3a", .21)
		a.p("ff9731", [341, 714, 349, 712, 350, 724, 342, 725])
		a.l("ffdd8c", [342, 716, 346, 715], .68)
		a.l("ffdd8c", [343, 721, 347, 720], .67)
		a.p("fffae1", [346, 714, 349, 712, 350, 723, 347, 724])
		a._flush()
		a.glass_glint(V(349, 718), 54., Color("ffcd94"))


func _flasher(a: Coat) -> void:
	a.glow(V(210, 733), 34, "ffa721bc", .62)
	a.p("ff8e2a", [199, 726, 211, 726, 211, 743, 199, 743])
	a.p("ffb025", [211, 726, 218, 724, 217, 739, 211, 744])
	for j in 3:
		var y := 727. + 6. * j
		a.box("ffee73", 200, y, 10, 2.31)
		a.l("fffca8", [213, y, 216, y - 1.3], 1.4)


func _turn_left(a: Coat) -> void:
	a.glow(V(74, 733), 36, "ff851cc1", .72)
	a.box("ff9e23", 68, 726, 12, 17)
	for j in 3:
		a.box("ffef7a", 69, 727. + 6. * j, 10, 2.31)


func _shatter(a: Coat, index: int) -> void:
	# Safety glass stays in the rubber seal after a single impact. A second
	# punch releases it and exposes the headrests, far windows and ironwork.
	var pane := pts(PANES[index])
	a.fill_shape(pane, Color("08071ad9"))
	if index == 0:
		a.g("1a1d37", "14132a", [116, 678, 193, 677, 204, 694, 108, 695])
		a.g("383555", "555687", [127, 681, 185, 680, 197, 693, 117, 693])
		a.p("1b193c", [121, 690, 137, 689, 141, 692, 168, 687, 190, 689, 197, 693, 117, 693])
		a.p(
			"12112a",
			[150, 677, 152, 677, 152, 680, 158, 680, 158, 683, 146, 683, 146, 680, 150, 680]
		)
		a.p("211f3b", [108, 694, 200, 694, 211, 701, 102, 703])
		a.l("777994", [142, 695, 161, 695], .42)
		a.p("090e22", [141, 696, 148, 692, 167, 695, 171, 699, 141, 700])
		a.p("08091e", [154, 677, 158, 676, 160, 684, 159, 682])
		for x in [117, 165]:
			a.g(
				"211b36",
				"0b0b21",
				[x, 701, x + 2, 687, x + 6, 684, x + 17, 684, x + 20, 686, x + 20, 701]
			)
			a.l("c7916b", [x + 4, 685, x + 16, 684], .55)
			a.l("463758", [x + 2, 690, x + 19, 689], .43)
			a.l("625881", [x + 3, 687, x + 1, 695], .55)
			a.p("101127", [x - 6, 701, x - 4, 697, x + 19, 696, x + 24, 701])
			a.l("25345f", [x, 701, x + 19, 701], .56)
	else:
		var origin := pane[0].lerp(pane[2], .38)
		a.glow(origin, 5, "43457785")
	# Retain a few angled fragments right around the reveal.
	var mid := Vector2.ZERO
	for corner in pane:
		mid += corner
	mid /= pane.size()
	for i in pane.size():
		var lo := pane[i - 1]
		var hi := pane[i]
		var n := maxi(2, ceili(lo.distance_to(hi) / 3.))
		for j in n:
			var v := lo.lerp(hi, float(j) / n)
			var w := lo.lerp(hi, (j + .95) / n)
			var size := sin(j * 2.3 + i * 17.) + sin(j * 12.38 - i)
			if size < -.08:
				continue
			var tip := v.lerp(w, .5 + .41 * cos(j * 13. + i)).move_toward(mid, .79 + 1.42 * size)
			if absf((w - v).cross(tip - v)) < .29:
				continue
			a.fill_shape(PackedVector2Array([v, w, tip]), Color("7aace46a"))
			a.l("b6efff8a", [w.x, w.y, tip.x, tip.y], .24)


func _crack(a: Coat, q: Vector2, pane: PackedVector2Array) -> void:
	var last := q
	for j in 15:
		var dir := Vector2.from_angle(TAU * j / 15. + q.x + .13 * sin(17. * j))
		var tip := q + dir * (16. + 10. * cos(13. * j + q.y))
		if not Geometry2D.is_point_in_polygon(tip, pane):
			for k in pane.size():
				var cut: Variant = Geometry2D.segment_intersects_segment(
					q, tip, pane[k - 1], pane[k]
				)
				if cut is Vector2:
					tip = cut
					break
		if q.distance_to(tip) < 2.:
			continue
		var kink := q.lerp(tip, .66) + dir.orthogonal() * .57
		var near := q.lerp(kink, .46)
		var split := q.lerp(tip, .49) - dir.orthogonal() * 1.6
		a.l("8ad2ffd4", [q.x, q.y, kink.x, kink.y], .31)
		a.l("bcdaff96", [kink.x, kink.y, tip.x, tip.y], .18)
		if j % 2 == 0:
			a.l("bcdaff98", [near.x, near.y, split.x, split.y], .21)
			a.fill_shape(PackedVector2Array([q, near, split]), Color("ceedff77"))
		if j > 0 and j % 3 != 0:
			a.l("a3e2ffb1", [last.x, last.y, near.x, near.y], .26)
		last = near


func _impacts(a: Coat) -> void:
	for window in PANES.size():
		if _hits[window] >= 2:
			_shatter(a, window)
	for i in _damage.size():
		var q := _damage[i]
		var window := _glass[i]
		if window >= 0:
			if _hits[window] > 1:
				continue
			_crack(a, q, pts(PANES[window]))
		# Torn metal catches hard rim highlights at the lower edge.
		var edge := PackedVector2Array()
		for j in 12:
			var dir := Vector2.from_angle(TAU * j / 12.)
			edge.append(q + dir * (2.14 + .67 * sin(j * 33.4)))
		a.fill_shape(edge, Color("070519"))
		for j in [1, 3, 4, 6, 9]:
			var p := edge[j - 1]
			var r := edge[j]
			a.l("cae4ff" if j < 5 else "826895", [p.x, p.y, r.x, r.y], .39)
