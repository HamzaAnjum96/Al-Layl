extends "res://src/batch/plane.gd"
## Project once in the hotel's side elevation. The same steel triangles
## handle drawing, picking and the attachment of dents to the moving slide.
const P = preload("res://missions/new_york/projection.gd")
const SLIDE_X := Vector2(1100., 1164.)
const NOSE := 26.
const GUIDE := 15.
const GUIDE_X := Vector2(1080., 1184.)
const FACE := 19.
const SLIDE_TOP := 443.
const SLIDE_ROWS := 12
const SOLE := SLIDE_TOP + SLIDE_ROWS * 10. + 5.
const DELAY := .084
const TRAVEL := 100.
const STOP := .61
const INK := "06091e"
const DIRS := [-1., 1.]
var alley_lit := true
var released := false
var drop := 0.
var elapsed := 0.
var _iron := ShaderMaterial.new()
var _doors := Section.new()
var _frame := Section.new()
var _slide := Section.new()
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
	_door(953., 133.)
	_door(1054., 275.)
	_door(953., 417.)
	_freeze(_doors)
	_landing(1050., 1205., 275.)
	_flight(1004., 1144., 133.)
	_flight(1144., 1004., 275.)
	_landing(948., 1018., 133.)
	_landing(948., 1205., 417.)
	_ladder(GUIDE_X.x, GUIDE_X.y, 421., GUIDE)
	for y in [438., 488., 528.]:
		_beam(_at(1078, y, GUIDE), _at(1186, y, GUIDE), 3.9)
		for x in [GUIDE_X.x, GUIDE_X.y]:
			_bolt(_at(x, y, GUIDE))
	# Two steel shoes on the stationary guide catch the inner rails at full extension.
	for i in 2:
		var upper := _at(GUIDE_X[i], 538., GUIDE)
		var lower := _at(SLIDE_X[i], SLIDE_TOP + TRAVEL + 6., FACE)
		_beam(upper, lower, 4.12, "746178")
		_bolt(upper)
		box("110d24", lower.x - 2.65, lower.y - 4.5, 5.3, 8.)
		box("926e62", lower.x - 2.65, lower.y - 4.5, 5.3, .78)
	_freeze(_frame)
	_ladder(SLIDE_X.x, SLIDE_X.y, SLIDE_TOP, FACE)
	for x in [SLIDE_X.x, SLIDE_X.y]:
		var shoe := _at(x, SOLE, FACE)
		box("0c0b20", shoe.x - 2.1, shoe.y - 5., 4.2, 5.)
		box("976357", shoe.x - 2.1, shoe.y - 5., 4.2, 1.)
	_freeze(_slide)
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
	_move_slide(0.)
	for layer in [_frame, _slide, _doors]:
		layer.marks.clear()
		layer.queue_redraw()
	_spray.queue_redraw()


func strike(at: Vector2) -> String:
	var q := transform.affine_inverse() * at
	if q.x < 1298. or q.x > 1408. or q.y < 152. or q.y > 744.:
		return ""
	# Every connected piece of steel can shake the ladder loose.
	# Air between the slats passes the shot to the next plane.
	for layer in [_slide, _frame, _doors]:
		var local: Vector2 = layer.transform.affine_inverse() * q
		if layer.contains(local):
			released = released or layer != _doors
			layer.marks.append(local)
			layer.queue_redraw()
			return "metal"
	return ""


func _fall(t: float) -> float:
	return clampf((t - DELAY) / (STOP - DELAY), 0., 1.)


func advance(dt: float) -> bool:
	if not released or elapsed > STOP + .65:
		return false
	var before := elapsed
	elapsed += dt
	# Release, accelerate under gravity, bottom out on the stop. One
	# small bounce settles back into the guide without a second bang.
	var fall := _fall(elapsed)
	var bounce := clampf((elapsed - STOP) / .17, 0., 1.)
	_move_slide(TRAVEL * fall * fall - 12. * bounce * (1. - bounce))
	_spray.queue_redraw()
	return before < STOP and elapsed >= STOP


func _at(x: float, y: float, outset := 0.) -> Vector2:
	var h := P.SIDE * Vector3(x - P.WIDTH, y, 1.)
	return V(h.x + outset, h.y) / h.z


