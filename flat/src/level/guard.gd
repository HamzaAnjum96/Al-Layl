extends "res://src/level/part.gd"
## Walks the yard below the balcony. Trouble upstairs brings him up at a run.
const NEAR := 1180.
const FAR := 1462.
const FOOT := 842.
const POST := 1704.         # where he turns, beyond the door
const LONG_STAY := 3.0       # at the foot of the balcony
const SHORT_STAY := 1.9      # below the crane: he's gone again while the letter changes hands
const Court := preload("res://src/set/court.gd")

var spear: Node2D
var goal := NEAR
var up := false
var climbing := false
var cause := Vector2.ZERO
var tilt := .09
var grip := 200.
var raised := 0.
var level_ := 0.            # 1 has the spear down at somebody
var _turned := false


func patrol(_dt: float) -> void:
	_carry_spear(.09, 0.)
	_akimbo(.0)
	towards(goal, .5)
	who.act.head = Vector3(.22 * sin(t * .8), .02, 0.)
	if walk_to(goal, 47.):
		go(&"stand")


## Feet apart, a fist on the belt, the spear upright in front of him. He looks
## along the yard, then back over his shoulder.
func stand(_dt: float) -> void:
	var stay := SHORT_STAY if goal > 1300. else LONG_STAY
	facing = .30
	_plant()
	_akimbo(smooth(.2, .75, t))
	who.gait.stagger = lerpf(2.6, 8.6, smooth(.1, .45, t) * (1. - smooth(stay - .4, stay - .1, t)))
	who.act.chest = Vector3(.18, -.03, 0.)
	var b := smooth(stay - 1.5, stay - 1.1, t) * (1. - smooth(stay - .5, stay - .1, t))
	who.act.head = Vector3(-.15 + 2.5 * b, -.04, 0.)
	if t > stay:
		# The load can land in his way.
		goal = NEAR if goal > 1300. else (FAR if not level.gate.cut else 1345.)
		go(&"patrol")


func listen(_dt: float) -> void:
	facing = .75 if cause.x > place() else 2.4
	_plant()
	var j := smooth(0., .1, t) * (1. - smooth(.3, .6, t))
	# From something this close he backs off first.
	if absf(cause.x - place()) < 130. and cause.y > 600. and t < .34:
		who.gait.pace = -58. if cause.x > place() else 58.
	who.act.hip = Vector3(-1., -4., 0.) * j
	watch(cause, smooth(.08, .3, t))
	if t > 1.5:
		go(&"patrol")


## A crash and no light: go and see.
func run_up(_dt: float) -> void:
	raised = move_toward(raised, 1., .05)
	_carry_spear(.42, 26.)
	if t < .42:
		facing = 1.2
		watch(Vector2(1190., 170.), 1.)
		return
	towards(FOOT, .14)
	who.gait.haste = .85
	who.act.head = Vector3(0., -.05, 0.)
	if walk_to(FOOT, 118.) or place() < FOOT + 3.:
		go(&"climb")


## The load is on its way down and he's under it.
func beneath(_dt: float) -> void:
	facing = .62 if cause.x > place() else PI - .62
	_plant()
	watch(level.gate.load_at + Vector2(0., 60.), smooth(.05, .22, t))
	var duck := smooth(.24, .52, t)
	who.act.hip = Vector3(-3., -13., 0.) * duck
	who.act.chest = Vector3(0., .10, 0.) * duck
	hand(RIGHT, Vector3(10., 17., -3.), .9, .4, Hands.OPEN, duck)
	if t > 1.1:
		go(&"listen")


## Knocked off his feet. He sits where he lands, with his head in a hand.
func floored(dt: float) -> void:
	var g := who.gait
	var back := -1. if cos(facing) > 0. else 1.
	# He goes over backwards, and slides.
	var push := 190. * exp(-t * 5.5) * dt / who.size * back
	g.rooted = true
	g.x += push
	g.left.x += push * smooth(.5, 0., t)
	g.right.x += push * smooth(.5, 0., t)
	var fall := clampf(t / .40, 0., 1.)
	fall *= fall
	var land := smooth(.36, .46, t) * (1. - smooth(.5, .85, t))
	var sway := sin(t * 1.9) * smooth(1.2, 2., t)
	who.act.hip = Vector3(-24. * smooth(0., .4, t), -45.5 * fall, 0.)
	who.act.pelvis = Vector3(0., -.42 * fall, 0.)
	who.act.chest = Vector3(0., -.30 * smooth(0., .2, t) + .52 * smooth(.40, .95, t) + .03 * sway, 0.)
	who.act.head = Vector3(.10 * sway, .55 * smooth(.40, .8, t) - .25 * smooth(2.4, 3.2, t), .05 * sway)
	var prop := smooth(.16, .40, t)
	# The far hand finds the ground behind. The near one goes to his head.
	var seat_x := (g.x - 24. * cos(g.yaw)) * who.size
	pin(near, Vector2(seat_x + back * 15. * who.size, who.floor_at - 5.), 3., prop)
	hand(near, Vector3(-14., -12., 0.), .2, 1.2, Hands.PALM)
	var up := smooth(.75, 1.25, t)
	var other := LEFT if near == RIGHT else RIGHT
	hand(other, Vector3(16., 12., 0.).lerp(Vector3(9.5, 7.5, -3. if other == LEFT else 3.), up), .7, .9 * up, Hands.OPEN if t < .8 else Hands.PALM)


