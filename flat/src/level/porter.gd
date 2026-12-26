extends "res://src/level/part.gd"
## Shoves a crate across the yard, a few steps at a time.
const GAP := 66.
const HEAVES := 3
const FAR := 658.

var crate: Node2D
var leg := 0
var heaves := 0


## Leans into it, heaves it a hand's breadth, gets his breath, heaves again.
func shove(_dt: float) -> void:
	facing = .16
	var on := smooth(.0, .6, t)
	var u := fmod(maxf(0., t - .7), 2.3)
	var push := smooth(.0, .35, u) * (1. - smooth(.95, 1.35, u)) * float(t > .7)
	_brace(on, push)
	if t < .7:
		return
	var there := place() > FAR
	if push > .3 and not there:
		who.gait.pace = 25.
	crate.position.x = maxf(crate.position.x, place() + GAP)
	if t > .7 + 2.3 * HEAVES - .5:
		leg += 1
		go(&"rest")


func rest(_dt: float) -> void:
	facing = .75
	var off := smooth(.0, .5, t)
	if off < 1.:
		_brace(1. - off, 0.)
	# Hands to the back, then the brow.
	var a := smooth(.5, .9, t) * (1. - smooth(1.5, 1.8, t))
	var b := smooth(1.7, 2.1, t) * (1. - smooth(2.9, 3.3, t))
	if t > .5:
		hand(LEFT, Vector3(-3.5, -20., 6.), 1.1, -.6, Hands.GRIP, a)
		who.act.chest = Vector3(0., -.13 * a, 0.)
		hand(RIGHT, Vector3(9., 9.5, 3.5).lerp(Vector3(7., 10.5, 7.), sin(t * 5.) * .5 + .5), .9, .9, Hands.PALM, b)
		who.act.head = Vector3(0., .22 * b, 0.)
	if t > 3.5:
		go(&"shove" if place() < FAR - 6. else &"lean")


## Done for now: an elbow on the lid and an eye on the yard.
func lean(_dt: float) -> void:
	facing = 1.05
	who.gait.stagger = 2.6
	who.gait.trail = 0.
	var on := smooth(.2, .9, t)
	var top: Vector2 = crate.position + Vector2(10., -106.)
	pin(LEFT, top + Vector2(8., -4.), 6., on)
	hand(LEFT, Vector3(16., -12., 8.), .7, .9, Hands.PALM)
	who.act.hip = Vector3(0., -.6, 2.6) * on
	who.act.chest = Vector3(0., .05, .10) * on
	var u := fmod(t, 9.)
	var a := smooth(2., 2.6, u) * (1. - smooth(4., 4.6, u))
	var b := smooth(5.4, 6., u) * (1. - smooth(7.6, 8.2, u))
	who.act.head = Vector3(.7 * a - .75 * b, .03 - .12 * a, 0.)
	hand(RIGHT, Vector3(0., -20., -7.), 1.1, -.7, Hands.GRIP, on)


func fright(_dt: float) -> void:
	facing = 1.3
	var j := smooth(0., .1, t) * (1. - smooth(.7, 1.3, t))
	who.act.hip = Vector3(-3., -11., 0.) * j
	who.act.chest = Vector3(0., .35, 0.) * j
	hand(LEFT, Vector3(9., 11., 5.), 1.2, .6, Hands.PALM, j)
	hand(RIGHT, Vector3(9., 10., -5.), 1.2, .6, Hands.PALM, j)
	watch(level.last_shot, smooth(.7, 1.1, t))
	if t > 2.4:
		go(&"rest" if place() < FAR - 6. else &"lean")
		t = 3.2 if doing == &"rest" else 0.


## Both hands on the lid, weight far forward, one leg stretched out behind.
func _brace(on: float, push: float) -> void:
	var g := who.gait
	g.stagger = lerpf(2.6, -12.5, on)
	g.trail = lerpf(0., 9., on)
	g.brace = on
	var top: Vector2 = crate.position + Vector2(0., -104.)
	pin(RIGHT, top + Vector2(3., -5.), 7., on)
	pin(LEFT, top + Vector2(27., -9.), -4., on)
	hand(LEFT, Vector3(20., -14., 3.), .1, .9, Hands.PALM, on)
	hand(RIGHT, Vector3(18., -16., -3.), .1, .9, Hands.PALM, on)
	who.act.hip = Vector3(-5.5 + 2.4 * push, -9. - 1.6 * push, 0.) * on
	who.act.pelvis = Vector3(0., .55 + .05 * push, 0.) * on
	who.act.chest = Vector3(0., .90 + .08 * push, 0.) * on
	who.act.head = Vector3(0., -.28 + .24 * push, 0.) * on


func hear(at: Vector2, kind: String) -> void:
	if doing != &"fright" and (kind in ["crash", "gate", "lamp", "rope"] or at.distance_to(Vector2(place(), 620.)) < 420.):
		go(&"fright")
