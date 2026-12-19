extends Node2D
## Deco district beyond the hotel. Each facade is two triangles, and each
## moving depth plane is one mesh. The same ordered rectangles serve picking.
const Breeze = preload("res://src/air/breeze.gd")
const Tug := preload("res://missions/new_york/skyline_tug.gd")
const Windows := preload("res://missions/new_york/skyline.gdshader")
const Painter := preload("res://missions/new_york/skyline_art.gd")
# x, y, width, height, columns, floors, architecture. Heights overlap
# the next row to cover the gaps opened by parallax. The four rows share one distant riverbank.
const BLOCKS := [
	[
		[-15, 514, 48, 128, 9, 16, 0],
		[31, 494, 26, 148, 5, 12, 1],
		[55, 495, 32, 147, 10, 14, 1],
		[87, 520, 27, 122, 9, 10, 2],
		[114, 505, 41, 137, 10, 15, 2],
		[155, 469, 29, 173, 8, 11, 0],
		[186, 490, 47, 152, 10, 16, 1],
		[235, 497, 27, 145, 7, 12, 0],
		[263, 504, 31, 138, 10, 12, 1],
		[282, 470, 23, 172, 9, 13, 0],
		[317, 505, 34, 137, 10, 17, 2],
		[351, 516, 25, 126, 9, 13, 2],
		[376, 506, 35, 136, 11, 11, 0],
		[411, 497, 35, 145, 8, 12, 1],
		[446, 488, 22, 154, 9, 16, 2],
		[468, 497, 39, 145, 9, 15, 0],
		[507, 475, 47, 167, 11, 14, 1],
	],
	[
		[7, 519, 54, 127, 10, 13, 2],
		[94, 458, 33, 188, 10, 11, 1],
		[229, 437, 40, 210, 10, 27, 2],
		[155, 565, 42, 81, 12, 8, 0],
		[343, 474, 54, 172, 12, 10, 1],
		[286, 519, 44, 127, 14, 14, 1],
		[459, 507, 60, 139, 17, 9, 0],
		[425, 501, 39, 145, 10, 25, 3],
		[496, 484, 34, 162, 12, 10, 1],
	],
	[
		[-7, 548, 72, 100, 13, 9, 1],
		[80, 552, 53, 96, 12, 12, 2],
		[242, 552, 41, 96, 9, 10, 0],
		[328, 555, 48, 93, 11, 14, 1],
		[399, 573, 49, 75, 13, 12, 2],
		[467, 558, 43, 90, 13, 11, 1],
		[504, 503, 62, 145, 16, 10, 2],
	],
	[
		[10, 567, 77, 81, 10, 9, 2],
		[95, 586, 84, 62, 10, 8, 0],
		[183, 584, 80, 64, 9, 8, 1],
		[286, 582, 61, 66, 9, 8, 0],
		[390, 604, 63, 44, 11, 9, 1],
		[450, 599, 63, 49, 11, 8, 0],
	],
]
const COLORS := [Color("5668b9"), Color("243877"), Color("202959"), Color("0e1e4a")]
const P = preload("res://missions/new_york/projection.gd")
# Horizon to shoreline, all behind the Marlowe. The bridge sits in front
# of the last row, the clouds drift independently behind the tallest spire.
const DISTANCES := [1.28, 1., .72, .57]
const NO_CAR := -999999.
const CAPACITY := 5
const LISTEN_TIME := 4.8
var _calls := PackedFloat32Array()
var _reports := 0
var _plates: Array[MeshInstance2D] = []
var _art: Array[Node2D] = []
var _roofs: Array[Node2D] = []
var _chimneys: Array[Painter] = []
var _horizon: Painter
var _sky: Painter
var _clouds: Node2D
var _storm: Node2D
var _veil: Painter
var _water: Node2D
var _bridge: Painter
var _tug := Tug.new()
var _shore_dark := 0
var _facades: Array[Array] = []
var _breaks := PackedVector3Array()
var _broken := 0
var _clock := 0.
var _dark_cars := PackedFloat32Array([NO_CAR, NO_CAR, NO_CAR, NO_CAR, NO_CAR])
var _dents := 0


