extends "res://src/runtime/focus.gd"
## Depth plate for the inn, viaduct and pedestrians.
const Roofline := preload("res://missions/tokyo/roofline.gd")
var _line := PackedVector2Array()
var _line_at := 0
var _flock := []
var _roofs := Roofline.points(Roofline.TOP)
var _gaps: Array[PackedVector2Array] = []


func _init() -> void:
	for gap in Roofline.GAPS:
		_gaps.append(Roofline.points(gap))


func _planes(stage) -> void:
	_polygons.clear()
	_depths.clear()
	subject = SKY
	_quad(Rect2(-1200, -500, 4000, 2100), SKY)
	_quad(Rect2(-340, 491, 900, 229), PLATFORM)
	_railway(stage)
	_roofline()
	_quad(Rect2(-900, 720, 1440, 720), STREET)
	_quad(Rect2(540, 765, 1774, 695), STREET)
	_quad(Rect2(850, 565, 710, 202), .58)
	_quad(Rect2(547, 540, 64, 87), KERB)
	_quad(Rect2(-19, -220, 39, 1000), 1., Transform2D(.087, Vector2(71, 0)))
	_quad(Rect2(0, 171, 180, 38), 1.)
	_quad(stage.pole.SHELL, LANTERN, Transform2D(stage.pole._angle, stage.pole._at))
	for id in stage.BACK:
		if stage.cast[id].pick(_aim) != "":
			subject = _plane(id)
	for id in stage.FORE:
		if stage.cast[id].pick(_aim) != "":
			subject = STREET


# The railway plane follows its own steel, both wires, the carriages in view
# and the roosting crows, painted between the platform and the shops. Aim
# anywhere on the line racks to it; the sky seen through it stays sky.
func _railway(stage) -> void:
	_line_at = _polygons.size()
	_line = stage.rail.silhouette()
	var pose: Transform2D = stage.rail.transform * stage.crows.transform
	_flock = stage.crows.silhouette()
	if not _flock.is_empty():
		_flock = [_flock[0], pose * PackedVector2Array(_flock[1])]
	if stage.rail.on_line(_aim) or (
		not _flock.is_empty() and (pose * stage.crows.bounds()).grow(1.).has_point(_aim)
	):
		subject = TRAIN


# Below the roofline the stair house and the inn share one plate. Above it the
# ridges, the aerial and the roof pine keep their painted outline, so they
# stay sharp with the top floor and the sky round them blurs as sky. Aim at
# the pine, or between its pads, and the lens holds the roof rather than
# hunting for the sky in each gap.
func _roofline() -> void:
	var eaves := Roofline.FLOOR
	_quad(Rect2(529, eaves, 398, 765 - eaves), SHOP)
	_quad(Rect2(910, eaves, 1080, 765 - eaves), SHOP)
	_quad(Rect2(1600, 12, 390, eaves - 12), SHOP)
	_polygon(_roofs, SHOP)
	for gap in _gaps:
		_polygons.append(gap)
		_depths.append(SKY)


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
	_paint_depth(0, _line_at)
	var item := _plate.get_canvas_item()
	var tone := PackedColorArray([Color(TRAIN, TRAIN, TRAIN)])
	if not _line.is_empty():
		RenderingServer.canvas_item_add_triangle_array(item, PackedInt32Array(), _line, tone)
	if not _flock.is_empty():
		RenderingServer.canvas_item_add_triangle_array(item, _flock[0], _flock[1], tone)
	_paint_depth(_line_at)
	var stage := get_parent()
	for id in stage.BACK:
		_ink(id)
	for id in stage.FORE:
		_ink(id)
