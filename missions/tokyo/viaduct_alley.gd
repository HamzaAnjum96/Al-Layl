extends "res://src/batch/plane.gd"
## A wet side street under the tracks. Vertical jambs and the lower edges
## of the eaves converge on the same shop at the far end of the lane.
const VANISH := Vector2(361., 670.)
const LAMP := [
	Vector2(445, 624), Vector2(411, 645), Vector2(390, 652), Vector2(53, 630), Vector2(-196, 634)
]
const INK := "080d25"
const SIZES := [1., .68, .43, 1.23, 1.24]
var bath := Baths.new()
var _broken := {}
var _marks := PackedVector2Array()
var _pass := Glow.new()
var _steam := ShaderMaterial.new()
const STEAM = preload("res://missions/new_york/street_steam.gdshader")
var _circuit := {}


# The bathhouse at the end of the alley closes independently of the
# foreground. Only this small rectangle redraws as the shutter rolls down.
class Baths:
	extends "res://src/batch/plane.gd"
	const SIGN := Rect2(331., 634., 47., 26.)
	const DOOR := Rect2(331., 660., 47., 34.)
	var cut := INF
	var travel := 0.
	var _now := 0.
	var _holes := PackedVector2Array()
	var _metal := PackedVector2Array()

	func reset() -> void:
		cut = INF
		travel = 0.
		_holes.clear()
		_metal.clear()
		queue_redraw()

	func present(t: float) -> void:
		_now = t
		if cut == INF:
			return
		var age := t - cut
		var next := clampf(age * age * 3.52, 0., 1.)
		if age > .533 and age < .78:
			next -= .079 * sin((age - .533) * PI / .247)
		if next != travel:
			travel = next
			queue_redraw()

	func strike(at: Vector2) -> String:
		if SIGN.has_point(at):
			if cut == INF:
				cut = _now
				queue_redraw()
				return "neon"
			return "metal"
		if DOOR.has_point(at):
			if at.y < 660. + travel * 34.:
				_metal.append(at - Vector2(0., travel * 34.))
				queue_redraw()
				return "metal"
			_holes.append(at)
			queue_redraw()
			return "glass"
		return ""

	func _paint_plane() -> void:
		# Glazed blue tiles, a brass lintel and the hot spring steam crest.
		box("131b44", 330., 647., 49., 48.)
		g("ab4840", "ffca73", [332, 660, 377, 660, 377, 693, 332, 693])
		for j in 4:
			var a := 332. + 11. * j
			box("532e43", a, 659., 1.84, 34.)
			box("ffebbe", a + 2., 666., .82, 24.)
			box("48304e", a, 689., 11., 4.)
			box("442040", a, 670., 11., .79)
			box("442040", a, 682., 11., .79)
			p("ffeacf50", [a + 2., 679., a + 9., 667., a + 9., 673., a + 2., 685.])
		box("341d41", 332., 662., 45., 7.)
		for j in 5:
			box("9a2256", 333 + 8.7 * j, 661., 7.8, 7.)
			box("e94b50", 333 + 8.7 * j, 661., 7.8, 1.1)
		for at in _holes:
			star("ffeba8", at.x, at.y, 3.4)
			dot("331735", at.x, at.y, 1.84)
		var edge := travel * 34.
		if edge > .001:
			g("19214a", "465883", [332, 660, 377, 660, 377, 660 + edge, 332, 660 + edge])
			for j in range(0, int(edge), 3):
				box("222949", 332., 660. + edge - j, 45., 1.36)
				box("7496bd", 332., 660. + edge - j, 45., .44)
			box("101735", 331., 658. + edge, 47., 2.)
			for at in _metal:
				star("8e96b6", at.x, at.y + edge, 2.4)
				dot("040923", at.x, at.y + edge, 1.9)
		box("332b49", 327., 655., 55., 5.)
		box("7794c5", 328., 655., 53., .82)
		box("100c27", 329., 659., 52., 1.42)
		for i in 13:
			box("635471", 329. + i * 4., 657., 3.5, 1.3)
		box("17244d", 331., 636., 47., 19.)
		var lit := cut == INF
		var neon := "ffdc93" if lit else "5b5370"
		box("8b1b3d" if lit else "1e2243", 333., 637., 43., 17.)
		l("ff524b" if lit else "4a3659", [334, 638, 375, 638, 375, 653, 334, 653, 334, 638], .7)
		l(neon, [346., 647., 348., 650., 351., 651., 358., 651., 361., 650., 363., 647.], .93)
		for i in 3:
			var u := 350. + 4.16 * i
			l(neon, [u, 647., u + .67, 645., u - .85, 642., u + .51, 639.7], .93)
		if lit:
			glow(V(354, 645), 45., "fd534978", .68)
			box("ff8244", 333., 654., 43., .87)
		if travel < 1.:
			glow(V(354, 680), 38., Color("ffad6a", .43 * (1. - travel)), .68)
			glow(V(354, 696), 40., Color("ffa56a", .73 * (1. - travel)), .29)
			for j in 9:
				var u := 354. + sin(j * 3.7) * 15.
				box(Color("ffc16c", (1. - travel) * .85), u, 696. + j * 2.5, 8., .93)
		glow(V(345, 660), 115., "6294f65c", .72)
		glow(V(347, 681), 89., "6d9cee52", .38)


