extends "res://src/level/part.gd"
## Pours coffee, all night, from a height.
const CUP := Vector2(352., 647.)

var pot: Node2D
var stream: Node2D
var tip := 0.
var spilt := false


func serve(_dt: float) -> void:
	facing = PI - .22
	var u := fmod(t + 1.6, 10.6)
	# Bend, pour, lift away, straighten.
	var bend := smooth(.3, 1.3, u) * (1. - smooth(7.0, 8.1, u))
	var pour := smooth(1.5, 2.0, u) * (1. - smooth(5.6, 6.0, u))
	_bend(bend)
	var high := smooth(2.2, 4.4, u) * (1. - smooth(5.2, 5.9, u))
	hand(LEFT, Vector3(15., -19., 2.).lerp(Vector3(20.5, -14. + 5. * high, 1.), bend), .5, -.1, Hands.GRIP)
	# The other hand rests on the small of the back.
	hand(RIGHT, Vector3(-5., -21., 1.).lerp(Vector3(-17., -13., -2.), bend), .5, -.6, Hands.GRIP)
	var a := smooth(8.2, 8.7, u) * (1. - smooth(9.7, 10.3, u))
	who.act.head = Vector3(.5 * a, .30 * bend - .05 * a, 0.)
	tip = pour


func _bend(k: float) -> void:
	who.act.hip = Vector3(-5.5, -2.5, 0.) * k
	who.act.pelvis = Vector3(0., .30, 0.) * k
	who.act.chest = Vector3(0., .92, 0.) * k


func fright(_dt: float) -> void:
	tip = 0.
	facing = PI - .6
	var j := smooth(0., .12, t) * (1. - smooth(.9, 1.7, t))
	who.act.hip = Vector3(-4., -6., 0.) * j
	who.act.chest = Vector3(0., -.12, 0.) * j
	hand(LEFT, Vector3(14., -12., 5.), .8, .2, Hands.GRIP if pot else Hands.OPEN)
	hand(RIGHT, Vector3(9., 8., -4.), 1.1, .7, Hands.OPEN, j)
	watch(level.last_shot, smooth(.5, .9, t))
	if t > 2.6:
		go(&"serve" if pot else &"idle")
		t = 6.6


## Nothing left to pour.
func idle(_dt: float) -> void:
	facing = PI - .4
	tip = 0.
	hand(LEFT, Vector3(1., -20., 7.), 1.1, -.7, Hands.GRIP)
	hand(RIGHT, Vector3(1., -20., -7.), 1.1, -.7, Hands.GRIP)
	who.act.head = Vector3(0., .3 * smooth(.2, .8, t), 0.)


## The pot hangs from the fist by its handle, and the coffee from the pot.
func set_pot() -> void:
	if pot:
		pot.position = who.palm_at[LEFT] + Vector2(1., 1.)
		pot.rotation = lerpf(.03, -.62, tip)
	var on := pot != null and tip > .55
	stream.visible = on
	if on:
		var spout := pot.transform * Vector2(-46., 6.5)
		var cup := CUP + Vector2(0., -1.)
		var mid := Vector2(lerpf(spout.x, cup.x, .55), lerpf(spout.y, cup.y, .32))
		stream.lay(PackedVector2Array([spout, spout.lerp(mid, .5) + Vector2(-1.2, -.8), mid, mid.lerp(cup, .5) + Vector2(-.4, 0.), cup]))


func hear(at: Vector2, _kind: String) -> void:
	if at.distance_to(Vector2(300., 580.)) < 420.:
		go(&"fright")
