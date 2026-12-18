extends "res://src/batch/plane.gd"
## A sign is a bundle of bent glass tubes. Their centre lines supply both
## the hit test and the single retained mesh used at every magnification.
const TUBES := preload("res://missions/tokyo/neon.gdshader")
const RED := 0
const AMBER := 1
const CYAN := 2
const GOLD := 3
const PINK := 4
const VIOLET := 5


class Spill:
	extends "res://src/ink.gd"
	var group: int

	func _draw() -> void:
		match group:
			0:
				glow(V(321, 311), 240, Color("f3342195"), .32)
				for x in [214, 287, 355, 426]:
					glow(V(x, 309), 72, Color("ff731665"), .86)
			1:
				glow(V(811, 270), 358, Color("d20c6841"), .64)
				glow(V(712, 284), 200, Color("ff035537"), .84)
				glow(V(839, 256), 207, Color("ef065234"), .69)
				glow(V(924, 236), 135, Color("ff263e32"), .88)
			2:
				glow(V(1114, 285), 120, Color("065dea88"), 2.18)
				for y in [191, 252, 322, 389]:
					glow(V(1116, y), 84, Color("05d4ec47"))


class Tube:
	var path: PackedVector2Array
	var radius: float
	var circuit: int
	var bounds: Rect2


var levels := Vector3.ONE
var _lamps := ShaderMaterial.new()
var _blur: Array[Spill] = []
var _damage := PackedVector2Array()
var _tubes: Array[Tube] = []
var _circuit := 0
var _xy_mesh := PackedVector2Array()
var _uv := PackedVector2Array()
var _ids := PackedColorArray()
var _indices := PackedInt32Array()


func _ready() -> void:
	_ramen()
	_circuit = 1
	_koi()
	_circuit = 2
	_blade()
	for i in 3:
		var glow_layer := Spill.new()
		glow_layer.group = i
		glow_layer.material = CanvasItemMaterial.new()
		glow_layer.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_blur.append(glow_layer)
		add_child(glow_layer)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _xy_mesh
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_COLOR] = _ids
	arrays[Mesh.ARRAY_INDEX] = _indices
	var lights := MeshInstance2D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	lights.mesh = mesh
	_lamps.shader = TUBES
	lights.material = _lamps
	add_child(lights)
	_xy_mesh.clear()
	_uv.clear()
	_ids.clear()
	_indices.clear()
	present(0., levels, true)


func reset() -> void:
	_damage.clear()
	_lamps.set_shader_parameter("cut_count", 0)
	present(0., Vector3.ONE, true)


func present(t: float, power: Vector3, reduced: bool) -> void:
	levels = power
	if not reduced:
		levels.x *= .975 + .025 * sin(11. * t)
		levels.y *= .95 + .05 * sin(2.8 * t)
		for i in 4:
			var phase := fmod(t + 2.1 + i * 3.2, 13.7)
			if phase < .055 or (phase > .116 and phase < .152):
				levels.z *= .92
	for i in _blur.size():
		_blur[i].modulate.a = levels[i]
	_lamps.set_shader_parameter("levels", levels)
	_lamps.set_shader_parameter("seconds", 2.1 if reduced else t + 2.1)


func strike(at: Vector2) -> String:
	var best := INF
	var where := Vector2.ZERO
	var response := ""
	for tube in _tubes:
		if not tube.bounds.has_point(at):
			continue
		var points := tube.path
		for i in range(1, points.size()):
			var foot := Geometry2D.get_closest_point_to_segment(at, points[i - 1], points[i])
			var dist := at.distance_to(foot)
			if dist > tube.radius + 2.5 or dist >= best:
				continue
			best = dist
			where = foot
			response = "neon" if levels[tube.circuit] > .05 else "metal"
	if response == "neon":
		for cut in _damage:
			if where.distance_to(cut) < 6.:
				return "metal"
		if _damage.size() < 12:
			_damage.append(where)
			var upload := _damage.duplicate()
			upload.resize(12)
			_lamps.set_shader_parameter("cuts", upload)
			_lamps.set_shader_parameter("cut_count", _damage.size())
		return "neon"
	if Rect2(169, 279, 309, 65).has_point(at) or Rect2(1064, 143, 102, 287).has_point(at):
		return "metal"
	return response


