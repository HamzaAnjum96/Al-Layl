extends "res://src/ink.gd"
## An empty, idling night cab. The far boot, the near fenders and their
## puddle highlights use the same lamp and puncture state as the hit test.


class Coat:
	extends "res://src/batch/plane.gd"
	var paint_layer: Callable

	func _paint_plane() -> void:
		paint_layer.call(self)


const BLACK := "06061a"
const PANES := [
	[99, 702, 117, 671, 123, 668, 190, 667, 202, 669, 215, 701],
	[222, 699, 216, 669, 230, 669, 249, 698],
	[254, 698, 235, 669, 260, 671, 267, 675, 285, 698],
	[265, 670, 272, 673, 301, 699, 292, 698]
]
const CENTERS := [Vector2(234, 764), Vector2(322, 749), Vector2(91, 762)]
const RADII := [Vector2(16, 28), Vector2(11, 23), Vector2(15, 25)]
const SHELL := [
	66,
	722,
	71,
	714,
	92,
	705,
	110,
	669,
	118,
	663,
	148,
	660,
	163,
	660,
	166,
	647,
	196,
	647,
	201,
	660,
	253,
	663,
	270,
	666,
	278,
	672,
	304,
	699,
	341,
	705,
	349,
	716,
	350,
	745,
	342,
	752,
	332,
	754,
	311,
	756,
	252,
	768,
	218,
	773,
	206,
	775,
	108,
	773,
	77,
	772,
	64,
	766,
	61,
	756,
	65,
	752
]
const BULBS := [
	Rect2(66, 725, 39, 22),
	Rect2(168, 725, 42, 22),
	Rect2(162, 644, 40, 16),
	Rect2(339, 709, 12, 21)
]
const TREAD := 7.
var lights := Vector4.ONE
var _body := Node2D.new()
var _tires: Array[Coat] = []
var _damage: Array[Vector2] = []
var _glass: Array[bool] = []
var _lamps: Array[Coat] = []
var _blink: Coat
var _arrival: Coat
var _streetlight: Coat
var _chips: Coat
var _drips: Coat
var _time := 0.
var _train := -900.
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
	add_child(_body)
	_layer(_body, _shell)
	_layer(_body, _windows)
	_layer(_body, _trim)
	_streetlight = _layer(_body, _canopy)
	_arrival = _layer(_body, _passing)
	_layer(_body, _rain)
	_drips = _layer(_body, _drops)
	for i in 4:
		_lamps.append(_layer(_body, _lamp.bind(i)))
	_blink = _layer(_body, _flasher)
	_chips = _layer(_body, _impacts)
	reset()
	present(0., -900., 1.)


func reset() -> void:
	_damage.clear()
	_glass.clear()
	_flat = Vector3.INF
	_ride = Vector3.ZERO
	lights = Vector4.ONE
	if _chips:
		_chips.queue_redraw()


func present(t: float, train_x: float, lantern: float) -> void:
	_time = t
	_train = train_x
	if not _drips:
		return
	for i in 3:
		var age := t - _flat[i]
		var sag := smoothstep(.01, .34, age)
		if age > .32 and age < 1.3:
			sag += .16 * sin((age - .32) * 18.) * exp(-5. * (age - .32))
		_ride[i] = TREAD * sag
		_tires[i].scale.y = 1. - _ride[i] / RADII[i].y
		_tires[i].scale.x = 1. + .082 * sag
		_tires[i].position.y = CENTERS[i].y + _ride[i]
	var far := (_ride.x + _ride.y) * .36
	_body.rotation = atan2(far - _ride.z * .8, 151.)
	var hub := Vector2(84., 750.)
	_body.position = hub - hub.rotated(_body.rotation) + Vector2.DOWN * _ride.z * .8
	_streetlight.modulate.a = lantern
	for i in 4:
		_lamps[i].visible = lights[i] > .5
	_blink.modulate.a = lights.y * smoothstep(.47, .73, sin(t * 5.3))
	_drips.queue_redraw()
	_arrival.visible = absf(train_x - 185.) < 402.
	if _arrival.visible:
		_arrival.modulate.a = 1. - smoothstep(206., 402., absf(train_x - 185.))
		_arrival.queue_redraw()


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
	for i in 3:
		var point: Vector2 = _tires[i].transform.affine_inverse() * local / RADII[i]
		if point.length_squared() <= 1. and (i != 2 or q.y > 773.):
			if is_inf(_flat[i]):
				_flat[i] = _time
				return "tyre"
			return "metal"
	if not Geometry2D.is_point_in_polygon(q, pts(SHELL)):
		return ""
	var kind := "metal"
	for i in BULBS.size():
		if lights[i] > .5 and BULBS[i].has_point(q):
			lights[i] = 0.
			_lamps[i].hide()
			kind = "lamp"
			break
	for pane in PANES:
		if Geometry2D.is_point_in_polygon(q, pts(pane)):
			kind = "glass"
			break
	_damage.append(q)
	_glass.append(kind == "glass")
	_chips.queue_redraw()
	return kind