func _move_slide(distance: float) -> void:
	# At a fixed distance from the wall, a vertical drop on the side
	# projects as a shear. Both shoes meet the pavement on the same tick.
	drop = distance
	var a := _at(SLIDE_X.x, 0., FACE)
	var b := _at(SLIDE_X.y, 0., FACE)
	var near := _at(SLIDE_X.x, drop, FACE).y - a.y
	var far := _at(SLIDE_X.y, drop, FACE).y - b.y
	var slope := (far - near) / (b.x - a.x)
	_slide.transform = Transform2D(V(1., slope), Vector2.DOWN, V(0., near - a.x * slope))


func foot() -> Vector2:
	return transform * _at((SLIDE_X.x + SLIDE_X.y) * .5, SOLE + TRAVEL, FACE)


func present(t: float, drift: Vector2, _hotel, flash: float, train: Rect2) -> void:
	# P.depth is linear in x along the alley. This keeps wall anchors
	# flush with the brick and the stroke widths tied to the lens.
	var shear := P.LENS * drift * P.SLOPES.y
	transform = Transform2D(
		Vector2.RIGHT + shear, Vector2.DOWN, drift * P.LENS * P.PIVOT - shear * P.CORNER.x
	)
	_iron.set_shader_parameter("time_s", t)
	_iron.set_shader_parameter("slide", Vector2(_slide.transform.x.y, _slide.position.y))
	_iron.set_shader_parameter("alley_lit", float(alley_lit))
	_iron.set_shader_parameter("flash", flash)
	var lead := 1. - smoothstep(0., 190., absf(train.position.x - 1360.))
	_iron.set_shader_parameter("beam", lead if train.has_area() else 0.)


func _water() -> void:
	if not released:
		return
	# Each bead leaves a wet rung at the position and speed it had
	# at separation. The second spray comes from the shoes on impact.
	var ground := SOLE + TRAVEL
	for i in 30:
		var side: float = DIRS[i % 2]
		var land := i >= SLIDE_ROWS
		var phase := fposmod(i * .61, 1.)
		var shed := STOP + .089 * phase if land else DELAY + .31 * phase
		var age := elapsed - shed
		if age < 0. or age > .52:
			continue
		var pos := V(SLIDE_X[i % 2], ground - 3.)
		var dir := V(side * (8. + 3.2 * (i % 10)), -19. - 12. * (i % 7))
		if not land:
			var fall := _fall(shed)
			pos.y = SLIDE_TOP + 7. + i * 10. + TRAVEL * fall * fall
			dir.y += 2. * TRAVEL * fall / (STOP - DELAY)
		pos += age * dir + V(0., 207. * age * age)
		if pos.y > ground:
			continue
		var tint := Color(
			"fce1a8" if side > 0 and alley_lit else "b7deff", 1. - smoothstep(.23, .52, age)
		)
		var end := pos - (dir + V(0., 414. * age)) * .032
		_spray.draw_line(_at(pos.x, pos.y, FACE), _at(end.x, end.y, FACE), tint, .78, true)


# Opaque steel only. Antialiasing skirts must not plug the gaps.
func _bar(c: String, a: Vector2, b: Vector2, w: float) -> void:
	var d := (b - a).orthogonal().normalized() * w * .5
	_add_indices(PackedInt32Array([0, 1, 2, 2, 1, 3]))
	_xy.append_array(PackedVector2Array([a - d, a + d, b - d, b + d]))
	var tint := paint(c)
	for j in 4:
		_tints.append(tint)


func _beam(a: Vector2, b: Vector2, w: float, rim := "6c718e") -> void:
	var d := (b - a).orthogonal().normalized()
	if d.y > 0. or (d.y == 0. and d.x > 0.):
		d = -d
	d *= w * .32
	_bar(INK, a, b, w)
	_bar(rim, a + d, b + d, w * .19)


func _bolt(q: Vector2) -> void:
	box("151431", q.x - 1., q.y - 1., 2., 2.)
	box("a79b9f", q.x - .9, q.y - 1., 1.2, .8)


func _panel(x: float, y: float, w: float, h: float, top: String, bottom: String) -> void:
	var quad := PackedVector2Array([_at(x, y), _at(x + w, y), _at(x + w, y + h), _at(x, y + h)])
	shade_shape(quad, PackedColorArray([Color(top), Color(top), Color(bottom), Color(bottom)]))


