extends RefCounted
## A side elevation. The six addresses are in pairs, top suite first.
## Y changes only on the visible stair flights. There is no depth scaling.
const FLOORS := [211., 390., 557.]
const ROOMS := ["Roof suite", "Karaoke", "Laundry"]
const PEOPLE := ["Red case", "Gold tie", "Hairpin", "Singer", "Fedora", "Green coat", "Headphones"]
const FLIGHT := [
	Vector2(855, 211),
	Vector2(677, 301),
	Vector2(855, 390),
	Vector2(677, 470),
	Vector2(855, 557),
	Vector2(613, 758)
]
const BRIDGE := Vector2(551, 492)
const HELLO := 4.8
const HOME := [
	Vector2(1063, 211),
	Vector2(1392, 211),
	Vector2(1075, 390),
	Vector2(1380, 390),
	Vector2(1064, 557),
	Vector2(1388, 557)
]
var roster := Vector3i(-1, 0, 0)
var pair := PackedInt32Array()
var waypoints := PackedVector2Array()
var times := PackedFloat64Array()
var travel := PackedFloat64Array()
var meetings: Array[Vector2] = []
var contact := 0
var gesture := 0.
var feet := Vector2.ZERO
var facing := 1.
var stride := 0.
var speed := 0.
var _end := 0.
var _landing := 3
var _leg := 0


static func floor_of(id: int) -> int:
	return (id - 1) >> 1


func plan(previous: Vector3i) -> void:
	# Alternate approaches and retire BOTH contacts for one round. Generate
	# only valid pairs, so even a seeded replay can never roll the same two.
	var choices: Array[Vector2i] = []
	for a in range(1, 7):
		for b in range(1, 7):
			if floor_of(a) == floor_of(b):
				continue
			if a in [previous.y, previous.z] or b in [previous.y, previous.z]:
				continue
			if (
				previous.y
				and floor_of(a) == floor_of(previous.y)
				and floor_of(b) == floor_of(previous.z)
			):
				continue
			choices.append(Vector2i(a, b))
	var chosen := choices.pick_random() as Vector2i
	roster = Vector3i(0 if previous.x != 0 else 1, chosen.x, chosen.y)
	pair = PackedInt32Array([chosen.x, chosen.y])
	waypoints.clear()
	times.clear()
	travel.clear()
	meetings.clear()
	_leg = 0
	facing = 1.
	_end = 0.
	if roster.x == 0:
		_landing = 3
		_start(Vector2(366, 492))
		_walk(BRIDGE)
	else:
		_landing = 5
		_start(Vector2(393, 758))
	_walk(FLIGHT[_landing])
	var visit := 0
	while _end < 94.:
		var id := pair[visit % 2]
		var destination := floor_of(id) * 2
		while destination != _landing:
			_landing += signi(destination - _landing)
			_walk(FLIGHT[_landing], 114.)
		_walk(HOME[id - 1] - Vector2(93, 0), 132.)
		meetings.append(Vector2(_end, id))
		_end += HELLO if visit == 0 else 7.5
		_append(waypoints[-1], travel[-1])
		_walk(FLIGHT[_landing], 128.)
		visit += 1
	advance(0.)


func _start(at: Vector2) -> void:
	_append(at, 0.)


func _append(at: Vector2, total: float) -> void:
	waypoints.append(at)
	times.append(_end)
	travel.append(total)


func _walk(to: Vector2, pace := 118.) -> void:
	var length := to.distance_to(waypoints[-1])
	_end += length / pace + .12
	_append(to, travel[-1] + length)


func advance(t: float) -> void:
	while _leg + 2 < times.size() and times[_leg + 1] <= t:
		_leg += 1
	var duration := times[_leg + 1] - times[_leg]
	var age := clampf(t - times[_leg], 0., duration)
	# Short braking arcs at the turns. Derive the foot phase from actual
	# distance so a pause or a different frame rate cannot drift the stride.
	var ramp := .12
	var a := minf(age, ramp)
	var brake := maxf(0., age - duration + ramp)
	var u := ((a * a - brake * brake) * .5 / ramp + age - a) / (duration - ramp)
	feet = waypoints[_leg].lerp(waypoints[_leg + 1], u)
	stride = lerpf(travel[_leg], travel[_leg + 1], u)
	speed = (travel[_leg + 1] - travel[_leg]) / (duration - ramp) * (a - brake) / ramp
	var dx := waypoints[_leg + 1].x - waypoints[_leg].x
	facing = signf(dx) if dx != 0. else 1.
	contact = 0
	gesture = 0.
	if dx == 0.:
		for meeting in meetings:
			if absf(meeting.x - times[_leg]) < .01:
				contact = int(meeting.y)
				gesture = (
					smoothstep(.12, .58, age)
					* (1. - smoothstep(duration - .75, duration - .15, age))
				)
				break
