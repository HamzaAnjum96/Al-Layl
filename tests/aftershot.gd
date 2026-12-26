extends SceneTree
## Independent of the solution suite. Exercise motion and sound from the
## same accepted trigger, including paths which use custom shot picking.
var game
var failed := 0
var checks := 0
var calls: Array[String] = []


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		failed += 1


func tick(frames: int) -> void:
	for i in frames:
		game._process(.05)


func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	for i in 3:
		game.load_contract(game.catalog[i], false)
		var s = game.stage
		calls.clear()
		s.cue.connect(func(key, _at): calls.append(key))
		tick(25)
		var windows
		var at := Vector2(793, 102)
		match i:
			0:
				windows = s.harbor.shutters
			1:
				windows = s.get_node("Rooftops").shutters
				at = s.pots[1].at + Vector2(0., -18.)
			2:
				at = s.room_point(0, Vector2(30., 9.))
		var first: float = s.clock + s.offset
		var kind: String = game.fire(at)
		check(not kind.is_empty() and game.result.is_empty(), "Live shot, scene %s" % i)
		check(game.fire(at) == "", "A blocked trigger cannot add another reaction")
		tick(8)
		if i == 2:
			check(s.pigeons.launched == first and s.pigeons.visible, "Birds lifting off")
			check(s.skyline._reports == 1, "One group of neighbours")
			check(s.gutters.spray.visible and s.gutters._shocks.size() == 1, "One wet ledge")
			check(s.neighbour._reaction.x > 0., "Pharmacy lamp wakes up")
			check(calls.count("pigeons") == 1, "One wing cue")
		else:
			check(windows.reported == first and windows.visible, "Neighbours hear the shot")
			if i == 0:
				check(s.harbor.startled == first, "Gulls scatter")
			else:
				check(kind == "pot" and s.pots[1].broken, "A jar alerts the rooftops")
				var roofs = s.get_node("Rooftops")
				check(
					roofs._wind.fright == first and roofs._sparks.fright == first, "Birds and dust"
				)
		game.pause(true)
		var stopped: float = s.clock
		tick(30)
		check(s.clock == stopped and "hounds" not in calls, "Pause also holds delayed sound")
		game.pause(false)
		tick(13)
		var again: String = game.fire(Vector2(972., 48.))
		check(not again.is_empty(), "Second accepted shot")
		tick(3)
		check(calls.count("hounds") == 1, "One delayed answer per scene")
		if i == 2:
			check(s.pigeons.launched == first and s.neighbour._startled_at == first, "No rewind")
			check(s.neighbour._reaction.y > .8, "Drape pulled back")
			check(s.skyline._reports == 2 and s.skyline._calls.has(first), "Independent replies")
			check(not s.gutters.spray.visible, "Drain the first sill")
		else:
			check(windows.reported == first, "Keep opening on second report")
		tick(103)
		check(calls.count("hounds") == 1, "No retrigger")
		if i == 2:
			check(not s.pigeons.visible and s.pigeons.departed, "Clear the sky")
			check(s.neighbour._reaction == Vector2.ZERO, "Curtains and lamp restored")
		else:
			check(not windows.visible, "Distant shutters closed")
		game.reset()
		calls.clear()
		if i == 2:
			check(s.pigeons.launched == INF and s.pigeons.visible, "Roost restored")
			check(s.skyline._reports == 0 and not s.gutters.spray.visible, "Fresh neighbourhood")
			check_train(s)
		else:
			check(windows.reported == -INF and not windows.visible, "Clear shutter history")
		check("hounds" not in calls, "Silent on restart")
	await check_material_mix()
	check_tokyo()
	await check_aircraft_mix(game.stage)
	await check_warning_lamps(game.stage)
	check_bay_life(game.stage)
	check_tower(game.stage)
	check_windows(game.stage)
	check_monorail(game.stage)
	check_crown(game.stage)
	check_wheel(game.stage)
	check_crew(game.stage)
	check_screen_rain(game.stage)
	check_marquee(game.stage)
	check_skysigns(game.stage)
	check_searchlights(game.stage)
	check_airship(game.stage)
	check_airship_rain(game.stage)
	check_wheel_rain(game.stage)
	check_tower_rain(game.stage)
	check_far_rooms(game.stage)
	check_ticker(game.stage)
	check_lift(game.stage)
	check_surge(game.stage)
	check_screen_shot(game.stage)
	check_sky_sounds(game.stage)
	await check_culled_crop(game.stage)
	game.queue_free()
	# Let the dummy mixer retire positional voices and the rain bed before shutdown.
	await create_timer(.55).timeout
	print("Aftershot checks: ", checks, " failed: ", failed)
	quit(int(failed > 0))


func check_train(s) -> void:
	# Time spent on a briefing still counts for the trains and city.
	var arrival: float = s.street.first_arrival(s.PERCH.x)
	s.offset = arrival - .6
	s.idle(.6, s.offset)
	game.refresh()
	check(s.pigeons.launched < s.offset and s.pigeons.visible, "Clear the track before arrival")
	check(s.skyline._reports == 0 and s.neighbour._reaction == Vector2.ZERO, "Train is not a shot")
	game.reset()
	s.street.viaduct.cut = true
	s.advance(arrival + .5)
	game.refresh()
	check(s.pigeons.launched == INF, "No local on a cut signal")
	game.reset()
	s.advance(15.12)
	game.refresh()
	for i in range(12, 18):
		var at: Vector2 = s.center(i)
		if s.street.train_at(at):
			s.shoot(at)
			check(s.gutters._shocks.is_empty(), "Train shields the ledge")
			check(s.gutters.spray.get_index() < s.street.get_index(), "Train covers runoff")
			return
	check(false, "Expected an occupied track")


func _voices(key: String) -> int:
	var sample: AudioStream = game.sound.CUES[key]
	return game.sound._effects.filter(func(p): return p.stream == sample).size()


func check_material_mix() -> void:
	var mix = game.sound
	mix.mute(false)
	mix.unseal()
	game.load_contract(game.catalog[0], false)
	var basket = game.stage.tackle.get_node("Oranges")
	check(game.fire(basket.at) == "fruit", "Break the hanging basket")
	check(_voices("wicker") == 1 and _voices("wood") == 0, "One wicker break without a wood hit")
	tick(25)
	check(_voices("spill") == 1 and _voices("wood") == 0, "Only fruit bounces at ground contact")
	check(game.fire(basket.spill.point(8)) == "fruit", "Hit a single loose orange")
	check(_voices("orange") == 1 and _voices("wicker") == 1, "An orange cannot break the basket again")
	game.load_contract(game.catalog[2], false)
	var taxi = game.stage.street._cab
	var grille: Vector2 = taxi.transform * Vector2(226., -31.)
	check(game.fire(grille) == "steam", "Breach the radiator")
	check(
		_voices("radiator") == 1 and _voices("metal") == 0 and _voices("puncture") == 0,
		"Only the radiator foley plays on a fresh breach"
	)
	await physics_frame
	await physics_frame
	var vent = mix._effects[mix.RADIATOR_VOICE]
	game.pause(true)
	check(vent.stream_paused, "Pause holds the steam hiss")
	game.pause(false)
	check(vent.playing and not vent.stream_paused, "Resume the original pressure loss")
	tick(20)
	check(game.fire(grille) == "metal" and _voices("metal") == 1, "Repeat hit only scores the grille")
	tick(20)
	var rear: Vector2 = taxi.transform * Vector2(taxi.WHEELS[0], taxi.AXLE)
	check(game.fire(rear) == "wheel" and _voices("puncture") == 1, "Tyre still gets its own pop")
	for i in mix.VOICES:
		mix.play("glass")
	check(vent.playing and _voices("radiator") == 1, "Debris cannot steal the pressure tail")
	mix.play("lose")
	var initial: float = vent.volume_db
	mix._process(.2)
	check(vent.playing and vent.volume_db < initial, "An early result fades the pressure tail")
	mix._process(.6)
	mix.play("radiator")
	check(not vent.playing and vent.stream == null, "Result retires the hiss and blocks a relaunch")
	game.reset()
	check(game.fire(grille) == "steam" and vent.playing, "Replay restores the radiator cue")
	game.reset()
	check(not vent.playing and vent.stream == null, "Retry clears pressure immediately")
	check(
		game.fire(game.stage.street.ground(game.stage.street.STEAM)) == "steam"
		and _voices("metal") == 1 and _voices("radiator") == 0,
		"Street grate keeps its independent metal impact"
	)


func check_tokyo() -> void:
	# Neon Rain: crows on the catenary truss, a stray on the vending machines
	# and a dog behind the inn answer the first report once.
	game.load_contract(game.catalog[3], false)
	var s = game.stage
	var stamps := []
	calls.clear()
	s.cue.connect(func(key, _at):
		calls.append(key)
		stamps.append([key, s.clock + s.offset])
	)
	tick(25)
	check(s.crows.launched == INF and s.crows.visible, "Crows roost on the truss")
	check(s.crows.get_parent() == s.rail, "Crows share the railway plane")
	check(s.stray.startled == INF and s.stray.visible, "Stray on the vending machine")
	check(
		s.stray.get_parent() == s
		and s.chain.get_index() == s.spatter.awning.get_index() + 1
		and s.stray.get_index() == s.chain.get_index() + 1
		and s.stray.get_index() < s.cast[s.BACK[1]].get_index(),
		"Stray sits on the machines, behind the people on the pavement"
	)
	var widest: float = game.MID.x + game.MAX_WIDTH * .5
	check(
		s.stray.SEAT.x + s.stray.reach(s.stray.GONE).x - s.stray.TAIL > widest,
		"Stray leaves the widest view before it hides"
	)
	var path := PackedVector2Array()
	for age in range(0, 161, 2):
		path.append(s.stray.reach(age * .01))
	var drift := 0.
	var lowest := -INF
	for i in range(1, path.size()):
		drift = minf(drift, path[i].x - path[i - 1].x)
		lowest = maxf(lowest, path[i].y)
	check(drift >= 0., "Stray only ever runs right")
	check(lowest == s.stray.HOP.y, "Stray lands on the pavement and stays there")
	check(
		s.stray.SEAT.x + s.stray.reach(s.stray.DROP).x + s.stray.NOSE <= s.stray.GLASS,
		"Stray leaves the lid at the end of the right machine"
	)
	check_stray_shapes(s.stray)
	check_stray_sky(s.stray)
	# No render between these samples. Focus asks for the new silhouette
	# during stage presentation, before the next canvas redraw.
	var perch: Rect2 = s.crows.bounds()
	check(perch.has_area() and not s.crows.silhouette().is_empty(), "Flock ready before first draw")
	var first: float = s.clock + s.offset
	var kind: String = game.fire(Vector2(300., 120.))
	check(kind == "air" and game.result.is_empty(), "Live shot into the sky, Tokyo")
	check(game.fire(Vector2(300., 120.)) == "", "A blocked trigger cannot startle Tokyo twice")
	tick(8)
	check(s.crows.launched == first and s.crows.visible, "Crows lift off the truss")
	var flying: Array = s.crows.silhouette()
	var sky: Rect2 = s.crows.bounds()
	check(flying.size() == 2 and sky.end.y < perch.position.y, "Focus follows takeoff on this frame")
	if flying.size() == 2:
		var box := Rect2(flying[1][0], Vector2.ZERO)
		for vertex in flying[1]:
			box = box.expand(vertex)
		check(box == sky, "Lens and flock share a pose")
	check(s.stray.startled == first and s.stray.visible, "Stray bolts along the machines")
	check(calls.count("crows") == 1, "One caw")
	game.pause(true)
	var stopped: float = s.clock
	tick(30)
	check(s.clock == stopped and "hounds" not in calls, "Pause holds the dog in Tokyo")
	game.pause(false)
	tick(13)
	check(not game.fire(Vector2(330., 110.)).is_empty(), "Second accepted shot, Tokyo")
	tick(3)
	check(calls.count("hounds") == 1, "The dog answers once")
	check(s.crows.launched == first and s.stray.startled == first, "No second startle")
	tick(103)
	check(calls.count("hounds") == 1 and calls.count("crows") == 1, "No retrigger, Tokyo")
	check(not s.crows.visible and s.crows.departed, "Crows gone")
	check(s.crows.silhouette().is_empty() and not s.crows.bounds().has_area(), "Flock clears focus")
	check(not s.stray.visible and s.stray.gone, "Stray gone")
	game.reset()
	calls.clear()
	check(s.crows.launched == INF and s.crows.visible, "Crows back on the truss")
	check(s.stray.startled == INF and s.stray.visible and not s.stray.gone, "Stray back")
	check("hounds" not in calls and "crows" not in calls, "Silent on restart, Tokyo")
	check_platform(s, stamps)
	check_storm(s, stamps)
	check_rain_contact(s)
	check_airliner(s)


# While the airship is out the stray looks up to watch it in bouts, its head
# lifted higher than for the street or a train and higher while the ship
# is nearer. A train takes its eye, and a wash, a yawn, a shake or a fright
# breaks the look. Every pose on the way still triangulates.
func check_stray_sky(stray) -> void:
	var Airship = stray.AIRSHIP
	var only_out := true
	var bouts := 0
	var was := false
	var last := 0.
	var smooth := true
	var highest := 0.
	var street := 0.
	var broken := 0
	var clean := true
	for i in 2400:
		var t := i * .1
		var up: float = stray.skyward(t)
		only_out = only_out and (up == 0. or Airship.in_sight(t))
		smooth = smooth and absf(up - last) < .2
		last = up
		if up > .5 and not was:
			bouts += 1
		was = up > .5
		var sit: Dictionary = stray.sitting(t)
		if sit.sky > .9:
			highest = maxf(highest, sit.nod)
		elif up == 0. and sit.wash < .01 and sit.gape < .01 and sit.fear < .01 and sit.shiver < .01:
			street = maxf(street, sit.nod)
		broken += int(Geometry2D.triangulate_polygon(sit.body).is_empty())
		var train := fposmod(t, stray.RAIL.PERIOD)
		var busy: bool = sit.wash > .9 or sit.gape > .9 or sit.fear > .9 or sit.shiver > .9 or (train > .75 and train < 2.3)
		clean = clean and (not busy or sit.sky <= .1)
	check(
		only_out and smooth and bouts >= 5,
		"The stray looks up only while the airship is out from behind the inn, in %d bouts that ease in and out" % bouts
	)
	check(
		highest > street + .08 and broken == 0,
		"Watching the airship it lifts its head higher than for the street or a train (%.2f against %.2f)" % [highest, street]
	)
	check(clean, "A train, a wash, a yawn, a shake or a fright breaks its look at the sky")
	var near: float = stray.elevation(Airship.LEG.x + 3.)
	var far: float = stray.elevation(Airship.LEG.x + Airship.LEG.y)
	check(near > far and far > .3, "It looks up more steeply while the airship is nearer")


# Every outline the stray paints must triangulate, or the canvas drops it.
# NOSE bounds the gallop along the lids and TAIL the sprint once landed.
func check_stray_shapes(stray) -> void:
	var broken := 0
	for i in 1500:
		var sit: Dictionary = stray.sitting(i * .02, float(i % 5) * .25)
		for key in ["body", "tail"]:
			broken += int(Geometry2D.triangulate_polygon(sit[key]).is_empty())
	var front := -INF
	var back := INF
	for i in range(roundi(stray.RUN * 100.), roundi(stray.GONE * 100.)):
		var age := i * .01
		var pose: Dictionary = stray.stride(age, stray.leap(age).x)
		var xs := PackedFloat32Array()
		for key in ["body", "neck", "skull", "tail"]:
			broken += int(Geometry2D.triangulate_polygon(pose[key]).is_empty())
			for v in pose[key]:
				xs.append(v.x)
		for leg in pose.far + pose.near:
			for piece in leg[0]:
				for v in piece:
					xs.append(v.x)
			for j in leg[1].size():
				xs.append(leg[1][j].x + leg[2][j])
				xs.append(leg[1][j].x - leg[2][j])
		if age < stray.DROP:
			front = maxf(front, Array(xs).max())
		elif age >= stray.LAND + .12:
			back = minf(back, Array(xs).min())
	check(broken == 0, "Every stray outline triangulates, %d broken" % broken)
	check(front <= stray.NOSE, "Stray reaches %.1f ahead along the lids" % front)
	check(-back <= stray.TAIL, "Stray trails %.1f behind on the pavement" % -back)
	# Idle life: the stray watches each train and now and then shakes the
	# rain off its head, flinging drops clear of its body.
	var Stray = stray.get_script()
	var shaking := 0
	var flung := 0
	var inside := 0
	for i in 4600:
		var t := i * .02
		if Stray.shake(t) < 0.:
			continue
		shaking += 1
		var sit: Dictionary = stray.sitting(t)
		for drop in stray.flung(t, sit.nod, sit.breath):
			flung += 1
			inside += int(Geometry2D.is_point_in_polygon(drop[1], sit.body))
	check(
		shaking > 0 and shaking < 4600 * .03 and flung > 0 and inside == 0,
		"Stray shakes off the rain now and then, %d of %d drops on its body" % [inside, flung]
	)
	# While the airship waits behind the inn, so the sky holds nothing.
	var watching: Dictionary = stray.sitting(Stray.RAIL.PERIOD * 12. + 1.5)
	var idle: Dictionary = stray.sitting(Stray.RAIL.PERIOD * 12. + 8.)
	check(
		watching.nod > idle.nod + .07 and idle.sky == 0. and watching.sky == 0.,
		"Stray lifts its head to watch the train go over"
	)
	# Thunder pins its ears and drops it low with the tail drawn in, then it
	# settles. The muffled roll from inside the cloud frightens it less.
	var Storm = Stray.STORM
	var roll: float = Storm.strike_time(0) + Storm.delay(0)
	check(Stray.cower(roll - .05) == 0. and Stray.cower(roll + 3.2) == 0., "Stray calm between rolls")
	# A tail curled round the paws after a wash stays curled through a
	# fright, so measure the tail on a roll that comes while it hangs.
	var hung := 0
	while Stray.settle(roll + .3) > 0. or Stray.settle(roll + 5.5) > 0.:
		hung += 1
		roll = Storm.strike_time(hung) + Storm.delay(hung)
	var scared: Dictionary = stray.sitting(roll + .3)
	var calm: Dictionary = stray.sitting(roll + 5.5)
	check(
		scared.fear > .9 and scared.crouch > .5 and scared.shiver > .9 and calm.fear == 0.,
		"Thunder drops the stray low with its ears pinned"
	)
	var heights := []
	for pose in [scared, calm]:
		var top := INF
		for v in pose.body:
			top = minf(top, v.y)
		var hang := -INF
		for v in pose.tail:
			hang = maxf(hang, v.y)
		heights.append(Vector2(top, hang))
	check(
		heights[0].x > heights[1].x + 1.5 and heights[0].y < heights[1].y - 4.,
		"Cowering, the stray sits %.1f lower and draws its tail in by %.1f" % [
			heights[0].x - heights[1].x, heights[1].y - heights[0].y
		]
	)
	var muffled: float = Stray.cower(Storm.strike_time(2) + Storm.delay(2) + .3)
	check(muffled > .4 and muffled < .7, "The roll from inside the cloud frightens it less")
	var torn := 0
	for i in 160:
		var sit: Dictionary = stray.sitting(roll + i * .02)
		for key in ["body", "tail"]:
			torn += int(Geometry2D.triangulate_polygon(sit[key]).is_empty())
	check(torn == 0, "Every cowering outline triangulates, %d broken" % torn)
	# Now and then it yawns: the head tips back and the jaw drops open.
	var mid: float = Stray.YAWN.x + Stray.YAWN.z * .55
	var open: Dictionary = stray.sitting(mid)
	var again: Dictionary = stray.sitting(mid + Stray.YAWN.y)
	var shut: Dictionary = stray.sitting(mid - 3.)
	var jumpy: Dictionary = stray.sitting(mid, 1.)
	check(
		Stray.yawn(Stray.YAWN.x - .1) == 0. and Stray.yawn(mid) > .95
		and Stray.yawn(Stray.YAWN.x + Stray.YAWN.z + .05) == 0. and open.gape > .9 and again.gape > .9
		and shut.gape == 0. and jumpy.gape == 0. and shut.mouth.is_empty() and open.nod > shut.nod + .1,
		"The stray yawns now and then, tipping its head back, but never when startled"
	)
	var gaping := 0
	for i in 100:
		var sit: Dictionary = stray.sitting(Stray.YAWN.x + i * .02)
		for key in ["body", "tail"]:
			gaping += int(Geometry2D.triangulate_polygon(sit[key]).is_empty())
		if not sit.mouth.is_empty():
			gaping += int(Geometry2D.triangulate_polygon(sit.mouth).is_empty())
	check(gaping == 0, "Every yawning outline triangulates, %d broken" % gaping)
	# Now and then it washes: a paw comes up under the mouth for a few licks,
	# then wipes up over the face, never through a shake, a yawn or a train.
	var first: float = Stray.GROOM.x
	var clash := 0
	var washing := 0
	for i in 8000:
		var t := i * .05
		if Stray.groom(t) < 0.:
			continue
		washing += 1
		var train := fposmod(t, Stray.RAIL.PERIOD)
		clash += int(Stray.shake(t) >= 0. or Stray.yawn(t) > 0. or train < 3.1)
	check(
		Stray.groom(first - .1) < 0. and Stray.groom(first + 1.) > 0. and Stray.groom(first + Stray.GROOM.z + .05) < 0.
		and Stray.groom(first + Stray.GROOM.y + 1.) < 0. and Stray.groom(first + 2. * Stray.GROOM.y + 1.) > 0.,
		"The stray washes on its timetable and skips a wash a shake would break into"
	)
	check(washing > 200 and clash == 0, "No wash runs through a shake, a yawn or a passing train (%d clashes)" % clash)
	var licking: Dictionary = stray.sitting(first + .3 * Stray.GROOM.z)
	var wiping: Dictionary = stray.sitting(first + .705 * Stray.GROOM.z)
	var resting: Dictionary = stray.sitting(first - 1.)
	var startled_wash: Dictionary = stray.sitting(first + .3 * Stray.GROOM.z, 1.)
	var mouth_at: Vector2 = stray._posed(Vector2(-9.4, -15.1), 1., licking.nod, 0., licking.breath)
	var eye_at: Vector2 = stray._posed(Vector2(-8.1, -16.9), 1., wiping.nod, 0., wiping.breath)
	var near_mouth := INF
	for v in licking.paw:
		near_mouth = minf(near_mouth, v.distance_to(mouth_at))
	var top := INF
	for v in wiping.paw:
		top = minf(top, v.y)
	check(
		licking.wash > .99 and near_mouth < 1.3 and licking.nod < resting.nod - .1
		and resting.paw.is_empty() and startled_wash.paw.is_empty(),
		"Washing, the stray bows its head to lick a paw held under its mouth, %.2f away" % near_mouth
	)
	check(top < eye_at.y - 1., "The wipe carries the paw up over the eye toward the ear")
	var flicks := Vector2.ZERO
	var scrubbed := 0
	for i in 90:
		var sit: Dictionary = stray.sitting(first + i * .05)
		flicks.x = maxf(flicks.x, sit.tongue)
		flicks.y += int(sit.tongue < .05 and sit.wash > .99)
		for key in ["body", "tail", "paw"]:
			if sit[key].size() > 0:
				scrubbed += int(Geometry2D.triangulate_polygon(sit[key]).is_empty())
	check(flicks.x > .9 and flicks.y > 10., "The tongue flicks out to the paw on each lick")
	check(scrubbed == 0, "Every washing outline triangulates, %d broken" % scrubbed)
	# As it settles after a wash it curls its tail round its paws, holds it
	# and lets it go long before the next. A wash it skips brings no curl.
	var ends: float = first + Stray.GROOM.z
	var curl_on := INF
	var curl_off := -INF
	var curl_most := 0.
	for i in 1600:
		var t: float = first + i * .01
		var amount: float = Stray.settle(t)
		if amount > 0.:
			curl_on = minf(curl_on, t)
			curl_off = maxf(curl_off, t)
		curl_most = maxf(curl_most, amount)
	check(
		curl_on >= ends - .5 and curl_on <= ends + .1 and curl_most == 1. and curl_off - curl_on > 9.
		and curl_off < first + Stray.GROOM.y - 30. and Stray.settle(first - .5) == 0.,
		"After a wash the stray curls its tail round its paws for a while, then lets it go"
	)
	var skipped := 1
	while skipped < 40 and Stray.groom(Stray.GROOM.x + skipped * Stray.GROOM.y + Stray.GROOM.z * .5) >= 0.:
		skipped += 1
	check(
		skipped < 40 and Stray.settle(Stray.GROOM.x + skipped * Stray.GROOM.y + Stray.GROOM.z + 2.) == 0.,
		"A wash it skips brings no curl"
	)
	var lowest := func(shape: PackedVector2Array) -> float:
		var low := -INF
		for v in shape:
			low = maxf(low, v.y)
		return low
	var wrapped: Dictionary = stray.sitting(ends + 4.)
	var ahead := INF
	for v in wrapped.tail:
		ahead = minf(ahead, v.x)
	check(
		wrapped.curl == 1. and lowest.call(wrapped.tail) < .15 and ahead < -9.
		and resting.curl == 0. and lowest.call(resting.tail) > 10.,
		"Curled, the tail lies on the lid round the front paws instead of hanging over the glass"
	)
	var coiled := 0
	for i in 600:
		coiled += int(Geometry2D.triangulate_polygon(stray.sitting(ends - .5 + i * .02).tail).is_empty())
	check(coiled == 0, "Every curling tail outline triangulates, %d broken" % coiled)
	var tucked := {}
	for k in 12:
		var thunder: float = Stray.STORM.strike_time(k) + Stray.STORM.delay(k) + .3
		if tucked.is_empty() and Stray.settle(thunder) == 1. and Stray.cower(thunder) > .9:
			tucked = stray.sitting(thunder)
	check(
		not tucked.is_empty() and tucked.fear > .9 and lowest.call(tucked.tail) < .15,
		"Curled up, the stray keeps its tail curled through a roll of thunder"
	)


func check_platform(s, stamps: Array) -> void:
	# One approach phrase 2.4 s ahead of each train, alternating with the
	# direction of travel.
	game.reset()
	stamps.clear()
	tick(600)
	var rails := stamps.filter(func(e): return e[0] == "rail")
	var chimes := stamps.filter(func(e): return e[0].begins_with("chime_"))
	check(rails.size() == 3 and chimes.size() == 2, "One phrase before each train")
	for c in chimes:
		var next := rails.filter(func(e): return e[1] > c[1])
		check(not next.is_empty() and absf(next[0][1] - c[1] - s.CALL) < .1, "Phrase leads the train")
	check(chimes.size() == 2 and chimes[0][0] != chimes[1][0], "Phrases alternate with direction")


func check_storm(s, stamps: Array) -> void:
	# The bolt, the glow and the roll of thunder all follow the stage clock.
	var storm = s.rail._bay.storm
	var Storm = s.Storm
	var strike: float = Storm.strike_time(0)
	check(Storm.latest(strike - .01) == -1 and Storm.latest(strike) == 0, "First strike")
	game.reset()
	s.offset = strike - .02
	stamps.clear()
	tick(1)
	check(storm.flash > .3 and storm._k == 0, "Lightning lights the bay")
	var towers = s.rail._bay._towers
	var steam = towers.rooftops._steam
	check(
		is_equal_approx(steam.flash, minf(storm.flash, 1.))
		and steam.source.is_equal_approx(storm.centre() - towers.position),
		"The strike shines through the rooftop steam, from where it struck"
	)
	tick(30)
	check(storm.flash < .002 and steam.flash < .002, "Flash settles")
	s.offset = strike + Storm.delay(0) - .5 - s.clock
	tick(20)
	var thunder := stamps.filter(func(e): return e[0] == "thunder")
	check(thunder.size() == 1, "One roll of thunder per strike")
	check(
		thunder.size() == 1 and absf(thunder[0][1] - strike - Storm.delay(0)) < .06,
		"Thunder trails the flash"
	)
	game.reset()
	game.impact.reduced = true
	s.offset = strike - .02
	var peak := 0.
	for i in 30:
		tick(1)
		peak = maxf(peak, storm.flash)
	check(peak > 0. and peak <= .2 and storm._quiet, "Reduce flashes keeps one dim glow")
	game.impact.reduced = false
	game.reset()