func _ready() -> void:
	_calls.resize(CAPACITY)
	_calls.fill(-LISTEN_TIME)
	_breaks.resize(CAPACITY)
	_sky = _make_art(Painter.SKY)
	_clouds = _make_art(Painter.CLOUD)
	_make_art(Painter.MOON)
	_storm = _make_art(Painter.FLASH)
	_horizon = _make_art(Painter.DISTRICT)
	# Preserve all original building IDs and the seeded animation of their
	# 5,000 windows. Reserve the high half of the byte for the new blocks.
	var core := 0
	var edge := 128
	for i in BLOCKS.size():
		var facades: Array = []
		for b in BLOCKS[i]:
			core += 1
			facades.append(b + [core])
		for b in Painter.Street.TERRACES[i]:
			facades.append(b + [edge])
			edge += 1
		_facades.append(facades)
		_mesh(i)
		var details = _make_art(i)
		details.blocks = BLOCKS[i]
		_roofs.append(details)
		# Inherit the chimney's layer for occlusion and parallax.
		for stack in Painter.STACKS[i]:
			if stack.w > 0.:
				_steam(i, Vector2(stack.x, stack.y - stack.z), stack.w)
		if i == 1:
			# Wisps pass in front of both landmarks but behind the nearer blocks.
			_veil = _make_art(Painter.VEIL)
	_water = _make_art(Painter.WATER)
	_water.material.set_shader_parameter("dark_cars", _dark_cars)
	_bridge = _make_art(Painter.BRIDGE)
	_water.material.set_shader_parameter("bridge_light", _bridge.radiance)
	add_child(_tug)
	_art.append(_tug)
	present(0., Vector2.ZERO, 0.)


func _steam(depth: int, at: Vector2, size: float) -> void:
	var puff := Painter.new()
	puff.kind = Painter.VAPOUR
	puff.position = at
	puff.scale = Vector2.ONE * size
	_roofs[depth].add_child(puff)
	_chimneys.append(puff)


func _make_art(layer: int) -> Painter:
	var p := Painter.new()
	p.kind = layer
	add_child(p)
	_art.append(p)
	return p


func _mesh(depth: int) -> void:
	var xy := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for b in _facades[depth]:
		var off := xy.size()
		index.append_array(PackedInt32Array([off, off + 1, off + 2, off + 1, off + 3, off + 2]))
		# 8-bit vertex data packs the permanent address, dimensions and style.
		var meta := Color8(b[7], b[5], b[4], 255 - b[6])
		for dir in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
			xy.append(Vector2(b[0], b[1]) + dir * Vector2(b[2], b[3]))
			uv.append(dir)
			colors.append(meta)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = xy
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var shader := ShaderMaterial.new()
	shader.shader = Windows
	shader.set_shader_parameter("shade", COLORS[depth])
	shader.set_shader_parameter("depth_wash", float(3 - depth) / 3.)
	var layer := MeshInstance2D.new()
	layer.mesh = mesh
	layer.material = shader
	add_child(layer)
	_plates.append(layer)


