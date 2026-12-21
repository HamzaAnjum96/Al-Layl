extends SceneTree
## Fire through the game, rather than calling prop callbacks in isolation.
## Runs with --headless and also against the packaged resources.
const Cel = preload("res://missions/tokyo/cast_ink.gd")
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
	_collector()
	_lighting()
	_weather()
	_counter()
	_diners()
	_counter_reflex()
	_low_brace()
	_frosted_glass()
	_ramen_spill()
	_chopsticks()
	_pickup()
	_singer()
	_reports()
	_salute()
	_turn()
	_release()
	_set_down()
	_case_strikes()
	_service()
	_ladle()
	_counter_reach()
	_lap_and_collar()
	_occupied_stools()
	_tea()
	_noren()
	_steam()
	_costumes()
	_pavement()
	_passengers()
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
	var bridge := Vector2(440, 492)
	var sheltered := _costume(13)
	for j in 2:
		var lit: Color = stage._courier_light(bridge, 2)
		var at: Vector2 = cab.transform * (cab.HEADS[j] - Vector2(223, 0))
		expect(rail.strike(at) == "glass", "Lens breaks")
		game.refresh()
		var amount := .5 if j == 0 else 0.
		expect(stage._headlamp() == amount, "Light on the courier")
		var shafts: PackedVector4Array = stage.shower.bank.material.get_shader_parameter("lenses")
		expect(shafts[j].w == 0., "Broken lens no longer lights rain")
		expect((shafts[1].w > 0.) == (j == 0), "Rain isolates the surviving lens")
		var dim: Color = stage._courier_light(bridge, 2)
		expect(lit.r - dim.r > .06, "Each lens contributes to the courier's warm rim")
		expect(_costume(13) == sheltered, "Train light stops behind the stairwell")
		expect(stage.district._train.y == amount, "Reflection in inn glass")
		var stairs: float = stage.gallery._light.get_shader_parameter("headlights")
		expect(stairs == amount, "Glint on the stairs")
		expect(rail.strike(at) == "metal", "Spent lens leaves a steel housing")
	# With both headlights out, the coach windows still light the bridge.
	var window := Vector2(cab.position.x + cab.WINDOWS[5] + 18. - 223., 492.)
	var warm: Color = stage._courier_light(window, 2)
	_coach_shot(cab, Vector2(cab.WINDOWS[5] + 7., 19.), "glass")
	game.refresh()
	var shade: Color = stage._courier_light(window, 2)
	expect(warm.r - shade.r > .10, "Broken carriage strip loses its own spill")
	game.pause(true)
	var held: Transform2D = cab.transform
	game._process(.12)
	expect(held == cab.transform and cab.dark == 3, "Damaged cab frozen during pause")
	game.pause(false)
	stage.offset += rail.PERIOD
	game.refresh()
	expect(cab.holes.is_empty() and cab._cracks.is_empty(), "New service has clean windows")
	expect(stage._headlamp() == 1. and cab.route_lit, "Both lamps and route board restored")


func _collector() -> void:
	game.reset()
	var rail = stage.rail
	var motor = rail.coaches[rail.COACH.MOTOR]
	var steel = rail._steel
	expect(steel.strike(Vector2(100., steel.WIRE)) == "metal", "Contact wire")
	expect(steel.strike(Vector2(244., 387.)) == "metal", "Midspan dropper")
	expect(steel.strike(Vector2(252., 387.)) == "", "Air beside the dropper")
	for trip in 2:
		var gap := 0.
		var contacts := 0
		var peak := 0.
		var flash_time := 0.
		for frame in 144:
			var t: float = trip * rail.PERIOD + frame / 24.
			rail.present(t, Vector2.ZERO, false)
			if not motor.visible:
				continue
			var shoe: Vector2 = motor.transform * (motor.SHOE - Vector2(223., 0.))
			if shoe.x < 0. or shoe.x > 500.:
				continue
			gap = maxf(gap, absf(shoe.y - steel.WIRE))
			if steel._on_wire(shoe) and motor._covers(motor.SHOE):
				contacts += 1
			if rail._arc.visible and rail._arc.modulate.a > peak:
				peak = rail._arc.modulate.a
				flash_time = t
		expect(gap < .001 and contacts > 40, "Level contact across trip %d" % trip)
		expect(peak > .8, "One live splice on trip %d" % trip)
		rail.present(flash_time, Vector2.ZERO, true)
		expect(not rail._arc.visible, "Reduced flashes suppresses contact bounce")
		rail.present(flash_time, Vector2.ZERO, false)
		expect(rail._arc.visible and rail._arc.modulate.a == peak, "Replay at the splice")
		_coach_shot(motor, motor.HINGE, "metal")
		_coach_shot(motor, motor.SHOE + Vector2(2., 1.), "metal")
		_coach_shot(rail.coaches[0], motor.HINGE, "")
		expect(motor.extinguished.is_empty(), "Collector hit leaves saloon lit")
		rail.present(flash_time + 2. * rail.PERIOD, Vector2.ZERO, false)
		expect(not rail._arc.visible, "No spark on every passing train")
	game.reset()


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
		var row_lights := Vector3.ONE
		row_lights[i % 3] = 0.
		var rain = stage.shower.bank.material
		var road = stage.street.surface
		var bank: String = ["suite", "lounge", "wash"][row]
		var puddle: String = ["suite", "club", "laundry"][row]
		expect(rain.get_shader_parameter(bank) == row_lights, "Local power on the rain")
		expect(road.get_shader_parameter(puddle) == row_lights, "Local power on the street")
		var spill := Vector3.ONE
		if i % 3 == 0:
			spill[row] = 0.
		expect(inn.stair_light() == spill, "Only window-side lamps spill onto the stairs")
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


# Check the actual shader inputs. Alpha carries direction, so a change of
# bearing alone must never count as a change of colour or brightness.
func _costume(id: int) -> Color:
	var actor = stage.cast[id]
	var light: Color = actor.material.get_shader_parameter("lamps")
	if actor.mirror.is_inside_tree():
		var reflected: Color = actor.mirror.material.get_shader_parameter("lamps")
		expect(light == reflected, "Costume and reflection relit together for actor %d" % id)
	return light


func _costumes() -> void:
	game.reset()
	# Sample between trains, while the laundry worker is still at home.
	stage.offset = 8.
	game.refresh()
	var inn = stage.district
	var worker := _costume(5)
	var office := _costume(6)
	shoot(inn.LAMPS[6].get_center() + inn._room.position, "glass")
	var dim := _costume(5)
	expect(worker.g - dim.g > .30, "The laundry worker loses the cyan strip")
	expect(worker.a < .5 and dim.a > .5, "Remaining strip lights the opposite shoulder")
	expect(absf(_costume(6).g - office.g) < .04, "Office partition blocks the strip")

	game.reset()
	var beam: Vector2 = Vector2(1332, 390) + inn._room.position
	var spot: Color = inn.actor_light(beam, 1)
	shoot(Vector2(inn.BACK.SPOTS[1], 267) + inn._room.position, "glass")
	var shade: Color = inn.actor_light(beam, 1)
	expect(spot.g - shade.g > .04, "A cut spotlight loses its warm key even at full room power")

	game.reset()
	var diner := _costume(8)
	var cook := _costume(10)
	shoot(Vector2(1138, 591), "lamp")
	expect(diner.r - _costume(8).r > .25, "Middle diner loses the overhead lamp")
	expect(cook.r - _costume(10).r > .25, "Same lamp lights the cook behind the bar")
	game.reset()
	expect(_costume(8) == diner, "Restart restores the diner and reflection")
	var left := _costume(7)
	shoot(Vector2(965, 633), "paper")
	expect(_costume(7).b - left.b > .05, "Without the red lantern the left coat looks cooler")
	expect(_costume(8) == diner, "Lantern change stays local")


