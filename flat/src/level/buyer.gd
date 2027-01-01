extends "res://src/level/part.gd"
## Early, bored and careful. Takes the letter, reads the seal, and strolls out
## by the gate as if nothing had happened.
const MARK := 1230.
const DOOR := 1600.

var letter: Node2D
var has_hold := false
var pocketed := false
var groping := false
var _shaking := false


func wait(_dt: float) -> void:
	facing = 2.05
	_pocket(LEFT)
	var c: float = level.courier.place()
	if c > 420.:
		facing = 2.05 + .5 * smooth(420., 900., c)
		watch(level.courier.who.on_stage(level.courier.who.skull), .95)
		hand(RIGHT, Vector3(1., -24., 3.), .3, .2, Hands.RELAX, .5)
	else:
		_kill_time()
	if level.courier.doing == &"greet":
		go(&"greet")


## Looks out over the yard, then at a watch.
func _kill_time() -> void:
	var u := fmod(level.clock, 7.6)
	var look := smooth(1.4, 1.9, u) * (1. - smooth(3.3, 3.8, u))
	var out := smooth(4.6, 5.2, u) * (1. - smooth(6.8, 7.4, u))
	who.act.head = Vector3(.25 * look - .75 * out, .46 * look, 0.)
	who.act.chest.y = .06 * look
	# The wrist comes up across the chest and the sleeve slides back off it.
	hand(RIGHT, Vector3(1., -25., 2.).lerp(Vector3(14.5, -6.5, 10.5), look), .35 * (1. - look), .1 - .35 * look, Hands.RELAX, maxf(look, .5))
	who.act.poles[RIGHT] = Vector3(-.15, -1., -.75).normalized() * look


func greet(_dt: float) -> void:
	facing = 2.62
	watch(level.courier.who.on_stage(level.courier.who.skull))
	_pocket(LEFT)
	var nod := smooth(.45, .7, t) * (1. - smooth(.8, 1.1, t))
	who.act.head.y += .3 * nod
	# The hand comes out before the letter does.
	var out := smooth(2.0, 2.6, t)
	hand(RIGHT, Vector3(1., -25., -2.).lerp(Vector3(13.5, -14.6, 0.), out), .1, .06 * out, Hands.OPEN if t > 2.2 else Hands.RELAX, lerpf(.5, 1., out))
	who.act.poles[RIGHT] = Vector3(-1., -.2, 0.) * out
	if level.courier.doing == &"offer" and level.courier.t > .42:
		go(&"take")


func take(_dt: float) -> void:
	facing = 2.62
	_pocket(LEFT)
	watch(level.courier.who.on_stage(level.courier.who.skull), .9)
	hand(RIGHT, Vector3(22., -13., 0.), .1, 0., Hands.PINCH)
	var l: Node2D = level.letter
	if letter == null:
		# Their end of it.
		var end: Vector2 = l.to_global(Vector2(level.Wares.LETTER.x - 2.5, 1.))
		pin(RIGHT, end + Vector2(5.4 * who.size, -.5), 0., smooth(0., .34, t))
		if t > .44 and not has_hold:
			has_hold = true
			t = .36
			level.publish("both")


func inspect(_dt: float) -> void:
	facing = 2.45
	_pocket(LEFT)
	var up := smooth(0., .5, t)
	var tilt := smooth(.7, 1., t) * (1. - smooth(1.4, 1.7, t))
	hand(RIGHT, Vector3(22., -13., 0.).lerp(Vector3(15., -8.5, 3.), up), .5 * up, .35 * up + .35 * tilt, Hands.PINCH)
	who.act.head = Vector3(.12, .34 * up, 0.)
	who.act.chest = Vector3(-.1, .05 * up, 0.)
	if t > 1.9:
		go(&"pocket")


