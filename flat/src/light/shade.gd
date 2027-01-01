extends SubViewport
## The moving shadows, drawn small and out of sight. Each light has a channel:
## the moon red, the coffee house and the gate green, the lantern and the hall
## lamp blue. Lit surfaces look themselves up in it.
const Sheet := preload("res://src/paint/sheet.gd")
const Parts := preload("res://src/cast/parts.gd")
const STILL := preload("res://src/light/still.gdshader")
const WEDGE := preload("res://src/light/wedge.gdshader")
const WEDGE_SIZE := 24
const MOON := Vector3(1., 0., 0.)
const ROOM := Vector3(0., 1., 0.)
const HALL := Vector3(0., 0., 1.)
const SHARE := .5
## Where the moon throws a shadow, for each unit of height.
const MOON_SLOPE := Vector2(1.55, .115)
const GROUND_TILT := .25    # how far one unit towards the viewer moves down the screen

static var OUTLINE := _outline()
static var BODY := PackedInt32Array([
	Parts.NECK, Parts.NECK + Parts.COLS - 1, Parts.SHOULDER, Parts.SHOULDER + Parts.COLS - 1,
	Parts.HIP, Parts.HIP + Parts.COLS - 1, Parts.HEM, Parts.HEM + Parts.COLS - 1
])
var _cast := {}


func _init() -> void:
	set(&"disable_3d", true)    # an engine built without 3D doesn't have this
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
	var from := view.affine_inverse() * Vector2.ZERO
	var span := canvas / view.x.length()
	RenderingServer.global_shader_parameter_set("shade_at", Vector4(from.x, from.y, 1. / span.x, 1. / span.y))


## Gives a person shadows the way a poster would cut them: head and body on the
## wall behind, and along the ground one bold wedge for each light.
func follow(figure) -> void:
	var row := []
	for i in 2:
		var made := MeshInstance2D.new()
		made.mesh = _wedges()
		var paint := ShaderMaterial.new()
		paint.shader = WEDGE
		made.material = paint
		made.visible = false
		RenderingServer.canvas_item_set_custom_rect(made.get_canvas_item(), true, Sheet.EVERYWHERE)
		add_child(made)
		row.append_array([made, paint])
	_cast[figure] = row


## A lamp's shadow on a wall `behind` them.
func on_wall(figure, lamp: Vector3, behind: float) -> void:
	var row: Array = _cast[figure]
	row[0].visible = figure.visible
	if not figure.visible:
		return
	var from := Vector2(lamp.x, lamp.y)
	var grow := (lamp.z - behind) / lamp.z
	var head := PackedVector2Array([figure.pts[Parts.NECK], figure.pts[Parts.NECK + Parts.COLS - 1]])
	for i in range(0, Parts.HEAD_SIZE, 2):
		head.append(figure.pts[Parts.HEAD + i])
	if not (figure.bare_head or (figure.build.hat as Array).is_empty()):
		for i in Parts.HAT_SIZE:
			head.append(figure.pts[Parts.HAT + i])
	var body := PackedVector2Array()
	for i in BODY:
		body.append(figure.pts[i])
	var out := PackedVector2Array()
	for part in [head, body]:
		var thrown := PackedVector2Array()
		for p in part:
			thrown.append(from + (p - from) * grow)
		_wind(out, thrown)
	row[1].set_shader_parameter("pts", out)
	row[1].set_shader_parameter("ink", [HALL, HALL])


## Their shadows along the ground: the moon's, and a lamp's.
func on_ground(figure, ground: float, lamp: Vector3, ink: Vector3, far := 6.2) -> void:
	var row: Array = _cast[figure]
	row[2].visible = figure.visible
	if not figure.visible:
		return
	var body := PackedVector2Array()
	for i in OUTLINE:
		body.append(figure.pts[i])
	var out := PackedVector2Array()
	for light in [Vector3.INF, lamp]:
		_wind(out, fall(body, ground, light, far))
	row[3].set_shader_parameter("pts", out)
	row[3].set_shader_parameter("ink", [MOON, ink])