func _pavement() -> void:
	game.reset()
	var stairs := Vector2(670, 662)
	var courier: Color = stage._courier_light(stairs, 2)
	var walker := _costume(13)
	shoot(Vector2(679, 615), "lamp")
	var unlit: Color = stage._courier_light(stairs, 2)
	expect(courier.r - unlit.r > .12, "Stair lamp relights courier on the lower flight")
	expect(walker.r - _costume(13).r > .25, "Same lamp reaches pedestrian below")

	game.reset()
	var blue: Color = stage._outside(Vector2(1411, 788))
	var right := _costume(9)
	shoot(Vector2(1411, 657), "glass")
	var dim: Color = stage._outside(Vector2(1411, 788))
	expect(blue.b - dim.b > .10, "Vending machine loses blue spill at the kerb")
	expect(right.b - _costume(9).b > .02, "Blue edge disappears from the nearest diner")

	game.reset()
	var alley: Color = stage._outside(Vector2(445, 788))
	shoot(Vector2(445, 624), "paper")
	var dark: Color = stage._outside(Vector2(445, 788))
	expect(alley.r - dark.r > .16, "Alley lantern no longer lights pedestrians")

	game.reset()
	var actor = stage.cast[11]
	var feet: Vector2 = actor._feet
	shoot(actor.center(), "body")
	# Advance the stage past the shot even though the round is over.
	stage.advance(.9)
	game.refresh()
	expect(actor._feet == feet, "Fallen pedestrian stays at the hit position")
	expect(_costume(11) == stage._outside(feet), "Passing light follows the pose at rest")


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
	# Shoot the visible porcelain beside each sleeve. A chip from one place
	# setting must never drain the other bowl or pass through to the chef.
	var kitchen = stage.kitchen
	for i in 2:
		game.reset()
		wait_until(.24 if i == 0 else 1.72)
		var x: int = kitchen.BOWLS.front() if i == 0 else kitchen.BOWLS.back()
		shoot(Vector2(x + 4 * i, 696), "pot")
		expect(kitchen._fractured == [x], "Only the exposed bowl breaks")
		expect(kitchen._spilled[i] < INF and kitchen._spilled[1 - i] == INF, "One wisp lifts")
		wait_until(stage.clock + .9)
		var fallen := float(stage.cast[7 + i * 2]._bones[Cel.UTENSIL].origin.y)
		var rested := float(stage.cast[9 - i * 2]._bones[Cel.UTENSIL].origin.y)
		expect(absf(fallen - 703.) < 1. and rested < 696., "Only the broken rim drops its sticks")
	game.reset()
	expect(kitchen._fractured.is_empty() and kitchen._spilled.x == INF and kitchen._spilled.y == INF,
		"Fresh bowls on replay")
	shoot(Vector2(1092, 754), "wood")
	expect(kitchen._topple[0] == INF, "Shot through the gap reaches the kickboard")
	wait_until(.75)
	shoot(Vector2(1092, 746), "metal")
	var began: float = kitchen._topple[0]
	expect(began < INF, "Brass footrail tips its own stool")
	wait_until(1.52)
	shoot(kitchen._seats[0].transform * Vector2(1092, 746), "metal")
	expect(kitchen._topple[0] == began, "Follow the tipped rail without restarting the fall")


func _diners() -> void:
	game.reset()
	wait_until(.65)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var heads := PackedVector2Array()
	var previous := PackedVector2Array()
	var bar: ShaderMaterial = stage.kitchen._bar
	var early: Vector3 = bar.get_shader_parameter("diners")
	var pinned := 0.
	var shadow := 0.
	var knot := Vector2(-15., -31.)
	for id in range(7, 10):
		var actor = stage.cast[id]
		left.append(actor._bones[Cel.BACK_BOOT].origin)
		right.append(actor._bones[Cel.BOOT].origin)
		heads.append(actor._bones[Cel.PROFILE].origin)
		previous.append(heads[-1])
	shoot(Vector2(380, 838), "water")
	var report: float = stage.case.alarm
	var worst := 0.
	var anchor := 0.
	var contact := true
	for frame in 76:
		if frame == 21:
			var still: PackedVector2Array = stage.cast[7].posed.duplicate()
			var pressure: Vector3 = bar.get_shader_parameter("pressure")
			game.pause(true)
			game._process(.2)
			expect(still == stage.cast[7].posed, "Pause holds the hand halfway to the head")
			expect(pressure == bar.get_shader_parameter("pressure"), "Hold the elbow shadow on pause")
			game.pause(false)
		game._process(1. / 60.)
		var guest = stage.cast[Cel.GUEST]
		var tip: Vector2 = guest._bones[Cel.SILK] * knot
		pinned = maxf(pinned, tip.distance_to(guest._bones[Cel.COAT] * knot))
		var elbows: Vector3 = bar.get_shader_parameter("elbows")
		for i in 3:
			var actor = stage.cast[7 + i]
			shadow = maxf(shadow, absf(elbows[i] - actor._bones[Cel.SLEEVE].origin.x))
			var head: Vector2 = actor._bones[Cel.PROFILE].origin
			worst = maxf(worst, previous[i].distance_to(head))
			previous[i] = head
			anchor = maxf(anchor, left[i].distance_to(actor._bones[Cel.BACK_BOOT].origin))
			anchor = maxf(anchor, right[i].distance_to(actor._bones[Cel.BOOT].origin))
			contact = contact and actor.pick(stage.DINERS[i] - Vector2(0, 41)) == "body"
	var late: Vector3 = bar.get_shader_parameter("diners")
	expect(early.distance_to(late) > 4., "A deep bow shifts the shadow along the bar")
	expect(late == stage.kitchen._leather.get_shader_parameter("diners"), "The cushion shares that weight")
	expect(shadow < .01, "All three contact shadows track the sleeve through cover")
	expect(pinned < .01, "The guest's loose scarf stays fastened at the collar")
	for i in range(Cel.GUEST, Cel.PILOT + 1):
		var actor = stage.cast[i]
		var huddle: Vector4 = actor.material.get_shader_parameter("huddle")
		expect(huddle == actor.mirror.material.get_shader_parameter("huddle") and huddle.x > 0.,
				"Reflection carries the bent neck and arm shadow at seat %d" % i)
	expect(worst < 3., "Cover has no head snap at 60 Hz")
	expect(anchor < .01 and contact, "Feet stay on the rung or street and hips stay on the stool")
	for i in 3:
		expect(previous[i].y - heads[i].y > 9., "Each diner bows behind the shoulders")
	var hidden := true
	for v in stage.cast[10].posed:
		hidden = hidden and v.y >= 704.
	expect(hidden, "Cook stays below the counter")
	shoot(Vector2(380, 838), "water")
	wait_until(report + 1.6)
	expect(stage.case.alarm == report, "A second report does not reset cover")
	for i in 3:
		var actor = stage.cast[7 + i]
		expect(previous[i].distance_to(actor._bones[Cel.PROFILE].origin) < 3., "Hold cover on refire")
	wait_until(report + 2.35)
	shoot(stage.cast[8].center(), "body")
	expect(stage.case.hits[8] < INF, "A visible diner in cover remains hittable")


