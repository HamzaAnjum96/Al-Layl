extends "res://src/level/part.gd"
## In along the rampart, over the letter, and away the same way.
const MARK := 1058.
const DRAW := .62

var letter: Node2D
var shaken := 0.


func offstage(_dt: float) -> void:
	facing = .24
	if level.clock > level.ENTER:
		go(&"come")


func come(_dt: float) -> void:
	towards(MARK)
	# One hand stays over the coat's inside pocket.
	hand(RIGHT, Vector3(9.5, -14.5, 5.5), .5, 1.0, Hands.PALM, .85)
	var x := place()
	var pace := 82.
	# A glance back over the shoulder without breaking step.
	var back := smooth(300., 380., x) * (1. - smooth(540., 640., x))
	pace -= 16. * back
	who.act.chest = Vector3(.42 * back, 0., 0.)
	who.act.head = Vector3(1.42 * back, .04, 0.)
	if walk_to(MARK, pace):
		go(&"greet")


func greet(_dt: float) -> void:
	facing = .30
	watch(Vector2(1214., 150.))
	var nod := smooth(.25, .5, t) * (1. - smooth(.6, .95, t))
	who.act.head.y += .34 * nod
	who.act.chest.y = .10 * nod
	hand(RIGHT, Vector3(9.5, -14.5, 5.5), .5, 1.0, Hands.PALM, .85)
	if t > 1.05:
		go(&"check")


## Nobody behind.
func check(_dt: float) -> void:
	facing = .34
	var back := smooth(0., .32, t) * (1. - smooth(.85, 1.2, t))
	who.act.chest = Vector3(.55 * back, 0., 0.)
	who.act.head = Vector3(1.75 * back, -.05, 0.)
	hand(RIGHT, Vector3(9.5, -14.5, 5.5), .5, 1.0, Hands.PALM, .85)
	if t > 1.15:
		go(&"draw")


func draw(_dt: float) -> void:
	facing = .30
	_akimbo(smooth(.1, .5, t))
	watch(Vector2(1160., 190.), .8)
	# Into the coat and out again.
	var out := smooth(DRAW, DRAW + .35, t)
	hand(LEFT, Vector3(5., -13., -6.).lerp(Vector3(16.5, -14.5, -1.), out), .15, 0., Hands.PINCH)
	who.act.chest = Vector3(-.12, .04, 0.)
	if t > DRAW and letter == null and who.held[LEFT] == null:
		letter = level.letter
		who.carry(LEFT, letter)
		letter.visible = true
		level.publish("letter.out")
	if t > DRAW + .45:
		go(&"offer")


func offer(_dt: float) -> void:
	_hold_out()
	if level.buyer.has_hold and level.buyer.t > 1.45:
		go(&"give")


func give(_dt: float) -> void:
	facing = .30
	_akimbo(1. - smooth(.5, .9, t))
	watch(Vector2(1214., 160.), .9)
	var back := smooth(.05, .5, t)
	hand(LEFT, Vector3(23., -13.5, 0.).lerp(Vector3(4., -24., 1.), back), .05, .1, Hands.OPEN if t < .3 else Hands.RELAX, 1. - smooth(.45, .9, t))
	if letter:
		letter = null
		level.pass_letter()
	var nod := smooth(.8, 1., t) * (1. - smooth(1.1, 1.35, t))
	who.act.head.y += .26 * nod
	if t > 1.4:
		go(&"leave")


func leave(_dt: float) -> void:
	towards(-420.)
	walk_to(-420., 84.)


## The letter's in pieces, or the light's gone. Run.
func bolt(_dt: float) -> void:
	if t < .34:
		facing = .9
		var j := 1. - smooth(.18, .34, t)
		who.act.hip = Vector3(-3., -5., 0.) * j
		who.act.chest = Vector3(0., -.18, 0.) * j
		hand(LEFT, Vector3(8., -2., 6.), .6, .5, Hands.OPEN)
		hand(RIGHT, Vector3(8., -3., -6.), .6, .5, Hands.OPEN)
		return
	facing = PI - .16
	if t > .5:
		who.gait.haste = 1.
		walk_to(-520., 168.)
	if letter and t > .5:
		letter.visible = false


## A noise somewhere else in town: wait and see.
func freeze(_dt: float) -> void:
	if t < .1:
		facing = who.gait.yaw
	var j := smooth(0., .12, t) * (1. - smooth(.5, .9, t))
	who.act.hip = Vector3(-1.4, -4.5, 0.) * j
	who.act.chest = Vector3(0., .12, 0.) * j
	watch(level.noise, .9)
	hand(RIGHT, Vector3(9.5, -14.5, 5.5), .5, 1.0, Hands.PALM, .85)
	if t > 1.25:
		go(&"come")


func _hold_out() -> void:
	facing = .30
	_akimbo(1.)
	watch(level.buyer.who.on_stage(level.buyer.who.skull), .9)
	who.act.head.y -= .05
	who.act.pelvis = Vector3(0., .04, 0.)
	who.act.chest = Vector3(-.16, .15, 0.)
	# Held close, then put into their hand once it's there to take it.
	var give_ := smooth(.45, .95, t) if doing == &"offer" else 1.
	hand(LEFT, Vector3(16.5, -14.5, 0.).lerp(Vector3(23., -13.5, 0.), give_), .05, .12, Hands.PINCH)
	who.act.poles[LEFT] = Vector3(-.5, -1., 0.).normalized() * (1. - give_)


func _akimbo(share: float) -> void:
	akimbo(RIGHT, share, Hands.HIDDEN)


func hear(at: Vector2, kind: String) -> void:
	if doing in [&"offstage", &"bolt", &"leave", &"give"]:
		if doing == &"leave":
			go(&"bolt")
			t = .5
		return
	var near := at.distance_to(Vector2(1180., 200.)) < 330. or kind in ["lamp", "rope", "letter"]
	if near or not doing in [&"come", &"freeze"]:
		go(&"bolt")
	elif doing == &"come":
		go(&"freeze")
