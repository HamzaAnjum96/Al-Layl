extends "res://src/batch/plane.gd"
## The cook stands between the recess and the bar. The mat, stools and
## counter guests have the same contact line on the pavement.
signal spill(at: Vector2)
const FIXTURES := preload("res://missions/tokyo/district_goods.gd")
const WET := preload("res://missions/tokyo/yatai.gdshader")
const INK := "0b0a20"
const BLADE := Rect2(854, 578, 46, 126)
const FAN := Vector2(1267, 663)
const POTS := [1359, 1537]
const POT := Rect2(1068, 686, 28, 19)
const BIKE := Rect2(856, 701, 113, 68)
var front := Board.new()
var turntable := preload("res://missions/tokyo/turntable.gd").new()
var ramen := 1.
var _sign := Board.new()
var _props := FIXTURES.new()
var _steam := ShaderMaterial.new()
var _fan := Board.new()
var _bicycle := Board.new()
var _time := 0.
var _cut := INF
var _bike_hit := INF
var _wheels: Array[int] = []
var _fan_angle := 0.
var _planters: Array[Board] = []
var _pot_cracks := PackedFloat64Array([INF, INF])
var _tears := PackedVector2Array()
var _pin := Vector2.ZERO
var _light := ShaderMaterial.new()
var _bar := ShaderMaterial.new()


class Board:
	extends "res://src/batch/plane.gd"
	var paint_board: Callable

	func _paint_plane() -> void:
		paint_board.call(self)


func _ready() -> void:
	_light.shader = WET
	_bar.shader = WET
	_bar.set_shader_parameter("outside", true)
	material = _light
	front.material = _bar
	front.paint_board = _counter
	_sign.paint_board = _blade
	_bicycle.paint_board = _cycle
	_fan.paint_board = _fan_blades
	_fan.position = FAN
	add_child(_fan)
	front.add_child(_props)
	front.add_child(_sign)
	front.add_child(turntable)
	front.add_child(_bicycle)
	for i in POTS.size():
		var pot := Board.new()
		pot.paint_board = _plant.bind(i)
		pot.position = Vector2(POTS[i], 764)
		pot.scale = Vector2.ONE * (.78 if i == 0 else 1.)
		_planters.append(pot)
		front.add_child(pot)
	var steam := Polygon2D.new()
	steam.polygon = pts([-155, 0, 65, 0, 65, -210, -155, -210])
	steam.position = V(1085, 687)
	steam.scale = V(.55, .42)
	_steam.shader = preload("res://missions/new_york/street_steam.gdshader")
	_steam.set_shader_parameter("lamp", 1.)
	steam.material = _steam
	front.add_child(steam)


func fixtures() -> Vector4:
	return _props.fixtures()


func reset() -> void:
	_props.reset()
	turntable.reset()
	ramen = 1.
	_bike_hit = INF
	_wheels.clear()
	_tears.clear()
	_bar.set_shader_parameter("tear_count", 0)
	_pot_cracks.fill(INF)
	for plant in _planters:
		plant.rotation = 0.
		plant.queue_redraw()
	_cut = INF
	_fan_angle = 0.
	_sign.queue_redraw()
	_bicycle.queue_redraw()


func present(t: float, drift: Vector2, reduced: bool) -> void:
	_time = t
	var heat := 2. if reduced else t
	_props.present(t)
	turntable.present(t, fixtures().y)
	_light.set_shader_parameter("pan", drift)
	for mat in [_bar, _light]:
		mat.set_shader_parameter("clock", heat)
		mat.set_shader_parameter("fixtures", fixtures())
		mat.set_shader_parameter("ramen", ramen)
	_steam.set_shader_parameter("clock", heat)
	_steam.set_shader_parameter("steam", .10 + .056 * sin(heat * 1.46))
	if t < _cut:
		_fan_angle = heat * 8.4
		_fan.rotation = _fan_angle
	else:
		var decay := clampf(t - _cut, 0., 1.2)
		_fan.rotation = _fan_angle + 8.4 * decay * (1. - .5 * decay / 1.2)
	for i in _planters.size():
		if _pot_cracks[i] < INF:
			var dt := t - _pot_cracks[i]
			var angle := (1. if i == 0 else -1.) * minf(1.58, dt * dt * 11.)
			if dt > .38:
				angle *= 1. - .19 * absf(sin(19. * (dt - .38))) * exp(-9. * (dt - .38))
			_planters[i].rotation = angle
	if _bike_hit < INF:
		_bicycle.position = V(912, 765)
		_bicycle.rotation = -.052 * exp(-3.8 * (t - _bike_hit)) * sin(21. * (t - _bike_hit))
		_bicycle.scale.y = 1. - .054 * smoothstep(.0, .21, t - _bike_hit)
	else:
		_bicycle.position = V(912, 765)
		_bicycle.rotation = 0.
		_bicycle.scale = Vector2.ONE