class Glow:
	extends "res://src/batch/plane.gd"

	func _paint_plane() -> void:
		glow(V(0, 0), 143, "ffae6464", .18)
		glow(V(-175, 0), 152, "6098ff55", .15)


func _ready() -> void:
	add_child(bath)
	# The bathhouse flue uses the same small vapour pass as the stair valves.
	_steam.shader = STEAM
	_steam.set_shader_parameter("lamp", .42)
	var plume := Polygon2D.new()
	plume.material = _steam
	plume.polygon = pts([-128, 0, 73, 0, 73, -160, -128, -160])
	plume.position = V(337, 623)
	plume.scale = V(.34, .46)
	add_child(plume)
	add_child(_pass)


func reset() -> void:
	_marks.clear()
	_broken.clear()
	_circuit.clear()
	bath.reset()
	queue_redraw()


func present(t: float, x: float, reduced: bool, beam := 1.) -> void:
	bath.present(t)
	_steam.set_shader_parameter("clock", 2. if reduced else .75 * t + 2.)
	_pass.position = V(x, 520)
	_pass.modulate.a = beam * (.51 if reduced else .76 + .24 * cos(t * 5.1))
	_pass.visible = x < 747 and x > -569


func strike(at: Vector2) -> String:
	if at.y > 735.:
		return ""
	for i in LAMP.size():
		if (at - LAMP[i]).length() < 12. * SIZES[i]:
			_broken[i] = true
			queue_redraw()
			return "paper"
	var shop := bath.strike(at)
	if not shop.is_empty():
		if shop == "neon":
			queue_redraw()
		return shop
	return _facade_hit(at)


func _facade_hit(at: Vector2) -> String:
	if Rect2(261., 549., 20., 83.).has_point(at):
		var lamp := 0 if at.y < 590. else 1
		_circuit[lamp] = true
		queue_redraw()
		return "neon"
	if at.y < 547. or at.x < 163. or at.x > 495. or Rect2(318., 713., 127., 4.).has_point(at):
		_marks.append(at)
		queue_redraw()
		return "metal"
	for x in [292, 323, 384]:
		if at.distance_to(V(x + 14., 613.)) < 5.:
			_circuit[x] = true
			queue_redraw()
			return "glass"
	if at.y >= 694. and at.x >= 315. and at.x <= (445. if at.y >= 709. else 395.):
		return "water"
	_marks.append(at)
	queue_redraw()
	return "glass" if at.y > 568. else "wood"


