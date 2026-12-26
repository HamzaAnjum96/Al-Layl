extends MeshInstance2D
## One painted layer of scenery. The mesh is built once, the shader lights it.
const Paper := preload("res://src/paint/paper.gd")
const SET := preload("res://src/paint/set.gdshader")
const GROUND := preload("res://src/paint/ground.gdshader")
const EVERYWHERE := Rect2(-2000., -2000., 6000., 5000.)

static var _materials := {}


static func shared(shader: Shader) -> ShaderMaterial:
	if not _materials.has(shader):
		var made := ShaderMaterial.new()
		made.shader = shader
		_materials[shader] = made
	return _materials[shader]


func _init(painting: Paper, shader: Shader = SET) -> void:
	mesh = painting.mesh()
	material = shared(shader)
	# Corners move in the shader, so the mesh's own bounds can't cull it.
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, EVERYWHERE)