func pocket(_dt: float) -> void:
	facing = 2.2
	_pocket(LEFT)
	var inn := smooth(0., .42, t)
	hand(RIGHT, Vector3(15., -8.5, 3.).lerp(Vector3(5.5, -12., 7.), inn), .8, .9, Hands.PINCH, 1. - smooth(.75, 1.1, t))
	who.act.head = Vector3(-.1, .2 * (1. - inn), 0.)
	if t > .45 and letter:
		who.carry(RIGHT, null)
		letter = null
		pocketed = true
		level.publish("pocketed")
	if t > 1.1:
		go(&"linger")


## One look round, and a tug at each cuff.
func linger(_dt: float) -> void:
	facing = 1.7
	var tug := smooth(.1, .4, t) * (1. - smooth(1.2, 1.5, t))
	var pull := sin(clampf((t - .5) / .5, 0., 1.) * PI) * 2.
	hand(RIGHT, Vector3(12., -14., 4.), .5, .1, Hands.RELAX, tug)
	hand(LEFT, Vector3(13. - pull, -14.5, -5.), .7, .2, Hands.PINCH, tug)
	var u := smooth(1.1, 1.5, t)
	who.act.head = Vector3(lerpf(.7, -.9, u), .1 * tug, 0.)
	if t > 1.75:
		go(&"stroll")


func stroll(_dt: float) -> void:
	towards(DOOR, .30)
	_pocket(RIGHT, smooth(.15, .7, t))
	walk_to(DOOR, 50.)
	if level.gate.shut and place() < 1524.:
		go(&"start")


## Frightened off with nothing in hand.
func hurry(_dt: float) -> void:
	if t < .75:
		_flinch(1. - smooth(.45, .75, t))
		facing = 2.3
		return
	towards(DOOR, .2)
	who.gait.haste = .7
	walk_to(DOOR, 128.)
	if level.gate.shut and place() < 1524.:
		go(&"start")


## The gate's come down. Try it anyway.
func start(_dt: float) -> void:
	_flinch(1. - smooth(.3, .6, t))
	facing = .5
	watch(Vector2(1530., 220.), 1.)
	if t > .7:
		go(&"try_gate")


func try_gate(_dt: float) -> void:
	towards(1494., .18)
	who.gait.haste = .35
	if walk_to(1484., 92.) or place() > 1478.:
		go(&"rattle")


func rattle(_dt: float) -> void:
	facing = .16
	var on := smooth(.05, .3, t)
	var shake := sin(t * 27.) * smooth(.4, .55, t) * (1. - smooth(1.5, 1.7, t)) + sin(t * 24.) * smooth(2.7, 2.8, t) * (1. - smooth(3.5, 3.7, t))
	# One fist at his own height, one at his belt.
	pin(LEFT, Vector2(1506. + shake * 2.2, 152.), -3., on)
	pin(RIGHT, Vector2(1504. + shake * 2.2, 194.), 3., on)
	hand(LEFT, Vector3(14., 4., 0.), .4, .5, Hands.GRIP)
	hand(RIGHT, Vector3(14., -8., 0.), .4, .5, Hands.GRIP)
	who.act.hip = Vector3(shake * .7 - 1.5, -2., 0.)
	who.act.chest = Vector3(0., .14 + shake * .05, 0.)
	level.gate.shake = shake
	who.act.head = Vector3(.0, .1 * smooth(1.8, 2.2, t), 0.)
	if absf(shake) > .3 and not _shaking:
		level.cue.emit("rattle", Vector2(1503., 190.))
	_shaking = absf(shake) > .02
	# It only counts with the letter on him.
	if t > .75 and level.gate.shut and pocketed:
		level.publish("trapped")
	if t > 4.2:
		t = .4
	# There's a guard behind him now.
	if level.guard.up:
		level.gate.shake = 0.
		go(&"caught")