func _paint_plane() -> void:
	# Flooded cobbles catch warm, broken marks in the doorway.
	g("182852", "51679b", [-389, 485, 580, 485, 580, 761, -389, 761])
	_town()
	_lane()
	_west()
	_shops()
	_street_lights()
	_counter()
	for i in LAMP.size():
		_lantern(i)
	_scatter()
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
	# Recurring balconies, maintenance ladders and signs down the far block.
	for x in [307., 366., 420.]:
		box("1e2e5d", x, 568., 2.41, 111.)
		box("4769af", x + 1.94, 568., .84, 106.)
	for y in [556., 583., 610.]:
		box("182a5a", 282., y, 163., 1.9)
		box("6379a6", 282., y + 1.83, 163., .85)
		box("252f67", 282., y - 7., 163., .74)
		for j in 35:
			box("1e2b59", 283. + j * 4.6, y - 7., .67, 7.)
	for i in 4:
		var x := 301. + i * 27.
		g("1c315e", "10173c", [x, 622., x + 26., 622., x + 26., 695., x, 695.])
		box("6487bd", x, 622, 26, .86)
		for j in 3:
			box("c47554", x + 3. + j * 7, 628., 6., 22.)
			box("fcc77a", x + 4. + j * 7, 632., 4., 17.)
		box("171d40", x + 2, 639, 23, .91)
		box("141b42", x, 652, 27, 6.)
		box("bd5c54", x + 1, 653., 26., 1.3)
		for j in 3:
			box("ffb482", x + 4 + 7 * j, 665, 5., 22.)
			box("8c3744", x + 4 + 7 * j, 669, 5., 3.)
			box("97514d", x + 4 + 7 * j, 683, 5., 1.25)
	for i in 2:
		var x := 344. + 45. * i
		box("182c5a", x, 579. + i * 11, 8., 29.)
		box("dd5e57" if i == 0 else "ef9f4b", x + 1., 581. + i * 11, 6., 25.)
		for j in 5:
			box("ffdca1", x + 2., 582. + i * 11 + 5. * j, 4., 2.3)
	box("121d3d", 332., 624., 10., 11.)
	box("5871a0", 333., 624., 2., 11.)
	box("162345", 330., 621., 14., 4.)
	box("b6917b", 331., 621., 12., .7)
	glow(V(349, 591), 64, "db5c7b64", 1.7)
	glow(V(353, 601), 162., "5780e2a2", .75)
	glow(V(353, 653), 135., "799aed98", .65)
	glow(V(289, 582), 98, "4871c5b9", 1.4)
	for x in [292, 323, 384]:
		box("141d44", x, 566, 4, 132)
		box("202c56", x - 7, 576, 18, 2)
		l("1b2a52", [x, 621, x + 8, 611, x + 18, 611], 1.5)
		box("26365e", x + 9, 611, 10, 3.2)
		if not _circuit.has(x):
			glow(V(x + 14, 613), 19., "ffe5aabf")
			box("ffdc98", x + 10, 612, 8, 1.9)
			g("ffc0763d", "af886000", [x + 10, 614, x + 18, 614, x + 26, 637, x + 1, 637])
		box("394780", x + 3, 573, .74, 120)


func _lane() -> void:
	g("303f71", "101735", [179, 694, 547, 694, 547, 728, 179, 728])
	glow(V(354, 697), 108, "739bea5e", .59)
	for j in 7:
		var ny := 696. + pow(j, 1.53) * 2.57
		box("1b254f5a", 289., ny, 177., .81)
		box("8eb3e252", 289., ny + .79, 177., .41)
	for x in [300, 450, 366, 397]:
		l("637cb34d", [x, 695, 361 + (x - 361) * 3., 744], 1.)
	var rng := RandomNumberGenerator.new()
	rng.seed = 51078
	for k in 216:
		var x := rng.randf_range(223., 489.)
		var y := rng.randf_range(695., 735.)
		var hot := absf(fposmod(x + 14., 41.) - 21.)
		var c := Color("ffa255") if hot < 5.3 else Color("82aafe")
		box(
			Color(c, rng.randf_range(.08, .58)),
			x,
			y,
			rng.randf_range(2.2, 13.),
			rng.randf_range(.5, 1.5)
		)
	# Runoff meets the street at a shallow, slotted trench drain.
	box("090f29", 318., 713., 127., 3.6)
	box("69789b", 318., 713., 127., .57)
	for i in 43:
		var u := 319. + i * 2.9
		l("3a4869", [u, 715.9, u + (365. - u) * .059, 713.4], .8)
	for i in [320., 351., 382., 413.]:
		box("52638b", i, 713., 1.76, 3.6)
	box("455981", 318., 716., 127., .68)
	if not _broken.has(0):
		glow(V(436, 719), 57., "eb873c4d", .49)
	for i in 15:
		var x := 283. + sin(31.84 * i) * 80. + i * 8.
		var y := 694. + fposmod(i * 7.1, 25.)
		var w := 3.3 + (y - 694.) * .23
		g("6f91da00", "b9d7ffbd", [x - w, y, x, y, x, y + .62, x - w, y + .62], 0)


