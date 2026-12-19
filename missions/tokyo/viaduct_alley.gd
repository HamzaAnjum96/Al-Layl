extends "res://src/batch/plane.gd"
## A wet side street under the tracks. Vertical jambs and the lower edges
## of the eaves converge on the same shop at the far end of the lane.
const VANISH := Vector2(361., 670.)
const LAMP := [
	Vector2(445, 624), Vector2(411, 645), Vector2(390, 652), Vector2(53, 630), Vector2(-196, 634)
]
const INK := "080d25"
const SIZES := [1., .68, .43, 1.23, 1.24]
var _broken := {}
var _marks := PackedVector2Array()
var _pass := Glow.new()


class Glow:
	extends "res://src/batch/plane.gd"

	func _paint_plane() -> void:
		glow(V(0, 0), 143, "ffae6464", .18)
		glow(V(-175, 0), 152, "6098ff55", .15)


func _ready() -> void:
	add_child(_pass)


func reset() -> void:
	_marks.clear()
	_broken.clear()
	queue_redraw()


func present(t: float, x: float, reduced: bool) -> void:
	_pass.position = V(x, 520)
	_pass.modulate.a = .51 if reduced else .76 + .24 * cos(t * 5.1)
	_pass.visible = x < 747 and x > -569


func strike(at: Vector2) -> String:
	if at.y > 735.:
		return ""
	for i in LAMP.size():
		if (at - LAMP[i]).length() < 12. * SIZES[i]:
			_broken[i] = true
			queue_redraw()
			return "paper"
	if at.y < 532 or at.x < 163. or at.x > 495.:
		_marks.append(at)
		queue_redraw()
		return "metal"
	if at.x > 395. or at.x < 315.:
		_marks.append(at)
		queue_redraw()
		return "glass" if at.y > 568. else "wood"
	return ""


func _paint_plane() -> void:
	# Flooded cobbles catch warm, broken marks in the doorway.
	g("182852", "51679b", [-389, 485, 580, 485, 580, 761, -389, 761])
	_town()
	_lane()
	_west()
	_shops()
	_street_lights()
	for i in LAMP.size():
		_lantern(i)
	_cables()
	_girders()
	for at in _marks:
		star("d5aa7f", at.x, at.y, 2.74)
		dot("12112a", at.x, at.y, 1.95)


func _town() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 582
	for j in 10:
		var x := 76. + j * 44.
		var y := rng.randf_range(498, 557)
		var w := rng.randf_range(44, 53)
		var color := Color("13265b").lerp(Color("39589b"), rng.randf())
		g(color, Color("4968aa"), [x, y, x + w, y, x + w, 697, x, 697])
		box("11193f61", x, y, 9, 696. - y)
		for r in 13:
			var luma := rng.randf_range(.26, .72)
			for c in 4:
				if rng.randf() > .38:
					var tint := Color("ffc380") if rng.randf() > .62 else Color("7499fd")
					box(Color(tint, luma), x + 11 + c * 8, y + 7 + r * 12, 4, 6)
					box(Color(tint, luma * .46), x + 12 + c * 8, y + 7 + r * 12, 2, 3)
			if r % 3 == 1:
				box("162c5858", x, y + 5 + r * 12, w, 2.)
	for j in [287, 335, 360, 381]:
		box("22336a", j, 611, 30, 84)
		box("3f517f", j + 3, 619, 25, 2.)
		g("fba455", "ffc87b", [j + 6, 626, j + 17, 626, j + 17, 657, j + 6, 657])
		for k in 5:
			box("aa5d53", j + 8, 629 + k * 5, 5 + (k % 2) * 2, 2.3)
		box("1b2750", j, 660, 26, 31)
		for k in 3:
			box("ffb482", j + 4 + 7 * k, 665, 5., 22.)
			box("8c3744", j + 4 + 7 * k, 669, 5., 3.)
	glow(V(353, 639), 127, "578bffc9", .98)
	glow(V(362, 683), 57, "efa16c86", .66)
	glow(V(289, 582), 98, "4871c5a2", 1.4)
	for x in [292, 343, 384]:
		box("141d44", x, 566, 4, 132)
		box("202c56", x - 7, 576, 18, 2)
		l("1b2a52", [x, 621, x + 8, 611, x + 18, 611], 1.5)
		glow(V(x + 14, 613), 18, "ffe5aaad")
		box("ffdc98", x + 10, 612, 8, 1.9)
		box("394780", x + 3, 573, .74, 120)


