extends "res://src/batch/plane.gd"
## Light caught by rain between the building and the pavement. This layer
## sits behind pedestrians and the elevated train, in front of the masonry.
## The quads are bounded by the lamps, so a close scope can cull whole bays.
const P = preload("res://missions/new_york/projection.gd")
const Hotel = preload("res://missions/new_york/hotel.gd")
const GLOW := preload("res://missions/new_york/lamplight.gdshader")
var _veil := ShaderMaterial.new()
var _apron := preload("res://src/ink.gd").new()
var _hotel: Hotel
var _time := 0.
var _reduced := false


func _init() -> void:
	_veil.shader = GLOW
	P.bind(_veil)
	material = _veil
	_veil.set_shader_parameter("entry", P.DOOR_X)
	add_child(_apron)
	_apron.draw.connect(_drips)


func illuminate(t: float, building: Hotel, flash: float, drift: Vector2, reduced: bool) -> void:
	_hotel = building
	_time = t
	_reduced = reduced
	_apron.position = drift * P.LENS * P.PIVOT
	_apron.queue_redraw()
	_veil.set_shader_parameter("wings", building.wings)
	_veil.set_shader_parameter("clock", t)
	_veil.set_shader_parameter("flash", flash)
	_veil.set_shader_parameter("bulbs", building.spills)
	_veil.set_shader_parameter("damage", building._dead & 0xfffff)
	_veil.set_shader_parameter("powered", float(building._mains))


func _draw() -> void:
	# Cold spray blowing in from the river.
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


# On the hotel's side of the ironwork and the pedestrians. Rain beads
# ride the brass lip until they break loose. The broken filament ejects
# much hotter fragments that cool along ballistic paths.
func _drips() -> void:
	var sky := Color("a2c1e9")
	var honey := Color("fff3cd")
	for i in 21:
		var x := 260. + i * 16.5
		var phase := _time * (.57 + (i % 4) * .076) + i * .622
		var t := fposmod(phase, 1.)
		var edge := P.point(Hotel.HOOD * V(x, 476.))
		var lit := _hotel._branch(x)
		var drop := maxf(t - .32, 0.)
		var at := edge + V(-44. * drop * drop, 2. * t + 379. * drop * drop)
		var fade := smoothstep(.01, .27, t) * (1. - smoothstep(.38, .86, t))
		var tint := Color(honey if lit else sky, fade * (.83 if lit else .42))
		var trail := V(-1.7 * drop, .68 + drop * 12.)
		_apron.draw_line(at - trail, at, tint, .43, true)
		if drop < .09:
			_apron.draw_circle(at, .66, tint, true, -1., true)
			if lit:
				_apron.glass_glint(at, 8., tint)
	if _reduced:
		return
	for hit in _hotel.sign_hits:
		var age := _time - hit.z
		if age < 0. or age > 1.04:
			continue
		var origin := V(hit.x, hit.y)
		for i in 31:
			var delay := .034 * (i % 7)
			var t := age - delay
			if t <= 0.:
				continue
			var life := .41 + .41 * absf(sin(i * 4.36))
			var heat := 1. - smoothstep(.09, life, t)
			if heat <= 0.:
				continue
			var speed := V(102. * sin(i * 5.4 + hit.x), 44. + 76. * cos(i * 1.94))
			var at := origin + speed * t + V(-26., 261.) * t * t
			var tail := at - (speed + V(-52., 522.) * t) * (.013 + .009 * (i % 3))
			var color := Color("ff6b22").lerp(honey, heat * heat)
			_apron.draw_line(tail, at, Color(color, .94 * heat), .81, true)
			if i % 2 == 0:
				_apron.glow(at, 10., Color("ff6917", .57 * heat))
				_apron.draw_circle(at, .74, Color(honey, heat), true, -1., true)
