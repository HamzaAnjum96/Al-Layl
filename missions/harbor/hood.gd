extends "res://src/ink.gd"
## The pierced brass canopy survives a broken lamp. Its point of contact,
## reflection and hit hull all use the same rotating lip in quay coordinates.
const GRAVITY := 1296.
const RING := Vector2(0., -21.)
const RADIUS := 7.3
const CONTACT_ANGLE := .32
var outline := pts([-33,4, -10,-12, -7,-16, 7,-16, 10,-12, 33,4, 29,9, -29,9])
var lamp
var at := Vector2.ZERO
var pose := Transform2D.IDENTITY
var _wet := false
var _size := 1.
var _origin := Vector2.ZERO
var _initial := 0.
var _velocity := Vector2.ZERO
var _impact := Vector2.ZERO
var _age := 0.
var _flight := 0.
var _arc := 0.
var _warm := 0.


func _init(fixture, rain: bool) -> void:
	lamp = fixture
	_size = lamp.scale.x
	_wet = rain
	hide()


func release() -> void:
	# A cut chain drops the whole lantern first. A direct hit separates the
	# metal immediately, with the swing's existing speed and orientation.
	if visible or not lamp.visible or not lamp.smashed:
		return
	show()
	at = lamp.at + V(0., -27. * _size).rotated(lamp.angle)
	var side := -1. if lamp.position.x > 1300. else 1.
	var velocity := V(lamp.speed.x + 82. * side, -43. + minf(155., lamp.speed.y))
	if lamp.rest:
		velocity.y = -148.
	_launch(lamp.angle, velocity)


func _launch(angle: float, velocity: Vector2) -> void:
	_age = 0.
	_origin = at
	_initial = angle
	_velocity = velocity
	var side := signf(velocity.x)
	# The far rim touches first, then the hood rocks onto its flat base.
	var target := CONTACT_ANGLE * side
	var rim := V(29. * side, 9.).rotated(target) * _size
	var height := maxf(0., lamp.floor_y - rim.y - at.y)
	_flight = (sqrt(velocity.y * velocity.y + 2. * GRAVITY * height) - velocity.y) / GRAVITY
	_arc = angle_difference(angle, target)
	if _flight > .45:
		_arc += side * TAU
	_impact = V(at.x + velocity.x * _flight + rim.x, lamp.floor_y)
	_move(0.)


func _support(angle: float) -> float:
	var y := RING.rotated(angle).y + RADIUS
	for vertex in outline:
		y = maxf(y, vertex.rotated(angle).y)
	return y * _size


func _move(t: float) -> void:
	var age := t - _flight
	var angle: float
	if age < 0.:
		angle = _initial + _arc * (t / _flight)
		at = _origin + _velocity * t + V(0., .5 * GRAVITY * t * t)
		at.y = minf(at.y, lamp.floor_y - _support(angle))
	else:
		# Two decreasing skips, losing lateral speed on the wet stones.
		var skid := minf(1., age / .48)
		var height := maxf(0., age * (.30 - age)) + maxf(0., (age - .30) * (.43 - age))
		angle = signf(_velocity.x) * CONTACT_ANGLE * cos(age * 22.) * (1. - skid) * (1. - skid)
		at.x = _origin.x + _velocity.x * (_flight + .19 * skid * (2. - skid))
		at.y = lamp.floor_y - _support(angle) - .5 * GRAVITY * height
	pose = Transform2D(angle, Vector2.ONE * _size, 0., at)
	queue_redraw()


func advance(dt: float) -> void:
	if not visible:
		release()
	elif _age < _flight + .56:
		_age += dt
		_move(_age)


func illuminate(field) -> void:
	if visible:
		var warm: float = field.sample(at).r
		if absf(warm - _warm) > .015:
			_warm = warm
			queue_redraw()


func strike(point: Vector2) -> bool:
	if not visible:
		return false
	var local := pose.affine_inverse() * point
	if not Geometry2D.is_point_in_polygon(local, outline) and absf(local.distance_to(RING) - 5.6) > 1.7:
		return false
	# A new hit sends the same piece away from the struck edge.
	_launch(pose.get_rotation(), V(-130. if point.x > at.x else 130., -195.))
	return true


func _draw() -> void:
	var foot := V(at.x, lamp.floor_y)
	var near := 1. - smoothstep(10., 110., foot.y - at.y)
	glow(foot, 53. * _size, Color(.04, .02, .16, .28 + .56 * near), .17)
	var shine := Color("aebbee").lerp(Color("ffd08a"), _warm)
	if _wet:
		var mirror := Transform2D(V(1.,0.), V(0.,-.32), V(0.,foot.y * 1.32))
		draw_set_transform_matrix(mirror * pose)
		fill_shape(outline, Color(.05, .04, .15, .23 + .36 * near))
		l(Color(shine, .41), [-26,4, 13,4], 2.4)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		_splash(_age - _flight, shine)
	draw_set_transform_matrix(pose)
	var heat := 1. - smoothstep(0., .31, _age)
	var rim := shine.lerp(Color("ffac48"), heat)
	draw_arc(RING, 5.65, -PI, PI, 18, Color("13102a"), 3.3, true)
	draw_arc(RING, 5.4, -PI, PI, 18, rim.darkened(.23), 1.7, true)
	fill_shape(outline, Color("15102c"))
	g(Color("87445a").lerp(Color("b56138"), _warm), "322445", [-32,4,-7,-15,6,-15,31,4], 0)
	p("241733", [-27,3,-4,-14,5,-14,16,4])
	p(rim, [-32,4,-7,-15,2,-15,-8,-11,-22,0])
	p(rim.darkened(.31), [7,-11,28,3,22,3])
	p(rim, [-13,3,-4,-10,-9,3])
	for i in [-1,0,1]:
		var x: float = i * 4.6
		p(rim,[x,-5+absf(i)*2.,x+1.55,-1,x,1,x-1.55,-1])
	l(rim, [-8,-15,7,-15], 1.8)
	g(rim, "893842", [-32,4,32,4,30,6,-31,7], 0)
	p("483149", [6,7,30,6,28,8,15,9])


func _splash(age: float, tint: Color) -> void:
	if age < 0. or age > .54:
		return
	var u := age / .54
	draw_set_transform(_impact, 0., V(1.,.21))
	draw_arc(Vector2.ZERO, 4.+38.*u, .2, 2.7, 17, Color(tint, .68*(1.-u)), 2.6, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 9:
		var rise := (102. + 18.*(i%4)) - age * 502.
		if rise <= 0.:
			continue
		var wind := (1. if i%2 else -1.) * (37. + 13.*i)
		var tip := _impact + V(wind,-rise) * age
		draw_line(tip, tip - V(wind, 502.*age-rise)*.025, Color(tint,.85), 1.32, true)