func _counter_reflex() -> void:
	game.reset()
	wait_until(2.1)
	var worker = stage.cast[Cel.PILOT]
	var clerk = stage.cast[Cel.CLERK]
	var rest: Vector2 = worker._bones[Cel.BACK_SLEEVE] * Vector2(0, 30)
	expect(absf(rest.y - 703.) < 1., "Empty wrist supported by the bar while the clerk drinks")
	shoot(Vector2(380, 838), "water")
	var first: float = stage.case.alarm
	wait_until(first + 31. / 30.)
	var cup: Transform2D = clerk._bones[Cel.UTENSIL]
	var heel: Vector2 = clerk._bones[Cel.BOOT].origin
	var head: Vector2 = clerk._bones[Cel.PROFILE].origin
	shoot(Vector2(1092, 746), "metal")
	var second: float = stage.clock
	expect(stage.case.alarm == first and clerk._flinch_at > second,
			"Nearby metal tightens the huddle on the original alarm")
	var still := true
	var error := 0.
	var lowest := 0.
	var right := 0.
	for j in 54:
		game._process(1. / 60.)
		var point: Vector2 = clerk._bones[Cel.PROFILE].origin
		lowest = maxf(lowest, point.y - head.y)
		right = maxf(right, point.x - head.x)
		still = still and cup == clerk._bones[Cel.UTENSIL] and heel == clerk._bones[Cel.BOOT].origin
		var palm: Vector2 = worker._bones[Cel.GLOVE].origin
		var crown: Vector2 = worker._bones[Cel.PROFILE] * Vector2(-14, -10)
		error = maxf(error, palm.distance_to(crown))
		if j == 9:
			var hold: PackedVector2Array = clerk.posed.duplicate()
			game.pause(true)
			game._process(.14)
			expect(hold == clerk.posed, "Hold the shoulder recoil on pause")
			game.pause(false)
	expect(still and lowest > 1.6 and right > 1., "Flinch away from the rail without raising the tea")
	expect(error < .01, "The glove stays with the crown through cover and the first peek")
	expect(clerk._bones[Cel.PROFILE].origin.distance_to(head) < 2., "Release the hunch into cover")
	var stamp: float = clerk._flinch_at
	shoot(Vector2(380, 838), "water")
	expect(clerk._flinch_at == stamp, "A distant puddle does not start a second flinch")
	game.reset()
	expect(clerk._flinch_at == -INF, "No remembered impact after restart")


func _chopsticks() -> void:
	game.reset()
	# The bite and the sip must stay distinct at 1×. Sample the three
	# peaks and a second cycle, using the rendered tips and cup.
	for peak in [2.1, 4.22, 6.6, 10.3]:
		wait_until(peak)
		var raised := []
		for id in [Cel.GUEST, Cel.CLERK, Cel.PILOT]:
			if stage.cast[id]._bones[Cel.UTENSIL].origin.y < 686.:
				raised.append(id)
		var lead := Cel.GUEST if peak == 4.22 else (Cel.PILOT if peak == 6.6 else Cel.CLERK)
		expect(raised == [lead], "One clear meal gesture at %.2f" % peak)
	for who in [Cel.GUEST, Cel.PILOT]:
		game.reset()
		var actor = stage.cast[who]
		# A bite brings the tips to the chin. Hit the exposed lacquer in
		# the air between jaw and wrist, never the silhouette behind it.
		wait_until(3.76 if who == Cel.GUEST else 6.14)
		expect(actor._noodle > 5., "A strand trails the tips on the way up")
		wait_until(4.22 if who == Cel.GUEST else 6.60)
		var pose: Transform2D = actor._bones[Cel.UTENSIL]
		var chin: Vector2 = actor._bones[Cel.PROFILE] * Vector2(13., -7.)
		expect(pose.origin.distance_to(chin) < 3., "Tips reach the chin")
		var grip: Vector2 = actor._bones[Cel.BACK_SLEEVE] * Vector2(0, 30)
		expect(grip.distance_to(pose * Vector2(0., -17.)) < .01, "Wrist holds sticks")
		var at := pose * Vector2(.94, -8.)
		expect(actor.pick(at) == "wood", "Sticks are separate from fingers")
		shoot(at, "wood")
		game.refresh()
		expect(stage.case.hits[who] == INF and actor.pick(at) != "wood", "No wound or phantom sticks")
		expect(actor._noodle == 0., "No food suspended after a hit")
		wait_until(stage.clock + 1.5)
		expect(actor._bones[Cel.UTENSIL].determinant() == 0., "No sticks reappear in cover")


func _reports() -> void:
	game.reset()
	var net = stage.case
	var trip = net.trip
	var id := int(trip.meetings[0].y)
	# Hold the scope away until the signal is fully extended.
	game.aim = Vector2(380, 838)
	game.refresh()
	wait_until(trip.meetings[0].x + .9)
	expect(net.known.is_empty() and net.touching(id) > .99, "Unobserved signal")
	var witness = stage.cast[id]
	var wrist: Vector2 = witness._bones[Cel.GLOVE].origin
	shoot(Vector2(380, 838), "water")
	game.aim = net.between()
	game.refresh()
	expect(wrist.distance_to(witness._bones[Cel.GLOVE].origin) < .01, "Greeting releases from the hand")
	var start: float = net.alarm
	wait_until(start + .62)
	shoot(Vector2(380, 838), "water")
	game.aim = net.between()
	game.refresh()
	wait_until(start + 1.18)
	for actor in 7:
		expect(net.shield(actor) > .97, "No halfway rise during a burst %d" % actor)
	wait_until(start + 1.59)
	expect(net.known.is_empty() and net.evidence == 0., "Hidden greeting earns no evidence")
	var at := PackedVector2Array()
	for actor in 7:
		at.append(stage.cast[actor]._bones[Cel.PROFILE].origin)
	shoot(Vector2(380, 838), "water")
	game.aim = net.between()
	game.refresh()
	for actor in 7:
		var neck: Vector2 = stage.cast[actor]._bones[Cel.PROFILE].origin
		expect(neck.distance_to(at[actor]) < .01, "Rise interrupted without a head jump %d" % actor)
	game.pause(true)
	var held: PackedVector2Array = witness.posed.duplicate()
	game._process(.1)
	expect(witness.posed == held, "Pause holds the interrupted greeting")
	game.pause(false)
	wait_until(start + 3.48)
	expect(net.known.has(id), "Visible hands can identify the contact again")

	# A bystander cannot be pulled out of cover by a shot during pursuit.
	game.reset()
	net.known = trip.pair.duplicate()
	shoot(Vector2(380, 838), "water")
	wait_until(1.16)
	var peak := 0.
	for frame in 12:
		if frame == 1:
			shoot(Vector2(380, 838), "water")
		at.clear()
		for actor in 7:
			at.append(stage.cast[actor]._bones[Cel.PROFILE].origin)
		game._process(1. / 60.)
		for actor in 7:
			var neck: Vector2 = stage.cast[actor]._bones[Cel.PROFILE].origin
			peak = maxf(peak, neck.distance_to(at[actor]))
	expect(peak < 2., "Smooth recovery as pursuit begins")
	for actor in range(1, 7):
		if not net.suspect(actor):
			expect(net.shield(actor) == 1., "Hold witness in cover until the end")
	game.reset()
	expect(net.shield(id) == 0., "Reset clears room reactions")