func strike(at: Vector2) -> String:
	if BLADE.has_point(at):
		if ramen == 0.:
			return "metal"
		ramen = 0.
		_pin = at
		_sign.queue_redraw()
		_bicycle.queue_redraw()
		return "neon"
	var sound := turntable.strike(at, _time)
	if not sound.is_empty():
		return sound
	var before := fixtures()
	var kind := _props.strike(at)
	if fixtures().z < before.z or fixtures().w < before.w:
		spill.emit(at)
	if not kind.is_empty():
		return kind
	for i in POTS.size():
		if _pot_cracks[i] == INF and Rect2(POTS[i] - 12, 741, 24, 23).has_point(at):
			_pot_cracks[i] = _time
			_planters[i].queue_redraw()
			return "pot"
	return _surfaces(at)


func _surfaces(at: Vector2) -> String:
	if at.distance_to(FAN) < 13.:
		_cut = minf(_cut, _time)
		return "metal"
	if BIKE.has_point(at):
		for x in [-32, 32]:
			if x not in _wheels and at.distance_to(V(912 + x, 744)) < 23.:
				_wheels.append(x)
				_bike_hit = minf(_bike_hit, _time)
				_bicycle.queue_redraw()
				return "wheel"
		return "metal"
	if POT.has_point(at) or Rect2(907, 558, 650, 26).has_point(at):
		return "metal"
	if Rect2(969, 596, 347, 44).has_point(at):
		if _tears.size() < 8:
			_tears.append(at)
			_bar.set_shader_parameter("tears", _tears)
			_bar.set_shader_parameter("tear_count", _tears.size())
		return "curtain"
	return "wood" if Rect2(910, 558, 650, 207).has_point(at) else ""


