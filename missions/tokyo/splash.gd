extends Node2D
## Draw only active contacts. Each ripple stays where the boot landed.
signal footfall(at: Vector2)
var _contacts := PackedVector4Array()
var _next := .01
var _power := Vector3.ONE


func reset() -> void:
	_contacts.clear()
	_next = .01
	queue_redraw()


func present(clock: float, steps: PackedVector4Array, levels: Vector3) -> void:
	if _contacts == steps and _power == levels:
		return
	_contacts = steps.duplicate()
	_power = levels
	for foot in _contacts:
		if clock >= _next and foot.z == 0. and foot.w > .25 and foot.x > -24 and foot.x < 1624:
			_next = clock + .20
			footfall.emit(Vector2(foot.x, foot.y))
	queue_redraw()


func _draw() -> void:
	for foot in _contacts:
		if foot.w <= 0. or foot.z >= 1.:
			continue
		var u := foot.z
		var strength := minf(foot.w, 1.4)
		var color := Color("ffe3aa") if foot.x > 795. and foot.x < 1350. else Color("d2efff")
		var pink := smoothstep(15., 56., foot.x) * (1. - smoothstep(236., 315., foot.x))
		color = color.lerp(Color("ff98d7"), pink * _power.y)
		color.a = (1. - u) * .71 * strength
		var at := Vector2(foot.x, foot.y)
		var radius := 4. + (9. + 6. * strength) * sqrt(u)
		draw_set_transform(at, 0., Vector2(1., .20))
		draw_arc(Vector2.ZERO, radius, -.42, 3.59, 16, color, 2.1, true)
		draw_arc(Vector2.ZERO, radius * .71, 1.5, 3.7, 12, Color(color, color.a * .69), 1.8, true)
		draw_set_transform(Vector2.ZERO, 0.)
		for i in 6:
			var speed := .5 + .5 * cos(i * 31.6 + foot.x)
			var v := u * (1.36 - .34 * speed)
			if v >= 1.:
				continue
			var x := (1. if i % 2 else -1.) * (4. + (14. + i) * v)
			var h := (4. + speed * 5.) * strength
			var pos := at + Vector2(x, -4. * h * v * (1. - v) + sin(7. * i) * 1.45)
			draw_line(
				pos, pos + Vector2(x * .09, (v - .5) * h * .56), color, .66 + .68 * speed, true
			)