func present(t: float, drift: Vector2, flash: float) -> void:
	if _plates.is_empty():
		return
	# The broad cloud field, ragged brushwork and crossing shafts travel
	# independently. Freeze them with the same clock as the room actions.
	var wind_time := -Breeze.drift(t) / .75
	_sky.material.set_shader_parameter("wind", wind_time)
	_sky.material.set_shader_parameter(
		"angles", Vector2(.36 + .48 * sin(.27 * t + .2), -.56 + .42 * cos(.23 * t + 1.2))
	)
	_clouds.position = Vector2(-61. * sin(t * .065), 0.) + drift * P.LENS * 1.3
	_storm.position = Vector2(-57. * sin(floor((t + 12.) / 27.) * 12.79), 0.)
	_storm.visible = flash > 0.
	_storm.modulate.a = clampf(flash, 0., 1.)
	_horizon.position = drift * P.LENS * 1.42
	_veil.position = drift * P.LENS * .87
	_veil.material.set_shader_parameter("wind", wind_time)
	_bridge.position = drift * P.LENS * .43
	_water.position = _bridge.position
	_tug.sail(t, _water.position, flash)
	_water.material.set_shader_parameter("tug", _tug.wash(_water.position))
	_clock = t
	_water.material.set_shader_parameter("clock", t)
	_water.material.set_shader_parameter("flash", flash)
	for puff in _chimneys:
		puff.material.set_shader_parameter("wind", t + puff.position.x * .69)
		puff.material.set_shader_parameter("draft", Breeze.pulse(t - .44, puff.position.x))
	for depth in _plates.size():
		var layer := _plates[depth]
		layer.position = drift * P.LENS * DISTANCES[depth]
		_roofs[depth].position = layer.position
		layer.material.set_shader_parameter("clock", t)
		layer.material.set_shader_parameter("flash", flash)


## Building, floor from the bottom, column from the left. All start at one.
## Call after the foreground hotel and street have declined the shot.
func address(at: Vector2) -> Vector3i:
	var cell := _pick(at)
	return Vector3i.ZERO if cell.is_empty() else cell[0]


# The cell contains both the opening and the masonry around it. Keep the
# offset in tile space so a crack stays on the glass through every pan.
func _pick(at: Vector2) -> Array:
	for depth in range(_plates.size() - 1, -1, -1):
		var plane := at - _plates[depth].position
		for i in range(_facades[depth].size() - 1, -1, -1):
			var b: Array = _facades[depth][i]
			var frame := Rect2(b[0], b[1], b[2], b[3])
			if frame.has_point(plane):
				var cell: Vector2 = (plane - frame.position) * Vector2(b[4], b[5]) / frame.size
				var id := Vector3i(b[7], b[5] - floori(cell.y), floori(cell.x) + 1)
				return [id, cell - cell.floor(), b[6]]
	return []


func _publish() -> void:
	for layer in _plates:
		layer.material.set_shader_parameter("fractures", _breaks)
		layer.material.set_shader_parameter("fracture_count", mini(_broken, CAPACITY))


# Five independent sets of residents, one per round in the magazine.
# Pass only their start times. The facade shader already knows every
# address, curtain and broken pane and uses the same clock as the stage.
func startle(t: float, at: Vector2) -> void:
	var first := posmod(floori(at.x / 143.) + floori(at.y / 97.) + _reports, CAPACITY)
	for step in CAPACITY:
		var group := (first + step) % CAPACITY
		if t < _calls[group] + LISTEN_TIME:
			continue
		_calls[group] = t
		_reports += 1
		for layer in _plates:
			layer.material.set_shader_parameter("calls", _calls)
			layer.material.set_shader_parameter("listening_until", t + LISTEN_TIME)
		return


func reset() -> void:
	_calls.fill(-LISTEN_TIME)
	_reports = 0
	for layer in _plates:
		layer.material.set_shader_parameter("listening_until", -1.)
	_tug.reset()
	_water.material.set_shader_parameter("tug", _tug.wash(_water.position))
	if _dents > 0:
		_dark_cars.fill(NO_CAR)
		_dents = 0
		_water.material.set_shader_parameter("dark_cars", _dark_cars)
	if not _bridge.dark.is_empty():
		_bridge.dark.clear()
		_bridge.queue_redraw()
		_shore_dark = 0
		_water.material.set_shader_parameter("dark_lamps", _shore_dark)
	_broken = 0
	_breaks.fill(Vector3.ZERO)
	_publish()