# Rain contact: every splash is a function of the stage clock, lands only
# on open surfaces and never on anything a player could shoot.
func check_rain_contact(s) -> void:
	game.reset()
	tick(4)
	var sp = s.spatter
	check(
		sp.get_parent() == s and sp.get_index() == s.district.front.get_index() + 1
		and sp.get_index() < s.cast[s.FORE[0]].get_index(),
		"Rain contact paints between the inn's front and the pavement"
	)
	check(
		sp.awning.get_parent() == s and sp.awning.get_index() == s.kitchen.front.get_index() + 1,
		"Awning splashes sit just above the counter"
	)
	check(
		sp.back.get_parent() == s and sp.back.get_index() < s.cast[s.BACK[0]].get_index(),
		"Stair roof splashes stay behind the cast"
	)
	check(
		sp.train.get_parent() == s.rail and sp.dent.get_parent() == s.rail
		and sp.dent.get_index() == s.crows.get_index() + 1
		and sp.train.get_index() == sp.dent.get_index() + 1,
		"Train roof splashes share the railway plane, over the dents in the roof's sheen"
	)
	check(
		sp.dent.material.blend_mode == CanvasItemMaterial.BLEND_MODE_SUB
		and sp.train.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
		"Dents take light away and crowns add it"
	)
	var t: float = s.clock + s.offset
	var first := _spatter(sp, s, t)
	_spatter(sp, s, t + .37)
	var again := _spatter(sp, s, t)
	check(not first[0].is_empty() and first == again, "Splashes follow the stage clock")
	# Every site stays inside its strip's bounds and away from the props.
	var housing := Rect2(405, 318, 13, 28).grow(4.)
	var blade: Rect2 = s.district.BLADE.grow(3.)
	var lamps: Array = preload("res://missions/tokyo/gallery_ink.gd").LAMPS
	var strays := 0
	var props := 0
	var perch := 0
	for strip in sp._front + sp._back + sp._tiles + sp._steel:
		for i in 61:
			for j in 11:
				sp._perched = true
				var at: Vector2 = sp._site(strip, lerpf(strip.span.x, strip.span.y, i / 60.), j / 10.)
				if at == Vector2.INF:
					continue
				strays += int(not strip.bounds.has_point(at))
				props += int(housing.has_point(at) or blade.has_point(at))
				for lamp in lamps:
					props += int(at.distance_to(lamp) < 9.)
				perch += int(strip.trim == sp.TRUSS and at.x > 180. and at.x < 252.)
	check(strays == 0, "Splash sites stay inside their strips, %d astray" % strays)
	check(props == 0, "No splash lands on a prop, %d found" % props)
	check(perch == 0, "The crows' perch stays dry while they roost")
	sp._perched = false
	var truss = sp._steel[0]
	check(
		sp._site(truss, (214. - truss.a.x) / (truss.b.x - truss.a.x), 0.) != Vector2.INF,
		"Rain reaches the perch once the crows have gone"
	)
	# The motor car's collector stays dry: drops on the roof skip its base.
	var wet := 0
	var collector := 0
	for serial in 3:
		for i in 501:
			var spot: Vector2 = sp.roof_site(serial, i / 500.)
			if spot == Vector2.INF:
				continue
			wet += 1
			collector += int(serial == 1 and spot.x + 223. > 165. and spot.x + 223. < 241.)
	check(wet > 1300 and collector == 0, "Coach roofs wet, the collector's base dry")
	var landed := 0
	# Drips leave the deck's edge and land on the kerb.
	var drop := sqrt(2. * (sp.KERB - sp.DECK - 2.) / sp.FALL)
	check(drop > .4 and drop < .7, "Drips fall for about half a second")
	for spot in sp.DRIPS:
		landed += int(spot.x > -300. and spot.x < 480.)
	check(landed == sp.DRIPS.size(), "Every drip falls across the arcade mouth")
	check_wet_edges(sp, s.rail._shops)


func check_wet_edges(sp, shops) -> void:
	var samples = sp.Layer.new()
	var flash: float = sp._flash
	sp._flash = 1.
	sp._glints(samples, sp._front)
	sp._flash = flash
	var valid: bool = not samples._xy.is_empty()
	for v in samples._xy:
		valid = valid and v.is_finite()
	check(valid, "A lightning glint clipped by the karaoke sign keeps the rain batch finite")
	samples.free()

	# At this age only the beads remain. A moving roof shifts the whole
	# bead by slip * age, its trail by the slip at the start of the stroke.
	var still = sp.Layer.new()
	var moving = sp.Layer.new()
	var age := .11
	sp._crown(still, Vector2.ZERO, age, 1., Color.WHITE, 0., 2, .31)
	sp._crown(moving, Vector2.ZERO, age, 1., Color.WHITE, -64., 2, .31)
	check(
		still._xy.size() >= 6 and moving._xy.size() >= 6
		and is_equal_approx(still._xy[4].x - moving._xy[4].x, 64. * age)
		and is_equal_approx(still._xy[1].x - moving._xy[1].x, 64. * (age - .018)),
		"Carriage slip affects rain beads and trails exactly once"
	)
	still.free()
	moving.free()

	# Isolate a single drip above the arcade's second lamp, just as it
	# releases. Break the lamp without moving the train or the clock.
	var stamp: float = sp._t
	var spot: Vector3 = sp.DRIPS[7]
	var view := Rect2(spot.x - 8., sp.DECK - 5., 16., 30.)
	sp._t = (1.62 - spot.z) * spot.y + .001
	var lit = sp.Layer.new()
	var dim = sp.Layer.new()
	sp._drips(lit, view, 2)
	shops._broken[1] = true
	sp._drips(dim, view, 2)
	shops._broken.erase(1)
	sp._t = stamp
	check(lit._xy.size() == 13, "One six-vertex trail and one bead remain at release")
	check(lit._xy == dim._xy and lit._tints != dim._tints, "Drip light follows a broken arcade lamp")
	lit.free()
	dim.free()


func _spatter(sp, s, t: float) -> Array:
	sp._t = -1.
	sp.present(t, s)
	var out := []
	for layer in [sp, sp.train, sp.dent, sp.back, sp.awning]:
		layer._xy = PackedVector2Array()
		layer._tints = PackedColorArray()
		layer._tri = PackedInt32Array()
		layer.painter.call(layer)
		out.append(layer._xy)
		out.append(layer._tints)
		layer._xy = PackedVector2Array()
		layer._tints = PackedColorArray()
		layer._tri = PackedInt32Array()
	return out


# The airliners keep to a timetable on the stage clock and to open sky.
func check_warning_lamps(s) -> void:
	# The skyline paints itself, and publishes its lamps, on a drawn frame.
	for i in 3:
		await process_frame
	var city = s.rail._bay
	var total := 0
	var shared := 0
	for plane in [city._bay, city._towers]:
		check(
			plane.warnings.size() == 2
			and plane.warnings.all(func(w): return w.get_parent() == plane),
			"Each skyline plane flashes its own lamps over its towers"
		)
		for w in plane.warnings:
			total += w.lamps.size()
		shared += plane.warnings[0].lamps.size()
	check(
		city._bay.warnings[0].lamps.size() >= 15 and city._towers.warnings[0].lamps.size() >= 10,
		"Obstruction lamps across the far and near towers, %d in all" % total
	)
	check(shared > total * .55, "Most of the city's lamps flash together, %d of %d" % [shared, total])
	var clear := true
	for w in city._bay.warnings:
		for each in w.lamps:
			var at: Vector2 = each[0]
			var half := 3.
			if at.y > 211.:
				half = 3.17 + pow((at.y - 211.) / 137.2, 2.45) * 36.
			if at.y > 150. and absf(at.x - 311.) < half:
				clear = false
	for w in city._towers.warnings:
		for each in w.lamps:
			var at: Vector2 = each[0]
			var y := at.y - 224.
			if y > 0. and y < 140.:
				var a := 20. * sqrt(maxf(0., 1. - pow((y - 88.) / 99., 2.)))
				if absf(at.x - 222.) < a:
					clear = false
	check(clear, "No lamp shows through the tower lattice or the glass spire")
	var lowest := -INF
	var hud := false
	for plane in [city._bay, city._towers]:
		for w in plane.warnings:
			for each in w.lamps:
				var at: Vector2 = each[0]
				lowest = maxf(lowest, at.y)
				hud = hud or (at.x < 475. and at.y < 100.) or (at.x < 245. and at.y < 178.)
	check(lowest < 300. and not hud, "Lamps stay on the rooftops, clear of the HUD")
	var w0 = city._towers.warnings[0]
	var on := 0
	var peak := 0.
	var floor_ := INF
	for i in 120:
		var f: float = w0.flash(i / 60., w0.clock)
		on += int(f > .5)
		peak = maxf(peak, f)
		floor_ = minf(floor_, f)
	check(
		peak > .99 and floor_ == 0. and on > 24 and on < 60
		and absf(w0.flash(.4, w0.clock) - w0.flash(2.4, w0.clock)) < .001,
		"Lamps flash thirty times a minute and go dark between flashes"
	)
	city._towers.pulse(7.3, true)
	city._bay.pulse(.1, true)
	check(
		[city._bay, city._towers].all(func(plane): return plane.warnings.all(
			func(w): return w.modulate.a == .5)),
		"Reduced flashes hold the lamps steady"
	)
	city._towers.pulse(7.3, false)
	city._bay.pulse(.1, false)
	var scud = city.scud
	var Scud = scud.get_script()
	var squall = city.squall
	check(
		city.airship.get_index() == city._beacon.get_index() + 1 and squall.get_index() == city.airship.get_index() + 1
		and scud.get_index() == squall.get_index() + 1 and scud.get_index() == city._towers.get_index() - 1,
		"Rain curtains and scud pass in front of the far city, the tower top and the airship, behind the near towers"
	)
	var lap: float = Scud.SPAN / Scud.SPEED
	var seam := absf(Scud.slide(3.7) - Scud.slide(3.7 + lap)) < .01
	var covered := true
	for i in 200:
		var shift: float = Scud.slide(i * lap / 200.)
		covered = covered and Scud.LEFT + shift < -460. and Scud.LEFT + 2. * Scud.SPAN + shift > 900.
	check(seam and covered, "Scud repeats seamlessly and always covers the widest view")
	check_squall(squall)


# Curtains of rain cross the bay from the right on the wind, thicken and
# lean in the gusts, light up in a flash and leave clear spells between.
func check_squall(squall) -> void:
	var Squall = squall.get_script()
	var first: float = Squall.middle(0., 0)
	var later: float = Squall.middle(60., 0)
	check(
		first > 300. and first < 700. and first - later > 400. and first - later < 700.,
		"A rain curtain crosses the bay in the first minute"
	)
	# The curtains only come round where nobody can see them, and the view
	# is now veiled and now clear.
	var hidden_round := true
	var veiled := 0
	var clear := 0
	var steps := 6000
	for i in steps:
		var t := i * .1
		var any := false
		for k in Squall.CURTAINS.size():
			var half: float = Squall.CURTAINS[k][0] * .5
			var x: float = Squall.middle(t, k)
			var next: float = Squall.middle(t + .1, k)
			if next > x:
				hidden_round = hidden_round and x + half < -60. and next - half > 640.
			any = any or (x + half > 0. and x - half < 530.)
		veiled += int(any)
		clear += int(not any)
	check(
		hidden_round and veiled > steps * .5 and clear > steps * .05,
		"Curtains come round out of sight, and the bay clears between them"
	)
	# Gusts lean and thicken them; a flash lights them; reduced flashes hold
	# them still and steady.
	var lean := []
	var thick := []
	for i in 80:
		squall.present(i * .25, 0., false)
		lean.append(squall.curtains[0].skew)
		thick.append(squall.curtains[0].modulate.a)
	squall.present(20., 1., false)
	var flashed: Color = squall.curtains[0].modulate
	squall.present(20., 0., false)
	var dark: Color = squall.curtains[0].modulate
	squall.present(5., 0., true)
	var held: Vector2 = squall.curtains[0].position
	var held_lean: float = squall.curtains[0].skew
	squall.present(25., 0., true)
	var still: bool = squall.curtains[0].position == held and squall.curtains[0].skew == held_lean
	squall.present(0., 0., false)
	check(
		lean.max() - lean.min() > .05 and lean.min() > 0. and thick.max() - thick.min() > .3
		and flashed.b > dark.b + .5 and flashed.a > dark.a and still
		and is_equal_approx(held_lean, Squall.LEAN),
		"Gusts lean and thicken the curtains, a flash lights them, reduced flashes hold them"
	)
	var painted := true
	for curtain in squall.curtains:
		painted = painted and curtain.across(0.) == 1. and curtain.across(1.) == 0. and curtain.down(0.) == 0.
	check(painted, "Each curtain fades out at its edges and under the cloud base")


func check_airliner(s) -> void:
	var city = s.rail._bay
	var air = city.airliner
	check(
		air.get_parent() == city and air.get_index() == city._bay.get_index() + 1
		and air.get_index() < city._towers.get_index(),
		"Airliners fly above the far ridge and behind the towers"
	)
	var Air = air.get_script()
	check(Air.flights(Air.SERVICES[0][4] - .01).is_empty(), "Empty sky before the first arrival")
	var arrival: Array = Air.flights(24.8)
	check(
		arrival.size() == 1 and arrival[0].arriving and absf(arrival[0].nose.x - 427.) < 30.,
		"The arrival crosses the moon"
	)
	var high := INF
	var low := -INF
	var both := 0
	var gap := INF
	for i in 1200:
		var t := i * .1
		var sky: Array = Air.flights(t)
		both += int(sky.size() == 2)
		for leg in sky:
			if leg.nose.x < 530.:
				high = minf(high, leg.nose.y)
				low = maxf(low, leg.nose.y if leg.arriving else -INF)
		if sky.size() == 2:
			gap = minf(gap, sky[0].nose.distance_to(sky[1].nose))
	check(high > 100. and low < 185., "Arrivals stay in open sky, %.0f to %.0f" % [high, low])
	check(both > 0 and gap > 60., "Two aircraft never close on each other, %.0f apart" % gap)
	var west: Transform2D = Air.pose(arrival[0])
	check(west.determinant() < 0. and (west * Vector2(0, 1) - west.origin).y > 0., "Belly down flying west")
	# Reduced flashes: the beacon and strobes swell slowly.
	air._reduced = true
	var steepest := 0.
	var previous: float = air._beat(0., Air.STROBE, .035)
	for i in range(1, 600):
		var beat: float = air._beat(i / 60., Air.STROBE, .035)
		steepest = maxf(steepest, absf(beat - previous))
		previous = beat
	air._reduced = false
	check(steepest < .02, "Reduced flashes swell the strobes slowly")
	var peak := 0.
	for i in 200:
		peak = maxf(peak, air._beat(i * .007, Air.STROBE, .035))
	check(peak > .95, "Strobes flash at full strength")


func check_aircraft_mix(s) -> void:
	var mix = game.sound
	mix.mute(false)
	mix.unseal()
	mix._process(.5)
	var view: Transform2D = s.rail._bay.airliner.global_transform
	check(mix.JET.loop and mix.JET.get_length() > 10., "Seamless aircraft bed")
	mix.aircraft(14., view, true)
	check(mix._jet_gain.is_empty() or mix._jet_gain[0] == 0., "Arrival still behind the stairs")
	mix.aircraft(16., view, true)
	var entering: float = mix._jet_gain[0]
	s.offset = 39. - s.clock
	game.refresh()
	mix._process(.05)
	var jet = mix._jets[0]
	var sky: float = jet.volume_db
	check(jet.playing and mix._jet_gain[0] > entering and entering > 0., "Arrival swells in open sky")
	check(jet.bus == mix._weather and sky < mix._rain.volume_db - 5., "Aircraft beneath rain")
	var now: Vector2 = view * s.rail._bay.airliner.flights(39.)[0].nose
	var heard: Vector2 = view * s.rail._bay.airliner.flights(39. - mix.JET_LAG)[0].nose
	var mid := root.get_visible_rect().get_center()
	check(
		heard.x > now.x and is_equal_approx(jet.global_position.x, lerpf(mid.x, heard.x, .55)),
		"Sound trails the passing aircraft"
	)
	for cue in ["chime_a", "chime_b", "thunder"]:
		mix.play(cue)
		mix._process(.05)
		check(jet.volume_db <= sky - 10., "Aircraft ducks under " + cue)
		mix._process(7.)
		check(is_equal_approx(jet.volume_db, sky), "Roar returns after " + cue)
	mix.aircraft(54., view, true)
	check(mix._jets[1].playing and jet.playing, "Two services overlap")
	# Positional voices are submitted on the next physics frame.
	await physics_frame
	await physics_frame
	mix.pause_scene(true)
	check(jet.stream_paused and mix._jets[1].stream_paused, "Pause holds both engines")
	mix.pause_scene(false)
	mix.aircraft(54., view, false)
	check(not jet.playing and not mix._jets[1].playing, "Immediate silence before a delayed result cue")
	mix.aircraft(54., view, true)
	mix.play("win")
	mix.aircraft(54., view, true)
	check(not jet.playing and not mix._jets[1].playing, "No service starts after a result")
	game.reset()


# The expressway, the video screen, the neon, the steam, the glare and
# the sheet lightning across the bay. All scenery, all on the stage clock.
func check_bay_life(s) -> void:
	var city = s.rail._bay
	var road = city.expressway
	var Road = road.get_script()
	check(
		road.get_parent() == city and road.get_index() == city.mist.get_index() + 1
		and city.mist.get_index() == city._towers.get_index() + 1
		and road.get_index() == city.get_child_count() - 1 and city.get_index() < s.rail._steel.get_index(),
		"The expressway runs in front of the waterfront and its mist, and behind the railway"
	)
	var west: float = Road.slide(10.5, Road.NEAR_SPEED) - Road.slide(10., Road.NEAR_SPEED)
	road.present(10., Vector2.ZERO)
	var east_from: float = road.far.position.x
	road.present(10.5, Vector2.ZERO)
	check(west < 0. and road.far.position.x > east_from, "Near traffic heads west, far traffic east")
	var seam := true
	for lane in [[Road.NEAR_SPEED, 3.1], [Road.FAR_SPEED, 7.9]]:
		var lap: float = Road.SPAN / lane[0]
		seam = seam and absf(Road.slide(lane[1], lane[0]) - Road.slide(lane[1] + lap, lane[0])) < .01
	var covered := true
	for i in 120:
		var shift: float = Road.slide(i * .37, Road.NEAR_SPEED)
		for drift in [-1., 1.]:
			var left: float = (-400. - Road.ORIGIN.x - drift * 8.) / Road.SIZE
			var right: float = (760. - Road.ORIGIN.x - drift * 8.) / Road.SIZE
			covered = covered and Road.LEFT + shift <= left and Road.LEFT + 2. * Road.SPAN + shift >= right
	check(seam and covered, "Traffic repeats seamlessly and fills the widest view")
	var lights := 0
	for lane in [road.near, road.far]:
		lights += lane._glows.size()
	check(lights > 150, "Two carriageways of traffic, %d lamps lit" % lights)
	var band := true
	for x in range(-400, 761, 20):
		var u: float = (x - Road.ORIGIN.x) / Road.SIZE
		var deck: float = Road.ORIGIN.y + Road.SIZE * Road.level(u)
		var top: float = Road.ORIGIN.y + Road.SIZE * (Road.level(u) - 15.)
		band = band and deck > 405. and deck < 445. and top > 395.
	check(band, "The deck and its gantry sit in the gap under the truss")
	road.present(10., Vector2.ZERO, .7)
	var flashed: bool = road.sheen.visible and road.gleam.visible and absf(road.sheen.modulate.a - .7) < .001
	road.present(10., Vector2.ZERO, 0.)
	check(
		flashed and not road.sheen.visible and not road.gleam.visible
		and road.gleam.get_index() == road.get_child_count() - 1
		and road.sheen.get_index() < road.far.get_index(),
		"Lightning flashes in the wet road under the traffic and along the near parapet"
	)
	var cabs := true
	for lane in [road.far, road.near]:
		var taxis: int = lane.kinds.count(lane.TAXI)
		var saloons: int = taxis + lane.kinds.count(lane.CAR)
		var half: int = lane.kinds.size() / 2
		cabs = cabs and taxis >= 2 and taxis * 4 >= saloons and taxis * 2 <= saloons
		cabs = cabs and lane.kinds.slice(0, half) == lane.kinds.slice(half)
	check(cabs, "Taxis with their roof lamps run in both directions, the same in each repeat")
	var panels: Array = road.near.panels
	var boxed: bool = panels.size() == 2 and road.far.panels.is_empty() and absf(panels[1].x - panels[0].x - Road.SPAN) < .001
	for copy in panels.size():
		# The first truck that starts in this repeat carries the panel.
		var first := -1
		for i in road.near.kinds.size():
			var start: float = road.near.starts[i]
			if road.near.kinds[i] == road.near.TRUCK and start >= Road.LEFT + copy * Road.SPAN and start < Road.LEFT + (copy + 1) * Road.SPAN:
				first = i
				break
		var each: Vector2 = panels[copy]
		boxed = (
			boxed and first >= 0 and each.x > road.near.starts[first]
			and each.y <= road.near.starts[first] + road.near.lengths[first] + .001 and each.y - each.x > 6.
		)
	check(boxed, "The first truck in each repeat of the near lane carries the screen's soda on a lit panel")
	check_art_truck(road)
	check_car_carrier(road)
	check_mixer(road)
	check_beams(road)
	check_sight(road)
	check_out_of_service(road)
	var towers = city._towers
	var screen = towers.billboard
	var Screen = screen.get_script()
	var rect: Rect2 = Screen.RECT
	check(
		screen.get_parent() == towers and towers.warnings.all(func(w): return w.get_index() < screen.get_index())
		and rect.position.x > 437. and rect.end.x < 479. and rect.position.y > 243. and rect.end.y < 296.,
		"The video screen hangs on the face of the tower under the crane"
	)
	var shown := []
	shown.resize(Screen.SHOWS)
	shown.fill(0)
	var single := true
	var blended := 0
	var samples: int = 125 * Screen.SHOWS
	for i in samples:
		var t: float = i * Screen.turn() * Screen.SHOWS / samples
		screen.present(t, false)
		var lit: Array = screen.programmes.filter(func(p): return p.visible)
		if lit.size() == 1:
			single = single and lit[0].modulate.a == 1.
			shown[screen.programmes.find(lit[0])] += 1
		else:
			blended += 1
	check(
		Screen.SHOWS == 8 and shown.all(func(n): return n > 100) and single and blended > 0
		and blended < 15 * Screen.SHOWS,
		"The screen holds each of its eight programmes and cross-fades between them"
	)
	# The radar's loop steps the storm's band across the bay towards the
	# city, heavier frame by frame, and holds its loop_latest frame a moment;
	# reduced flashes hold the loop_latest frame.
	var radar = screen.programmes[screen.Programme.RADAR]
	var Echo = Screen.Echo
	var loop_frames: Array = []
	for i in 200:
		loop_frames.append(Echo.frame_at(i * .05))
	var loop_steps := true
	for i in range(1, loop_frames.size()):
		loop_steps = loop_steps and (loop_frames[i] == loop_frames[i - 1] or loop_frames[i] == (loop_frames[i - 1] + 1) % Echo.FRAMES)
	var loop_holds: bool = loop_frames.count(Echo.FRAMES - 1) > loop_frames.count(0)
	var loop_marches: bool = Echo.heart(Echo.FRAMES - 1).distance_to(screen.Programme.HOME) < 3.5
	var loop_arrives: bool = (
		Echo.level(0, screen.Programme.HOME) < 0 and Echo.level(Echo.FRAMES - 1, screen.Programme.HOME) >= 2
		and Echo.level(Echo.FRAMES - 1, Echo.heart(Echo.FRAMES - 1)) > Echo.level(0, Echo.heart(0))
	)
	var loop_single := true
	for t in [.1, .7, 1.3, 3.5]:
		radar.loop(t)
		loop_single = loop_single and radar.echoes.filter(func(e): return e.visible).size() == 1
		loop_single = loop_single and radar.echoes[Echo.frame_at(t)].visible
	radar.loop(.1, true)
	var loop_latest: bool = radar.echoes[Echo.FRAMES - 1].visible and not radar.echoes[0].visible
	check(
		radar.echoes.size() == Echo.FRAMES and loop_steps and loop_holds and loop_marches and loop_arrives and loop_single and loop_latest
		and radar.get_child(radar.get_child_count() - 1).get_script() == Screen.Mask,
		"The radar loop marches the storm over the bay to the city, under the LED mask"
	)
	var lucky = screen.programmes[screen.Programme.LUCKY]
	var paw = lucky.paw
	var masked: bool = (
		lucky.get_child_count() == 2 and lucky.get_child(0) == paw
		and lucky.get_child(1).get_script() == Screen.Mask
	)
	for show in screen.programmes:
		if show != lucky:
			masked = masked and show.get_child(show.get_child_count() - 1).get_script() == Screen.Mask
			masked = masked and show.get_child_count() == (
				1 + show.echoes.size() + show.jellies.size() + show.bursts.size() + show.ripples.size()
				+ int(show.launch != null) + int(show.lift != null) + show.wisps.size()
			)
	var swept := Rect2(paw.position, Vector2.ZERO)
	var turns := []
	for i in 120:
		lucky.beckon(i * .021)
		turns.append(paw.rotation)
		for corner in [Vector2(-4.9, -9.6), Vector2(1.8, -9.6), Vector2(1.8, 1.8), Vector2(-4.9, 1.8)]:
			swept = swept.expand(paw.transform * corner)
	check(
		masked and turns.max() - turns.min() > .15 and rect.encloses(swept),
		"The lucky cat beckons under the LED mask, and its paw stays on the panel"
	)
	# The aquarium's jellyfish hover and beat on the panel, clear of its name.
	var tank = screen.programmes[screen.Programme.JELLY]
	var name_at := Rect2(rect.position + Vector2(24., 1.2), Vector2(9.6, 3.9))
	var afloat: bool = (
		tank.jellies.size() == Screen.Jelly.SWARM.size()
		and tank.get_child(tank.get_child_count() - 1).get_script() == Screen.Mask
	)
	var squeeze := Vector2(INF, -INF)
	var hover := Vector2(INF, -INF)
	for i in 300:
		tank.drift(i * .07)
		for jelly in tank.jellies:
			var grown: float = jelly.size
			var reach := Rect2(-3.6 * grown, -2.9 * grown, 7.2 * grown, 14.4 * grown)
			var drawn := Rect2(jelly.transform * reach.position, Vector2.ZERO)
			for corner in [Vector2(reach.end.x, reach.position.y), reach.end, Vector2(reach.position.x, reach.end.y)]:
				drawn = drawn.expand(jelly.transform * corner)
			afloat = afloat and rect.encloses(drawn) and not drawn.intersects(name_at)
		var big = tank.jellies[0]
		squeeze = Vector2(minf(squeeze.x, big.scale.x), maxf(squeeze.y, big.scale.x))
		hover = Vector2(minf(hover.x, big.position.y), maxf(hover.y, big.position.y))
	check(
		afloat and squeeze.y - squeeze.x > .1 and hover.y - hover.x > 1.5,
		"The aquarium's jellyfish hover and beat under the LED mask, on the panel and clear of its name"
	)
	check_fireworks(screen)
	check_ramen(screen)
	screen.present(Screen.turn() - .2, true)
	var steady: bool = not screen.scan.visible and screen.fault.modulate.a == 1.
	screen.present(Screen.turn() - .2, false)
	check(steady and screen.scan.visible, "Reduced flashes drop the refresh line and the stutter")
	var dark := 0
	for i in 730:
		dark += int(screen.Neon.flicker(i * .01) < .5)
	check(dark > 20 and dark < 120, "One neon tube stutters, briefly")
	var roofs = towers.rooftops
	var Steam = roofs.Steam
	var rising := true
	var clear := true
	for j in roofs.PLUMES.size():
		var base: Vector2 = roofs.PLUMES[j][0]
		for i in 600:
			for k in roofs.PUFFS:
				var puff: Array = Steam.puff(i * .11, j, k)
				var at: Vector2 = puff[0]
				rising = rising and at.y <= base.y + .01 and at.x < base.x + 2.
				if puff[3] > .97:
					rising = rising and puff[2] < .01
				clear = clear and not rect.grow(2.).has_point(at)
	check(rising and clear, "Steam rises off the roof, leans downwind and clears the screen")
	# Against a steady wind, the upper column swings further downwind in a
	# gust and stands straighter in a lull; reduced flashes hold it steady.
	var plume: Vector2 = roofs.PLUMES[0][0]
	var furthest := 0.
	var straightest := 0.
	for i in 400:
		for k in roofs.PUFFS:
			var free: Array = Steam.puff(i * .1, 0, k)
			if plume.y - free[0].y > 12.:
				var offset: float = free[0].x - Steam.puff(i * .1, 0, k, true)[0].x
				furthest = minf(furthest, offset)
				straightest = maxf(straightest, offset)
	roofs.present(30., 0., true)
	var held: bool = roofs._steam.steady
	roofs.present(30., 0., false)
	check(
		furthest < -2.5 and straightest > 2.5 and held and not roofs._steam.steady,
		"The steam bends with the gusts, and holds steady with reduced flashes"
	)
	# A flash shines through the steam: brighter and colder, the street's
	# glow on its belly drowned, and each puff lit on the side that faces
	# the strike. Between flashes it keeps the sky's light on its top.
	var calm_look: Array = Steam.shade(0.)
	var lit_look: Array = Steam.shade(1.)
	var lit_body: Color = lit_look[0]
	var plain: bool = (
		calm_look[0] == roofs.BODY and calm_look[2] == roofs.OVER
		and is_equal_approx(calm_look[1], 1.) and is_equal_approx(calm_look[3], .42)
	)
	var whiter: bool = lit_body.get_luminance() > roofs.BODY.get_luminance() + .15 and lit_body.b >= lit_body.r
	var drowned: bool = lit_look[1] < .3 and lit_look[3] > calm_look[3] + .3
	var middle := Vector2(505., 270.)
	var topside: Vector2 = Steam.rim(middle, 10., 0., Vector2(900., 100.))
	var westward: Vector2 = Steam.rim(middle, 10., 1., Vector2(250., 150.))
	var eastward: Vector2 = Steam.rim(middle, 10., 1., Vector2(700., 40.))
	roofs.present(30., 2.4, false, Vector2(250., 150.))
	var capped: bool = is_equal_approx(roofs._steam.flash, 1.) and roofs._steam.source == Vector2(250., 150.)
	roofs.present(30., 0., false)
	check(
		plain and whiter and drowned and capped and topside.y < -3. and absf(topside.x) < 2.
		and westward.x < -2.5 and eastward.x > 1.5 and westward.y < 0. and eastward.y < 0.
		and roofs._steam.flash == 0.,
		"A flash shines through the steam and lights each puff on the side facing the strike"
	)
	var Hook = roofs.Hook
	var left := 999.
	var right := -999.
	var rightmost := -999.
	for i in 1200:
		var end: Vector2 = Hook.block(i * .05)
		var off: float = end.x - Hook.trolley(i * .05).x
		left = minf(left, off)
		right = maxf(right, off)
		rightmost = maxf(rightmost, end.x)
	# The trolley rides the slewing jib, so over a longer watch.
	for i in 1200:
		rightmost = maxf(rightmost, Hook.block(i * .5).x)
	var plumb: Vector2 = Hook.block(30., true)
	roofs.present(30., 0., true)
	var still: bool = roofs.hook.steady
	roofs.present(30., 0., false)
	check(
		right - left > 2. and right - left < 5. and rightmost + 2. < rect.position.x
		and is_equal_approx(plumb.x, Hook.trolley(30.).x) and still and roofs.hook.get_parent() == roofs,
		"The crane's hook swings in the gusts, clear of the screen, and hangs plumb with reduced flashes"
	)
	check_jib(towers, roofs)
	roofs.present(1., .7)
	var glare: float = roofs.glare.modulate.a
	roofs.present(1., 0.)
	check(absf(glare - .7) < .001 and roofs.glare.modulate.a == 0., "Glass towers glare only in lightning")
	var Storm = s.Storm
	var apart := true
	var sheets := 0
	for n in 40:
		if not Storm.sheet_clear(n):
			continue
		if Storm.sheet_time(n) < 120.:
			sheets += 1
		for k in 20:
			apart = apart and absf(Storm.strike_time(k) - Storm.sheet_time(n)) > 3.
	check(apart and sheets >= 8, "Sheet lightning keeps clear of the strikes, %d in two minutes" % sheets)
	var storm = city.storm
	var peak := 0.
	var street := 0.
	for i in 30:
		var t: float = Storm.sheet_time(0) + i * .04
		storm.present(t, false)
		peak = maxf(peak, storm.sheet)
		street = maxf(street, storm.flash)
	storm.present(Storm.sheet_time(0) + .11, true)
	check(
		peak > .3 and peak <= 1. and street <= .6 and storm.sheet == 0.,
		"Sheets light the cloud, reach the street faintly and stay off with reduced flashes"
	)
	var aligned := true
	for n in 12:
		if not Storm.sheet_clear(n):
			continue
		var time: float = Storm.sheet_time(n) + .12
		city.present(time, Vector2(.42, -.5), false)
		s.street.sources(s.rail, s.gallery, s.pole, s.district, s.kitchen)
		var expected: Vector2 = Storm.sheet_origin(n) + storm.position
		var x: float = s.street.surface.get_shader_parameter("cell_x")
		aligned = aligned and storm.centre().is_equal_approx(expected) and absf(x - expected.x) < .01
	check(aligned, "Wet street follows the visible cloud through parallax, including before bolt one")
	city.present(Storm.FIRST, Vector2.ZERO, false)
	check(storm.centre() == Storm.origin(0), "Direct strikes still use the forked bolt position")
	city.present(Storm.sheet_time(0) + .12, Vector2.ZERO, true)
	s.street.sources(s.rail, s.gallery, s.pole, s.district, s.kitchen)
	check(s.street.surface.get_shader_parameter("flash") == 0., "No sheet on pavement when reduced")


