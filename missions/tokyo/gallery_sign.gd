extends "res://src/batch/plane.gd"
## A two-chain enamel lightbox. A hit in the face kills the lamp. Cutting
## a chain leaves the box free to swing from the remaining top corner.
const CENTER := Vector2(580, 590)
const HALF := Vector2(24, 46)
const PIN := [Vector2(-16, -46), Vector2(16, -46)]
const EYE := 510.
const FLOOR_Y := 757.
const INK := "0f0a21"
var cuts := PackedFloat64Array([INF, INF])
var lit := true
var _holes := PackedVector2Array()
var _release := INF
var _pivot := -1
var _launch := Transform2D.IDENTITY
var _velocity := Vector2.ZERO
var _turn := 0.
var _time := 0.


func reset() -> void:
	cuts.fill(INF)
	lit = true
	_holes.clear()
	_release = INF
	_pivot = -1
	_time = 0.
	transform = Transform2D(0., CENTER)
	queue_redraw()


func strike(at: Vector2) -> String:
	if at.y > EYE and at.y < CENTER.y - HALF.y:
		for i in 2:
			if cuts[i] == INF and absf(at.x - CENTER.x - PIN[i].x) < 5.:
				cuts[i] = _time
				if _pivot < 0:
					_pivot = 1 - i
				else:
					_launch = transform
					var prior := _hinge(_time - .012)
					_velocity = (_launch.origin - prior.origin) / .012
					_turn = (_launch.get_rotation() - prior.get_rotation()) / .012
					_release = _time
				return "rope"
	var local := transform.affine_inverse() * at
	if not Rect2(-HALF, HALF * 2.).has_point(local):
		return ""
	_holes.append(local)
	queue_redraw()
	if not lit:
		return "metal"
	lit = false
	return "neon"


func _hinge(t: float) -> Transform2D:
	if _pivot < 0:
		return Transform2D(0., CENTER)
	var age := maxf(0., t - cuts[1 - _pivot])
	var pin: Vector2 = PIN[_pivot]
	var a := atan2(-pin.x, -pin.y)
	var angle := a * (1. - exp(-2. * age) * (cos(7.5 * age) + 2. / 7.5 * sin(7.5 * age)))
	return Transform2D(angle, CENTER + pin - pin.rotated(angle))


func present(t: float) -> void:
	_time = t
	if t < _release:
		transform = _hinge(t)
		return
	# The driver keeps inherited angular momentum. At first contact, the
	# lower corner sticks and the case tips onto its long edge.
	var age := t - _release
	var spin := 1. if _launch.get_rotation() >= 0. else -1.
	var contact := clampf(_launch.get_rotation() + _turn * .3, -1.2, 1.2)
	if absf(contact) < .05:
		contact = .05 * spin
	var corner := Vector2(signf(contact) * HALF.x, HALF.y)
	var h := FLOOR_Y - _launch.origin.y - corner.rotated(contact).y
	var flight := (sqrt(_velocity.y * _velocity.y + 2800. * h) - _velocity.y) / 1400.
	var dt := minf(age, flight)
	position = _launch.origin + _velocity * dt + Vector2.DOWN * 700. * dt * dt
	rotation = lerpf(_launch.get_rotation(), contact, dt / flight)
	if age >= flight:
		if lit:
			lit = false
			queue_redraw()
		var land := position + corner.rotated(contact)
		var elapsed := age - flight
		var tip := clampf(elapsed / .24, 0., 1.)
		rotation = lerpf(contact, signf(contact) * PI * .5, tip * tip)
		var bounce := maxf(0., elapsed - .24)
		position = land - corner.rotated(rotation)
		position.y -= absf(sin(bounce * 15.)) * 19. * exp(-9. * bounce)


func _paint_plane() -> void:
	box(INK, -24, -46, 48, 92)
	box("905447", -22, -44, 44, 88)
	var high := "ff9e36" if lit else "281d30"
	var low := "ffed8d" if lit else "705164"
	g(high, low, [-21, -42, 21, -42, 21, 42, -21, 42])
	if lit:
		glow(V(0, 0), 59, "ff971e69", 1.6)
		glow(V(1, 0), 32, "fff3b484", 1.8)
	box("ff8c4388", -19, -43, 1, 85)
	box("ffac463e", 16, -43, 4, 85)
	l("8b502b", [-19, -40, 19, -40], .83)
	l("8b502b", [-19, 40, 19, 40], .83)
	# 酒場. The two painted characters stay on the panel as it turns.
	for a in [
		[-15, -34, -9, -30],
		[-16, -25, -10, -22],
		[-16, -8, -9, -17],
		[-6, -34, 15, -34],
		[-6, -27, 14, -27],
		[-5, -27, -5, -7],
		[14, -28, 14, -7],
		[0, -34, 0, -22],
		[-.1, -22, -4, -17],
		[7, -34, 7, -20],
		[7, -20, 12, -20],
		[-4, -14, 13, -14],
		[-4, -8, 13, -8],
		[-12, 5, -12, 28],
		[-16, 14, -7, 14],
		[-17, 31, -7, 26],
		[-3, 6, -3, 17],
		[12, 6, 12, 17],
		[-3, 6, 12, 6],
		[-3, 11, 12, 11],
		[-3, 16, 12, 16],
		[-7, 20, 16, 20],
		[-2, 21, -8, 28],
		[-3, 25, 15, 25],
		[15, 24, 13, 35],
		[13, 35, 9, 34],
		[3, 25, -4, 34],
		[9, 26, 3, 35]
	]:
		# Ink tapers at the lifting end of each brushstroke.
		var from := V(a[0], a[1])
		var to := V(a[2], a[3])
		var edge := (to - from).orthogonal().normalized()
		var width := 1.15 if absf(edge.y) > .8 else 1.65
		var start := edge * width
		var tip := edge * width * .68
		var seat := (to - from).normalized()
		fill_shape(
			PackedVector2Array(
				[from - start, from + start - seat * .86, to + tip, to - tip + seat * .71]
			),
			Color(INK)
		)
	for point in _holes:
		dot("d5875c", point.x + .4, point.y + 1., 2.3)
		dot(INK, point.x, point.y, 2.1)
