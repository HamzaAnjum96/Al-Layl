@tool
extends "res://src/ink.gd"
## The guard's staff pivots about its butt. Impact and art use the same
## transform, including while the guard is patrolling.
const TIP := Vector2(0,-218)
var floor_y := 0.
var released := false
var age := 0.
var initial := 0.
var _kick := 0.
var _kick_time := 0.
var _kick_x := 0.
var _base := Vector2.ZERO
var _plant := INF
var _side := 1.
var _impulse := 0.
var _skip_base := Vector2.ZERO
var _skip_angle := 0.
# The wider blade contacts the stones before the shaft is horizontal.
const REST := PI * .5 - .029

func reset() -> void:
	released = false
	_impulse = 0.
	_kick_time = 0.
	_plant = INF
	age = 0.
	_kick = 0.

func held_by(actor) -> void:
	var hand: Vector2 = actor.hand_point()
	floor_y = actor.position.y+1.
	_side = -1. if hand.x < actor.position.x else 1.
	# The guard must carry the butt across his toes during a pivot.
	var lift: float = actor.rig._stance.staff_lift + 16.*(1.-actor.direction*actor.direction)
	var base_y: float = floor_y-lift*actor.scale.y
	var x := hand.x - (base_y-hand.y)*tan(.065*actor.direction)
	# The guard shifts weight while stopping. Rock about the planted
	# point rather than pulling it along the stones with the wrist.
	if lift > 2.:
		_plant = INF
	elif lift < .001 and _plant == INF:
		_plant = x
	if _plant != INF:
		x = lerpf(_plant,x,smoothstep(0.,2.,lift))
	position = Vector2(x,base_y)
	rotation = atan2(hand.x-x,base_y-hand.y)

func hit(at: Vector2) -> bool:
	var local := transform.affine_inverse()*at
	var radius := 7.1 if local.y < -186. else 6.5
	return local.distance_to(Geometry2D.get_closest_point_to_segment(local,Vector2.ZERO,TIP)) < radius

func strike(at: Vector2) -> void:
	if not released:
		# A high strike lifts the ferrule and sends the blade out
		# faster. A low strike skids the butt farther on the stones.
		_impulse = .47 + .53 * clampf(position.distance_to(at) / TIP.length(),0.,1.)
		drop()
		return
	# A follow-up on the grounded staff skips it away from the hit.
	# Sample its current pose so even a strike mid-hop is continuous.
	if age < _landing_time(): return
	_skip_base = position
	_skip_angle = rotation
	_kick_time = age
	_kick = .34
	_kick_x = signf(position.x + _side*105. - at.x)*23.

func drop() -> void:
	if released: return
	initial = rotation
	_base = position
	released = true

func _landing_time() -> float:
	return .49 - .178 * _impulse

func tick(delta: float) -> void:
	if not released: return
	age += delta
	if _kick > 0.:
		var u := minf(1.,(age-_kick_time)/_kick)
		var lift := 4.*u*(1.-u)
		position.x = _skip_base.x + _kick_x*u*(2.-u)
		position.y = lerpf(_skip_base.y,floor_y,u)-14.*lift
		rotation = lerpf(_skip_angle, _side*REST,u) - _side*lift*.058
		if u >= 1.: _kick = 0.
		return

	# Once the second hop lands it owns the final pose. Do not
	# reapply the residual bounce from the initial fall.
	if _kick_time > 0.: return
	var landing := _landing_time()
	var t := minf(1.,age/landing)
	var bounce := maxf(0.,age-landing)
	# A simple release loses its balance gradually. A shot imparts
	# angular velocity immediately. Both fall away from the guard.
	var turn := lerpf(t*t, t*(1.21-.21*t), _impulse)
	var skip := minf(1.,age/.236)
	var slide := (56.-24.*_impulse) if _impulse > 0. else 0.
	position.x = _base.x + _side*slide*t*(2.-t)
	position.y = minf(floor_y,_base.y+790.*age*age) - 46.*_impulse*skip*(1.-skip)
	var spring := absf(sin(bounce*PI*4.5))*(.12+.083*_impulse)*exp(-bounce*6.)
	rotation = lerpf(initial,_side*REST,turn) - _side*spring

func _draw() -> void:
	box("100f2a",-2.3,-199.,4.6,200.)
	box("5b5184",-.25,-196.,1.,189.)
	p("191836",[-7,-196,0,-222,7,-196,0,-186])
	p("7181bb",[-7,-196,0,-222,-1,-196,0,-186])
	p("dcd8ff",[-7,-196,0,-222,-4,-196])
	p("42426f",[0,-222,5,-196,0,-200])
	p("f2bb6b",[-4,-196,0,-201,4,-196,0,-191])
	p("502a47",[-2,-196,0,-199,2,-196,0,-193])
	box("a65636",-4.,-191.,8.,6.)
	box("ffdb94",-4.,-191.,8.,2.)
	box("f8db94",-3.,-183.,6.,1.5)
	for y in [-172.,-168.,-39.,-35.]:
		box("de9855",-2.6,y,5.2,1.4)
	box("9e542b",-3.,-11.,6.,10.)
	box("ffd894",-3.,-11.,6.,2.)
	box("e29849",-2.4,-8.,1.8,7.)