func _salute() -> void:
	# Sample the exchange at different phases, including a large step
	# straight into the second bow. The case and seal never jump hands.
	game.reset()
	var courier = stage.cast[0]
	for id in range(1, 7):
		var partner = stage.cast[id]
		var point: Vector2 = stage.case.trip.HOME[id - 1]
		var reach := 0.
		var handle := 0.
		var heads := PackedVector2Array()
		var soles := PackedVector2Array()
		var shadows := true
		for age in [.72, 1.26, 1.81 + .026 * id, 2.48]:
			for actor in [courier, partner]:
				actor.reset()
				var foot := point if actor == partner else point - Vector2(courier.Route.MEETING_GAP, 0.)
				var side := -1. if actor == partner else 1.
				actor.pose(11. + age, foot, side, 0., 0., 1., -1., Color.WHITE, age)
				var forearm: Vector4 = actor.material.get_shader_parameter("sleeve")
				shadows = shadows and Vector2(forearm.z, forearm.w) == actor._bones[Cel.GLOVE].origin
				# Only the courier can step outside onto the wet street.
				if actor == courier:
					shadows = shadows and actor.mirror.material.get_shader_parameter("sleeve") == forearm
			heads.append(Vector2(courier._bones[Cel.PROFILE].origin.y, partner._bones[Cel.PROFILE].origin.y))
			soles.append(Vector2(courier._bones[Cel.BOOT].origin.x, partner._bones[Cel.BOOT].origin.x))
			var index: Vector2 = courier._bones[Cel.BACK_SLEEVE] * Vector2(0, 42)
			reach = maxf(reach, index.distance_to(partner._bones[Cel.FINGERS].origin))
			var grip: Vector2 = courier._bones[Cel.PROP] * Vector2(0, -22)
			handle = maxf(handle, grip.distance_to(courier._bones[Cel.GLOVE].origin))
		expect(heads[1].x > heads[2].x + 2.5 and heads[2].y > heads[1].y + 2.5,
				"Courier bows before contact %d answers" % id)
		expect(soles[0] == soles[1] and soles[1] == soles[2] and soles[2] == soles[3],
				"Two planted stances throughout greeting %d" % id)
		expect(reach < 3.5 and handle < .01, "Case and seal keep contact %d" % id)
		expect(shadows, "Live wrist shadow follows the pose and reflection %d" % id)
	game.reset()


func _turn() -> void:
	game.reset()
	var actor = stage.cast[0]
	var feet := Vector2(1020, 458)
	actor.reset()
	actor.pose(0., feet, -1., 0., 0., 0., -1., Color.WHITE)
	var area: float = absf(actor._bones[Cel.COAT].determinant())
	var smallest := area
	var jump := 0.
	var slip := 0.
	for frame in 20:
		var last: Vector2 = actor.case_at
		actor.pose((frame + 1.) / 60., feet, 1., 0., 0., 0., -1., Color.WHITE)
		var handle: Vector2 = actor._bones[Cel.PROP] * Vector2(0, -22)
		jump = maxf(jump, actor.case_at.distance_to(last))
		slip = maxf(slip, handle.distance_to(actor._bones[Cel.GLOVE].origin))
		smallest = minf(smallest, absf(actor._bones[Cel.COAT].determinant()))
	expect(jump < 2. and slip < .01, "Case follows the wrist through a change of direction")
	expect(smallest >= .95 * area, "Coat keeps its width through a pivot")


func _release() -> void:
	# Use the same tick on both sides of the report. A perfect flight
	# path can otherwise mask a teleport of the arm that held the prop.
	for id in [Cel.LADY, Cel.STUDENT, Cel.COMMUTER, Cel.WALKER, Cel.COURIER]:
		game.reset()
		var actor = stage.cast[id]
		var courier: bool = id == Cel.COURIER
		var clock: float = stage.case.trip.meetings[0].x + .87 if courier else 8.5
		stage.clock = clock
		stage.case.study(clock, .001)
		game.refresh()
		var before: Array = actor._bones.duplicate()
		var at: Vector2 = actor.center() if courier else actor.umbrella() * Vector2(0, -68)
		shoot(at, "body" if courier else "cloth")
		game.refresh()
		var jump := 0.
		for slot in [Cel.GLOVE, Cel.SLEEVE, Cel.PROP]:
			jump = maxf(jump, before[slot].origin.distance_to(actor._bones[slot].origin))
		expect(jump < .01, "Release preserves the handle, elbow and wrist on impact")
		expect(is_equal_approx(actor._release, clock), "First hit starts the flight")
		var wrist: Vector2 = actor._bones[Cel.GLOVE].origin
		var peak := 0.
		for frame in 21:
			stage.advance(1. / 60.)
			game.refresh()
			var next: Vector2 = actor._bones[Cel.GLOVE].origin
			peak = maxf(peak, next.distance_to(wrist))
			wrist = next
		expect(peak < 10., "Hand follows through over multiple frames")
		actor.detach(stage.clock)
		expect(is_equal_approx(actor._release, clock), "Second report cannot restart release")


func _set_down() -> void:
	game.reset()
	var actor = stage.cast[Cel.COURIER]
	var at := Vector2(1020, 458)
	for side in [-1., 1.]:
		actor.reset()
		actor.pose(.0, at, -side, 0., 0., 0., -1., Color.WHITE)
		actor.pose(.1, at, side, 0., 0., 0., -1., Color.WHITE)
		actor.pose(.22, at, side, 0., 0., 0., -1., Color.WHITE)
		var size: float = actor._bones[Cel.PROP].y.length()
		actor.detach(.22)
		var bottom := -INF
		for tick in 61:
			var tx: Transform2D = actor._dropped_case(tick / 60.)
			for v in actor._cel.source[Cel.PROP]:
				bottom = maxf(bottom, (tx * v).y)
		expect(absf(at.y - bottom) < .01, "A dropped case meets the pavement mid-turn")
		expect(absf(actor._dropped_case(1.).x.length() - size) < .01, "Case turns broadside as it lands")


