@tool
extends Node2D
## A forked silk standard. Fold, colour, silhouette and pick share the same
## sections, sampled in the parent's plane even when the dhow is pitching.
const Breeze := preload("res://src/air/breeze.gd")
const N := 24
const ROWS := 8
const INK := Color("17102b")
const GOLD := Color("ffce77")
const WARP := Color("ffa555")
const SHADE := Color("450e38")
const PEAK := Color("ed3d3a")
const WEFT := Color("ffe493")

var tether := Vector2.ZERO
var knot := Vector2.ZERO
var released := -1.
var outline := PackedVector2Array()
var _river := false
var _clock := 0.
var _landing := 0.
var _age := 0.
var _scale := 1.
var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _scar := PackedVector2Array()


func _init(mooring := Vector2(1309, 103), river := false) -> void:
	tether = mooring
	_river = river
	_landing = 1.65 if river else 3.25
	_scale = .57 if river else 1.
	_points.resize((N + 1) * ROWS)
	_colors.resize(_points.size())
	# Leave the centre open beyond the split. Lit edges are strips of
	# bias tape and stay a constant fraction of the cloth as it folds.
	for i in N:
		for j in [0, 2, 4, 6]:
			var k: int = i * ROWS + j
			_indices.append_array(PackedInt32Array([k,k+1,k+ROWS,k+ROWS,k+1,k+ROWS+1]))
	begin_round()


func begin_round() -> void:
	released = -1.
	_scar.clear()
	present(0.)


func render_world(time: float, _drift: Vector2) -> void:
	present(time)


func present(t: float) -> void:
	_clock = t
	if released >= 0. and _age >= _landing + 1.1 and t - released >= _age:
		return
	var gust := Breeze.pulse(t, tether.x)
	knot = tether
	_age = maxf(0., t - released) if released >= 0. else 0.
	var u := minf(1., _age / _landing)
	var fold := smoothstep(.85, 1., u)
	var t_free := minf(_age, _landing)
	if _age > 0.:
		# Drag builds over the first fraction of a second. A strip reaches
		# terminal speed long before the foot of the tower.
		var shift := (tether.x - 800.) * Breeze.TRAVEL
		var air := Breeze.drift(released + shift + t_free) - Breeze.drift(released + shift)
		var drop := (u - .137 * (1. - exp(-7.3 * u))) / .8631
		var floor_y := 534. if _river else 681.
		knot.x += air * (203. if _river else 146.) * smoothstep(0., .33, t_free)
		knot.y = lerpf(tether.y, floor_y, drop) + 9. * sin(15.*u) * sin(PI*u)
		if _river and _age > _landing:
			knot.x -= 18. * (_age - _landing)
	# On the quay the loose pennant disappears into a broken oval of water.
	if _river and _age > _landing + .25:
		outline.clear()
		queue_redraw()
		return
	var free := smoothstep(0., .45, _age) * (1. - fold)
	var turn := -.7 * free * (.77 + sin(t_free * 5.3))
	var pinch := 1. - (.92 if not _river else .99) * fold
	var phase := (t - tether.x * .00037) * 4.3 + .74 * gust
	var spread := _scale * (1. - .38 * fold)
	var a := knot
	var prev := 0.
	var pulse := .57 + .55 * gust
	for i in N + 1:
		var v := float(i) / N
		var wave := 8.45 * v - phase
		var tilt := sin(wave) + .34 * sin(1.87 * wave + .61)
		var bend := (tilt * sqrt(v) * 13. * pulse + v * (8. - 21. * gust)) * pinch
		var lag := free * v * sin(4.8 * t_free - 3. * v)
		var dy := (bend - prev) * _scale
		prev = bend
		# Arc length is constant along the silk. A curl shortens the
		# projected length of the band instead of stretching the grain.
		if i > 0:
			var step := 5.45 * spread
			dy = clampf(dy, -.88 * step, .88 * step)
			var dx := -sqrt(maxf(.01, step * step - dy * dy))
			a += Vector2(dx, dy).rotated(turn - .31 * lag)
		var rim := sin(wave - 1.57)
		var shine := clampf(.53 + .44 * rim + .08 * sin(2. * wave + 1.), 0., 1.)
		var width := (13.4 + 2.5 * v + 1.65 * v * tilt) * spread * pinch
		var z := maxf(0., (v - .67) / .33) * .96
		var n := Vector2.DOWN.rotated(turn - .18 * lag)
		var k := i * ROWS
		for j in 2:
			var side := -1. if j == 0 else 1.
			var idx := k if j == 0 else k + 7
			var inc := 1 if j == 0 else -1
			var hem := width * side * (1. + .053 * v * sin(wave + side))
			var dye := SHADE.lerp(PEAK, shine * (.97 if j == 0 else .7))
			var amber := WARP.lerp(WEFT, shine)
			_points[idx] = a + n * hem
			_points[idx + inc] = a + n * (hem * lerpf(.89, 1., z))
			_points[idx + 2 * inc] = _points[idx + inc]
			_points[idx + 3 * inc] = a + n * (hem * z)
			_colors[idx] = amber if j == 0 else dye.darkened(.38)
			_colors[idx + inc] = amber.darkened(.16 if j == 0 else .54)
			_colors[idx + 2 * inc] = dye
			_colors[idx + 3 * inc] = dye.lightened(.075) if j == 0 else dye
	_outline()
	queue_redraw()