func _paint_plane() -> void:
	# Warmth behind occupants and cooler outer piers.
	box(INK, 910, 558, 650, 206)
	g("11142e", "261527", [916, 596, 1548, 596, 1548, 761, 916, 761])
	g("78211d", "ff9d35", [951, 605, 1337, 605, 1337, 701, 951, 701])
	g("2c1223", "ae3123", [959, 612, 1028, 616, 1028, 700, 959, 705], 0)
	g("ff9529", "862523", [1158, 632, 1328, 626, 1328, 700, 1158, 703], 0)
	p("291025", [947, 597, 1338, 597, 1338, 621, 1244, 645, 1065, 632, 1000, 658, 947, 662])
	# Shaded maple panels and a wall of shoji behind the cook.
	g("dc5428", "ffe690", [1034, 629, 1206, 629, 1218, 701, 1026, 701])
	for i in 11:
		var x := 1031. + i * 17.35
		box("902721", x, 632, 1.95, 72)
		box("ffb345", x + 2., 637, .9, 57)
	for y in [643, 659, 676, 691]:
		box("aa3220", 1032, y, 178, 1.4)
		box("ffce5d", 1032, y + 1, 176, .35)
	for x in [1031, 1083, 1152, 1204]:
		box("671622", x, 630, 5, 75)
		box("c94b28", x + 4, 633, 1.4, 71)
	p("ff833344", [1134, 636, 1208, 637, 1210, 691, 1093, 696])
	_shelf(982, 641, 64)
	_shelf(1199, 637, 95)
	# Pinned hand-written order slips.
	for i in 4:
		var x := 1048. + i * 8.
		var y := 642. + i * 1.3
		g("a35729", "e28746", [x, y, x + 7, y, x + 6., y + 19, x, y + 20])
		for j in 3:
			var top := y + 3. + 4. * j
			box("9b3326", x + 1.5, top, 3.5, 1)
			box("993422", x + 2.3, top, 1., 2.6)
		box("ec4232", x + 1.5, y + 16., 2.5, 1.6)
	# The polished vent and guard behind a moving four-leaf fan.
	box("642229", 1251, 646, 32, 33)
	g("77312b", "e09751", [1253, 648, 1282, 648, 1282, 678, 1253, 678])
	dot("401d29", 1267, 663, 13.)
	dot("221425", 1267, 663, 11.7)
	for i in 10:
		box("fbaf6354", 1255, 651 + i * 2.4, 24, 1)
	# Glazed far cabinet.
	g("93221b", "ffbb47", [1287, 625, 1327, 622, 1327, 699, 1287, 702])
	for i in 5:
		box("732322", 1288 + i * 8, 625, 1.7, 78)
	box("641227", 1285, 659, 47, 3)
	g("381323", "9a3020", [953, 681, 1320, 681, 1320, 705, 953, 705])
	box("5d221a", 1045, 679, 160, 2.)
	box("fa8a30", 1045, 680, 160, .68)
	for j in 17:
		box("3a0d2373", 984 + j * 19, 686, 1.6, 17)
	for base in [980, 1134, 1286]:
		g("8e301e", "4a091f", [base, 688, base + 29, 688, base + 26, 702, base + 2, 702], 0)
		box("c05926", base + 4, 689, 1.3, 10)
		box("ffb749", base + 24, 689, 1., 7)
		box("842217", base - 2, 687, 33, 1.8)
		box("feaa3c", base, 687, 30, .72)
	glow(V(1108, 669), 87, "ffb93775", .78)
	glow(V(1155, 701), 94, "ffcf5b4b", .42)
	glow(V(1021, 659), 62, "ff8c3730", .86)
	for x in [1028, 1118, 1218]:
		glow(V(x, 643), 62, "ffbf5b52", .86)
		l("ffed9a", [x - 13, 639, x + 10, 639], 1.4)
	for x in [939, 1315]:
		g("3b1025", "c54828", [x, 615, x + 21, 615, x + 21, 727, x, 727], 0)
		box("ff882a", x + 19, 628, 1.4, 93)
		box("461624", x, 648, 4, 79)
	for i in 8:
		var x := 1305. + i * 6.5
		box("601525", x, 639, 3.8, 91)
		box("c55131", x + 3, 643, .65, 82)
	# Steel cooler recess and timber slats in the side entrance.
	g("0f0c25", "282a48", [1340, 594, 1523, 594, 1523, 760, 1340, 760])
	g("20203a", "212353", [1376, 604, 1517, 604, 1517, 712, 1376, 712])
	for i in 10:
		box("12142d", 1368., 605 + 5 * i, 161, 2.)
		box("393459", 1368., 608 + 5 * i, 161, .7)
	box("101028", 1374, 628, 141, 133)
	for i in 10:
		var x := 1518. + i * 4.
		box("160f27", x, 598, 2., 157)
		box("363154", x + 2., 598, .73, 157)
	p("381128", [911, 597, 946, 597, 946, 754, 911, 751])
	g("451230", "142345", [912, 598, 938, 598, 938, 752, 912, 752])
	for i in 5:
		box("120d25", 912 + 5 * i, 598, 3, 154)
		box("632a47", 914 + 5 * i, 598, 1, 154)
	# Small downlights under the eaves. These bloom through the curtain.
	for i in 8:
		var x := 962. + 57. * i
		glow(V(x, 608), 53, "ffa43877", .81)
	box("090c21", 910, 752, 650, 13)


