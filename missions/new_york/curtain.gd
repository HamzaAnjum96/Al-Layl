extends "res://src/ink.gd"
## Side light of one suite. Only the neighbouring clear pane exposes an actor.
## Both panes follow the same wall light, match, silhouette and opened sash.
const VELVET = preload("res://missions/new_york/curtain.gdshader")
const EXTENT = Vector2(31., 52.8)
var lit := true
var torn := false
var _when := -5.
var _cloth := ShaderMaterial.new()
var _sheet := Polygon2D.new()
var _damage: Array[Vector2] = []
var _number := 0


func configure(index: int, tint: Color) -> void:
	_number = index
	_sheet.polygon = PackedVector2Array(
		[Vector2.ZERO, Vector2(EXTENT.x, 0), EXTENT, Vector2(0, EXTENT.y)]
	)
	_cloth.shader = VELVET
	_cloth.set_shader_parameter("seed", float(index))
	_cloth.set_shader_parameter("light", tint)
	_sheet.material = _cloth
	_sheet.show_behind_parent = true
	add_child(_sheet)


func present(t: float, room: Control, flash: float, sweep: float) -> void:
	lit = room.lit
	var actor = room.mark if room.mark != null and room.mark.visible else room.guest
	var passing: float = actor.position.x if actor.visible else -100.
	var wind: float = .18 + .82 * room.open
	_cloth.set_shader_parameter("scene", Vector4(float(lit), flash, sweep, room._flare))
	_cloth.set_shader_parameter("motion", Vector4(t, wind, passing, t - _when if torn else -1.))


func strike(point: Vector2, now: float) -> bool:
	if not Rect2(Vector2.ZERO, EXTENT).has_point(point):
		return false
	_damage.append(point)
	torn = true
	_when = now
	_cloth.set_shader_parameter("puncture", point / EXTENT)
	queue_redraw()
	return true


func _draw() -> void:
	# A slim double sash on alternate pairs. Nothing can project onto the
	# clear glass next door, even at the long end of the lens.
	var split := _number in [1, 4, 7, 10, 14, 16, 21]
	box("05091c99", 0, 0, 31, 1.5)
	box("05091c88", 0, 51.8, 31, 1)
	if split:
		box("070918", 14.4, 0, 2.2, 52.8)
		box("6f5568", 15.97, 0, .34, 52.8)
		box("e6a96c", 15.97, 30, .34, 9)
	for h in _damage:
		var limit := EXTENT - Vector2.ONE * .25
		for j in 8:
			var end := (
				h + Vector2.from_angle(j * .785 + sin(j * 4.) * .27) * (5. + 3. * sin(j * 12.11))
			)
			var elbow := h.lerp(end, .66)
			var next := elbow + elbow.direction_to(end).rotated(.76) * (1.2 + .6 * cos(j * 2.1))
			draw_polyline(
				PackedVector2Array(
					[
						h,
						elbow.clamp(Vector2.ZERO, limit),
						next.clamp(Vector2.ZERO, limit),
						end.clamp(Vector2.ZERO, limit)
					]
				),
				Color("ddddffa1"),
				.36,
				true
			)
		var r := minf(1.04, minf(minf(h.x, h.y), minf(31. - h.x, 52.8 - h.y)))
		if r > .05:
			draw_circle(h, r, Color("08091b"), true, -1., true)
