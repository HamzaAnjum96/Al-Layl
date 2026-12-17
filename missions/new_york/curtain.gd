extends "res://src/ink.gd"
## The portieres sit inside the same projected frame as the sash and guests.
const VELVET = preload("res://missions/new_york/curtain.gdshader")
const EXTENT = Vector2(108., 88.)
var lit := true
var torn := false
var _when := -5.
var _cloth := ShaderMaterial.new()
var _sheet := Polygon2D.new()
var _damage: Array[Vector2] = []
var _width := 11.
var _wind := 0.
var _time := 0.


func configure(index: int, tint: Color) -> void:
	_sheet.polygon = PackedVector2Array(
		[Vector2.ZERO, Vector2(EXTENT.x, 0), EXTENT, Vector2(0, EXTENT.y)]
	)
	_width = [13., 23., 6., 10., 12., 16., 32., 14.][index % 8]
	if index in [1, 9, 11, 17, 22]:
		_width = 54.
	if index in [19, 10, 3, 16]:
		_width = 10.
	_cloth.shader = VELVET
	_cloth.set_shader_parameter("seed", float(index))
	_cloth.set_shader_parameter("light", tint)
	_cloth.set_shader_parameter("breadth", _width)
	_sheet.material = _cloth
	_sheet.show_behind_parent = true
	add_child(_sheet)


func present(t: float, room: Control, flash: float, sweep: float) -> void:
	lit = room.lit
	_time = room._now
	_wind = (.15 + .85 * room.open) * sin(2.7 * t + room.index * 1.91)
	var light := float(lit) * float(room.level)
	_cloth.set_shader_parameter("scene", Vector4(light, flash, sweep, room._flare))
	_cloth.set_shader_parameter("motion", Vector2(_wind, _time - _when if torn else -1.))


func strike(point: Vector2, now: float) -> bool:
	var y := point.y / 88.
	var u := y - .62
	var gather := .69 + .94 * u * u if _width < 40. else 1.
	var edge := maxf(6., gather * _width + _wind * y * y * 3.)
	if minf(point.x, EXTENT.x - point.x) > edge:
		return false
	_damage.append(point)
	torn = true
	_when = now
	_cloth.set_shader_parameter("puncture", point / EXTENT)
	queue_redraw()
	return true


func _draw() -> void:
	for h in _damage:
		for j in 7:
			var ray := Vector2.from_angle(j * .90 + sin(j * 4.) * .27)
			var bend := h + ray * (3. + 2. * cos(j))
			draw_polyline(
				PackedVector2Array([h, bend, bend + ray.rotated(.51) * 4.4]),
				Color("c8d4e887"),
				.51,
				true
			)
		draw_circle(h, 1.48, Color("080819"), true, -1., true)