func _rung(
	origin: Vector2,
	across: Vector2,
	offset: float,
	cap: float,
	id: Color,
	first: bool = false,
	inside := 0.
) -> void:
	var ix := _xy_mesh.size()
	for s in [-1., 0., 1.]:
		var edge := offset * float(s)
		if inside != 0. and edge * inside > 0.:
			edge = inside
		_xy_mesh.push_back(origin + across * edge)
		_uv.push_back(V(edge, cap))
		_ids.push_back(id)
	if not first:
		_indices.append_array(
			PackedInt32Array(
				[
					ix - 3,
					ix - 2,
					ix,
					ix,
					ix - 2,
					ix + 1,
					ix - 2,
					ix - 1,
					ix + 1,
					ix + 1,
					ix - 1,
					ix + 2
				]
			)
		)


func _tube(path: PackedVector2Array, width: float, color: int, blink := 0) -> void:
	var tube := Tube.new()
	tube.path = path
	tube.radius = width * .5
	tube.circuit = _circuit
	var bounds := Rect2(path[0], Vector2.ZERO)
	for point in path:
		bounds = bounds.expand(point)
	tube.bounds = bounds.grow(tube.radius + 2.6)
	_tubes.append(tube)
	var size := width * 4.
	var id := Color8(_circuit, color, blink, roundi(width * 20.))
	var u := path[0].direction_to(path[1])
	_rung(path[0] - u * size, u.orthogonal(), size, size, id, true)
	_rung(path[0], u.orthogonal(), size, 0., id)
	for i in range(1, path.size() - 1):
		var v := path[i].direction_to(path[i + 1])
		# A sharp corner is two overlapping tube ends. Else trim the
		# inside of each bend to stop the halo folding through the glass.
		if u.dot(v) < .65:
			_rung(path[i], u.orthogonal(), size, 0., id)
			_rung(path[i] + u * size, u.orthogonal(), size, size, id)
			_rung(path[i] - v * size, v.orthogonal(), size, size, id, true)
			_rung(path[i], v.orthogonal(), size, 0., id)
		else:
			var mid := (u + v).normalized()
			var normal := mid.orthogonal() / mid.dot(v)
			var span := minf(path[i - 1].distance_to(path[i]), path[i + 1].distance_to(path[i]))
			var inside := 0.
			if absf(u.cross(v)) > .001:
				inside = -signf(u.cross(v)) * minf(size, span * .40 / absf(normal.dot(v)))
			_rung(path[i], normal, size, 0., id, false, inside)
		u = v
	_rung(path[-1], u.orthogonal(), size, 0., id)
	_rung(path[-1] + u * size, u.orthogonal(), size, size, id)


func _stroke(a: Array, w: float, color: int, blink := 0) -> void:
	_tube(pts(a), w, color, blink)


func _curve(a: Array, w: float, color: int, blink := 0) -> void:
	var c := pts(a)
	var samples := PackedVector2Array([c[0]])
	for i in range(3, c.size(), 3):
		var n := clampi(
			roundi(
				(
					(
						c[i - 3].distance_to(c[i - 2])
						+ c[i - 2].distance_to(c[i - 1])
						+ c[i - 1].distance_to(c[i])
					)
					* .33
				)
			),
			14,
			64
		)
		for j in range(1, n + 1):
			samples.append(c[i - 3].bezier_interpolate(c[i - 2], c[i - 1], c[i], float(j) / n))
	_tube(samples, w, color, blink)


func _arc(
	x: float, y: float, r: float, a: float, b: float, w: float, color: int, blink := 0
) -> void:
	var points := PackedVector2Array()
	var count := clampi(roundi(absf(b - a) * .5), 10, 80)
	for i in count + 1:
		points.append(V(x, y) + Vector2.from_angle(deg_to_rad(lerpf(a, b, float(i) / count))) * r)
	_tube(points, w, color, blink)


