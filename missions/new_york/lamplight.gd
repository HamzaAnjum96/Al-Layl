extends "res://src/batch/plane.gd"
## Light caught by rain between the building and the pavement. This layer
## sits behind pedestrians and the elevated train, in front of the masonry.
## The quads are bounded by the lamps, so a close scope can cull whole bays.
const P = preload("res://missions/new_york/projection.gd")
const Hotel = preload("res://missions/new_york/hotel.gd")
const GLOW := preload("res://missions/new_york/lamplight.gdshader")
var _veil := ShaderMaterial.new()


func _init() -> void:
	_veil.shader = GLOW
	P.bind(_veil)
	material = _veil


func illuminate(t: float, building: Hotel, flash: float) -> void:
	_veil.set_shader_parameter("clock", t)
	_veil.set_shader_parameter("flash", flash)
	_veil.set_shader_parameter("bulbs", building.spills)
	_veil.set_shader_parameter("damage", building._dead & 0xfffff)
	_veil.set_shader_parameter("powered", float(building._mains))


func _draw() -> void:
	# Cold spray under the fire escape, flowing in from the river.
	_patch(0, V(P.RIVER.x - 60., 516), V(244, 412), Color("477ed5", .19))
	_patch(0, V(P.RIVER.x + 10., 684), V(278, 126), Color("767be0", .12))
	for i in P.COUNT:
		var mid := P.point(P.opening(i) + P.APERTURE * .5)
		_patch(1 + i, mid + V(-13., 10.), V(114., 119.), Color("ffa741", .145))
		# The projected strip extends into rain on the street side of
		# the aperture. A dark room contributes no geometry on the GPU.
		var lean := (mid.x - P.DOOR_X)*.09
		_patch(30 + i, mid + V(lean, 34.), V(95., 87.), Color("ffad62", .23))
	# A broad cone with a small source at the sconce and an amber bounce
	# from the pavement, which stays fixed when people pass in front of it.
	for i in Hotel.LAMPS.size():
		var a := P.p(Hotel.LAMPS[i], 547.)
		var scale_x := .74 if i in [0, 3] else 1.
		_patch(20 + i, a, V(109., 137.) * scale_x, Color("ff7420", .194))
		_patch(25 + i, a + V(0, 64), V(59. * scale_x, 104), Color("ff9f37", .134))
	_patch(24, P.p(438., 463.), V(250., 55.), Color("ffb64f", .145))
	_patch(24, P.p(443., 514.), V(296., 106.), Color("ff5919", .157))
	_patch(29, P.p(450., 645.), V(336., 97.), Color("f28c33", .21))


func _patch(i: int, at: Vector2, extent: Vector2, tint: Color) -> void:
	# The x coordinate includes the light index. No sprite atlas required.
	var p := at - extent
	var size := extent * 2.
	var uv := float(i) * 2.
	draw_polygon(
		PackedVector2Array([p, p + V(size.x, 0), p + size, p + V(0, size.y)]),
		PackedColorArray([tint, tint, tint, tint]),
		PackedVector2Array([V(uv, 0), V(uv + 1, 0), V(uv + 1, 1), V(uv, 1)])
	)