func _shadow(a: Coat) -> void:
	a.glow(V(208, 769), 190, "010217e3", .21)
	a.p("020218ca", [65, 764, 343, 735, 352, 763, 252, 779, 230, 784, 75, 779])
	a.p("02021887", [62, 771, 211, 760, 233, 784, 122, 786, 74, 784, 50, 779])
	# The wheel wells stay in shadow even when the body leans on a flat.
	a.dot("040418", 233, 747, 17.)
	a.dot("05041b", 322, 736, 17.)
	for i in 3:
		var base: Vector2 = CENTERS[i] + V(0, RADII[i].y)
		a.glow(base, 38, "030314", .29)
		a.glow(base, 24, "010114", .14)
		a.glow(base + V(0, 15), 24, "050520d9", .92)
		a.p(
			"000111ce",
			[
				base.x - 21,
				base.y,
				base.x + 14,
				base.y - 2,
				base.x + 26,
				base.y,
				base.x + 9,
				base.y + 1,
				base.x - 27,
				base.y + 1
			]
		)


func _tyre(a: Coat, i: int) -> void:
	var half: Vector2 = RADII[i]
	var ratio := half.x / half.y
	a.place(V(-5, 0), 0, V(ratio, 1))
	a.dot("040318", 0, 0, half.y)
	a.place(V(0, 0), 0, V(ratio, 1))
	var r := half.y
	a.dot("090921", 0, 0, r)
	a.dot("131530", 0, 0, r * .88)
	a.dot("090b21", 0, 0, r * .86)
	if i == 2:
		return
	a.dot("655271", 0, 0, r * .68)
	a.dot("182446", 0, 0, r * .59)
	a.dot("0b0c25", 0, 0, r * .47)
	for j in 8:
		var dir := Vector2.from_angle(TAU * j / 8.)
		var p := dir * r
		var q := p.rotated(.22)
		var color := "ac93a0" if j < 4 else "353965"
		a.p(
			color,
			[p.x * .18, p.y * .18, q.x * .21, q.y * .21, q.x * .46, q.y * .46, p.x * .55, p.y * .55]
		)
		a.l("a79ba5", [p.x * .6, p.y * .6, q.x * .6, q.y * .6], .75)
	a.dot("342843", 0, 0, r * .27)
	a.dot("9d8299", 0, 0, r * .19)
	a.dot("f7bf7f", 0, 2, r * .117)
	a.l("7c75ae", [-9, r * .58, 0, r * .65, 11, r * .45], .8)
	a.p("fed697", [r * .46, r * .39, r * .62, r * .18, r * .58, r * .36, 2, r * .69])


