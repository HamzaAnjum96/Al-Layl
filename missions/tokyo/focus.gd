extends SubViewport
## A small, colourless second exposure under the scope. It contains only
## depth, no lights, textures, rain, collision bodies or screen reads.
const SKY := .02
const PLATFORM := .22
const TRAIN := .34
const SHOP := .49
const KERB := .68
const STREET := .84
const BONNET := 1.
var distance := SHOP
var subject := SHOP
var _plate := Node2D.new()
var _polygons: Array[PackedVector2Array] = []
var _depths := PackedFloat32Array()
var _car := PackedVector2Array()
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


func _planes(stage) -> void:
	_polygons.clear()
	_depths.clear()
	subject = SKY
	_quad(Rect2(-1200, -500, 4000, 2100), SKY)
	_quad(Rect2(-340, 491, 900, 229), PLATFORM)
	_quad(Rect2(-340, 400, 900, 94), TRAIN)
	_quad(Rect2(529, 173, 398, 592), SHOP)
	_quad(Rect2(670, 103, 279, 140), SHOP)
	_quad(Rect2(910, 80, 1080, 685), SHOP)
	_quad(Rect2(1067, 16, 923, 70), SHOP)
	_quad(Rect2(-900, 720, 1440, 720), STREET)
	_quad(Rect2(540, 765, 1774, 695), STREET)
	_quad(Rect2(850, 565, 710, 202), .58)
	_quad(Rect2(547, 540, 64, 87), KERB)
	_quad(Rect2(-19, -220, 39, 1000), 1., Transform2D(.087, Vector2(71, 0)))
	_quad(Rect2(0, 171, 180, 38), 1.)
	_quad(stage.pole.SHELL, 1., Transform2D(stage.pole._angle, stage.pole._at))
	for id in stage.BACK:
		if stage.cast[id].pick(_aim) != "":
			subject = _plane(id)
	_car = stage.street.taxi.silhouette()
	if Geometry2D.is_point_in_polygon(_aim, _car):
		subject = BONNET
	for id in stage.FORE:
		if stage.cast[id].pick(_aim) != "":
			subject = STREET


func _plane(id: int) -> float:
	if id == 0 and get_parent()._poses[0].x < 545.:
		return .59
	return KERB if id < 11 else STREET


func _ink(id: int) -> void:
	var actor = get_parent().cast[id]
	if not actor.posed.is_empty():
		var d := _plane(id)
		RenderingServer.canvas_item_add_triangle_array(
			_plate.get_canvas_item(), actor.indices, actor.posed, PackedColorArray([Color(d, d, d)])
		)


func _expose() -> void:
	for i in _polygons.size():
		var v := _depths[i]
		_plate.draw_colored_polygon(_polygons[i], Color(v, v, v))
	var stage := get_parent()
	for id in stage.BACK:
		_ink(id)
	if not _car.is_empty():
		_plate.draw_colored_polygon(_car, Color.WHITE)
	for id in stage.FORE:
		_ink(id)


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
		_hold = .055
	_hold = maxf(0., _hold - frame)
	if _hold == 0.:
		distance = move_toward(distance, subject, frame * 3.6)
	var scale := Vector2(size) / view.size
	canvas_transform = Transform2D(Vector2(scale.x, 0), Vector2(0, scale.y), -view.position * scale)
	_plate.queue_redraw()
	render_target_update_mode = UPDATE_ONCE
	film.set_shader_parameter("depth_field", get_texture())
	film.set_shader_parameter("focus_pull", Vector2(distance, smoothstep(1.1, 3.7, zoom)))
