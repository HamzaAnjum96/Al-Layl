extends Node2D
## Deco district beyond the hotel. Each facade is two triangles, and each
## moving depth plane is one mesh. The same ordered rectangles serve picking.
const Windows := preload("res://missions/new_york/skyline.gdshader")
const Painter := preload("res://missions/new_york/skyline_art.gd")
# x, y, width, height, columns, floors, architecture. Heights overlap
# the next row to cover the gaps opened by parallax.
const BLOCKS := [
	[
		[-40, 265, 88, 111, 10, 9, 0],
		[44, 293, 41, 110, 8, 8, 1],
		[85, 309, 47, 94, 9, 7, 0],
		[120, 281, 35, 171, 7, 13, 0],
		[154, 310, 49, 171, 9, 14, 1],
		[203, 335, 32, 117, 6, 10, 0],
		[231, 245, 57, 230, 8, 17, 1],
		[288, 218, 44, 228, 8, 19, 2],
		[330, 268, 60, 187, 12, 13, 1],
		[1194, 272, 64, 170, 12, 15, 0],
		[1256, 237, 46, 193, 9, 20, 2],
		[1300, 321, 42, 145, 7, 12, 2],
		[1342, 351, 55, 111, 10, 10, 0],
		[1397, 283, 68, 187, 11, 15, 0],
		[1462, 306, 43, 119, 9, 11, 2],
		[1505, 275, 44, 174, 10, 15, 0],
		[1545, 218, 85, 219, 13, 15, 1],
	],
	[
		[-38, 368, 166, 112, 15, 9, 0],
		[99, 242, 100, 313, 12, 26, 2],
		[199, 383, 103, 180, 12, 15, 0],
		[294, 397, 93, 140, 11, 13, 1],
		[1199, 375, 79, 173, 10, 13, 1],
		[1278, 410, 88, 180, 11, 12, 1],
		[1365, 357, 53, 132, 7, 11, 0],
		[1417, 260, 98, 276, 11, 24, 3],
		[1512, 376, 123, 125, 13, 11, 1],
	],
	[
		[-29, 456, 116, 167, 11, 12, 1],
		[87, 514, 98, 131, 8, 9, 2],
		[185, 470, 79, 175, 6, 10, 0],
		[263, 425, 128, 221, 11, 15, 3],
		[1197, 508, 170, 149, 14, 9, 2],
		[1366, 463, 113, 191, 10, 12, 1],
		[1479, 439, 159, 209, 15, 14, 2],
	],
	[
		[-45, 561, 172, 212, 11, 11, 2],
		[123, 622, 156, 152, 10, 8, 0],
		[279, 570, 120, 202, 7, 9, 1],
		[1190, 616, 96, 158, 6, 8, 0],
		[1286, 563, 168, 211, 11, 8, 1],
		[1454, 582, 190, 192, 12, 9, 0],
	],
]
const COLORS := [Color("3e3e79"), Color("1d2458"), Color("141735"), Color("090d24")]
const TRAVEL := [Vector2(21, 9), Vector2(14, 6), Vector2(8, 4), Vector2(4, 2)]
var _plates: Array[MeshInstance2D] = []
var _art: Array[Node2D] = []
var _roofs: Array[Node2D] = []
var _fans: Array[Node2D] = []
var _clouds: Node2D
var _storm: Node2D
var _count := 0
var _breaks := PackedFloat32Array([0., 0., 0., 0., 0., 0., 0., 0.])
var _broken := 0


func _ready() -> void:
	_make_art(Painter.SKY)
	_clouds = _make_art(Painter.CLOUD)
	for i in 4:
		_fans.append(_make_art(Painter.BEAM))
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
	_storm.modulate.a = clampf(flash, 0., 1.)
	for i in 4:
		var angle := .25 * sin(t * (.29 + i * .018) + i * .83)
		var dir := 1. if i < 2 else -1.
		var beam := _fans[i]
		beam.position = Vector2([253., 316., 1268., 1445.][i], 378.) + drift * TRAVEL[0]
		beam.rotation = dir * (angle + [.19, -.55, -.39, .41][i])
		# Attenuate reflected light near the crescent so the thin rim
		# stays legible even when the two eastern beams cross it.
		var separation := absf(
			(Painter.MOON - beam.position).dot(Vector2.from_angle(beam.rotation))
		)
		beam.modulate.a = (
			(.39 + .14 * sin(t * .51 + i * 4.)) * lerpf(.20, 1., smoothstep(28., 113., separation))
		)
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