# The lattice tower stands on its own pieces in the far city. A bolt down its
# lightning rod dims the floodlights and they stutter back; now and then a
# wave of light climbs the steel. At rest it is the same painting.
func check_tower(s) -> void:
	var city = s.rail._bay
	var tower = city._bay.tower
	var Tower = tower.get_script()
	var Storm = s.Storm
	check(
		tower.get_parent() == city._bay
		and city._bay.warnings.all(func(w): return w.get_index() > tower.get_index()),
		"The tower stands in the far city, under its obstruction lamps"
	)
	var k := 0
	while not Storm.on_tower(k):
		k += 1
	var lines: Array = Storm.leader(k)
	var channel: PackedVector2Array = lines[0]
	var sky := true
	for line: PackedVector2Array in lines:
		for p in line:
			sky = sky and p.y <= Storm.MAST.y and p.distance_to(Vector2(420., 177.)) > 60.
	check(
		k == 1 and Storm.origin(k) == Storm.OVER_MAST and channel[-1] == Storm.MAST and sky,
		"The second bolt of three comes down open sky onto the tower's lightning rod"
	)
	var hit: float = Storm.strike_time(k)
	city.present(hit - .2, Vector2.ZERO, false)
	check(
		tower.pieces.all(func(p): return p.modulate == Color.WHITE)
		and not tower.corona.visible and not tower.bloom.visible,
		"The tower rests as painted between storms and waves"
	)
	var far = city._bay
	var calm: bool = far.self_modulate == Color.WHITE
	city.present(hit + .07, Vector2.ZERO, false)
	check(
		tower.pieces.all(func(p): return p.modulate.r < .4) and tower.corona.visible
		and city.storm.centre() == Storm.OVER_MAST + city.storm.position,
		"The strike flares on the rod, dims the floodlights and lights the street below it"
	)
	check(
		calm and far.self_modulate.r < .8 and far.self_modulate.r > tower.pieces[0].modulate.r
		and far.modulate == Color.WHITE and far.warnings.all(func(w): return w.modulate.r == 1.),
		"The district round the tower dips with it, less deeply, and its obstruction lamps stay lit"
	)
	city.present(hit + 1.2, Vector2.ZERO, false)
	check(
		tower.pieces.all(func(p): return p.modulate == Color.WHITE) and not tower.corona.visible
		and far.self_modulate == Color.WHITE,
		"The floodlights and the district stutter back within a second"
	)
	city.present(hit + .07, Vector2.ZERO, true)
	check(
		tower.pieces.all(func(p): return p.modulate == Color.WHITE) and not tower.corona.visible
		and far.self_modulate == Color.WHITE,
		"Reduced flashes leave the tower and the district lit"
	)
	var into := 1.2
	city.present(Tower.WAVE_FIRST + into, Vector2.ZERO, false)
	var crest: float = Tower.crest(into)
	var brightest := 0.
	var at := 0.
	for piece in tower.pieces:
		if piece.modulate.r > brightest:
			brightest = piece.modulate.r
			at = piece.height()
	var near := 0
	var stray := 0
	for glint in tower.glints:
		if glint.visible:
			near += int(absf(glint.height() - crest) < 35.)
			stray += int(absf(glint.height() - crest) >= 35.)
	check(
		brightest > 1.3 and absf(at - crest) < 12. and near >= 3 and stray == 0 and tower.bloom.visible,
		"A wave of light climbs the steel, lighting the lamps at its crest"
	)
	city.present(Tower.WAVE_FIRST + Tower.RISE + .6, Vector2.ZERO, false)
	check(
		tower.pieces.all(func(p): return p.modulate == Color.WHITE)
		and tower.glints.all(func(g): return not g.visible) and not tower.bloom.visible,
		"The wave passes and the tower rests"
	)
	var apart := true
	for n in 16:
		var start: float = Tower.WAVE_FIRST + n * Tower.WAVE_GAP
		for j in 30:
			var strike: float = Storm.strike_time(j)
			apart = apart and (strike > start + Tower.RISE + .6 or strike + 1.2 < start)
	check(apart, "Waves keep clear of every strike for fifteen minutes")
	city.present(0., Vector2.ZERO, false)


# The spire's crown: its ring sits on the band at the top of the spire,
# inside the spire's width and under the red lamps, and holds each of its
# colours in turn, blending smoothly. The patch runs round the ring,
# brightest and widest at the front and gone round the back.
func check_crown(s) -> void:
	var towers = s.rail._bay._towers
	var crown = towers.crown
	var Crown = crown.get_script()
	var Cracks = towers.cracks.get_script()
	var placed: bool = (
		crown.get_parent() == towers and crown.get_index() == towers.monorail.get_index() + 1
		and crown.get_index() < towers.jib.get_index()
		and towers.warnings.all(func(w): return w.get_index() > crown.get_index())
		and Crown.HALF <= Cracks.half(1.) + .1 and crown.ring.position == Crown.AT
	)
	var holds := true
	var step: float = Crown.HOLD + Crown.BLEND
	for k in Crown.COLOURS.size():
		crown.present(k * step + Crown.HOLD * .5)
		holds = holds and crown.ring.modulate.is_equal_approx(Crown.COLOURS[k])
	var smooth := true
	var before: Color = Crown.colour(0.)
	for i in range(1, 2000):
		var now: Color = Crown.colour(i * .05)
		smooth = smooth and absf(now.r - before.r) + absf(now.g - before.g) + absf(now.b - before.b) < .12
		before = now
	var orbits := true
	var front := 0.
	for i in 200:
		var t := i * .03
		crown.present(t)
		var a: float = Crown.orbit(t)
		if crown.patch.visible:
			var reach: float = absf(crown.patch.position.x - Crown.AT.x) + crown.patch.scale.x
			orbits = orbits and reach <= Crown.HALF + .1 and absf(crown.patch.position.y - Crown.AT.y) < .001
			orbits = orbits and absf(crown.patch.modulate.a - cos(a)) < .001
			front = maxf(front, crown.patch.modulate.a)
		else:
			orbits = orbits and cos(a) <= .02
	check(
		placed and holds and smooth and orbits and front > .98,
		"The spire's crown cycles slowly through its colours, its patch running round the ring and turning away round the back"
	)
	crown.present(0.)


# The Ferris wheel on the waterfront: on the towers' plane over the rooms
# and under the red lamps, clear of the lantern, the lamp post's arm, the
# HUD and the signal through any drift. It turns slowly with its cabins
# hanging plumb, and its LED show changes smoothly, more gently still with
# reduced flashes.
func check_wheel(s) -> void:
	var towers = s.rail._bay._towers
	var wheel = towers.wheel
	var Wheel = wheel.get_script()
	var placed: bool = (
		wheel.get_parent() == towers and wheel.get_index() == towers.site.get_index() + 1
		and towers.warnings.all(func(w): return w.get_index() > wheel.get_index())
		and towers.sparks.get_index() == towers.get_child_count() - 1
		and wheel.frame.get_parent() == wheel and wheel.lights.get_parent() == wheel
		and wheel.lights.material is CanvasItemMaterial
		and wheel.lights.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD
	)
	check(placed, "The Ferris wheel turns on the towers' plane, over the rooms and under the red lamps")
	# Everything it paints, through the whole turn, at every corner of the
	# drift.
	var outline: Array[Vector2] = []
	for i in 360:
		outline.append(Wheel.HUB + Vector2.from_angle(TAU * i / 360.) * (Wheel.RIM + .6))
	for k in 30:
		var t: float = Wheel.TURN * k / 30. / Wheel.CARS
		for car in Wheel.CARS:
			var mid: Vector2 = Wheel.cabin(car, t)
			for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				outline.append(mid + corner * Wheel.CAB * .5)
	var keep := {
		"lantern": Rect2(115., 175., 80., 130.), "lamp arm": Rect2(0., 180., 200., 100.),
		"HUD": Rect2(0., 0., 475., 100.), "case file": Rect2(0., 0., 245., 178.), "signal": Rect2(400., 300., 22., 50.),
	}
	var clashes := []
	for drift in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var shift: Vector2 = drift * Vector2(11., 4.)
		for key in keep:
			if outline.any(func(at: Vector2) -> bool: return keep[key].has_point(at + shift)):
				clashes.append(key)
	check(clashes.is_empty(), "The wheel stays clear of the lantern, the lamp arm, the HUD and the signal (%s)" % ", ".join(clashes))
	var Windows = towers.windows.get_script()
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for at in outline:
		bounds = bounds.expand(at)
	check(
		Windows.CLEAR.any(func(area: Rect2) -> bool: return area.encloses(bounds)) and Wheel.REACH.encloses(bounds),
		"No room behind the wheel lights up over it, and its redraws cover all it paints"
	)
	# The turn: pivots evenly round the rim, cabins plumb below them, one
	# turn in TURN seconds.
	var plumb := true
	for car in Wheel.CARS:
		for t in [0., 37., 211.]:
			var hook: Vector2 = Wheel.pivot(car, t)
			var mid: Vector2 = Wheel.cabin(car, t)
			plumb = plumb and absf(hook.distance_to(Wheel.HUB) - Wheel.RIM) < .001
			plumb = plumb and is_equal_approx(mid.x, hook.x) and mid.y > hook.y
	var creep: float = Wheel.pivot(0, 10.).distance_to(Wheel.pivot(0, 0.))
	var riders := range(Wheel.CARS).filter(func(car: int) -> bool: return Wheel.riding(car)).size()
	check(
		plumb and is_equal_approx(Wheel.turned(Wheel.TURN * .25), PI * .5)
		and absf(creep - TAU * Wheel.RIM * 10. / Wheel.TURN) < .01 and riders > Wheel.CARS / 2 and riders < Wheel.CARS,
		"The wheel creeps round once in six minutes, its cabins hanging plumb and most of them lit (%.2f, %d riding)" % [creep, riders]
	)
	# The show: every programme comes round, and no LED jumps between frames.
	var seen := {}
	var jump := 0.
	var calm_jump := 0.
	var still := true
	for i in roundi(Wheel.SHOW * Wheel.PROGRAMMES * 30.):
		var t := i / 30.
		seen[int(Wheel.programme(t).x)] = true
		for probe in 12:
			var turn := fposmod(probe * .137 + .05, 1.)
			var reach := .1 + .075 * probe
			var a: Color = Wheel.led(t, turn, reach)
			var b: Color = Wheel.led(t + 1. / 30., turn, reach)
			jump = maxf(jump, absf(a.r * a.a - b.r * b.a) + absf(a.g * a.a - b.g * b.a) + absf(a.b * a.a - b.b * b.a))
			var c: Color = Wheel.led(t, turn, reach, true)
			var d: Color = Wheel.led(t + 1. / 30., turn, reach, true)
			calm_jump = maxf(calm_jump, absf(c.r * c.a - d.r * d.a) + absf(c.g * c.a - d.g * d.a) + absf(c.b * c.a - d.b * d.a))
			var later: Vector3 = Wheel.programme(t + .5)
			if int(Wheel.programme(t).x) == Wheel.Programme.STARS and Wheel.programme(t).z == 0. and later.z == 0.:
				still = still and c.is_equal_approx(Wheel.led(t + .5, turn, reach, true))
	check(
		seen.size() == Wheel.PROGRAMMES and jump < .3 and calm_jump < .3 and still,
		"The wheel's show runs all %d programmes with no LED jumping (%.2f, reduced %.2f)" % [seen.size(), jump, calm_jump]
	)
	# The steel turns as one piece; lightning lifts it to the lit steel the
	# cabins' yokes take.
	var lifts := true
	for strike in [0., .5, 1.]:
		wheel.present(40., strike, false)
		var shown: Color = Wheel.STEEL * wheel.frame.modulate
		var wanted: Color = Wheel.steel(strike)
		lifts = lifts and absf(shown.r - wanted.r) + absf(shown.g - wanted.g) + absf(shown.b - wanted.b) < .02
	var turning: bool = (
		is_equal_approx(wheel.frame.rotation, Wheel.turned(40.)) and wheel.frame.rotation == wheel.lights.rotation
		and wheel.frame.position == Wheel.HUB and wheel.lights.position == Wheel.HUB
	)
	wheel.present(0., 0., false)
	check(
		lifts and turning and Wheel.steel(1.).get_luminance() > Wheel.steel(0.).get_luminance() + .2,
		"The wheel's steel turns as one piece, and lightning lifts it"
	)


# The monorail across the waterfront: its beam spans the waterfront under
# the truss, clear of the signal and the lantern, over the rooms and under
# the crane. Its train straddles the beam and glides along it at a steady
# speed with its headlamps leading, each pass heading the other way and
# starting and ending out of sight, and it is gone between passes.
func check_monorail(s) -> void:
	var towers = s.rail._bay._towers
	var line = towers.monorail
	var Line = line.get_script()
	var placed: bool = (
		line.get_parent() == towers and line.get_index() == towers.cracks.get_index() + 1
		and line.get_index() < towers.jib.get_index() and line.get_index() > towers.windows.get_index()
		and Line.FROM < -380. and Line.TO > 640. and Line.TOP - Line.CAR.y > 360.
		and Line.TOP + Line.DEPTH < 410.
	)
	var steady := true
	var hidden := true
	var ends := true
	var headings: Array[float] = []
	var gaps := 0
	# The clock starts with a train already out on the beam.
	var last: Vector2 = Line.where(-.05)
	var half: float = Line.LENGTH * .5
	for i in 4000:
		var t := i * .05
		var at: Vector2 = Line.where(t)
		line.present(t)
		if is_nan(at.y):
			gaps += 1
			hidden = hidden and not line.train.visible
			last = at
			continue
		placed = placed and line.train.visible and line.train.scale == Vector2(at.x, 1.)
		placed = placed and line.train.position.is_equal_approx(Vector2(at.y, Line.TOP + .8))
		if is_nan(last.y):
			# A new pass begins with the whole train out of sight to one side.
			headings.append(at.x)
			ends = ends and (at.y + half < -20. if at.x > 0. else at.y - half > 540.)
		else:
			steady = steady and last.x == at.x and absf(at.y - last.y - at.x * Line.SPEED * .05) < .001
			# Before it vanishes the whole train is out of sight again.
			if is_nan(Line.where(t + .05).y):
				ends = ends and (at.y - half > 540. if at.x > 0. else at.y + half < -20.)
		last = at
	var alternate := headings.size() >= 4
	for k in range(1, headings.size()):
		alternate = alternate and headings[k] == -headings[k - 1]
	check(placed and steady and hidden and ends and alternate and gaps > 0, "A monorail glides along the waterfront under the truss, its passes alternating east and west and starting and ending out of sight")
	line.present(0.)


# Rooms in the near towers: televisions and lights that go on and off, all
# in slots the towers left dark and nothing later covers, spread across the
# skyline and clear of the screen, the lantern and the signal.
func check_windows(s) -> void:
	var towers = s.rail._bay._towers
	var w = towers.windows
	var Windows = w.get_script()
	check(w.get_parent() == towers and w.get_index() == 0, "Rooms light under the lamps, the screen and the steam")
	var shown: Array = w.tvs.filter(func(tv): return tv.visible)
	var rects: Array = shown.map(func(tv): return tv.rect)
	for room in w.lights.rooms:
		rects.append(room.rect)
	var placed := true
	for i in rects.size():
		var rect: Rect2 = rects[i]
		placed = placed and Windows.VIEW.encloses(rect) and not rect.intersects(towers.billboard.RECT.grow(6.))
		for area: Rect2 in Windows.CLEAR:
			placed = placed and not area.intersects(rect)
		for j in i:
			placed = placed and rect.get_center().distance_to(rects[j].get_center()) >= 22.
	var dark := 0
	for each in towers.dark:
		if rects.has(each[0]):
			dark += int(not towers.covered(each[0], each[5]))
	check(
		shown.size() >= 4 and w.lights.rooms.size() >= 5 and placed and dark == rects.size(),
		"%d televisions and %d lights in dark, uncovered rooms spread across the towers" % [shown.size(), w.lights.rooms.size()]
	)
	var tv = shown[0]
	var looks := {}
	var lowest := 1.
	for i in 200:
		var c: Color = tv.light(30. + i * .05, false)
		looks[c.to_html()] = true
		lowest = minf(lowest, c.a)
	var steady: bool = tv.light(30., true) == tv.light(41.3, true)
	check(looks.size() > 20 and lowest > .3 and steady, "A television changes with every cut and holds steady with reduced flashes")
	var Lights = w.lights.get_script()
	var tube: Dictionary = {}
	for room in w.lights.rooms:
		if room.tube:
			tube = room
	var period: float = tube.period
	var on: float = (1. - tube.phase) * period
	check(
		not Lights.lit(tube, on - .1, false) and Lights.lit(tube, on + .04, false)
		and not Lights.lit(tube, on + .13, false) and Lights.lit(tube, on + .6, false)
		and Lights.lit(tube, on + .13, true) and not Lights.lit(tube, on + tube.duty * period + .1, false),
		"A tube stutters as its room's light comes on, and goes off minutes later"
	)
	w.lights.present(on + .6, false)
	var count: int = w.lights._state.count(1)
	w.lights.present(on - .1, false)
	check(count == w.lights._state.count(1) + 1, "Only that room changes when its light comes on")


func check_crew(s) -> void:
	var towers = s.rail._bay._towers
	var w = towers.windows
	var crew = w.crew
	var Crew = crew.get_script()
	var Windows = w.get_script()
	check(crew.get_parent() == w and crew.get_index() == w.get_child_count() - 1, "The cleaners' lights are the last of the rooms")
	var unlit := {}
	for each in towers.unlit:
		unlit[each[0]] = each
	check(
		towers.unlit.size() > towers.dark.size() * 2 and towers.dark.all(func(each): return unlit.has(each[0])),
		"The towers record every unlit window, the rooms' sample among them"
	)
	var rooms: Array = w.tvs.filter(func(tv): return tv.visible).map(func(tv): return tv.rect)
	for room in w.lights.rooms:
		rooms.append(room.rect)
	var screen: Rect2 = towers.billboard.RECT.merge(towers.billboard.BAND)
	var floors := {}
	var building := -1
	var placed := true
	for bay in crew.bays:
		var rect: Rect2 = bay.rect
		var each = unlit.get(rect)
		if each == null:
			placed = false
			continue
		if building < 0:
			building = each[6]
		placed = placed and each[6] == building and not towers.covered(rect, each[5])
		placed = placed and Windows.VIEW.encloses(rect) and not rect.intersects(screen.grow(6.)) and not rooms.has(rect)
		for area: Rect2 in Windows.CLEAR:
			placed = placed and not area.intersects(rect)
		if not floors.has(bay.floor):
			floors[bay.floor] = []
		floors[bay.floor].append(each)
	check(
		floors.size() >= 3 and placed,
		"The cleaners work %d floors of one building, in dark windows nothing covers and no room uses" % floors.size()
	)
	var ordered := true
	var serpentine := true
	var last := -1
	for f in floors.size():
		var row: Array = floors.get(f, [])
		ordered = ordered and row.size() >= Crew.WORK and row[0][7] > last
		if not row.is_empty():
			last = row[0][7]
		for i in range(1, row.size()):
			ordered = ordered and row[i][7] == row[0][7]
			var ahead: bool = row[i][0].position.x > row[i - 1][0].position.x
			serpentine = serpentine and ahead == (f % 2 == 0)
	check(ordered and serpentine, "They work from the top floor down, back across each floor below")
	# Over a whole round: never more than two bays lit, one floor at a time,
	# working down the building, and every bay lit in its turn.
	var most := 0
	var mixed := false
	var down := true
	var floor_now := -1
	var seen := {}
	var u := 0.
	while u < crew.cycle:
		var t: float = u - Crew.START
		var lit := []
		for i in crew.bays.size():
			if crew.on(i, t, true):
				lit.append(i)
				seen[i] = true
		most = maxi(most, lit.size())
		for i in lit:
			mixed = mixed or crew.bays[i].floor != crew.bays[lit[0]].floor
		if not lit.is_empty():
			var f: int = crew.bays[lit[0]].floor
			down = down and f >= floor_now
			floor_now = f
		u += .25
	check(
		most == 2 and not mixed and down and seen.size() == crew.bays.size(),
		"A bay's lights come on before the last bay's go off, one floor at a time down the building"
	)
	var steps := true
	for i in range(1, crew.bays.size()):
		if crew.bays[i].floor == crew.bays[i - 1].floor:
			steps = steps and is_equal_approx(crew.bays[i].on - crew.bays[i - 1].on, Crew.STEP)
		else:
			steps = steps and crew.bays[i].on - crew.bays[i - 1].on >= Crew.HOLD + Crew.STAIRS
	check(steps and crew.cycle > crew.bays[-1].on + Crew.HOLD + Crew.STAIRS, "They move on a bay at a time and walk down between floors")
	var first: float = crew.bays[0].on - Crew.START + crew.cycle
	check(
		not crew.on(0, first - .1, false) and crew.on(0, first + .04, false) and not crew.on(0, first + .13, false)
		and crew.on(0, first + .6, false) and crew.on(0, first + .13, true)
		and not crew.on(0, first + Crew.HOLD + .1, false),
		"A bay's tubes flicker as they catch, at once with reduced flashes, and go off behind the crew"
	)
	# Mid-floor, with only one bay lit, its light spills into the bays beside it.
	var k := -1
	for i in range(1, crew.bays.size() - 1):
		if crew.bays[i - 1].floor == crew.bays[i].floor and crew.bays[i + 1].floor == crew.bays[i].floor:
			k = i
			break
	var alone: float = crew.bays[k].on - Crew.START + Crew.HOLD - Crew.STEP + 1.
	var spill := k > 0
	for i in crew.bays.size():
		var look: int = crew.state(i, alone, false)
		var beside: bool = (
			absi(i - k) == 1 and crew.bays[i].floor == crew.bays[k].floor
			and absf(crew.bays[i].rect.get_center().x - crew.bays[k].rect.get_center().x) < crew.bays[k].rect.size.x * Crew.SPILL
		)
		spill = spill and look == (2 if i == k else (1 if beside else 0))
	check(spill, "A lit bay's light spills into the dark bays beside it and nowhere else")
	crew.present(alone, false)
	var shown := true
	for i in crew.bays.size():
		shown = shown and crew._state[i] == crew.state(i, alone, false)
	check(shown and crew._state.count(2) == 1, "The cleaners' lights show what the crew has on")


