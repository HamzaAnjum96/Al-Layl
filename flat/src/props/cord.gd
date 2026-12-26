extends MeshInstance2D
## A rope, a chain or a pole along up to 24 points.
const SHADER := preload("res://src/props/cord.gdshader")
const EVERYWHERE := Rect2(-2000., -2000., 6000., 5000.)
const MOST := 24

static var _meshes := {}
var _mat := ShaderMaterial.new()
var _n := 0


func _init(wide := 4., pitch := 9., light := Color("#c99a5c"), dark := Color("#6e4650")) -> void:
	_mat.shader = SHADER
	_mat.set_shader_parameter("wide", wide)
	_mat.set_shader_parameter("pitch", pitch)
	paint(light, dark)
	material = _mat
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, EVERYWHERE)


func paint(light: Color, dark: Color) -> void:
	_mat.set_shader_parameter("light", light)
	_mat.set_shader_parameter("dark", dark)


func lay(run: PackedVector2Array) -> void:
	var n := mini(run.size(), MOST)
	if n < 2:
		visible = false
		return
	if n != _n:
		_n = n
		mesh = _strip(n)
	var pts := PackedVector2Array()
	pts.resize(MOST)
	var far := PackedFloat32Array()
	far.resize(MOST)
	var d := 0.
	for i in n:
		if i > 0:
			d += run[i].distance_to(run[i - 1])
		pts[i] = run[i]
		far[i] = d
	_mat.set_shader_parameter("pts", pts)
	_mat.set_shader_parameter("reach", far)


static func _strip(n: int) -> ArrayMesh:
	if _meshes.has(n):
		return _meshes[n]
	var v := PackedVector2Array()
	var k := PackedFloat32Array()
	var ix := PackedInt32Array()
	for i in n:
		for side in [-1., 1.]:
			v.append(Vector2(i, side))
			k.append_array([i, side, n - 1, 0.])
		if i > 0:
			var q := i * 2
			ix.append_array([q - 2, q - 1, q, q - 1, q + 1, q])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_CUSTOM0] = k
	arrays[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_meshes[n] = out
	return out
