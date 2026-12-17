@tool
extends "res://src/ink.gd"
## The guard's staff pivots about its butt. Impact and art use the same
## transform, including while the guard is patrolling.
const TIP := Vector2(0,-218)
var released := false
var age := 0.
var initial := 0.

func reset() -> void:
	released = false
	age = 0.

func held_by(actor) -> void:
	var hand: Vector2 = actor.hand_point()
	rotation = .065 * actor.direction
	position = Vector2(hand.x - (actor.position.y-hand.y)*tan(rotation),actor.position.y+1.)

func hit(at: Vector2) -> bool:
	if released: return false
	var local := transform.affine_inverse()*at
	return local.distance_to(Geometry2D.get_closest_point_to_segment(local,Vector2.ZERO,TIP)) < 6.5

func drop() -> void:
	if released: return
	initial = rotation
	released = true

func tick(delta: float) -> void:
	if not released: return
	age += delta
	var t := minf(1.,age/.49)
	var bounce := minf(.51,maxf(0.,age-.49))
	rotation = lerpf(initial,1.594,t*t) - absf(sin(bounce*PI*4.))*.12*exp(-bounce*6.)

func _draw() -> void:
	box("100f2a",-2.3,-199.,4.6,200.)
	box("5b5184",-.25,-196.,1.,189.)
	p("24244b",[-7,-196,0,-222,7,-196,0,-186])
	p("a29bd2",[-7,-196,0,-222,-1,-196,0,-186])
	box("ecac64",-4.,-191.,8.,4.)
	box("f8db94",-3.,-184.,6.,1.5)
	box("dc8c43",-3.,-9.,6.,7.)