func check_screen_rain(s) -> void:
	var screen = s.rail._bay._towers.billboard
	var Glass = screen.Glass
	var rect: Rect2 = screen.RECT
	var glass = screen.glass
	check(
		glass.get_parent() == screen and glass.get_index() > screen.scan.get_index()
		and glass.get_index() > screen.programmes.map(func(p): return p.get_index()).max()
		and glass.get_index() < screen.neon.get_index(),
		"Rain runs on the screen's glass, over the picture and the refresh line"
	)
	var inside := true
	var lanes := true
	var climbs := false
	var still := 0
	var moving := 0
	var turns := 0
	var dried := true
	var lane: float = rect.size.x / Glass.RUNS
	var gone: float = .25 + sqrt(2. * Glass.DRIP / Glass.GRAVITY)
	for i in Glass.RUNS:
		var last: Dictionary = Glass.run(0., i)
		for f in 1800:
			var r: Dictionary = Glass.run(f / 60., i)
			var x: float = Glass.across(r.key, i, r.head)
			inside = inside and x >= 1. and x <= rect.size.x - 1. and r.top >= 0. and r.head >= r.top and r.head <= rect.size.y + .001
			lanes = lanes and absf(x - (i + .5) * lane) < .6 * lane
			if r.key == last.key and r.past < 0.:
				climbs = climbs or r.head < last.head - .0001
				if r.head - last.head > .02:
					moving += 1
				else:
					still += 1
			elif r.key != last.key:
				turns += 1
				dried = dried and last.past > gone and Glass.trail(last) < .02
			last = r
	check(inside and lanes and not climbs, "Each run keeps to its own lane of the glass and only ever runs down")
	check(still > moving * .5 and moving > still * .5, "Runs cling to the glass, then let go and slide")
	check(turns > 15 and dried, "Each run drips off the lip and its trail thins away before the next sets off")
	var wiped := false
	for f in 600:
		var runs := []
		for i in Glass.RUNS:
			runs.append(Glass.run(f / 60., i))
		var r: Dictionary = runs[2]
		if r.past < 0. and r.head - r.top > 6.:
			var y: float = (r.top + r.head) * .5
			var on := Vector2(Glass.across(r.key, 2, y), y)
			wiped = Glass.cover(runs, on) == 1. and Glass.cover(runs, on + Vector2(4., 0.)) < 1.
			break
	check(wiped, "A run wipes the beads in its path")
	var near := true
	var slanted := true
	for k in Glass.CURTAIN:
		for f in 120:
			var each: Array = Glass.streak(f / 60., k)
			var foot: Vector2 = each[0]
			if foot.distance_to(rect.get_center()) > 48.:
				near = near and each[1] < .05
			var next: Array = Glass.streak((f + 1) / 60., k)
			var step: Vector2 = next[0] - foot
			if step.y > 0.:
				slanted = slanted and absf(step.x / step.y - Glass.WIND) < .001
	check(near and slanted, "Rain in front of the screen catches its light only close to it, on the mission's slant")
	screen.present(1., false)
	var forecast: Color = glass.tint
	screen.present(screen.turn() + 1., false)
	check(
		forecast.is_equal_approx(Color(screen.Programme.SPILL[0], 1.))
		and glass.tint.is_equal_approx(Color(screen.Programme.SPILL[1], 1.)),
		"The water takes the colour of the programme on screen"
	)


func check_marquee(s) -> void:
	var far = s.rail._bay._bay
	var sign = far.marquee
	var Sign = sign.get_script()
	var face: Rect2 = Sign.FACE
	var tower = far.tower
	check(
		sign.get_parent() == far and sign.get_index() > tower.get_index()
		and far.warnings.all(func(w): return w.get_index() < sign.get_index()),
		"The cinema's sign stands on the far plane, after the tower and its lamps"
	)
	var block := Rect2()
	for rect: Rect2 in far._solid:
		if rect.has_point(Vector2(face.get_center().x, Sign.ROOF + 2.)) and absf(rect.position.y - Sign.ROOF) < 1.:
			block = rect
	var clear := true
	for rect: Rect2 in far._solid.slice(far._solid.size() - 17):
		clear = clear and not face.grow(5.).intersects(rect)
	var away := true
	for area: Rect2 in [Rect2(0., 0., 475., 100.), Rect2(0., 0., 245., 178.), Rect2(115., 175., 80., 130.), Rect2(400., 300., 22., 50.), Rect2(441., 255., 34., 27.)]:
		away = away and not face.grow(12.).intersects(area)
	away = away and face.get_center().distance_to(Vector2(420., 177.)) > 80.
	check(
		block.size.x > 0. and face.position.x >= block.position.x and face.end.x <= block.end.x and face.end.y < Sign.ROOF
		and clear and away,
		"It stands on a block's roof, clear of the tower, the lantern, the signal, the screen, the moon and the HUD"
	)
	var ring: PackedVector2Array = Sign.Bulbs.ring()
	var framed: bool = ring.size() % Sign.PHASES == 0 and ring.size() == 2 * (Sign.ACROSS + Sign.DOWN)
	for at in ring:
		framed = framed and face.has_point(at) and not face.grow(-1.6).has_point(at)
	check(framed, "The bulbs frame the board in a ring that divides into thirds")
	var leg: float = Sign.CHASE + Sign.BLINK
	var single := true
	var forward := true
	var backward := true
	var last := -1
	for n in 30:
		var at_time: float = 3. + (n + .6) * Sign.STEP
		var lit := []
		for k in Sign.PHASES:
			var level: float = Sign.level(at_time, k)
			if level > .9:
				lit.append(k)
			elif level > .1:
				single = false
		single = single and lit.size() == 1
		if lit.size() == 1 and last >= 0:
			forward = forward and lit[0] == (last + 1) % Sign.PHASES
		last = lit[0] if lit.size() == 1 else -1
	last = -1
	for n in 30:
		var at_time: float = leg + 3. + (n + .6) * Sign.STEP
		var lit := []
		for k in Sign.PHASES:
			if Sign.level(at_time, k) > .9:
				lit.append(k)
		single = single and lit.size() == 1
		if lit.size() == 1 and last >= 0:
			backward = backward and lit[0] == (last + 2) % Sign.PHASES
		last = lit[0] if lit.size() == 1 else -1
	check(single and forward and backward, "A third of the bulbs is lit at a time, chasing one way and then back")
	var blinks := true
	for span: Vector2 in Sign.BLINKS:
		for k in Sign.PHASES:
			blinks = blinks and Sign.level(leg - Sign.BLINK + span.y - .05, k) > .9
	for k in Sign.PHASES:
		blinks = blinks and Sign.level(leg - Sign.BLINK + .48, k) < .1
	var smooth := true
	for n in 2400:
		var at_time := n / 120.
		for k in Sign.PHASES:
			smooth = smooth and absf(Sign.level(at_time + 1. / 120., k) - Sign.level(at_time, k)) < .45
	check(blinks and smooth, "Between runs the whole frame blinks, and every filament warms and fades")
	var steady := true
	for n in 200:
		for k in Sign.PHASES:
			steady = steady and Sign.level(n * .1, k, true) == .8
	check(steady, "Reduced flashes hold the bulbs steady")
	sign.present(10., false, 1.)
	var lit_tone: Color = sign.modulate
	sign.present(10., false, .3)
	var sagged: Color = sign.modulate
	sign.present(10., false, 1.)
	check(
		sagged.r < lit_tone.r * .5 and sagged.r > sagged.g and sagged.g > sagged.b,
		"A strike on the tower sags the sign's bulbs to a dull orange"
	)
	var hidden := true
	for each in far.visible_lamps():
		hidden = hidden and not face.grow(.6).has_point(each[0])
	check(hidden, "No lamp shows through the sign")


# The rain round the airship's panel catches its light: drops of the sky,
# not the ship, falling down their band on the rain's slant, lit only near
# the panel and inside the room the ship keeps clear of the HUD, the props
# and the screen, and dark once the panel turns away.
func check_airship_rain(s) -> void:
	var ship = s.rail._bay.airship
	var Ship = ship.get_script()
	var Wet = Ship.Wet
	check(
		ship.wet.get_index() == ship.get_child_count() - 1 and ship.wet.material is CanvasItemMaterial
		and ship.wet.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
		"The rain round the airship's panel is lit over everything on the ship"
	)
	var room := Rect2(-Ship.SIZE.x * .5 - 20., -Ship.SIZE.y * .5 - 7.2, Ship.SIZE.x + 40., Ship.SIZE.y + 16.6)
	var kept := true
	for i in 21:
		var facing := -1. + i * .1
		kept = kept and room.grow(-.5).encloses(Wet.zone(facing))
		var face: Rect2 = Wet.face(facing)
		kept = kept and is_equal_approx(Wet.catch(face.get_center(), facing), 1.) and Wet.catch(Wet.zone(facing).end + Vector2.ONE, facing) == 0.
		var near: float = Wet.catch(Vector2(face.end.x + 1., face.get_center().y), facing)
		var far: float = Wet.catch(Vector2(face.end.x + 4., face.get_center().y), facing)
		kept = kept and near > far and far > 0.
	check(kept, "The panel lights the rain only round itself, inside the room the airship keeps clear")
	var falls := true
	var places := {}
	for c in range(-3, 4):
		for k in Wet.DROPS:
			var before: Vector2 = Wet.drop(0., c, k, Wet.WIND)
			for n in range(1, 200):
				var now: Vector2 = Wet.drop(n * .05, c, k, Wet.WIND)
				falls = falls and now.y >= Wet.BAND.x and now.y <= Wet.BAND.y
				if now.y > before.y:
					var crossed: float = now.x - Wet.WIND * (now.y - (Wet.BAND.x + Wet.BAND.y) * .5)
					places[snappedf(crossed, .001)] = true
				before = now
	var steady := true
	for n in 50:
		steady = steady and Wet.lean(n * .7, 400., true) == Wet.WIND
	check(falls and places.size() > 40 and steady, "Its drops fall down their band, take a new line each fall and hold their slant with reduced flashes")
	# Out of its run, or with the panel turned away, it lights nothing.
	ship.present(Ship.LEG.x + Ship.LEG.y + Ship.LEG.z * .5, false)
	var dark: bool = ship.wet._shine == 0.
	ship.present(Ship.LEG.x + 20., false)
	check(dark and ship.wet._shine == 1., "The rain goes dark while the panel turns away")


# The rain falling past the Ferris wheel's rim catches the light of the LEDs
# beside it: over the wheel, only near the rim and never past the wheel's
# own clear room at any corner of the drift, in the colour of the LED beside
# each drop, on a new line each fall and on a steady slant with reduced
# flashes.
func check_wheel_rain(s) -> void:
	var towers = s.rail._bay._towers
	var wheel = towers.wheel
	var Wheel = wheel.get_script()
	var Windows = towers.windows.get_script()
	check(
		wheel.rain.get_index() == wheel.get_child_count() - 1 and wheel.rain.material is CanvasItemMaterial
		and wheel.rain.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
		"The rain round the wheel's rim is lit over the wheel"
	)
	var keep: Array[Rect2] = [
		Rect2(115., 175., 80., 130.), Rect2(0., 180., 200., 100.), Rect2(0., 0., 475., 100.),
		Rect2(0., 0., 245., 178.), Rect2(400., 300., 22., 50.)
	]
	var near := true
	var clear := true
	var count := 0
	for n in 90:
		var t := n * 1.37
		for calm in [false, true]:
			var each: PackedFloat32Array = Wheel.streaks(t, calm)
			for k in range(0, each.size(), 5):
				count += 1
				var tip := Vector2(each[k], each[k + 1])
				var tail := Vector2(each[k + 2], each[k + 3])
				near = near and absf(tip.distance_to(Wheel.HUB) - Wheel.RIM) <= Wheel.WET
				near = near and tail.distance_to(Wheel.HUB) <= Wheel.RIM + Wheel.WET + .001 and each[k + 4] > 0.
				# The streaks are the drops drop() places, lit as shine() says.
				near = near and each[k + 4] <= Wheel.shine(tip) + .0001
				clear = clear and Wheel.REACH.has_point(tip) and Wheel.REACH.has_point(tail)
				clear = clear and Windows.CLEAR.any(func(area: Rect2) -> bool: return area.has_point(tip) and area.has_point(tail))
				for drift in [Vector2(-1., -1.), Vector2(1., -1.), Vector2(-1., 1.), Vector2(1., 1.)]:
					var shift: Vector2 = drift * Vector2(11., 4.)
					for area in keep:
						clear = clear and not area.has_point(tip + shift) and not area.has_point(tail + shift)
	check(
		near and clear and count > 2000,
		"Only the rain near the rim is lit, inside the wheel's clear room and clear of the lantern, the lamp arm, the HUD and the signal (%d)" % count
	)
	# Each drop takes the colour of the LED beside it on the rim as the
	# lights paint it, twinkles, haze and all.
	var matched := true
	var hues := {}
	for t in [3., 60.]:
		var plan: Vector3 = Wheel.programme(t)
		var spin: float = Wheel.turned(t)
		for i in range(0, Wheel.LEDS, 7):
			var screen: float = wheel._angles[i] + spin
			var at: Vector2 = Wheel.HUB + Vector2.from_angle(screen) * (Wheel.RIM + 1.)
			var led: Color = Wheel.lit(plan, t, fposmod(screen / TAU + .25, 1.), wheel._reaches[i], false, i * 1.7)
			led.a *= wheel._burns[i] * (1. - Wheel.mist(Wheel.HUB.y + sin(screen) * Wheel.RIM))
			var shade: Color = Wheel.rim_led(plan, t, spin, false, Wheel.beside(at, spin))
			matched = matched and Wheel.beside(at, spin) == i and shade.is_equal_approx(led)
			if t < Wheel.SHOW:
				hues[snappedf(shade.h, .05)] = true
	check(matched and hues.size() > 6, "Each drop takes the colour of the LED beside it (%d hues round the rainbow)" % hues.size())
	# The drops fall in bands across the rim, every one reaching past the
	# light, and each run takes a new line.
	var reaches := true
	for band in Wheel.bands():
		var middle: float = band.x
		reaches = reaches and band.z > band.y and band.w >= 1.
		for y in [band.y, band.z]:
			var off: float = Vector2(middle, y).length()
			reaches = reaches and (off >= Wheel.RIM + Wheel.WET or off <= Wheel.RIM - Wheel.WET)
	var places := {}
	var lengths: PackedFloat32Array = Wheel.drops()[2]
	for d in range(0, lengths.size(), 9):
		var before: Vector3 = Wheel.drop(0., d, Wheel.WIND)
		for n in range(1, 240):
			var now: Vector3 = Wheel.drop(n * .05, d, Wheel.WIND)
			if now.z < before.z:
				places[snappedf(now.x - Wheel.WIND * (now.z - lengths[d] * .5), .001)] = true
			before = now
	var steady := true
	for n in 60:
		steady = steady and Wheel.lean(n * .9, true) == Wheel.WIND
	check(reaches and places.size() > 80 and steady, "Its drops come and go in the dark, take a new line each fall and hold their slant with reduced flashes")


# A few dark rooms in the far blocks have lights that go on and off over the
# minutes: rooms no near tower hides over most of the scope's drift, clear of
# the lantern, the lamp arm and the signal, a little apart. They sit under
# the tower, sink into the veil over the blocks and dip with the district.
func check_far_rooms(s) -> void:
	var city = s.rail._bay
	var bay = city._bay
	var rooms: Array = bay.rooms.rooms
	var fit: bool = rooms.size() >= 5 and rooms.size() <= bay.ROOMS
	for i in rooms.size():
		var rect: Rect2 = rooms[i].rect
		var reach := rect.grow_individual(bay.DRIFT.x, bay.DRIFT.y, bay.DRIFT.x, bay.DRIFT.y)
		fit = fit and bay.ROOMS_VIEW.encloses(rect) and rooms[i].lum > .3
		fit = fit and not city._towers.covered(rect.grow_individual(bay.PAST.x, bay.PAST.y, bay.PAST.x, bay.PAST.y), 0)
		for area: Rect2 in bay.KEEP:
			fit = fit and not area.intersects(reach)
		for j in i:
			fit = fit and rooms[j].rect.get_center().distance_to(rect.get_center()) >= 16.
	check(fit, "A few far rooms in sight and clear of the lantern, the lamp arm and the signal have lights that change (%d)" % rooms.size())
	var Lights = bay.rooms.get_script()
	var lively := true
	for room in rooms:
		var seen := {}
		for n in 900:
			seen[Lights.lit(room, n * .4, true)] = true
		lively = lively and seen.size() == 2
	check(lively and bay.rooms.get_index() < bay.tower.get_index(), "Each goes on and off within minutes, under the tower")
	var full: float = bay.haze(Rect2(bay.VEIL - Vector2.ONE, Vector2.ONE * 2.))
	check(
		is_equal_approx(full, bay.VEIL_ALPHA * bay.MIDDLE) and bay.haze(Rect2(0., 0., 1., 1.)) == 0.
		and bay.rooms.modulate == bay.self_modulate,
		"A far room's light sinks into the veil over the blocks and dips with the district"
	)


# Rain falling through the lattice tower's floodlights catches their orange
# over the steel and just off it, by height, dims with the floodlights and
# lifts as the climbing light passes. The tight pass draws exactly what
# drop() and shine() say, only for drops in sight, every other one at lower
# powers. It redraws at most thirty times a second, only through the higher
# powers, and once more to clear when the scope draws back.
func check_tower_rain(s) -> void:
	var tower = s.rail._bay._bay.tower
	var shower = tower.shower
	var Shower = shower.get_script()
	var Tower = tower.get_script()
	check(
		shower.get_index() == tower.get_child_count() - 1 and shower.material is CanvasItemMaterial
		and shower.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
		"The rain the tower's floodlights light is added over the steel"
	)
	var lengths: PackedFloat32Array = Shower.drops()[2]
	var everywhere := Rect2(-1e5, -1e5, 2e5, 2e5)
	var matched := true
	var near := true
	var inside := true
	var compared := 0
	var thinned := true
	for n in 40:
		var t := n * 1.73 + .2
		for calm in [false, true]:
			var slant: float = Shower.lean(t, calm)
			var want := PackedFloat32Array()
			var every := PackedFloat32Array()
			for d in lengths.size():
				var v: Vector3 = Shower.drop(t, d, slant)
				var light: float = Shower.shine(Vector2(v.x, v.y)) * smoothstep(0., Shower.EASE, v.z) * smoothstep(0., Shower.EASE, lengths[d] - v.z)
				if light < .02:
					continue
				var streak := PackedFloat32Array([v.x, v.y, v.x - slant * Shower.STREAK, v.y - Shower.STREAK, light])
				want.append_array(streak)
				if d % 2 == 0:
					every.append_array(streak)
			var got: PackedFloat32Array = Shower.streaks(t, calm, everywhere)
			var sparse: PackedFloat32Array = Shower.streaks(t, calm, everywhere, 2)
			matched = matched and got.size() == want.size()
			thinned = thinned and sparse.size() == every.size()
			for k in mini(got.size(), want.size()):
				matched = matched and is_equal_approx(got[k], want[k])
			for k in mini(sparse.size(), every.size()):
				thinned = thinned and is_equal_approx(sparse[k], every[k])
			compared += got.size() / 5
			for k in range(0, got.size(), 5):
				var tip := Vector2(got[k], got[k + 1])
				var tail := Vector2(got[k + 2], got[k + 3])
				inside = inside and Shower.AREA.has_point(tip) and Shower.AREA.has_point(tail)
				near = near and absf(tip.x - Tower.AXIS) - Tower.half(tip.y) < Shower.CUT
				near = near and tip.y >= 151. and tip.y <= Tower.FOOT + 3. and got[k + 4] <= 1.
	check(matched and compared > 20000, "The tower's lit rain draws exactly what drop() and shine() say (%d compared)" % compared)
	check(thinned, "At lower powers it draws every other drop, exactly")
	check(near and inside, "Only rain near the steel is lit, and all of it falls within the tower's area")
	# Only the drops in sight are worked out.
	var culled := true
	for view: Rect2 in [Rect2(280., 240., 50., 28.), Rect2(300., 150., 25., 60.), Rect2(250., 330., 60., 40.)]:
		for n in 15:
			var t := n * 2.9 + .4
			var all: PackedFloat32Array = Shower.streaks(t, false, everywhere)
			var some: PackedFloat32Array = Shower.streaks(t, false, view)
			var expect := PackedFloat32Array()
			for k in range(0, all.size(), 5):
				var x := all[k]
				var y := all[k + 1]
				if x >= view.position.x and x <= view.end.x and y >= view.position.y and y <= view.end.y:
					expect.append_array(all.slice(k, k + 5))
			culled = culled and some == expect
	check(culled, "It works out only the drops in sight")
	# Over the steel the light is full, by height: brightest round the
	# decks and low down, fainter up the mast, none below the foot.
	var bright: float = Shower.shine(Vector2(Tower.AXIS, 268.))
	var mast: float = Shower.shine(Vector2(Tower.AXIS, 170.))
	var leg: float = Shower.shine(Vector2(Tower.AXIS - Tower.half(340.) + .5, 340.))
	var off: float = Shower.shine(Vector2(Tower.AXIS + Tower.half(300.) + 2., 300.))
	check(
		bright > leg and leg > mast and mast > .3 and off > .2 and off < Shower.shine(Vector2(Tower.AXIS, 300.))
		and Shower.shine(Vector2(Tower.AXIS + Tower.half(300.) + Shower.CUT + .1, 300.)) == 0.
		and Shower.shine(Vector2(Tower.AXIS, Tower.FOOT + 4.)) == 0.,
		"The floodlights light the rain most round the decks and low down, fading off the steel"
	)
	# The floodlights' level dims it after a strike, and the climbing light
	# lifts it where the light passes.
	var keep := [shower.dim, shower.fade, shower.top]
	shower.dim = 1.
	shower.fade = 0.
	var plain: float = shower.strength(.4, 300.)
	shower.dim = .28
	var dipped: float = shower.strength(.4, 300.)
	shower.dim = 1.
	shower.fade = 1.
	shower.top = 300.
	var crest: float = shower.strength(.4, 300.)
	var below: float = shower.strength(.4, 380.)
	shower.dim = keep[0]
	shower.fade = keep[1]
	shower.top = keep[2]
	check(
		is_equal_approx(plain, .4) and is_equal_approx(dipped, .4 * .28) and crest > .85 and below > .4 and below < crest,
		"It dims with the floodlights after a strike and brightens as the climbing light passes"
	)
	# Thirty times a second at most, only through the higher powers, and
	# once more to clear.
	var state := [shower._drawn, shower._calm, shower._on]
	shower._drawn = -INF
	shower._calm = false
	shower._on = false
	var paced: bool = shower.due(1., false, true) and not shower.due(1.02, false, true) and shower.due(1.04, false, true)
	paced = paced and shower.due(1.08, false, false) and not shower.due(1.12, false, false) and not shower.due(1.2, true, false)
	paced = paced and shower.due(1.21, false, true) and shower.due(1.22, true, true)
	shower._drawn = state[0]
	shower._calm = state[1]
	shower._on = state[2]
	var steady := true
	for n in 40:
		steady = steady and Shower.lean(n * 1.1, true) == Shower.WIND
	check(paced and steady, "It redraws at most thirty times a second through the higher powers, clears once below them and holds its slant with reduced flashes")