func _shelf(x: float, y: float, w: float) -> void:
	g("1e0f21", "7f2a27", [x, y, x + w, y, x + w, y + 44, x, y + 44])
	box("420e20", x - 2, y, 3.7, 47)
	box("e88427", x + 1.6, y, .7, 46)
	for row in 2:
		var base := y + 20 + row * 23
		for i in floori(w / 8.1):
			var b := x + 4 + i * 8.
			var top := base - 11. - fmod(i * 1.73 + row * 2., 6.)
			if row == 0 and i % 4 < 2:
				for j in 4:
					var k := base - j * 2.5
					p("e39041", [b, k, b + 5, k, b + 7, k - 2., b - 1, k - 2.])
					box("ffda78", b - 1, k - 2.3, 8, .72)
			else:
				var tint := Color("c35c25" if i % 2 else "a83e1e")
				p(
					tint,
					[
						b + 2,
						top,
						b + 4,
						top,
						b + 4,
						top + 4,
						b + 6,
						top + 6,
						b + 6,
						base,
						b,
						base,
						b,
						top + 6,
						b + 2,
						top + 4
					]
				)
				box("e57725", b + 1, top, 4, 1.3)
				box("ffce69" if i % 3 else "e76726", b, top + 6., 5, 3.9)
				box("ffb947", b + 4, top + 4, .6, 7.)
		box("461024", x - 2, base, w + 4, 3)
		box("ffa944", x - 2, base, w + 4, .86)
		box("2d0e2166", x - 2, base + 3, w + 4, 4)


func _fan_blades(a: Board) -> void:
	for i in 4:
		a.place(Vector2.ZERO, PI * .5 * i)
		a.g("6d393a", "bb6939", [0, 1, 1, -4, 5, -10, 8, -8, 8, -5, 4, -1])
		a.l("ec9958", [1, -1, 8, -7], .61)
	a.dot("d08d55", 0, 0, 2.7)
	a.dot("52242d", 0, 0, 1.7)


func _counter(a: Board) -> void:
	# The weathered supports alternate lacquer, brass ferrules and cut stone.
	for x in [913, 943, 1332, 1361, 1514, 1542]:
		a.g("090b25", "2d2341", [x, 579, x + 16, 579, x + 16, 757, x, 757], 0)
		a.box("100e27", x + 7, 584, 7, 168)
		a.box("8a4246", x + 2, 597, .92, 152)
		a.box("482036", x + 5, 620, 1, 112)
		a.box(INK, x - 3, 744, 22, 18)
		a.box("472744", x - 2, 745, 20, 2.)
		a.box("996066", x - 1, 745, 13, .73)
		a.box("44203c", x, 602, 16, 5)
		a.box("a5563e", x, 603, 16, 1)
		a.box("180e26", x, 607, 16, 3)
	a.g("291123", "4b1c29", [942, 703, 1333, 703, 1333, 760, 942, 760])
	for i in 40:
		var x := 950. + i * 9.6
		var hue := Color("ad3b20").lerp(Color("781e26"), .53 + .47 * cos(7.5 * x))
		a.g(Color("3b1224"), hue, [x, 708, x + 8.42, 708, x + 8.42, 753, x, 753])
		a.box("c55225", x + 1., 712, .65, 40)
		a.p("48102175", [x + 2, 718, x + 3.7, 724, x + 5., 750, x + 3., 743])
	for i in 4:
		var x := 955. + i * 98.
		a.glow(V(x + 37, 738), 84, "ff783074", .37)
		a.glow(V(x + 30, 744), 47, "ffa23659", .43)
		a.box("511423", x, 711, 7., 42.)
		a.box("ca5c29", x + 6., 714, .8, 32.)
	a.g("47101ec4", "47101e00", [952, 711, 1334, 711, 1334, 731, 952, 731])
	a.g("541828", "301027", [937, 751, 1350, 751, 1348, 763, 937, 763])
	a.box("e35d24", 943, 753, 401, 1.2)
	a.box("3b0d22", 944, 755, 401, 3)
	a.glow(V(1148, 761), 225, "ff71256b", .024)
	a.box("fc7b29", 971, 759, 340, 1.2)
	a.box("320f1c", 944, 706, 389, 9)
	a.g("fff097", "a93f25", [948, 703, 1335, 703, 1342, 708, 940, 708])
	a.box("581127", 942, 708, 398, 4)
	a.box("ff9c2f", 942, 708, 396, 1.3)
	a.box("ed6025", 945, 711, 393, 1.)
	a.l("fff6ac", [956, 705, 1335, 705], .76)
	a.glow(V(1114, 704), 190, "ffa62da1", .05)
	# A black stockpot with a blue flame and light from both lanterns.
	a.box("421425", 1069, 701, 27, 3)
	for i in 6:
		var x := 1071. + 4 * i
		a.p("5ac2ff", [x, 702, x + 1, 698, x + 2.5, 702])
		a.box("d1ffff", x + 1, 701, 1.4, 1)
	a.g("4b1726", "bd5021", [1070, 686, 1094, 686, 1093, 700, 1072, 700], 0)
	a.box("561725", 1084, 688, 7, 11)
	a.box("ffcc67", 1072, 688, 2, 10)
	a.box("ff792b", 1081, 688, .7, 11)
	a.box("9d3525", 1068, 684, 28, 3)
	a.box("fff398", 1067, 684, 28, 1.1)
	a.box("60172a", 1066, 691, 5, 2)
	a.box("501628", 1093, 691, 5, 2)
	a.glow(V(1080, 701), 18, "4594ff89", .24)
	for x in [1023, 1124, 1169, 1294]:
		a.g("fff59a", "c86337", [x - 9, 695, x + 10, 695, x + 4, 703, x - 3, 703])
		a.box("7b1825", x - 4, 702, 9, 2)
		a.l("be291f", [x - 8, 697, x + 8, 697], 1.)
		a.l("f7cf65", [x + 1, 695, x + 11, 686], 1.)
		a.l("be4822", [x + 3, 695, x + 13, 687], .75)
		a.box("fff29f", x - 10, 694, 21, 1.4)
		for j in 3:
			a.box("b23f22", x - 2. + j * 3, 693. + sin(j), 1.8, 1.4)
	for x in [1020, 1092, 1170, 1232, 1290]:
		_stool(a, x)
	_noren(a)
	_roof(a)


