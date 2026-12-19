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
	_landing()
	_train()
	_lighting()
	_counter()
	_noren()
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


func _landing() -> void:
	game.reset()
	shoot(Vector2(156, 203), "rope")
	wait_until(.48)
	expect(stage.pole.power == 1. and stage.pole._at.y > 378., "Light survives the fall")
	game.pause(true)
	var held: Vector2 = stage.pole._at
	game._process(.12)
	expect(held == stage.pole._at, "Fall paused")
	game.pause(false)
	wait_until(.88)
	var wet: Vector3 = stage.street._last
	expect(Vector2(wet.x, wet.y) == stage.pole.CONTACT, "Lamp kicks up water at the kerb")
	expect(stage.shower._pools[0].w == 0. and stage.pole.power == 0., "Reflected light lost")
	expect(stage.gallery._bulbs == Vector4.ONE, "Stair sconces remain lit")
	wait_until(1.5)
	expect(stage.street._last == wet, "No duplicate splash after bounce")
	shoot(stage.pole._at, "metal")
	game.reset()
	expect(stage.shower._pools[0].w == 1., "Lantern lights the rain again")


# Keep a hit on the same local point in both directions, independently
# of the courier who can pass in front of the train.
func _coach_shot(coach, q: Vector2, expected: String) -> void:
	var at: Vector2 = coach.transform * (q - Vector2(223, 0))
	var actual: String = coach.strike(at)
	expect(actual == expected, "Coach %s at %s, got %s" % [expected, q, actual])


func _train() -> void:
	game.reset()
	var rail = stage.rail
	for x in [-253., 55., 411.]:
		expect(rail.strike(Vector2(x, 382)) == "metal", "Trestle post %s" % x)
	expect(rail.strike(Vector2(84, 382)) == "", "Unobstructed gap between posts")
	var cab = rail.coaches[0]
	for face in [-1., 1.]:
		cab.reset()
		cab.move(237., face, 1.)
		_coach_shot(cab, Vector2(54, 30), "glass")
		if cab._cracks.has(0):
			var inside := true
			for pt in cab._cracks[0]._vertices:
				if pt.x < 38.99 or pt.x > 55.01 or pt.y < 16.99 or pt.y > 49.01:
					inside = false
			expect(inside, "Fracture stays inside the left half of the sash")
		else:
			expect(false, "Missing window fracture")
		_coach_shot(cab, Vector2(56, 20), "metal")
		_coach_shot(cab, Vector2(36, 34), "metal")
		_coach_shot(cab, Vector2(19, 36), "metal")
		_coach_shot(cab, Vector2(10, 34), "glass")
		_coach_shot(cab, Vector2(404, 31), "metal")
		_coach_shot(cab, Vector2(413, 24), "glass")
		_coach_shot(cab, Vector2(422, 24), "glass")
		_coach_shot(cab, Vector2(426, 13), "glass")
		_coach_shot(cab, Vector2(426, 13), "metal")
		_coach_shot(cab, Vector2(444, 4), "")
		expect(not cab.route_lit and cab.extinguished.is_empty(), "Cab panel only")
		_coach_shot(cab, Vector2(46, 19), "glass")
		expect(cab.extinguished.size() == 1 and cab.extinguished.has(39), "One strip out")
	game.reset()
	stage.offset = 1.6
	game.refresh()
	for j in 2:
		var at: Vector2 = cab.transform * (cab.HEADS[j] - Vector2(223, 0))
		expect(rail.strike(at) == "glass", "Lens breaks")
		game.refresh()
		var amount := .5 if j == 0 else 0.
		expect(stage._headlamp() == amount, "Light on the courier")
		expect(stage.district._train.y == amount, "Reflection in inn glass")
		var stairs: float = stage.gallery._light.get_shader_parameter("headlights")
		expect(stairs == amount, "Glint on the stairs")
		expect(rail.strike(at) == "metal", "Spent lens leaves a steel housing")
	game.pause(true)
	var held: Transform2D = cab.transform
	game._process(.12)
	expect(held == cab.transform and cab.dark == 3, "Damaged cab frozen during pause")
	game.pause(false)
	stage.offset += rail.PERIOD
	game.refresh()
	expect(cab.holes.is_empty() and cab._cracks.is_empty(), "New service has clean windows")
	expect(stage._headlamp() == 1. and cab.route_lit, "Both lamps and route board restored")


func _lighting() -> void:
	# Break each practical independently. A broken window has no bearing
	# on which lamps drive the performers, the wall or the stage haze.
	var inn = stage.district
	for i in inn.LAMPS.size():
		game.reset()
		var row: int = i / 3
		var light: Vector2 = inn.LAMPS[i].get_center()
		var lit: Color = inn.actor_light(light, row)
		shoot(light + inn._room.position, "glass")
		var expected := Vector3.ONE
		expected[row] = 2. / 3.
		expect(inn.power.is_equal_approx(expected), "Independent lamp " + str(i))
		expect(inn.actor_light(light, row) != lit, "Costume relit " + str(i))
		var bar := Vector3.ONE
		if i == 4:
			bar = Vector3(0., 0., 1.)
		if i == 5:
			bar.z = 0.
		expect(inn._beams.get_shader_parameter("spots") == bar, "Stage lighting " + str(i))
	for i in 3:
		game.reset()
		shoot(Vector2(inn.BACK.SPOTS[i], 267) + inn._room.position, "glass")
		var live := Vector3.ONE
		live[i] = 0.
		expect(inn._beams.get_shader_parameter("spots") == live, "Only struck beam goes dark")
		expect(inn.power == Vector3.ONE, "Spot leaves the other fixtures lit")
	game.reset()
	expect(inn.power == Vector3.ONE, "Restart restores all room lights")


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


func _noren() -> void:
	game.reset()
	var cloth = stage.kitchen.noren
	var crest := Vector2(1138, 623)
	var before: PackedVector2Array = cloth._mesh.duplicate()
	wait_until(.3)
	expect(before != cloth._mesh, "Wind moves the hem")
	expect(before[0] == cloth._mesh[0], "Rail ties stay pinned")
	shoot(crest, "curtain")
	expect(not cloth.covers(crest), "The tear opens a real sightline")
	wait_until(1.06)
	expect(cloth.covers(Vector2(1138, 610)), "A low hit leaves the panel attached")
	shoot(Vector2(1138, 601), "curtain")
	wait_until(1.39)
	game.pause(true)
	var snapshot: PackedVector2Array = cloth._mesh.duplicate()
	game._process(.12)
	expect(cloth._mesh == snapshot, "Pause arrests the loose panel")
	game.pause(false)
	wait_until(1.9)
	expect(not cloth.covers(crest), "A severed panel opens the hatch")
	expect(cloth.covers(Vector2(1089, 620)), "The neighbouring panel stays up")
	expect(cloth.covers(Vector2(1110, 699)), "The cloth comes to rest on the bar")
	snapshot = cloth._mesh.duplicate()
	wait_until(2.3)
	var middle: int = 3 * cloth.GRID * cloth.GRID
	expect(snapshot[middle] == cloth._mesh[middle], "Settled cloth stops drifting")
	game.reset()
	expect(cloth.covers(crest) and cloth._torn.is_empty(), "Reset restores the noren")
	var lamp = stage.kitchen._props._props[2]
	var before_cut: Transform2D = lamp.transform
	shoot(Vector2(965, 589), "rope")
	expect(lamp.transform.is_equal_approx(before_cut), "Cut starts at hanging angle")
	wait_until(.57)
	expect((lamp.transform * Vector2(965, 633)).y > 682., "Shade settles on the bar")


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