## Adds one shape's hull, padded to the size the mesh expects.
static func _wind(out: PackedVector2Array, shape: PackedVector2Array) -> void:
	var hull := Geometry2D.convex_hull(shape)
	var n := hull.size() - 1    # the last point repeats the first
	for i in WEDGE_SIZE:
		out.append(hull[mini(i, n - 1)])


## Feet, hem, hips, shoulders and head are enough for a whole person.
static func _outline() -> PackedInt32Array:
	var out := PackedInt32Array()
	for leg in 2:
		for i in 5:
			out.append(Parts.LEG + leg * Parts.LEG_SIZE + 6 + i)
	for ring in [Parts.HEM, Parts.HIP, Parts.SHOULDER]:
		out.append_array([ring, ring + Parts.COLS - 1])
	for i in [0, 6, 17]:
		out.append(Parts.HEAD + i)
	return out


static func _wedges() -> ArrayMesh:
	var into := Parts.Cut.new()
	var n := WEDGE_SIZE
	for light in 2:
		var first := into.v.size()
		var from := light * n
		for i in n:
			Parts.shade_corner(into, from + i, from + i, from + i, 0., light)
		for i in range(1, n - 1):
			into.ix.append_array([first, first + i, first + i + 1])
		for i in n:
			Parts.shade_edge(into, from + i, from + (i + 1) % n, light)
	return Parts.mesh(into)


## Where a point's shadow falls on the ground. `far` is how many times further
## from the lamp it can land than what throws it.
static func land(p: Vector2, ground: float, lamp := Vector3.INF, far := 6.2) -> Vector2:
	var h := maxf(0., ground - p.y)
	if not lamp.is_finite():
		return Vector2(p.x + MOON_SLOPE.x * h, ground + MOON_SLOPE.y * h)
	var top := ground - lamp.y
	var t := top / maxf(top - h, top / far)
	return Vector2(lamp.x + (p.x - lamp.x) * t, ground + (lamp.z - lamp.z * t) * GROUND_TILT)


## The shadow of something that stands still, from its outline. It's the hull,
## which is what a flat shape on a flat floor leaves.
static func fall(outline: PackedVector2Array, ground: float, lamp := Vector3.INF, far := 6.2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in outline:
		out.append(land(p, ground, lamp, far))
	var hull := Geometry2D.convex_hull(out)
	hull.remove_at(hull.size() - 1)
	return hull


## Lays cut shapes into the mask and returns the sheet they're on.
func lay(shapes: Array, ink: Vector3) -> MeshInstance2D:
	var into := Parts.Cut.new()
	for s in shapes:
		var poly: PackedVector2Array = s
		var n := poly.size()
		var first := into.v.size()
		for p in poly:
			_corner(into, p, Vector2.ZERO, ink)
		for t in Geometry2D.triangulate_polygon(poly):
			into.ix.append(first + t)
		for i in n:
			var a := poly[i]
			var b := poly[(i + 1) % n]
			var out := (b - a).normalized().orthogonal()
			var at := into.v.size()
			for side in [-1., 0., 1.]:
				_corner(into, a, out * side, ink)
				_corner(into, b, out * side, ink)
			into.ix.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2, at + 2, at + 3, at + 4, at + 3, at + 5, at + 4])
	var made := MeshInstance2D.new()
	made.mesh = Parts.mesh(into)
	made.material = Sheet.shared(STILL)
	RenderingServer.canvas_item_set_custom_rect(made.get_canvas_item(), true, Sheet.EVERYWHERE)
	add_child(made)
	return made


static func _corner(into: Parts.Cut, p: Vector2, out: Vector2, ink: Vector3) -> void:
	into.v.append(p)
	into.c.append(Color(ink.x, ink.y, ink.z, 1. if out == Vector2.ZERO else 0.))
	into.uv.append(Vector2.ZERO)
	into.k0.append_array([out.x, out.y, 0., 0.])
	into.k1.append_array([0., 0., 0., 0.])
