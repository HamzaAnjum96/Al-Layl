extends "res://src/batch/plane.gd"
## Riders share their carriage's glass shader. The same clipped silhouette
## feeds the paint batch and hit test, including while bowing below the sill.
const PLACES := [
	[39, 0, 0], [78, 1, 1], [152, 0, 2], [152, 1, 3],
	[267, 1, 4], [306, 0, 2], [381, 1, 0]
]
var alarm := INF
var hits := {}
var cracks := {}
var _dark := {}
var _time := 0.
var _forms := {}
var _bounds := Vector2.ZERO
var _seat := 0


func reset() -> void:
	alarm = INF
	hits.clear()
	cracks.clear()


func strike(q: Vector2) -> bool:
	for i in _forms:
		for shape in _forms[i]:
			if Geometry2D.is_point_in_polygon(q, shape):
				if not hits.has(i):
					hits[i] = _time
				return true
	return false


func _draw() -> void:
	if not _tri.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tri, _xy, _tints)
	for crack in cracks:
		crack.paint(get_canvas_item(), float(not _dark.has(cracks[crack])), .19)


func _ink(color: Color, pose: Transform2D, points: Array) -> void:
	var face := pose * pts(points)
	for j in face.size():
		face[j] = Vector2(clampf(face[j].x, _bounds.x, _bounds.y), minf(48., face[j].y))
	var indices := Geometry2D.triangulate_polygon(face)
	if indices.is_empty():
		return
	_forms[_seat].append(face)
	_add_indices(indices)
	_xy.append_array(face)
	for j in face.size():
		_tints.append(color)


func present(t: float, car: int, dark: Dictionary) -> void:
	_time = t
	_dark = dark
	_xy.clear()
	_tri.clear()
	_tints.clear()
	_forms.clear()
	for i in PLACES.size():
		var data: Array = PLACES[i]
		var x: int = data[0]
		if x == 381 and car == 0:
			continue
		var side: int = data[1] ^ (car % 2)
		var style: int = (data[2] + car) % 5
		var beat := i * 1.73 + car * 2.4
		var wounded: float = hits.get(i, INF)
		var lag := .11 + .17 * absf(sin(beat))
		# A hit during a flinch continues the drop from the current pose.
		var down := maxf(smoothstep(lag, lag + .42, t - alarm), smoothstep(.02, .34, t - wounded))
		if down >= 1.:
			continue
		_seat = i
		_forms[i] = []
		_bounds = Vector2(x + 18.4, x + 35.7) if side else Vector2(x + .3, x + 15.8)
		var facing := -1. if side else 1.
		var sway := .82 * sin(4.4 * t + car) + .49 * sin(2.7 * t + beat)
		var breath := sin(2.4 * t + beat)
		var lift := 5. if style == 1 or style == 3 else 0.
		var tip := down * (-.97 if wounded < INF else .78)
		var base := Vector2((_bounds.x + _bounds.y) * .5 + sway, 31.1 + lift + .47 * breath + 22. * down)
		var pose := Transform2D(facing * (.06 * sway + tip), Vector2(facing, 1.), 0., base)
		var neck := pose * Transform2D(.16 * sin(3.2 * t + beat) + (.35 if style == 3 else 0.), Vector2.ZERO)
		_rider(style, pose, neck, not dark.has(x), t - wounded)


func _rider(style: int, pose: Transform2D, neck: Transform2D, lit: bool, age: float) -> void:
	var coat := Color("241833") if lit else Color("141932")
	var face := Color("171531") if lit else Color("0a1025")
	var fold := Color("784147") if lit else Color("233059")
	var edge := Color("ffc176") if lit else Color("526599")
	if age >= 0. and age < .075:
		edge = Color("fff8cf")
		coat = Color("9d4750")
	_ink(coat, pose, [-6,18, -5,6, -2,4, 1,4, 4,6, 5,18])
	_ink(fold, pose, [-5,6, -2,4, 1,4, -2,6, -5,12])
	_ink(edge, pose, [-5,6, -2,3.6, 1,4, -1,4.6])
	_ink(face, pose, [-2,1, 1,1, 1,4, -1,5, -2,4])
	_ink(face, neck, [-3.3,-2, -2,-4, .6,-4.3, 2.9,-2.8, 3.3,.8, 2.4,2.9, -.4,3, -3,.6])
	_ink(edge, neck, [-3.3,-2, -2,-4.3, .6,-4.6, 2.9,-2.8, .2,-3.65, -1.7,-3.45])
	match style:
		1, 4:
			_ink(face, neck, [-5,-3, -4,-4.8, -2,-4.7, -.8,-2.3, -3,-1])
			_ink(edge, neck, [-5,-3, -4,-5, -2,-4.7, -3.7,-4.2])
			_ink(fold, pose, [1,4, 4,6, 3,14, 1,9])
		2:
			_ink(face, neck, [-3,-2, 2,-3.1, 5.7,-2, 2,-1.4])
			_ink(edge, neck, [1,-3.35, 3,-3, 5.7,-2, 2,-2.55])
			_ink(face, pose, [-5,7, -7,3, -5,-2, -3,-2, -4.6,3, -2,6])
		3:
			_ink(fold, pose, [1,9, 4,4, 7,3, 6,8, 4,11])
			_ink(edge, pose, [4,4, 7,3, 6,4.6, 3,5.5])
		_:
			_ink(edge, pose, [-.8,5, 1,3.5, 2.5,4.6, 1,7.8])
			_ink(fold, pose, [-1,5, 0,10, -3,6])
