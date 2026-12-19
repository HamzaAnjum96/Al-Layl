extends Node2D
## Seven split panels on a common rail. UV is measured on the uncut bolt,
## so the design, stitches and shot holes travel with each bend.
const Breeze = preload("res://src/air/breeze.gd")
const PANELS := 7
const GRID := 5
const SPAN := 46.
const STEP := 64.
var _dye := ShaderMaterial.new()
var _indices := PackedInt32Array()
var _mesh := PackedVector2Array()
var _uv := PackedVector2Array()
var _torn := PackedVector2Array()
var _loose := PackedFloat64Array()
var _hit := PackedFloat64Array()
var _time := 0.


func _init() -> void:
	_dye.shader = preload("res://missions/tokyo/noren.gdshader")
	material = _dye
	for i in PANELS:
		for y in GRID:
			for x in GRID:
				var a := _uv.size()
				_uv.append(Vector2(STEP * i, 0) + Vector2(x, y) * SPAN / (GRID - 1.))
				if x < GRID - 1 and y < GRID - 1:
					_indices.append_array([a, a + 1, a + GRID, a + GRID, a + 1, a + GRID + 1])
	_mesh.resize(_uv.size())
	_loose.resize(PANELS)
	_hit.resize(PANELS)
	reset()


func reset() -> void:
	_torn.clear()
	_loose.fill(INF)
	_hit.fill(-INF)
	_dye.set_shader_parameter("tear_count", 0)


func present(t: float, counter: Vector3, fixtures: Vector4, reduced: bool) -> void:
	_time = t
	_dye.set_shader_parameter("counter", counter)
	_dye.set_shader_parameter("lamps", Vector2(fixtures.x, fixtures.y))
	for i in PANELS:
		var pin := 970. + 48.8 * i
		var age := maxf(0., t - _loose[i])
		var drop := minf(.73, age)
		var released := minf(t, _loose[i])
		var sample_time := released + drop
		var drift := 0.
		if age > 0.:
			drift = 36. * (Breeze.drift(sample_time) - Breeze.drift(released))
		var fold := smoothstep(.36, .73, age)
		var wind := 2. if reduced else sample_time
		var gust := Breeze.pulse(wind - .12, pin)
		var phase := 3.6 * wind + i * 1.16
		var elapsed := sample_time - _hit[i]
		var kick := 0. if elapsed > 1. else sin(22. * elapsed) * exp(-6. * elapsed)
		for y in GRID:
			var v := y / (GRID - 1.)
			var ripple := sin(phase - 3. * v)
			var swing := -3. - 10. * gust + (2. + 2.2 * gust) * ripple - kick * 13.
			var push := swing * v * (.48 + .52 * v)
			for x in GRID:
				var u := x / (GRID - 1.)
				var curl := sin(phase + u * 4. - v * 3.)
				var px := pin + SPAN * u + push + drift
				var py := 599. + v * (SPAN + 1.8 * sin(i * 2.) + 2.4 * curl)
				py -= push * push / 81. + v * kick * 6.
				if age > 0.:
					# Lower edge catches on the lacquer. The other rows
					# follow under gravity and bunch up above it.
					px += (v - .5) * 13. * fold + sin(u * TAU + v * 2.) * fold * 2.
					py += 235. * drop * drop + fold * (u - .5) * 21.
					var bed := 694. + v * 10. + sin(u * 9.) * 1.6
					py = minf(py, bed)
				_mesh[(i * GRID + y) * GRID + x] = Vector2(px, py)
	queue_redraw()


func _draw() -> void:
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(), _indices, _mesh, PackedColorArray([Color.WHITE]), _uv
	)


func _pick(at: Vector2) -> Vector2:
	if not Rect2(900, 596, 425, 115).has_point(at):
		return Vector2.INF
	# Interpolate in the exact triangles submitted to the renderer.
	for k in range(_indices.size() - 3, -1, -3):
		var a := _indices[k]
		var b := _indices[k + 1]
		var c := _indices[k + 2]
		var ab := _mesh[b] - _mesh[a]
		var ac := _mesh[c] - _mesh[a]
		var delta := at - _mesh[a]
		var det := ab.cross(ac)
		if absf(det) < .001:
			continue
		var u := delta.cross(ac) / det
		var v := ab.cross(delta) / det
		if u < 0. or v < 0. or u + v > 1.:
			continue
		var uv := _uv[a] * (1. - u - v) + _uv[b] * u + _uv[c] * v
		for hole in _torn:
			var d := uv - hole
			if absf(d.x + .14 * d.y) + .63 * absf(d.y) < 2.6:
				return Vector2.INF
		return uv
	return Vector2.INF


func covers(at: Vector2) -> bool:
	return _pick(at).is_finite()


func strike(at: Vector2) -> bool:
	var uv := _pick(at)
	if not uv.is_finite():
		return false
	var i := floori(uv.x / STEP)
	if _loose[i] == INF:
		_hit[i] = _time
		if uv.y < 6.:
			_loose[i] = _time
	if _torn.size() < 8:
		_torn.append(uv)
		var cuts := _torn.duplicate()
		cuts.resize(8)
		_dye.set_shader_parameter("tears", cuts)
		_dye.set_shader_parameter("tear_count", _torn.size())
	return true