func _shell(a: Coat) -> void:
	# Views converge towards the right fender. The broad rear plane
	# stays blue-black with two low shoulders to catch the red brake lamps.
	a.g(
		"625c9e",
		"080821",
		[
			69,
			719,
			95,
			704,
			116,
			665,
			132,
			662,
			219,
			661,
			267,
			666,
			299,
			696,
			342,
			705,
			348,
			714,
			344,
			733,
			335,
			733,
			331,
			725,
			321,
			723,
			314,
			726,
			308,
			734,
			304,
			752,
			258,
			764,
			251,
			745,
			245,
			739,
			235,
			734,
			220,
			739,
			211,
			768,
			67,
			769
		]
	)
	a.g(
		"353b6d",
		"0c102e",
		[63, 726, 84, 708, 102, 701, 217, 699, 301, 696, 344, 705, 302, 718, 215, 736, 80, 734]
	)
	a.p("090621", [67, 718, 185, 718, 212, 709, 201, 709, 93, 709])
	a.p("544470", [69, 716, 94, 702, 102, 706])
	a.p("8074b4", [96, 704, 223, 700, 242, 702, 98, 706])
	a.p("101334", [74, 722, 82, 717, 206, 716, 219, 702, 233, 702, 212, 724])
	a.g("202347", "08091f", [66, 722, 211, 721, 214, 763, 66, 763])
	a.p("111330", [81, 720, 180, 720, 199, 722, 67, 723])
	a.p("36365f", [214, 723, 304, 698, 344, 704, 338, 714, 216, 743])
	a.g(
		"141330",
		"03051c",
		[
			215,
			721,
			345,
			706,
			347,
			722,
			338,
			731,
			330,
			721,
			323,
			719,
			310,
			729,
			304,
			754,
			260,
			764,
			252,
			741,
			244,
			734,
			233,
			732,
			222,
			739,
			215,
			753
		]
	)
	a.p("19193c", [300, 698, 347, 708, 341, 712, 239, 712])
	a.p("614465", [271, 703, 302, 696, 341, 705, 290, 708])
	a.p("b17a86", [282, 701, 302, 697, 339, 704, 308, 704])
	a.p("3c2c53", [266, 749, 300, 731, 302, 747, 268, 757])
	a.p("5c4e7f", [256, 745, 304, 733, 264, 750])
	a.p("15264d", [279, 721, 300, 719, 300, 731, 277, 740])
	a.g("7f4d55", "362347", [287, 725, 299, 722, 295, 738, 280, 749])
	a.p("d78a5c", [296, 723, 299, 723, 298, 730])
	a.p("ef9a506e", [279, 727, 283, 725, 279, 741])
	a.l("6bb9daaf", [267, 752, 301, 743], 1.06)
	a.p("44456f", [277, 742, 298, 729, 299, 732])
	a.p("2e336a", [259, 754, 302, 741, 264, 756])
	# Shoulders of the pressed aluminium wheel arches.
	a.p(
		"3e477b",
		[
			212,
			762,
			216,
			740,
			222,
			731,
			235,
			727,
			244,
			729,
			253,
			739,
			259,
			760,
			255,
			762,
			250,
			745,
			245,
			738,
			236,
			735,
			226,
			738,
			219,
			745
		]
	)
	a.p(
		"202040",
		[
			211,
			769,
			215,
			746,
			223,
			736,
			232,
			731,
			242,
			732,
			250,
			738,
			258,
			755,
			258,
			763,
			253,
			763,
			249,
			745,
			244,
			740,
			237,
			737,
			229,
			738,
			223,
			745,
			219,
			770
		]
	)
	a.p("a86172", [215, 760, 216, 743, 222, 735, 235, 729, 242, 730, 225, 735, 218, 743])
	a.p("efa275", [229, 731, 236, 729, 245, 731, 251, 738, 244, 733])
	a.p(
		"07112b",
		[
			300,
			757,
			303,
			731,
			313,
			720,
			323,
			717,
			332,
			722,
			336,
			733,
			333,
			736,
			328,
			728,
			323,
			726,
			316,
			728,
			311,
			734,
			309,
			755
		]
	)
	a.l("dca161", [302, 749, 305, 732, 313, 723, 322, 720, 330, 724, 333, 730], 1.3)
	a.p("361d3a", [335, 716, 348, 713, 348, 734, 337, 738])
	a.p("0b0c27", [62, 753, 96, 752, 215, 753, 213, 768, 208, 775, 74, 773, 62, 766])
	a.p("070a22", [334, 735, 350, 729, 351, 743, 349, 748, 334, 753])


