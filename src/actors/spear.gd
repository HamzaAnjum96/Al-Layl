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

func reset() -> void:
	released = false
	_plant = INF
	age = 0.
	_kick = 0.

func held_by(actor) -> void:
	var hand: Vector2 = actor.hand_point()
	floor_y = actor.position.y+1.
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
	return local.distance_to(Geometry2D.get_closest_point_to_segment(local,Vector2.ZERO,TIP)) < 6.5

func strike(at: Vector2) -> void:
	if not released:
		drop()
		return
	# When the shaft is already down a fresh hit skips it away from
	# the impact, pivoting its nearer end up off the paving.
	_base = position
	_kick_time = age
	_kick = .34
	_kick_x = signf(position.x + 105. - at.x)*23.

func drop() -> void:
	if released: return
	initial = rotation
	_base = position
	released = true

func tick(delta: float) -> void:
	if not released: return
	age += delta
	if _kick == 0. and position.y < floor_y:
		# A release mid-step must land before the long shaft tips over.
		position.y = minf(floor_y,_base.y+790.*age*age)
	var t := minf(1.,age/.49)
	var bounce := minf(.51,maxf(0.,age-.49))
	rotation = lerpf(initial,1.594,t*t) - absf(sin(bounce*PI*4.))*.12*exp(-bounce*6.)
	if _kick > 0.:
		var u := minf(1.,(age-_kick_time)/_kick)
		var lift := 4.*u*(1.-u)
		position = _base + Vector2(_kick_x*u*(2.-u),-14.*lift)
		rotation -= lift*.058
		if u >= 1.: _kick = 0.

func _draw() -> void:
	box("100f2a",-2.3,-199.,4.6,200.)
	box("5b5184",-.25,-196.,1.,189.)
	p("24244b",[-7,-196,0,-222,7,-196,0,-186])
	p("a29bd2",[-7,-196,0,-222,-1,-196,0,-186])
	box("ecac64",-4.,-191.,8.,4.)
	box("f8db94",-3.,-184.,6.,1.5)
	box("dc8c43",-3.,-9.,6.,7.)