func _service() -> void:
	game.reset()
	var clerk = stage.cast[Cel.CLERK]
	var cook = stage.cast[Cel.CHEF]
	var rest: Vector2 = clerk._bones[Cel.UTENSIL].origin
	var cup := rest + Vector2(-3, -2)
	expect(clerk.pick(cup) == "ceramic", "Exposed edge of tea cup is interactive")
	shoot(cup, "glass")
	game.refresh()
	expect(clerk.pick(cup).is_empty(), "Broken tea cup leaves no invisible collider")
	game.reset()
	wait_until(2.1)
	expect(clerk._bones[Cel.UTENSIL].origin.y < rest.y - 9., "Clerk lifts tea to the face")
	wait_until(3.4)
	var rim: Vector2 = cook._bones[Cel.UTENSIL] * Vector2(-8., 31.)
	expect(absf(rim.x - 1124.) < 8. and rim.y < 694., "Ladle tips above the bowl")
	expect(cook._pour > .9 and cook.pick(rim) == "metal", "Exposed ladle during service")


func _ladle() -> void:
	game.reset()
	var kitchen = stage.kitchen
	var cook = stage.cast[Cel.CHEF]
	var bowl := Vector2(1124, 696)
	expect(kitchen.obscures_cook(bowl), "The serving bowl masks the apron")
	expect(kitchen.obscures_cook(Vector2(1082, 684)), "The bright pot rim is solid")
	expect(not kitchen.obscures_cook(Vector2(1115, 701)), "Clear of the tapered foot")
	expect(kitchen.strike(bowl) == "pot" and not kitchen.obscures_cook(bowl),
			"Broken bowl cannot shield the cook")
	game.reset()
	wait_until(3.4)
	var held: Transform2D = cook._bones[Cel.UTENSIL]
	var at := held * Vector2(-8., 31.)
	shoot(at, "metal")
	game.refresh()
	expect(stage.case.hits[Cel.CHEF] == INF and cook._pour == 0., "Knock out the ladle mid-pour")
	expect(cook._bones[Cel.UTENSIL].is_equal_approx(held), "Fall starts in the moving hand")
	wait_until(stage.clock + .11)
	var loose: Transform2D = cook._bones[Cel.UTENSIL]
	expect(absf(held.get_rotation() - loose.get_rotation()) > .8, "Bowl takes a spin")
	game.pause(true)
	game._process(.3)
	expect(cook._bones[Cel.UTENSIL] == loose, "Pause freezes the released steel")
	game.pause(false)
	var release: float = cook._release
	wait_until(stage.clock + .85)
	shoot(Vector2(380, 838), "water")
	expect(cook._release == release and cook.pick(at) == "", "No second release or floating hit")
	game.reset()
	expect(cook._release == INF, "Service restored")


func _counter_reach() -> void:
	# Exercise the full cover arc from a rest, a lift and a bite. The
	# illustrated upper arm used to collapse to six world units.
	for i in 3:
		var actor = stage.cast[7 + i]
		var timing: Vector2 = stage.REACTION[i]
		var shortest := INF
		var longest := 0.
		var step := 0.
		for start in [.12, 1.26, 1.83, 3.41, 4.22, 4.65, 4.95, 5.58, 6.14, 6.6, 7.4, 7.94, 8.47]:
			actor.reset()
			actor.interrupted_at = start
			var previous := PackedVector2Array()
			for k in 64:
				var age := k / 60.
				var duck := clampf((age - timing.x) / timing.y, 0., 1.)
				actor.pose(start + age, stage.DINERS[i], -1. if i == 2 else 1., 0., 0.,
						-duck, -1., Color.WHITE)
				for slot in [Cel.ARM, Cel.SLEEVE, Cel.BACK_ARM, Cel.BACK_SLEEVE]:
					var span: float = actor._bones[slot].y.length() * 30.
					shortest = minf(shortest, span)
					longest = maxf(longest, span)
				var wrist: Vector2 = actor._bones[Cel.GLOVE].origin
				var fingers: Vector2 = actor._bones[Cel.GLOVE] * Vector2(0, -13)
				if k > 0:
					step = maxf(step, maxf(previous[0].distance_to(wrist), previous[1].distance_to(fingers)))
				previous = PackedVector2Array([wrist, fingers])
		expect(shortest > 12. and longest < 27., "Maintain arm volume at seat %d" % i)
		expect(step < 3.6, "Smooth path from meal to cover at seat %d" % i)
	game.reset()


func _occupied_stools() -> void:
	for i in 3:
		game.reset()
		wait_until(.26)
		var actor = stage.cast[7 + i]
		var rung := Cel.BOOT if i == 0 else Cel.BACK_BOOT
		var pavement := Cel.BACK_BOOT if i == 0 else Cel.BOOT
		var heel: Vector2 = actor._bones[rung].origin
		var other: Vector2 = actor._bones[pavement].origin
		expect(absf(heel.y + 3.8 - 746.) < 1. and absf(other.y + 3.8 - 765.) < .1,
				"One sole on the hoop, the other on the pavement")
		var at: Vector2 = stage.DINERS[i] + Vector2(0., -19.)
		for x in [0., -9., 9., -5., 5.]:
			at.x = stage.DINERS[i].x + x
			if actor.pick(at).is_empty():
				break
		shoot(at, "metal")
		var began: float = stage.kitchen.rung_at[i]
		wait_until(.46)
		expect(actor._bones[rung].origin.y < heel.y - 4.5, "React to the ringing brass")
		expect(actor._bones[pavement].origin == other, "Opposite heel stays on the street")
		expect(stage.kitchen.strike(at) == "metal" and stage.kitchen.rung_at[i] == began,
				"No restart during foot recoil")
		wait_until(.92)
		expect(actor._bones[rung].origin == heel, "Return to the same rung")
		shoot(heel, "body")
		expect(stage.case.hits[7 + i] < INF, "Shoe shields the hoop")
	game.reset()
	expect(stage.kitchen.rung_at == Vector3(-INF, -INF, -INF), "Clean rungs on replay")