func check_airship(s) -> void:
	# An advertising airship cruises out from behind the inn, comes about
	# short of the lattice tower and cruises back, its LED panel scrolling
	# an original harbour company's name.
	var ship = s.rail._bay.airship
	var Ship = ship.get_script()
	var hidden: bool = not Ship.flying(0.) and not Ship.flying(Ship.LEG.x - .1) and Ship.flying(Ship.LEG.x + .1)
	var gone: float = Ship.LEG.x + Ship.LEG.y + Ship.LEG.z + Ship.LEG.w
	hidden = hidden and Ship.flying(gone - .1) and not Ship.flying(gone + .1) and Ship.flying(Ship.LEG.x + Ship.PERIOD + .1)
	# The inn's roof begins at x 527.5: the airship's tail and nose, wherever
	# the scope's drift carries it, start and end their run behind it.
	var start: Vector3 = Ship.route(Ship.LEG.x)
	var end: Vector3 = Ship.route(gone - .01)
	hidden = hidden and start.x - Ship.SIZE.x * .5 - 20. > Ship.INN and end.x - Ship.SIZE.x * .5 - 20. > Ship.INN
	check(hidden, "The airship comes out from behind the inn and goes back behind it between runs")
	var smooth := true
	var out := true
	var back := true
	var low := INF
	var clear := true
	var areas: Array[Rect2] = [
		Rect2(0., 0., 475., 100.), Rect2(0., 0., 245., 178.), Rect2(115., 175., 80., 130.),
		Rect2(0., 180., 200., 100.), Rect2(400., 300., 22., 50.), Rect2(441., 255., 34., 27.)
	]
	var envelope: PackedVector2Array = Ship.Hull.envelope()
	var last: Vector3 = Ship.route(0.)
	for n in 9600:
		var t := n * .05
		var at: Vector3 = Ship.route(t)
		if Ship.flying(t) and Ship.flying(t - .05):
			smooth = smooth and Vector2(at.x - last.x, at.y - last.y).length() < .25 and absf(at.z - last.z) < .02
		last = at
		var u := fposmod(t - Ship.LEG.x, Ship.PERIOD)
		if Ship.flying(t) and u < Ship.LEG.y:
			out = out and at.z == 1.
		if Ship.flying(t) and u > Ship.LEG.y + Ship.LEG.z:
			back = back and at.z == -1.
		if not Ship.flying(t):
			continue
		var shape := Transform2D(0., Vector2(Ship.width(at.z), 1.), 0., Vector2(at.x, at.y + .5)) * envelope
		for v in shape:
			low = minf(low, v.distance_to(Vector2(420., 177.)))
		var box := Rect2(at.x - Ship.SIZE.x * .5 - 20., at.y - Ship.SIZE.y * .5 - 7.2, Ship.SIZE.x + 40., Ship.SIZE.y + 16.6)
		for area in areas:
			clear = clear and not box.intersects(area)
	check(smooth and out and back, "It cruises slowly, nose first both ways, and comes about smoothly")
	check(clear and low > 30., "It passes under the moon and clear of the HUD, the lantern, the signal and the screen (%.0f)" % low)
	check(
		is_equal_approx(Ship.width(1.), 1.) and is_equal_approx(Ship.width(-1.), -1.) and is_equal_approx(Ship.width(0.), Ship.ROUND)
		and absf(Ship.width(.5)) > Ship.ROUND and absf(Ship.width(.5)) < 1.,
		"Nose or tail on, it narrows to its round section"
	)
	var Board = Ship.Board
	var lettered := true
	for letter in Board.TEXT:
		lettered = lettered and not Board.strokes(letter).is_empty() or letter == " "
	var image: Image = Board.dots()
	var cells := 0
	for k in Board.TEXT.length():
		var on := 0
		for x in Ship.Ticker.CELL:
			for y in Ship.Ticker.CELL:
				on += int(image.get_pixel(k * Ship.Ticker.CELL + x, y).a > .5)
		cells += int(on > 0)
	var steps: bool = Board.step(10.) != Board.step(10.2) and Board.step(10.) == Board.step(10.01)
	check(lettered and cells == Board.TEXT.length() and steps, "Its panel scrolls the company's name a whole column at a time")
	var reads := []
	for t in [Ship.LEG.x + 20., Ship.LEG.x + Ship.LEG.y + Ship.LEG.z + 20.]:
		ship.present(t, false)
		reads.append(ship.panel.get_global_transform().x.x > 0. and ship.hull.get_global_transform().x.x * (1. if t < 50. else -1.) > 0.)
	ship.present(Ship.LEG.x + Ship.LEG.y + Ship.LEG.z * .5, false)
	var turned: bool = ship.panel.modulate.a == 0.
	check(reads == [true, true] and turned, "Its text reads the right way on both legs, and the panel turns away as it comes about")
	var beats := Vector2(INF, -INF)
	var steady := true
	for n in 400:
		var level: float = Ship.Lights.beat(n * .01, false)
		beats = Vector2(minf(beats.x, level), maxf(beats.y, level))
		steady = steady and Ship.Lights.beat(n * .01, true) == Ship.Lights.beat(0., true)
	check(beats.x < .2 and beats.y > .95 and steady, "Its beacons beat, and glow steadily with reduced flashes")
	check(
		Ship.Lights.side(1.) == Ship.PORT and Ship.Lights.side(-1.) == Ship.STARBOARD,
		"It shows its red light flying left and its green light flying right"
	)
	ship.present(Ship.LEG.x + 20., false, 1.)
	var flashed: Color = ship.hull.modulate
	ship.present(Ship.LEG.x + 20., false, 0.)
	check(flashed.r > 1.5 and ship.hull.modulate == Color.WHITE, "Lightning lights its envelope")
	var shown: float = Ship.LEG.x + 20.
	for t in [1., 2., shown, shown]:
		ship.present(t, false, 0., Vector2(4., 1.))
	var where: Vector3 = Ship.route(shown)
	check(
		ship.position.is_equal_approx(Vector2(where.x + 4., where.y + 1. + .5 * sin(shown * .7))),
		"The scope's drift carries it without adding up while it waits"
	)


func check_searchlights(s) -> void:
	# Two searchlights on the cinema's roof sweep slow, crossing arcs up to
	# the cloud base, behind the lattice tower.
	var far = s.rail._bay._bay
	var lights = far.searchlights
	var Lights = lights.get_script()
	check(
		lights.get_parent() == far and lights.get_index() < far.tower.get_index()
		and lights.material is CanvasItemMaterial and lights.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
		"The searchlights shine on the far plane, behind the lattice tower"
	)
	var roofed := true
	for lamp in Lights.LAMPS:
		var at: Vector2 = lamp[0]
		var on := false
		for rect: Rect2 in far._solid:
			on = on or (absf(rect.position.y - far.marquee.ROOF) < .3 and rect.position.x < at.x - .8 and rect.end.x > at.x + .8)
		roofed = roofed and on and at.y < far.marquee.ROOF and at.y > far.marquee.ROOF - 1.
		roofed = roofed and at.x > far.marquee.FACE.end.x + 1.
	check(roofed, "Both lamps stand on the cinema's roof, beside its sign")
	var slow := true
	var crossed := Vector2.ZERO
	var clear := true
	var moon := INF
	var areas: Array[Rect2] = [
		Rect2(0., 0., 475., 100.), Rect2(0., 0., 245., 178.), Rect2(115., 175., 80., 130.),
		Rect2(0., 180., 200., 100.), Rect2(400., 300., 22., 50.), Rect2(441., 255., 34., 27.)
	]
	for n in 1600:
		var t := n * .25
		for i in Lights.LAMPS.size():
			slow = slow and absf(Lights.aim(t + .1, i) - Lights.aim(t, i)) < .02
			var shape: PackedVector2Array = Lights.outline(t, i, 2.6)
			var top: Vector2 = Lights.reach(t, i)
			var patch := Rect2(top - Vector2(15., 5.), Vector2(30., 10.))
			for area in areas:
				var corners := PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
				clear = clear and Geometry2D.intersect_polygons(shape, corners).is_empty() and not patch.intersects(area)
			var from: Vector2 = Lights.LAMPS[i][0]
			for k in 21:
				moon = minf(moon, from.lerp(top, k / 20.).distance_to(Vector2(420., 177.)))
		var gap: float = Lights.aim(t, 0) - Lights.aim(t, 1)
		crossed = Vector2(maxf(crossed.x, gap), minf(crossed.y, gap))
	check(slow and crossed.x > .05 and crossed.y < -.05, "The beams sweep slowly and cross now and then")
	check(clear and moon > 60., "The beams and the patches they light stay clear of the HUD, the lantern, the signal, the screen and the moon (%.0f)" % moon)
	var from: Vector2 = Lights.LAMPS[0][0]
	var t0 := 50.
	var top: Vector2 = Lights.reach(t0, 0)
	check(
		Lights.light(t0, 0, from.lerp(top, .02)) > .95 and Lights.light(t0, 0, from.lerp(top, .5)) < .8
		and Lights.light(t0, 0, from.lerp(top, .5)) > .5 and Lights.light(t0, 0, from.lerp(top, .5) + Vector2(12., 0.)) == 0.
		and Lights.light(t0, 0, top + Vector2(0., -2.)) == 0. and Lights.light(t0, 0, from + Vector2(0., 2.)) == 0.,
		"A beam is brightest by its lamp, fades as it climbs and ends at the cloud base"
	)
	lights.present(10., false, 1., 0.)
	var full: Color = lights.modulate
	lights.present(10., false, .3, 0.)
	var sagged: Color = lights.modulate
	lights.present(10., false, 1., 1.)
	var drowned: Color = lights.modulate
	lights.present(10., false, 1., 0.)
	check(
		full == Color.WHITE and sagged.r < .5 and drowned.a < .5,
		"The beams share the tower's brownout, and a flash drowns them"
	)
	var lit := 0
	var falling := true
	for n in 200:
		var t := n * .05
		for k in Lights.DROPS:
			var at: Vector2 = Lights.drop(t, k, Lights.WIND)
			var after: Vector2 = Lights.drop(t + .01, k, Lights.WIND)
			if after.y > at.y:
				falling = falling and absf((after.x - at.x) / (after.y - at.y) - Lights.WIND) < .001
			if Lights.light(t, 0, at) + Lights.light(t, 1, at) > .04:
				lit += 1
	check(falling and lit > 200, "Rain glints where it falls through a beam (%d lit)" % lit)
	# The glints the beams draw are the drops drop() places, lit as light()
	# and flare() say, worked out the quick way.
	var matched := true
	var glinted := 0
	var curtains = s.rail._bay.squall
	for i in 50:
		var t := 3. + i * 1.37
		for calm in [false, true]:
			lights.present(t, calm, 1., 0., curtains, Vector2(4., -3.))
			var quick: PackedFloat32Array = lights.glints()
			var plain := PackedFloat32Array()
			var slant: float = Lights.lean(t, calm)
			for k in Lights.DROPS:
				var u: float = t * lights._paces[k] + lights._starts[k]
				var cycle := floorf(u)
				var fall: float = (u - cycle) * Lights.SPACE.size.y
				var x: float = Lights.SPACE.position.x + Lights.SPACE.size.x * Lights.hashed(k * 1.37 + .5 + cycle * 4.13)
				var at := Vector2(x + slant * (fall - Lights.SPACE.size.y * .5), Lights.SPACE.position.y + fall)
				var bright := 0.
				for j in Lights.LAMPS.size():
					bright += Lights.light(t, j, at)
				if bright > .04:
					bright *= 1. + .6 * Lights.flare(curtains.haze(at + Vector2(4., -3.)))
				bright = minf(bright, 1.)
				if bright > .04:
					plain.append_array([at.x, at.y, bright])
			matched = matched and quick.size() == plain.size()
			glinted += plain.size() / 3
			for k in mini(quick.size(), plain.size()):
				matched = matched and absf(quick[k] - plain[k]) < .0001
	lights.present(0., false)
	check(matched and glinted > 300, "The beams draw exactly the rain drop(), light() and flare() light (%d compared)" % glinted)
	# The beams flare where a curtain of heavier rain sweeps through them.
	var squall = s.rail._bay.squall
	var offset: Vector2 = far.position - squall.position
	squall.present(32., 0., false)
	var core: float = squall.haze(Vector2(squall.middle(32., 0), 150.))
	var lean: float = squall.curtains[0].skew
	var leaned: float = squall.haze(Vector2(squall.middle(32., 0) - 200. * sin(lean), squall.TOP + 200. * cos(lean)))
	var between: float = squall.haze(Vector2(squall.middle(32., 0) + 600., 150.))
	check(core > .15 and leaned > .15 and between == 0., "The rain curtains' haze is thick down their leaning cores and clear between them")
	lights.present(32., false, 1., 0., squall, offset)
	var flared := 0.
	var soft := true
	for i in Lights.LAMPS.size():
		var samples: PackedFloat32Array = lights.veiled[i]
		for k in samples.size():
			flared = maxf(flared, samples[k])
			if k > 0:
				soft = soft and absf(samples[k] - samples[k - 1]) < .35
	squall.present(60., 0., false)
	lights.present(60., false, 1., 0., squall, offset)
	var none := 0.
	for i in Lights.LAMPS.size():
		for each in lights.veiled[i]:
			none = maxf(none, each)
	var held := true
	for t in [10., 30., 50.]:
		squall.present(t, 0., true)
		lights.present(t, true, 1., 0., squall, offset)
		for i in Lights.LAMPS.size():
			for k in lights.veiled[i].size():
				var at: Vector2 = Lights.LAMPS[i][0].lerp(Lights.reach(t, i), k / float(Lights.SAMPLES - 1))
				held = held and is_equal_approx(lights.veiled[i][k], Lights.flare(squall.haze(at + offset)))
	check(
		flared > .5 and soft and none == 0. and held,
		"A beam flares softly where a rain curtain sweeps through it, and only there (%.2f)" % flared
	)
	squall.present(10., 0., false)
	lights.present(10., false, 1., 0.)


func check_skysigns(s) -> void:
	var far = s.rail._bay._bay
	var signs = far.signs
	var Signs = signs.get_script()
	check(
		signs.get_parent() == far and signs.get_index() > far.marquee.get_index()
		and signs.get_index() < far.sparks.get_index(),
		"The neon signs stand on the far plane, after the cinema's sign and under the sparks"
	)
	var footprints: Array = Signs.footprints()
	var placed := true
	for blade in Signs.BLADES:
		var board: Rect2 = blade[0]
		var on := false
		for rect: Rect2 in far._solid:
			on = on or (rect.size.y > 100. and rect.encloses(board))
		placed = placed and on
	var roofed := false
	for rect: Rect2 in far._solid:
		roofed = roofed or (
			absf(rect.position.y - Signs.ROOF) < .5 and rect.position.x <= Signs.FACE.position.x
			and rect.end.x >= Signs.FACE.end.x
		)
	var clear := true
	for each: Rect2 in footprints:
		for rect: Rect2 in far._solid.slice(far._solid.size() - 17):
			clear = clear and not each.grow(2.).intersects(rect)
		clear = clear and not each.grow(2.).intersects(far.marquee.FACE)
	var away := true
	for each: Rect2 in footprints:
		for area: Rect2 in [Rect2(0., 0., 475., 100.), Rect2(0., 0., 245., 178.), Rect2(115., 175., 80., 130.), Rect2(0., 180., 200., 100.), Rect2(400., 300., 22., 50.), Rect2(441., 255., 34., 27.)]:
			away = away and not each.grow(8.).intersects(area)
		away = away and each.get_center().distance_to(Vector2(420., 177.)) > 80.
	check(
		placed and roofed and clear and away,
		"The blades hang on far blocks' faces and the roof sign stands on a roof, clear of the tower, the cinema, the lantern, the signal, the screen, the moon and the HUD"
	)
	var inside := true
	for sign in range(-1, Signs.BLADES.size()):
		var count: int = Signs.WORD.size() if sign < 0 else Signs.BLADES[sign][2].size()
		var holder: Rect2 = Signs.FACE if sign < 0 else Signs.BLADES[sign][0]
		for k in count:
			for line: PackedVector2Array in Signs.Shape.tubes(sign, k):
				for at in line:
					inside = inside and holder.grow(-.2).has_point(at)
					inside = inside and Signs.letter_at(at) == Vector2i(sign, k)
	check(inside, "Every tube lies on its own board, and each letter answers for its own tubes")
	# The roof sign lights letter by letter, holds, blinks twice and goes dark.
	var order := true
	var lit_at := [-1., -1., -1.]
	var blinks := 0
	var dark := 0.
	var was := false
	for n in int(Signs.CYCLE * 100.):
		var at_time: float = Signs.CYCLE * 3. + n * .01
		var levels := []
		for k in Signs.WORD.size():
			levels.append(Signs.level(at_time, k))
			if levels[k] == 1. and lit_at[k] < 0.:
				lit_at[k] = n * .01
		for k in range(1, Signs.WORD.size()):
			order = order and (levels[k] == 0. or lit_at[k - 1] >= 0.)
		var all_on: bool = levels.all(func(v): return v == 1.)
		var all_off: bool = levels.all(func(v): return v == 0.)
		if n * .01 > Signs.HOLD and all_on and not was:
			blinks += 1
		was = all_on
		dark += .01 * int(all_off)
	var staggered: bool = lit_at[0] < lit_at[1] and lit_at[1] < lit_at[2] and lit_at[2] < Signs.HOLD - 3.
	var steady := true
	for n in 300:
		for k in Signs.WORD.size():
			steady = steady and Signs.level(n * .07, k, true) == 1.
	check(
		order and staggered and blinks == 2 and dark > 2. and dark < 3.5 and steady,
		"The roof sign lights letter by letter, holds, blinks twice and goes dark; reduced flashes hold it lit"
	)
	var stutters := 0
	var strikes: float = Signs.CYCLE + Signs.DARK + Signs.STEP
	for n in 30:
		stutters += int(Signs.level(strikes + n * Signs.STRIKE / 30., 1) < 1.)
	check(
		Signs.level(strikes - .01, 1) == 0. and stutters > 0 and stutters < 30
		and Signs.level(strikes + Signs.STRIKE + .01, 1) == 1.,
		"Each tube stutters as it strikes, then burns steadily"
	)
	signs.present(Signs.CYCLE * 2. + 3., false, 1.)
	var full: Color = signs.modulate
	var spilled: float = signs.spill.modulate.a
	signs.present(Signs.CYCLE * 2. + 3., false, .3)
	var dipped: Color = signs.modulate
	signs.present(Signs.CYCLE * 2. + .1, false, 1.)
	check(
		spilled == 1. and signs.spill.modulate.a == 0. and dipped.r < full.r * .7 and dipped.b < dipped.r,
		"The roof sign's light comes and goes with its letters, and a strike on the tower dims the signs"
	)
	var hidden := true
	for each in far.visible_lamps():
		for rect: Rect2 in footprints:
			hidden = hidden and not rect.has_point(each[0])
	check(hidden and far.warnings[0].lamps.size() >= 15, "No lamp shows through the signs")
	# Rain falling through each sign's light catches its colour.
	var Glints = signs.glints.get_script()
	check(signs.glints.get_index() == signs.get_child_count() - 1, "The lit rain falls in front of the tubes")
	var falling := true
	var near_sign := true
	var fresh := 0
	var caught := [0., 0., 0.]
	var all_lit := PackedFloat32Array([1., 1., 1.])
	for sign in range(-1, Signs.BLADES.size()):
		var area: Rect2 = Glints.zone(sign)
		var reach: float = area.size.x * .5 + 2. + absf(Glints.WIND) * (area.size.y * .5 + Glints.MARGIN) + .01
		for k in Glints.DROPS[sign + 1]:
			var last := Vector2.INF
			for i in 300:
				var at: Vector2 = Glints.drop(i * .05, sign, k, Glints.WIND)
				near_sign = (
					near_sign and at.y >= area.position.y - Glints.MARGIN - .01
					and at.y <= area.end.y + Glints.MARGIN + .01 and absf(at.x - area.get_center().x) < reach
				)
				if last != Vector2.INF:
					if at.y > last.y:
						falling = falling and absf((at.x - last.x) / (at.y - last.y) - Glints.WIND) < .001
					else:
						fresh += 1
				last = at
				caught[sign + 1] = maxf(caught[sign + 1], Glints.shine(at, sign, all_lit, {}))
	check(near_sign and falling and fresh > 20, "Drops fall through each sign on the rain's slant, each fall on a new line")
	check(caught[0] > .9 and caught[1] > .9 and caught[2] > .9, "Each sign lights the rain falling through it")
	var none := PackedFloat32Array([0., 0., 0.])
	var middle := PackedFloat32Array([0., 1., 0.])
	var spot: Vector2 = Signs.Shape.cell(-1, 1).get_center()
	check(
		Glints.shine(spot, -1, none, {}) == 0. and Glints.shine(spot, -1, middle, {}) > .99
		and Glints.shine(Signs.Shape.cell(-1, 0).get_center(), -1, middle, {}) < .25,
		"On the roof sign the rain catches the light of the letters that burn"
	)
	var blade_spot: Vector2 = Signs.Shape.cell(0, 2).get_center()
	var smashed := {}
	for k in Signs.BLADES[0][2].size():
		smashed[Vector2i(0, k)] = true
	check(
		Glints.shine(blade_spot, 0, none, {}) > .99 and Glints.shine(blade_spot, 0, none, smashed) == 0.,
		"A blade lights its rain until its tubes are broken"
	)
	var least := 1.
	var most := -1.
	var still := true
	for i in 1200:
		var slant: float = Glints.lean(i * .05, 300.)
		least = minf(least, slant)
		most = maxf(most, slant)
		still = still and Glints.lean(i * .05, 300., true) == Glints.WIND
	check(
		most < 0. and least < Glints.WIND - .03 and most > Glints.WIND + .03 and still,
		"The lit rain leans left, further in a gust, and keeps the street's slant with reduced flashes"
	)


func check_ticker(s) -> void:
	var towers = s.rail._bay._towers
	var screen = towers.billboard
	var ticker = screen.ticker
	var Ticker = screen.Ticker
	var band: Rect2 = screen.BAND
	check(
		ticker.get_parent() == screen and ticker.get_index() < screen.glass.get_index()
		and band.position.y > screen.RECT.end.y + 2.5 and band.position.x >= 437. and band.end.x <= 479.,
		"The news ticker runs along a band under the screen, behind the screen's drips"
	)
	var image: Image = Ticker.dots()
	var whole: bool = image.get_width() == Ticker.TEXT.length() * Ticker.CELL and image.get_height() == Ticker.CELL
	var drawn := true
	for k in Ticker.TEXT.length():
		var glyph: String = Ticker.TEXT[k]
		whole = whole and Ticker.GLYPHS.has(glyph)
		var count := 0
		for r in Ticker.CELL:
			for c in Ticker.CELL:
				if image.get_pixel(k * Ticker.CELL + c, r).a > .5:
					count += 1
					drawn = drawn and c > 0 and c < Ticker.CELL - 1 and r > 0 and r < Ticker.CELL - 1
		drawn = drawn and (count > 0) == (glyph != " ")
	check(whole and drawn, "Every glyph of the message is drawn inside its own cell")
	var steps := true
	for n in 600:
		var a: int = Ticker.step(n * .05)
		var b: int = Ticker.step(n * .05 + 1.)
		steps = steps and posmod(b - a, image.get_width()) in [27, 28, 29]
	check(steps, "The band steps along the message a whole column at a time and loops")
	var clear := true
	for tv in towers.windows.tvs:
		clear = clear and not (tv.visible and tv.rect.intersects(band.grow(6.)))
	for room in towers.windows.lights.rooms:
		clear = clear and not room.rect.intersects(band.grow(6.))
	check(clear, "No flickering window sits on the ticker")


func check_lift(s) -> void:
	var towers = s.rail._bay._towers
	var lift = towers.lift
	var Windows = towers.windows.get_script()
	check(
		lift.get_parent() == towers and lift.get_index() == towers.windows.get_index() + 1
		and lift.get_index() < towers.billboard.get_index(),
		"The spire's lift rides over the rooms and under the screen"
	)
	var placed: bool = lift.stops.size() >= 10 and lift.visible
	for y: float in lift.stops:
		var cab := Rect2(lift.X - lift.CAB.x * .5, y, lift.CAB.x, lift.CAB.y)
		placed = placed and Windows.VIEW.encloses(cab) and not towers.covered(cab.grow(1.), towers._spire_after)
		for area: Rect2 in Windows.CLEAR:
			placed = placed and not area.intersects(cab.grow(9.))
	check(placed, "%d lift stops inside the spire, clear of the lantern and of the roofs in front" % lift.stops.size())
	var visited := {}
	var fastest := 0.
	var held := 0.
	var longest := 0.
	var last: float = lift.cab(0.)
	var step := .05
	for i in roundi(lift.cycle / step):
		var y: float = lift.cab((i + 1) * step)
		fastest = maxf(fastest, absf(y - last) / step)
		if y == last:
			held += step
			longest = maxf(longest, held)
		else:
			held = 0.
		if lift.stops.has(y):
			visited[y] = true
		last = y
	check(
		visited.size() >= 6 and fastest <= lift.SPEED * 1.2 and fastest > lift.SPEED * .5 and longest >= 2.
		and is_equal_approx(lift.cab(3.), lift.cab(3. + lift.cycle)),
		"The cab waits at %d floors, rides at up to %.1f a second and repeats every %.0f s" % [visited.size(), fastest, lift.cycle]
	)


func check_surge(s) -> void:
	var city = s.rail._bay
	var screen = city._towers.billboard
	var Storm = s.Storm
	var shown := func() -> float:
		var most := 0.
		for show in screen.programmes:
			if show.visible:
				most = maxf(most, show.modulate.a)
		return most
	var k := 0
	while not Storm.on_tower(k):
		k += 1
	var hit: float = Storm.strike_time(k)
	city.present(hit - .2, Vector2.ZERO, false)
	var before: float = shown.call()
	var ticking: float = screen.ticker.modulate.a
	city.present(hit + .1, Vector2.ZERO, false)
	var torn: bool = screen.tear.visible
	city.present(hit + .5, Vector2.ZERO, false)
	var dark: float = shown.call()
	var quiet: float = screen.ticker.modulate.a
	city.present(hit + 1.2, Vector2.ZERO, false)
	var wiping: bool = screen.scan.visible
	city.present(hit + 1.8, Vector2.ZERO, false)
	var after: float = shown.call()
	check(
		before == 1. and ticking == 1. and torn and dark < .02 and quiet < .02 and wiping and after == 1.
		and not screen.tear.visible and screen.ticker.modulate.a == 1.,
		"A strike on the tower tears the screen and blacks it out with its ticker, and the refresh line brings it back"
	)
	var top: int = screen.programmes.map(func(p): return p.get_index()).max()
	check(
		screen.unlit.get_index() == 0 and screen.tear.get_index() > top
		and screen.tear.get_index() < screen.glass.get_index(),
		"The dark panel lies under the programmes, the tear over them and under the rain"
	)
	city.present(hit + .5, Vector2.ZERO, true)
	var steady: float = shown.call()
	var other := 0
	while Storm.on_tower(other):
		other += 1
	city.present(Storm.strike_time(other) + .5, Vector2.ZERO, false)
	var elsewhere: float = shown.call()
	check(
		steady == 1. and not screen.tear.visible and elsewhere == 1.,
		"Reduced flashes, and bolts that miss the tower, leave the screen running"
	)


func check_screen_shot(s) -> void:
	# A miss that crosses the bay to the video screen holes the panel once
	# the round arrives. It stays a miss and a restart mends the panel.
	game.reset()
	tick(4)
	var city = s.rail._bay
	var screen = city._towers.billboard
	var scar = screen.scar
	var to_stage: Transform2D = s.get_global_transform().affine_inverse() * city._towers.get_global_transform()
	var aim: Vector2 = screen.RECT.position + Vector2(9.5, 18.5)
	var fired: float = s.clock + s.offset
	var kind: String = game.fire(to_stage * aim)
	check(kind == "air" and game.result.is_empty(), "A round into the video screen is still a miss")
	var hole: Vector3 = scar.holes[0] if scar.holes.size() == 1 else Vector3.ZERO
	check(
		scar.holes.size() == 1 and Vector2(hole.x, hole.y).distance_to(aim - screen.RECT.position) < .01
		and is_equal_approx(hole.z, fired + city.FLIGHT),
		"The round is bound for the point it was aimed at, after its flight"
	)
	var early: int = scar._shown
	var jolted := false
	var shown := 0
	for i in 30:
		tick(1)
		var now: float = s.clock + s.offset
		if now < hole.z:
			early = maxi(early, scar._shown)
		elif now < hole.z + .1:
			jolted = jolted or screen.tear.visible
		shown = scar._shown
	check(early == 0 and shown == 1, "The panel stays whole until the round arrives")
	check(jolted, "The arriving round jolts the picture")
	check(
		scar.get_index() > screen.tear.get_index() and scar.get_index() < screen.glass.get_index(),
		"The hole lies over the picture and under the rain on the glass"
	)
	var tile: Rect2 = scar.module(0)
	check(
		tile.has_area() and screen.RECT.encloses(tile) and tile.has_point(aim),
		"The round kills the module behind the hole"
	)
	var lit := 0
	var flicker := 0
	var held := 0
	for i in 80:
		var now: float = s.clock + s.offset + i * .05
		screen.present(now, false)
		lit += int(scar._sparks[0].visible)
		flicker += int(scar._sparks[1].visible)
		screen.present(now, true)
		held += int(scar._sparks[0].visible)
	check(lit > 8 and lit < 60 and flicker == 0, "The shot module's rim shorts on and off, and only there")
	check(held == 0, "Reduced flashes hold the shorting LEDs off")
	var other: Vector2 = to_stage * (screen.RECT.position - Vector2(6., 0.))
	tick(60)
	var wide: String = game.fire(other)
	check(wide == "air" and scar.holes.size() == 1, "A round past the panel leaves it alone")
	game.reset()
	tick(1)
	check(scar.holes.is_empty() and scar._shown == 0, "A restart mends the screen")
	for i in screen.Scar.MOST + 2:
		screen.pierce(Vector2(3. + 4. * i, 5.), 0.)
	check(scar.holes.size() == screen.Scar.MOST, "The panel takes only a handful of holes")
	screen.mend()
	check_sky_hits(s)


