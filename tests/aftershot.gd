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
	check_tokyo()
	game.queue_free()
	await process_frame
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
		and s.stray.get_index() == s.kitchen.front.get_index() + 1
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
	var first: float = s.clock + s.offset
	var kind: String = game.fire(Vector2(300., 120.))
	check(kind == "air" and game.result.is_empty(), "Live shot into the sky, Tokyo")
	check(game.fire(Vector2(300., 120.)) == "", "A blocked trigger cannot startle Tokyo twice")
	tick(8)
	check(s.crows.launched == first and s.crows.visible, "Crows lift off the truss")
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
	check(not s.stray.visible and s.stray.gone, "Stray gone")
	game.reset()
	calls.clear()
	check(s.crows.launched == INF and s.crows.visible, "Crows back on the truss")
	check(s.stray.startled == INF and s.stray.visible and not s.stray.gone, "Stray back")
	check("hounds" not in calls and "crows" not in calls, "Silent on restart, Tokyo")
	check_platform(s, stamps)
	check_storm(s, stamps)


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
	tick(30)
	check(storm.flash < .002, "Flash settles")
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
