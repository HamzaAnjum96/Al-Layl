extends "res://src/runtime/focus.gd"
## Depth plate for the inn, viaduct and pedestrians.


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
	_quad(stage.pole.SHELL, LANTERN, Transform2D(stage.pole._angle, stage.pole._at))
	for id in stage.BACK:
		if stage.cast[id].pick(_aim) != "":
			subject = _plane(id)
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
	_paint_depth()
	var stage := get_parent()
	for id in stage.BACK:
		_ink(id)
	for id in stage.FORE:
		_ink(id)