func _tea() -> void:
	var diner = stage.cast[Cel.CLERK]
	for mark in [.98, 2.1, 3.22]:
		game.reset()
		var rest: Transform2D = diner._bones[Cel.UTENSIL]
		wait_until(mark)
		if mark == 2.1:
			var rim: Vector2 = diner._bones[Cel.UTENSIL] * Vector2(-7, -9)
			var lip: Vector2 = diner._bones[Cel.PROFILE] * Vector2(11, -7)
			expect(rim.distance_to(lip) < .1, "Cup rim follows the nod at the top of the sip")
			for id in [Cel.GUEST, Cel.PILOT]:
				var wrist: Vector2 = stage.cast[id]._bones[Cel.BACK_SLEEVE] * Vector2(0, 30)
				expect(wrist.y > 688., "Leave a clear silhouette for the sip")
		shoot(Vector2(380, 838), "water")
		var worst := 0.
		var gap := 0.
		var previous: Vector2 = diner._bones[Cel.BACK_SLEEVE] * Vector2(0, 30)
		for frame in 60:
			game._process(1. / 60.)
			var hand: Vector2 = diner._bones[Cel.BACK_SLEEVE] * Vector2(0, 30)
			var tea: Transform2D = diner._bones[Cel.UTENSIL]
			if tea.origin.y < rest.origin.y - .01:
				gap = maxf(gap, hand.distance_to(tea * Vector2(6., 1.)))
			worst = maxf(worst, previous.distance_to(hand))
			previous = hand
			if frame == 21:
				game.pause(true)
				game._process(.12)
				expect(diner._bones[Cel.UTENSIL] == tea, "Freeze the cup during descent")
				game.pause(false)
		expect(gap < .01, "Keep fingers on the cup until the base lands")
		expect(worst < 4., "Set the cup down before lifting the right hand")
		expect(rest.is_equal_approx(diner._bones[Cel.UTENSIL]), "Cup lands upright")
		expect(previous.distance_to(rest.origin) > 12., "Release mug and cover the ear")
	game.reset()
	wait_until(2.1)
	var cup: Vector2 = diner._bones[Cel.UTENSIL] * Vector2(0., -6.)
	shoot(cup, "glass")
	game.refresh()
	expect(diner.pick(cup) != "ceramic", "Shattered cup leaves the hand immediately")
	wait_until(2.48)
	var wrist: Vector2 = diner._bones[Cel.BACK_SLEEVE] * Vector2(0., 30.)
	expect(wrist.distance_to(diner._bones[Cel.PROFILE].origin) < 17., "Broken cup frees the hand")
	wait_until(2.9)
	shoot(Vector2(380, 838), "water")
	wait_until(3.6)
	expect(diner._bones[Cel.UTENSIL].determinant() == 0., "No second cup on refire")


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


func _singer() -> void:
	game.reset()
	var actor = stage.cast[Cel.SINGER]
	wait_until(2.54)
	var mic: Transform2D = actor._bones[Cel.UTENSIL]
	var grip: Vector2 = actor._bones[Cel.BACK_SLEEVE] * Vector2(0, 35)
	expect(grip.distance_to(mic.origin) < .01, "Microphone stays in the palm on a high note")
	expect(actor.pick(grip) == "body", "The hand covers the microphone barrel")
	var grille := mic * Vector2(0, -14)
	var when: float = stage.clock
	shoot(grille, "metal")
	game.refresh()
	expect(stage.case.hits[Cel.SINGER] == INF, "A hit on just the microphone spares the singer")
	expect(mic.is_equal_approx(actor._bones[Cel.UTENSIL]), "Release begins in the grip")
	var landing: float = when + actor._mic_contact
	wait_until(when + .19)
	var airborne: Transform2D = actor._bones[Cel.UTENSIL]
	expect(airborne.origin.distance_to(grip) > 15., "Microphone spins clear of the raised hand")
	expect(actor.pick(airborne * Vector2(0, -14)) == "metal", "Grille has its own moving pick")
	wait_until(landing + .09)
	var rebound: Vector2 = actor._bones[Cel.UTENSIL].origin
	wait_until(landing + .6)
	var down: Transform2D = actor._bones[Cel.UTENSIL]
	expect(down.origin.y > rebound.y + 4. and absf(down.y.y) < .01, "Short bounce then a horizontal rest")
	expect(not actor._lifted, "The landing cue is consumed")
	shoot(down * Vector2(0, -14), "metal")
	wait_until(landing + .88)
	expect(down.is_equal_approx(actor._bones[Cel.UTENSIL]), "Repeat shot cannot replay the mic drop")
	game.reset()
	wait_until(.94)
	expect(actor._release == INF, "New set restores the microphone")
	shoot(actor.center(), "body")
	expect(stage.case.hits[Cel.SINGER] < INF and not actor._mic_hit, "A body hit lets go without the kick")


func _case_strikes() -> void:
	game.reset()
	var actor = stage.cast[Cel.COURIER]
	wait_until(.86)
	var tx: Transform2D = actor._bones[Cel.PROP]
	shoot(tx * Vector2(17, 7), "metal")
	game.refresh()
	expect(stage.case.hits[0] == INF and actor._holes.size() == 1, "Dent without a body hit")
	expect(tx.is_equal_approx(actor._bones[Cel.PROP]), "A corner hit begins at the existing grip")
	wait_until(.97)
	expect(actor._tug.y < -5. and actor._tug.z < -.3, "Right corner kicks first and pulls the wrist")
	for layer in [actor, actor.mirror]:
		expect(layer.material.get_shader_parameter("punctures") == 1, "Both views carry the dent")
	game.reset()
	var foot := Vector2(393, 758)
	for side in [-1., 1.]:
		actor.reset()
		actor.pose(0., foot, side, 0., 0., 0., -1., Color.WHITE)
		actor.dent(actor._bones[Cel.PROP] * Vector2(-21, 9), 0.)
		actor.pose(.09, foot, side, 0., 0., 0., -1., Color.WHITE)
		expect(actor._tug.z > .47, "The opposite side lifts on a left corner strike")
		var prior: Transform2D = actor._bones[Cel.PROP]
		actor.dent(prior * Vector2(15, 5), .09)
		actor.pose(.09, foot, side, 0., 0., 0., -1., Color.WHITE)
		expect(prior.is_equal_approx(actor._bones[Cel.PROP]), "Second dent preserves the swing in progress")
		var slip := 0.
		for step in 55:
			actor.pose(.09 + step / 60., foot, side, 0., 0., 0., -1., Color.WHITE)
			var handle: Vector2 = actor._bones[Cel.PROP] * Vector2(0, -22)
			slip = maxf(slip, handle.distance_to(actor._bones[Cel.GLOVE].origin))
		expect(slip < .01 and absf(actor._tug.z) < .01, "Handle stays in the palm through recovery")
		actor.detach(1.)
		var down: Transform2D = actor._dropped_case(1.)
		actor._bones[Cel.PROP] = down
		actor.dent(down * Vector2(19, -6), 2.)
		var kicked: Transform2D = actor._dropped_case(1.07)
		expect(absf(kicked.x.y) > .1, "A resting corner can be kicked up independently")
		var lowest := -INF
		for v in actor._cel.source[Cel.PROP]:
			lowest = maxf(lowest, (kicked * v).y)
		expect(absf(foot.y - lowest) < .02, "Rock on the opposite foot without breaking the road")
	actor.reset()
	expect(actor._knocks.is_empty() and actor.material.get_shader_parameter("punctures") == 0,
		"No damage or impulse on the next route")


