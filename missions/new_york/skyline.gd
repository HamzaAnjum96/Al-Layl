extends Node2D
## Deco district beyond the hotel. Each facade is two triangles, and each
## moving depth plane is one mesh. The same ordered rectangles serve picking.
const Windows := preload("res://missions/new_york/skyline.gdshader")
const Painter := preload("res://missions/new_york/skyline_art.gd")
# x, y, width, height, columns, floors, architecture. Heights overlap
# the next row to cover the gaps opened by parallax.
const BLOCKS := [
	[
		[-34, 207, 80, 159, 9, 16, 0],
		[46, 241, 45, 125, 5, 12, 1],
		[91, 218, 87, 148, 10, 14, 1],
		[178, 266, 73, 100, 9, 10, 2],
		[244, 221, 87, 145, 10, 15, 2],
		[331, 249, 59, 117, 8, 11, 0],
		[390, 198, 79, 168, 10, 16, 1],
		[469, 232, 58, 134, 7, 12, 0],
		[527, 237, 76, 129, 10, 12, 1],
		[1006, 224, 87, 142, 9, 13, 0],
		[1093, 191, 77, 175, 10, 17, 2],
		[1170, 223, 78, 143, 9, 13, 2],
		[1248, 257, 98, 109, 11, 11, 0],
		[1346, 240, 61, 126, 8, 12, 1],
		[1407, 201, 73, 165, 9, 16, 2],
		[1480, 207, 68, 159, 9, 15, 0],
		[1548, 219, 85, 147, 11, 14, 1],
	],
	[
		[-25, 324, 143, 203, 10, 13, 2],
		[118, 415, 117, 147, 10, 11, 1],
		[235, 226, 91, 320, 10, 27, 2],
		[326, 432, 145, 102, 12, 8, 0],
		[471, 361, 116, 133, 12, 10, 1],
		[1022, 342, 155, 187, 14, 14, 1],
		[1177, 416, 212, 111, 17, 9, 0],
		[1389, 194, 97, 302, 10, 25, 3],
		[1486, 395, 156, 133, 12, 10, 1],
	],
	[
		[-20, 513, 185, 148, 13, 9, 1],
		[165, 467, 164, 199, 12, 12, 2],
		[329, 521, 117, 153, 9, 10, 0],
		[446, 457, 163, 242, 11, 14, 1],
		[1021, 482, 210, 206, 13, 12, 2],
		[1231, 497, 175, 169, 13, 11, 1],
		[1406, 452, 221, 184, 16, 10, 2],
	],
	[
		[-40, 584, 213, 198, 10, 9, 2],
		[173, 621, 197, 163, 10, 8, 0],
		[370, 609, 212, 172, 9, 8, 1],
		[1027, 605, 201, 172, 9, 8, 0],
		[1228, 571, 204, 211, 11, 9, 1],
		[1432, 615, 206, 171, 11, 8, 0],
	],
]
const COLORS := [Color("1c264f"), Color("10152f"), Color("0d112b"), Color("08091b")]
const TRAVEL := [Vector2(21, 9), Vector2(14, 6), Vector2(8, 4), Vector2(4, 2)]
var _plates: Array[MeshInstance2D] = []
var _art: Array[Node2D] = []
var _roofs: Array[Node2D] = []
var _fans: Array[Node2D] = []
var _clouds: Node2D
var _storm: Node2D
var _zeppelin: Node2D
var _count := 0
var _breaks := PackedFloat32Array([0., 0., 0., 0., 0., 0., 0., 0.])
var _broken := 0


func _ready() -> void:
	_make_art(Painter.SKY)
	_clouds = _make_art(Painter.CLOUD)
	for i in 4:
		_fans.append(_make_art(Painter.BEAM))
	_zeppelin = _make_art(Painter.BLIMP)
	_storm = _make_art(Painter.FLASH)
	for i in BLOCKS.size():
		_mesh(i)
		_roofs.append(_make_art(i))
	present(0., Vector2.ZERO, 0.)


func _make_art(layer: int) -> Node2D:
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
	_clouds.position = Vector2(31. * sin(t * .057), 0.) + drift * Vector2(18, 9)
	_zeppelin.position = (
		Vector2(1289. - 122. * sin(t * .019), 84. + 7. * sin(t * .31)) + drift * Vector2(23, 8)
	)
	_zeppelin.rotation = -.043 + .029 * sin(t * .17)
	_storm.modulate.a = clampf(flash, 0., 1.)
	for i in 4:
		var angle := .25 * sin(t * (.29 + i * .018) + i * .83)
		var dir := 1. if i < 2 else -1.
		var beam := _fans[i]
		beam.position = Vector2([167., 360., 1114., 1428.][i], 284.) + drift * TRAVEL[0]
		beam.rotation = dir * (angle + [.54, -.39, -.39, .71][i])
		beam.modulate.a = .294 + .084 * sin(t * .51 + i * 4.)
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
	_broken = 0
	_breaks.fill(0.)
	_publish()


func switch_off(at: Vector2) -> bool:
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
