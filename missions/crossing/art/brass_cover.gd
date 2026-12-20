extends "res://src/ink.gd"
## One trajectory drives the metal, picking, a cast shadow and the wet echo.
## Repeated hits on the *moving metal* impart a new impulse from its actual pose.
const PROFILE = [-23,0,-23,-4,-17,-5,-10,-10,-4,-11,-2,-17,2,-17,4,-11,10,-10,17,-5,23,-4,23,0]
const GRAVITY := 1040.
var shape := pts(PROFILE)
var loose := false
var deck := 0.
var _side := 1.
var _origin := Vector2.ZERO
var _angle := 0.
var _lift := 0.
var _air := 0.
var _age := 0.
var _run := 0.
var _spin := 0.
var _first := false
var _echo := Node2D.new()


func _ready() -> void:
	_echo.draw.connect(_paint.bind(_echo))


func seat(jar: Node2D) -> void:
	loose = false
	transform = jar.transform * Transform2D(0., V(0., -82.))
	deck = jar.position.y + 5.
	_sync()


func hit(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(transform.affine_inverse() * at, shape)


func dislodge(at: Vector2) -> void:
	_origin = position
	_angle = rotation
	_side = 1. if at.x <= position.x else -1.
	_lift = 149. if loose else 211.
	_air = (_lift + sqrt(_lift * _lift + 2. * GRAVITY * maxf(0., deck - position.y))) / GRAVITY
	_run = _side * (171. if loose else 218.)
	_spin = _side * TAU - wrapf(_angle, -PI, PI)
	_age = 0.
	loose = true
	_first = false


func simulate(dt: float, _t: float) -> void:
	if not loose or _age >= _air + .52:
		return
	_age += dt
	var bounce := _age - _air
	var x := _run * minf(_age, _air)
	var y := _origin.y - _lift * _age + .5 * GRAVITY * _age * _age
	var turn := _angle + _spin * minf(_age / _air, 1.)
	if bounce >= 0.:
		# First contact is flat. A short skip and a smaller hop scrub off
		# momentum, then the wet rim skates to rest against the stone.
		var slide := minf(bounce, .52)
		x += _run * .66 * slide * (1. - slide / 1.04)
		var hop := bounce if bounce < .27 else minf(bounce - .27, .12)
		y = deck - .5 * GRAVITY * hop * ((.27 if bounce < .27 else .12) - hop)
		turn += _side * sin(slide * 35.) * .24 * (1. - slide / .52)
		if not _first:
			_first = true
			var edge := V(_origin.x + _run * _air - _side * 21., deck)
			get_parent().get_node("Rain").cover_skip(edge)
			get_parent().cue.emit("puddle", edge)
	# Keep the lowest vertex above the slab even when the disc is tilted.
	var low := 0.
	for vertex in shape:
		low = maxf(low, vertex.rotated(turn).y * scale.y)
	position = V(_origin.x + x, minf(y, deck - low))
	rotation = turn
	_sync()


func _sync() -> void:
	_echo.transform = Transform2D(Vector2.RIGHT, V(-.05,-.32), V(0.,deck)) * Transform2D(
		transform.x, transform.y, position - V(0.,deck))


func _draw() -> void:
	_paint(self)


func _paint(canvas: Node2D) -> void:
	canvas.draw_colored_polygon(shape, Color("5a2532"))
	canvas.draw_colored_polygon(pts([-23,-4,-17,-5,-10,-10,-4,-11,-2,-17,2,-17,4,-11,1,-11,-5,-6,-18,-4]), Color("e59246"))
	canvas.draw_colored_polygon(pts([-16,-5,-9,-10,-4,-11,-2,-17,0,-17,-2,-10,-7,-9]), Color("ffe1a0"))
	canvas.draw_colored_polygon(pts([0,-10,4,-11,10,-10,17,-5,9,-6]), Color("b45832"))
	canvas.draw_colored_polygon(pts([-23,-4,23,-4,23,-1,-23,-1]), Color("cb7233"))
	canvas.draw_colored_polygon(pts([-23,-4,20,-4,0,-3,-23,-2]), Color("ffe297"))
	for x in [-16.,-9.,9.,16.]:
		canvas.draw_line(V(x,-2.8),V(x,-1.),Color("752934"),1.)
	canvas.draw_colored_polygon(pts([-3,-3.5,0,-6,3,-3.5,0,-1]),Color("ffce70"))
	canvas.draw_line(V(-.8,-3.5),V(.8,-3.5),Color("1f3554"),1.5)