func _stool(a: Board, x: float) -> void:
	a.glow(Vector2(x + 1, 764), 29, "0c0c2484", .2)
	for i in [1, -1]:
		var j: int = i
		var vx := x + j * 9
		a.p("4212249b", [vx, 729, vx + j * 9, 758, vx + j * 7, 758, vx - j * 5, 730])
		a.l("421021", [vx, 729, vx + j * 2, 761], 2.8)
		a.l("150e27", [vx, 732, vx + j * 5, 766], 2.3)
		a.l("fe9037", [vx - .75, 732, vx + j * 5 - .75, 765], .66)
		a.l("120c20", [vx + j * 5 - 1, 765, vx + j * 5 + 2, 765], 1.6)
	a.l("151123", [x - 10., 747, x + 12., 747], 2.1)
	a.l("ffc25a", [x - 10., 746, x + 12., 746], .74)
	a.g("290d23", "811327", [x - 14, 729, x + 14, 729, x + 13, 734, x - 13, 734])
	a.g(
		"f64226",
		"6f0923",
		[x - 14, 728, x - 10, 725, x + 10, 725, x + 14, 728, x + 14, 731, x - 14, 731]
	)
	a.box("ff9441", x - 12, 726, 23, 1.)
	a.box("ffb149", x - 11, 727, 7, 1.2)
	a.box("ea472a", x - 13, 731, 5, 1.2)


