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
var gaze := 0.              # where the head turns, off the way they face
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
	# A turn starts and ends softly.
	var g := who.gait
	var pull := (facing - g.yaw) * quick * quick - _spin * 2. * quick
	_spin += pull * dt
	g.yaw += _spin * dt
	who.advance(dt)


## Back to what the body does by itself.
func ease_off() -> void:
	var a := who.act
	a.hip = Vector3.ZERO
	a.pelvis = Vector3.ZERO
	a.chest = Vector3.ZERO
	a.head = Vector3.ZERO
	a.elbows = Vector2.ZERO
	a.palms = Vector2(.3, .3)
	a.grips[0] = Hands.RELAX
	a.grips[1] = Hands.RELAX
	who.hold = Vector2.ZERO
	who.pinned = Vector2.ZERO
	who.gait.pace = 0.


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
	var way := signf(d)
	var room := absf(d) - 1.
	var stop := g.v * g.v / (2. * g.pull * .8)
	if room <= 0. or (signf(g.v) == way and room <= stop):
		g.pace = 0.
	else:
		g.pace = way * pace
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