func _weather() -> void:
	game.reset()
	var old_offset: float = stage.offset
	var quiet: bool = stage.reduced
	stage.offset = 0.
	stage.clock = 23.
	stage.reduced = false
	stage.present(Vector2.ZERO)
	var road: ShaderMaterial = stage.street.surface
	expect(road.get_shader_parameter("flash") > .99, "The sky and crossing share the first pulse")
	expect(absf(road.get_shader_parameter("cell_x") - 252.) < 1., "Light follows the first cell")
	stage.reduced = true
	stage.present(Vector2.ZERO)
	expect(road.get_shader_parameter("flash") == 0., "Reduced flashes skip the abrupt onset")
	stage.clock += .35
	stage.present(Vector2.ZERO)
	var dim: float = road.get_shader_parameter("flash")
	expect(dim > .19 and dim < .21, "The crossing receives the slower dim glow")
	stage.offset = old_offset
	stage.reduced = quiet
	game.reset()
	stage.offset = 3.4
	wait_until(1.)
	var chain = stage.chain
	var origin: Vector2 = chain.cup(3)
	shoot(origin, "metal")
	var lost: float = chain._lost[3]
	expect(chain.cup(3).distance_to(origin) < .1, "Cup comes loose from the exact hanging point")
	wait_until(1.25)
	var moving: Vector2 = chain.cup(3)
	expect(moving.x > origin.x + 10. and moving.y > origin.y + 15., "Knocked cup tumbles clear")
	expect(chain.strike(moving) == "metal" and chain._lost[3] == lost, "Airborne hit preserves the trajectory")
	expect(chain.strike(origin).is_empty(), "No invisible cup left on the chain")
	expect(chain._lost[2] == INF and chain._lost[4] == INF, "Adjacent cups stay threaded")
	wait_until(2.)
	var rest: Vector2 = chain.cup(3)
	expect(absf(rest.y - 771.) < .01, "Detached cup rests on the paving")
	shoot(rest, "metal")
	wait_until(2.9)
	expect(chain.cup(3).is_equal_approx(rest), "Second shot leaves the cup on the ground")
	stage.offset = old_offset
	game.reset()
	expect(chain._lost[3] == INF and chain.cup(3).y == origin.y, "Replay restores the rain chain")


func _low_brace() -> void:
	game.reset()
	wait_until(2.1)
	shoot(Vector2(380, 838), "water")
	var guest = stage.cast[Cel.GUEST]
	var worker = stage.cast[Cel.PILOT]
	var anchor := Vector2(1008., 725.)
	var shield_gap := 0.
	var cap_gap := 0.
	var pitch := Vector2(INF, -INF)
	var clearance := INF
	var high := 0.
	var low := 0.
	var gap := 0.
	for n in 232:
		game._process(1./60.)
		if n == 72:
			shoot(Vector2(1092, 746), "metal")
		if n < 35:
			continue
		var hand: Vector2 = guest._bones[Cel.GLOVE].origin
		var wrist: Vector2 = worker._bones[Cel.GLOVE].origin
		high = maxf(high, wrist.distance_to(worker._bones[Cel.PROFILE] * Vector2(-14., -10.)))
		low = maxf(low, hand.distance_to(anchor))
		var palm: Transform2D = guest._bones[Cel.SHIELD]
		var brim: Transform2D = worker._bones[Cel.SILK]
		var crown: Transform2D = worker._bones[Cel.PROFILE]
		shield_gap = maxf(shield_gap, palm.origin.distance_to(
				guest._bones[Cel.BACK_SLEEVE] * Vector2(0., 30.)))
		cap_gap = maxf(cap_gap, wrist.distance_to(brim * Vector2(-14., -10.)))
		var tilt := crown.x.angle_to(brim.x)
		pitch = Vector2(minf(pitch.x, tilt), maxf(pitch.y, tilt))
		if n == 47:
			expect(guest.pick(palm * Vector2(1., -11.)) == "body", "Raised fingers take a hit")
			expect(worker.pick(brim * Vector2(20., -16.)) == "body", "Visor takes a hit")
		var chin: Vector2 = guest._bones[Cel.PROFILE] * Vector2(11., -7.)
		clearance = minf(clearance, stage.DINERS[0].x + 35. - chin.x)
		gap = maxf(gap, hand.distance_to(guest._bones[Cel.SLEEVE] * Vector2(0., 30.)))
	expect(shield_gap < .01 and clearance > 18., "Shield stays on the wrist and clear of the bowl")
	expect(cap_gap < .1 and pitch.y - pitch.x > .15, "Visor pivots under the planted glove")
	expect(low < .6, "Palm stays over the stool welt through a flinch and peek")
	expect(high < .1, "Opposite glove follows the cap through a second report")
	expect(gap < .01, "The sleeve meets the planted palm")
	expect(guest.pick(guest._bones[Cel.GLOVE] * Vector2(0., -3.)) == "body",
			"The hand curling over the seat can still take a hit")


func _frosted_glass() -> void:
	game.reset()
	var kitchen = stage.kitchen
	var point := Vector2(1261, 655)
	wait_until(.5)
	shoot(point, "glass")
	expect(kitchen._panel_crack != null and not kitchen._panel_gone, "First hit chips the glass")
	if kitchen._panel_crack:
		var bounded := true
		for v in kitchen._panel_crack._vertices:
			if not kitchen.PANEL.grow(.001).has_point(v):
				bounded = false
		expect(bounded, "Frosted glass splinters stop at the frame")
	expect(kitchen._chipped.is_empty(), "Glass protects the bottle behind it")
	wait_until(1.25)
	shoot(point, "glass")
	expect(kitchen._panel_gone and kitchen._panel_crack == null, "Second shot clears the panel")
	wait_until(2.)
	shoot(point, "glass")
	expect(kitchen._chipped.size() == 1, "Exposed shelf takes the next hit")
	wait_until(2.75)
	shoot(kitchen.FAN, "metal")
	expect(kitchen._cut < INF, "The visible fan still spins down")
	game.reset()
	expect(not kitchen._panel_gone and kitchen._panel_crack == null and kitchen._cut == INF,
			"Replay restores the vent and the panel")


func _ramen_spill() -> void:
	game.reset()
	var kitchen = stage.kitchen
	var red = kitchen._settings[0]
	var blue = kitchen._settings[3]
	wait_until(.24)
	var impact := Vector2(1055., 696.)
	shoot(impact, "pot")
	wait_until(.4)
	expect(red.visible and not blue.visible, "Broken rim leaves the other place settings alone")
	expect(kitchen.has_crockery_debris(impact) and not kitchen.has_crockery_debris(Vector2(1359., 742.)),
			"Only a broken bowl supplies its own burst")
	var started: float = red.started
	var age: float = red.age
	var apex: Vector3 = red.flight(3, age)
	expect(apex.y < 682., "A piece of the painted rim clears the bowl")
	game.pause(true)
	game._process(.2)
	expect(red.age == age and red.flight(3, red.age) == apex, "Pause arrests porcelain in flight")
	game.pause(false)
	wait_until(1.1)
	shoot(Vector2(1138., 591.), "lamp")
	wait_until(1.3)
	expect(red.started == started and red.age > 1., "Light change keeps the original spill time")
	for i in red.PIECES.size():
		var final: Vector3 = red.flight(i, red.SETTLED)
		expect(absf(final.y - (red.LEDGE - 1.3)) < .01 and final == red.flight(i, 5.),
				"Rebounded rim settles on the counter")
		expect(absf(sin(final.z)) < .001, "Rim lands flat")
	game.reset()
	expect(red.started == INF and not red.visible and not kitchen.has_crockery_debris(impact),
			"Fresh porcelain, no old splash")


