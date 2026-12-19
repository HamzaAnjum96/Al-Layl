extends "res://src/runtime/focus.gd"
## Pull from the far bank to the Marlowe, the elevated line and the
## photographer's bridge. This pass reads poses and never calls strike().
const P := preload("res://missions/new_york/projection.gd")
const Drugstore := preload("res://missions/new_york/neighbour.gd")
const CHANNEL := .16
const COURT := .28
const FACADE := .49
const WALK := .61
const RAIL := .71
const CAB := .84
var _pedestrian_layer := 0


func _planes(stage) -> void:
	_polygons.clear()
	_depths.clear()
	subject = SKY
	_quad(Rect2(-1200, -500, 4000, 2100), SKY)
	_district(stage)
	_railway(stage.street)
	_pedestrian_layer = _polygons.size()
	# Test the figure and its separate prop together. The umbrella can
	# cross open water, while a runner can pass behind the cab.
	var walk = stage.sidewalk
	var local: Vector2 = _aim - walk.position
	if local.y > 450. and local.y < 810.:
		for actor in walk.people:
			if actor.pick(local) >= 0:
				subject = WALK
				break
	_taxi(stage.street._cab)
	_photographer(stage.bridge)


func _project(points: PackedVector2Array, drift: Vector2, depth: float) -> void:
	var shape := PackedVector2Array()
	shape.resize(points.size())
	for i in points.size():
		shape[i] = P.project(points[i], drift)
	_polygon(shape, depth)


func _district(stage) -> void:
	var street = stage.street
	var alley = stage.alley
	var river = stage.skyline
	var boat = river._tug
	_quad(Rect2(-450, 642, 1100, 135), CHANNEL, river._water.transform)
	if boat.visible:
		_polygon(boat.transform * boat._hull, CHANNEL)
		_polygon(boat.transform * boat._pilot, CHANNEL)
		_quad(boat.BULKHEAD, CHANNEL, boat.transform)
		_quad(boat.STACK, CHANNEL, boat.transform)
	_quad(alley.TANK, COURT, alley.transform)
	_quad(alley.BLOCK, COURT, alley.transform)
	# Use the same architectural points as the hit projection. Keep
	# glass, blinds and the guest together so a sash cannot steal focus.
	_project(stage.hotel._footprint, stage.drift, FACADE)
	var pharmacy := PackedVector2Array()
	for pt in [
		Vector2(-40, -155), Vector2(0, -155), Vector2(470, -155),
		Vector2(470, 755), Vector2(0, 755), Vector2(-40, 755)
	]:
		pharmacy.append(stage.neighbour.position + Drugstore._projected(pt))
	_polygon(pharmacy, FACADE)
	var lamp: Vector2 = alley.fixture.position + alley.LAMP
	_quad(Rect2(lamp - Vector2(15, 15), Vector2(30, 30)), FACADE)
	var paving = street._street
	_project(paving._outline, stage.drift, WALK)
	var bank_angle := Vector2(1., .004)
	var guard: Vector2 = street.ground(Vector2(0., 730.))
	var fence := Transform2D(bank_angle, Vector2.DOWN, guard)
	var span: float = paving.BANK_END - paving.WEST
	_quad(Rect2(paving.WEST, 0, span, 17), WALK, fence)
	_quad(Rect2(paving.WEST, -42, span, 5), WALK, fence)
	_quad(Rect2(paving.WEST, -18, span, 4), WALK, fence)
	for x in paving.POSTS:
		_quad(Rect2(x - 5., -48, 10, 48), WALK, fence)
	# Transition to the road at the same slant as the kerb.
	var edge: Vector2 = street.ground(Vector2(0., 792.))
	_quad(Rect2(-500, 0, 2800, 250), CAB, Transform2D(bank_angle, Vector2.DOWN, edge))
	var works = stage.service
	var bank: Transform2D = works.transform * Transform2D(0., works.BOX)
	_quad(works.BACK, FACADE, bank)
	_quad(works.PLINTH, FACADE, bank)
	_quad(works.CABINET, FACADE, works.transform * Transform2D(0., works.BELL))


func _railway(street) -> void:
	var track = street.viaduct
	for coach in street._train:
		if coach.visible:
			_polygon(coach.transform * coach.pts(coach.ROOF), RAIL)
			_quad(Rect2(0, 7, 456, 95), RAIL, coach.transform)
			for x in coach.BOGIES:
				_quad(Rect2(x + 8., 102, 57, 4), RAIL, coach.transform)
	_quad(track.SPAN, RAIL, track.transform)
	var signal_pose: Transform2D = track.transform * Transform2D(0., track.SIGNAL)
	_quad(track.HEAD, RAIL, signal_pose)
	_quad(track.POST, RAIL, signal_pose)
	for x in track.PIERS:
		var pier := Transform2D(0., Vector2(x, track.TRACK))
		_polygon(track.transform * pier * track._press, RAIL)


func _taxi(taxi) -> void:
	# Leave the view above the bonnet clear. The roof leans as tyres
	# deflate, while the contact patches remain on the wet lane.
	var body: PackedVector2Array = taxi.pts([
		-6, -15, 2, -30, 25, -48, 44, -71, 56, -79, 93, -83, 135, -83,
		152, -80, 177, -59, 210, -59, 229, -52, 245, -38, 254, -19,
		212, -10, 68, -8
	])
	_polygon(taxi.transform * body, CAB)
	if taxi.topper:
		_quad(taxi.PLATE, CAB, taxi.transform)
	for x in taxi.WHEELS:
		var hub: Vector2 = taxi.transform * Vector2(x, taxi.AXLE)
		var height: float = P.TYRE_LINE - hub.y
		_quad(Rect2(hub + Vector2(-17, -3), Vector2(34, height + 3.)), CAB)


func _photographer(bridge) -> void:
	var pose: Transform2D = bridge.transform
	_polygon(pose * bridge._post, LANTERN)
	_polygon(pose * bridge._frame, LANTERN)
	_polygon(pose * bridge.pts(bridge.ARM), LANTERN)
	_polygon(pose * bridge.pts(bridge.BRACE), LANTERN)
	if bridge._fall < 0.:
		var chain: Transform2D = pose * Transform2D(bridge._sway, bridge.HOOK)
		_quad(Rect2(-6, 5, 12, 26), LANTERN, chain)
	if bridge._shade.visible:
		_polygon(pose * bridge._shade.transform * bridge.pts(bridge.SHADE), LANTERN)


func _expose() -> void:
	_paint_depth(0, _pedestrian_layer)
	var walk = get_parent().sidewalk
	var tint := PackedColorArray([Color(WALK, WALK, WALK)])
	for actor in walk.people:
		if not actor.mesh.is_empty():
			RenderingServer.canvas_item_add_triangle_array(
				_plate.get_canvas_item(), actor.art.index, walk.transform * actor.mesh, tint
			)
	_paint_depth(_pedestrian_layer)
