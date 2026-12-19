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
		dot("07112690", 1, 2, 15)
		dot("142039", 0, 0, 14)
		dot("69899c", 0, 0, 12.5)
		dot("c3d8ca", 0, 0, 11.4)
		for j in 12:
			var axis := Vector2.from_angle(j * TAU / 12.)
			var inside := axis * (7.6 if j % 3 == 0 else 9.2)
			l("203246", [inside.x, inside.y, axis.x * 10.6, axis.y * 10.6], .68)
		l("131935", [-4, -5, 0, 0, 7, -4], 1.05)
		l("99263a", [0, 0, 0, 8], .53)
		dot("172038", 0, 0, 1.1)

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
		var rng := RandomNumberGenerator.new()
		rng.seed = 70129
		var twigs := [
			V(1336, 108), V(1354, 121), V(1364, 98), V(1397, 103), V(1407, 120), V(1380, 115)
		]
		for i in twigs.size():
			var tip: Vector2 = twigs[i]
			var neck := V(1365, 143)
			var joint := neck.lerp(tip, .59) + V(3 - i, 5)
			l("49102a", [1366, 151, joint.x, joint.y, tip.x, tip.y], 1.24)
			for j in 7:
				var side := -1. if j % 2 else 1.
				var node := joint.lerp(tip, j / 7.)
				var bud := node + V(side * rng.randf_range(4., 10.), -rng.randf_range(4., 9.))
				l("571f28", [node.x, node.y, bud.x, bud.y], .68)
				var size := .54 + .58 * rng.randf()
				for k in 3:
					var tip2 := bud + Vector2.from_angle(-2.86 + .81 * k) * 6. * size
					p(
						"dc3920" if j % 2 else "b0161a",
						[bud.x - 1., bud.y + 1.8, tip2.x, tip2.y, bud.x + 1.6, bud.y - 1.2]
					)
				p(
					"972033" if j % 3 else "d74424",
					[bud.x, bud.y, bud.x + 3, bud.y - 4, bud.x + 1, bud.y + 1, bud.x - 4, bud.y - 2]
				)
		g("482241", "20142b", [1355, 143, 1376, 143, 1371, 162, 1358, 162])
		box("83252d", 1353, 142, 25, 3.)
		l("f99143", [1374, 146, 1371, 159], 1.)
