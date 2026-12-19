extends Node2D
## Draw only active contacts. Each ripple stays where the boot landed.
signal footfall(at: Vector2)
var _contacts := PackedVector4Array()
var _next := .01
var _colors := PackedColorArray()
const TIPS := [-59., -34., -4., 31., 59.]
# One pending bead per tip. Once free the bead keeps its launch point
# and velocity even if a shot turns the pedestrian around or tears the
# canopy away. All ages come from mission time, including during pause.
var _tips := PackedVector4Array()
var _casts := PackedVector4Array()
var _last_time := PackedFloat64Array()
var _light := PackedColorArray()
var _loose := PackedByteArray()
var _time := 0.
var _onset := PackedVector4Array()


func _init() -> void:
	_tips.resize(20)
	_casts.resize(20)
	_onset.resize(20)
	_last_time.resize(4)
	_light.resize(4)
	_loose.resize(4)


func reset() -> void:
	_tips.fill(Vector4.ZERO)
	_casts.fill(Vector4(0., 0., -1., 0.))
	_onset.fill(Vector4.ZERO)
	_last_time.fill(-1.)
	_loose.fill(0)
	_contacts.clear()
	_next = .01
	queue_redraw()


func collect(t: float, id: int, canopy: Transform2D, released: float, ground: float, light: Color) -> void:
	_time = t
	_light[id] = light
	var dt := t - _last_time[id]
	var airborne := released < INF
	if _loose[id] or (dt <= 0. and not airborne):
		return
	var last := _last_time[id]
	_last_time[id] = t
	_loose[id] = int(airborne)
	for rib in TIPS.size():
		var k := id * TIPS.size() + rib
		var edge: float = TIPS[rib]
		var tip := canopy * Vector2(edge, -36. - 7. * pow(edge / 59., 2.))
		var prev := _tips[k]
		var old := Vector2(prev.x, prev.y)
		var rate := 1.47 + .15 * float((rib + id) % 3)
		var u := fposmod(t * rate + edge * .041 + id * .19, 1.)
		_tips[k] = Vector4(tip.x, tip.y, u, ground)
		if last < 0. or dt > .2 or old.distance_squared_to(tip) > 56. * 56.:
			continue
		if u < prev.z or airborne:
			var velocity := (tip - old) / maxf(dt, .001)
			var lag := 0. if airborne else u / rate
			var launch := tip - velocity * lag
			var dx := clampf(velocity.x, -164., 164.) * .81
			var dy := 9.
			if airborne:
				dx -= 59. + 17. * rib
				dy -= 25. + 19. * float((rib * 7) % 4)
			_casts[k] = Vector4(launch.x, launch.y, t - lag, ground)
			_onset[k] = Vector4(dx, dy, -98. + 13. * id, 873.)
	queue_redraw()


func _runoff() -> void:
	for k in _tips.size():
		var id := k / TIPS.size()
		var tint := _light[id].lerp(Color("d6e7ff"), .44)
		var tip := _tips[k]
		if _loose[id] == 0 and tip.z > .41:
			var bead := smoothstep(.41, .99, tip.z)
			var point := Vector2(tip.x, tip.y + bead)
			draw_line(point, point + Vector2.DOWN * (1.56 * bead), Color(tint, .84 * bead), .85, true)
			draw_circle(point, .81 * bead, Color(tint, bead), true, -1., true)
		var spray := _casts[k]
		var age := _time - spray.z
		if age < 0. or age > .61:
			continue
		var motion := _onset[k]
		var speed := Vector2(motion.x, motion.y)
		var accel := Vector2(motion.z, motion.w)
		var launch := Vector2(spray.x, spray.y)
		var drop := launch + (speed + accel * age) * age
		if drop.y < spray.w:
			var tail := (speed + 2. * accel * age) * .009
			draw_line(drop - tail, drop, Color(tint, .57), .74, true)
			draw_circle(drop, .6, Color(tint, .78))
			continue
		var h := maxf(0., spray.w - launch.y)
		var hit := (sqrt(speed.y * speed.y + 4. * accel.y * h) - speed.y) / (2. * accel.y)
		var life := (age - hit) / .17
		if life >= 0. and life < 1.:
			var impact := Vector2(launch.x + (speed.x + accel.x * hit) * hit, spray.w)
			draw_set_transform(impact, 0., Vector2(1., .2))
			draw_arc(Vector2.ZERO, 1. + 8. * sqrt(life), .21, 2.91, 11, Color(tint, .46 * (1. - life)), 2., true)
			draw_set_transform(Vector2.ZERO)


func present(clock: float, steps: PackedVector4Array, sample_light: Callable) -> void:
	# Sample each short-lived ring at the boot's former contact, so that
	# cutting a light recolours old droplets on the very same frame.
	var colors := PackedColorArray()
	for step in steps:
		var live := step.w > 0. and step.z < 1.
		colors.append(sample_light.call(Vector2(step.x, step.y)) if live else Color.BLACK)
	if _contacts == steps and colors == _colors and not _loose.has(1):
		return
	_contacts = steps.duplicate()
	_colors = colors
	for foot in _contacts:
		if clock >= _next and foot.z == 0. and foot.w > .25 and foot.x > -24 and foot.x < 1624:
			_next = clock + .20
			footfall.emit(Vector2(foot.x, foot.y))
	queue_redraw()


func _draw() -> void:
	_runoff()
	for index in _contacts.size():
		var foot := _contacts[index]
		if foot.w <= 0. or foot.z >= 1.:
			continue
		var u := foot.z
		var strength := minf(foot.w, 1.4)
		var color := _colors[index].lerp(Color("bfceff"), .31)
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