func check_sky_hits(s) -> void:
	# The crane's hook, the hotel sign and the cinema's bulbs answer a stray
	# round too, once it arrives, and each throws sparks. All stay misses.
	game.reset()
	tick(4)
	var city = s.rail._bay
	var towers = city._towers
	var near: Transform2D = s.get_global_transform().affine_inverse() * towers.get_global_transform()
	var far: Transform2D = s.get_global_transform().affine_inverse() * city._bay.get_global_transform()
	var hook = towers.rooftops.hook
	var now: float = s.clock + s.offset
	var block: Vector2 = hook.centre(now)
	check(game.fire(near * (block + Vector2(-1.2, 0.))) == "air" and game.result.is_empty(), "A round on the crane's hook is a miss")
	var knocked: bool = hook.knocks.size() == 1 and hook.knocks[0].y < -.3
	var sway := 0.
	var widest := 0.
	var settled := 0.
	var Hook = hook.get_script()
	for i in 600:
		var at_time: float = now + i * .05
		var extra: float = hook.angle(at_time) - Hook.swing(at_time, hook.steady)
		if at_time < now + city.FLIGHT:
			sway = maxf(sway, absf(extra))
		elif at_time < now + 6.:
			widest = maxf(widest, absf(extra))
		elif at_time > now + 25.:
			settled = maxf(settled, absf(extra))
	check(knocked and sway == 0. and widest > .2 and settled < .05, "The hook swings away from the side it was hit, once the round arrives, and settles")
	var clear := true
	for i in 200:
		var end: Vector2 = hook.centre(now + i * .05)
		clear = clear and end.x + 2. < towers.billboard.RECT.position.x
	check(clear, "A knocked hook swings clear of the screen")
	check(towers.sparks.bursts.size() == 1 and towers.sparks.get_index() == towers.get_child_count() - 1, "The hook throws sparks over everything on the towers")
	tick(60)
	var Neon = towers.billboard.Neon
	var tube: Vector2 = Neon.AT + Vector2(1.5, 1.2 + 6.2 * 2. + 2.5)
	var aimed: float = s.clock + s.offset
	check(game.fire(near * tube) == "air" and game.result.is_empty(), "A round on the hotel sign is a miss")
	var neon = towers.billboard.neon
	var lit_before: int = neon.broken
	tick(int(city.FLIGHT / .05) + 2)
	check(lit_before == 0 and neon.broken == 4 and towers.billboard.fault.broken == 4, "The round breaks the bottom character's tube when it arrives")
	check(Neon.glyph(Neon.AT + Vector2(1.5, 4.)) == 0 and Neon.glyph(Neon.AT + Vector2(1.5, 10.)) == 1 and Neon.glyph(Neon.AT + Vector2(6., 10.)) == -1, "Each character answers only for its own tubes")
	var tubes_at: Array = towers.sparks.bursts.map(func(b): return b[1])
	check(tubes_at.size() == 2 and is_equal_approx(tubes_at[1], aimed + city.FLIGHT), "The tube throws sparks when the round arrives")
	tick(60)
	var sign = city._bay.marquee
	var ring: PackedVector2Array = sign.Bulbs.ring()
	var covered: bool = towers.covered(Rect2(near.affine_inverse() * (far * ring[4]), Vector2.ZERO).grow(.05), 0)
	check(not covered, "Nothing on the near towers hides the cinema's top row")
	check(game.fire(far * ring[4]) == "air" and game.result.is_empty(), "A round on the cinema's bulbs is a miss")
	tick(int(city.FLIGHT / .05) + 2)
	var dead: int = sign.dead(s.clock + s.offset)
	check(dead & (1 << 4) != 0 and dead & ~((1 << 3) | (1 << 4) | (1 << 5)) == 0, "The round pops only the bulbs it strikes")
	var painted := 0
	for row in sign.bulbs:
		painted |= row.dead
	check(painted == dead and city._bay.sparks.bursts.size() == 1, "Popped bulbs stay dark and spark once")
	var spill: float = sign.spill.modulate.a
	var sum := 0.
	for row in sign.bulbs:
		sum += row.modulate.a
	check(spill < clampf(sum / sign.PHASES * 1.6, 0., 1.) + .0001, "The sign throws a little less light")
	# A round on a letter of the roof sign breaks its tube.
	tick(60)
	var signs = city._bay.signs
	var Signs = signs.get_script()
	var letter_at: Vector2 = Signs.Shape.cell(-1, 0).get_center()
	check(
		not towers.covered(Rect2(near.affine_inverse() * (far * letter_at), Vector2.ZERO).grow(.05), 0),
		"Nothing on the near towers hides the roof sign's first letter"
	)
	var sent: float = s.clock + s.offset
	var bursts: int = city._bay.sparks.bursts.size()
	check(game.fire(far * letter_at) == "air" and game.result.is_empty(), "A round on the roof sign is a miss")
	var early: bool = signs.broken(sent + city.FLIGHT - .05, -1, 0)
	tick(int(city.FLIGHT / .05) + 2)
	var later: float = s.clock + s.offset
	var unlit := true
	for i in 200:
		signs.present(later + i * .05, false)
		unlit = unlit and signs.letters[0].modulate.a == 0.
	signs.present(later, false)
	check(
		not early and signs.broken(later, -1, 0) and not signs.broken(later, -1, 1) and unlit
		and city._bay.sparks.bursts.size() == bursts + 1,
		"The round breaks the letter's tube when it arrives: it sparks once and stays dark"
	)
	var Sparks = towers.sparks.get_script()
	var flying := true
	for i in Sparks.FRAGMENTS:
		var key: float = 3.3
		flying = flying and Sparks.lifetime(key, i) <= Sparks.LIFE and Sparks.fragment(Vector2.ZERO, key, i, .3).y < 2.5
	check(flying, "Sparks fly out and fall within their life")
	towers.sparks.present(aimed + city.FLIGHT + .05, true)
	check(not towers.sparks._alive, "No sparks with reduced flashes")
	var cracks = towers.cracks
	var open := Vector2.INF
	var behind := Vector2.INF
	for row in cracks.ROWS:
		for dx in range(-18, 19, 2):
			var spot: Vector2 = cracks.ANCHOR + Vector2(dx, row * cracks.STOREY + 2.7)
			if not cracks.pane(spot).has_area():
				continue
			if towers.covered(Rect2(spot, Vector2.ZERO).grow(.05), towers._spire_after):
				behind = spot if behind == Vector2.INF else behind
			elif open == Vector2.INF:
				open = spot
	check(open != Vector2.INF and behind != Vector2.INF, "Some of the spire's glass shows and some lies behind nearer blocks")
	check(not cracks.pierce(behind, 0.) and cracks.cracks.is_empty(), "Glass behind a nearer block never cracks")
	tick(60)
	check(game.fire(near * open) == "air" and game.result.is_empty(), "A round on the spire is a miss")
	var whole: int = cracks._shown
	tick(int(city.FLIGHT / .05) + 2)
	check(whole == 0 and cracks._shown == 1 and cracks.cracks.size() == 1, "The spire's pane cracks when the round arrives")
	check(cracks.get_index() == towers.lift.get_index() + 1, "The cracks lie over the lift in the spire's core")
	game.reset()
	tick(1)
	check(
		hook.knocks.is_empty() and neon.broken == 0 and sign.pops.is_empty() and sign.dead(1e6) == 0
		and towers.sparks.bursts.is_empty() and city._bay.sparks.bursts.is_empty() and cracks.cracks.is_empty()
		and signs.breaks.is_empty(),
		"A restart stills the hook, relights the signs, relamps the cinema and mends the spire"
	)
	check_sky_hits_more(s)


func check_sky_hits_more(s) -> void:
	# The news ticker, the red lamps and the steel of the crane and the
	# lattice tower answer stray rounds too.
	game.reset()
	tick(4)
	var city = s.rail._bay
	var towers = city._towers
	var bay = city._bay
	var near: Transform2D = s.get_global_transform().affine_inverse() * towers.get_global_transform()
	var far: Transform2D = s.get_global_transform().affine_inverse() * bay.get_global_transform()
	var ticker = towers.billboard.ticker
	var band: Rect2 = towers.billboard.BAND
	var aimed: float = s.clock + s.offset
	check(game.fire(near * band.get_center()) == "air" and game.result.is_empty(), "A round on the news ticker is a miss")
	var before: int = ticker.killed(aimed + city.FLIGHT - .01)
	tick(int(city.FLIGHT / .05) + 2)
	check(before == 0 and ticker.dead.size() == 1 and ticker._killed == 1, "The ticker loses a stretch of dots when the round arrives")
	check(towers.sparks.bursts.size() == 1 and towers.sparks.bursts[0][2] == city.PANEL, "The ticker throws the panel's sparks")
	tick(40)
	var jib: Vector2 = towers.CRANE + Vector2(-50., -24.)
	check(towers.crane(jib) and not towers.crane(jib + Vector2(0., 8.)), "The crane's jib and mast take a round, the air under them does not")
	check(game.fire(near * jib) == "air" and game.result.is_empty(), "A round on the crane is a miss")
	check(towers.sparks.bursts.size() == 2 and towers.sparks.bursts[1][2] == city.STEEL, "The crane throws steel sparks")
	tick(40)
	var Tower = bay.tower.get_script()
	var steel := Vector2.INF
	for y in range(240, 350, 6):
		var spot := Vector2(311., y)
		var seen: Vector2 = near.affine_inverse() * (far * spot)
		if Tower.struck(spot) and not towers.covered(Rect2(seen, Vector2.ZERO).grow(.05), 0) and bay.lamp_at(spot) == Vector2.INF:
			steel = spot
			break
	check(steel != Vector2.INF and not Tower.struck(Vector2(311. + Tower.half(300.) + 2., 300.)), "Some of the lattice shows, and rounds pass beside it")
	check(game.fire(far * steel) == "air" and game.result.is_empty(), "A round on the lattice tower is a miss")
	check(bay.sparks.bursts.size() == 1 and bay.sparks.bursts[0][2] == city.STEEL, "The lattice throws steel sparks")
	# A red lamp that shows goes out once its round arrives, and only it.
	var lamps: Array = towers.warnings[0].lamps
	var spot: Vector2 = lamps[0][0]
	var now: float = s.clock + s.offset
	city.pierce(near * spot, now)
	check(towers.outages.size() == 1, "A round on a red lamp is bound for it")
	towers.pulse(now + city.FLIGHT - .05, false)
	var lit_before: bool = not towers.warnings[0].out.has(spot)
	towers.pulse(now + city.FLIGHT + .05, false)
	check(lit_before and towers.warnings[0].out.has(spot) and towers.warnings[0].out.size() == 1, "The lamp goes out when the round arrives, and only it")
	var hidden := Vector2.INF
	for lamp in bay.warnings[0].lamps + bay.warnings[1].lamps:
		var seen: Vector2 = near.affine_inverse() * (far * lamp[0])
		if towers.covered(Rect2(seen, Vector2.ZERO).grow(.05), 0):
			hidden = lamp[0]
			break
	check(hidden != Vector2.INF, "Some far lamps stand behind the near towers")
	city.pierce(far * hidden, now)
	check(bay.outages.is_empty(), "A far lamp behind a near tower cannot be put out")
	game.reset()
	tick(1)
	check(
		ticker.dead.is_empty() and towers.outages.is_empty() and towers.warnings[0].out.is_empty()
		and bay.outages.is_empty() and towers.sparks.bursts.is_empty() and bay.sparks.bursts.is_empty(),
		"A restart relights the ticker and the lamps"
	)
	check_vent_hits(s)


func check_sky_sounds(s) -> void:
	# A stray round that strikes the skyline is heard a moment after its
	# sparks: a faint ring off steel, a pop off glass, tubes, panels, bulbs
	# and lamps, later from further off. A round into open sky is silent.
	var city = s.rail._bay
	var City = city.get_script()
	var steel: Dictionary = City.heard(City.STEEL, 10., 0)
	var tube: Dictionary = City.heard(City.TUBE, 10., 2)
	check(
		steel.cue == "tink" and is_equal_approx(steel.at, 10. + City.HEARD[0])
		and tube.cue == "pop" and is_equal_approx(tube.at, 10. + City.HEARD[2])
		and City.heard(City.PANEL, 0., 1).cue == "pop" and City.heard(City.LAMP, 0., 1).cue == "pop"
		and City.heard(City.BULB, 0., 2).cue == "pop"
		and City.heard(city.expressway.STEEL, 0., 0).cue == "tink" and City.heard(city.expressway.GLASS, 0., 0).cue == "pop",
		"Steel rings across the bay, and glass, tubes, panels, bulbs and lamps break"
	)
	check(
		City.HEARD[0] > 0. and City.HEARD[0] < City.HEARD[1] and City.HEARD[1] < City.HEARD[2] and City.HEARD[2] < 2.,
		"A strike is heard after its sparks, later from further off"
	)
	var cues: Dictionary = game.sound.CUES
	check(
		cues.has("tink") and cues.has("pop") and cues["tink"].get_length() < 2. and cues["pop"].get_length() < 2.,
		"Both distant strikes are short sounds"
	)
	game.reset()
	tick(4)
	var towers = city._towers
	var bay = city._bay
	var near: Transform2D = s.get_global_transform().affine_inverse() * towers.get_global_transform()
	var far: Transform2D = s.get_global_transform().affine_inverse() * bay.get_global_transform()
	var heard: Array = []
	var listen := func(kind: String, at: Vector2) -> void:
		if kind in ["tink", "pop"]:
			heard.append([kind, at, s.clock + s.offset])
	s.cue.connect(listen)
	var jib: Vector2 = near * (towers.CRANE + Vector2(-50., -24.))
	var fired: float = s.clock + s.offset
	check(game.fire(jib) == "air" and game.result.is_empty(), "A round on the crane is still a miss")
	var due: float = fired + city.FLIGHT + City.HEARD[1]
	var early := 0
	while s.clock + s.offset < due - .06:
		tick(1)
		early += heard.size()
	tick(3)
	check(
		early == 0 and heard.size() == 1 and heard[0][0] == "tink" and heard[0][1].is_equal_approx(jib)
		and heard[0][2] >= due - .001 and heard[0][2] < due + .06,
		"The crane rings across the bay a moment after its sparks, panned to the strike"
	)
	tick(20)
	var letter: Vector2 = far * bay.signs.get_script().Shape.cell(-1, 0).get_center()
	fired = s.clock + s.offset
	check(game.fire(letter) == "air" and game.result.is_empty(), "A round on the roof sign is still a miss")
	tick(int((city.FLIGHT + City.HEARD[2]) / .05) + 3)
	check(
		heard.size() == 2 and heard[1][0] == "pop" and heard[1][1].is_equal_approx(letter)
		and heard[1][2] >= fired + city.FLIGHT + City.HEARD[2] - .001,
		"The far sign's tube pops later still"
	)
	tick(20)
	var sky := Vector2(470., 110.)
	check(city.pierce(sky, s.clock + s.offset).is_empty(), "Nothing across the bay stands in the open sky")
	check(game.fire(sky) == "air" and game.result.is_empty(), "A round into open sky is a miss")
	tick(int((city.FLIGHT + City.HEARD[2]) / .05) + 6)
	check(heard.size() == 2, "A round into open sky makes no sound across the bay")
	game.reset()
	tick(4)
	check(game.fire(jib) == "air", "Another round on the crane")
	game.reset()
	tick(int((city.FLIGHT + City.HEARD[1]) / .05) + 6)
	check(heard.size() == 2, "A restart silences a strike still crossing the bay")
	s.cue.disconnect(listen)


func check_vent_hits(s) -> void:
	# A round that holes a rooftop cooling tower sets steam jetting from
	# the hole, out of the side it struck, and thins the plume above. The
	# jet dies away as the tower bleeds down. It stays a miss.
	game.reset()
	tick(4)
	var city = s.rail._bay
	var towers = city._towers
	var roofs = towers.rooftops
	var Rooftops = roofs.get_script()
	var Steam = roofs.Steam
	var near: Transform2D = s.get_global_transform().affine_inverse() * towers.get_global_transform()
	var base: Vector2 = Rooftops.PLUMES[0][0]
	var left := Vector2(-3.4, .5)
	check(
		Steam.pressure(-.1) == 0. and Steam.pressure(0.) == 1. and absf(Steam.pressure(Rooftops.BLEED) - exp(-1.)) < .001
		and Steam.pressure(60.) == 0.,
		"A holed tower blows hard at first and bleeds down within the minute"
	)
	check(
		not roofs.pierce(base + Vector2(0., -12.), 0.) and not roofs.pierce(base + Vector2(8., 0.), 0.)
		and roofs._steam.holes.is_empty(),
		"Rounds through the plume or past the housing hole nothing"
	)
	var aimed: float = s.clock + s.offset
	check(game.fire(near * (base + left)) == "air" and game.result.is_empty(), "A round on a cooling tower is a miss")
	var holes: Array = roofs._steam.holes
	check(
		holes.size() == 1 and holes[0][0] == 0 and holes[0][1].is_equal_approx(left)
		and absf(holes[0][2] - aimed - city.FLIGHT) < .06,
		"The round holes the housing where it struck, when it arrives"
	)
	check(
		towers.sparks.bursts.size() == 1 and towers.sparks.bursts[0][2] == city.STEEL,
		"The housing throws steel sparks"
	)
	var arrive: float = holes[0][2]
	var quiet := true
	var furthest := 0.
	var rising := true
	for i in Rooftops.JETS:
		quiet = quiet and Steam.jet(arrive - .05, base, left, arrive, i)[2] == 0.
		for k in 30:
			var puff: Array = Steam.jet(arrive + .5 + k * .1, base, left, arrive, i)
			if puff[2] > .02:
				furthest = minf(furthest, puff[0].x - (base.x + left.x))
				rising = rising and puff[0].y <= base.y + left.y + .01
	var right := Vector2(3.6, 0.)
	var reach := 0.
	for i in Rooftops.JETS:
		var puff: Array = Steam.jet(arrive + 1., base, right, arrive, i, true)
		if puff[2] > .02:
			reach = maxf(reach, puff[0].x - (base.x + right.x))
	check(quiet and furthest < -8. and reach > 6. and rising, "Steam jets out of the side the round struck, and rises")
	var early: float = 0.
	var late: float = 0.
	for i in Rooftops.JETS:
		early = maxf(early, Steam.jet(arrive + 2., base, left, arrive, i)[2])
		late = maxf(late, Steam.jet(arrive + 30., base, left, arrive, i)[2])
	check(
		early > .3 and late < early * .2 and roofs._steam.vent(0, arrive + 1.) < .55
		and roofs._steam.vent(0, arrive - .1) == 1. and roofs._steam.vent(0, arrive + 80.) == 1.,
		"The jet dies away, and the plume above thins while it blows"
	)
	for i in 6:
		roofs.pierce(base + Vector2(-4. + i * 1.5, 0.), arrive)
	check(roofs._steam.holes.size() == Rooftops.HOLES, "A tower shows a few holes at most")
	game.reset()
	tick(1)
	check(roofs._steam.holes.is_empty() and towers.sparks.bursts.is_empty(), "A restart mends the cooling tower")
	check_setback_hits(s)


func check_setback_hits(s) -> void:
	# The twin setback towers' curtain walls crack like the spire's glass,
	# pane by pane between their mullions and spandrels.
	game.reset()
	tick(4)
	var city = s.rail._bay
	var towers = city._towers
	var cracks = towers.cracks
	var Cracks = cracks.get_script()
	var near: Transform2D = s.get_global_transform().affine_inverse() * towers.get_global_transform()
	var left := Vector2(361.5, 273.5)
	var right := Vector2(389.3, 281.)
	var glass: Rect2 = Cracks.pane(left)
	var framed: bool = (
		glass.has_area() and Cracks.tower(left) == 1 and Cracks.pane(right).has_area()
		and glass.position.x > Cracks.SETBACKS.x + 2.6 and glass.end.x < Cracks.SETBACKS.x + 6.1
		and glass.position.y > Cracks.SETBACKS.y + 5.5 and glass.end.y < Cracks.SETBACKS.y + 11.5
		and Cracks.tower(Cracks.ANCHOR + Vector2(0., 62.5)) == 0
	)
	var bars: bool = (
		not Cracks.pane(Cracks.SETBACKS + Vector2(6.425, 8.)).has_area()
		and not Cracks.pane(Cracks.SETBACKS + Vector2(8., 12.195)).has_area()
		and not Cracks.pane(Cracks.SETBACKS + Vector2(20., 8.)).has_area()
		and not Cracks.pane(Cracks.SETBACKS + Vector2(8., 40.)).has_area()
	)
	check(framed and bars, "The setback towers' glass breaks pane by pane, never on a mullion, a spandrel or the podium")
	var panes := 0
	for i in 2:
		for x in range(2, 15):
			for y in range(-2, 27):
				var spot: Vector2 = Cracks.SETBACKS + Vector2(i * Cracks.PRONG + x + .5, y + .5)
				if Cracks.pane(spot).has_area():
					panes += 1
					assert(Cracks.pane(spot).has_point(spot))
	check(panes > 400 and towers._setbacks_after > towers._spire_after, "Most of both curtain walls is glass, judged by its own nearer blocks")
	var aimed: float = s.clock + s.offset
	check(game.fire(near * left) == "air" and game.result.is_empty(), "A round on a setback tower is a miss")
	tick(int(city.FLIGHT / .05) + 2)
	check(
		cracks.cracks.size() == 1 and cracks._shown == 1 and cracks.arrived(aimed + city.FLIGHT - .02) == 0
		and towers.sparks.bursts.size() == 1 and towers.sparks.bursts[0][2] == city.PANEL,
		"The setback tower's pane cracks when the round arrives, with the glass's sparks"
	)
	game.reset()
	tick(1)
	check(cracks.cracks.is_empty(), "A restart mends the setback towers")
	check_road_hits(s)


## Sets the stage clock to a moment between trains, when the expressway
## shows under the truss.
func between_trains(s) -> void:
	game.reset()
	tick(4)
	s.offset = 35.6 - s.clock
	tick(1)


func check_road_hits(s) -> void:
	# Between trains a stray round can put out one of the expressway's
	# lamps, which takes its pool on the wet road with it, or ring off a
	# lamp standard or the sign gantry. The deck, its piers and the traffic
	# stop any other round. It stays a miss.
	between_trains(s)
	var city = s.rail._bay
	var road = city.expressway
	var Road = road.get_script()
	var lamp := 13
	var x: float = Road.LAMPS[lamp]
	var foot: float = Road.level(x) - 1.75
	var head := Vector2(x - 3.15, foot - 11.72)
	var standard := Vector2(x, foot - 6.)
	var gantry := Vector2(Road.GANTRY + 2., Road.level(Road.GANTRY) - 1.75 - 11.)
	check(
		road.pierce(head, 0.) == Road.GLASS and road.pierce(head, 1.) == Road.STEEL
		and road.pierce(standard, 0.) == Road.STEEL and road.pierce(gantry, 0.) == Road.STEEL
		and road.pierce(head + Vector2(0., -3.), 0.) == Color.TRANSPARENT
		and road.pierce(head + Vector2(6., 0.), 0.) == Color.TRANSPARENT
		and road.outages.size() == 1 and road.dark(0.) == 1 << lamp and road.dark(-.1) == 0,
		"A lamp's glass goes out once, and its standard and the sign gantry ring like steel"
	)
	road.mend()
	var beside := x - 24.
	var pier: float = Road.PIERS[10]
	var solid: bool = (
		road.covers(Vector2(beside, Road.level(beside) - 3.), 0.)
		and road.covers(Vector2(beside, Road.level(beside) + 2.), 0.)
		and road.covers(Vector2(pier + 1., 20.), 0.)
		and not road.covers(Vector2(pier + 23., 20.), 0.)
		and not road.covers(Vector2(beside, Road.level(beside) - 9.), 0.)
		and not road.covers(Vector2(Road.RIGHT + 80., 0.), 0.)
	)
	var above := Vector2(260., Road.level(260.) - 6.5)
	var blocked := 0
	for k in 400:
		if road.covers(above, k * .1):
			blocked += 1
	check(solid and blocked > 4 and blocked < 120, "The deck and its piers stop a round, and tall traffic only while it passes")
	var world: Transform2D = s.get_global_transform().affine_inverse() * road.get_global_transform()
	var aimed: float = s.clock + s.offset
	check(game.fire(world * head) == "air" and game.result.is_empty(), "A round on an expressway lamp is a miss")
	check(
		road.outages.size() == 1 and int(road.outages[0].x) == lamp
		and absf(road.outages[0].y - aimed - city.FLIGHT) < .06
		and road.sparks.bursts.size() == 1 and road.sparks.bursts[0][2] == Road.GLASS
		and road.front.dark == 0,
		"The round puts the lamp out when it arrives, with the glass's sparks"
	)
	tick(int(city.FLIGHT / .05) + 2)
	check(
		road.front.dark == 1 << lamp and road.deck.dark == 1 << lamp and road.glints.dark == 1 << lamp
		and road.splashes.dark == 1 << lamp and road.sparks._alive,
		"Its lantern, its pool on the wet road and the rain in its light go dark"
	)
	game.reset()
	tick(1)
	check(
		road.outages.is_empty() and road.sparks.bursts.is_empty() and road.front.dark == 0 and road.deck.dark == 0
		and road.glints.dark == 0 and road.splashes.dark == 0,
		"A restart relights the expressway"
	)
	between_trains(s)
	var before: int = city._towers.sparks.bursts.size() + city._bay.sparks.bursts.size()
	check(
		game.fire(world * Vector2(beside, Road.level(beside) - 3.)) == "air"
		and road.sparks.bursts.is_empty() and road.outages.is_empty()
		and city._towers.sparks.bursts.size() + city._bay.sparks.bursts.size() == before,
		"The deck stops a round without a mark"
	)
	var beam := Vector2(Road.GANTRY + 2., Road.level(Road.GANTRY) - 1.75 - 14.2)
	var shots := 0
	for i in Road.HOLES + 3:
		if road.pierce(gantry + Vector2(i * .9 - 4., 0.), 1.) == Road.STEEL:
			shots += 1
	check(
		road.pierce(beam, 0.) == Road.STEEL and shots == Road.HOLES + 3 and road.holes.size() == Road.HOLES
		and road.holes[0].z == 1. and road.outages.is_empty(),
		"A round holes the sign's face, a few times at most, and only rings off the beam above it"
	)
	road.mend()
	check(road.holes.is_empty(), "Mending patches the sign")
	between_trains(s)
	check(
		game.fire(world * gantry) == "air" and road.outages.is_empty()
		and road.sparks.bursts.size() == 1 and road.sparks.bursts[0][2] == Road.STEEL
		and road.holes.size() == 1 and road.front.holes.is_empty(),
		"The sign gantry throws steel sparks"
	)
	tick(int(city.FLIGHT / .05) + 2)
	check(road.front.holes.size() == 1, "The hole shows in the sign when the round arrives")
	game.reset()
	tick(1)
	check_glints(s)
	check_runoff(s)
	check_mirror(s)
	check_mist(s)
	check_batch(city)