func _windows(a: Coat) -> void:
	a.g(
		"465185",
		"101231",
		[91, 705, 112, 666, 124, 662, 197, 659, 260, 663, 274, 668, 306, 700, 217, 707]
	)
	a.p("78658f", [116, 667, 126, 662, 183, 659, 241, 661, 269, 665, 262, 667, 181, 663])
	a.p("ffe2a9", [122, 664, 157, 659, 210, 660, 262, 665, 160, 661])
	a.p("f49560", [161, 662, 177, 661, 213, 662, 251, 666])
	a.p("ffbf75", [205, 664, 211, 665, 219, 680, 224, 700, 216, 698])
	a.p("121832", [213, 668, 265, 668, 302, 700, 222, 701])
	for pane in PANES:
		a.g("0f1337", "282957", pane)
		a.stroke(pts(pane), Color("71537c"), 2.8)
		a.stroke(pts(pane), Color("e2a271"), 1.)
	a.p("121133", [104, 698, 132, 677, 166, 674, 200, 683, 213, 699])
	a.p(
		"080920",
		[
			115,
			701,
			122,
			683,
			127,
			681,
			138,
			682,
			142,
			689,
			168,
			688,
			173,
			682,
			181,
			682,
			188,
			685,
			189,
			692,
			205,
			691,
			213,
			701
		]
	)
	# Oblique sky and railway reflections across the rear glass.
	a.p("4f66a279", [118, 672, 121, 669, 130, 668, 116, 700, 101, 700])
	a.p("90a6de69", [133, 668, 139, 668, 131, 683, 121, 697])
	a.p("4f72c07d", [154, 668, 164, 668, 139, 701, 133, 701])
	a.p("ed959075", [193, 668, 202, 670, 212, 696, 180, 675])
	a.p("375585", [208, 685, 213, 699, 183, 699])
	for i in 7:
		var y := 673. + i * 4.
		a.l("9b669c54", [117. - i * 2.2, y, 200. + i * 1.7, y - .5], .45)
	a.p("090c2a", [216, 667, 231, 668, 246, 696, 238, 696])
	a.p("9caed366", [225, 683, 231, 675, 241, 691, 231, 696])
	a.p("090b26", [244, 672, 257, 673, 275, 698, 256, 697])
	a.p("2c4064", [254, 671, 264, 673, 282, 698, 273, 697])
	a.p("bd9596", [254, 674, 260, 675, 269, 691])
	a.p("6d82bc", [302, 698, 296, 698, 271, 672])
	a.p("0f1437", [228, 666, 234, 666, 255, 698, 249, 699])
	a.l("cb9372", [235, 669, 254, 699], .9)
	a.l("e4915b", [220, 702, 292, 699], 1.26)
	a.l("ffefbb", [216, 702, 229, 701], 1.4)
	a.l("8e7893", [88, 705, 218, 703], 1.1)
	# Lamp fitting and roof antenna.
	a.l("17142e", [258, 665, 246, 634], .9)
	a.l("8789ab", [257, 665, 249, 643], .5)
	a.p("171528", [158, 660, 166, 645, 196, 645, 203, 661])
	a.p("372741", [166, 647, 193, 647, 191, 658, 163, 658])