# Bridge traffic occupies two lanes behind the cable lamps. Tag a car by
# lane and moving cell, so a light stays broken as it travels down the span.
func _traffic_hit(point: Vector2) -> float:
	var x := point.x
	var y := 591. + x * .068 - point.y
	if x < -352. or x >= 545. or y < 0. or y > 12.:
		return NO_CAR
	var stretch := maxf(x, 0.) * .00155
	var street := x * (1. + stretch)
	for dir in [1., -1.]:
		var distance_along := street - (49. if dir > 0. else -38.) * _clock
		var cell := floori(distance_along / 91.)
		if posmod(cell, 6) == 4:
			continue
		var size := 1.08 + .081 * posmod(cell, 4)
		var u: float = dir * (distance_along - 91. * cell - 33. - posmod(cell * 31, 27)) / size
		var v: float = (y * (1. + 2. * stretch) - (2.9 if dir < 0. else .4)) / size
		var hood := absf(u) <= 8.15 and absf(v - 2.63) + .1 * absf(u) <= 1.58
		var roof := absf(u + 1.) + .48 * (v - 4.) <= 5. and absf(v - 4.52) <= 1.9
		if hood or roof or Vector2(absf(u) - 5.17, v - 1.48).length() < 1.61:
			return float(2 * cell + int(dir > 0.))
	return NO_CAR


func strike(at: Vector2) -> String:
	# The tug crosses in front of the pier lamps and their reflections.
	var contact := _tug.strike(at)
	if contact != "":
		if contact == "lamp":
			_water.material.set_shader_parameter("tug", _tug.wash(_water.position))
		return contact
	# The cables and lamps are nearer than the distant windows. The first
	# row lines the quay. Each lamp throws a streak across the water.
	var location := at - _bridge.position
	var closest := -1
	var radius_sq := 12.25
	for index in _bridge.bulbs.size():
		var d := _bridge.bulbs[index].distance_squared_to(location)
		if d < radius_sq:
			radius_sq = d
			closest = index
	if closest >= 0:
		if _bridge.dark.has(closest) or _bridge.screened(closest):
			return "metal"
		_bridge.dark.append(closest)
		_bridge.queue_redraw()
		if closest < Painter.SHORE_LIGHTS:
			_shore_dark |= 1 << closest
			_water.material.set_shader_parameter("dark_lamps", _shore_dark)
		return "window"
	var id := _traffic_hit(location)
	if id != NO_CAR:
		if _dark_cars.has(id):
			return "metal"
		_dark_cars[_dents % _dark_cars.size()] = id
		_dents += 1
		_water.material.set_shader_parameter("dark_cars", _dark_cars)
		return "window"
	return _hit_facade(at)


func _hit_facade(at: Vector2) -> String:
	# Both landmark crowns sit above the addressable glass grid.
	if at.y < 462. and _roofs[1].crown_at(at - _roofs[1].position):
		return "metal"
	var picked := _pick(at)
	if picked.is_empty():
		return ""
	var room: Vector3i = picked[0]
	var q: Vector2 = picked[1]
	var design: int = picked[2]
	# Same half-extents as the pane mask in skyline.gdshader. Include
	# the larger lit tower windows above the bridge.
	var pane := Vector2(.183 if design >= 2 else .134, .108 + .025 * (design % 2))
	if room.x == 20:
		pane = Vector2(.133, .208)
	if not Rect2(Vector2(.5, .5) - pane, pane * 2.).has_point(q):
		return "stone"
	var code := room.x * 65536 + room.y * 256 + room.z
	var hit := Vector3(code, q.x, q.y)
	if _breaks.has(hit):
		return "glass"
	_breaks[_broken % CAPACITY] = hit
	_broken += 1
	_publish()
	return "glass"


## Test-only color encoding. Hide roof ornament, clouds and sky so the
## viewport shows the actual per-fragment address at each visible pixel.
func debug_addresses(enabled: bool) -> void:
	for drawing in _art:
		drawing.visible = not enabled
	for plate in _plates:
		plate.material.set_shader_parameter("ids", enabled)
