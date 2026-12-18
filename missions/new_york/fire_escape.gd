extends "res://src/batch/plane.gd"
## The recessed stairs, stationary guide and sliding ladder share one set
## of pressed-steel profiles. Test the same triangles sent to the canvas.
const P = preload("res://missions/new_york/projection.gd")
const CATCH := Vector2(-29., 501.)
const TRAVEL := 100.
const STOP := .61
const INK := "06091e"
const DIRS := [-1., 1.]
var released := false
var elapsed := 0.
var _iron := ShaderMaterial.new()
var _frame := Section.new()
var _slide := Section.new()
var _lock := Section.new()
var _spray := preload("res://src/ink.gd").new()


class Section:
	extends Node2D
	var points: PackedVector2Array
	var faces: PackedInt32Array
	var colors: PackedColorArray
	var surface: PackedVector2Array
	var marks := PackedVector2Array()

	func contains(q: Vector2) -> bool:
		for i in range(0, faces.size(), 3):
			var a := points[faces[i]]
			var b := points[faces[i + 1]]
			var c := points[faces[i + 2]]
			if q.y < minf(a.y, minf(b.y, c.y)) or q.y > maxf(a.y, maxf(b.y, c.y)):
				continue
			if q.x < minf(a.x, minf(b.x, c.x)) or q.x > maxf(a.x, maxf(b.x, c.x)):
				continue
			if Geometry2D.point_is_inside_triangle(q, a, b, c):
				return true
		return false

	func _draw() -> void:
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(), faces, points, colors, surface
		)
		for at in marks:
			draw_circle(at, 1.9, Color("090720"), true, -1., true)
			draw_arc(at, 1.84, .5, 2.96, 6, Color("ed9960"), .77, true)


func _ready() -> void:
	_iron.shader = preload("res://missions/new_york/fire_escape.gdshader")
	material = _iron
	for row in 3:
		var y := 133. + 142. * row
		if row < 2:
			_flight(y)
		_landing(y)
	_ladder(-32., -1., 418., 12)
	for y in [453., 502., 539.]:
		l(INK, [-34, y, 1, y], 5.)
		l("515577", [-34, y - 2, 1, y - 2], 1.15)
		for x in [-31., -1.]:
			_bolt(x, y)
	_freeze(_frame)
	_ladder(-27., -6., 443., 12)
	for x in [-27., -6.]:
		box("0c0b20", x - 3, 561., 6., 7.)
		box("976357", x - 3, 561., 6., 1.5)
	_freeze(_slide)
	# The enamelled pin holds the lower section. The gap between the
	# two guides stays open above and below this actual catch.
	p("110a20", [-38, 493, -33, 489, -21, 489, -18, 495, -18, 510, -35, 510, -38, 506])
	g("f04a26", "590b28", [-36, 493, -21, 493, -21, 507, -36, 507])
	l("ffd17d", [-36, 493, -23, 493, -21, 495], 1.5)
	box("170b21", -32, 494, 6, 8)
	_bolt(-34., 496.)
	_bolt(-23., 503.)
	l("d07b38", [-29, 495, -31, 502], 2.7)
	l("feb968", [-28.2, 495, -30.2, 502], .82)
	_ring(CATCH + V(-2., 4.), 4.11, 1.48)
	_freeze(_lock)
	add_child(_spray)
	_spray.draw.connect(_water)
	reset()


func _freeze(steel: Section) -> void:
	steel.points = _xy
	steel.faces = _tri
	steel.colors = _tints
	steel.surface.resize(_xy.size())
	steel.surface.fill(Vector2(2. if steel == _slide else 0., 0.))
	_xy = PackedVector2Array()
	_tri = PackedInt32Array()
	_tints = PackedColorArray()
	steel.use_parent_material = true
	add_child(steel)


func reset() -> void:
	released = false
	elapsed = 0.
	_slide.position = Vector2.ZERO
	_lock.visible = true
	for layer in [_frame, _slide, _lock]:
		layer.marks.clear()
		layer.queue_redraw()
	_spray.queue_redraw()