## It went to pieces in front of him. He looks at his hand, then at the floor.
func dismay(_dt: float) -> void:
	facing = 2.35
	var j := smooth(0., .06, t) * (1. - smooth(.28, .75, t))
	who.act.hip = Vector3(-4., -6., 0.) * j
	who.act.chest = Vector3(0., -.24 * j + .10 * smooth(.8, 1.3, t), 0.)
	var up := smooth(.35, .7, t)
	var shrug := smooth(1.15, 1.45, t) * (1. - smooth(1.9, 2.2, t))
	hand(RIGHT, Vector3(17., -4., -8.).lerp(Vector3(15., -10. + 5. * shrug, -9.), up), .5 + .3 * shrug, .5 * up, Hands.OPEN)
	hand(LEFT, Vector3(13., 6., 9.).lerp(Vector3(14., -11. + 5. * shrug, 11.), up), .7 + .3 * shrug, .5 * up, Hands.OPEN)
	who.act.head = Vector3(.10, -.12 * j + .34 * smooth(.4, .75, t) - .30 * shrug, .06 * shrug)
	if t > 2.25:
		go(&"rue" if level.facts.get("burnt", false) else &"gather")


## Nothing left to pick up. Both hands on the head, and down at the ashes.
func rue(_dt: float) -> void:
	facing = 1.95
	var up := smooth(0., .5, t)
	hand(RIGHT, Vector3(15., -10., -9.).lerp(Vector3(2.5, 13.6, 5.0), up), 0., -.45 * up, Hands.PALM)
	hand(LEFT, Vector3(14., -11., 11.).lerp(Vector3(2.5, 12.8, -6.6), up), 0., .45 * up, Hands.PALM)
	who.act.poles[RIGHT] = Vector3(.1, .25, -1.).normalized() * up
	who.act.poles[LEFT] = Vector3(.1, .25, 1.).normalized() * up
	who.act.head = Vector3(.30 + .14 * sin(t * 2.2) * smooth(.8, 1.2, t), .36 * up, 0.)
	who.act.chest = Vector3(0., .08 * up, 0.)


## Down on one knee after the pieces. Two of them might fit.
func gather(_dt: float) -> void:
	facing = 2.55
	var g := who.gait
	g.rear = 1.
	g.kneel = 1.
	var fold := smooth(0., .72, t)
	who.act.hip = Vector3(0., -26. * fold, 0.)
	var u := fmod(maxf(0., t - .7), 4.4)
	var reach := smooth(0., .5, u) * (1. - smooth(.8, 1.35, u))
	var show := smooth(.8, 1.4, u) * (1. - smooth(3.0, 3.4, u)) * float(t > .7)
	var turn := sin(u * 5.) * smooth(1.5, 1.8, u) * (1. - smooth(2.5, 2.9, u))
	who.act.chest = Vector3(0., (.24 + .55 * reach + .12 * show) * fold, 0.)
	who.act.head = Vector3(.12 * turn, (.30 + .10 * reach + .06 * show) * fold, .05 * turn)
	hand(RIGHT, Vector3(13., -17., -4.).lerp(Vector3(19., -33., -2.), reach).lerp(Vector3(16., -8.5, 3.), show), .35 + .3 * show, .25 * show + .4 * turn, Hands.PINCH)
	hand(LEFT, Vector3(8., -26., 0.), .2, .4, Hands.RELAX)
	pin(LEFT, who.on_stage(who.knee[LEFT if g.rear < 0. else RIGHT] + Vector3(0., 3.2, 0.)), 2., .9 * smooth(.6, 1., t))
	var holding := u > .62 and u < 3.2 and t > .7
	if holding and who.held[RIGHT] == null:
		who.carry(RIGHT, level._scrap)
	level._scrap.visible = holding
	if holding:
		level._scrap.position = who.palm_at[RIGHT]
		level._scrap.rotation = who.palm_turn[RIGHT] + PI


## The lamp's out. Down, listen, then feel a way along the rail.
func duck(_dt: float) -> void:
	facing = 1.3
	var d := smooth(0., .16, t) * (1. - smooth(1.15, 1.7, t))
	who.act.hip = Vector3(-2., -15., 0.) * d
	who.act.chest = Vector3(0., .42, 0.) * d
	who.act.head = Vector3(0., .22, 0.) * d
	# Arms over the head, elbows wide.
	hand(LEFT, Vector3(4., 12.2, -6.0), 0., -.45, Hands.PALM, d)
	hand(RIGHT, Vector3(4., 13.0, 6.0), 0., .45, Hands.PALM, d)
	who.act.poles[LEFT] = Vector3(.25, .30, 1.).normalized() * d
	who.act.poles[RIGHT] = Vector3(.25, .30, -1.).normalized() * d
	if t > 1.8:
		go(&"peer")