func _outline() -> void:
	outline.clear()
	for i in N+1:
		outline.append(_points[i*ROWS])
	for i in range(N, 16, -1):
		outline.append(_points[i*ROWS+3])
	outline.append(_points[16*ROWS+3])
	for i in range(17, N+1):
		outline.append(_points[i*ROWS+4])
	for i in range(N, -1, -1):
		outline.append(_points[i*ROWS+7])


func _sample(i: int, v: float) -> Vector2:
	return _points[i * ROWS].lerp(_points[i * ROWS + 7], v)


func paint_depth(canvas: RID, pose: Transform2D, depth: float) -> void:
	RenderingServer.canvas_item_add_triangle_array(
		canvas, _indices, pose * _points, PackedColorArray([Color(depth, depth, depth)])
	)


func _draw() -> void:
	if not _river:
		# A beaten brass finial with a cold highlight on its west edge.
		draw_line(Vector2(1310, 156), Vector2(1310, 79), INK, 5.6, true)
		draw_line(Vector2(1308, 145), Vector2(1308, 82), GOLD, 1.2, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(1310,65),Vector2(1315,79),Vector2(1310,86),Vector2(1305,79)
		]),Color("c97845"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(1310,65),Vector2(1310,82),Vector2(1305,79)
		]),WEFT)
		for y in [87, 91, 115, 119, 139, 143]:
			draw_line(Vector2(1306,y), Vector2(1314,y), WARP, 2., true)
	if not outline.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),_indices,_points,_colors)
	if not outline.is_empty() and _age < _landing - .10:
		# Woven diamond and two narrow tapes. Map the motif onto adjacent
		# samples so it follows even a severe fold of the leading edge.
		for i in [2, 12]:
			draw_polyline(PackedVector2Array([
				_sample(i,.08), _sample(i,.47), _sample(i,.94)
			]), WARP, _scale * 1.16, true)
		for i in range(4, 10):
			var a := .35 * (1. - absf(i-7.) / 3.)
			var b := .35 * (1. - absf(i-6.) / 3.)
			draw_colored_polygon(PackedVector2Array([
				_sample(i,.5-a), _sample(i+1,.5-b), _sample(i+1,.502+b), _sample(i,.502+a)
			]),_colors[i*ROWS])
		draw_colored_polygon(PackedVector2Array([
			_sample(5,.5), _sample(7,.3), _sample(9,.5), _sample(7,.7)
		]), SHADE)
		for mark in _scar:
			draw_circle(_sample(int(mark.x),mark.y), 1.6*_scale, INK)
	if _river and _age >= _landing:
		var dt := _age - _landing
		var rim := Color("a1d7ff", .82 * (1. - smoothstep(.14,.92,dt)))
		draw_set_transform(knot,0.,Vector2(1.,.16))
		draw_arc(Vector2(-16,0), 16.+dt*36., .28, 4.83, 18, rim, 1.4, true)
		draw_arc(Vector2(-24,2), 10.+dt*29., -.6, 2.6, 16, rim, 1., true)


func hit(at: Vector2) -> String:
	if not outline.is_empty() and Geometry2D.is_point_in_polygon(at,outline):
		return "rope"
	if not _river and Rect2(1306, 71, 8, 73).has_point(at):
		return "metal"
	return ""


func resolve_shot(at: Vector2) -> String:
	var result := hit(at)
	if result == "rope":
		if released < 0.:
			released = _clock
		var nearest := 0
		for i in N+1:
			if at.distance_squared_to(_sample(i,.5)) < at.distance_squared_to(_sample(nearest,.5)):
				nearest = i
		var edge := _points[nearest*ROWS]
		var across := _points[nearest*ROWS+7] - edge
		var v := clampf((at-edge).dot(across) / maxf(.01, across.length_squared()),.1,.9)
		_scar.append(Vector2(nearest,v))
		queue_redraw()
	return result
