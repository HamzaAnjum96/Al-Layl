extends "res://src/runtime/focus.gd"
## A depth exposure of the harbor and the watch. Reuse posed ink and the
## suspension transforms directly. No strike, scare or other gameplay calls.
const DHOW := .29
const ARCH := .45
const GANTRY := .58
const PEOPLE := .77
const SEDAN := .94
const WATCH := .43
const ROOF := .91
var rooftop := false
var _jamb := Control.new()
var _traveller := Node2D.new()
var _banner
var _banner_layer := 0
var _banner_pose := Transform2D.IDENTITY
var _banner_depth := 0.


func _ready() -> void:
	super()
	# Only the carrier goes behind the jamb. Bystanders on the other
	# side of that edge must keep their own uncut silhouette.
	add_child(_jamb)
	_jamb.position = Vector2(-640, 0)
	_jamb.clip_contents = true
	_jamb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jamb.add_child(_traveller)
	_traveller.position = -_jamb.position
	_traveller.draw.connect(_through_arch)


func _planes(stage) -> void:
	_polygons.clear()
	_depths.clear()
	subject = SKY
	_quad(Rect2(-1200, -500, 4000, 2100), SKY)
	if rooftop:
		_crossing(stage)
	else:
		_ferry(stage)
	if _jamb.visible:
		_traveller.queue_redraw()


func _line(a: Vector2, b: Vector2, width: float, depth: float) -> void:
	var v := b - a
	if v.length_squared() > .01:
		_quad(Rect2(0, -.5 * width, v.length(), width), depth, Transform2D(v.angle(), a))


func _pot(pot, depth: float) -> void:
	if pot.visible and not pot.broken:
		_polygon(pot.transform * pot.contour(), depth)


func _crossing(stage) -> void:
	_pennant(stage.pennant, .78)
	_quad(Rect2(1306,65,8,83), .78)
	# Both towers face inwards. Their operators lean and fall independently.
	for lamp in stage.lamps:
		var roof: Transform2D = lamp.transform * lamp._support.transform
		_quad(Rect2(-157, 39, 209, 37), WATCH, roof)
		_quad(Rect2(-135, 76, 166, 224), WATCH, roof)
		_quad(Rect2(-13, 14, 26, 26), WATCH, roof)
		_quad(Rect2(-48, -48, 96, 96), WATCH, lamp.transform * lamp._housing.transform)
		var guard = lamp._guard
		if guard._fall < 1.:
			_quad(Rect2(-20, -40, 36, 59), WATCH, roof * guard._pose)
			_quad(Rect2(-14, -15, 26, 28), WATCH, roof * guard._head)
			_line(roof * guard._shoulder, roof * guard._elbow, 16., WATCH)
			_line(roof * guard._elbow, roof * guard._hand, 10., WATCH)
			_line(roof * guard._reach, roof * guard._grip, 11., WATCH)
		if lamp.inspect(_aim - lamp.position) != "":
			subject = WATCH
	# Roofline, silk stall and sanctuary in the bridge painting.
	_quad(Rect2(-420, 673, 2480, 480), ROOF)
	_quad(Rect2(-157, 311, 283, 378), .78)
	_polygon(PackedVector2Array([
		Vector2(-82, 256), Vector2(183, 300), Vector2(163, 409), Vector2(-62, 391)
	]), .78)
	_polygon(PackedVector2Array([
		Vector2(1298, 171), Vector2(1652, 133), Vector2(1738, 212),
		Vector2(1718, 678), Vector2(1322, 690)
	]), .78)
	_quad(Rect2(1458, 57, 86, 130), .78)
	for pot in stage.pots:
		_pot(pot, ROOF)
	var end: float = stage.get_node("Arch").position.x + stage.right_jamb
	_jamb.visible = stage.runner.visible
	_jamb.size = Vector2(end - _jamb.position.x, 1050)
	# The rooftop shadow ink is additive. Pure white saturates the near
	# mask without any need for a second copy of the wardrobe atlas.
	_traveller.material = stage.cast.material
	if _aim.x < end and stage.runner.hit(_aim):
		subject = 1.


func _pennant(silk, depth: float, pose := Transform2D.IDENTITY) -> void:
	# A fork can fold over itself, so use the very same indexed strips
	# as the stage instead of triangulating the silhouette.
	_banner_layer = _polygons.size()
	_banner_pose = pose
	_banner_depth = depth
	_banner = silk
	if silk.hit(pose.affine_inverse() * _aim) == "rope":
		subject = depth


func _vessel(boat) -> void:
	var keel: Transform2D = boat.transform
	var rig: Transform2D = keel * boat._rig()
	_pennant(boat.pennant, DHOW, keel)
	_polygon(keel * boat.hull, DHOW)
	_polygon(rig * boat.cloth_outline, DHOW)
	_line(rig * boat.BOOM, rig * boat.TIP, 6., DHOW)
	_quad(Rect2(323, 307, 7, 166), DHOW, keel)
	_quad(Rect2(192, 450, 112, 30), DHOW, keel)
	for i in 2:
		var station: Transform2D = keel * boat._station(i)
		var duck: float = boat._duck(i)
		var torso: Transform2D = boat._torso(i, duck)
		_quad(Rect2(-7, -13, 13, 15), DHOW, station * torso)
		_quad(Rect2(-6, -10, 11, 11), DHOW, station * boat._head(i, torso, duck))
		_quad(Rect2(-7, -15, 15, 15), DHOW, station)
	if boat.hit(keel.affine_inverse() * _aim) != "":
		subject = DHOW