func at_catch(at: Vector2) -> bool:
	var q := transform.affine_inverse() * at
	return not released and q.distance_squared_to(CATCH) < 280. and _lock.contains(q)


func strike(at: Vector2) -> String:
	var q := transform.affine_inverse() * at
	if q.x < -76. or q.x > 60. or q.y < 86. or q.y > 671.:
		return ""
	if not released and _lock.contains(q):
		released = true
		_lock.hide()
		return "latch"
	for layer in [_slide, _frame]:
		var local: Vector2 = q - layer.position
		if layer.contains(local):
			layer.marks.append(local)
			layer.queue_redraw()
			return "metal"
	return ""


func advance(dt: float) -> bool:
	if not released or elapsed > STOP + .65:
		return false
	var before := elapsed
	elapsed += dt
	# Release, accelerate under gravity, bottom out on the stop. One
	# small bounce settles back into the guide without a second bang.
	var fall := clampf((elapsed - .084) / (STOP - .084), 0., 1.)
	var bounce := clampf((elapsed - STOP) / .17, 0., 1.)
	_slide.position.y = TRAVEL * fall * fall - 12. * bounce * (1. - bounce)
	_spray.queue_redraw()
	return before < STOP and elapsed >= STOP


func present(t: float, drift: Vector2, hotel, flash: float, train: Rect2) -> void:
	var base := P.RIVER + P.LENS * drift * (P.PIVOT - .18)
	transform = Transform2D(P.p(1, 0) - P.RIVER, P.p(0, 1) - P.RIVER, base)
	_iron.set_shader_parameter("time_s", t)
	_iron.set_shader_parameter("drop", _slide.position.y)
	_iron.set_shader_parameter(
		"windows", PackedColorArray([hotel.spills[0], hotel.spills[6], hotel.spills[12]])
	)
	_iron.set_shader_parameter("sconce", float((hotel.dark_lamps() & 1) == 0))
	_iron.set_shader_parameter("flash", flash)
	var distance := train.position.x - base.x
	var lead := 1. - smoothstep(0., 197., absf(distance - 61.))
	_iron.set_shader_parameter("beam", lead if train.has_area() else 0.)


func _water() -> void:
	if not released:
		return
	# Water shed by the moving rails leaves their plane at the stop.
	for i in 30:
		var side: float = DIRS[i % 2]
		var hit := i >= 12
		var age := elapsed - (STOP if hit else 0.) - .089 * fposmod(i * .61, 1.)
		if age < 0. or age > .52:
			continue
		var pos := V(-16.5 + side * 11., 660. if hit else CATCH.y)
		var dir := V(side * (8. + 3.2 * (i % 10)), -19. - 12. * (i % 7))
		pos += age * dir + V(0., 207. * age * age)
		if hit and pos.y > 668.:
			continue
		var tint := Color("fce1a8" if side > 0 else "b7deff", 1. - smoothstep(.23, .52, age))
		_spray.draw_line(pos, pos - (dir + V(0., 414. * age)) * .028, tint, .8, true)


func l(c: Variant, a: Array, w := 1.5) -> void:
	# Opaque edges only. Transparent antialiasing skirts would count
	# as shootable metal when aiming through a gap between pickets.
	for i in range(0, a.size() - 2, 2):
		var start := V(a[i], a[i + 1])
		var end := V(a[i + 2], a[i + 3])
		var d := (end - start).orthogonal().normalized() * w * .5
		_add_indices(PackedInt32Array([0, 1, 2, 2, 1, 3]))
		_xy.append_array(PackedVector2Array([start - d, start + d, end - d, end + d]))
		for j in 4:
			_tints.append(paint(c))


func _bolt(x: float, y: float) -> void:
	box("18142b", x - 1.34, y - 1.4, 2.68, 2.8)
	box("ad8792", x - 1.3, y - 1.34, 1.7, 1.03)


func _ring(c: Vector2, r: float, w: float) -> void:
	for i in 12:
		var a := c + r * Vector2.from_angle(i * TAU / 12.)
		var b := c + r * Vector2.from_angle((i + 1) * TAU / 12.)
		l("ffc362" if i in [0, 1, 5, 6, 7, 8, 9] else "bf6b39", [a.x, a.y, b.x, b.y], w)


