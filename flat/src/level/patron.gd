extends "res://src/level/part.gd"
## Has a chair, a glass of tea and nowhere to be.
var glass: Node2D


func sit(_dt: float) -> void:
	facing = .30
	_seat()
	var u := fmod(t + 2.2, 9.7)
	var sip := smooth(1.6, 2.4, u) * (1. - smooth(3.4, 4.2, u))
	var talk := smooth(5.4, 6., u) * (1. - smooth(7.8, 8.4, u))
	# The glass sits on an open palm, by the shoulder.
	hand(LEFT, Vector3(12.6, 1.6 + .4 * sin(t * .9), -2.).lerp(Vector3(9.4, 7.6, -4.), sip), .2, -1.05 + .55 * sip, Hands.OPEN)
	hand(RIGHT, Vector3(12.4, -19.6, -1.).lerp(Vector3(20., -11. + 1.8 * sin(t * 4.2), -3.), talk), .35, .1 + .3 * talk, Hands.OPEN if talk > .4 else Hands.RELAX)
	who.act.head = Vector3(.10 * talk, -.16 * sip + .05 * sin(t * 4.2) * talk, 0.)
	who.act.chest = Vector3(0., -.06 - .05 * sip, 0.)


func _seat() -> void:
	who.act.hip = Vector3(0., -28.8, 0.)
	who.act.pelvis = Vector3(0., -.12, 0.)


func fright(_dt: float) -> void:
	facing = .55
	_seat()
	var j := smooth(0., .12, t) * (1. - smooth(1., 1.8, t))
	who.act.chest = Vector3(0., -.26, 0.) * j
	hand(LEFT, Vector3(15., -2., 4.), .8, .9, Hands.OPEN)
	hand(RIGHT, Vector3(10., 8., -4.), 1.2, .7, Hands.OPEN, lerpf(.6, 1., j))
	watch(level.last_shot, smooth(.4, .8, t))
	if t > 2.8:
		go(&"sit")
		t = 5.


func struck(_dt: float) -> void:
	facing = .42
	_seat()
	var jolt := smooth(0., .05, t) * (1. - smooth(.10, .55, t))
	var fold := smooth(.20, .95, t)
	var breath := sin(t * 3.3) * smooth(.9, 1.6, t)
	who.act.chest = Vector3(-.5 * jolt, -.34 * jolt + (.38 + .03 * breath) * fold, -.08 * fold)
	who.act.head = Vector3(-.3 * jolt, -.3 * jolt + (.46 + .02 * breath) * fold, 0.)
	hand(RIGHT, Vector3(13., -15., -3.).lerp(Vector3(8.5, -5., 14.), smooth(.06, .36, t)), .4, .6, Hands.OPEN if t < .3 else Hands.GRIP)
	hand(LEFT, Vector3(15., -4., 7.).lerp(Vector3(15., -20., 1.), smooth(.1, .55, t)), .2, .5, Hands.OPEN if t < .4 else Hands.RELAX)


func set_glass() -> void:
	if glass:
		glass.position = who.palm_at[LEFT] + Vector2(.5, -2.)
		glass.rotation = -.62 * smoothstep(3., 7.4, who.pose.hands[LEFT].y) if doing == &"sit" else 0.


func hear(at: Vector2, _kind: String) -> void:
	if at.distance_to(Vector2(260., 600.)) < 420.:
		go(&"fright")
