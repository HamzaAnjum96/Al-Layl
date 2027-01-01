extends CanvasLayer
## The camera and the press. The stage is painted into a picture of its own,
## which is then printed on paper across the whole window.
const SHADER := preload("res://src/view/print.gdshader")
const STOPS: Array[float] = [1., 1.72, 2.8, 5.6]
const WIDE := .32           # pixels for each stage unit in the picture of the whole town
const EVERY := 5            # frames between two of those

var stage: Node2D
var view := Transform2D()
var zoom := 1.
var _picture := SubViewport.new()
var _wide := SubViewport.new()
var _tick := 0
var _reach: Rect2
var _sheet := ColorRect.new()
var _ink := ShaderMaterial.new()
var _pixels := Vector2(1600., 900.)
var _canvas := Vector2(1600., 900.)
var share := 1.             # picture pixels for each window pixel


func _init(stage_: Node2D, reach := Rect2(-380., -235., 2360., 1330.)) -> void:
	stage = stage_
	_reach = reach
	layer = 0
	for v: SubViewport in [_picture, _wide]:
		v.set(&"disable_3d", true)    # an engine built without 3D doesn't have this
		v.gui_disable_input = true
		v.handle_input_locally = false
	_picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_picture.add_child(stage)
	add_child(_picture)
	# What the other eye sees past the scope: the same town, small and now and then.
	_wide.world_2d = _picture.world_2d
	_wide.size = Vector2i(reach.size * WIDE)
	_wide.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_wide)
	_ink.shader = SHADER
	_ink.set_shader_parameter("grain", load("res://art/grain.png"))
	_sheet.material = _ink
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)


func _ready() -> void:
	_ink.set_shader_parameter("scene", _picture.get_texture())
	_ink.set_shader_parameter("wide", _wide.get_texture())
	_wide.canvas_transform = Transform2D(0., Vector2.ONE * WIDE, 0., -_reach.position * WIDE)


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
	_ink.set_shader_parameter("level", _level(zoom_))
	_ink.set_shader_parameter("tooth", lerpf(.0090, .0160, smoothstep(1., 2.5, zoom_)))
	_ink.set_shader_parameter("blot", lerpf(.095, .125, smoothstep(1., 2.5, zoom_)))
	_ink.set_shader_parameter("raked", .55 * (1. - smoothstep(1., 2.5, zoom_)))
	_ink.set_shader_parameter("lift", 1. - smoothstep(1.8, 2.7, zoom_))
	_ink.set_shader_parameter("rich", lerpf(.05, .20, smoothstep(1., 2.5, zoom_)))
	RenderingServer.global_shader_parameter_set("px", 1. / (k.x * at.x.length()))


## The paper keeps its size on the screen at every stop of the scope, and goes
## over from one sheet to the next on the way.
static func _level(z: float) -> Vector3:
	for i in STOPS.size() - 1:
		var a := STOPS[i]
		var b := STOPS[i + 1]
		if z < b - .001:
			return Vector3(a, b, clampf(log(z / a) / log(b / a), 0., 1.))
	return Vector3(STOPS[-1], STOPS[-1], 0.)


## The unmagnified town behind the scope, with `middle` in the middle of it.
func past(middle: Vector2, grow: float, seen: bool) -> void:
	if not seen:
		_tick = 0
		return
	var span := _canvas / grow
	var from := (middle - span * .5 - _reach.position) / _reach.size
	_ink.set_shader_parameter("past", Vector4(from.x, from.y, span.x / _reach.size.x, span.y / _reach.size.y))
	if _tick % EVERY == 0:
		_wide.render_target_update_mode = SubViewport.UPDATE_ONCE
	_tick += 1


## A bright circle on the canvas with dark round it. `night` runs from the dim
## town outside a scope to the plain dark behind a card.
func scope(centre: Vector2, radius: float, night: float) -> void:
	_ink.set_shader_parameter("scope", Vector4(centre.x, centre.y, radius, night))


## Cuts the picture to three flat inks while a round strikes.
func plate(at: Vector2, on: float) -> void:
	_ink.set_shader_parameter("plate", Vector3(at.x, at.y, on))