func _flight(y: float) -> void:
	# Open risers with a thin wet nosing, far stringer behind the steps.
	for dx in [-14., 14.]:
		l(INK, [-30 + dx, y + 142, 43 + dx, y], 5.8)
		l("454b72", [-32 + dx, y + 141, 41 + dx, y], 1.12)
		l(INK, [-30 + dx, y + 117, 43 + dx, y - 25], 2.72)
		l("655e8a", [-31 + dx, y + 116, 42 + dx, y - 26], .85)
	for j in 15:
		var x := 43. - j * 73. / 15.
		var h := y + 142. * j / 15.
		g("262647", "09091c", [x - 17, h, x + 14, h - 1, x + 18, h + 3, x - 13, h + 4])
		box(INK, x - 14, h + 3, 32, 2.27)
		l("726482", [x - 14, h + 3, x + 18, h + 2], 1.27)
		l("262049", [x - 15, h + 3, x - 18, h], 2.5)
		if j % 3 == 0:
			for d in DIRS:
				box(INK, x + d * 14 - 1, h - 25, 2.4, 28)
				_bolt(x + d * 14, h + 1)
		_bolt(x - 15, h + 1)


func _landing(y: float) -> void:
	# Triangulated brackets under each landing and two depths of rail.
	l(INK, [-60, y + 2, -6, y + 31, 36, y + 5], 4.)
	l("484266", [-53, y + 4, -5, y + 29, 30, y + 6], .99)
	l(INK, [-7, y + 8, -7, y + 30], 3.2)
	p("100b21", [-18, y + 20, 4, y + 21, -6, y + 33])
	_bolt(-7, y + 25)
	l(INK, [-68, y, -68, y - 32, -46, y - 37, 56, y - 36, 56, y], 3.)
	l("645373", [-68, y - 34, -46, y - 38, 56, y - 37], .84)
	for i in 15:
		var x := -67. + (8.7 * i)
		var q := (-44. - x) / 24. if i < 3 else (x + 44.) / 100.
		var top := y - 27. - 5. * q
		box(INK, x - 1, top, 2.36, y + 4. - top)
		box("465581", x - 1, top, .62, 20.)
		if i % 4 == 2:
			box(INK, x - 2.2, top - 2, 4.8, 33.)
			box("34354b", x - 1.6, top - 2, 1., 29.)
			for at in [top + 4., top + 22.]:
				box("150d24", x - 3, at, 6., 4.)
				box("9c7679", x - 3, at, 6., 1.07)
	p("08071e", [-70, y, -29, y - 4, 58, y, 48, y + 8, -47, y + 10, -70, y + 5])
	g("232145", "0c0e22", [-46, y + 2, 56, y - 1, 56, y + 6, -46, y + 10])
	for i in 13:
		_bolt(-64 + i * 9.65, y + 3)
	for h in [y, y - 27., y - 7.]:
		l(INK, [-69, h - 4, -45, h + 1, 56, h - 3], 3.4)
		l("81749b", [-69, h - 6, -45, h - .6, 56, h - 4.7], 1.32)
	l(INK, [-68, y - 32, -68, y, -46, y + 6, -46, y - 28], 3.4)
	l("767599", [-70, y - 32, -70, y], .97)


func _ladder(a: float, b: float, top: float, n: int) -> void:
	for x in [a, b]:
		g(
			"1a1a32",
			"05081b",
			[x - 2, top, x + 2, top, x + 2, top + 10 * n + 2, x - 2, top + 10 * n + 2],
			0
		)
		box("505478", x - 2, top, 1., 10 * n)
		box("34233b", x + .69, top, 1.34, 10 * n)
	for j in n:
		var y := top + j * 10. + 6.
		box(INK, a, y, b - a, 3.14)
		box("595471", a, y, b - a, 1.12)
		_bolt(a, y + 1)
		_bolt(b, y + 1)