# The planes that paint once draw their lines and glows into their own
# batch. A glow's rings fade as the aura texture does at each ring's share
# of its radius, and a line is a strip of its width, as wide at a bend,
# feathered round its sides and ends, with the colour only on the strip.
func check_batch(city) -> void:
	var Batch = load("res://missions/tokyo/batch.gd")
	var aura: Image = preload("res://src/lighting/aura.png").get_image()
	aura.decompress()
	var size := aura.get_width()
	var middle := Vector2(size - 1, size - 1) * .5
	var matched := true
	var worst := 0.
	for set in Batch.RINGS:
		for ring: Vector2 in set:
			var sum := 0.
			var count := 0
			for k in 36:
				var at := middle + Vector2.from_angle(TAU * k / 36.) * ring.x * size * .5
				if at.x >= 0. and at.y >= 0. and at.x < size and at.y < size:
					sum += aura.get_pixelv(Vector2i(at.round())).a
					count += 1
			var read := sum / maxi(count, 1)
			worst = maxf(worst, absf(read - ring.y))
	matched = worst < .02 and absf(aura.get_pixelv(Vector2i(middle.round())).a - Batch.MIDDLE) < .02
	check(matched, "A batched glow's rings fade as the aura does (within %.3f)" % worst)
	var plane = Batch.new()
	plane.stroke(PackedVector2Array([Vector2(0., 0.), Vector2(10., 0.), Vector2(10., 10.)]), Color(1., .5, .2, .6), .5)
	var xy: PackedVector2Array = plane._xy
	var tints: PackedColorArray = plane._tints
	var tri: PackedInt32Array = plane._tri
	var shaped: bool = xy.size() == 3 * 4 + 2 * 4 and tri.size() == (2 * 3 * 2 + 2 * 3 * 2) * 3
	shaped = shaped and is_equal_approx(xy[1].distance_to(xy[2]), .5) and is_equal_approx(xy[9].distance_to(xy[10]), .5)
	# At the right-angled bend the strip keeps its width across the mitre.
	shaped = shaped and is_equal_approx(xy[5].distance_to(xy[6]), .5 * sqrt(2.))
	var coloured := true
	for i in xy.size():
		var edge := i < 12 and (i % 4 == 1 or i % 4 == 2)
		coloured = coloured and (is_equal_approx(tints[i].a, .6) if edge else tints[i].a == 0.)
	for index in tri:
		coloured = coloured and index >= 0 and index < xy.size()
	plane.free()
	check(shaped and coloured, "A batched line is a strip of its width, mitred at a bend and feathered all round")
	check(
		city._towers.get_script().get_base_script().get_base_script() == Batch
		and city._bay.signs.board.get_script().get_base_script() == Batch,
		"The towers and the far signs paint their glows and lines into their own batch"
	)
	check(
		city._towers.rings() and not city.expressway.near.rings(),
		"The traffic keeps its lamps' halos in one run of the texture and batches only its lines"
	)


# Rain pours off the expressway's deck from scuppers under the near fascia,
# each between two piers, in a column that breaks into falling drops; drips
# hang from the fascia's edge clear of the piers, swell and fall.
func check_runoff(s) -> void:
	var road = s.rail._bay.expressway
	var Runoff = road.runoff.get_script()
	var placed := true
	for i in Runoff.SPOUTS.size():
		var x: float = Runoff.SPOUTS[i]
		var lip: Vector2 = Runoff.lip(i)
		placed = placed and x > road.LEFT and x < road.RIGHT and road.PIERS.all(func(pier: float) -> bool: return absf(x - pier) > 4.)
		placed = placed and lip.y > road.level(x) + 4.4 and Runoff.column(i) < Runoff.depth(i) * .5
		placed = placed and Runoff.flow(i) >= .45 and Runoff.flow(i) <= 1.
	check(placed, "Each scupper pours from under the fascia between two piers")
	# Every drop falls from the lip to the parapet in one period, faster the
	# further it has fallen, hidden while it is still part of the column and
	# scattering only once it has broken away. Each fall takes a new line.
	var falls := true
	var lines := {}
	var slant := -.1
	for i in Runoff.SPOUTS.size():
		var period: float = Runoff.fall(i)
		for k in 4:
			var before: Vector4 = Runoff.clump(i, k, 0., slant)
			for step in range(1, 240):
				var t := step * period / 80.
				var now: Vector4 = Runoff.clump(i, k, t, slant)
				var gap: float = now.y - Runoff.column(i)
				falls = falls and now.y >= 0. and now.y <= Runoff.depth(i) + .01
				falls = falls and (now.w == 0. or gap > -.4) and now.w <= 1.
				falls = falls and absf(now.x - slant * now.y) <= .07 * maxf(gap, 0.) + .001
				if now.y > before.y:
					falls = falls and now.z > before.z
				if now.w > 0. and gap > 1.:
					lines[snappedf((now.x - slant * now.y) / gap, .001)] = true
				before = now
	check(falls and lines.size() > 8, "Runoff falls from each scupper faster the further it drops, breaking into drops that take a new line each fall")
	# The drips hang clear of the piers and the scuppers, swell, then fall
	# from rest.
	var drips: PackedVector2Array = road.runoff._drips
	var hung := drips.size() > 40
	for each in drips:
		hung = hung and Runoff.clear(each.x) and each.y > Runoff.HANG + 2.5
		var swell: Vector2 = Runoff.drip(each.x, each.y, 0.)
		var t := 0.
		while swell.y > 0. or swell.x >= 0.:
			t += .02
			swell = Runoff.drip(each.x, each.y, t)
		var start := t
		var grew := swell.x
		while swell.y <= 0.:
			t += .02
			hung = hung and (swell.y > 0. or swell.x >= grew)
			grew = swell.x
			swell = Runoff.drip(each.x, each.y, t)
		hung = hung and t - start <= Runoff.HANG + .05 and swell.x < .01 and swell.y < Runoff.G * .05
	check(hung, "Drips hang from the fascia clear of the piers and the scuppers, swell and fall from rest")
	# What the runoff draws is what clump() and drip() say, worked out the
	# quick way with what is fixed for the stage kept.
	var water = road.runoff
	var matched := true
	var drawn := 0
	for i in 40:
		var t := 1.3 + i * .91
		for calm in [false, true]:
			for strike in [0., .7]:
				water.present(t, calm, strike)
				for span in [Vector2(road.LEFT - 60., road.RIGHT + 60.), Vector2(-60., 140.)]:
					var quick: Array = water.sketch(span)
					var plain := runoff_reference(water, span, Runoff)
					for part in 4:
						matched = matched and quick[part].size() == plain[part].size()
						for k in mini(quick[part].size(), plain[part].size()):
							var a = quick[part][k]
							var b = plain[part][k]
							matched = matched and (a.is_equal_approx(b) if a is Vector2 else (a as Color).is_equal_approx(b))
					drawn += plain[2].size()
	water.present(0., false, 0.)
	check(matched and drawn > 5000, "The runoff draws exactly what clump() and drip() say (%d points compared)" % drawn)


# The runoff as clump() and drip() place it, the plain way, to check the
# runoff's own sums against.
func runoff_reference(water, span: Vector2, Runoff) -> Array:
	var strike := clampf(water._flash, 0., 1.)
	var lift := 1. + 2.2 * strike
	var glass: Color = Runoff.TINT.lerp(Color.WHITE, strike)
	var columns := PackedVector2Array()
	var shades := PackedColorArray()
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var Glints = water.road.glints.get_script()
	var Strip = water.road.near.get_script().get_base_script()
	var foot: float = water.road.FOOT
	for s in Runoff.SPOUTS.size():
		var at: Vector2 = Runoff.lip(s)
		if at.x + 4. < span.x or at.x - 4. > span.y:
			continue
		var slant: float = Glints.lean(water._t, at.x, water._reduced) * Runoff.BEND
		var pour: float = Runoff.flow(s)
		var whole: float = Runoff.column(s)
		var last := at
		for i in range(1, 7):
			var f := whole * i / 6.
			var sway := sin(water._t * 8.3 + s * 2.1 + i * 1.3) * .06 * f / whole
			var next := at + Vector2(slant * f + sway, f)
			columns.append(last)
			columns.append(next)
			shades.append(Color(glass, minf((.52 - .22 * i / 6.) * (.65 + .35 * pour) * lift, 1.)))
			last = next
		var floor: float = Runoff.depth(s)
		points.append(last)
		points.append(at + Vector2(slant * floor, floor))
		colors.append(Color(glass, minf(.07 * pour * lift, 1.)))
		for k in Runoff.CLUMPS:
			var drop: Vector4 = Runoff.clump(s, k, water._t, slant)
			if drop.w > 0.:
				Runoff._streak(points, colors, at + Vector2(drop.x, drop.y), clampf(drop.z * .035, .25, 1.2), slant, Color(glass, minf(.55 * drop.w * lift, 1.)))
	for each in water._drips:
		if each.x < span.x or each.x > span.y:
			continue
		var edge := Vector2(each.x, Strip.level(each.x) + 4.4)
		var now: Vector2 = Runoff.drip(each.x, each.y, water._t)
		if now.y <= 0.:
			points.append(edge)
			points.append(edge + Vector2(0., (1. + now.x) * .32))
			colors.append(Color(glass, minf(.26 * lift, 1.)))
			continue
		if now.x > foot - edge.y:
			continue
		var slant: float = Glints.lean(water._t, each.x, water._reduced) * Runoff.SWAY
		var light := .36 * (1. - .5 * now.x / (foot - edge.y)) * lift
		Runoff._streak(points, colors, edge + Vector2(slant * now.x, now.x), clampf(now.y * .03, .2, .9), slant, Color(glass, minf(light, 1.)))
	return [columns, shades, points, colors]


# The lattice tower, the video screen and the Ferris wheel lie mirrored in
# the expressway's wet road, under the traffic: each on the strip of road
# that shows, below its source wherever the drift carries it, in its light.
# A bank of sea mist lies on the water along the waterfront: between the
# near towers and the expressway, low under everything the player must
# read, never thick, drifting seamlessly along the shore and lit by the
# wheel, the screen and lightning. With reduced flashes it holds still.
func check_mist(s) -> void:
	var city = s.rail._bay
	var mist = city.mist
	var Mist = mist.get_script()
	check(
		mist.get_parent() == city and mist.bank.get_parent() == mist and mist.pools.size() == 3
		and mist.pools.all(func(pool) -> bool: return pool.material is CanvasItemMaterial and pool.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD),
		"The wheel's, the screen's and a monorail train's light is added over the mist"
	)
	var lobes: Array = Mist.lobes()
	var band := Vector2(INF, -INF)
	var dense := 0.
	var spans: Array[Vector2] = []
	for copy in 2:
		for i in lobes.size():
			var lobe: Vector4 = lobes[i]
			band = Vector2(minf(band.x, lobe.y - lobe.w), maxf(band.y, lobe.y + lobe.w))
			dense = maxf(dense, Mist.density(i, lobe))
			spans.append(Vector2(lobe.x - lobe.z, lobe.x + lobe.z) + Vector2.ONE * copy * Mist.SPAN)
	var keep: Array[Rect2] = [
		Rect2(0., 0., 475., 100.), Rect2(0., 0., 245., 178.), Rect2(115., 175., 80., 130.),
		Rect2(0., 180., 200., 100.), Rect2(400., 300., 22., 50.), Rect2(441., 255., 34., 27.)
	]
	var low: bool = band.x >= Mist.TOP and band.y <= Mist.FOOT
	for area in keep:
		low = low and band.x - Mist.DRIFT.y > area.end.y
	check(low and dense < .35, "It lies low, under everything the player must read, and never thick (%.0f to %.0f, %.2f)" % [band.x, band.y, dense])
	# Its lobes overlap all along both copies, so wherever it has slid and
	# the drift has carried it, the shore in sight is never bare.
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var reach: float = spans[0].y
	var whole := true
	for span in spans:
		whole = whole and span.x < reach
		reach = maxf(reach, span.y)
	var seen := Vector2(-80. - Mist.DRIFT.x - Mist.LEFT, 580. + Mist.DRIFT.x + Mist.SPAN - Mist.LEFT)
	whole = whole and spans[0].x - Mist.LEFT <= 0. and reach - Mist.LEFT >= seen.y and seen.x >= 0.
	var periodic := true
	for x in [-300., 0., 211., 777.]:
		periodic = periodic and is_equal_approx(Mist.patch(x), Mist.patch(x + Mist.SPAN))
	var slides := true
	var last: float = Mist.slide(0.)
	for n in range(1, 2000):
		var now: float = Mist.slide(n * .5)
		slides = slides and now <= 0. and now > -Mist.SPAN
		var step := fposmod(last - now, Mist.SPAN)
		slides = slides and absf(step - Mist.SPEED * .5) < .001
		last = now
	check(whole and periodic and slides, "It drifts west along the shore seamlessly, and the shore in sight is never bare")
	var breath := Vector2(INF, -INF)
	for n in 600:
		var thick: float = Mist.thickness(n * .2)
		breath = Vector2(minf(breath.x, thick), maxf(breath.y, thick))
	var spots := PackedFloat32Array([0., 0., 0.])
	mist.present(10., true, 0., spots, PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]))
	var held: Vector2 = mist.bank.position
	var shade: Color = mist.bank.modulate
	mist.present(70., true, 0., spots, PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]))
	var still: bool = mist.bank.position == held and mist.bank.modulate == shade
	mist.present(10., false, 1., spots, PackedColorArray([Color.WHITE, Color(1., 1., 1., 0.), Color.WHITE]))
	var lit: bool = mist.bank.modulate.r > 1.4 and mist.bank.modulate.b > mist.bank.modulate.r and not mist.pools[1].visible
	check(
		breath.x < Mist.THIN + .01 and breath.y > .99 and still and lit,
		"It thickens and thins, holds still with reduced flashes, and lightning lights it"
	)
	# The wheel's show and the screen's colour light the mist below them,
	# and a monorail train's windows glow in it while it is on the beam,
	# wherever the drift carries each.
	var towers = city._towers
	var Wheel = towers.wheel.get_script()
	var Rail = towers.monorail.get_script()
	var follows := true
	var gliding: Vector2 = Rail.where(33.)
	for drift in [Vector2(-1., -1.), Vector2(1., 1.), Vector2(.4, -.7)]:
		city.present(33., drift, false)
		var shift: float = drift.x * (11. - Mist.DRIFT.x)
		follows = follows and absf(mist.pools[0].position.x - (Wheel.HUB.x + shift)) < .01
		follows = follows and absf(mist.pools[1].position.x - (towers.billboard.RECT.get_center().x + shift)) < .01
		follows = follows and absf(mist.pools[2].position.x - (gliding.y + shift)) < .01 and mist.pools[2].visible
	var glow: Color = Wheel.glow(33.)
	var tinted: bool = (
		mist.pools[0].modulate.is_equal_approx(Color(glow, .3 * glow.a))
		and mist.pools[1].modulate.is_equal_approx(Color(towers.billboard.glass.tint, .18))
		and mist.pools[2].modulate == Mist.WINDOWS
	)
	var between := 75.
	city.present(between, Vector2.ZERO, false)
	var dark: bool = is_nan(Rail.where(between).y) and not mist.pools[2].visible and not is_nan(gliding.y)
	city.present(0., Vector2.ZERO, false)
	check(follows and tinted and dark, "The wheel's show, the screen's colour and a passing train's windows light the mist")


func check_mirror(s) -> void:
	var city = s.rail._bay
	var road = city.expressway
	var mirror = road.mirror
	var Mirror = mirror.get_script()
	var Road = road.get_script()
	var Wheel = city._towers.wheel.get_script()
	check(
		mirror.get_index() == road.deck.get_index() + 1 and mirror.get_index() < road.sheen.get_index()
		and mirror.pools.size() == 3 and mirror.pools.all(func(pool) -> bool: return pool.material is CanvasItemMaterial),
		"The lights across the bay are mirrored on the wet road, under the traffic"
	)
	var flat := true
	for pool in mirror.pools:
		for streak in pool.streaks(pool.half, pool.key):
			flat = flat and streak.x > 0. and streak.x < 1. and streak.w >= 0. and streak.w <= 1.
			flat = flat and streak.z > 0. and Mirror.FAR + .05 + streak.z <= Mirror.NEAR + .06
	check(flat, "Each reflection keeps to the strip of road between the parapets")
	var follows := true
	var lit := true
	for drift in [Vector2(-1, -1), Vector2(1, 1), Vector2(.4, -.7)]:
		var t := 31.7
		city.present(t, drift, false)
		var origin: Vector2 = road.position
		var places := [
			(311. + 22. * drift.x - origin.x) / Road.SIZE,
			(city._towers.billboard.RECT.get_center().x + 11. * drift.x - origin.x) / Road.SIZE,
			(Wheel.HUB.x + 11. * drift.x - origin.x) / Road.SIZE,
		]
		for i in 3:
			var pool = mirror.pools[i]
			follows = follows and absf(pool.position.x - places[i]) < .01 and absf(pool.position.y - Road.level(places[i])) < .001
		var shine: Color = Wheel.glow(t)
		lit = lit and is_equal_approx(mirror.pools[0].modulate.a, .62 * city._bay.tower.dim)
		lit = lit and Color(mirror.pools[1].modulate, 1.).is_equal_approx(Color(city._towers.billboard.glass.tint, 1.))
		lit = lit and Color(mirror.pools[2].modulate, 1.).is_equal_approx(Color(shine, 1.))
		lit = lit and is_equal_approx(mirror.pools[2].modulate.a, .62 * shine.a) and shine.a > .1 and shine.a < 1.
	city.present(0., Vector2.ZERO, false)
	check(follows, "Each reflection lies below its source wherever the drift carries it")
	check(lit, "The reflections take the tower's floodlights, the screen's colour and the wheel's show")


func check_glints(s) -> void:
	# Rain glints as it falls through each expressway lamp's light, slanted
	# with the street's rain and leaning further in a gust.
	var road = s.rail._bay.expressway
	var Glints = road.glints.get_script()
	check(
		road.glints.get_index() == road.runoff.get_index() + 1 and road.runoff.get_index() == road.front.get_index() + 1
		and road.sparks.get_index() == road.glints.get_index() + 1 and road.glints.material != null,
		"The rain in the lamps' light falls in front of the parapet and the deck's runoff, and under the sparks"
	)
	var inside := true
	var falling := 0
	var lit := 0
	var fresh := 0
	var falls := 0
	for lamp in 4:
		for k in Glints.DROPS:
			var last: Vector3 = Glints.drop(10., lamp, k, -.3)
			for i in range(1, 160):
				var t := 10. + i * .02
				var each: Vector3 = Glints.drop(t, lamp, k, -.3)
				var spread: float = .45 + .5 * each.y
				inside = (
					inside and each.y >= .9 - .001 and each.y <= Glints.DEPTH + .001 and each.z >= 0. and each.z <= 1.
					and absf(each.x + .3 * each.y) <= spread + .001
				)
				if each.y > last.y:
					falling += 1
				else:
					falls += 1
					if absf((each.x + .3 * each.y) / (.45 + .5 * each.y) - (last.x + .3 * last.y) / (.45 + .5 * last.y)) > .05:
						fresh += 1
				if each.z > .03:
					lit += 1
				last = each
	check(inside and lit > 1000, "Each drop stays in its lamp's cone between the lantern and the road")
	check(falling > 30 * falls and falls > 40 and fresh > falls * .8, "Drops fall through the light, each time on a new line")
	var gusts: Array[float] = []
	for i in 200:
		gusts.append(Glints.lean(i * .37, 300.))
	var steady := true
	for i in 20:
		steady = steady and Glints.lean(i * 1.3, 300., true) == Glints.WIND
	check(
		gusts.min() < Glints.WIND - .05 and gusts.max() > Glints.WIND + .05 and gusts.max() < 0. and steady,
		"The rain leans left, further in a gust, and holds its slant with reduced flashes"
	)
	var Splashes = road.splashes.get_script()
	check(
		road.splashes.get_index() == road.sheen.get_index() + 1 and road.splashes.get_index() < road.far.get_index()
		and road.splashes.material != null,
		"Splashes land on the wet road under the traffic"
	)
	var on_road := true
	var landed := 0
	var spots := {}
	for lamp in 3:
		for k in Splashes.SPOTS:
			for i in 300:
				var each: Vector4 = Splashes.splash(20. + i * .013, lamp, k)
				on_road = (
					on_road and absf(each.x) <= Splashes.REACH and each.y >= Splashes.FAR and each.y <= Splashes.NEAR
					and each.z >= 0. and each.w >= 0. and each.w <= 1. and (each.z < 1. or each.w == 0.)
				)
				if each.w > .03:
					landed += 1
					spots[Vector2i(roundi(each.x * 10.), roundi(each.y * 10.))] = true
	check(
		on_road and landed > 200 and spots.size() > 40,
		"Splashes stay in their lamp's pool on the road, live a moment and land somewhere new"
	)


# The first truck in each repeat of the eastbound lane is a car carrier,
# loaded on both decks. It is chosen after the lane's random draws, so the
# traffic stands where it did before it came.
func check_car_carrier(road) -> void:
	var Road = road.get_script()
	var far = road.far
	var loads: Array = far.loads
	var carried: bool = (
		far.carrier == 0 and road.near.carrier == -1 and road.near.loads.is_empty()
		and loads.size() == 2 and absf(loads[1].x - loads[0].x - Road.SPAN) < .001
	)
	for copy in loads.size():
		var first := -1
		for i in far.kinds.size():
			var start: float = far.starts[i]
			if far.kinds[i] == far.TRUCK and start >= Road.LEFT + copy * Road.SPAN and start < Road.LEFT + (copy + 1) * Road.SPAN:
				first = i
				break
		var each: Vector2 = loads[copy]
		carried = (
			carried and first >= 0 and each.x >= far.starts[first] - .001
			and each.y <= far.starts[first] + far.lengths[first] + .001 and each.y - each.x > 8.
		)
	check(carried, "The first truck in each repeat of the far lane is a car carrier, and only there")
	# Where the far lane's traffic stood before the carrier came.
	var before := [-274, -214, -133, -73, 14, 87, 143, 240, 340, 434, 499, 626, 686, 767, 827, 914, 987, 1043, 1140, 1240, 1334, 1399]
	var stood: bool = far.starts.size() == before.size()
	for i in mini(far.starts.size(), before.size()):
		stood = stood and absf(far.starts[i] - before[i]) < .51
	check(stood, "The carrier leaves the far lane's traffic where it stood")


# A concrete mixer runs east as the far lane's second truck in each repeat.
# Its drum sits over its chassis, tilted up toward the mouth at the back
# and no taller than any truck, and its stripes stay on the drum, wind
# toward the head as it turns and come round again each turn.
## The rain and lamps that redraw every frame draw only the stretch of deck
## in sight, and nothing redraws while none of it is.
func check_sight(road) -> void:
	var Road = road.get_script()
	var world: Node2D = game.get_node("World")
	var kept := world.transform
	# The whole stage: the deck shows from the screen's left edge to the inn.
	world.scale = Vector2.ONE * game._cover
	world.position = game.view_mid - Vector2(800., 450.) * world.scale
	var span: Vector2 = road.sight()
	var edge: float = ((world.transform.affine_inverse() * Vector2.ZERO).x - road.position.x) / Road.SIZE
	var inn: float = (Road.INN - road.position.x) / Road.SIZE
	check(
		absf(span.x - edge) < .01 and absf(span.y - inn) < .01 and span.x < 0.5 and span.y > 300.,
		"On the whole stage the deck is in sight from the screen's edge to the inn's wall"
	)
	var lamps := 0
	for i in Road.LAMPS.size():
		lamps += int(road.glints.seen(i, span))
	check(
		lamps >= 7 and lamps <= 10 and road.glints.wants(span) and road.splashes.wants(span),
		"Only the lamps along the deck in sight light their rain and pools"
	)
	# Close on the inn the deck is out of sight, and nothing redraws.
	world.scale = Vector2.ONE * game._cover * 3.
	world.position = game.view_mid - Vector2(1250., 300.) * world.scale
	span = road.sight()
	road.present(10.6, Vector2.ZERO, 0.)
	check(
		span.x > span.y and not road.glints.wants(span) and not road.splashes.wants(span)
		and not road.beams_near.wants(span) and not road.beams_far.wants(span) and not road.chase.wants(),
		"Close on the inn the deck is out of sight and its rain and lamps skip redrawing"
	)
	# Aimed under the truss at 4×, only the stretch in view is in sight.
	world.scale = Vector2.ONE * game._cover * 4.
	world.position = game.view_mid - Vector2(250., 415.) * world.scale
	span = road.sight()
	var left: float = ((world.transform.affine_inverse() * Vector2.ZERO).x - road.position.x) / Road.SIZE
	var right: float = ((world.transform.affine_inverse() * (game.view_mid * 2.)).x - road.position.x) / Road.SIZE
	check(
		absf(span.x - left) < .01 and absf(span.y - minf(right, inn)) < .01 and span.x > 0. and span.y - span.x < 300.,
		"Aimed at the deck through the scope, only the stretch in view is in sight"
	)
	world.transform = kept


## Scenery that draws only what is in sight skips redrawing while out of it,
## and redraws for a new crop of a frozen stage, as the photograph after a
## result makes, without the stage presenting.
func check_culled_crop(s) -> void:
	var city = s.rail._bay
	var road = city.expressway
	var world: Node2D = game.get_node("World")
	var kept := world.transform
	var pieces := {
		"glints": road.glints, "splashes": road.splashes, "beams": road.beams_near,
		"searchlights": city._bay.searchlights, "sign rain": city._bay.signs.glints,
		"screen rain": city._towers.billboard.glass, "airliners": city.airliner,
		"runoff": road.runoff, "wheel": city._towers.wheel.frame, "wheel cabins": city._towers.wheel.cars,
		"wheel lights": city._towers.wheel.lights, "wheel rain": city._towers.wheel.rain,
		"tower rain": city._bay.tower.shower,
	}
	var drawn := {}
	var hooks := {}
	for key in pieces:
		hooks[key] = func(): drawn[key] = true
		pieces[key].draw.connect(hooks[key])
	# Close on the inn's right-hand rooms none of them is in sight.
	world.scale = Vector2.ONE * game._cover * 3.
	world.position = game.view_mid - Vector2(1300., 300.) * world.scale
	var t: float = s.clock + s.offset
	for frame in 3:
		s.present(Vector2.ZERO)
		await process_frame
	drawn.clear()
	s.present(Vector2.ZERO)
	await process_frame
	check(drawn.is_empty(), "Out of sight, the skyline's rain and beams skip redrawing (%s)" % ", ".join(drawn.keys()))
	# A crop of the frozen stage over the skyline redraws them all.
	world.scale = Vector2.ONE * game._cover * 1.6
	world.position = game.view_mid - Vector2(360., 330.) * world.scale
	city.invalidate_view()
	await process_frame
	var missing: Array = pieces.keys().filter(func(key): return not drawn.has(key))
	check(missing.is_empty(), "A new crop of the frozen stage redraws what comes into sight (%s)" % ", ".join(missing))
	for key in pieces:
		pieces[key].draw.disconnect(hooks[key])
	world.transform = kept
	s.present(Vector2.ZERO)
	check(is_equal_approx(s.clock + s.offset, t), "Reframing the stage leaves its clock alone")
	await check_culled_movers(s, world, kept)