func _lane() -> void:
	g("3a4579", "18223e", [179, 694, 547, 694, 547, 773, 179, 773])
	glow(V(354, 697), 108, "719aff87", .59)
	for x in [300, 450, 366, 397]:
		l("637cb34d", [x, 695, 361 + (x - 361) * 3., 744], 1.)
	var rng := RandomNumberGenerator.new()
	rng.seed = 51078
	for k in 156:
		var x := rng.randf_range(223., 489.)
		var y := rng.randf_range(695., 759.)
		var hot := absf(fposmod(x + 14., 41.) - 21.)
		var c := Color("ffa255") if hot < 5.3 else Color("82aafe")
		box(
			Color(c, rng.randf_range(.19, .79)),
			x,
			y,
			rng.randf_range(2.2, 13.),
			rng.randf_range(.5, 1.5)
		)
	glow(V(436, 719), 57., "eb873c72", .67)


func _west() -> void:
	g("131637", "222e58", [-392, 505, 235, 509, 235, 734, -392, 734])
	for j in range(-362, 240, 68):
		g("20264e", "080d27", [j, 576, j + 59, 576, j + 59, 712, j, 712])
		box("375278", j + 3, 584, 54, 3.)
		box("141b35", j + 5, 600, 49, 92)
		for k in 14:
			box("334269", j + 8, 603 + k * 6, 41, 1.5)
			box("0b102b", j + 8, 606 + k * 6, 41, 1.5)
		box("070a20", j, 569, 3, 148)
		box("47618c", j + 3, 604, 1.35, 107)
		box("ffaa68", j + 7, 590, 21, 2.)
		glow(V(j + 12, 590), 34, "db726060", .6)
		box("162040", j, 709, 58, 18)
		box("4a5a87", j, 709, 58, 1.2)
	g("090f2e", "1e2753", [190, 468, 316, 590, 316, 698, 190, 727], 0)
	for i in range(5):
		var x := 198. + i * 24.
		var a := 482. + i * 23.
		g("181e40", "394778", [x, a, x + 17, a + 18, x + 17, 678., x, 682.])
		g("202a4f", "101631", [x, a, x + 17, a + 18, x + 17, a + 30, x, a + 14])
		l("5b72ab", [x, a, x + 17, a + 18], 1.)
		l("1b2446", [x, a + 20, x, 712. - i * 4.], 3.5)
		var y := 601. + i * 9.
		var hue := Color("fab869") if i % 2 else Color("7194d8")
		g(hue, Color("423e63"), [x + 4, y, x + 18, y + 5, x + 18, 668, x + 4, 669])
		l("151c3f", [x + 11, y + 2, x + 11, 669], 2.)
		box("151c3f", x + 3, y + 16, 15, 2)
		l("e29b762b", [x + 19, y, x + 18, 681.], 1.4)
	# Tall brass blade for the little corner bar, with descending lights.
	g("151739", "582a42", [261, 553, 281, 547, 281, 630, 261, 633])
	box("f27648", 263, 558, 16, 65.)
	for i in 8:
		var a := 561 + i * 8
		box("ffcb7e", 264, a, 14, 6.)
		box("814354", 267, a + 1, 9 - (i % 3) * 2, 2.)
		box("894057", 269 + i % 4, a, 1.5, 6.)
	glow(V(271, 590), 41, "e9744578", 1.55)
	glow(V(291, 656), 66, "678aff6a", 1.27)


