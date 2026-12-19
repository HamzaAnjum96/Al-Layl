extends Node2D
## Retained drawings pivot around their support. Impact times come from
## the mission clock so pause, slow motion and replay need no timers.
enum { VASE, SILK, MIC, CLOCK, BLIND }
const MOUNT := [
	Vector2(1320, 162),
	Vector2(1059, 279),
	Vector2(1268, 373),
	Vector2(1325, 448),
	Vector2(1368, 417)
]
const BOUNDS := [
	Rect2(1305, 138, 30, 25),
	Rect2(1053, 241, 12, 23),
	Rect2(1260, 308, 15, 67),
	Rect2(1310, 434, 30, 28),
	Rect2(1487, 479, 12, 32)
]
var _parts: Array[Node2D] = []
var _start := PackedFloat64Array()
var _time := 0.


func _ready() -> void:
	for i in MOUNT.size():
		var prop := Piece.new()
		prop.id = i
		prop.position = MOUNT[i]
		add_child(prop)
		_parts.append(prop)
	reset()


func reset() -> void:
	_time = 0.
	_start.resize(MOUNT.size())
	_start.fill(INF)
	for i in _parts.size():
		var prop := _parts[i]
		prop.position = MOUNT[i]
		prop.rotation = 0.
		prop.modulate = Color.WHITE
		prop.scale = Vector2.ONE
		if i == BLIND:
			prop.cord = true
			prop.queue_redraw()


func light(power: PackedFloat32Array) -> void:
	var cast := [power[1] * .68 + power[2] * .32, power[3], power[4], power[7], power[8]]
	for i in _parts.size():
		_parts[i].modulate = Color(.19, .32, .51).lerp(Color.WHITE, cast[i])


func strike(local: Vector2) -> int:
	for i in BOUNDS.size():
		var hit: bool = BOUNDS[i].has_point(local)
		if i == MIC:
			hit = hit or Rect2(1256, 300, 42, 18).has_point(local)
		if i == SILK:
			hit = hit or local.distance_squared_to(MOUNT[i]) < 17. * 17.
		if hit and _start[i] == INF:
			_start[i] = _time
			if i == BLIND:
				_parts[i].cord = false
				_parts[i].queue_redraw()
			return i
	return -1


func present(t: float) -> void:
	_time = t
	for i in _parts.size():
		var age := t - _start[i]
		if age < 0.:
			continue
		var prop := _parts[i]
		var u := minf(1., age / .46)
		var bounce := 0.
		if age > .46 and age < .68:
			bounce = sin(PI * (age - .46) / .22)
		var fall := u * u - .089 * bounce
		match i:
			VASE:
				prop.rotation = -1.45 * fall
				prop.position = MOUNT[i] - Vector2(6. * u, 10. * u)
			SILK:
				prop.rotation = -1.98 * u + bounce * .22
				prop.position = MOUNT[i] + Vector2(-26. * u, 63. * fall)
			MIC:
				prop.rotation = 1.57 * fall
			CLOCK:
				prop.position = MOUNT[i] + Vector2(4. * u, 41. * fall)
				prop.rotation = 1.7 * u - .19 * bounce
			BLIND:
				prop.scale.y = 1. + .90 * fall