func _door(x: float, y: float) -> void:
	# Recess, folded frame, two pressed panels, strap hinges and a lever.
	_panel(x, y - 75., 54., 75., INK, "111128")
	_panel(x + 4., y - 70., 46., 70., "252448", "43435c")
	_panel(x + 8., y - 65., 37., 30., "11132c", "283256")
	_panel(x + 8., y - 29., 37., 24., "26243d", "393653")
	_beam(_at(x, y - 75.), _at(x + 54., y - 75.), 3.3, "676283")
	_bar("534e69", _at(x + 4., y - 70.), _at(x + 4., y), .95)
	_bar("16112b", _at(x + 6., y - 68.), _at(x + 47., y - 68.), 1.4)
	_bar("5a5274", _at(x + 45., y - 65.), _at(x + 45., y - 35.), .64)
	for h in [y - 58., y - 13.]:
		_panel(x + 47., h, 6., 8., "777087", "181834")
		_panel(x + 47., h + 2., 6., 1.6, "9c8e87", "524958")
	for u in [y - 35., y - 5.]:
		_bar("5a5c76", _at(x + 8., u), _at(x + 45., u), .7)
	_panel(x + 7., y - 36., 7., 10., INK, "282036")
	_panel(x + 9., y - 36., 4., 7., "dca363", "644043")
	_bar("271624", _at(x + 11., y - 31.), _at(x + 22., y - 31.), 2.2)
	_bar("cca275", _at(x + 11., y - 32.), _at(x + 22., y - 32.), 1.05)


func _flight(a: float, b: float, y: float) -> void:
	var run := b - a
	var start := _at(a, y, 7.)
	var end := _at(b, y + 142., 7.)
	_beam(start, end, 3.7, "353856")
	# Treads bridge the two stringers. Give every step a wet nosing.
	for j in range(1, 15):
		var x := a + j * run / 15.
		var h := y + j * 142. / 15.
		_beam(_at(x, h, 7.), _at(x, h, NOSE), 3.15, "787490")
	_beam(_at(a, y, NOSE), _at(b, y + 142., NOSE), 4.8)
	for j in 6:
		var x := a + j * run / 5.
		var h := y + j * 142. / 5.
		var base := _at(x, h, NOSE)
		_beam(base, _at(x, h - 32., NOSE), 1.85)
		_bolt(base)
	_beam(_at(a, y - 32., NOSE), _at(b, y + 110., NOSE), 2.65, "8587ad")


func _landing(a: float, b: float, y: float) -> void:
	# Cantilevered platform and knee braces under the grating.
	for x in [a, b]:
		_beam(_at(x, y + 29.), _at(x, y + 3., NOSE), 3.1, "4d5169")
		_beam(_at(x, y + 29.), _at(x, y), 2.6, "424055")
		_beam(_at(x, y), _at(x, y, NOSE), 5.8)
		_beam(_at(x, y - 32.), _at(x, y - 32., NOSE), 2.6)
		for d in [0., 13., NOSE]:
			_beam(_at(x, y, d), _at(x, y - 32., d), 1.85)
	# The underside is open mesh rather than a solid slab.
	var count := ceili((b - a) / 22.)
	for j in range(1, count):
		var x := lerpf(a, b, float(j) / count)
		_bar("09091f", _at(x, y), _at(x, y, NOSE), 1.44)
	_beam(_at(a, y), _at(b, y), 4.)
	_beam(_at(a, y, NOSE), _at(b, y, NOSE), 5.7)
	for j in count + 1:
		var x := lerpf(a, b, float(j) / count)
		var post := _at(x, y, NOSE)
		_beam(post, _at(x, y - 32., NOSE), 2.64 if j % 4 == 0 else 1.47)
		_bolt(post)
		if j % 4 == 0:
			var collar := _at(x, y - 27., NOSE)
			box("191632", collar.x - 1.7, collar.y, 3.4, 3.)
			box("85727f", collar.x - 1.7, collar.y, 3.4, .65)
	_beam(_at(a, y - 32., NOSE), _at(b, y - 32., NOSE), 2.72, "9193b4")


func _ladder(a: float, b: float, top: float, depth: float) -> void:
	for x in [a, b]:
		_beam(_at(x, top, depth), _at(x, top + 122., depth), 2.88)
	for j in SLIDE_ROWS:
		var y := top + j * 10. + 7.
		if depth == GUIDE:
			_beam(_at(a, y, depth), _at(b, y, depth), 2.03, "42445b")
		else:
			_beam(_at(a, y, depth), _at(b, y, depth), 2.45, "797587")
			_bolt(_at(a, y, depth))
			_bolt(_at(b, y, depth))