func climb(_dt: float) -> void:
	_carry_spear(.38, 26.)
	facing = .16
	var g := who.gait
	if not climbing and (t < .14 or not (g.left.planted and g.right.planted)):
		return
	if not climbing:
		climbing = true
		level.move_to_steps(self)
		var steps := []
		for s in Court.treads():
			var tread: Vector3 = s
			steps.append(Vector3(tread.x / who.size, tread.y / who.size, (who.floor_at - tread.z) / who.size))
		who.gait.start_climb(steps)
	g.haste = 1.
	g.pace = 66.
	who.act.chest = Vector3(0., .26, 0.)
	who.act.head = Vector3(0., -.22, 0.)
	who.act.hip = Vector3(0., -3., 0.)
	if place() > 1395.:
		who.gait.pace = 46.
	if not who.gait.climbing and t > .5:
		go(&"bar")


## Past the door, round, and the spear comes down level.
func bar(_dt: float) -> void:
	var there := walk_to(POST, 60.) or place() > POST - 8.
	up = up or place() > POST - 70.
	if not there and not _turned:
		t = 0.
		facing = .2
		_carry_spear(.38, 26.)
		who.act.chest = Vector3(0., .12, 0.)
		return
	_turned = true
	facing = PI - .38
	raised = 1.
	level_ = smooth(.10, .62, t)
	tilt = lerpf(.38, -1.40, level_)
	# A lunge into it, then he holds them there.
	var lunge := smooth(.30, .62, t)
	who.gait.stagger = lerpf(2.6, 8., lunge)
	who.act.hip = Vector3(2., -4.5, 0.) * lunge
	who.act.chest = Vector3(-.18, .16 + .012 * sin(t * 2.6), 0.) * lunge
	hand(LEFT, Vector3(13., -11.7, 7.).lerp(Vector3(15., -13.5, 2.), level_), .2, .1, Hands.GRIP)
	var shaft := Vector2.UP.rotated(spear.angle)
	pin(RIGHT, who.palm_at[LEFT] - shaft * 74., -4., smooth(.30, .6, t))
	hand(RIGHT, Vector3(4., -14., -7.), .9, .2, Hands.GRIP)
	watch(level.buyer.who.on_stage(level.buyer.who.skull), level_)


func hear(at: Vector2, kind: String) -> void:
	if doing in [&"run_up", &"climb", &"bar", &"beneath"]:
		return
	if kind == "rope" and absf(place() - level.gate.load_at.x) < 96.:
		cause = level.gate.load_at
		go(&"beneath")
	elif kind == "lamp" and at.y < 380. and at.x > 1000.:
		cause = at
		go(&"run_up")
	elif kind == "gate":
		cause = Vector2(1530., 250.)
		if level.buyer.pocketed:
			go(&"run_up")
		else:
			go(&"listen")
	else:
		cause = at
		go(&"listen")


func _plant() -> void:
	hand(LEFT, _clear(14.6, -8.2, 1.), .15, .45, Hands.GRIP)
	who.act.poles[LEFT] = Vector3(-.15, -1., 0.).normalized()
	tilt = lerpf(tilt, .08, .06)
	raised = move_toward(raised, 0., .05)
	grip = -1.


## Turned to the street, he holds it out to the side of him, not across his chest.
func _clear(ahead: float, up_: float, out: float) -> Vector3:
	var broad := smoothstep(.1, .8, absf(sin(who.gait.yaw)))
	return Vector3(lerpf(ahead, 4.5, broad), up_ - 1.5 * broad, lerpf(out, 20., broad))


func _carry_spear(lean: float, high: float) -> void:
	hand(LEFT, _clear(13., -13. + high * .1, 7.), .2, .5, Hands.GRIP)
	tilt = lerpf(tilt, lean, .10)
	raised = move_toward(raised, 1., .06)


func _akimbo(share: float) -> void:
	akimbo(RIGHT, share)
	who.act.hands[RIGHT] += Vector3(6.4, .6, 0.)


func begin() -> void:
	up = false
	climbing = false
	goal = NEAR
	raised = 0.
	tilt = .07
	level_ = 0.
	who.gait.stagger = 2.6
	_turned = false


## The butt stands on the ground, or rides clear of it on the move.
func set_spear() -> void:
	if spear.loose:
		return
	var palm := who.palm_at[LEFT]
	var ground: float = who.on_stage(Vector3(0., who.gait.base, 0.)).y
	var long := (ground - palm.y) / maxf(.3, cos(tilt)) + 3.
	# Levelled, its point stops a hand short of whoever it's meant for.
	var short: float = spear.LONG + 37. - clampf((palm.x - level.buyer.place() - 44.) / sin(1.4), 60., 200.)
	spear.lay(palm, tilt * (1. if cos(who.gait.yaw) >= 0. or doing == &"bar" else -1.), lerpf(lerpf(long, 176., raised), short, level_))