func _noren(a: Board) -> void:
	a.box("4e1221", 964, 593, 354, 11)
	a.l("ffc445", [967, 596, 1320, 596], 1.35)
	a._flush()
	# Only fabric triangles are marked for the breeze. The double-dyed emblem
	# is painted in the same batch so it cannot slip across the folds.
	for i in 7:
		var x := 970. + 48.8 * i
		var edge := 642. + sin(i * 7.63) * 2.6
		for j in 3:
			var b := x + 4 + j * 17.
			a.box("151226", b, 594, 5.3, 8)
			a.box("bc5530", b, 594, 5.3, .7)
		a.g("090d25", "282247", [x, 599, x + 48, 599, x + 47, edge, x + 3., edge + 1.])
		a.p("130d2873", [x + 26, 599, x + 45, 599, x + 41, edge, x + 37, edge])
		a.p("76465d41", [x + 39, 599, x + 45, 599, x + 43, edge, x + 35, edge])
		a.p("060d257d", [x + 4, 599, x + 9, 599, x + 6, edge, x + 2, edge + 1])
		a.l("9d614e", [x + 4, edge - 1, x + 45, edge - 1.8], .62)
		a.l("5f475c", [x + 46, 607, x + 45, edge - 4], .76)
		a.l("7b4547", [x + 2, 601, x + 47, 601], .7)
		if i == 3:
			# A simple ceramic bowl with three wisps of steam.
			a.p(
				"ffce74",
				[
					x + 8,
					620,
					x + 40,
					620,
					x + 36,
					627,
					x + 30,
					631,
					x + 29,
					634,
					x + 19,
					634,
					x + 18,
					631,
					x + 12,
					627
				]
			)
			a.p("472440", [x + 13, 623, x + 35, 623, x + 31, 628, x + 18, 628])
			a.l("ffdb81", [x + 15, 624, x + 34, 624], .84)
			for j in 3:
				var b := x + 16. + j * 8.
				a.p(
					"fdd19a",
					[
						b,
						618,
						b - 1.4,
						614,
						b + 1.,
						610,
						b,
						606,
						b + 2.9,
						610,
						b + .4,
						614,
						b + 1.4,
						618
					]
				)
	var flags := PackedVector2Array()
	flags.resize(a._xy.size())
	flags.fill(Vector2(2., 0.))
	RenderingServer.canvas_item_add_triangle_array(
		a.get_canvas_item(), a._tri, a._xy, a._tints, flags
	)
	a._tri.clear()
	a._xy.clear()
	a._tints.clear()


func _roof(a: Board) -> void:
	a.box("160f26", 908, 563, 657, 21)
	a.box("321625", 923, 581, 620, 11)
	a.box("391629", 943, 589, 393, 8)
	for i in 28:
		var x := 920. + i * 22.
		a.p("110a21", [x, 581, x + 9, 581, x + 13, 592, x + 2., 592])
		a.box("663239", x + 2., 590, 10., 1.1)
	a.box("723031", 930, 587, 417, 1.7)
	a.box("ed6024", 952, 588, 372, .86)
	a.box("7d3a32", 975, 595, 345, 1.)
	for i in 6:
		var x := 991. + i * 57.
		a.glow(V(x, 591), 54, "ff7134ae", .31)
		a.l("ffd26f", [x - 17, 592, x + 16, 592], .85)
	# Three rows of glazed kawara. The eave tips lift at both ends.
	a.g("242844", "0c0b24", [910, 558, 1557, 558, 1566, 580, 898, 580])
	for i in 46:
		var x := 913. + i * 14.2
		var dx := (x - 1232.) * .026
		var k := pow(absf(x - 1233.) / 340., 12.) * 8.
		var light := Color("293052").lerp(Color("513350"), .45 + .43 * sin(i * 1.06))
		for j in 3:
			var y := 558. + 7. * j - k * (j + 1.) * .28
			var b := x + dx * j / 3.
			var e := b + dx / 3.
			a.g(Color("0a0c28"), light, [b, y, b + 14.2, y, e + 14.2, y + 6.7, e, y + 6.7])
			a.box("0a0b23", e, y + 6.5, 14.2, .72)
			a.box("414369", e + 3., y + 6., 8.1, .58)
			a.l("080b23", [b, y, e, y + 7], 3.)
			a.l("484876", [b - 1., y, e - 1., y + 6], 1.3)
			if j < 2:
				a.l(
					Color(.61, .68, .85, .38 + .34 * sin(i * 3.65)), [b - 1, y, e - 1, y + 6.3], .83
				)
		a.dot("080a21", x + dx, 578 - k, 2.92)
		a.dot("393856", x + dx - .35, 577.2 - k, 2.22)
		a.dot("0f0a22", x + dx, 578 - k, 1.53)
		a.box("d4968e", x + dx - .7, 575.1 - k, 2.2, .66)
	a.box("090a20", 905, 580, 660, 4)
	a.box("56314b", 907, 579, 655, 1.2)
	a.l("ad5743", [922, 584, 1355, 584], .71)
	a.l("665074", [1404, 584, 1561, 584], .71)


