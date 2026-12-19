extends SubViewport
## A small, colourless second exposure under the scope. It contains only
## depth, no lights, textures, rain, collision bodies or screen reads.
const SKY := .02
const PLATFORM := .22
const TRAIN := .34
const SHOP := .49
const KERB := .68
const STREET := .84
const LANTERN := 1.
var distance := SHOP
var subject := SHOP
var _plate := Node2D.new()
var _polygons: Array[PackedVector2Array] = []
var _depths := PackedFloat32Array()
var _aim := Vector2.ZERO
var _hold := 0.


func _ready() -> void:
	disable_3d = true
	size = Vector2i(672, 378)
	render_target_update_mode = UPDATE_DISABLED
	add_child(_plate)
	_plate.draw.connect(_expose)


func _quad(rect: Rect2, depth: float, pose := Transform2D.IDENTITY) -> void:
	var a := rect.position
	var b := rect.end
	_polygons.append(pose * PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]))
	_depths.append(depth)
	if rect.has_point(pose.affine_inverse() * _aim):
		subject = depth


# Painters use the same points for subject selection and the mask.
# Neither path asks a damage picker to probe a target.
func _polygon(points: PackedVector2Array, depth: float) -> void:
	if points.size() < 3:
		return
	_polygons.append(points)
	_depths.append(depth)
	if Geometry2D.is_point_in_polygon(_aim, points):
		subject = depth


func _planes(_stage) -> void:
	pass


func _paint_depth(first := 0, end := -1) -> void:
	for i in range(first, _polygons.size() if end < 0 else end):
		var v := _depths[i]
		_plate.draw_colored_polygon(_polygons[i], Color(v, v, v))


func _expose() -> void:
	_paint_depth()


func adjust(film: ShaderMaterial, aim: Vector2, zoom: float, frame: float, view: Rect2) -> void:
	if zoom <= 1.05:
		distance = SHOP
		_hold = 0.
		film.set_shader_parameter("focus_pull", Vector2.ZERO)
		return
	_aim = aim
	var previous := subject
	_planes(get_parent())
	# A cuff or a gap between two fingers should not make the lens hunt.
	if previous != subject:
		_hold = .035
	_hold = maxf(0., _hold - frame)
	if _hold == 0.:
		distance = move_toward(distance, subject, frame * 5.2)
	var scale := Vector2(size) / view.size
	canvas_transform = Transform2D(Vector2(scale.x, 0), Vector2(0, scale.y), -view.position * scale)
	_plate.queue_redraw()
	render_target_update_mode = UPDATE_ONCE
	film.set_shader_parameter("depth_field", get_texture())
	film.set_shader_parameter("focus_pull", Vector2(distance, smoothstep(1.1, 3.7, zoom)))