func _koi() -> void:
	# A broken gold disk framing the crown and the train.
	_arc(815, 271, 125, 206, 318, 3., AMBER)
	_arc(815, 271, 119, 217, 244, 1.6, GOLD)
	_arc(815, 271, 125, 13, 88, 3., AMBER)
	_arc(815, 271, 125, 112, 133, 3., AMBER)
	_arc(815, 271, 119, 17, 44, 1.5, GOLD)
	# Tail split into two ribbons turning back into the current.
	_curve(
		[
			707,
			279,
			677,
			251,
			699,
			199,
			624,
			166,
			651,
			206,
			602,
			241,
			670,
			279,
			681,
			285,
			683,
			291,
			688,
			296
		],
		4.,
		PINK
	)
	_curve([638, 186, 654, 209, 638, 246, 673, 266], 2.5, RED)
	_curve([651, 194, 685, 222, 664, 236, 693, 277], 2., AMBER)
	_curve([617, 174, 623, 181, 624, 198, 620, 215], 1.7, GOLD)
	_curve([701, 300, 668, 288, 630, 310, 615, 357, 662, 332, 700, 368, 731, 307], 4., RED)
	_curve([631, 342, 668, 319, 691, 343, 719, 308], 2.6, PINK)
	_curve([641, 328, 663, 311, 688, 326, 707, 307], 2., AMBER)
	_curve([656, 312, 665, 308, 676, 305, 685, 305], 1.6, GOLD)
	# Dorsal.
	_curve(
		[
			873,
			196,
			853,
			190,
			835,
			165,
			773,
			174,
			780,
			178,
			785,
			180,
			785,
			183,
			739,
			185,
			726,
			223,
			697,
			228,
			711,
			234,
			728,
			238,
			744,
			235
		],
		3.,
		RED
	)
	_curve([723, 226, 751, 218, 767, 191, 810, 192], 2.5, PINK)
	_curve([744, 225, 776, 212, 773, 202, 795, 202], 1.8, AMBER)
	_curve([799, 182, 813, 182, 835, 189, 848, 196], 1.8, AMBER)
	# Smaller near fin, belly contour intentionally broken around pectoral.
	_curve([742, 314, 727, 336, 736, 338, 713, 359, 748, 358, 774, 337, 785, 315], 3., RED)
	_curve([731, 351, 746, 342, 749, 334, 755, 317], 2., PINK)
	_curve(
		[
			704,
			281,
			757,
			247,
			818,
			174,
			959,
			210,
			969,
			213,
			975,
			215,
			977,
			221,
			979,
			229,
			961,
			229,
			954,
			239
		],
		4.6,
		RED
	)
	_curve([713, 284, 727, 277, 760, 251, 781, 238], 1.7, GOLD)
	_curve([691, 292, 725, 301, 756, 330, 829, 306], 4., RED)
	_curve([881, 294, 926, 282, 945, 261, 967, 248, 978, 241, 975, 231, 965, 236], 4.4, RED)
	_curve([933, 277, 939, 273, 957, 260, 967, 256], 1.5, GOLD)
	# Head, gills, carp barbels.
	_curve([898, 209, 874, 221, 875, 243, 883, 255, 889, 268, 905, 271, 917, 271], 3.5, PINK)
	_curve([880, 214, 855, 238, 876, 267, 890, 269], 2.1, GOLD)
	_curve([899, 246, 906, 254, 919, 257, 929, 254], 2., AMBER)
	_curve([902, 222, 913, 213, 930, 211, 945, 218], 2.8, GOLD)
	_arc(925, 237, 11., -36, 312, 3.1, AMBER)
	_arc(928, 234, 2.7, 4, 324, 2.6, GOLD)
	_curve([966, 218, 998, 217, 991, 189, 980, 188, 969, 187, 970, 198, 975, 198], 2.5, AMBER)
	_curve([968, 229, 1004, 214, 1034, 239, 1014, 250, 1006, 254, 1000, 247, 1005, 244], 2.6, PINK)
	_curve([966, 240, 992, 234, 1003, 294, 969, 297, 953, 298, 950, 283, 959, 283], 2.5, AMBER)
	# Irregular patches and overlapping scale crescents.
	_curve(
		[
			792,
			243,
			816,
			218,
			841,
			215,
			869,
			211,
			844,
			225,
			869,
			242,
			839,
			250,
			830,
			253,
			825,
			245,
			816,
			252,
			809,
			259,
			806,
			244,
			792,
			243
		],
		2.6,
		PINK
	)
	_curve([809, 237, 825, 229, 838, 224, 846, 224], 2.1, RED)
	_curve(
		[
			734,
			285,
			755,
			273,
			767,
			250,
			789,
			255,
			778,
			262,
			791,
			273,
			776,
			281,
			764,
			290,
			759,
			280,
			734,
			285
		],
		2.4,
		PINK
	)
	_curve([760, 275, 764, 272, 770, 266, 774, 264], 2., AMBER)
	for pos in [[749, 294], [770, 298], [792, 294], [809, 285], [824, 272], [798, 268]]:
		_arc(pos[0], pos[1], 11., -76, 59, 2.3, AMBER)
	# Pectoral fin.
	_curve([873, 267, 834, 270, 849, 317, 760, 369, 815, 370, 898, 338, 873, 267], 3.7, PINK)
	_curve([865, 279, 838, 312, 848, 316, 783, 360], 2.5, RED)
	_curve([869, 286, 869, 304, 854, 327, 812, 347], 2.4, AMBER)
	_curve([864, 318, 859, 325, 849, 333, 845, 335], 1.8, GOLD)
	# Rising pearls and sequenced speed lines.
	for bubble in [
		[1002, 203, 4, 1],
		[1019, 185, 8, 2],
		[995, 158, 5, 3],
		[961, 172, 3, 4],
		[994, 313, 4, 1],
		[964, 337, 8, 2],
		[617, 284, 5, 4]
	]:
		_arc(bubble[0], bubble[1], bubble[2], -89, 235, 2., GOLD, bubble[3])
	for spark in [
		[929, 173, 9], [1015, 277, 7], [709, 175, 10], [612, 383, 7], [607, 251, 8], [942, 318, 9]
	]:
		var x: float = spark[0]
		var y: float = spark[1]
		var s: float = spark[2]
		_stroke([x, y - s, x, y + s], 2.1, GOLD, 2)
		_stroke([x - s * .65, y, x + s * .65, y], 2.1, GOLD, 2)
	_stroke([591, 299, 644, 299], 2., PINK, 3)
	_stroke([598, 211, 617, 211], 2., RED, 1)
	_stroke([905, 368, 953, 368], 2., RED, 2)
	_stroke([929, 377, 972, 377], 1.8, PINK, 3)
	_stroke([656, 373, 729, 373], 2., PINK, 3)
	_stroke([673, 381, 711, 381], 1.8, RED, 1)


