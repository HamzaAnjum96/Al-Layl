extends CanvasLayer
## The camera and the press. The stage is painted into a picture of its own,
## which is then printed on paper across the whole window.
const SHADER := preload("res://src/view/print.gdshader")

var stage: Node2D
var view := Transform2D()
var zoom := 1.
var _picture := SubViewport.new()
var _sheet := ColorRect.new()
var _ink := ShaderMaterial.new()
var _pixels := Vector2(1600., 900.)
var _canvas := Vector2(1600., 900.)
var share := 1.             # picture pixels for each window pixel


func _init(stage_: Node2D) -> void:
	stage = stage_
	layer = 0
	_picture.set(&"disable_3d", true)    # an engine built without 3D doesn't have this
	_picture.gui_disable_input = true
	_picture.handle_input_locally = false
	_picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_picture.add_child(stage)
	add_child(_picture)
	_ink.shader = SHADER
	_ink.set_shader_parameter("grain", load("res://art/grain.png"))
	_sheet.material = _ink
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)


func _ready() -> void:
	_ink.set_shader_parameter("scene", _picture.get_texture())


## `pixels` is the window's size, `canvas` the size of the interface over it.
func fit(pixels: Vector2, canvas: Vector2) -> void:
	_pixels = pixels
	_canvas = canvas
	_picture.size = Vector2i((pixels * share).round()).max(Vector2i(16, 16))
	_sheet.size = canvas
	_ink.set_shader_parameter("canvas", canvas)
	stage.shade.fit(Vector2(_picture.size))
	look(view, zoom)


## `at` maps the stage onto the canvas.
func look(at: Transform2D, zoom_: float) -> void:
	view = at
	zoom = zoom_
	var k := Vector2(_picture.size) / _canvas
	_picture.canvas_transform = Transform2D(0., k, 0., Vector2.ZERO) * at
	stage.shade.look(at, _canvas)
	var back := at.affine_inverse()
	var corner := back * Vector2.ZERO
	var across := back * _canvas - corner
	_ink.set_shader_parameter("view", Vector4(corner.x, corner.y, across.x, across.y))
	_ink.set_shader_parameter("zoom", zoom_)
	_ink.set_shader_parameter("rich", lerpf(.05, .20, smoothstep(1., 3.4, zoom_)))
	RenderingServer.global_shader_parameter_set("px", 1. / (k.x * at.x.length()))


## A bright circle on the canvas with dark round it. `night` runs from the dim
## town outside a scope to the plain dark behind a card.
func scope(centre: Vector2, radius: float, night: float) -> void:
	_ink.set_shader_parameter("scope", Vector4(centre.x, centre.y, radius, night))


## Cuts the picture to three flat inks while a round strikes.
func plate(at: Vector2, on: float) -> void:
	_ink.set_shader_parameter("plate", Vector3(at.x, at.y, on))