func _shops() -> void:
	# Four tiled eaves, successively nearer the viaduct.
	for j in 4:
		var ratio: float = [.222, .371, .614, 1.][j]
		var rim := V(554, 538)
		var upper := VANISH.lerp(rim, ratio)
		var sill := VANISH.lerp(V(554, 739), ratio)
		var x := upper.x
		var y := upper.y
		var w := 98. * ratio
		var face := Color("18244a").lerp(Color("0d0f26"), ratio)
		g(
			face,
			Color("4e2c38"),
			[x, y, x + w, y - 82 * ratio, x + w, sill.y + 17 * ratio, x, sill.y]
		)
		g(
			"522842",
			"f5743a",
			[
				x + 4 * ratio,
				y + 9 * ratio,
				x + w,
				y - 62 * ratio,
				x + w,
				y + 19 * ratio,
				x + 4 * ratio,
				y + 72 * ratio
			]
		)
		for k in 5:
			var u := x + k * w * .2
			var v := y + 8 * ratio - k * 13.5 * ratio
			l("191427", [u, v, u, v + 71 * ratio], 3. * ratio)
			l("f9af51", [u + 2 * ratio, v, u + 2 * ratio, v + 71 * ratio], 1.4 * ratio)
		var awning := VANISH.lerp(V(538, 574), ratio)
		var a := awning.x
		var b := awning.y
		var e := sill.y
		g("592337", "f8a351", [x, b + 10 * ratio, x + w, b - 39 * ratio, x + w, e, x, e])
		for k in 8:
			var u := x + k * w * .125
			var v := b + 10 * ratio - k * 6.2 * ratio
			l("271021", [u, v, u, e], 3. * ratio)
			l("ffcc68", [u + 2 * ratio, v + 7 * ratio, u + 2 * ratio, e], 1.1 * ratio)
		l("743834", [x, b + 68 * ratio, x + w, b + 42 * ratio], 4. * ratio)
		g(
			"241429",
			"a53531",
			[x, b + 38 * ratio, x + w, b - 11 * ratio, x + w, b + 5 * ratio, x, b + 75 * ratio]
		)
		g(
			"26274d",
			"0a0f2b",
			[
				a,
				b,
				a + w,
				b - w * .58,
				a + w + 6 * ratio,
				b - w * .58 + 16 * ratio,
				a + 7 * ratio,
				b + 18 * ratio
			]
		)
		l("6c70a7", [a, b, a + w, b - w * .58], 1.61 * ratio)
		l(
			"ffb156",
			[a + 7 * ratio, b + 18 * ratio, a + w + 6 * ratio, b - w * .58 + 16 * ratio],
			2.36 * ratio
		)
		for k in 12:
			var u := a + k * w / 12.
			var v := b - k * w * .58 / 12.
			l("414168", [u, v, u + 8 * ratio, v + 15 * ratio], 2.4 * ratio)
			l("080c21", [u + 2 * ratio, v + 3 * ratio, u + 9 * ratio, v + 16 * ratio], 1.38 * ratio)
		g(
			"30437a",
			"090f26",
			[
				x - 9 * ratio,
				e - 12 * ratio,
				x + w,
				e - 3 * ratio,
				x + w,
				e + 18 * ratio,
				x - 9 * ratio,
				e + 4 * ratio
			]
		)
		glow(V(x + 19 * ratio, b + 69 * ratio), 53 * ratio, "ff813b7b", 1.53)


func _street_lights() -> void:
	# Paint the columns of light a second time on the worn cobbles.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8154
	for i in [266, 309, 353, 363, 372, 407, 443, 461]:
		var hue := Color("f98c62") if i > 360 and i != 372 else Color("82baff")
		glow(V(i, 710), 26, Color(hue, .51), 1.19)
		for k in 10:
			var w := rng.randf_range(2., 12.)
			var u: float = i + rng.randf_range(-5., 5.)
			box(
				Color(hue, rng.randf_range(.14, .71)),
				u - w * .5,
				696. + k * 2.5,
				w,
				rng.randf_range(.72, 1.58)
			)
	# A few points of pure sodium light disappear behind the girder.
	for x in [216, 243, 254, 287]:
		var y: float = 605. + (x - 216) * .39
		box("181837", x - 4, y - 1, 7, 10)
		box("ff7b44", x - 3, y, 5., 7.)
		box("ffd578", x - 2, y, 2., 5.)
		glow(V(x, y + 5), 18, "ff8045b0")
	for x in [400, 423, 463]:
		var y: float = 670. - (x - 400) * .61
		l("1b1831", [x, y + 4, x + 22, y - 3], .8)
		for k in 3:
			var u: float = x + k * 7
			var v: float = y - k * 2.2 + 6.
			dot("ffbc66", u, v, 1.84)
			glow(V(u, v), 13, "ff87448f")
	# A-board and crates against the wall.
	p("141632", [450, 716, 456, 685, 469, 686, 472, 716])
	p("854237", [455, 708, 457, 687, 467, 688, 466, 709])
	for k in 6:
		box("eda86c", 458, 689 + k * 3, 6 - k % 3, 1.1)
	for i in 2:
		var y := 695. + i * 9.
		box("09152e", 295, y, 15, 8)
		for j in 2:
			box("364476", 296, y + 1 + j * 3.5, 13., 1.4)
	box("122344", 294, 690, 18, 5.)
	box("7796c5", 295, 690, 15, .8)


