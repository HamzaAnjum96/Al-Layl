extends "res://src/batch/plane.gd"
## A commuter carriage, drawn in coach space around its centre. A trip
## shares the same moving transform for the enamel, the rain and the hits.
const INK := "080d25"
const WINDOWS := [39, 78, 152, 191, 267, 306]
var serial := 0
var holes := PackedVector2Array()
var dark := 0


func _init() -> void:
	material = ShaderMaterial.new()
	material.shader = preload("res://missions/tokyo/viaduct_coach.gdshader")


func reset() -> void:
	dark = 0
	holes.clear()
	queue_redraw()


func move(center: float, direction: float, clock: float) -> void:
	visible = center > -667. and center < 875.
	if visible:
		transform = Transform2D(Vector2(direction, 0), Vector2.DOWN, V(center, 411))
		material.set_shader_parameter("motion", Vector3(center, direction, clock))


func strike(at: Vector2) -> String:
	if not visible:
		return ""
	var q := transform.affine_inverse() * at
	q.x += 223.
	if not Rect2(0, 0, 446, 81).has_point(q):
		return ""
	var glass := q.y > 17 and q.y < 51
	if serial == 0 and q.x > 391:
		if q.x > 423 and q.y < 15:
			return ""
		for j in 2:
			if q.distance_to(V(407 + 22 * j, 53)) < 6.:
				dark |= (1 << j)
				glass = true
	holes.append(q)
	queue_redraw()
	return "glass" if glass else "metal"


func _paint_plane() -> void:
	place(V(-223, 0))
	# Bellows, truck and steel roof.
	box(INK, -8, 18, 19, 56)
	for i in 4:
		box("344974", -8 + i * 3, 19, 1.3, 47)
	box(INK, 9, 73, 412, 13)
	for x in [72, 247]:
		g("455782", "182046", [x, -1, x + 7, -6, x + 82, -6, x + 89, 0, x + 89, 3, x, 3])
		for j in 16:
			box("131c41", x + 13 + 4 * j, -4, 2., 4.)
		box("7389c3", x + 6, -6, 73, .86)
	if serial == 1:
		l(INK, [177, -2, 233, -16, 190, -25], 2.25)
		l("667fb3", [175, -25, 222, -25], 1.32)
		l(INK, [169, -2, 225, -16], 1.)
	var length := 395. if serial == 0 else 446.
	g("94a1bd", "24294c", [0, 5, 8, 0, length - 5, 0, length, 9, length, 17, 0, 17])
	box("9fadc7", 7, .55, length - 14, .67)
	box("9caecd", 1, 10, length - 1, 1.)
	box("101631", 0, 12, length, 49)
	g("494771", "162141", [0, 53, length, 53, length, 78, 0, 78])
	box("49c56a", 0, 57, length, 7.5)
	box("8bc765", 0, 57, length, 1.25)
	box("194055", 0, 64.75, length, 2.)
	box("57688f", 0, 68, length, .95)
	box("3e537b", 0, 76, length, 1.4)
	for x in WINDOWS:
		_pane(x)
	for j in [4, 117, 231, 345]:
		_door(j)
	if serial == 0:
		_cab()
	else:
		_pane(381)
		box("7283b3", 427, 9, 3, 52)
		box("22335a", 430, 12, 12, 46)
		box("122041", 433, 17, 5, 31)
	for v in holes:
		if v.y > 17. and v.y < 51.:
			for i in 6:
				var d := Vector2.from_angle(i * 1.047 + v.x)
				var u := v + d * 4. + d.orthogonal()
				var w := v + d * (8. + 3. * sin(i * 5. + v.y))
				l("fff2c592", [v.x, v.y, u.x, u.y, w.x, w.y], .52)
		star("d9d8bb", v.x, v.y, 3.6)
		dot("101327", v.x, v.y, 2.27)


func _pane(x: int) -> void:
	g("62334a", "fed090", [x, 20, x + 3, 17, x + 33, 17, x + 36, 20, x + 36, 49, x, 49])
	box("ffd67f", x + 3, 18, 31, 1.72)
	box("f4b05c", x + 1, 22, 34, 3.1)
	box("9e5948", x + 1, 26, 34, .9)
	for j in [8, 24]:
		var a: int = x + j
		box("774550", a, 23, 1, 5)
		l("73424d", [a + .5, 28, a - 1., 31, a + 2., 31, a + .5, 28], .6)
	box("8d5455", x + 16, 18, 1.56, 31)
	box("ffe191", x + 17.5, 18, .92, 31)
	# Empty seat backs, brushed metal and a folded map on the glass.
	box("9d5950", x + 1, 43, 34, 6)
	box("fbbb73", x + 2, 43, 32, .86)
	box("b07d5b", x + 24, 33, 9, 5)
	box("f9cb87", x + 25, 34, 7, .77)
	p("fff6da38", [x + 19, 19, x + 28, 19, x + 13, 49, x + 4, 49])
	box("6074a1", x + 2, 49, 32, .79)
	glow(V(x + 18, 38), 41, "ff962957", .72)


func _door(x: int) -> void:
	g("485477", "303858", [x, 13, x + 31, 13, x + 31, 76, x, 76])
	box(INK, x + 14, 13, 2, 63)
	for i in 2:
		var a := x + 2 + i * 15
		box("1c2143", a, 18, 12, 29)
		box("ffc074", a + 1, 19, 10, 27)
		box("ae6854", a + 6, 19, .94, 27)
		box("795359", a + 2, 40, 8, 6)
		box("2a985d", a - 1, 57, 13, 7.41)
		box("ffc989", a + 4, 35, 6, 3)
		box("617196", a + 1, 52, 4, 1.25)


func _cab() -> void:
	g("7885a2", "2c3050", [377, 0, 414, 0, 431, 5, 438, 15, 444, 42, 446, 71, 438, 80, 377, 80])
	box("292443", 377, 12, 14, 66)
	box("0c1833", 379, 16, 10, 30)
	box("7e98b9", 379, 47, 10, 1)
	p("131737", [393, 9, 428, 10, 435, 16, 442, 43, 441, 59, 393, 59])
	g("374a6a", "101b36", [397, 19, 416, 19, 420, 46, 396, 46])
	g("727597", "24345a", [419, 19, 431, 19, 438, 46, 423, 46])
	p("ffdc9b48", [397, 36, 404, 22, 410, 22, 399, 46, 397, 46])
	box("e8a348", 397, 13, 13, 3.)
	for i in 6:
		box("ffe2a1", 415 + i * 2, 13, .92, 3.)
	box("38ab6a", 377, 57, 15, 7.5)
	box("368c55", 392, 59, 51, 6)
	box("5bbc75", 392, 59, 51, 1.2)
	p("19223b", [393, 67, 445, 67, 441, 79, 391, 79])
	box("667093", 397, 71, 39, 1.22)
	box("f2c082", 395, 72, 3.2, 1.)
	box("915257", 431, 71, 6, 3)
	for j in 2:
		var x := 407 + j * 22
		dot(INK, x, 53, 5.4)
		dot("816258", x, 53, 4.2)
		if dark & (1 << j):
			continue
		glow(V(x, 53), 54, "ff9327c7", .81)
		glow(V(x, 53), 17, "ffe388ee")
		dot("ffefb0", x, 53, 3.7)
		dot("fffbe4", x, 53, 2.4)
		l("ffefa675", [x - 14, 53, x + 33, 53], .81)
	if dark != 3:
		g("ffcb6540", "ffdf9400", [440, 48, 563, 37, 563, 82, 440, 58], 0)
