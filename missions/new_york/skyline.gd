extends Node2D
## Deco district beyond the hotel. Each facade is two triangles, and each
## moving depth plane is one mesh. The same ordered rectangles serve picking.
const Windows := preload("res://missions/new_york/skyline.gdshader")
const Painter := preload("res://missions/new_york/skyline_art.gd")
# x, y, width, height, columns, floors, architecture. Heights overlap
# the next row to cover the gaps opened by parallax. The four rows share one distant riverbank.
const BLOCKS := [
	[
		[-15, 514, 48, 128, 9, 16, 0],
		[31, 494, 26, 148, 5, 12, 1],
		[55, 468, 32, 174, 10, 14, 1],
		[87, 508, 27, 134, 9, 10, 2],
		[114, 502, 41, 140, 10, 15, 2],
		[155, 485, 31, 157, 8, 11, 0],
		[186, 516, 47, 126, 10, 16, 1],
		[233, 500, 30, 142, 7, 12, 0],
		[263, 494, 31, 148, 10, 12, 1],
		[294, 452, 19, 190, 9, 13, 0],
		[313, 492, 38, 150, 10, 17, 2],
		[351, 526, 25, 116, 9, 13, 2],
		[376, 506, 35, 136, 11, 11, 0],
		[411, 480, 35, 162, 8, 12, 1],
		[446, 473, 22, 169, 9, 16, 2],
		[468, 497, 39, 145, 9, 15, 0],
		[507, 475, 47, 167, 11, 14, 1],
	],
	[
		[7, 519, 54, 127, 10, 13, 2],
		[74, 488, 36, 158, 10, 11, 1],
		[356, 469, 50, 177, 10, 27, 2],
		[158, 515, 37, 131, 12, 8, 0],
		[202, 534, 51, 112, 12, 10, 1],
		[284, 501, 45, 145, 14, 14, 1],
		[459, 507, 60, 139, 17, 9, 0],
		[427, 485, 35, 161, 10, 25, 3],
		[496, 484, 34, 162, 12, 10, 1],
	],
	[
		[-7, 548, 72, 100, 13, 9, 1],
		[114, 521, 52, 127, 12, 12, 2],
		[225, 572, 38, 76, 9, 10, 0],
		[310, 520, 45, 128, 11, 14, 1],
		[389, 522, 48, 126, 13, 12, 2],
		[467, 558, 43, 90, 13, 11, 1],
		[504, 503, 62, 145, 16, 10, 2],
	],
	[
		[10, 567, 77, 81, 10, 9, 2],
		[95, 586, 84, 62, 10, 8, 0],
		[218, 596, 68, 52, 9, 8, 1],
		[303, 574, 62, 74, 9, 8, 0],
		[386, 588, 66, 60, 11, 9, 1],
		[450, 599, 63, 49, 11, 8, 0],
	],
]
const COLORS := [Color("5964b2"), Color("353f88"), Color("222d70"), Color("151e56")]
const TRAVEL := [Vector2(7, 1.5), Vector2(6, 1.5), Vector2(5, 1), Vector2(4, 1)]
var _plates: Array[MeshInstance2D] = []
var _art: Array[Node2D] = []
var _roofs: Array[Node2D] = []
var _clouds: Node2D
var _storm: Node2D
var _water: Node2D
var _bridge: Painter
var _shore_dark := 0
var _count := 0
var _breaks := PackedFloat32Array([0., 0., 0., 0., 0., 0., 0., 0.])
var _broken := 0


func _ready() -> void:
	_make_art(Painter.SKY)
	_clouds = _make_art(Painter.CLOUD)
	_make_art(Painter.MOON)
	_storm = _make_art(Painter.FLASH)
	for i in BLOCKS.size():
		_mesh(i)
		var details = _make_art(i)
		details.blocks = BLOCKS[i]
		_roofs.append(details)
	_water = _make_art(Painter.WATER)
	_bridge = _make_art(Painter.BRIDGE)
	present(0., Vector2.ZERO, 0.)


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
	for b in BLOCKS[depth]:
		var off := xy.size()
		index.append_array(PackedInt32Array([off, off + 1, off + 2, off + 1, off + 3, off + 2]))
		_count += 1
		# 8-bit vertex data packs the permanent address, dimensions and style.
		var meta := Color8(_count, b[5], b[4], 255 - b[6])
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
	_clouds.position = Vector2(-43. * sin(t * .045), 0.) + drift * Vector2(9, 1)
	_storm.modulate.a = clampf(flash, 0., 1.)
	_bridge.position = drift * Vector2(3, 1)
	_water.position = _bridge.position
	_water.material.set_shader_parameter("clock", t)
	_water.material.set_shader_parameter("flash", flash)
	for depth in _plates.size():
		var layer := _plates[depth]
		layer.position = drift * TRAVEL[depth]
		_roofs[depth].position = layer.position
		layer.material.set_shader_parameter("clock", t)
		layer.material.set_shader_parameter("flash", flash)


## Building, floor from the bottom, column from the left. All start at one.
## Call after the foreground hotel and street have declined the shot.
func address(at: Vector2) -> Vector3i:
	var id := _count
	for depth in range(_plates.size() - 1, -1, -1):
		var plane := at - _plates[depth].position
		for i in range(BLOCKS[depth].size() - 1, -1, -1):
			var b: Array = BLOCKS[depth][i]
			var frame := Rect2(b[0], b[1], b[2], b[3])
			if frame.has_point(plane):
				var cell: Vector2 = (plane - frame.position) * Vector2(b[4], b[5]) / frame.size
				return Vector3i(id, b[5] - floori(cell.y), floori(cell.x) + 1)
			id -= 1
	return Vector3i.ZERO


func _publish() -> void:
	for layer in _plates:
		layer.material.set_shader_parameter("outages", _breaks)


func reset() -> void:
	if not _bridge.dark.is_empty():
		_bridge.dark.clear()
		_bridge.queue_redraw()
		_shore_dark = 0
		_water.material.set_shader_parameter("dark_lamps", _shore_dark)
	_broken = 0
	_breaks.fill(0.)
	_publish()


func switch_off(at: Vector2) -> bool:
	# The cables and lamps are nearer than the distant windows. The first
	# fifteen lamps are on the quay and cast a streak onto the water.
	var location := at - _bridge.position
	var closest := -1
	var radius_sq := 12.25
	for index in _bridge.bulbs.size():
		var d := _bridge.bulbs[index].distance_squared_to(location)
		if d < radius_sq:
			radius_sq = d
			closest = index
	if closest >= 0:
		if _bridge.dark.has(closest):
			return false
		_bridge.dark.append(closest)
		_bridge.queue_redraw()
		if closest < 15:
			_shore_dark |= 1 << closest
			_water.material.set_shader_parameter("dark_lamps", _shore_dark)
		return true
	var room := address(at)
	if room == Vector3i.ZERO:
		return false
	var code := room.x * 65536 + room.y * 256 + room.z
	if _breaks.has(code):
		return false
	_breaks[_broken % _breaks.size()] = code
	_broken += 1
	_publish()
	return true


## Test-only color encoding. Hide roof ornament, clouds and sky so the
## viewport shows the actual per-fragment address at each visible pixel.
func debug_addresses(enabled: bool) -> void:
	for drawing in _art:
		drawing.visible = not enabled
	for plate in _plates:
		plate.material.set_shader_parameter("ids", enabled)
