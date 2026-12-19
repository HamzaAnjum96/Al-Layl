extends RefCounted
## Contact recognition and escape timing are independent of the artwork.
## Select on Begin using the last played route, never on Pause or Resume.
signal fact(name: String)
signal confirmed(id: int)
const Journey := preload("res://missions/tokyo/itinerary.gd")
const STUDY := .30
const WINDOW := 6.6
const HESITATION := 1.60
const DOOR := 917.
var trip := Journey.new()
var known := PackedInt32Array()
var kills := PackedInt32Array()
var hits := PackedFloat64Array()
var when := PackedFloat64Array()
var rush := INF
var alarm := INF
var aim := Vector2.INF
var magnification := 1.
var evidence := 0.
var elapsed := 0.
var _from := Vector2.ZERO
var _running_left := false
var _held := 0
var _departures := PackedFloat64Array()
# Each valve is independent. Only runners heading for its doorway recoil.
var _braked := PackedFloat64Array()


func reset(previous: Vector3i) -> void:
	trip.plan(previous)
	known.clear()
	kills.clear()
	hits.resize(15)
	hits.fill(INF)
	when.resize(7)
	when.fill(INF)
	rush = INF
	alarm = INF
	_departures.resize(7)
	_departures.fill(INF)
	_braked.resize(7)
	_braked.fill(INF)
	aim = Vector2.INF
	evidence = 0.
	_held = 0
	elapsed = 0.


func suspect(id: int) -> bool:
	return id == 0 or trip.pair.has(id)


func between() -> Vector2:
	return trip.feet + Vector2(47, -51)


func study(t: float, dt: float) -> void:
	elapsed = t
	if rush < INF:
		for id in [0, trip.pair[0], trip.pair[1]]:
			if hits[id] == INF and t >= _departures[id]:
				fact.emit("escaped")
				break
		return
	trip.advance(t)
	var id := trip.contact
	if id != _held:
		_held = id
		evidence = 0.
	if not id or known.has(id) or trip.gesture < .25 or (alarm < INF and t - alarm < 1.1):
		evidence = 0.
		return
	# Either participant fits inside the witness area. It remains possible
	# to identify the pair by tapping at 1x on a small screen.
	var delta := (aim - between()).abs()
	var in_frame := delta.x < 108. + 32. / magnification and delta.y < 73. + 19. / magnification
	evidence = move_toward(evidence, 1. if in_frame else 0., dt / STUDY)
	if evidence >= 1.:
		known.append(id)
		when[id] = t
		evidence = 0.
		fact.emit("first" if known.size() == 1 else "identified")
		confirmed.emit(id)


func touching(id: int) -> float:
	if rush < INF or (alarm < INF and elapsed - alarm < 1.1):
		return 0.
	return trip.gesture if (id == 0 or id == trip.contact) else 0.


func report(victim: int) -> void:
	alarm = minf(elapsed, alarm)
	if victim >= 0 and hits[victim] == INF:
		hits[victim] = elapsed
		if not suspect(victim):
			fact.emit("civilian")
			return
		if known.size() < 2:
			fact.emit("early")
			return
		kills.append(victim)
		if kills.size() == 3:
			fact.emit("last." + ["lead", "middle", "tail"][kills.find(0)])
			return
	if known.size() == 2 and rush == INF:
		_from = trip.feet
		_running_left = _from.x >= DOOR + 32.
		rush = elapsed
		# Each runner passes behind the same jamb. The agent further from
		# the stairs commits earlier. No second report can reset this clock.
		for id in [0, trip.pair[0], trip.pair[1]]:
			var lag := 0. if id == 0 else (.08 if id % 2 == 0 else .26)
			_departures[id] = rush + WINDOW + lag
		fact.emit("pursuit")


func vent(row: int) -> void:
	if rush == INF:
		return
	for id in [0, trip.pair[0], trip.pair[1]]:
		if hits[id] < INF or _braked[id] < INF or not at_door(id):
			continue
		var m := motion(id, elapsed)
		if absf(m.y - Journey.FLOORS[row]) < 2. and m.x > DOOR + 26.:
			_braked[id] = elapsed
			_departures[id] += HESITATION