# Narrow after-hours counter in the shadow of the trestle. A cool blind
# cuts into the warm light so the courier's red case stays the brightest red.
func _counter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 37517
	g("07091e", "41273a", [104, 572, 190, 572, 190, 719, 104, 719])
	g("8e3832", "fca949", [113, 597, 182, 597, 182, 680, 113, 680])
	box("51172c", 111, 621, 70, 1.9)
	for k in 3:
		var y := 632 + k * 11
		for i in 11:
			var x := 113 + i * 4
			if rng.randf() < .24:
				box("572036", x, y - 1.2, 3., 1.2)
				box("e79141", x, y - 1.64, 3., .5)
				continue
			var h := rng.randf_range(3.3, 8.)
			var ink := "492435" if rng.randf() < .5 else "8c332d"
			box(ink, x, y - h * .68, 3., h * .68)
			box(ink, x + .72, y - h, 1.41, h)
			box("eb904d", x + .5, y - 3, 1.9, 1.73)
			box("ffd183", x + .3, y - h * .78, .49, h * .42)
		box("401c2a", 110, y, 56, 1.7)
		box("ffc273", 112, y, 45, .55)
	g("643035", "140f26", [110, 662, 166, 662, 166, 713, 110, 713])
	for i in 12:
		var x := 113 + i * 4
		box("2d1726", x, 666, 2.3, 44)
		box("af534732", x, 666, .76, 36)
	box("280f21", 110, 660, 52, 5.)
	box("ffc276", 114, 660, 45, 1.16)
	for x in [118, 126, 153]:
		p("3e1828", [x - 3, 656, x + 3, 656, x + 1, 660, x - 2, 660])
		box("ffcf79", x - 3, 656, 5, .59)
		l("592132", [x + 1., 657., x + 2.6, 651.], .59)
	for x in [124, 143]:
		box("110e21", x, 679, 12, 4)
		box("c65436", x, 679, 11, .68)
		for i in 2:
			box("100d22", x + 2 + i * 7, 683, 1.76, 27)
		box("130d22", x, 696, 11, 1.)
	# Slatted glass and side jamb.
	g("bd5039", "ffc061", [161, 607, 182, 607, 182, 708, 161, 708])
	for i in 5:
		box("2a1224", 161 + i * 5, 609, 2, 100)
	for i in 8:
		box("4b1822", 161, 619 + i * 12, 22, 1.34)
	box("120e26", 157, 603, 4, 110)
	box("ff9850", 160, 622, .61, 83)
	box("0a0e28", 181, 584, 9, 130)
	box("ab573e", 181, 610, 1.16, 102)
	glow(V(147, 646), 44, "fe8b3573")
	glow(V(170, 672), 35, "ff732d60", 1.8)
	# A blue noren suspended from the eave.
	for k in 5:
		var x := 111 + k * 14
		var y := 625. + sin(k * 2.43) * 1.4
		g("0c0f25", "263079", [x, 598, x + 13, 598, x + 12, y, x - 1, y - .74])
		l("dc744569", [x - 1, y - 1, x + 11.8, y - .31], .6)
		l("ae947d", [x + 2., y - 8, x + 8., y - 8], .7)
		l("c3a579", [x + 2.6, y - 7.1, x + 5, y - 5.3, x + 7.3, y - 7.1], .63)
		for j in 2:
			var u := x + 4. + j * 2.2
			l("ddb784", [u, y - 9.2, u - .57, y - 10.84, u + .35, y - 12.], .45)
	# Scalloped tiles pick up thin silver traces from the opposite bank.
	g("121332", "26325e", [110, 567, 190, 567, 195, 591, 102, 591])
	box("516186", 110, 567, 80, .87)
	box("0c1024", 102, 590, 93, 12)
	for i in 15:
		var x := 105 + i * 6
		var top := 112. + i * 5.35
		l("070d22", [top, 569, x, 590], 2.2)
		l("3a4b76", [top + 1, 568., x + 1, 590], .95)
		l("7e9eda86", [top + 1., 568., lerpf(top, x, .3) + 1., 574.], .53)
		box("343259", x, 591, 5., 4.)
		box("6886bc", x, 591, 4., .62)
		box("895349", x + 1, 594, 4., .66)
	box("533043", 106, 598, 79, 1)
	box("11132c", 102, 710, 89, 8)
	box("ae6651", 104, 710, 79, .81)
	box("402e43", 112, 717, 73, 1.4)
	glow(V(159, 722), 60, "ff772e67", .33)
	for j in 54:
		box(
			Color("ffbb57", rng.randf_range(.14, .59)),
			rng.randf_range(115., 182.),
			rng.randf_range(718., 733.),
			rng.randf_range(1., 9.),
			rng.randf_range(.42, 1.13)
		)
	_bamboo(V(189, 721), .92)
	_bamboo(V(481, 722), 1.12)
	_bamboo(V(290, 701), .48)
	_bamboo(V(260, 709), .61)


