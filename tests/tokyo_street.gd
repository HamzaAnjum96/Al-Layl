extends SceneTree
## Fire through the game, rather than calling prop callbacks in isolation.
## Runs with --headless and also against the packaged resources.
var game
var stage
var checks := 0
var failed := 0


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func wait_until(t: float) -> void:
	while stage.clock < t - .00001 and game.result.is_empty():
		game._process(minf(.08, t - stage.clock))


func shoot(p: Vector2, expected: String) -> void:
	game.aim = p
	game.refresh()
	var shot: String = game.fire(game.unproject(game.screen(p)))
	expect(shot == expected, "Expected %s at %s, got %s" % [expected, p, shot])


func run() -> void:
	game = preload("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	game.load_contract(game.catalog[3], false)
	game.sound.mute(true)
	stage = game.stage
	_glass()
	_circuit()
	_cab()
	_counter()
	_steam()
	print("Tokyo street checks: ", checks, " failed: ", failed)
	game.queue_free()
	for frame in 4:
		await process_frame
	quit(int(failed > 0))


func _glass() -> void:
	game.reset()
	var inn = stage.district
	var p := Vector2(1212, 308)
	shoot(p, "glass")
	expect(inn._cracks.size() == 1 and inn._broken.is_empty(), "First round chips one panel")
	wait_until(.75)
	shoot(p - Vector2(16, 8), "glass")
	wait_until(.89)
	expect(inn._broken.size() == 1 and inn._cracks.is_empty(), "Same sheet comes out")
	game.pause(true)
	var shards = inn._broken.values()[0]
	var held: float = shards.age
	game._process(.12)
	expect(held == shards.age, "Pause while fragments are falling")
	game.pause(false)
	wait_until(1.56)
	shoot(p, "wood")
	expect(inn.power == Vector3.ONE, "A broken pane leaves all lamps powered")
	game.reset()
	expect(inn._broken.is_empty() and inn._cracks.is_empty(), "Glass restored on replay")
	var fixtures := [
		Vector2(1320, 150),
		Vector2(1059, 254),
		Vector2(1267, 330),
		Vector2(1325, 448),
		Vector2(1493, 501)
	]
	for i in fixtures.size():
		game.reset()
		shoot(fixtures[i], "glass")
		expect(is_finite(inn.fixtures._start[i]), "Fixture moves behind pane " + str(i))
	game.reset()
	shoot(Vector2(974, 507), "glass")
	expect(inn.drums[0] >= 0. and inn.drums[1] < 0., "Only the struck washer stops")


func _circuit() -> void:
	game.reset()
	shoot(stage.pole._span(.26), "cabinet")
	expect(stage.gallery._bulbs == Vector4.ZERO and stage.pole.power == 0., "Stair circuit trips")
	expect(stage.district.power == Vector3.ONE, "The inn is on a separate circuit")
	game.reset()
	shoot(Vector2(411, 326), "glass")
	expect(stage.rail._signal.broken.size() == 1, "One signal lens")
	wait_until(.7)
	shoot(Vector2(354, 645), "cloth")
	expect(stage.rail._shops.bath.cut == INF, "Umbrella in front of the sign")
	wait_until(2.1)
	shoot(Vector2(354, 645), "neon")
	wait_until(3.95)
	expect(stage.rail._shops.bath.travel > .97, "Bathhouse shutter follows its sign")


func _cab() -> void:
	game.reset()
	var car = stage.street.taxi
	shoot(Vector2(156, 203), "rope")
	wait_until(.48)
	expect(car.lights.z == 1., "Lamp taking flight")
	game.pause(true)
	var held: Vector2 = stage.pole._at
	game._process(.12)
	expect(held == stage.pole._at, "Fall paused")
	game.pause(false)
	wait_until(.82)
	expect(car.lights.z == 0. and is_finite(car.alarm_at), "Lamp strikes taxi roof")
	expect(car.lights.x == 1., "Other lights still work")
	game.reset()
	shoot(Vector2(143, 687), "glass")
	var start: float = car.alarm_at
	wait_until(.8)
	shoot(Vector2(143, 687), "glass")
	expect(car._hits[0] == 2 and start == car.alarm_at, "Window collapses without restarting horn")
	wait_until(1.53)
	shoot(Vector2(291, 692), "glass")
	expect(car._missing > 1., "Loose wing mirror")


func _counter() -> void:
	for p in [Vector2(1082, 694), Vector2(1092, 731), Vector2(1138, 591)]:
		game.reset()
		shoot(p, {694: "metal", 731: "wood", 591: "lamp"}[int(p.y)])
		wait_until(.71)
		if p.y == 694:
			expect(stage.kitchen._runoff.visible, "Pot drains without touching the cook")
		elif p.y == 731:
			expect(stage.kitchen._topple[0] < INF, "Empty stool falls")
		else:
			expect(stage.kitchen.counter == Vector3(1, 0, 1), "Separate counter lamps")


func _steam() -> void:
	game.reset()
	var c = stage.case
	for i in 2:
		wait_until(c.trip.meetings[i].x + .51)
		game.aim = c.between()
		wait_until(stage.clock + .52)
	expect(c.known.size() == 2, "Both confirmed")
	var a: int = c.known[0]
	var b: int = c.known[1]
	var joint: Vector2 = stage.riser.joint((a - 1) >> 1)
	shoot(joint, "steam")
	var fired: float = c.rush
	var delayed: float = c._departures[a]
	expect(delayed - fired > 8.1 and c._departures[b] - fired < 7., "One landing blocked")
	wait_until(stage.clock + .67)
	shoot(joint, "metal")
	expect(c.rush == fired and c._departures[a] == delayed, "No timer restart")
	for id in [b, 0]:
		wait_until(stage.clock + .72)
		shoot(stage.cast[id].center(), "body")
	wait_until(fired + 7.15)
	expect(c.seconds_left() > .8 and game.result == "", "Final runner still in the room")
	shoot(stage.cast[a].center(), "body")
	expect(game.won(), "Blocked exit buys enough time for the last round")