func duck_steam(id: int, t: float) -> float:
	var age := t - _braked[id]
	return smoothstep(.03, .34, age) * (1. - smoothstep(1.34, 1.81, age))


func _held_time(id: int, t: float) -> float:
	# Integrate a short deceleration and acceleration. Position stays continuous
	# even if the fitting is hit halfway through a dash.
	var age := maxf(0., t - _braked[id])
	const BRAKE := .22
	if age < BRAKE:
		return age * age / (2. * BRAKE)
	if age <= HESITATION:
		return age - .5 * BRAKE
	var tail := maxf(0., HESITATION + BRAKE - age)
	return HESITATION - tail * tail / (2. * BRAKE)


func seconds_left() -> float:
	var soonest := INF
	for id in [0, trip.pair[0], trip.pair[1]]:
		if hits[id] == INF:
			soonest = minf(soonest, _departures[id])
	return maxf(0., soonest - elapsed)


func at_door(id: int) -> bool:
	return rush < INF and suspect(id) and (id != 0 or _running_left)


func _exit_x(id: int, t: float, x: float) -> float:
	# A brief duck, then an accelerating dash. Nearer runners hesitate
	# longer so the first escape window stays fair on all routes.
	t -= _held_time(id, t)
	var exit_at := _departures[id] - (HESITATION if _braked[id] < INF else 0.)
	var dist := x - (DOOR - 36.)
	# Leave cover in two beats. Even a contact beside the door moves as
	# soon as the initial flinch finishes, without a sprint in place.
	var first := minf(dist * .22, 46.)
	var breakaway := smoothstep(rush + .78, rush + 2.36, t)
	var span := clampf(dist / 125., 1.38, WINDOW - .72)
	var u := clampf(1. + (t - exit_at) / span, 0., 1.05)
	return first * breakaway + (dist - first) * u * u * (1.61 - .61 * u)


func motion(id: int, t: float) -> Vector4:
	# Feet xy, stride and instantaneous pace. A courier who is on the
	# stairs keeps traversing the same authored path until the next door.
	var at: Vector2 = _from if id == 0 else Journey.HOME[id - 1]
	var stride := trip.stride if id == 0 else 0.
	if rush == INF or t <= rush:
		if id == 0:
			return Vector4(trip.feet.x, trip.feet.y, trip.stride, trip.speed)
		return Vector4(at.x, at.y, 0., 0.)
	if id == 0 and not _running_left:
		return _stair_escape(t)
	var run := _exit_x(id, t, at.x)
	var pace := (run - _exit_x(id, t - .02, at.x)) * 50.
	return Vector4(at.x - run, at.y, stride + run, pace)


func _stair_escape(t: float) -> Vector4:
	var x := _from.x
	var y := _from.y
	var end := Vector2(855, y)
	if x < 855.:
		for i in 4:
			var a: Vector2 = Journey.FLIGHT[i]
			var b: Vector2 = Journey.FLIGHT[i + 1]
			if a.y <= y and y <= b.y:
				end = a if a.x > b.x else b
				break
	# Behind the door frame on the landing. Follow the remaining stairs
	# before running horizontally into the building.
	if x >= 855.:
		end = _from
	var entry := maxf(_from.x + 40., DOOR)
	var climb := _from.distance_to(end)
	var total := climb + entry + 41. - end.x
	var u := clampf((t - rush - .73) / (WINDOW - .73), 0., 1.)
	var distance := total * u * u * (1.5 - .5 * u)
	var next := _from.move_toward(end, distance)
	next.x += maxf(0., distance - climb)
	var speed := total * u * (3. - 1.5 * u) / (WINDOW - .73)
	return Vector4(next.x, next.y, trip.stride + distance, speed)


func right_edge(id: int) -> float:
	if id == 0 and rush < INF and not _running_left:
		return maxf(_from.x + 40., DOOR)
	return 9999.