func _bamboo(at: Vector2, s: float) -> void:
	place(at, 0., V(s, s))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x)
	for j in 8:
		var x := rng.randf_range(-15., 14.)
		var y := rng.randf_range(-52., -23.)
		l("111632", [0, -10, x, y], 1.1)
		for k in 5:
			var dx := rng.randf_range(-10., 10.)
			var dy := rng.randf_range(-8., 5.)
			var u := x * (1. - k * .1)
			var v := y + k * 2.86
			var ink := "658049" if j < 3 else "162e39"
			p(
				ink,
				[u, v, u + dx * .5, v + dy * .5 - 2, u + dx, v + dy, u + dx * .5, v + dy * .5 + .49]
			)
			if dx < 0.:
				l("e6b1519e", [u + dx * .51, v + dy * .51 - 2., u + dx, v + dy], .51)
	g("37315a", "0c102b", [-10, -15, 10, -15, 7, 0, -7, 0], 0)
	box("080d21", -12, -17, 23, 3)
	box("ae8066", -12, -17, 14, .84)
	l("c0764c", [-9, -14, -7, -1], .73)
	place(Vector2.ZERO)


# Paint the shelter over the bar row in perspective. Slats, reflected neon
# on black wood, and hot lamp light narrow into the steam at the far end.
func _eaves() -> void:
	g("201c41", "070d29", [190, 565, 314, 628, 314, 640, 190, 594])
	for i in 17:
		var x := 191. + i * 7.
		var y := 568. + i * 3.5
		var h := 22. - i * .76
		l("374677", [x, y, x - 4, y + h], 2.4)
		l("7096d782", [x, y, x - 4, y + h], .43)
	l("0c0e25", [187, 589, 314, 637], 4.8)
	l("915673", [187, 590, 314, 638], .73)
	for i in 5:
		var x := 198. + i * 24.
		var y := 601. + i * 9.
		var r := 1. - i * .135
		for j in 4:
			box("1a153368", x + 4, y + 12 + j * 11 * r, 14, .89)
		g("08091e8d", "12143211", [x, y, x + 18, y + 6, x + 18, y + 30 * r, x, y + 24 * r])
		g("12234a00", "1e2655c9", [x, 652, x + 18, 653, x + 18, 671, x, 672])
		l("db955b", [x + 3, y + 9, x + 3, 668], .58)
		l("697fba", [x - 3, y - 13, x - 3, 717 - 4 * i], .61)
		for k in 4:
			var v := 595. + i * 9 + k * 18 * r
			box("1b213e", x - 4, v, 5.1, 1.9)
			box("9b7386", x - 3, v, 3.4, .58)
	glow(V(312, 657), 62, "82b1ff50", 1.45)
	glow(V(235, 638), 53, "f86b412f", 1.73)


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
		# Gather blue shadow beneath the overhang and on the steel shutter.
		g("060a2282", "14234600", [j + 4, 595, j + 54, 595, j + 54, 674, j + 4, 648])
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
	_eaves()
	# Tall brass blade for the little corner bar, with descending lights.
	g("151739", "582a42", [261, 553, 281, 547, 281, 630, 261, 633])
	box("160f29", 262, 555, 18, 72.)
	# Hand-lettered スナック on two separate fluorescent strips.
	for i in 2:
		var y := 557. + i * 34.
		var on := not _circuit.has(i)
		var ink := "8f2942" if on else "464261"
		box("f2773e" if on else "222440", 263, y, 16., 33.)
		box("ffbf78" if on else "242441", 264, y + 1., 14., 31.)
		if i == 0:
			l(ink, [267, 562, 275, 562, 273, 567, 266, 572], 1.56)
			l(ink, [272, 567, 276, 572], 1.58)
			l(ink, [266, 579, 276, 579], 1.66)
			l(ink, [272, 576, 272, 582, 268, 586], 1.68)
		else:
			l(ink, [266, 596, 267, 599], 1.38)
			l(ink, [270, 595, 271, 598], 1.41)
			l(ink, [275, 596, 273, 601, 269, 604], 1.41)
			l(ink, [270, 609, 269, 612, 266, 615], 1.61)
			l(ink, [269, 611, 275, 611, 273, 616, 268, 620], 1.64)
		if on:
			glow(V(271, y + 16.), 39, "ea683c7f", 1.12)
		box("614353", 262., y - 1., 18., .86)
	glow(V(291, 656), 66, "678aff6a", 1.27)
	# A service ledge and drain pipes support the compressors.
	g("162043", "070e27", [217, 679, 314, 685, 314, 699, 217, 717])
	for i in 6:
		var x := 219. + i * 18.
		var y := 713. - i * 3.24
		l("455577", [x, 684 + i * .4, x, y], .47)
		for j in 4:
			box("36446661", x + 3 + j * 3., 686. + i * .5, 1.64, maxf(.2, y - 687. - i * .5))
	l("652f4564", [220, 711, 312, 695], 1.2)
	l("839fbd", [218, 686, 312, 686], .64)
	for i in 5:
		if i == 2:
			continue
		var x := 220 + 20 * i
		var y := 672 + i * 2
		var w := 16. - 1.76 * i
		p("19244a", [x - 2, y - 3, x + w - 3, y - 3, x + w, y, x, y])
		box("121a38", x, y, w, 11.)
		box("374674", x + .7, y + 1., w - 2., 8.)
		for k in 3:
			box("121b3a", x + 1.7, y + 2 + 2 * k, w - 4., 1.1)
		box("b49586", x + .61, y + 1., w - 2., .5)
		l("293960", [x + w - 1., y - 9., x + w - 1., y - 3., x + w - 4., y], .98)
	for y in [670., 688., 698.]:
		l("081330", [217., y, 310., y - .37 * (y - 670.)], 1.47)
	l("405082", [217., 697., 310., 687.], .75)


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
		for i in 6:
			var u := x + 2. + i * w * .17
			var v := b + 43. * ratio - i * 8.5 * ratio
			l("521e2f", [u, v, u, v + ratio * 22.], 1.28 * ratio)
			l(
				"f58048",
				[u + ratio * 1.4, v + 5 * ratio, u + ratio * 1.4, v + ratio * 14.],
				1.27 * ratio
			)
		for row in range(1, 4):
			var v := e - 16 * ratio - .07 * w - row * 15.1 * ratio
			l("471e29", [x, v, x + w, v - 4. * ratio], 1.6 * ratio)
			l("ffcb6951", [x, v + ratio, x + w, v - 3. * ratio], .84 * ratio)
		# Light gathers along the bottom of the paper shades. The rafters
		# and split red valance cast a cooler shadow on the upper frame.
		g(
			"070b296e",
			"351a2700",
			[x, b + 41 * ratio, x + w, b - 11 * ratio, x + w, e - 13 * ratio, x, e - 11 * ratio]
		)
		for i in 6:
			var u := x + i * w / 6.
			var v := b + 41. * ratio - i * 8.5 * ratio
			var width := 14. * ratio
			var high := (20. + 2.56 * sin(i + j)) * ratio
			g(
				"72153a",
				"d43931",
				[u, v, u + width, v - 7 * ratio, u + width, v + high - 6 * ratio, u, v + high]
			)
			l("ff8745", [u, v + high, u + width, v + high - 6 * ratio], .74 * ratio)
			l(
				"8d2344",
				[u + width * .75, v + 4 * ratio, u + width * .7, v + high - 7 * ratio],
				2.1 * ratio
			)
			dot("ffb56c", u + width * .39, v + 8.32 * ratio, 2.2 * ratio)
		l("1a1430", [x, e - 12 * ratio, x + w, e - 3 * ratio], 4 * ratio)
		l("dd7349", [x, e - 14 * ratio, x + w, e - 5 * ratio], .84 * ratio)
		glow(V(x + 19 * ratio, b + 69 * ratio), 58 * ratio, "ff813b6e", 1.32)