class Piece:
	extends "res://missions/tokyo/inn_plane.gd"
	var id: int
	var cord := true

	func _paint_plane() -> void:
		match id:
			VASE:
				place(V(-1365, -162))
				_branches()
			SILK:
				_lantern()
			MIC:
				_microphone()
			CLOCK:
				_clock()
			BLIND:
				_slat()

	func _lantern() -> void:
		dot("83233b", 0, 0, 17.3)
		dot("f6643a", 0, 0, 16.1)
		oval("ff9b48", -1, 0, 13, 16)
		oval("ffd476", -1, 0, 10, 16)
		for i in range(-3, 4):
			var w := sqrt(16. * 16. - i * i * 16.)
			l("c842279a", [-w, i * 4, w, i * 4], .72)
		for i in [-1, 1]:
			l("a6242d96", [i * 4, -14, i * 9, 0, i * 4, 14], .85)
			l("993232", [i * 4, -14, i * 13, 0, i * 4, 14], .44)
		box("532030", -6, -17, 12, 3)
		box("401629", -6, 15, 12, 3)
		box("ff9d66", -6, 15, 12, .78)
		dot("ffad46", 0, 19, 1.3)
		glow(V(0, 0), 26, "ffbc5980")

	func _microphone() -> void:
		oval("100b21", 0, 0, 17, 2.8)
		oval("4b1e34", 0, -1.5, 13, 1.3)
		box("ff866b", -7, -2.7, 9, .54)
		grad("140d24", "4c192e", -2, -57, 3.4, 56, 0)
		box("ffa47a", .72, -56, .72, 53)
		box("0d0c22", -3, -39, 5, 7)
		box("df6746", 1, -38, .76, 6)
		l("170c21", [-8, -55, 12, -69], 2.2)
		l("ff986f", [-8, -56, 12, -70], .5)
		dot("181026", -1, -60, 3.2)
		dot("f7965c", -1, -60, 1)
		l("180f23", [8, -69, 22, -62], 4.)
		l("f28b75", [9, -70, 21, -64], .64)
		dot("090e27", 23, -62, 3.6)
		dot("56344c", 24, -63, 2.5)
		l("ffddd1", [23, -65, 25, -64], .64)
		for i in [-1, 1]:
			l("12172a", [22 + i, -63, 24 + i, -61], .38)

	func _clock() -> void:
		dot("07112672", 3.5, 4, 14.5)
		dot("07112690", 1, 2, 15)
		dot("142039", 0, 0, 14)
		dot("ac774f", 0, 0, 13.2)
		dot("302439", 0, 0, 12.5)
		l("ffe194", [-12, -5, -9, -9, -5, -12], .68)
		l("edc375", [7, 11, 10, 8, 12, 5], .61)
		dot("c3d8ca", 0, 0, 11.4)
		for j in 12:
			var axis := Vector2.from_angle(j * TAU / 12.)
			var inside := axis * (7.6 if j % 3 == 0 else 9.2)
			l("203246", [inside.x, inside.y, axis.x * 10.6, axis.y * 10.6], .68)
		l("131935", [-4, -5, 0, 0, 7, -4], 1.05)
		l("99263a", [0, 0, 0, 8], .53)
		dot("172038", 0, 0, 1.1)
		dot("c99a6e", 0, 0, .61)
		g("efffff50", "b6efff00", [-10, -3, -6, -9, 1, -11, 6, -9, -8, 6])

	func _slat() -> void:
		for j in 10:
			var y := j * 7
			grad("140f26", "40213a", -22, y, 167, 6.5)
			grad("c64b1600", "e579283b", -22, y, 72, 6.5, 0)
			grad("e579283b", "c64b1600", 50, y, 95, 6.5, 0)
			box("e2814d", -22, y + 6., 167, .68)
			box("33243baa", -22, y + 6.4, 167, .35)
		for x in [16, 125]:
			box("1d1728", x, 0, 1.24, 69)
			box("8a4945", x + 1., 0, .54, 69)
		box("241329", -22, 70, 167, 3)
		box("cf7949", -22, 72, 166, .6)
		# Counterweight is hidden behind the slats after release.
		if cord:
			box("1b1127", 124.5, 73, 1.5, 15)
			oval("e18453", 125, 89, 1.8, 3)

	func _branches() -> void:
		# The larger maple stem leans left. Fine sprays balance it on the right.
		p(
			"331329",
			[
				1362,
				146,
				1356,
				125,
				1341,
				119,
				1328,
				107,
				1343,
				117,
				1358,
				122,
				1364,
				137,
				1374,
				116,
				1371,
				104,
				1376,
				116,
				1367,
				146
			]
		)
		var sprays := [
			[1357, 123, 1349, 108, 1334, 98],
			[1342, 118, 1332, 116, 1315, 108],
			[1349, 108, 1354, 99, 1354, 93],
			[1369, 131, 1387, 128, 1406, 114],
			[1373, 120, 1386, 111, 1392, 99],
			[1361, 137, 1346, 133, 1338, 126],
			[1374, 115, 1368, 108, 1363, 100],
			[1384, 128, 1394, 132, 1402, 129]
		]
		var rng := RandomNumberGenerator.new()
		rng.seed = 70129
		for stem in sprays:
			var root := V(stem[0], stem[1])
			var joint := V(stem[2], stem[3])
			var tip := V(stem[4], stem[5])
			l("461a2b", [root.x, root.y, joint.x, joint.y], .81)
			l("64202d", [joint.x, joint.y, tip.x, tip.y], .51)
			for j in 5:
				var node := joint.lerp(tip, (j + 1) * .2)
				var axis := (tip - joint).normalized().rotated(rng.randf_range(-1.54, 1.54))
				var leaf := node + axis * rng.randf_range(2., 6.)
				l("703030", [node.x, node.y, leaf.x, leaf.y], .34)
				var size := rng.randf_range(3.2, 6.6)
				var col: String = ["ba1e23", "e53c18", "ff7524", "9e1624"][rng.randi_range(0, 3)]
				for k in range(-2, 3):
					var vein := axis.rotated(k * .69) * size * (1. - absf(k) * .2)
					var side := vein.orthogonal() * .27
					var mid := leaf + vein * .42
					var end := leaf + vein
					p(
						col,
						[
							leaf.x,
							leaf.y,
							mid.x - side.x,
							mid.y - side.y,
							end.x,
							end.y,
							mid.x + side.x,
							mid.y + side.y
						]
					)
				var ray := leaf + axis * size * .75
				l("ffb34388", [leaf.x, leaf.y, ray.x, ray.y], .35)
		# Cobalt glaze and a gold band around the shoulder.
		g(
			"763545",
			"1a1a36",
			[
				1358,
				143,
				1373,
				143,
				1373,
				146,
				1378,
				150,
				1377,
				155,
				1371,
				162,
				1359,
				162,
				1354,
				155,
				1353,
				150,
				1358,
				146
			],
			0
		)
		oval("291531", 1365.5, 143, 10, 1.5)
		box("dc7340", 1356, 144, 19, .88)
		l("c77945", [1354, 150, 1366, 151, 1377, 150], .6)
		l("ffbd75", [1375, 153, 1374, 156, 1371, 159], .92)
		oval("e6a769b9", 1357, 152, 1., 1.5)