func _blade(a: Board) -> void:
	var sign := ramen > 0.
	for y in [594, 683]:
		a.box("110f28", 897, y, 33, 7)
		a.box("994045" if sign else "42324a", 897, y, 31, 1.)
		a.l("261632", [899, y, 918, y - 14], 3.7)
		a.l("822243", [899, y, 918, y - 14], .62)
	a.g("172039", "54213e", [892, 580, 898, 577, 905, 583, 905, 694, 897, 704, 891, 704], 0)
	a.p("080c23", [853, 585, 860, 578, 892, 578, 900, 585, 900, 700, 892, 708, 860, 708, 853, 700])
	a.l("866495", [853, 592, 853, 584, 859, 578, 891, 577, 898, 583], 1.)
	a.p(
		"6e172b" if sign else "30112d",
		[856, 587, 862, 581, 890, 581, 897, 587, 897, 699, 891, 705, 862, 705, 856, 699]
	)
	if sign:
		a.glow(V(876, 645), 78, "ff142882", 1.9)
		a.glow(V(876, 645), 39, "f82a2582", 2.4)
	# Chiselled tube bent vertically. ー rotates with the writing direction.
	var paths := [
		[857, 648, 857, 587, 862, 582, 890, 582, 896, 588, 896, 618],
		[896, 623, 896, 699, 890, 704, 862, 704, 857, 698, 857, 653],
		[868, 594, 883, 594],
		[866, 600, 885, 600, 883, 606, 879, 611, 872, 615],
		[876, 622, 876, 640],
		[883, 646, 880, 654, 873, 662, 866, 667],
		[868, 651, 876, 655, 885, 663],
		[867, 675, 874, 679],
		[867, 693, 876, 690, 882, 685, 886, 676]
	]
	for i in paths.size():
		var w := 1.5 if i < 2 else 2.97
		if sign:
			a.l("ff562947", paths[i], w + 6.)
			a.l("ff4a257f", paths[i], w + 2.5)
		a.l(("ffb262" if i < 2 else "fff2ad") if sign else "6f4552", paths[i], w)
	if sign:
		a.glow(V(876, 602), 39, "ff531761", 1.5)
		a.glow(V(876, 676), 36, "ff712376", 1.2)
	else:
		for i in 6:
			var ray := Vector2.from_angle(i * TAU / 6.) * (4.5 + absf(6. * sin(i * 2.56)))
			a.l("15132e", [_pin.x, _pin.y, _pin.x + ray.x, _pin.y + ray.y], 1.3)
		a.dot("ff9a52", _pin.x, _pin.y, 3.)
		a.dot(INK, _pin.x + .3, _pin.y, 2.81)


func _plant(a: Board, index: int) -> void:
	var broken := _pot_cracks[index] < INF
	var moon := Color("409aba")
	var edge := Color("fc9935") if index == 0 else Color("4999db")
	for i in 4:
		var b := float(i * 4 - 6)
		var h := float(48 + (i * 13 + index * 5) % 17)
		var dx := (i - 1.5) * 5.
		a.l("151832", [b, -16, b + dx, -h], 1.8)
		a.l("5c745c", [b + .6, -21, b + dx + .6, -h], .54)
		for j in 6:
			var u := (j + 1.) / 6.
			var y := lerpf(-26., -h, u)
			var x := b + u * dx
			var sign_x := 1. if (j + i) % 2 == 0 else -1.
			var width := sign_x * (8. + 3.2 * cos(j * 3.89 + index + i * .7))
			var lift := 2.5 + 7. * u + 4. * sin(i * 2.7 + j * 6.14)
			var top := y - .58 * lift
			var blade := Color("15324a").lerp(Color("396043"), .68 + .26 * sin(i * 3. + j * 8.5))
			a.g(
				"10223a",
				blade,
				[
					x,
					y,
					x + width * .39,
					top - 2.,
					x + width * .68,
					top - 2.8,
					x + width,
					y - lift,
					x + width * .63,
					top + 1.,
					x + width * .33,
					top + 1.
				]
			)
			a.p(
				"0c183683",
				[x, y, x + width * .48, top - .66, x + width, y - lift, x + width * .54, top + 1.]
			)
			a.l(
				moon.lerp(edge, .43 + .42 * cos(i * j)),
				[x + width * .39, top - 2., x + width * .68, top - 2.8],
				.42
			)
	if broken:
		a.p("38203a", [-9, -4, 3, -11, 2, -21, 7, -10, 6, 0, -7, 0])
		a.p("472539", [-7, -12, -10, -17, -2, -23, 3, -22])
		return
	a.g("221934", "462036", [-13, -21, 13, -21, 9, -1, -8, -1], 0)
	a.p("100e27", [-7, -21, 7, -21, 5, -1, -4, -1])
	a.l(edge, [11, -19, 8, -3], .8)
	a.box("170e29", -14, -24, 28, 5)
	a.box(moon, -12, -24, 22, 1.)
	a.box(edge, 6, -23, 7, 1.)
	a.box(INK, -9, -2, 19, 2)