func _street_lights() -> void:
	# Paint the columns of light a second time on the worn cobbles.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8154
	for i in [266, 309, 353, 363, 372, 407, 443, 461]:
		var hue := Color("f98c62") if i > 360 and i != 372 else Color("82baff")
		# Keep sampling the same flecks after a shot. A dead source
		# changes their brightness, never the pattern of neighbouring pools.
		var energy := 1.
		match i:
			266: energy = .56 * float(not _circuit.has(0)) + .44 * float(not _circuit.has(1))
			309: energy = float(not _circuit.has(292))
			353: energy = float(is_inf(bath.cut))
			363: energy = float(not _circuit.has(323))
			372: energy = float(not _circuit.has(384))
			407: energy = float(not _broken.has(1))
			443: energy = float(not _broken.has(0))
		glow(V(i, 710), 26, Color(hue, .51 * energy), 1.19)
		for k in 25:
			var w := rng.randf_range(1., 10.)
			var u: float = i + rng.randf_range(-7., 6.)
			box(
				Color(hue, energy * rng.randf_range(.12, .61)),
				u - w * .5,
				696. + k * 1.35,
				w,
				rng.randf_range(.31, 1.29)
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
	l("d38f5f", [451, 714, 456, 685, 469, 686, 472, 716], .92)
	g("562035", "772d2e", [455, 708, 457, 687, 467, 688, 466, 709])
	box("fff2af", 458, 689, 7., 1.)
	for k in 5:
		box("ffce7c", 458. - k * .33, 692 + k * 3, 4.7 - k % 3, .85)
		box("ffb26e", 464. - k * .33, 692 + k * 3, 1.3, .93)
	for i in 2:
		var y := 695. + i * 9.
		box("09152e", 295, y, 15, 8)
		for j in 2:
			box("364476", 296, y + 1 + j * 3.5, 13., 1.4)
	box("122344", 294, 690, 18, 5.)
	box("7796c5", 295, 690, 15, .8)


# Blue light from the end of the lane reaches the wet stone from above.
# Narrowing the warm washes towards the grate leaves the lit exit readable.
func _scatter() -> void:
	g("0c112b94", "070b2400", [120, 520, 504, 520, 504, 594, 120, 594])
	for k in 3:
		var x := 341. + 40. * k
		g("839cff00", "8abaff24", [x, 527, x + 16, 527, x - 49, 659, x - 76, 659])
		g("8abaff24", "98ceff00", [x - 76, 659, x - 49, 659, x - 74, 713, x - 106, 713])
	glow(V(338, 631), 106, "80aefb49", 1.1)
	glow(V(360, 706), 125, "c8cefa5e", .39)
	glow(V(230, 706), 77, "6f94da5b", .31)
	var sparks := .35 * float(not _broken.has(0)) + .65 * float(not _broken.has(1))
	glow(V(418, 684), 77, Color("ff9041", .26 * sparks), .42)
	glow(V(155, 661), 49, "ffa85142", .88)
	# Isolated pencil strokes on the glass and little chips along the kerbs.
	var rng := RandomNumberGenerator.new()
	rng.seed = 13983
	for i in 78:
		var u := rng.randf_range(190., 491.)
		var v := rng.randf_range(562., 706.)
		var hue := Color("b5dcff") if u < 382. else Color("ffd887")
		var len := rng.randf_range(.93, 5.)
		l(Color(hue, rng.randf_range(.13, .55)), [u, v, u - len * .24, v + len], .32)
	for j in 39:
		var u := rng.randf_range(116., 476.)
		var v := rng.randf_range(713., 723.)
		var hue := Color("b9e4ff") if u > 183. and u < 392. else Color("ffc979")
		box(Color(hue, rng.randf_range(.13, .65)), u, v, rng.randf_range(.85, 4.), .61)


func _lantern(i: int) -> void:
	var a: Vector2 = LAMP[i]
	var r: float = SIZES[i]
	place(a, 0., V(r, r))
	l("110e24", [0, -14, 0, -38, 22, -52], 1.82)
	l("9c626680", [-.67, -32, -.67, -17], .46)
	box("060e21", -5, -17, 10, 4)
	box("714056", -4, -16, 7, .53)
	if _broken.has(i):
		p("591c2a", [-4, -14, 5, -14, 7, -4, 2, -8, -1, -2, -5, -7])
	else:
		glow(V(0, 0), 59, "ff4c259b", 1.29)
		var paper := [
			-5,
			-13,
			5,
			-13,
			8,
			-11,
			9.74,
			-7,
			10,
			6,
			8,
			10,
			5,
			13,
			-5,
			13,
			-8,
			10,
			-10,
			6,
			-9.74,
			-7,
			-8,
			-11
		]
		g("8e1830", "db2c2b", paper)
		glow(V(-1, 0), 21, "ff952afc", 1.39)
		glow(V(-2, -1), 13, "ffdf69ed", 1.69)
		for j in range(-10, 11, 2):
			var half := 9.54 - j * j * .018
			var y := float(j)
			var rise := .54 - y * .03
			l("82112994", [-half, y, 0, y + rise], .42)
			l("82112994", [0, y + rise, half, y], .42)
			l("ffcb6b9f", [-half, y + .44, 0, y + rise + .44], .35)
		# Plum blossom stamp on the paper.
		for k in 5:
			var petal := Vector2.UP.rotated(k * TAU / 5.) * 3.41
			dot("501428ad", petal.x, petal.y, 1.66)
			l("681124", [0, 0, petal.x, petal.y], 1.6)
		dot("e58534", 0, 0, .86)
		box("191326", -5, 13, 10, 3)
		box("ffa45f", -4, 13, 7, .59)
		l("ca3941", [0, 16, -.6, 19], .93)
		dot("fc9644", -.5, 18.7, .92)
		p("bb2631", [-.7, 19, .2, 19, .37, 24, -2.6, 24])
		glow(V(-1, 74), 38, "f9954c82", .32)
		glow(V(-4, 5), 29, "ffb03065")
	place(Vector2.ZERO)


func _cables() -> void:
	for i in [1, 2, 3, 5, 8]:
		var line := PackedVector2Array()
		for j in 31:
			var f := j / 30.
			line.append(V(193. + f * 336., 509. + i * 8.0 - 6 * f + (124. + i * 9.) * f * (1. - f)))
		stroke(line, Color("0b1634bb"), .94 if i % 2 else 1.72)
		for k in 3:
			var j: int = 4 + (k * 17 + i * 11) % 21
			var q := line[j]
			var edge := line[j + 1].lerp(q, .38 + .32 * cos(i * 3.2 + k))
			l("c8e4ff54", [q.x, q.y - .56, edge.x, edge.y - .56], .42)
			dot("aacced86", edge.x, edge.y + .8, .44)


func _girders() -> void:
	box(INK, -386, 505, 951, 18)
	box("282f51", -386, 512, 951, 2.)
	box("374773", -386, 519, 951, 1.14)
	for x in range(-335, 560, 41):
		l("101a3c", [x, 523., x + 21., 543., x + 41., 523.], 3.65)
		l("2d4264", [x + 2, 522., x + 21., 541., x + 40., 522.], .88)
		box("5f6882", x + 20., 540., 1.65, 1.56)
	box("0d1431", -353., 543., 906., 4.5)
	box("334d76", -353., 546.6, 906., .79)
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
		# Edge reflections die away on the steel. Small access plates and
		# water-stained bands stand proud of the flanges.
		box("10142d", x - 16., 574., 32., 3.2)
		box("495079", x - 16., 574., 32., .66)
		for side in [-1., 1.]:
			var edge: float = x + side * 13.
			var lit: bool = (x == 91 and not _broken.has(3)) or (x == 512 and side < 0. and not _broken.has(0))
			var warm := "e97546ad" if lit else "5858aa7a"
			g("110e2600", warm, [edge - 1, 562, edge, 562, edge, 627, edge - 1, 627])
			g(warm, "090f2400", [edge - 1, 627, edge, 627, edge, 703, edge - 1, 703])
			for k in 8:
				box("5c5975", x + side * 10. + .16, 579. + 14.8 * k, 1.13, 1.5)
			if x == 91 and not _broken.has(3):
				glow(V(edge, 630), 16., "e063384d", 3.12)
		g("181f44", "0a102a", [x - 8, 646, x + 8, 646, x + 8, 671, x - 8, 671])
		box("404876", x - 8, 646, 16, .84)
		box("080b1f", x - 8, 671, 16, 1.24)
		for i in 4:
			box("0b0e22", x - 5., 658. + 2.1 * i, 10., 1.5)
			box("373450", x - 5., 658. + 2.1 * i, 10., .47)
		box("753932", x - 4, 649, 8, 4)
		for i in 3:
			box("bb8b6d", x - 3 + 2.3 * i, 650, 1.39, 2.1)