func _lantern(i: int) -> void:
	var a: Vector2 = LAMP[i]
	var r: float = SIZES[i]
	place(a, 0., V(r, r))
	l("110e24", [0, -14, 0, -38, 22, -52], 1.82)
	box("060e21", -5, -17, 10, 4)
	if _broken.has(i):
		p("591c2a", [-4, -14, 5, -14, 7, -4, 2, -8, -1, -2, -5, -7])
	else:
		glow(V(0, 0), 56, "ff63329b", 1.29)
		g("bd2931", "fb7932", [-6, -13, 6, -13, 10, -9, 10, 8, 6, 13, -6, 13, -10, 8, -10, -9])
		glow(V(-2, 0), 23, "ffe357df", 1.37)
		for j in range(-9, 10, 3):
			box("a8383388", -9, j, 18, .73)
		box("191326", -5, 13, 10, 3)
		box("fff391", -5, -6, 2, 12)
		glow(V(0, 1), 21, "ffb03097")
		glow(V(-1, 74), 38, "f9954c82", .32)
	place(Vector2.ZERO)


func _cables() -> void:
	for i in [1, 2, 3, 5, 8]:
		var line := PackedVector2Array()
		for j in 31:
			var f := j / 30.
			line.append(V(193. + f * 336., 509. + i * 8.0 - 6 * f + (124. + i * 9.) * f * (1. - f)))
		stroke(line, Color("0b1634bb"), .94 if i % 2 else 1.72)


func _girders() -> void:
	box(INK, -386, 505, 951, 18)
	box("282f51", -386, 512, 951, 2.)
	box("374773", -386, 519, 951, 1.14)
	for i in range(-373, 560, 34):
		box("14172e", i, 522, 7, 8)
		box("354164", i + 1, 523, 5, 3)
		box("555677", i + 1, 515, 2.6, 2.12)
	for x in [-254, 91, 512]:
		for side in [-1., 1.]:
			place(V(x, 520), 0., V(side, 1.))
			p(INK, [0, 0, 154, 0, 112, 6, 72, 21, 48, 46, 21, 97, 11, 112, 0, 113])
			l("31365a", [129, 4, 98, 11, 68, 26, 40, 57, 19, 98], 2.5)
			l("101634", [128, 5, 98, 12, 68, 27, 40, 58, 19, 99], 1.)
			l("111630", [46, 6, 46, 51], 5.)
			l("070c23", [70, 8, 70, 28], 4.)
			for i in 6:
				var angle := i * .24 + 3.31
				var point := V(127, 115) + Vector2.from_angle(angle) * 113.
				box("4e506c", point.x, point.y, 1.8, 2.12)
			place(Vector2.ZERO)
		g("070d23", "141731", [x - 21, 516, x + 21, 516, x + 14, 721, x - 14, 721], 0)
		box("353557", x - 12, 538, 2.3, 170)
		box("343c60", x + 10, 539, 2.2, 163)
		for i in 10:
			box("667399", x - 13, 547 + i * 16, 1.75, 2.1)
		box("0b0c20", x - 23, 698, 46, 29)
		box("3b4573", x - 23, 699, 46, 1.44)
		box("0b0d1b", x - 27, 716, 54, 15)
		box("4a526e", x - 25, 718, 51, 1.7)
		l("91604c", [x - 16, 557, x - 15, 708], .9)