func _ramen() -> void:
	_stroke([179, 305, 179, 295, 186, 287, 460, 287, 468, 295, 468, 305], 1.8, RED)
	_stroke([179, 317, 179, 328, 186, 336, 460, 336, 468, 328, 468, 317], 1.8, RED)
	_stroke([207, 295, 241, 295], 4.4, AMBER)
	_stroke([201, 306, 245, 306], 4.5, GOLD)
	_curve([245, 307, 238, 324, 231, 325, 215, 329], 4.7, AMBER)
	_stroke([266, 312, 315, 311], 4.8, AMBER)
	_curve([370, 295, 365, 312, 352, 322, 335, 329], 4.7, AMBER)
	_curve([341, 302, 352, 307, 365, 317, 372, 323], 4.4, GOLD)
	_stroke([397, 297, 411, 305], 4.6, GOLD)
	_curve([397, 327, 420, 324, 434, 312, 440, 299], 4.7, AMBER)


func _blade() -> void:
	_stroke([1072, 217, 1072, 162, 1083, 151, 1147, 151, 1158, 162, 1158, 380], 1.9, CYAN)
	_stroke([1158, 391, 1158, 411, 1147, 422, 1083, 422, 1072, 411, 1072, 224], 1.9, VIOLET)
	_stroke([1158, 382, 1159, 388], 1.8, CYAN, 20)
	_curve([1103, 176, 1100, 191, 1098, 194, 1086, 209], 5.2, CYAN, 10)
	_curve([1120, 175, 1132, 186, 1135, 196, 1140, 207], 5.2, CYAN, 10)
	_arc(1139, 174, 6.6, 21, 347, 3.3, CYAN, 10)
	_curve([1133, 234, 1122, 239, 1105, 240, 1096, 240], 4.7, CYAN, 11)
	_stroke([1087, 254, 1141, 254], 5., CYAN, 11)
	_curve([1116, 244, 1116, 265, 1113, 273, 1099, 280], 5.4, CYAN, 11)
	_stroke([1091, 301, 1107, 311], 5.3, CYAN, 12)
	_curve([1093, 340, 1110, 337, 1133, 324, 1141, 302], 5.6, CYAN, 12)
	_stroke([1091, 367, 1138, 367, 1138, 404], 5.2, CYAN, 13)
	_stroke([1090, 401, 1136, 401], 5.2, CYAN, 13)