func _cycle(a: Board) -> void:
	# Curved rims catch warm light from the kitchen on the right and the
	# cool line of the viaduct at left. Buckle a struck wheel in place.
	for x in [-32, 32]:
		var center := V(x, -21)
		var lean := .83 if x in _wheels else 1.
		a.place(center + V(0, 21 * (1. - lean)), 0., Vector2(1., lean))
		for i in 9:
			var v := Vector2.from_angle(i * PI / 9.) * 17.8
			a.l("a8989a92", [-v.x, -v.y, v.x, v.y], .43)
		a._flush()
		a.draw_arc(Vector2.ZERO, 19.56, 0., TAU, 52, Color("0b0c23"), 4.1, true)
		a.draw_arc(Vector2.ZERO, 17.91, 0., TAU, 52, Color("6c5468"), 1.2, true)
		a.draw_arc(Vector2.ZERO, 19.65, -3.25, -1.31, 22, Color("bd8373"), 1.08, true)
		a.draw_arc(Vector2.ZERO, 21.12, -1.29, .61, 22, Color("ffc16b"), .82, true)
		a.draw_arc(Vector2.ZERO, 17.86, 1.48, 2.69, 20, Color("dc683b"), .76, true)
		a.dot("0b0f24", 0, 0, 3.3)
		a.dot("965962", 0, 0, 1.7)
	a.place(Vector2.ZERO)
	for path in [
		[-32, -21, -6, -18, -14, -46, -32, -21],
		[-8, -19, 22, -38, 32, -21],
		[25, -33, 17, -57],
		[-12, -41, 19, -45]
	]:
		a.l("100e26", path, 3.68)
		a.l("a83736" if ramen > 0. else "603248", path, 1.4)
		a.l("ffb35f", [path[0] + .5, path[1] - 1, path[2] + .7, path[3] - 1], .56)
	a.l(INK, [-14, -45, -14, -49], 2.4)
	a.l(INK, [-19, -49, -6, -50], 3.8)
	a.l("ffc67a", [-19, -51, -6, -52], 1.)
	a.l("140f25", [17, -57, 25, -61, 33, -60, 34, -56, 30, -53], 2.6)
	a.l("febb68", [25, -62, 34, -61, 35, -57], .8)
	a.dot("161226", -6, -18, 6.7)
	a.dot("8a5257", -6, -18, 4.8)
	a.dot("1d1026", -6, -18, 3.4)
	a.l("84636a", [-6, -18, 1, -11], 2.)
	a.l("36122d", [-2, -11, 4, -11], 3.)
	a.l("ec8055", [-2, -11, 3, -11], .72)
	a.l("190f24", [-9, -14, -36, -18], 1.54)
	a.l("311e2d", [-14, -45, -17, -36, -41, -36], 2.6)
	a.l("b23d3d", [-42, -37, -18, -37], .68)
	a.dot("520e25", -41, -37, 1.6)
	a.glow(V(-41, -37), 5.9, "eb3336b9")
