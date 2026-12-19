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
# Each room has its own delay. Remember the amount of cover already taken
# on a second report, including a witness halfway through standing up.
var _report := -INF
var _tuck := PackedFloat64Array()
var _lowering := 0.
var _meeting := 0
var aim := Vector2.INF
var magnification := 1.
var evidence := 0.
var elapsed := 0.
var _from := Vector2.ZERO
var _brake_span := 0.
var _coast := 0.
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
	_report = -INF
	_tuck.resize(7)
	_tuck.fill(0.)
	_lowering = 0.
	_meeting = 0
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
	return trip.feet + Vector2(Journey.SEAL_X, -51)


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
	if not id or known.has(id) or t - _report < 1.1 or touching(id) - shield(id) < .25:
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
	if id != 0 and id != trip.contact:
		return 0.
	# The hands separate before the shoulders duck. Never let a hidden
	# gesture earn evidence during cover, even on the second report.
	var age := elapsed - _report
	var release := _lowering * (1. - smoothstep(0., .29, age))
	if rush < INF:
		return release
	return release + trip.gesture * smoothstep(1.10, 1.40, age)


func shield(id: int) -> float:
	var lag := .035 * (id % 4)
	if _lowering > .1 and (id == 0 or id == _meeting):
		lag += .13
	var age := elapsed - _report - lag
	var down := lerpf(_tuck[id], 1., smoothstep(.03, .36, age))
	if rush < INF and not suspect(id):
		return down
	return down * (1. - smoothstep(.72, 1.17, age))


func report(victim: int) -> void:
	# Once the chase starts, the suspects finish their first movement
	# into a run and the other guests remain under cover.
	if rush == INF:
		for id in 7:
			_tuck[id] = shield(id)
		_lowering = touching(0)
		_meeting = trip.contact
		_report = elapsed
		evidence = 0.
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
		_running_left = trip.feet.x >= DOOR + 32.
		# A late shot can catch the courier between meetings. Finish the
		# planted step before crouching, never carrying past a turn.
		var stop := trip.next_mark()
		_brake_span = minf(.18, 2. * trip.feet.distance_to(stop) / maxf(.001, trip.speed))
		_coast = trip.speed * _brake_span * .5
		_from = trip.feet.move_toward(stop, _coast)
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


# Return the elapsed time and rate of the escape clock. Steam brakes
# the gait as well as the position, then releases it on the same curve.
func _escape_clock(id: int, t: float) -> Vector2:
	var age := t - _braked[id]
	const BRAKE := .22
	if age <= 0.:
		return Vector2(t - rush, 1.)
	if age >= HESITATION + BRAKE:
		return Vector2(t - rush - HESITATION, 1.)
	var a := minf(age / BRAKE, 1.)
	var b := maxf(0., (age - HESITATION) / BRAKE)
	var held := maxf(0., age - BRAKE) + BRAKE * (Journey._arc(a) - Journey._arc(b))
	return Vector2(t - rush - held, 1. - smoothstep(0., 1., a) + smoothstep(0., 1., b))


func seconds_left() -> float:
	var soonest := INF
	for id in [0, trip.pair[0], trip.pair[1]]:
		if hits[id] == INF:
			soonest = minf(soonest, _departures[id])
	return maxf(0., soonest - elapsed)


func at_door(id: int) -> bool:
	return rush < INF and suspect(id) and (id != 0 or _running_left)


func _exit_motion(id: int, t: float, x: float) -> Vector2:
	var clock := _escape_clock(id, t)
	var duration := _departures[id] - rush - (HESITATION if _braked[id] < INF else 0.) - .78
	var dist := x - (DOOR - 36.)
	# A guarded first step rolls into a sprint. Short approaches build
	# speed later so every runner crosses the jamb at the authored time.
	var first := minf(dist * .22, 46.)
	var u := clampf((clock.x - .78) / duration, 0., 1.)
	var a := minf(1., u / .32)
	var b := minf(1., u / .87)
	var start := .6 * smoothstep(.0, 1., a) + .4 * smoothstep(.0, 1., b)
	var rate := .6 * 6. * a * (1. - a) / .32 + .4 * 6. * b * (1. - b) / .87
	var exponent := 2. + minf(5., 310. / dist)
	var run := pow(u, exponent - 1.)
	var distance := first * start + (dist - first) * run * u
	var pace := first * rate + (dist - first) * exponent * run
	return Vector2(distance, pace * clock.y / duration)


func motion(id: int, t: float) -> Vector4:
	# Feet xy, stride and instantaneous pace. A courier who is on the
	# stairs keeps traversing the same authored path until the next door.
	var at: Vector2 = _from if id == 0 else Journey.HOME[id - 1]
	var stride := trip.stride if id == 0 else 0.
	if rush == INF or t <= rush:
		if id == 0:
			return Vector4(trip.feet.x, trip.feet.y, trip.stride, trip.speed)
		return Vector4(at.x, at.y, 0., 0.)
	if id == 0:
		if t - rush < _brake_span:
			var u := (t - rush) / _brake_span
			var blend := 2. * (u - Journey._arc(u))
			var foot := trip.feet.lerp(_from, blend)
			var pace := trip.speed * (1. - smoothstep(0., 1., u))
			return Vector4(foot.x, foot.y, stride + _coast * blend, pace)
		if not _running_left:
			return _stair_escape(t)
		stride += _coast
	var run := _exit_motion(id, t, at.x)
	return Vector4(at.x - run.x, at.y, stride + run.x, run.y)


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
	return Vector4(next.x, next.y, trip.stride + _coast + distance, speed)


func right_edge(id: int) -> float:
	if id == 0 and rush < INF and not _running_left:
		return maxf(_from.x + 40., DOOR)
	return 9999.