func peer(_dt: float) -> void:
	facing = 1.2
	var a := smooth(.1, .5, t) * (1. - smooth(.7, 1.1, t))
	who.act.head = Vector3(1.1 * a - .8 * smooth(.9, 1.3, t), .05, 0.)
	hand(LEFT, Vector3(16., -9., 3.), .3, -.2, Hands.OPEN, smooth(.6, 1.2, t))
	if t > 1.6:
		go(&"creep")


func creep(_dt: float) -> void:
	groping = true
	towards(DOOR, .34)
	var feel := sin(t * 2.7)
	hand(LEFT, Vector3(22., -9. + 2. * feel, 2.), .2, -.2, Hands.OPEN)
	hand(RIGHT, Vector3(15., -13. - 2. * feel, -4.), .4, -.2, Hands.OPEN)
	who.act.hip.y = -5.
	who.act.chest.y = .16
	who.act.head = Vector3(.3 * sin(t * 1.3), .06, 0.)
	if level.guard.up:
		walk_to(1410., 24.)
		if place() > 1330. or level.guard.doing == &"bar":
			go(&"caught")
			return
	else:
		walk_to(DOOR, 24.)
	if level.gate.shut and place() > 1440.:
		go(&"try_gate")


func caught(_dt: float) -> void:
	facing = .5 if place() < level.guard.place() else PI - .5
	var up := smooth(.15, .5, t)
	hand(LEFT, Vector3(8., 7., 5.), .9, .2, Hands.OPEN, up)
	hand(RIGHT, Vector3(8., 6., -5.), .9, .2, Hands.OPEN, up)
	who.act.hip = Vector3(-2., -2., 0.) * up
	who.act.chest.y = -.08 * up
	watch(level.guard.who.on_stage(level.guard.who.skull), 1.)
	if t > .55:
		level.publish("met")


func _flinch(d: float) -> void:
	who.act.hip = Vector3(-3., -7., 0.) * d
	who.act.chest = Vector3(0., .2, 0.) * d
	who.act.head = Vector3(0., .2, 0.) * d
	hand(LEFT, Vector3(11., 3., 4.), .9, .5, Hands.OPEN, d)
	hand(RIGHT, Vector3(11., 1., -4.), .9, .5, Hands.OPEN, d)


func _pocket(i: int, share := 1.) -> void:
	# The fist goes into the coat and is lost from sight. The elbow stands out.
	akimbo(i, share, Hands.HIDDEN)
	who.act.hands[i] += Vector3(5.2, -5.4, 0.)


func hear(at: Vector2, kind: String) -> void:
	if doing in [&"rattle", &"caught", &"duck", &"hurry", &"try_gate", &"start"]:
		return
	if kind == "lamp" and doing in [&"dismay", &"gather", &"rue"]:
		return
	if kind == "lamp" and at.y < 380. and at.x > 1000.:
		if letter:
			_stow()
		go(&"duck" if pocketed else &"hurry")
		return
	if kind == "letter":
		letter = null
		go(&"dismay")
		return
	if doing in [&"dismay", &"gather"]:
		return
	if not pocketed and letter == null and not has_hold:
		if level.courier.doing == &"bolt" or level.courier.down:
			go(&"hurry")
		return
	if kind in ["rope", "metal"] and pocketed:
		return
	if at.distance_to(Vector2(1250., 200.)) < 300.:
		if letter:
			_stow()
		go(&"hurry")


func _stow() -> void:
	who.carry(RIGHT, null)
	letter = null
	pocketed = true
	level.publish("pocketed")
