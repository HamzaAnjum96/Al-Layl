extends "res://src/level/part.gd"
## Walks the yard below the balcony. Trouble upstairs brings him up at a run.
const NEAR := 1180.
const FAR := 1462.
const FOOT := 842.
const Court := preload("res://src/set/court.gd")

var spear: Node2D
var goal := NEAR
var up := false
var climbing := false
var cause := Vector2.ZERO
var tilt := .09
var grip := 200.
var raised := 0.


func patrol(_dt: float) -> void:
	_carry_spear(.09, 0.)
	_akimbo(.0)
	towards(goal, .5)
	who.act.head = Vector3(.22 * sin(t * .8), .02, 0.)
	if walk_to(goal, 47.):
		go(&"stand")


func stand(_dt: float) -> void:
	facing = 1.02 if goal > 1300. else 1.75
	_plant()
	_akimbo(smooth(.2, .8, t))
	var a := smooth(.5, 1., t) * (1. - smooth(1.5, 2., t))
	var b := smooth(1.6, 2.1, t) * (1. - smooth(2.6, 3., t))
	who.act.head = Vector3(-.75 * a + .7 * b, -.05 * a, 0.)
	if t > 2.7:
		# The load can land in his way.
		goal = NEAR if goal > 1300. else (FAR if not level.gate.cut else 1345.)
		go(&"patrol")


func listen(_dt: float) -> void:
	facing = .75 if cause.x > place() else 2.4
	_plant()
	var j := smooth(0., .1, t) * (1. - smooth(.3, .6, t))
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
	who.gait.run = move_toward(who.gait.run, .85, .05)
	who.act.head = Vector3(0., -.05, 0.)
	if walk_to(FOOT, 118.) or place() < FOOT + 3.:
		go(&"climb")


func climb(_dt: float) -> void:
	_carry_spear(.38, 26.)
	facing = .16
	if t < .22:
		who.gait.pace = 0.
		return
	if not climbing:
		climbing = true
		level.move_to_steps(self)
		var steps := []
		for s in Court.treads():
			var tread: Vector3 = s
			steps.append(Vector3(tread.x / who.size, tread.y / who.size, (who.floor_at - tread.z) / who.size))
		who.gait.start_climb(steps)
	who.gait.run = 1.
	who.gait.pace = 66.
	who.act.chest = Vector3(0., .26, 0.)
	who.act.head = Vector3(0., -.22, 0.)
	who.act.hip = Vector3(0., -3., 0.)
	if not who.gait.climbing and t > .5:
		up = true
		go(&"bar")


## Stands in the way with the spear across.
func bar(_dt: float) -> void:
	who.gait.run = 0.
	facing = PI - .45
	raised = move_toward(raised, 0., .05)
	var on := smooth(.15, .45, t)
	_carry_spear(lerpf(.38, -.95, on), 20.)
	hand(RIGHT, Vector3(12., -15., -9.), .5, .2, Hands.GRIP, on)
	watch(level.buyer.who.on_stage(level.buyer.who.skull), on)


func hear(at: Vector2, kind: String) -> void:
	if doing in [&"run_up", &"climb", &"bar"]:
		return
	if kind == "lamp" and at.y < 200. and at.x > 1000.:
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
	hand(LEFT, Vector3(12., -10.5, 11.), .15, .5, Hands.GRIP)
	tilt = lerpf(tilt, .07, .06)
	raised = move_toward(raised, 0., .05)
	grip = -1.


func _carry_spear(lean: float, high: float) -> void:
	hand(LEFT, Vector3(13., -13. + high * .1, 7.), .2, .5, Hands.GRIP)
	tilt = lerpf(tilt, lean, .10)
	raised = move_toward(raised, 1., .06)


func _akimbo(share: float) -> void:
	hand(RIGHT, Vector3(1.5, -21., -7.), 1.25, -.9, Hands.GRIP, share)


## The butt stands on the ground, or rides clear of it on the move.
func set_spear() -> void:
	var palm := who.palm_at[LEFT]
	var ground: float = who.on_stage(Vector3(0., who.gait.base, 0.)).y
	var long := (ground - palm.y) / maxf(.3, cos(tilt)) + 3.
	spear.lay(palm, tilt * (1. if cos(who.gait.yaw) >= 0. or doing == &"bar" else -1.), lerpf(long, 176., raised))
