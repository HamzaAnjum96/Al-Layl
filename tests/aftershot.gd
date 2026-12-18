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