func _lap_and_collar() -> void:
	# A bent spine should not take the sitter's belt down with the
	# shoulder. Test the actual extremes of service, rest and cover.
	for i in 3:
		var actor = stage.cast[Cel.GUEST + i]
		var facing := -1. if i == 2 else 1.
		var feet: Vector2 = stage.DINERS[i]
		var timing: Vector2 = stage.REACTION[i]
		var drift := 0.
		var tuck := INF
		var knee_gap := INF
		for n in 97:
			var age := n / 60.
			var duck := clampf((age - timing.x) / timing.y, 0., 1.)
			actor.pose(2.1 + age, feet, facing, 0., 0., -duck, -1., Color.WHITE)
			var pelvis: Vector2 = actor._bones[Cel.TAILS] * Vector2(0.,15.)
			tuck = minf(tuck, pelvis.y - actor._bones[Cel.PROFILE].origin.y)
			drift = maxf(drift, pelvis.distance_to(feet - Vector2(0.,38.8)))
			knee_gap = minf(knee_gap, absf(actor._bones[Cel.CALF].origin.x
					- actor._bones[Cel.BACK_CALF].origin.x))
		expect(drift < 1.3, "Belt anchored on cushion %d" % i)
		expect(tuck > 21., "Keep a readable spine during cover %d" % i)
		expect(knee_gap > 13., "Separate both knees at seat %d" % i)
	var clerk = stage.cast[Cel.CLERK]
	for t in [2.1, 5.37, 5.63, 6.86]:
		clerk.pose(t, stage.DINERS[1], 1., 0., 0., 0., -1., Color.WHITE)
		var wrist: Vector2 = clerk._bones[Cel.GLOVE].origin
		var nape: Vector2 = clerk._bones[Cel.PROFILE].origin
		if t < 3. or t > 6.:
			expect(wrist.distance_to(clerk._bones[Cel.CALF].origin) < 2.,
					"The unused hand rests on the knee")
		else:
			expect(wrist.distance_to(nape) < 10., "Thumb reaches the collar")
		expect(clerk.pick(wrist) == "body", "The visible wrist takes the hit")
	game.reset()


func _passengers() -> void:
	var rail = stage.rail
	var cab = rail.coaches[0]
	var people = cab.riders
	var head := Vector2(47., 31.) - Vector2(223., 0.)
	var strip := Vector2(47., 19.) - Vector2(223., 0.)
	for broken in [false, true]:
		game.reset()
		stage.offset = 2.4
		game.refresh()
		expect(people.hits.is_empty() and people.alarm == INF, "Fresh passengers")
		if broken:
			expect(rail.strike(cab.transform * strip) == "glass", "Break the tube first")
			game.refresh()
			expect(cab.extinguished.has(39), "Passenger loses their key light")
		var at: Vector2 = cab.transform * head
		expect(game.fire(at) == "body", "A clear or cracked window allows a hit at %s" % at)
		expect(people.hits.has(0) and people.alarm < INF, "Hit and alarm precede outcome")
		expect(game.result == "innocent", "Passenger is a civilian")
		expect(people.cracks.size() == (2 if broken else 1), "Each shot fractures near glass")
		var first: float = people.hits.get(0, INF)
		rail.present(2.44, Vector2.ZERO, false)
		expect(rail.strike(cab.transform * head) == "body", "A falling body remains hittable")
		expect(first == people.hits.get(0), "Repeat hit cannot replay the fall")
		rail.present(2.76, Vector2.ZERO, false)
		expect(not people._forms.has(0) and not people._forms.is_empty(), "Hit falls first")
		rail.startle(2.76)
		rail.present(3.13, Vector2.ZERO, false)
		expect(people._forms.is_empty(), "Others duck below the sill without restarting")
		expect(rail.strike(cab.transform * head) == "glass", "Covered passenger cannot be hit")
		rail.present(15.75, Vector2.ZERO, false)
		expect(people.alarm == INF and people.hits.is_empty(), "New passengers on return")
		expect(rail.strike(cab.transform * head) == "body", "Reverse travel mirrors the pick")


func _pickup() -> void:
	# Sample every frame of both place settings. A test at the top of
	# the lift alone misses a wrist separating from the chopsticks.
	game.reset()
	for who in [Cel.GUEST, Cel.PILOT]:
		var actor = stage.cast[who]
		var feet: Vector2 = stage.DINERS[who - Cel.GUEST]
		var worker: bool = who == Cel.PILOT
		var worst := 0.
		var released := 0.
		var air := 0
		var hand_gap := 0.
		var sign := -1. if worker else 1.
		var rim := feet + Vector2((28. if worker else 35.) * sign, -72.)
		for frame in 492:
			actor.pose(frame/60., feet, sign, 0., 0., 0., -1., Color.WHITE)
			var sticks: Transform2D = actor._bones[Cel.UTENSIL]
			var wrist: Vector2 = actor._bones[Cel.BACK_SLEEVE] * Vector2(0., 30.)
			var gap := wrist.distance_to(sticks * Vector2(0., -17.))
			var down := rim - Vector2(8. * sign * actor._size, 0.)
			if sticks.origin.distance_to(down) > .01:
				air += 1
				worst = maxf(worst, gap)
			else:
				released = maxf(released, gap)
			if not worker and frame >= 230 and frame <= 246:
				var finger: Vector2 = actor._bones[Cel.GLOVE] * Vector2(0., -11.)
				hand_gap = maxf(hand_gap, finger.distance_to(sticks.origin + Vector2(0., actor._noodle)))
		expect(air > 180 and worst < .01, "Moving chopsticks stay pinched for diner %d" % who)
		expect(released > 6., "Release only on the rim at seat %d" % who)
		if not worker:
			expect(hand_gap < 4., "Free palm follows the noodles on the way up")
	game.reset()
	var counter: ShaderMaterial = stage.kitchen._bar
	for t in [1., 2.1, 3.65, 4.2, 6.64]:
		wait_until(t)
		var hands: Vector3 = counter.get_shader_parameter("hands")
		var heights: Vector3 = counter.get_shader_parameter("heights")
		for i in 3:
			var actor = stage.cast[Cel.GUEST + i]
			var pinch: Vector2 = actor._bones[Cel.BACK_SLEEVE] * Vector2(0., 30.)
			expect(absf(hands[i] - pinch.x) < .01 and absf(heights[i] - maxf(0.,703.-pinch.y)) < .01,
					"The lacquer takes its shadow from the far hand at seat %d" % i)
	game.reset()