func _trim(a: Coat) -> void:
	# Enamel yellow checked belt and rain gutters in the door reveals.
	a.p("c7743d", [210, 720, 342, 705, 345, 712, 213, 729])
	a.p("f4ca70", [212, 720, 343, 705, 342, 709, 212, 725])
	for i in 24:
		var x := 215. + 5. * i
		var y := 720. - (x - 211.) * .112
		if i % 2:
			y += 3.
		a.p("130d24", [x, y, x + 4.9, y - .5, x + 5.5, y + 2.4, x + .5, y + 3.])
	a.l("ffd084", [210, 719, 340, 705], 1.)
	a.l("c18fa4", [256, 757, 303, 745], 1.3)
	a.l("976f76", [254, 762, 305, 751], 1.)
	a.l("895371", [243, 713, 339, 704], .94)
	a.l("04061b", [253, 701, 269, 744, 269, 758], 1.15)
	a.l("b79193", [255, 704, 270, 743, 270, 756], .79)
	a.l("060721", [290, 700, 302, 720, 304, 729], 1.25)
	for x in [234, 268]:
		var y: float = 712. - (x - 234.) * .083
		a.p("06051b", [x, y, x + 12, y - .8, x + 13, y + 2, x + 2, y + 3.2])
		a.l("cfb1ac", [x + 2, y, x + 11, y - .7], 1.24)
	a.l("dd8061", [220, 720, 240, 717], 1.6)
	a.p("0c0d24", [283, 690, 297, 685, 302, 686, 308, 691, 306, 696, 293, 697])
	a.p("7483a5", [292, 689, 300, 686, 306, 691, 296, 692])
	a.l("ffaf43", [293, 686, 302, 685, 308, 691], 1.)
	a.l("a96b88", [301, 693, 305, 692], 1.12)
	a.p("101333", [322, 704, 324, 692, 332, 691, 335, 695, 329, 699, 327, 704])
	a.p("fdbc75", [322, 695, 325, 691, 332, 692])
	# Four thin crown rails and the chromed bumper tipping into the street.
	a.box("0b0b25", 65, 724, 146, 28)
	a.box("35274d", 105, 724, 64, 6)
	a.box("665278", 66, 721, 144, 1.58)
	a.box("d2b9be", 72, 722, 125, .61)
	a.p("231f44", [64, 747, 207, 748, 203, 752, 69, 752])
	a.p("434776", [60, 751, 209, 751, 215, 754, 208, 763, 65, 761, 60, 757])
	a.p("7d75a0", [61, 752, 211, 752, 211, 755, 67, 755])
	a.p("d5b7be", [61, 753, 155, 753, 66, 754])
	a.p("050418", [62, 758, 209, 759, 211, 762, 66, 762])
	a.p("935573", [63, 764, 205, 765, 205, 766, 78, 767])
	a.p("292952", [335, 737, 352, 731, 350, 737, 335, 743])
	a.l("f1c791", [338, 738, 351, 733], 1.)
	a.l("ce94a8", [66, 760, 105, 760], .8)
	a.l("e8bdb0", [112, 752, 164, 752], 1.1)
	a.l("d98e91", [170, 753, 204, 753], 1.1)
	for x in [68, 173]:
		a.box("39192e", x, 725, 35, 21)
		a.l("995066", [x, 745, x + 35, 745], .7)
		for j in 3:
			a.box("741634", x + 1, 727 + 6 * j, 32, 3.65)
	# Recessed green number plate, stainless surround, chromed crest.
	a.box("0a071e", 115, 730, 44, 22)
	a.box("6c5471", 117, 731, 40, 19)
	a.box("142a39", 118, 732, 38, 17)
	a.l("d4a683", [119, 732, 155, 732], .9)
	for i in 7:
		a.box("abaca0", 126 + i * 3, 734, 1.5 if i % 2 else 2., 1.3)
	a.l("cecfae", [123, 738, 126.4, 738, 126.4, 745, 123, 745, 123, 738], .81)
	a.l("dcd4b1", [132.5, 745, 132.5, 738, 129.3, 742.5, 134, 742.5], .82)
	a.l("cecfb4", [141, 738, 144.5, 738, 144.5, 745, 141, 745], .83)
	a.l("cecfb4", [141.5, 741.5, 144.5, 741.5], .8)
	a.l("dcd3b5", [147, 738, 151, 738, 148.7, 745], .82)
	a.l("bec5c2", [136, 742, 138, 742], .89)
	a.p("d2ad93", [131, 724, 137, 726, 143, 724, 137, 729])


func _canopy(a: Coat) -> void:
	a.glow(V(152, 665), 70, "f38c383a", .42)
	a.p("ffbc65", [144, 662, 153, 659, 199, 661, 156, 661])
	a.p("e5935168", [142, 669, 162, 668, 130, 699])
	a.p("e393655f", [91, 710, 177, 705, 151, 709])
	a.l("ffd895", [125, 705, 160, 705], .94)


func _passing(a: Coat) -> void:
	for j in 24:
		var x := 170. + (_train - 170.) * (240. / 452.) + (j - 12) * 16.
		if x < 121. or x > 189.:
			continue
		a.p("ffbe7078", [x, 680, x + 10, 680, x + 4, 696, x - 5, 696])
		a.l("ffdf8b", [x - 5, 698, x + 6, 698], .92)
		a.p("56e1cd75", [x - 9, 706, x + 12, 706, x + 5, 708, x - 15, 709])
	var shine := 168. + 79. * sin(TAU * (_train - 174.) / 452.)
	a.glow(V(shine, 695), 55, "fff1a84f", .68)
	a.glow(V(shine + 11, 708), 57, "56d4e991", .068)


