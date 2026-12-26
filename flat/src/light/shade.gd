extends SubViewport
## The moving shadows, drawn small and out of sight. Each light has a channel:
## the moon red, the coffee house and the gate green, the lantern and the hall
## lamp blue. Lit surfaces look themselves up in it.
const Paper := preload("res://src/paint/paper.gd")
const Sheet := preload("res://src/paint/sheet.gd")
const Parts := preload("res://src/cast/parts.gd")
const CASTER := preload("res://src/light/caster.gdshader")
const STILL := preload("res://src/light/still.gdshader")
const MOON := Vector3(1., 0., 0.)
const ROOM := Vector3(0., 1., 0.)
const HALL := Vector3(0., 0., 1.)
const SHARE := .5
## Where the moon throws a shadow, for each unit of height.
const MOON_SLOPE := Vector2(1.55, .115)
const GROUND_TILT := .25    # how far one unit towards the viewer moves down the screen

var _cast := {}


func _init() -> void:
	disable_3d = true
	transparent_bg = true
	gui_disable_input = true
	handle_input_locally = false
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS


func _ready() -> void:
	RenderingServer.global_shader_parameter_set("shade_mask", get_texture())


## Matches the mask to the view. `pixels` is the size of the window.
func fit(pixels: Vector2) -> void:
	size = Vector2i((pixels * SHARE).ceil()).max(Vector2i(16, 16))


func look(view: Transform2D, canvas: Vector2) -> void:
	var k := Vector2(size) / canvas
	canvas_transform = Transform2D(0., k, 0., Vector2.ZERO) * view
	RenderingServer.global_shader_parameter_set("shade_px", 1. / (k.x * view.x.length()))


## Gives a person shadows. Lights are set with `throw`.
func follow(figure) -> void:
	var made := MeshInstance2D.new()
	made.mesh = Parts.caster(figure.cuts)
	var mat := ShaderMaterial.new()
	mat.shader = CASTER
	mat.set_shader_parameter("lamp", [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
	mat.set_shader_parameter("onto", [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
	mat.set_shader_parameter("ink", [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	made.material = mat
	RenderingServer.canvas_item_set_custom_rect(made.get_canvas_item(), true, Sheet.EVERYWHERE)
	add_child(made)
	_cast[figure] = [made, mat]


## Up to three lights: [channel, lamp xy, lamp depth, "ground" line or wall depth, on a wall]
func throw(figure, lights: Array) -> void:
	var mat: ShaderMaterial = _cast[figure][1]
	var lamps := []
	var onto := []
	var inks := []
	for i in 3:
		if i >= lights.size():
			lamps.append(Vector4.ZERO)
			onto.append(Vector4.ZERO)
			inks.append(Vector3.ZERO)
			continue
		var l: Dictionary = lights[i]
		inks.append(l.ink)
		if l.has("wall"):
			lamps.append(Vector4(l.at.x, l.at.y, l.z, 1.))
			onto.append(Vector4(l.wall, 0., 1., 1.))
		elif l.has("at"):
			lamps.append(Vector4(l.at.x, l.at.y, l.z, 1.))
			onto.append(Vector4(l.ground, GROUND_TILT, 0., 1.))
		else:
			lamps.append(Vector4(MOON_SLOPE.x, MOON_SLOPE.y, 0., 0.))
			onto.append(Vector4(l.ground, GROUND_TILT, 0., 1.))
	mat.set_shader_parameter("lamp", lamps)
	mat.set_shader_parameter("onto", onto)
	mat.set_shader_parameter("ink", inks)
	mat.set_shader_parameter("pts", figure.pts)
	_cast[figure][0].visible = figure.visible and not lights.is_empty()


## Where a point's shadow falls on the ground.
static func land(p: Vector2, ground: float, lamp := Vector3.INF) -> Vector2:
	var h := maxf(0., ground - p.y)
	if not lamp.is_finite():
		return Vector2(p.x + MOON_SLOPE.x * h, ground + MOON_SLOPE.y * h)
	var top := ground - lamp.y
	var t := top / maxf(top - h, top * .16)
	return Vector2(lamp.x + (p.x - lamp.x) * t, ground + (lamp.z - lamp.z * t) * GROUND_TILT)


## The shadow of something that stands still, from its outline. It's the hull,
## which is what a flat shape on a flat floor leaves.
static func fall(outline: PackedVector2Array, ground: float, lamp := Vector3.INF) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in outline:
		out.append(land(p, ground, lamp))
	var hull := Geometry2D.convex_hull(out)
	hull.remove_at(hull.size() - 1)
	return hull


## Lays cut shapes into the mask and returns the sheet they're on.
func lay(shapes: Array, ink: Vector3) -> Sheet:
	var p := Paper.new()
	var tone := Paper.tone(Color(ink.x, ink.y, ink.z))
	for s in shapes:
		p.shape(s, tone)
	var sheet := Sheet.new(p, STILL)
	add_child(sheet)
	return sheet
