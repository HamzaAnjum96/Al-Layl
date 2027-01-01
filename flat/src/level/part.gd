extends RefCounted
## A person's part in the night. It's a run of beats, each a method that says
## what the body should be doing now. The springs in the figure do the rest.
const Figure := preload("res://src/cast/figure.gd")
const Hands := preload("res://src/cast/hands.gd")
const LEFT := 0
const RIGHT := 1

var who: Figure
var level
var doing := &""
var t := 0.
var facing := 0.            # yaw wanted: 0 right, half a turn left, between them the viewer
var quick := 6.5            # how fast they turn
var down := false           # hurt: nothing they hear changes what they do
var near := RIGHT           # the hand on the viewer's side when they were hit
var jolt := 0.              # a start they get over without breaking off
var feel := 0.              # a hand goes up to where the hat was
var _steps := 0
var _spin := 0.
var _was := &""


func _init(level_, figure: Figure, x: float, faces: float, floor_line: float) -> void:
	level = level_
	who = figure
	who.floor_at = floor_line
	who.stand(x, faces)
	facing = faces
	ease_off()


func go(beat: StringName) -> void:
	_was = doing
	doing = beat
	t = 0.


func advance(dt: float) -> void:
	ease_off()
	if doing:
		call(doing, dt)
	t += dt
	if jolt > 0.:
		jolt = maxf(0., jolt - dt / .75)
		var j := smooth(0., .16, 1. - jolt) * smooth(0., .6, jolt)
		who.act.hip.y -= 4.6 * j
		who.act.chest.y -= .10 * j
		who.act.head.y -= .42 * j
	if feel > 0.:
		feel = maxf(0., feel - dt)
		var on := smooth(0., .5, feel) * (1. - smooth(1.5, 1.95, feel))
		var pat := .8 * sin(feel * 15.) * smooth(.4, .6, feel)
		var a := who.act
		# Up in a curve, clear of the shoulder.
		a.hands[RIGHT] = (a.hands[RIGHT] as Vector3).lerp(Vector3(2.5, 14.6 + pat, 4.5), on) + Vector3(5., 0., -10.) * sin(PI * on)
		a.elbows.y = lerpf(a.elbows.y, 1.2, on)
		a.palms.y = lerpf(a.palms.y, .5, on)
		who.hold.y = maxf(who.hold.y, on)
		who.pinned.y *= 1. - on
		if on > .5:
			a.grips[RIGHT] = Hands.PALM
	# A turn starts and ends softly.
	var g := who.gait
	var pull := (facing - g.yaw) * quick * quick - _spin * 2. * quick
	_spin += pull * dt
	g.yaw += _spin * dt
	who.advance(dt)
	if g.landed != _steps:
		_steps = g.landed
		if who.visible and level.clock > 0. and (absf(g.v) > 12. or g.climbing):
			level.cue.emit("run" if g.run > .4 else "step", Vector2(place(), who.floor_at))


## Back to what the body does by itself.
func ease_off() -> void:
	var a := who.act
	a.hip = Vector3.ZERO
	a.pelvis = Vector3.ZERO
	a.chest = Vector3.ZERO
	a.head = Vector3.ZERO
	a.elbows = Vector2.ZERO
	a.palms = Vector2(.3, .3)
	a.poles[0] = Vector3.ZERO
	a.poles[1] = Vector3.ZERO
	a.grips[0] = Hands.RELAX
	a.grips[1] = Hands.RELAX
	who.hold = Vector2.ZERO
	who.pinned = Vector2.ZERO
	who.gait.pace = 0.
	who.gait.haste = 0.


## A round finds them. It's a shoulder, not a life.
func wound() -> void:
	down = true
	var right := cos(who.gait.yaw) >= 0.
	near = RIGHT if right else LEFT
	facing = .38 if right else PI - .38
	who.gait.rear = -1. if near == RIGHT else 1.
	go(&"struck")