func _hoist(item) -> void:
	if item.smashed:
		return
	var d := 1. if item.name == &"PierLight" else GANTRY
	var pose: Transform2D = item.transform * item.get_node("Body").transform
	if not item.cut:
		var eye := Vector2(item.position.x, item.top)
		_line(eye, eye + item.tether, 6., d)
		for link in item.sling():
			_line(pose * link[0], pose * link[1], 6., d)
	match item.kind:
		"cargo":
			_quad(Rect2(-104, -65, 208, 132), d, pose)
		"lamp":
			_polygon(pose * PackedVector2Array([
				Vector2(-33, -23), Vector2(0, -53), Vector2(33, -23),
				Vector2(18, 29), Vector2(0, 53), Vector2(-18, 29)
			]), d)
		"basket":
			_quad(Rect2(-49, -34, 98, 55), d, pose)


func _ferry(stage) -> void:
	_quad(Rect2(-420, 502, 1500, 152), .22)
	_vessel(stage.harbor.dhow)
	_polygon(PackedVector2Array([
		Vector2(810, 413), Vector2(1046, 335), Vector2(1046, 94), Vector2(1657, -49),
		Vector2(1840, 159), Vector2(1960, 130), Vector2(1960, 660), Vector2(810, 641)
	]), ARCH)
	_polygon(PackedVector2Array([
		Vector2(-380, 635), Vector2(1080, 614), Vector2(1134, 653),
		Vector2(1401, 653), Vector2(1960, 622), Vector2(1960, 1020), Vector2(-380, 1020)
	]), PEOPLE)
	_line(Vector2(876, 186), Vector2(1513, 164), 42., GANTRY)
	_line(Vector2(1116, 192), Vector2(1417, 399), 40., GANTRY)
	_quad(Rect2(1414, 144, 52, 520), GANTRY)
	_quad(Rect2(1384, 611, 103, 100), PEOPLE)
	_line(Vector2(5, 135), Vector2(12, 685), 52., 1.)
	_line(Vector2(5, 203), Vector2(176, 215), 24., 1.)
	_line(Vector2(16, 302), Vector2(84, 211), 17., 1.)
	for item in stage.tackle.loads:
		_hoist(item)
	for pot in stage.tackle.jars:
		_pot(pot, PEOPLE)
	var crowd = stage.crowd
	if crowd.staff.visible:
		_quad(Rect2(-3, -221, 6, 221), PEOPLE, crowd.staff.transform)
	# Use the same alpha-only ink as projected shadows, retaining an
	# actor's cutout even behind the passenger glass.
	_plate.material = crowd.shadow.material
	_traveller.material = crowd.shadow.material
	_jamb.visible = crowd._under_arch
	_jamb.size = Vector2(crowd.gate.position.x + crowd.jamb_offset - _jamb.position.x, 1050)
	var car = stage.car
	if crowd.target(_aim) >= 0:
		subject = PEOPLE
	elif car.visible and car.hit(car.transform.affine_inverse() * _aim) != "":
		subject = SEDAN


func _figure(canvas: Node2D, actor, depth: float) -> void:
	if actor.visible:
		actor.rig.draw_shadow(canvas, actor.transform * actor.rig.transform, Color(depth, depth, depth))


func _letter(canvas: Node2D, crowd) -> void:
	if crowd.visible_letter and crowd.post.visible:
		canvas.draw_set_transform_matrix(crowd.post.transform)
		canvas.draw_texture_rect(
			crowd.post.SEAL, Rect2(-23, -14, 46, 29), false, Color(PEOPLE, PEOPLE, PEOPLE)
		)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _through_arch() -> void:
	var stage = get_parent()
	if rooftop:
		_figure(_traveller, stage.runner, 1.)
	else:
		_figure(_traveller, stage.crowd._owner, PEOPLE)
		_letter(_traveller, stage.crowd)


func _expose() -> void:
	if _banner and not _banner.outline.is_empty():
		_paint_depth(0, _banner_layer)
		_banner.paint_depth(_plate.get_canvas_item(), _banner_pose, _banner_depth)
		_paint_depth(_banner_layer)
	else:
		_paint_depth()
	if rooftop:
		return
	var stage = get_parent()
	var crowd = stage.crowd
	var view: Rect2 = canvas_transform.affine_inverse() * Rect2(Vector2.ZERO, Vector2(size))
	for actor in crowd.actors:
		if _jamb.visible and actor == crowd._owner:
			continue
		if view.grow(232.).has_point(actor.position):
			_figure(_plate, actor, PEOPLE)
	if not _jamb.visible:
		_letter(_plate, crowd)
	var car = stage.car
	if car.visible and view.intersects(car.transform * Rect2(-10, -146, 380, 156)):
		var ink := Color(SEDAN, SEDAN, SEDAN)
		for sprite in [car._paintwork, car._tires[0], car._tires[1]]:
			var pose: Transform2D = car.transform * sprite.get_parent().transform * sprite.transform
			_plate.draw_set_transform_matrix(pose)
			_plate.draw_texture_rect(sprite.texture, sprite.get_rect(), false, ink)
		_plate.draw_set_transform_matrix(Transform2D.IDENTITY)