func _paint_plane() -> void:
	# Faded red enamel with a square return and metal lugs.
	box("0d0c20b3", 167, 282, 316, 67)
	box("090b20", 169, 279, 309, 65)
	g("8a3855", "311530", [170, 280, 476, 280, 476, 341, 170, 341])
	g("351536", "180e24", [173, 283, 474, 283, 474, 339, 173, 339])
	box("faa06f", 177, 280, 162, 1.1)
	box("f77062", 351, 280, 113, .8)
	box("aa413c", 176, 341, 298, 1.2)
	for x in [172, 474]:
		for y in [284, 339]:
			dot("110d21", x, y, 1.5)
			dot("c47864", x - .3, y - .5, .95)
	for x in [189, 455]:
		for y in [267, 345]:
			box("161020", x - 3, y, 8, 9)
			box("893e40", x - 2, y, 2, 9)
		box("261027", x - 4, 275, 11, 4)
	# Folded steel bracket behind the projecting blade.
	for y in [173, 380]:
		box("05071d", 1044, y, 123, 12)
		box("393569", 1044, y, 123, 2)
		box("4ba0bb", 1047, y, 20, .8)
		for x in [1052, 1160]:
			dot("222142", x, y + 5, 2.5)
			dot("908381", x, y + 5, 1.6)
	box("070921", 1064, 143, 102, 287)
	g("2f4163", "222145", [1066, 145, 1164, 145, 1164, 428, 1066, 428])
	g("142745", "0b0f21", [1068, 147, 1162, 147, 1162, 426, 1068, 426])
	box("6cb7ed", 1066, 144, 83, 1.)
	box("2c5da6", 1065, 146, 1, 236)
	box("143466", 1163, 157, 1, 249)
	for y in [153, 420]:
		for x in [1074, 1156]:
			dot("08112a", x, y, 2.8)
			dot("6f86b5", x, y, 1.45)
			dot("8ce0fa", x + .5, y - .5, .72)
	for y in [222, 288, 354]:
		box("0b091e", 1064, y - 1, 102, 2)
		box("2d506a", 1075, y + 1, 81, .8)
		for x in [1070, 1152]:
			box("0e1a2c", x, y - 3, 9, 6)
			box("153858", x, y - 3, 9, 2)
			dot("497693", x + 5, y, 1.)
	# Spring clips along the long runs. The glass, its outline and all
	# specular highlights are shaded together, without redrawing these.
	for tube in _tubes:
		var path := tube.path
		if path.size() < 5 or path[0].distance_to(path[-1]) < 42.:
			continue
		for end in [0, -1]:
			var point := path[end]
			var line := point.direction_to(path[1 if end == 0 else -2])
			var base := point + line * 4.
			var cross := line.orthogonal() * (tube.radius + 1.65)
			var a := base - cross
			var b := base + cross
			l("1b1028", [a.x, a.y, b.x, b.y], 2.6)
			l("85506b", [a.x, a.y, b.x, b.y], .85)