func _rain(a: Coat) -> void:
	# Thin pearlescent trails run off the sill. Broken edge lights
	# suggest beading, especially as the carriage passes.
	for i in 32:
		var x := 76. + 128. * absf(sin(i * 4.173 + 1.))
		var y := 717. - absf(cos(i * 3.287)) * 6.
		a.l("c8baff52", [x, y, x + 1.95, y - .35], .33)
	for i in 38:
		var x := 117. + fmod(i * 13.71, 87.)
		var y := 672. + fmod(i * 5.29, 25.)
		a.l("9cc8e367", [x, y, x + .39, y - .91], .42)
	for i in 18:
		var x := 221. + i * 6.5
		var y := 724. - (x - 221.) * .128
		a.l("d5b8dd63", [x, y, x + .26, y + 2. + 2. * cos(i * 7.)], .49)


func _drops(a: Coat) -> void:
	for i in 9:
		var u := fmod(_time * (.31 + .19 * fmod(4.53 * i, 1.)) + i * .81, 1.)
		var x := 122. + fmod(i * 33.4, 77.) + sin(i * 9.) * 6. * u
		var y := 671. + 29. * smoothstep(.22, 1., u)
		var trail := smoothstep(.47, 1., u) * 12.
		var hue := Color("93ceff", .81 * sin(PI * u))
		a.l(Color(hue, hue.a * .5), [x, y, x + .17 * trail, y - trail], .74)
		a.l(hue, [x - .12, y, x + .3, y + .91], .98)


func _lamp(a: Coat, i: int) -> void:
	if i < 2:
		var x := 69. if i == 0 else 174.
		a.glow(V(x + 16, 735), 60, "ff003d99", .69)
		a.glow(V(x + 16, 735), 40, "fa132d99", .6)
		for j in 3:
			var y := 727. + 6. * j
			a.box("f41529", x, y, 31, 4.)
			a.box("ff5e45", x, y + .63, 30, 2.35)
			a.box("ffcc91", x + 1, y + .63, 28, 1.04)
			a.box("ad0022", x + 17, y, 1., 4.)
		a.l("fa533c", [x, 753, x + 33, 753], 1.6)
		a.p("de2d354f", [x, 718, x + 10, 709, x + 34, 706, x + 30, 716])
		a.l("f95a3d8a", [x + 2, 716, x + 30, 715], .94)
		a._flush()
		a.glass_glint(V(x + 15, 734), 45., Color("ff4535"))
	elif i == 2:
		a.glow(V(181, 650), 38, "ffa336be", .71)
		a.p("ffaa34", [166, 646, 195, 646, 196, 658, 163, 658])
		a.p("ffe27b", [167, 647, 193, 647, 194, 657, 164, 657])
		a.p("ff81294b", [155, 670, 174, 661, 208, 673])
		a.l(BLACK, [169, 649, 174, 649], 1.24)
		a.l(BLACK, [171.5, 649, 171.5, 655], 1.29)
		a.l(BLACK, [175, 655, 177.5, 649, 180, 655], 1.27)
		a.l(BLACK, [176, 653, 179, 653], .91)
		a.l(BLACK, [182, 649, 186, 655], 1.28)
		a.l(BLACK, [182, 655, 186, 649], 1.28)
		a.l(BLACK, [189, 649, 189, 655], 1.26)
	else:
		a.glow(V(346, 718), 59, "ffa54d88", .56)
		a.glow(V(343, 718), 21, "fff3958d")
		a.glow(V(366, 748), 67, "ffeabc40", .26)
		a.p("ffc971", [340, 712, 348, 712, 349, 724, 341, 724])
		a.p("fff3ca", [346, 712, 348, 712, 349, 722, 346, 723])
		a._flush()
		a.glass_glint(V(348, 717), 49., Color("ffcd94"))


func _flasher(a: Coat) -> void:
	a.glow(V(208, 733), 34, "ff8f229b", .65)
	a.p("ffac26", [203, 727, 212, 725, 212, 739, 204, 743])
	a.l("fff999", [205, 729, 210, 728], 1.5)
	a.l("fff999", [205, 734, 210, 733], 1.5)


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
