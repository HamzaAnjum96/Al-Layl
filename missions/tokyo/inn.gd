extends Node2D
## Three rooms above the late counter. Front glass and gallery rails remain
## in registration with the actors. Only the furniture recedes with the pan.
const BACK := preload("res://missions/tokyo/inn_rooms.gd")
const FRONT := preload("res://missions/tokyo/inn_gallery.gd")
const LIGHT := preload("res://missions/tokyo/inn.gdshader")
const FRACTURE := preload("res://missions/new_york/fracture.gd")
const LAMPS := [
	Rect2(1075, 110, 34, 36),
	Rect2(1176, 78, 26, 37),
	Rect2(1484, 78, 26, 37),
	Rect2(1040, 260, 38, 37),
	Rect2(1312, 332, 24, 31),
	Rect2(1425, 331, 26, 32),
	Rect2(951, 430, 100, 16),
	Rect2(1168, 430, 104, 16),
	Rect2(1430, 496, 36, 46)
]
const BLADE := Rect2(1521, 229, 54, 159)
const PANES := [
	Rect2(1115, 79, 402, 132),
	Rect2(943, 243, 565, 147),
	Rect2(937, 420, 418, 136),
	Rect2(1375, 420, 135, 136)
]
const RAILS := [Rect2(912, 173, 632, 38), Rect2(912, 519, 629, 39)]
var power := Vector3.ONE
var blade := 1.
var front := FRONT.new()
var _room := BACK.new()
var _lamps := PackedFloat32Array()
var _marks: Array[Node2D] = []
var _back_light := ShaderMaterial.new()
var _front_light := ShaderMaterial.new()


class Scar:
	extends "res://src/batch/plane.gd"
	var fracture: FRACTURE

	func _paint_plane() -> void:
		if fracture:
			fracture.paint(get_canvas_item(), .8, .3)
		else:
			star("ebbd9c", 0, 0, 4.)
			dot("491c33", 0, 0, 2.7)
			dot("090d1f", -.25, .32, 2.2)


func _ready() -> void:
	_back_light.shader = LIGHT
	_front_light.shader = LIGHT
	_front_light.set_shader_parameter("front", true)
	_room.material = _back_light
	front.material = _front_light
	add_child(_room)
	reset()


func reset() -> void:
	for node in _marks:
		node.queue_free()
	_marks.clear()
	_lamps.resize(LAMPS.size())
	_lamps.fill(1.)
	blade = 1.
	_light()


func _light() -> void:
	for i in 3:
		power[i] = (_lamps[i * 3] + _lamps[i * 3 + 1] + _lamps[i * 3 + 2]) / 3.
	for mat in [_back_light, _front_light]:
		mat.set_shader_parameter("panels", Vector3(_lamps[0], _lamps[1], _lamps[2]))
		mat.set_shader_parameter("lounge", Vector3(_lamps[3], _lamps[4], _lamps[5]))
		mat.set_shader_parameter("wash", Vector3(_lamps[6], _lamps[7], _lamps[8]))
		mat.set_shader_parameter("blade", blade)


func present(t: float, drift: Vector2, reduced: bool) -> void:
	var now := 2. if reduced else t
	_room.position = -drift * Vector2(4., 1.85)
	_back_light.set_shader_parameter("clock", now)
	_front_light.set_shader_parameter("clock", now)
	_front_light.set_shader_parameter("drift", drift)


func _surface(at: Vector2) -> String:
	if BLADE.has_point(at):
		blade = 0.
		_light()
		return "neon"
	if at.x >= 1540. and at.x < 1980. and at.y >= 18. and at.y < 765.:
		return "metal"
	if at.x < 910. or at.x >= 1540. or at.y > 565.:
		return ""
	if at.y < (21. if at.x >= 920. else 96.):
		return ""
	return _fittings(at)


func _fittings(at: Vector2) -> String:
	var local := at - _room.position
	for i in LAMPS.size():
		if LAMPS[i].has_point(local):
			_lamps[i] = 0.
			_light()
			return "glass"
	for rail in RAILS:
		if rail.has_point(at) and at.y - rail.position.y < 4.:
			return "metal"
	for pane in PANES:
		if pane.has_point(at):
			return "glass"
	if at.y >= 210. and at.y < 246. or at.y < 76. or at.y >= 388. and at.y < 422.:
		return "metal"
	return "wood"


func strike(at: Vector2) -> String:
	var material_hit := _surface(at)
	if material_hit.is_empty():
		return ""
	var chip := Scar.new()
	chip.position = at
	if material_hit in ["glass", "neon"]:
		chip.fracture = FRACTURE.new(Vector2.ZERO, hash(at))
	front.add_child(chip)
	_marks.append(chip)
	return material_hit