## Knocked round, then down on one knee with a hand to it.
func struck(_dt: float) -> void:
	var g := who.gait
	if t > .20 and not g.walking:
		g.kneel = 1.
	var s := 1. if near == RIGHT else -1.
	var jolt := smooth(0., .05, t) * (1. - smooth(.10, .60, t))
	var fold := smooth(.16, .92, t)
	var breath := sin(t * 3.3) * smooth(.9, 1.6, t)
	var up := smooth(2.4, 3.3, t) * (1. - smooth(5.2, 6.4, t))
	who.act.hip = Vector3(-5. * jolt, -26. * fold, 0.)
	who.act.pelvis = Vector3(-.30 * jolt * s, .12 * fold, 0.)
	who.act.chest = Vector3(-.75 * jolt * s, -.34 * jolt + (.50 + .035 * breath) * fold, -.10 * fold * s)
	who.act.head = Vector3(-.4 * jolt * s, -.30 * jolt + (.52 - .34 * up + .02 * breath) * fold, 0.)
	# One hand goes across to the far shoulder. That arm ends on the raised knee.
	var far := LEFT if near == RIGHT else RIGHT
	var clutch := smooth(.10, .36, t)
	hand(near, Vector3(8.5, -5.5, 15. * s), .35, .7, Hands.OPEN if t < .3 else Hands.GRIP, clutch)
	hand(far, Vector3(15., -10., 8. * s).lerp(Vector3(6., -26., 0.), smooth(.1, .5, t)), .2, .4, Hands.OPEN if t < .4 else Hands.RELAX, smooth(0., .12, t))
	var rest := smooth(.62, 1.05, t)
	if rest > 0.:
		pin(far, who.on_stage(who.knee[far] + Vector3(0., 3.2, 0.)), who.knee[far].z, rest * .92)


## Puts a hand somewhere off its shoulder: ahead, up, and to their left.
func hand(i: int, at: Vector3, elbow := 0., palm := 0., grip := Hands.RELAX, share := 1.) -> void:
	who.act.hands[i] = at
	who.act.grips[i] = grip
	if i == LEFT:
		who.hold.x = share
		who.act.elbows.x = elbow
		who.act.palms.x = palm
	else:
		who.hold.y = share
		who.act.elbows.y = elbow
		who.act.palms.y = palm


## A fist on the hip, with the elbow out where the outline shows it: behind
## them from the side, and to the side from the front.
func akimbo(i: int, share := 1., grip := Hands.GRIP) -> void:
	var s := 1. if i == LEFT else -1.
	var broad := absf(sin(who.gait.yaw))
	hand(i, Vector3(-2.6 + 3.2 * broad, -20.8, s * 2.6 * broad), 0., -.75, grip, share)
	who.act.poles[i] = Vector3(-1. + .8 * broad, .06, s * (.18 + .82 * broad)).normalized() * share


## Holds a wrist to a place on the stage.
func pin(i: int, at: Vector2, z := 0., share := 1.) -> void:
	who.pin[i] = who.to_body(at, z)
	if i == LEFT:
		who.pinned.x = share
	else:
		who.pinned.y = share


func place() -> float:
	return who.place()


## Walks towards a place and slows in time to stop there.
func walk_to(x: float, pace: float) -> bool:
	var g := who.gait
	var d := x / who.size - g.x
	# Never faster than they could still stop from in the room that's left.
	var room := absf(d) - 1.
	g.pace = 0. if room < .5 else signf(d) * minf(pace, sqrt(1.1 * g.pull * room))
	return absf(d) < 4. and absf(g.v) < 4.


## Which way to face for walking towards x. People here walk a little open to
## the viewer rather than edge on.
func towards(x: float, open := .24) -> void:
	facing = open if x > place() else PI - open


## The head follows a place on the stage.
func watch(at: Vector2, share := 1.) -> void:
	var eyes := who.on_stage(who.skull)
	var d := at - eyes
	var yaw := atan2(90., d.x)
	var turn := clampf(yaw - who.gait.yaw, -1.25, 1.25) * share
	var pitch := clampf(atan2(d.y, absf(d.x) + 90.), -.6, .7) * share
	who.act.head = Vector3(turn, pitch, 0.)


static func smooth(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)
