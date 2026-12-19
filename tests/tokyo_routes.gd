extends SceneTree
const Journey = preload("res://missions/tokyo/itinerary.gd")
const Cel = preload("res://missions/tokyo/cast_ink.gd")
var game
var s
var checks := 0
var problems := 0
var success := 0
var latest := 0.
var counter := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label):
	checks += 1
	if not ok:
		problems += 1
		if problems < 12:
			print("FAILED ", label)


func go(target: float):
	while s.clock < target - .00001 and not game.session.outcome:
		var dt := minf(target - s.clock, .05)
		s.advance(dt)
		game.session.advance(dt, s.pending)
	game.refresh()


func run():
	game = preload("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	game.load_contract(game.catalog[3], false)
	game.sound.mute(true)
	s = game.stage
	var seeds := {}
	var trip = Journey.new()
	for k in 1600:
		seed(k)
		trip.plan(Vector3i(-1, 0, 0))
		var a = Vector2i(trip.pair[0], trip.pair[1])
		if not seeds.has(a):
			seeds[a] = k
		if seeds.size() == 24:
			break
	print("Seeded ", seeds.size(), " ordered pairs")
	var starting := Time.get_ticks_usec()
	for path in 2:
		for p in seeds:
			for permutation in 6:
				var place := permutation % 3
				var start = Vector3i(1 - path, 0, 0)
				var stamp = [path, p, permutation]
				game.reset()
				seed(seeds[p])
				s.case.reset(start)
				check(
					s.case.trip.roster == Vector3i(path, p.x, p.y),
					["roster", stamp, s.case.trip.roster]
				)
				for m in 2:
					var meet: Vector2 = s.case.trip.meetings[m]
					var mate := int(meet.y)
					game.aim = Journey.HOME[mate - 1] + Vector2(-47, -51)
					s.case.aim = game.aim
					s.case.magnification = 4.
					game.zoom = 4.
					# Alternate between presenting the turn and skipping
					# straight to contact on the next rendered frame.
					if permutation % 2:
						go(meet.x + .16)
					go(meet.x + 1.36)
					check(
						s.case.trip.contact == mate and s.case.trip.gesture > .99,
						["greeting", stamp, m]
					)
					var seal: Vector2 = s.cast[mate]._bones[Cel.FINGERS].origin
					var sleeve: Transform2D = s.cast[0]._bones[Cel.BACK_SLEEVE]
					var tip := sleeve * Vector2(0, 42)
					check(tip.distance_to(seal) < 3.5, ["touch brass edge", stamp, m])
					check(s.cast[mate].pick(seal) == "body", ["palm behind seal", stamp, m])
					check(s.cast[0].pick(seal) == "", ["seal stays with contact", stamp, m])
					check(
						s.cast[0].pick(sleeve * Vector2(.42, 41)) == "body",
						["courier index", stamp, m]
					)
					check(s.case.known.size() == m + 1, ["known", stamp, m])
					check(
						s.cast[mate].pick(s.cast[mate].center()) == "body",
						["associate hit", stamp, m]
					)
					check(s.cast[0].pick(s.cast[0].center()) == "body", ["courier hit", stamp, m])
					check(s.cast[0].pick(s.cast[0].case_at) == "metal", ["suitcase", stamp, m])
				latest = maxf(latest, s.clock)
				var order := [p.x, p.y]
				if permutation >= 3:
					order.reverse()
				order.insert(place, 0)
				for id in order:
					var point: Vector2 = s.cast[id].center()
					game.aim = point
					game.refresh()
					var actual = game.unproject(game.screen(point))
					check(point.distance_to(actual) < .001, ["project", stamp, id])
					var hit = game.fire(actual)
					check(
						hit == "body" and s.case.hits[id] < INF,
						["fire", stamp, id, point, hit, s.case.kills]
					)
					if game.result != "":
						break
					go(s.clock + 2.12)
				check(
					game.won() and game.result == ["lead", "middle", "tail"][place],
					["result", stamp, game.result, s.case.kills]
				)
				if game.won():
					success += 1
				counter += 1
		print(
			"Path ",
			path,
			" total ",
			counter,
			" checks ",
			checks,
			" failures ",
			problems,
			" sec ",
			(Time.get_ticks_usec() - starting) * .000001
		)
	print(
		"Tokyo breadth ",
		counter,
		" played ",
		success,
		" won ",
		checks,
		" checks ",
		problems,
		" failures. Latest identification ",
		latest
	)
	game.queue_free()
	for f in 5:
		await process_frame
	quit(int(problems > 0 or counter != 288))