# The airliners and the seated stray skip their redraws while out of sight
# and catch up at the first look back.
func check_culled_movers(s, world: Node2D, kept: Transform2D) -> void:
	var air = s.rail._bay.airliner
	var Air = air.get_script()
	var cat = s.stray
	var drawn := {"air": 0, "cat": 0}
	var on_air := func(): drawn.air += 1
	var on_cat := func(): drawn.cat += 1
	air.draw.connect(on_air)
	cat.draw.connect(on_cat)
	var t: float = s.clock + s.offset
	var whole := Transform2D(0., Vector2.ONE * game._cover, 0., game.view_mid - Vector2(800., 450.) * game._cover)
	# On the whole stage, the arrival over the moon redraws as it moves.
	world.transform = whole
	for step in [24.8, 24.9]:
		air.present(step, false)
		await process_frame
	var near: int = drawn.air
	# Close on the inn's upper rooms neither the arrival nor its last
	# drawing is in sight, and the seated cat is below the view.
	world.scale = Vector2.ONE * game._cover * 4.
	world.position = game.view_mid - Vector2(1300., 150.) * world.scale
	drawn.air = 0
	drawn.cat = 0
	var seated: bool = cat.startled == INF and cat.visible
	for i in 4:
		air.present(25. + i * .1, false)
		cat.present(t + i * .06, cat.light)
		await process_frame
	check(
		near == 2 and drawn.air == 0 and air._stale and not Air.in_sight(25.3, Air.Sight.shown(air)),
		"Out of sight, an airliner skips its redraws (%d, then %d)" % [near, drawn.air]
	)
	check(seated and drawn.cat == 0 and cat._stale, "Out of sight, the seated stray skips its redraws")
	# The first look back catches both up, without a step of the clock.
	world.transform = whole
	air.present(25.3, false)
	cat.present(t + .18, cat.light)
	await process_frame
	check(
		drawn.air == 1 and not air._stale and air._drawn == Air.extent(25.3) and Air.extent(25.3).has_area(),
		"Back in sight, an airliner redraws where it has got to"
	)
	check(drawn.cat == 1 and not cat._stale, "Back in sight, the stray redraws at once")
	check(not Air.extent(Air.SERVICES[0][4] - .01).has_area(), "An empty sky reaches nowhere")
	air.draw.disconnect(on_air)
	cat.draw.disconnect(on_cat)
	world.transform = kept
	air.present(t, false)
	cat.present(t, cat.light)


func check_beams(road) -> void:
	var Road = road.get_script()
	var Beams = road.beams_near.get_script()
	# Every vehicle's headlamp is on record at its nose, over the road.
	var placed: bool = (
		road.beams_near.get_parent() == road.near and road.beams_far.get_parent() == road.far
		and road.beams_near.lane == road.near and road.beams_far.lane == road.far
		and road.beams_near.material == road.glints.material
	)
	for lane in [road.near, road.far]:
		placed = placed and lane.heads.size() == lane.kinds.size() and not lane.heads.is_empty()
		for i in mini(lane.heads.size(), lane.kinds.size()):
			var head: Vector3 = lane.heads[i]
			var start: float = lane.starts[i]
			var length: float = lane.lengths[i]
			var nose: float = start if lane.heading < 0. else start + length
			placed = placed and absf(head.x - nose) < .5 and head.z > head.y + 1. and head.z - head.y < 2.
	check(placed, "Each lane's beams ride the lane, with every vehicle's headlamp at its nose")
	# Every lit drop is ahead of a lamp, in its beam and above the road, and
	# keeps to its own gap along the deck.
	var inside := true
	var fixed := true
	var lit := 0
	var busiest := 0
	var steady := true
	for i in 60:
		var t := 1. + i * .53
		for lane in [road.near, road.far]:
			var shift: float = road.slide(t, Road.NEAR_SPEED) if lane == road.near else -Road.SPAN - road.slide(t, Road.FAR_SPEED)
			var drops: Array = Beams.drops(lane, t, shift)
			busiest = maxi(busiest, drops.size())
			lit += drops.size()
			for each in drops:
				var end: Vector2 = each[1]
				var light: float = each[2]
				var x: float = each[3]
				fixed = fixed and absf(x - (end.x + shift)) < .001
				var lamp_found := false
				for head: Vector3 in lane.heads:
					var ahead: float = (x - head.x - shift) * lane.heading
					if ahead < .3 or ahead > Beams.REACH:
						continue
					var shape: Vector2 = Beams.cone(ahead)
					if absf(end.y - head.y - shape.x) < shape.y and end.y <= head.z + .001:
						lamp_found = true
						break
				inside = inside and lamp_found and light > 0. and light <= 1.
			for each in Beams.drops(lane, t, shift, true):
				var from: Vector2 = each[0]
				var to: Vector2 = each[1]
				var lean := (to - from).normalized()
				steady = steady and absf(lean.x - Vector2(road.glints.WIND, 1.).normalized().x) < .001
	check(inside and fixed and lit > 400 and busiest < 300, "Rain lights up only inside a headlamp's beam, above the road (%d lit drops, at most %d at once)" % [lit, busiest])
	# A drop keeps its place over the road as the beam moves on: the same gap
	# a moment later sits where it was, not carried with the vehicle.
	var kept := true
	var compared := 0
	for i in 30:
		var t := 3. + i * .91
		var shift: float = road.slide(t, Road.NEAR_SPEED)
		var later: float = road.slide(t + .004, Road.NEAR_SPEED)
		var now_at := {}
		for each in Beams.drops(road.near, t, shift, true):
			now_at[each[4]] = each[3]
		for each in Beams.drops(road.near, t + .004, later, true):
			if now_at.has(each[4]):
				compared += 1
				kept = kept and absf(float(each[3]) - float(now_at[each[4]])) < .06
	check(kept and compared > 20 and steady, "Drops keep their places over the road while the beams sweep on, slanting steadily with reduced flashes")
	# The streaks the beams draw are the drops drops() lights, worked out
	# the quick way.
	var same := true
	var streaked := 0
	for i in 40:
		var t := 2. + i * .77
		for lane in [road.near, road.far]:
			var shift: float = road.slide(t, Road.NEAR_SPEED) if lane == road.near else -Road.SPAN - road.slide(t, Road.FAR_SPEED)
			for calm in [false, true]:
				for span in [Vector2(Road.LEFT, Road.RIGHT), Vector2(-40., 210.)]:
					var slow: Array = Beams.drops(lane, t, shift, calm, span)
					var quick: PackedFloat32Array = Beams.streaks(lane, t, shift, calm, span)
					same = same and quick.size() == slow.size() * 5
					streaked += slow.size()
					for k in mini(slow.size(), quick.size() / 5):
						var from: Vector2 = slow[k][0]
						var to: Vector2 = slow[k][1]
						same = same and Vector2(quick[k * 5], quick[k * 5 + 1]).is_equal_approx(from)
						same = same and Vector2(quick[k * 5 + 2], quick[k * 5 + 3]).is_equal_approx(to)
						same = same and absf(quick[k * 5 + 4] - float(slow[k][2])) < .0001
	check(same and streaked > 500, "The beams draw exactly the drops drops() lights (%d compared)" % streaked)


func check_mixer(road) -> void:
	var Road = road.get_script()
	var far = road.far
	var Lane = far.get_script()
	var Mixer = road.mixers.get_script()
	var drums: Array = far.drums
	var placed: bool = (
		far.mixer == 1 and road.near.mixer == -1 and road.near.drums.is_empty() and drums.size() == 2
		and road.mixers.get_parent() == far and road.mixers.lane == far
		and absf(drums[1].x - drums[0].x - Road.SPAN) < .001
	)
	for copy in drums.size():
		var trucks := 0
		var which := -1
		for i in far.kinds.size():
			var start: float = far.starts[i]
			if far.kinds[i] != far.TRUCK or start < Road.LEFT + copy * Road.SPAN or start >= Road.LEFT + (copy + 1) * Road.SPAN:
				continue
			if trucks == 1:
				which = i
			trucks += 1
		if which < 0:
			placed = false
			continue
		var drum: Vector4 = drums[copy]
		var start: float = far.starts[which]
		var length: float = far.lengths[which]
		var base: float = Road.level(start + length * .5) - far.wheels
		# Head at the cab, ahead; the mouth higher, toward the tail.
		placed = placed and drum.x > drum.z and drum.w < drum.y and drum.z > start and drum.x < start + length
		for k in 11:
			var u := k / 10.
			var top: Vector2 = Lane.on_drum(drum, u, 1.)
			var foot: Vector2 = Lane.on_drum(drum, u, -1.)
			placed = placed and top.y >= base - Lane.HEIGHTS[far.TRUCK] and foot.y < base - .7
			placed = placed and top.x > start and top.x < start + length
	check(placed, "The far lane's second truck in each repeat is a concrete mixer, its drum on its chassis and no taller than a truck")
	var drum: Vector4 = drums[0]
	var head := Vector2(drum.x, drum.y)
	var mouth := Vector2(drum.z, drum.w)
	var along := mouth - head
	var on := true
	var drawn := true
	for i in 40:
		var t := i * .37
		for band in Mixer.stripes(drum, t, far.dim):
			var outline: PackedVector2Array = band[0]
			drawn = drawn and outline.size() >= 4 and not Geometry2D.triangulate_polygon(outline).is_empty()
			for point in outline:
				var u := (point - head).dot(along) / along.length_squared()
				var reach := absf((point - head.lerp(mouth, clampf(u, 0., 1.))).dot(along.orthogonal().normalized()))
				on = on and u > -.001 and u < 1.001 and reach <= Lane.DRUM * Lane.girth(u) + .01
	check(on and drawn, "The mixer's stripes stay on its drum, each a shape that fills")
	# The middle of the stripe nearest the drum's middle, along the drum.
	var middle := func(t: float) -> float:
		var best := INF
		for band in Mixer.stripes(drum, t):
			var sum := Vector2.ZERO
			for point in band[0]:
				sum += point
			var u: float = (sum / band[0].size() - head).dot(along) / along.length_squared()
			if absf(u - .5) < absf(best - .5):
				best = u
		return best
	var turn: float = 1. / Mixer.TURN
	var same := true
	var now: Array = Mixer.stripes(drum, 3.)
	var later: Array = Mixer.stripes(drum, 3. + turn)
	same = now.size() == later.size()
	for i in mini(now.size(), later.size()):
		for j in now[i][0].size():
			same = same and now[i][0][j].distance_to(later[i][0][j]) < .01
	check(
		middle.call(3.1) < middle.call(3.) and middle.call(3.) - middle.call(3.1) < .05 and same,
		"The drum turns: its stripes wind slowly toward its head and come round each turn"
	)
	road.mixers.present(3., -Road.SPAN * 3.)
	var hidden: bool = not road.mixers._shown
	road.mixers.present(3., -drum.x + 100.)
	check(hidden and road.mixers._shown, "Only a drum over the deck in view draws")
	# The stripes redraw once they have crept a quarter of a pixel on screen,
	# sooner the closer the view, at once for a drum coming into sight or
	# going and when the lane dims; never while no drum is in sight.
	var mixers = road.mixers
	var kept: Array = [mixers._seen, mixers._drawn, mixers._scale, mixers._dim]
	mixers._seen = 1
	mixers._drawn = 3.
	mixers._dim = far.dim
	mixers._scale = 1.45
	var wide: bool = not mixers.stale(3.1, 1) and mixers.stale(3.3, 1)
	mixers._scale = 1.45 * 8.
	var close: bool = not mixers.stale(3.02, 1) and mixers.stale(3.04, 1)
	var sudden: bool = mixers.stale(3.01, 3) and mixers.stale(3.01, 0)
	mixers._dim = far.dim * .5
	sudden = sudden and mixers.stale(3.01, 1)
	mixers._seen = 0
	var idle: bool = not mixers.stale(90., 0)
	mixers._seen = kept[0]
	mixers._drawn = kept[1]
	mixers._scale = kept[2]
	mixers._dim = kept[3]
	check(wide and close and sudden and idle, "The stripes redraw once they creep a quarter of a pixel on screen, or a drum comes or goes")


# The crane weathervanes: its jib slews slowly about the mast within its
# range, shortening and lengthening side on, darker as it turns. Its lamps
# move with it and stay round, the hook's trolley rides it, rounds strike
# it only where it has slewed to, and the site's scaffold stays in front.
func check_jib(towers, roofs) -> void:
	var jib = towers.jib
	var Jib = jib.get_script()
	var Hook = roofs.Hook
	var placed: bool = (
		Jib.CRANE == towers.CRANE and jib.get_parent() == towers and towers.site.get_index() == jib.get_index() + 1
		and jib.get_index() > towers.windows.get_index() and jib.get_index() < towers.billboard.get_index()
		and jib.get_index() < towers.rooftops.get_index()
	)
	var lowest := INF
	var highest := -INF
	var fastest := 0.
	for i in 6000:
		var at_time := i * .1
		var turn: float = Jib.slew(at_time)
		lowest = minf(lowest, turn)
		highest = maxf(highest, turn)
		fastest = maxf(fastest, absf(Jib.slew(at_time + .1) - turn) / .1)
	var swings: bool = (
		lowest >= Jib.REST - Jib.SWING and highest <= Jib.REST + Jib.SWING and highest - lowest > .35
		and fastest < .03 and lowest > 0.
	)
	check(placed and swings, "The crane's jib weathervanes slowly within its range, under the rooms' lamps and the screen")
	var follows := true
	for at_time: float in [3., 40., 95., 180.]:
		jib.present(at_time)
		var width: float = jib.truss.scale.x
		var tip: Vector2 = jib.truss.transform * Vector2(Jib.CRANE.x - Jib.PIVOT - 66., -26.)
		follows = follows and absf(width - Jib.span(at_time)) < .001
		follows = follows and tip.distance_to(Jib.turned(Jib.CRANE + Vector2(-66., -26.), at_time)) < .05
		follows = follows and absf(Hook.trolley(at_time).x - Jib.turned(Hook.TROLLEY, at_time).x) < .001
		follows = follows and absf(jib.lamps.width - width) < .0001 and jib.truss.modulate.r < 1.
		var reach: Rect2 = Jib.reach(at_time)
		var end: Vector2 = Vector2(reach.position.x + .3, reach.get_center().y)
		follows = follows and towers.crane(end, at_time) and not towers.crane(end - Vector2(.6, 0.), at_time)
	# The jib is shortest where it is turned furthest, and the trolley
	# then rides nearest the mast.
	var short := 1.
	for i in 600:
		short = minf(short, Jib.span(i * 1.))
	follows = follows and short > .8 and short < .9
	check(follows, "The truss, its lamps, the trolley and the steel a round can strike all follow the slewing jib")
	jib.present(0.)


# The fireworks: each shell climbs from the far bank, bursts where it
# should, flies out, sinks and fades, all inside the sky over the bank and
# clear of the name, with its light in the river under it. Reduced flashes
# bloom each burst in slowly, dimmer, with no pop.
func check_fireworks(screen) -> void:
	var Screen = screen.get_script()
	var rect: Rect2 = Screen.RECT
	var show = screen.programmes[screen.Programme.HANABI]
	var Burst = Screen.Burst
	var Ripple = Screen.Ripple
	var Launch = Screen.Launch
	var bank: float = screen.Programme.BANK
	var water: float = screen.Programme.WATER
	var sky := Rect2(rect.position, Vector2(rect.size.x, bank))
	var river := Rect2(rect.position + Vector2(0., water), Vector2(rect.size.x, rect.size.y - water))
	var label := Rect2(rect.position + screen.Programme.LABEL.position, screen.Programme.LABEL.size)
	var count: int = Burst.SALVO.size()
	var placed: bool = (
		show.bursts.size() == count and show.ripples.size() == count and show.launch != null
		and show.get_child(show.get_child_count() - 1).get_script() == Screen.Mask
	)
	var seen := []
	var sinks := []
	for i in count:
		seen.append(0)
		sinks.append(true)
	var lit_river := true
	var fades := true
	for n in 1200:
		var t := n * .02
		show.fire(t, false)
		for i in count:
			var burst = show.bursts[i]
			var ripple = show.ripples[i]
			lit_river = lit_river and ripple.visible == burst.visible
			if not burst.visible:
				continue
			seen[i] += 1
			var reach: Rect2 = Burst.reach(i)
			var drawn := Rect2(burst.transform * reach.position, Vector2.ZERO)
			for corner in [Vector2(reach.end.x, reach.position.y), reach.end, Vector2(reach.position.x, reach.end.y)]:
				drawn = drawn.expand(burst.transform * corner)
			placed = placed and sky.encloses(drawn) and not drawn.intersects(label)
			var under: Rect2 = Ripple.reach(i)
			var shine := Rect2(ripple.position + under.position, under.size)
			lit_river = lit_river and river.encloses(shine) and absf(ripple.modulate.a - burst.modulate.a * .8) < .001
			var a: float = Burst.age(t, i) - Burst.RISE
			var later: float = Burst.light(a + .3, Burst.SALVO[i][2], false)
			fades = fades and (later <= burst.modulate.a + .001)
			sinks[i] = sinks[i] and burst.position.y >= burst.home.y - .001
	check(placed and seen.all(func(n): return n > 20), "Every shell bursts in the sky over the far bank, clear of the name")
	check(lit_river, "Each burst lights the river under it, and only while it burns")
	var flies := true
	for i in count:
		var kind: int = Burst.SALVO[i][2]
		flies = flies and Burst.spread(0.) < .25 and Burst.spread(Burst.SPREAD) == 1. and Burst.spread(.1) < Burst.spread(.3)
		flies = flies and Burst.light(-.01, kind, false) == 0. and Burst.light(Burst.LIFE[kind], kind, false) == 0.
		flies = flies and Burst.light(.02, kind, false) == 1.
	check(flies and fades and sinks.all(func(s): return s), "A burst flies out from a tight ball, sinks and fades as it burns out")
	var climbs := true
	for i in count:
		var top: Vector2 = Burst.SALVO[i][0]
		climbs = climbs and absf(Launch.climb(i, 0.).y - bank) < .001 and Launch.climb(i, 1.).distance_to(top) < .2
		var first: float = Launch.climb(i, 0.).y - Launch.climb(i, .1).y
		var last: float = Launch.climb(i, .9).y - Launch.climb(i, 1.).y
		climbs = climbs and first > last * 3. and last > 0.
	check(climbs, "Each shell climbs from the far bank to where it bursts, slowing as it goes")
	var gentle := true
	for i in count:
		var kind: int = Burst.SALVO[i][2]
		gentle = gentle and Burst.light(.05, kind, true) < .1 and Burst.light(.6, kind, true) <= .8
		for k in 40:
			gentle = gentle and Burst.light(k * .05, kind, true) <= .8 + .001
	gentle = gentle and Launch.pop(.05, true) == 0. and Launch.pop(.05, false) > .5 and Launch.pop(Launch.POP, false) == 0.
	check(gentle, "Reduced flashes bloom each burst in slowly and dimmer, with no pop")
	show.fire(0., false)


# The ramen advert: the chopsticks lift the noodles out of the broth and
# lower them again, turning about where they are held, with their tips and
# every strand on the panel. Each strand hangs from the tips into the broth
# and is straighter when lifted. Each wisp of steam rises from the broth,
# sways and fades in and out, on the panel and clear of the name.
func check_ramen(screen) -> void:
	var Screen = screen.get_script()
	var rect: Rect2 = Screen.RECT
	var show = screen.programmes[screen.Programme.RAMEN]
	var Lift = Screen.Lift
	var Wisp = Screen.Wisp
	var broth: Vector2 = screen.Programme.BROTH
	var soup: Vector2 = screen.Programme.SOUP
	var name_at: Rect2 = screen.Programme.RAMEN_LABEL
	var panel := Rect2(Vector2.ZERO, rect.size)
	var placed: bool = (
		show.lift != null and show.get_child(0) == show.lift and show.wisps.size() == Wisp.PLUMES.size()
		and show.get_child(show.get_child_count() - 1).get_script() == Screen.Mask
	)
	var lifts := true
	var hangs := true
	var raised := Vector2(INF, -INF)
	for n in 200:
		var t := n * .037
		var r: float = Lift.raise(t)
		raised = Vector2(minf(raised.x, r), maxf(raised.y, r))
		var tips: Array = Lift.tips(t)
		for i in 2:
			var tip: Vector2 = tips[i]
			var rest: Vector2 = Lift.REST[i]
			lifts = lifts and panel.has_point(tip) and tip.y <= rest.y + .001
			lifts = lifts and absf(tip.distance_to(Lift.HELD[i]) - rest.distance_to(Lift.HELD[i])) < .001
		var strands: Array = Lift.strands(t)
		hangs = hangs and strands.size() == Lift.STRANDS
		var middle: Vector2 = tips[0].lerp(tips[1], .5)
		for path: PackedVector2Array in strands:
			var bottom: Vector2 = path[path.size() - 1]
			hangs = hangs and path[0].distance_to(middle) < 1. and ((bottom - broth) / soup).length() < 1.
			for at in path:
				hangs = hangs and panel.has_point(at) and not name_at.has_point(at)
	# How far a strand strays from a straight line, at rest and lifted.
	var crinkle := func(t: float) -> float:
		var most := 0.
		for path: PackedVector2Array in Lift.strands(t):
			var a: Vector2 = path[0]
			var b: Vector2 = path[path.size() - 1]
			for at in path:
				most = maxf(most, absf((at - a).cross((b - a).normalized())))
		return most
	var lifted: float = Lift.CYCLE * .45
	var taut: bool = Lift.raise(0.) == 0. and Lift.raise(lifted) == 1. and crinkle.call(lifted) < crinkle.call(0.) * .6
	check(
		placed and lifts and hangs and taut and raised.x == 0. and raised.y == 1.,
		"The chopsticks lift the ramen's noodles out of the broth and lower them, the strands hanging into the broth and drawn straighter as they rise"
	)
	var steams := true
	var rises := true
	var seen := []
	seen.resize(Wisp.PLUMES.size())
	seen.fill(0)
	var named := Rect2(rect.position + name_at.position, name_at.size)
	for n in 400:
		var t := n * .029
		show.serve(t)
		for i in show.wisps.size():
			var wisp = show.wisps[i]
			var u: float = Wisp.age(t, i)
			steams = steams and absf(wisp.modulate.a - Wisp.shown(u)) < .001
			if not wisp.visible:
				continue
			seen[i] += 1
			var reach: Rect2 = Wisp.reach()
			var drawn := Rect2(wisp.transform * reach.position, Vector2.ZERO)
			for corner in [Vector2(reach.end.x, reach.position.y), reach.end, Vector2(reach.position.x, reach.end.y)]:
				drawn = drawn.expand(wisp.transform * corner)
			steams = steams and rect.encloses(drawn) and not drawn.intersects(named)
			# Lower on the panel early in its rise than later.
			var later: float = t + Wisp.LIFE * .1
			if Wisp.age(later, i) > u:
				var y: float = wisp.position.y
				wisp.rise(later)
				rises = rises and wisp.position.y < y
				wisp.rise(t)
	steams = steams and Wisp.shown(0.) == 0. and Wisp.shown(.4) == 1. and Wisp.shown(.9) == 0.
	check(
		steams and rises and seen.all(func(k): return k > 50),
		"The ramen's steam rises from the broth, sways and fades, on the panel and clear of the name"
	)
	show.serve(0.)


# The far lane's bus runs back to its depot: its saloon is dark and 回送
# shows in amber on the board behind its door, inside the band of glass in
# the bus's front half. The near lane's bus stays lit.
func check_out_of_service(road) -> void:
	var far = road.far
	var near = road.near
	var buses := []
	for i in far.kinds.size():
		if far.kinds[i] == far.BUS:
			buses.append(i)
	var boards: Array = far.boards
	var idle: bool = (
		far.idle and not near.idle and near.boards.is_empty()
		and buses.size() >= 2 and boards.size() == buses.size()
	)
	for k in mini(boards.size(), buses.size()):
		var i: int = buses[k]
		var start: float = far.starts[i]
		var length: float = far.lengths[i]
		var base: float = far.level(start + length * .5) - far.wheels
		var board: Rect2 = boards[k]
		idle = (
			idle and board.position.x > start + 1.3 and board.end.x < start + length - 1.3
			and board.position.y >= base - 3.6 - .001 and board.end.y <= base - 2.35 + .001
			and board.get_center().x > start + length * .5
		)
	check(idle, "The far lane's bus runs back to its depot, dark, with 回送 on the board behind its door")
	var inside := true
	for stroke: Rect2 in far.KAI + far.SOU:
		inside = inside and stroke.position.x >= 0. and stroke.position.y >= 0. and stroke.end.x <= 1. and stroke.end.y <= 1.
	check(inside and far.KAI.size() == 8 and far.SOU.size() == 12, "回 and 送 are drawn inside their cells")


# The second truck in each repeat of the westbound lane is a decorated art
# truck. Its marker lamps ride the lane on their own plane over its box and
# cab, above the near parapet, and chase while reduced flashes hold them.
func check_art_truck(road) -> void:
	var Road = road.get_script()
	var Chase = road.chase.get_script()
	var near = road.near
	var murals: Array = near.murals
	var art: bool = (
		murals.size() == 2 and road.far.murals.is_empty() and road.far.bulbs.is_empty()
		and absf(murals[1].x - murals[0].x - Road.SPAN) < .001
	)
	var trucks := []
	for copy in murals.size():
		var seen := 0
		var second := -1
		for i in near.kinds.size():
			var start: float = near.starts[i]
			if near.kinds[i] == near.TRUCK and start >= Road.LEFT + copy * Road.SPAN and start < Road.LEFT + (copy + 1) * Road.SPAN:
				seen += 1
				if seen == 2:
					second = i
					break
		var each: Vector2 = murals[copy]
		art = (
			art and second >= 0 and each.x > near.starts[second]
			and each.y <= near.starts[second] + near.lengths[second] + .001 and each.y - each.x > 6.
		)
		if second >= 0:
			trucks.append(Vector2(near.starts[second], near.starts[second] + near.lengths[second]))
	check(art, "The second truck in each repeat of the near lane is the art truck, and only there")
	var placed: bool = near.bulbs.size() > 40 and trucks.size() == 2
	var rows := {}
	for bulb: Vector4 in near.bulbs:
		var on := false
		for each: Vector2 in trucks:
			on = on or (bulb.x >= each.x - .7 and bulb.x <= each.y)
		var parapet: float = Road.level(bulb.x) - 1.75
		placed = placed and on and bulb.y < parapet and bulb.y > parapet - 4.
		rows[int(bulb.w)] = rows.get(int(bulb.w), 0) + 1
	check(placed and rows.size() == 5, "The art truck's %d lamps sit on its cab and box, above the parapet" % near.bulbs.size())
	check(
		road.chase.get_parent() == near and road.front.get_index() > near.get_index()
		and road.chase.material != null,
		"The lamps ride the near lane on their own plane, under the parapet"
	)
	var flows := true
	var swaps := true
	var steady := true
	var top := 0
	for bulb: Vector4 in near.bulbs:
		for t in [3.1, 17.45, 40.2]:
			steady = steady and Chase.shine(t, bulb, true) == Chase.shine(t + 2.9, bulb, true)
			steady = steady and Chase.shine(t, bulb, true).a >= .8
		if int(bulb.w) == Chase.TOP and int(bulb.z) > 0:
			top += 1
			var before := Vector4(bulb.x, bulb.y, bulb.z - 1., bulb.w)
			for t in [3.1, 17.45, 40.2]:
				flows = flows and Chase.shine(t + 1. / Chase.FLOW, bulb) == Chase.shine(t, before)
				flows = flows and Chase.shine(t + .5 / Chase.FLOW, bulb) != Chase.shine(t + 1.5 / Chase.FLOW, bulb)
		if int(bulb.w) == Chase.SILL:
			for t in [3.1, 17.45, 40.2]:
				swaps = swaps and Chase.shine(t, bulb).a != Chase.shine(t + Chase.SWAP, bulb).a
	check(flows and top > 10, "The roof row's colours flow back from the cab toward the tail")
	check(swaps, "The belt's lamps wig-wag")
	check(steady, "With reduced flashes every lamp holds a steady glow")
	road.present(10.6, Vector2.ZERO, 0.)
	var shift: float = Road.slide(10.6, Road.NEAR_SPEED)
	var span: Vector2 = road.sight()
	check(
		absf(road.chase._from - (span.x - 2. - shift)) < .001 and absf(road.chase._to - (span.y + 2. - shift)) < .001,
		"Only the lamps over the deck in sight draw"
	)

