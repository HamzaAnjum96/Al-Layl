extends "res://src/ink.gd"
## The portieres sit inside the same projected frame as the sash and guests.
const VELVET = preload("res://missions/new_york/curtain.gdshader")
const EXTENT = Vector2(108., 88.)
# Five rounds. Each rip stores its initial point and independent start time.
const CAPACITY := 5
var lit := true
var torn := false
var _cloth := ShaderMaterial.new()
var _sheet := Polygon2D.new()
var _damage := PackedVector4Array()
var _width := 11.
var _wind := 0.
var _time := 0.


func configure(index: int, tint: Color) -> void:
	_sheet.polygon = PackedVector2Array(
		[Vector2.ZERO, Vector2(EXTENT.x, 0), EXTENT, Vector2(0, EXTENT.y)]
	)
	_width = [15., 27., 6., 14., 24., 15., 22., 14.][index % 8]
	if index in [1, 11, 17]:
		_width = 54.
	elif index in [19, 10, 3, 16]:
		_width = 10.
	elif index in [13, 8, 21, 20, 5]:
		_width = 11.
	_damage.resize(CAPACITY)
	_cloth.shader = VELVET
	_cloth.set_shader_parameter("seed", float(index))
	_cloth.set_shader_parameter("light", tint)
	_cloth.set_shader_parameter("breadth", _width)
	_sheet.material = _cloth
	_sheet.show_behind_parent = true
	add_child(_sheet)


func line_light(relay: Vector3) -> void:
	_cloth.set_shader_parameter("line_light", relay)


func present(t: float, room: Control, flash: float, sweep: float) -> void:
	lit = room.lit
	_time = room._now
	var draft := .38 if torn else .09
	_wind = lerpf(draft, 1., room.open) * (room.draft + .09 * sin(2.7 * t + room.index * 1.91))
	var light := float(lit) * float(room.level)
	_cloth.set_shader_parameter("scene", Vector4(light, flash, sweep, room._flare))
	_cloth.set_shader_parameter("motion", Vector2(_wind, _time if torn else -1.))


func covers(point: Vector2) -> bool:
	var y := point.y / 88.
	var u := y - .62
	var gather := .69 + .94 * u * u if _width < 40. else 1.
	# Only loose hems shift. Keep the two drawn panels together and
	# mirror the actual silk edge in curtain.gdshader when picking.
	var side := -1. if point.x < EXTENT.x * .5 else 1.
	var shift := side * _wind * smoothstep(.58, 1., y) * 5. if _width < 40. else 0.
	var edge := maxf(6., gather * _width + shift)
	if minf(point.x, EXTENT.x - point.x) > edge:
		return false
	if not torn:
		return true
	for hole in _damage:
		if hole.w <= 0.:
			break
		var d := point / EXTENT - Vector2(hole.x, hole.y)
		if absf(d.y) > .24:
			continue
		var age := maxf(0., _time - hole.z)
		var flap := sin(age * 19.) * (1. - smoothstep(.0, 1.56, age))
		flap += _wind * smoothstep(.0, .19, age) * .45
		var cut := absf(d.x + .031 * d.y + sin(d.y * 37.) * .008 + flap * .009)
		var gap := (1. - smoothstep(.0, .24, absf(d.y))) * (.014 + .041 * smoothstep(.0, .35, age))
		if cut < gap:
			return false
	return true


func strike(point: Vector2, now: float) -> bool:
	if not covers(point):
		return false
	for i in CAPACITY:
		if _damage[i].w > 0.:
			continue
		var uv := point / EXTENT
		_damage[i] = Vector4(uv.x, uv.y, now, 1.)
		_cloth.set_shader_parameter("tears", _damage)
		_cloth.set_shader_parameter("motion", Vector2(_wind, now))
		torn = true
		break
	return true
