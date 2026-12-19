extends Node2D
## Draw only active contacts. Each ripple stays where the boot landed.
signal footfall(at: Vector2)
var _contacts := PackedVector4Array()
var _next := .01
var _lamp := Vector2.ZERO


func reset() -> void:
	_contacts.clear()
	_next = .01
	queue_redraw()


func present(clock: float, steps: PackedVector4Array, lamp: Vector2) -> void:
	if _contacts == steps and _lamp == lamp:
		return
	_contacts = steps.duplicate()
	_lamp = lamp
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
		var gold := 1. - smoothstep(19., 119., absf(foot.x - _lamp.x))
		color = color.lerp(Color("ffc686"), gold * _lamp.y)
		color.a = (1. - u) * .81 * strength
		var at := Vector2(foot.x, foot.y)
		var radius := 3.5 + (11. + 7. * strength) * sqrt(u)
		# The heel depresses the film first. Leave a dark trough, with a
		# pair of bright crescents facing the viewer and a faint back rim.
		draw_set_transform(at, 0., Vector2(1., .211))
		var shade := Color("060d24", color.a * .76)
		draw_arc(Vector2.ZERO, radius - 1.65, .08, 3.02, 18, shade, 3.1, true)
		draw_arc(Vector2.ZERO, radius, .18, 1.81, 11, color, 1.99, true)
		draw_arc(Vector2.ZERO, radius, 1.94, 2.92, 8, Color(color, color.a * .86), 1.81, true)
		draw_arc(Vector2.ZERO, radius, 3.72, 5.83, 13, Color(color, color.a * .42), 1.52, true)
		draw_set_transform(Vector2.ZERO, 0.)
		# A sparse fan leaves the boot. The larger droplets fall back
		# sooner. Their streaks follow the tangent, including the descent.
		for i in 6:
			var speed := .5 + .5 * cos(i * 13.74 + foot.x)
			var v := u * (1.46 - .46 * speed)
			if v >= 1.:
				continue
			var side := 1. if i % 2 else -1.
			var span := (14. + 11. * speed) * strength
			var h := (3. + speed * 5.) * strength
			var offset := Vector2(side * (4. + span * v), -4. * h * v * (1. - v) + sin(7. * i) * 1.45)
			var tail := Vector2(side * span, h * (8. * v - 4.)) * .058
			draw_line(at + offset, at + offset - tail, color, .52 + .76 * speed, true)
