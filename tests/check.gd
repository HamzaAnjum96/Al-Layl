extends SceneTree
## After import, run godot --headless --script tests/check.gd
const SKY := Vector2(810, 96)
const CABLE := Vector2(1253, 270)
const WHEEL := Vector2(393, 698)
const HOOD := Vector2(361, 648)
const CRATE := Vector2(1253, 433)
const IMPACT := {CABLE: "rope", WHEEL: "wheel", HOOD: "engine"}
var game
var parked: Vector2
var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	if not game.has_method("fire"):
		quit(1)
		return
	game.set_process(false)
	check(game.readying, "Opening briefing")
	game.start()
	parked = game.stage.car.position
	test_letter()
	test_motion()
	test_vehicle_preview()
	test_quay_poses()
	test_reaction()
	test_innocents()
	test_escape()
	test_exits()
	test_doorway()
	test_ammo()
	test_trap()
	test_props()
	test_art()
	test_light_occlusion()
	test_wet_quay()
	test_boat()
	test_missions()
	test_workshop()
	test_crossing()
	test_cutoff()
	test_impact()
	test_scene_lights()
	test_register()
	test_repeat_fire()
	test_rail_signal()
	test_reaction_hits()
	test_umbrella()
	game.sound.mute(true)
	game.queue_free()
	for frame in 6:
		await process_frame
	await create_timer(.38).timeout
	print("Simulation checks: %d passed, %d failed" % [checks - failures, failures])
	quit(int(failures > 0))


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func tick(frames: int) -> void:
	for i in frames:
		game._process(1. / 60.)


func shoot(point: Vector2, kind: String) -> void:
	var rounds: int = game.rounds
	var hit: String = game.fire(point)
	check(hit == kind, "Expected %s at %s, got '%s'" % [kind, point, hit])
	check(game.rounds == rounds - 1, "Spend one round at %s" % point)


func restart() -> void:
	game.reset()
	check(
		game.result == "" and game.rounds == 3 and game.cooldown == 0. and game.time == 0.,
		"Reload all rounds and clear the result"
	)
	check(
		(
			game.stage.crowd.panic < 0.
			and game.stage.crowd.injured == -1
			and game.stage.crowd.visible_letter
		),
		"Restore the exchange"
	)
	check(
		(
			not game.stage.crowd.escaped
			and not game.stage.crowd.riding
			and game.stage.crowd.actors[1].visible
		),
		"Buyer returns"
	)
	check(not game.stage.car.disabled and game.stage.car.position == parked, "Restore parked car")
	check(
		not game.stage.tackle.gate_blocked and not game.stage.tackle.falling,
		"Raise the cargo and clear the exit"
	)


func test_letter() -> void:
	var first: Vector2 = game.stage.crowd.letter
	tick(159)
	check(
		game.result == "" and game.rounds == 3 and game.stage.crowd.panic < 0.,
		"Watching does not alert anyone"
	)
	check(first.distance_to(game.stage.crowd.letter) > 35., "The courier approaches the buyer")
	var post = game.stage.crowd.post
	var thumb: Vector2 = post.transform * post._grips[0] * Vector2(1,-3)
	check(game.stage.sight(thumb) == "body", "The thumb is in front of the envelope")
	shoot(game.stage.crowd.letter, "paper")
	check(
		game.result == "paper" and game.won() and not game.stage.crowd.visible_letter,
		"Destroy the letter before the handoff"
	)
	tick(60)
	game.fire(WHEEL)
	check(
		game.result == "paper" and game.rounds == 2 and not game.stage.car.disabled,
		"Victory blocks further shots"
	)
	restart()
	shoot(SKY, "air")
	tick(112)
	check(game.stage.crowd.letter.distance_to(first) > 100., "The carrier runs with the letter")
	shoot(game.stage.crowd.letter, "paper")
	check(
		game.result == "paper" and game.stage.crowd.injured == -1,
		"The moving letter is still a safe target"
	)


func test_innocents() -> void:
	for i in 5:
		restart()
		var actor: Node2D = game.stage.crowd.actors[i]
		shoot(actor.position - Vector2(0, 116) * actor.scale, "body")
		check(
			game.result == "innocent" and not game.won() and game.stage.crowd.injured == i,
			"Protect person %d" % i
		)


func test_escape() -> void:
	restart()
	shoot(SKY, "air")
	check(
		game.stage.crowd.panic >= 0. and game.rounds == 2 and game.result == "",
		"One miss starts a chase"
	)
	tick(130)
	check(
		game.stage.crowd.exit == "gate" and game.stage.crowd.actors[1].position.x > 1000.,
		"Buyer runs towards the gate"
	)
	tick(180)
	check(
		game.result == "escaped" and not game.won() and game.stage.crowd.past_gate,
		"Open gate commits the escape before the scarf clears"
	)
	restart()
	shoot(CABLE, "rope")
	check(
		game.stage.tackle.falling and not game.stage.tackle.gate_blocked,
		"The crate starts above the gate"
	)
	tick(45)
	check(game.stage.tackle.gate_blocked and not game.stage.tackle.falling, "The crate lands")
	check(
		game.stage.crowd.exit == "car" and game.result == "",
		"Blocked gate diverts the courier to the car"
	)
	tick(150)
	check(game.stage.crowd.riding and game.stage.car.position.x < parked.x, "Courier drives away")
	tick(180)
	check(
		game.result == "escaped" and not game.won() and game.stage.crowd.escaped,
		"An intact car allows escape"
	)
	var car = game.stage.car
	check((car.transform * Vector2(355, -36)).x < 0., "Entire rear bumper leaves the frame")
	check((car.transform * Vector2(486, 18)).x < 0., "The sedan shadow follows it off screen")


# Follow roots in stage space. Turning, sitting, and running move the joints
# within the costume, never the foot line or the size of the whole rig.
func follow_lanes(stage, actors: Array, seconds: float, hz: int, route: String) -> void:
	var sizes: Array[Vector2] = []
	for actor in actors:
		sizes.append(actor.scale)
	var change := ""
	for frame in roundi(seconds * hz):
		stage.advance(1. / hz)
		for i in actors.size():
			var actor = actors[i]
			if not actor.visible:
				continue
			if (
				not is_equal_approx(actor.position.y, actor.spawn.y)
				or not actor.scale.is_equal_approx(sizes[i])
				or not actor.rig.scale.is_equal_approx(Vector2.ONE)
				or actor.modulate.a != 1.
			):
				if change.is_empty():
					change = "%s at frame %d" % [actor.role, frame]
	check(change.is_empty(), "%s stays on one plane at %d Hz %s" % [route, hz, change])


# Test the actual remnant of the animated scarf, including its second tail.
# Checking the root alone misses an early hide by most of a body length.
func scarf_cleared(actor, jamb: float) -> bool:
	var rig = actor.rig
	var placement: Transform2D = actor.transform * rig.transform
	for ribbon in [rig._silk, rig._under, rig._welt]:
		for tip in ribbon:
			if (placement * tip).x < jamb:
				return false
	return true


func test_doorway() -> void:
	var stage = game.stage
	var crowd = stage.crowd
	var car = stage.car
	var actor = crowd._sender
	var rig = actor.rig
	# Negative samples catch the same movement reversed after a puncture.
	for sample in [.20, .50, .80, 1., -.80, -.50, -.20]:
		stage.start()
		stage.shoot(CABLE)
		for frame in 120:
			stage.advance(1. / 30.)
			if crowd.board >= (1. if sample < 0. else sample):
				break
		if sample < 0.:
			stage.shoot(car.transform * car.AXLES[0])
			for frame in 30:
				stage.advance(1. / 30.)
				if crowd.board <= -sample:
					break
		var label := "Doorway at %.2f" % sample
		check(absf(crowd.board - absf(sample)) < .05, label + " reached")
		var neck: int = rig._coat + 2
		var head: Vector2 = rig._bone[neck] * Vector2(0, -6)
		var at: Vector2 = actor.transform * (head * Vector2(rig._facing, 1.))
		check(stage.sight(at) == "body" and stage.shoot(at) == "body", label + " visible hit")
		var start_y: float = rig._bone[neck].origin.y
		var rise := 0.
		for frame in 18:
			stage.advance(1. / 30.)
			rise = maxf(rise, start_y - rig._bone[neck].origin.y)
		check(rise < 1., label + " falls without rising through the roof")
		check(actor.action == ("down" if absf(sample) < .3 else "slump"), label + " posture")
		check((crowd._drop_age >= 0.) == (sample < 1.), label + " drops only an unstowed letter")


func test_exits() -> void:
	var stage = game.stage
	var crowd = stage.crowd
	var car = stage.car
	var courier = crowd.actors[0]
	var buyer = crowd.actors[1]
	var jamb: float = crowd.gate.position.x + crowd.jamb_offset
	stage.start()
	# The side glass is transparent, the metalwork is not.
	var center: Vector2 = car.transform * Vector2(169, -103)
	buyer.position.x = center.x
	check(buyer.hit(center) and buyer.position.y < car.position.y, "Buyer behind parked car")
	var door_metal: Vector2 = car.transform * Vector2(169, -63)
	check(buyer.hit(door_metal) and stage.sight(door_metal) == "", "Solid door hides the buyer")
	check(stage.sight(center) == "body" and stage.shoot(center) == "body", "Shoot through glass")
	check(crowd.injured == 1 and car._shattered[1] != Vector2.INF, "Hit buyer and glass together")

	# With a later alarm, the buyer holds the seal. Check the same door
	# and window fit the second costume on its own fixed ground line.
	stage.start()
	follow_lanes(stage, crowd.actors, 8., 60, "Handoff before boarding")
	stage.shoot(CABLE)
	follow_lanes(stage, crowd.actors, 4.7, 60, "Buyer boards through the far door")
	var passenger: Vector2 = car.transform * Vector2(169, -103)
	check(
		crowd.riding and crowd.carrier == "buyer" and buyer.hit(passenger),
		"The buyer also rides behind the glass"
	)

	var seated_x: float = buyer.position.x - car.position.x
	check(stage.shoot(passenger) == "body", "Passenger is exposed through the window")
	follow_lanes(stage, crowd.actors, .6, 60, "Collapse into seat")
	check(crowd.injured == 1 and buyer.action == "slump", "No standing inside the car")
	check(is_equal_approx(buyer.position.x - car.position.x, seated_x), "Passenger stays in the seat as the car slows")

	for hz in [30, 60, 120]:
		stage.start()
		follow_lanes(stage, crowd.actors, 18.33, hz, "Approach and departure")
		check(
			crowd.letter.x > jamb and crowd.target(crowd.letter) != crowd.actors.size(),
			"Stone covers the letter"
		)
		check(crowd.target(buyer.position - Vector2(0, 57)) == 1, "Buyer still visible in arch")
		check(
			crowd.outdoors(buyer) == 0. and crowd.post.scale.is_equal_approx(Vector2.ONE),
			"Arch shades the carrier and preserves the letter size"
		)
		check(crowd.post.modulate.a == 1., "Letter remains opaque until occluded")
		follow_lanes(stage, crowd.actors, 3., hz, "Last steps past the pillar")
		var back_foot := minf(buyer.rig.sole(0).x, buyer.rig.sole(1).x)
		check(
			not buyer.visible and buyer.position.x + back_foot * buyer.scale.x > jamb,
			"Both feet clear the jamb before hiding the buyer"
		)

		stage.start()
		stage.shoot(SKY)
		follow_lanes(stage, crowd.actors, 6., hz, "Alarm before the handoff")
		check(
			crowd.escaped and not courier.visible and scarf_cleared(courier, jamb),
			"The courier and scarf pass fully behind the pillar"
		)
		stage.start()
		follow_lanes(stage, crowd.actors, 8., hz, "Watch the exchange")
		stage.shoot(SKY)
		follow_lanes(stage, crowd.actors, 5., hz, "Alarm after the handoff")
		check(crowd.escaped and not buyer.visible, "The buyer takes the open gate")

		stage.start()
		stage.shoot(CABLE)
		follow_lanes(stage, crowd.actors, .8, hz, "Approach a blocked gate")
		stage.shoot(WHEEL)
		follow_lanes(stage, crowd.actors, 1., hz, "Trap before boarding")
		check(crowd.exit == "trapped" and crowd.board == 0., "Cannot enter a disabled car")

		stage.start()
		stage.shoot(CABLE)
		follow_lanes(stage, crowd.actors, 2.26, hz, "Panic and boarding")
		var panel: Vector2 = car.transform * Vector2(178, -55)
		check(car._cab.visible and crowd.board > 0., "Far door lights the cabin")
		check(
			crowd.target(panel) == -1 and stage.sight(panel) == "" and stage.shoot(panel) == "metal",
			"Visible door shields the carrier throughout boarding"
		)
		stage.shoot(WHEEL)
		follow_lanes(stage, crowd.actors, 1., hz, "Step back out")
		check(
			not car._cab.visible and crowd.board == 0. and not crowd.riding,
			"Stop engine mid-entry"
		)
		check(crowd.post.visible and courier.visible, "Carrier steps back out with letter")

		stage.start()
		stage.shoot(CABLE)
		follow_lanes(stage, crowd.actors, 3., hz, "Drive away")
		var window: Vector2 = car.transform * Vector2(169, -103)
		check(crowd.riding and courier.visible and courier.hit(window), "Same actor behind glass")
		check(
			crowd.target(window) == 0 and stage.sight(window) == "body",
			"Window exposes the passenger"
		)
		var seat: float = courier.position.x - car.position.x
		follow_lanes(stage, crowd.actors, .32, hz, "Travel with the sedan")
		check(
			is_equal_approx(courier.position.x - car.position.x, seat) and car.position.x < parked.x,
			"The passenger travels with the car"
		)
		stage.shoot(car.position + WHEEL - parked)
		follow_lanes(stage, crowd.actors, 1., hz, "Climb out of the stopped car")
		check(
			(
				car.disabled and not crowd.riding and crowd.board == 0.
				and courier.visible and crowd.post.visible
			),
			"Stop during the drive and recover the same carrier"
		)


func test_ammo() -> void:
	restart()
	shoot(SKY, "air")
	game.pause(true)
	tick(60)
	check(game.time == 0. and game.stage.crowd.panic == 0., "Pausing freezes the chase")
	game.pause(false)
	tick(36)
	game.fire(CABLE)
	check(game.rounds == 2 and not game.stage.tackle.falling, "Cooldown rejects an early shot")
	tick(2)
	shoot(CRATE, "wood")
	tick(39)
	check(
		game.result == "" and not game.stage.tackle.gate_blocked,
		"Piercing wood leaves the cable intact"
	)
	shoot(SKY, "air")
	tick(90)
	check(
		game.rounds == 0 and game.result == "empty" and not game.won(),
		"Three wasted shots end the mission"
	)
	game.fire(game.stage.crowd.letter)
	check(game.result == "empty" and game.stage.crowd.visible_letter, "No fourth shot")


func test_trap() -> void:
	for pair in [[CABLE, WHEEL], [WHEEL, CABLE], [CABLE, HOOD], [HOOD, CABLE]]:
		restart()
		shoot(pair[0], IMPACT[pair[0]])
		tick(42)
		check(game.result == "", "One blocked route is insufficient")
		shoot(pair[1], IMPACT[pair[1]])
		tick(42)
		check(
			game.stage.car.disabled and game.stage.tackle.gate_blocked, "Both escape routes blocked"
		)
		check(
			game.result == "trapped" and game.won() and game.stage.crowd.injured == -1,
			"Trap buyer via %s then %s" % pair
		)
	# A falling crate needs time to land even if the last round cut the cable.
	restart()
	shoot(SKY, "air")
	tick(42)
	shoot(WHEEL, "wheel")
	tick(42)
	shoot(CABLE, "rope")
	tick(80)
	check(game.rounds == 0 and game.result == "trapped", "Last-round trap wins before ammo loss")
	restart()
	shoot(CABLE, "rope")
	tick(180)
	check(game.stage.crowd.riding and game.stage.car.position.x < parked.x, "Car is moving")
	shoot(game.stage.car.position + WHEEL - parked, "wheel")
	tick(42)
	check(
		game.result == "trapped" and not game.stage.crowd.riding, "Stop the car during the escape"
	)


func test_props() -> void:
	restart()
	shoot(Vector2(1520, 354), "glass")
	check(game.stage.tackle.broken_windows.has(0), "Window breaks")
	var lights = game.stage.tackle.light_layer
	check(
		not lights.get_node("LeftPaneLight").visible and lights.get_node("RightPaneLight").visible,
		"Only broken window loses its projection"
	)
	tick(42)
	shoot(Vector2(87, 631), "pot")
	check(game.stage.tackle.jars[0].broken, "Jar shatters")
	restart()
	check(
		game.stage.tackle.broken_windows.is_empty() and not game.stage.tackle.jars[0].broken,
		"Repair the waterfront"
	)
	shoot(Vector2(916, 315), "fruit")
	tick(42)
	var lacquer: ShaderMaterial = game.stage.car._paintwork.material
	check(lacquer.get_shader_parameter("pier").y > 0., "Pier lantern reflects on sedan")
	shoot(Vector2(127, 329), "lamp")
	check(
		game.stage.tackle.loads[4].smashed and game.stage.tackle.loads[1].smashed,
		"Basket and lantern break independently"
	)
	var fireflies = game.stage.get_node("Fireflies")
	var swarm = fireflies.swarms[0]
	check(not lights.get_node("PierLightPool").visible, "Broken lantern stops lighting the paving")
	tick(20)
	check(lacquer.get_shader_parameter("pier").y == 0., "Damaged lantern loses its reflection")
	check(swarm.displacement(game.stage.clock).length() > 35., "Nearby impact scatters the insects")
	check(
		swarm.dark < INF and fireflies.swarms[1].dark == INF,
		"Only the damaged lamp loses its swarm"
	)
	restart()
	check(
		lights.get_node("PierLightPool").visible and lights.get_node("LeftPaneLight").visible,
		"Restore projections"
	)
	check(
		fireflies.swarms[0].dark == INF and fireflies.swarms[0].push.is_zero_approx(),
		"Reset fireflies"
	)
	shoot(Vector2(451, 611), "glass")
	check(not game.stage.car.disabled, "Broken car glass leaves the engine running")
	tick(42)
	shoot(Vector2(916, 221), "rope")
	tick(50)
	check(
		(
			game.stage.tackle.loads[4].rest
			and game.stage.tackle.loads[4].smashed
			and not game.stage.tackle.gate_blocked
		),
		"Basket falls clear of the gate"
	)


func test_boat() -> void:
	restart()
	var boat = game.stage.harbor
	var dhow = boat.dhow
	for i in 2:
		if i == 1:
			shoot(SKY, "air")
			tick(60)
		var duck: float = dhow._duck(i)
		var head: Vector2 = dhow.transform * dhow._station(i) * dhow._head(i,dhow._torso(i,duck),duck) * Vector2(0,-4)
		check(game.stage.sight(head) == "body", "Deckhand visible in scope")
		shoot(head, "body")
		check(game.result == "innocent" and dhow.injured == i, "Hit the deckhand before failure")
		tick(39)
		check(dhow._fall(i) > .99, "Deckhand falls on deck")
		restart()
		check(dhow.injured == -1, "Restore the crew")
	shoot(boat.dhow.position + Vector2(300, 412), "boat")
	check(boat.sail_holes.size() == 1 and boat.holes.is_empty(), "Hit the cloth")
	tick(42)
	shoot(boat.dhow.position + Vector2(343, 505), "boat")
	check(boat.holes.size() == 1 and boat.cuts.is_empty(), "Hit the hull")
	restart()
	shoot(boat.dhow.position + Vector2(422, 382.5), "sail")
	tick(60)
	check(boat.cuts.size() == 1 and boat.slump > .99, "Cut the stay and lower the sail")
	restart()
	check(
		(
			boat.cuts.is_empty()
			and boat.holes.is_empty()
			and boat.sail_holes.is_empty()
			and boat.slump == 0.
		),
		"Repair the boat"
	)


func test_missions() -> void:
	restart()
	tick(260)
	check(
		game.stage.crowd.phase == "exchange" and game.stage.crowd.carrier == "courier",
		"Approach and offer"
	)
	tick(203)
	check(
		game.stage.crowd.carrier == "buyer" and game.session.facts.passed,
		"Pass the packet before any shot"
	)
	tick(710)
	check(game.result == "escaped" and game.rounds == 3, "Uninterrupted exchange has consequences")
	restart()
	shoot(Vector2(916, 221), "rope")
	tick(155)
	check(game.stage.crowd.interrupted, "Carrier slips and drops evidence")
	check(game.session.facts.get("dropped", false), "Floor pickup signals a real drop")
	shoot(game.stage.crowd.letter, "paper")
	check(game.won() and game.result == "spill", "Shoot the spilled letter")
	for mission in game.catalog:
		check(mission.validate().is_empty(), mission.title + " authoring validation")
	var custom = game.contract.duplicate(true)
	custom.rounds = 1
	custom.deadline = .5
	custom.id = "rehearsal"
	game.load_contract(custom, false)
	tick(35)
	check(game.rounds == 1 and game.result == "timeout", "Designer can change the clock")
	check(game.catalog[0].rounds == 3 and game.catalog[0].deadline > 10, "Template untouched")
	game.command("next")
	check(game.contract.id == "crossing" and game.readying, "Next opens The Crossing")
	tick(144)
	check(game.stage.clock == 0. and game.session.elapsed == 0., "Ambient clock is independent")
	var ids := ["last_ferry", "crossing", "new_york", "tokyo"]
	check(game.catalog.size() == ids.size(), "Four missions in the ledger")
	for i in mini(game.catalog.size(), ids.size()):
		var mission = game.catalog[i]
		check(mission.id == ids[i] and mission.solution_count() == 3, ids[i] + " has three routes")
	game.command("prev")
	check(game.contract == game.catalog[0] and game.readying, "Previous returns to the quay")
	var rehearsal = game.catalog[0].duplicate(true)
	rehearsal.id = "skip_rehearsal"
	rehearsal.skip_to = 6.5
	game.load_contract(rehearsal, false)
	check(game.can_skip(), "An authored opening can be skipped")
	game.command("skip")
	check(
		is_equal_approx(game.session.elapsed, rehearsal.skip_to) and not game.can_skip()
		and game.rounds == 3 and not game.session.facts.has("passed"),
		"Skip leaves a live handoff window"
	)
	tick(60)
	check(game.session.facts.get("passed", false), "Transfer continues after skipping")
	game.reset()
	shoot(SKY, "air")
	game.command("skip")
	check(game.session.elapsed == 0. and not game.can_skip(), "Firing locks out skip")


func test_workshop() -> void:
	var source = game.catalog[0]
	var copy = source.duplicate(true)
	copy.endings[0].id = ""
	check(
		not copy.validate().is_empty() and source.endings[0].id == "innocent",
		"Copies have independent rules"
	)
	copy.stage = load("res://src/props/pot.tscn")
	copy.endings[0].id = "innocent"
	check(not copy.validate().is_empty(), "Reject an individual prop as a level")
	copy.stage = source.stage
	copy.endings[0].excludes = copy.endings[0].requires
	check(not copy.validate().is_empty(), "Reject contradictory outcomes")
	game.load_contract(source, false)
	game.stage.tackle.loads[0].hide()
	shoot(CABLE, "stone")
	check(not game.stage.tackle.falling, "Hidden winch is not targetable")
	game.stage.tackle.loads[0].show()
	restart()
	tick(463)
	shoot(game.stage.tackle.loads[2].at, "lamp")
	tick(50)
	check(
		game.stage.crowd.target(game.stage.tackle.loads[3].at) >= 0, "Running porter obstructs shot"
	)
	shoot(game.stage.tackle.loads[3].at, "body")
	check(
		game.result == "innocent" and not game.stage.tackle.loads[3].smashed,
		"Foreground takes precedence"
	)
	var rule = game.session.outcome
	tick(220)
	check(game.session.outcome == rule, "Aftermath cannot overwrite a terminal result")
	for order in [[2, 3], [3, 2]]:
		restart()
		tick(460)
		for i in order:
			shoot(game.stage.tackle.loads[i].at, "lamp")
			tick(85)
		check(
			game.result == "" and not game.impact.active and game.session.shots.size() == 2,
			"Extinguishing the lamps does not complete the ferry contract"
		)
		check(game.stage.tackle.power == Vector2.ZERO, "Both pools of light are gone")
		check(
			game.stage.crowd.visible_letter and game.stage.crowd.injured == -1,
			"Protect the exchange"
		)
	restart()
	tick(460)
	shoot(Vector2(1019, 380), "rope")
	tick(65)
	shoot(Vector2(1457, 515), "rope")
	tick(75)
	check(
		game.stage.tackle.market_lamp.cut and game.stage.tackle.gate_lamp.cut
		and game.stage.tackle.power == Vector2.ZERO and game.result == "",
		"Both chains release their lanterns without ending the round"
	)


func test_motion() -> void:
	# Project through the same hand joint that draws the glove, including
	# the turn from the handoff to the arch and the first alarm reaction.
	var cast = load("res://src/actors/company.tscn").instantiate()
	var car = load("res://src/motor.gd").new()
	root.add_child(cast)
	root.add_child(car)
	for hz in [30, 60, 120]:
		for alarm in [false, true]:
			cast.reset()
			car.reset()
			car.position = parked
			var previous := {}
			var shortest := 1.
			var gap := 0.
			var peak := 0.
			for i in int(hz * (10. if alarm else 12.)):
				if alarm and i == int(7.65 * hz):
					cast.alarm(Vector2(990., 350.))
				cast.update_scene(1. / hz, float(i) / hz, false, car)
				for actor in cast.actors:
					if not actor.visible:
						continue
					# Check every pose between keys, especially the instant a
					# forearm passes in front of the body while turning.
					for slot in actor.rig._count:
						shortest = minf(shortest, actor.rig._bone[slot].y.length())
					var hand: Vector2 = cast.to_local(actor.rig.to_global(actor.rig.hand))
					gap = maxf(gap, hand.distance_to(actor.hand_point()))
					if previous.has(actor):
						peak = maxf(peak, hand.distance_to(previous[actor]) * hz)
					previous[actor] = hand
			check(shortest > .30, "No collapsed limb during pivots at %d Hz" % hz)
			check(gap < .01, "Hand sockets stay registered at %d Hz" % hz)
			check(peak < (1200. if alarm else 600.), "Continuous wrist motion at %d Hz" % hz)
	cast.queue_free()
	car.queue_free()


func test_vehicle_preview() -> void:
	# The exporter can instantiate a tool scene off-tree. A static hit mask
	# survived the preview and left the vehicle assets live at editor exit.
	var car = load("res://src/vehicle/saloon.tscn").instantiate()
	var mask := weakref(car._opaque) as WeakRef
	car.reset()
	check(car._opaque == mask.get_ref() and car.covers(Vector2(170, -43)), "Car reuses its opaque mask on reset")
	car.free()
	check(mask.get_ref() == null, "Closing a vehicle preview releases its collision mask")


func test_quay_poses() -> void:
	var cast = load("res://src/actors/company.tscn").instantiate()
	var car = load("res://src/motor.gd").new()
	root.add_child(cast)
	root.add_child(car)
	car.reset()
	car.position = parked
	var courier = cast._sender
	for hz in [30, 60, 120]:
		var dt: float = 1. / hz
		# The quay and the rooftop use the same rig at different speeds.
		for rate in [1.74, 2.2]:
			cast.reset()
			courier.pose("duck", 1.)
			var rig = courier.rig
			var neck: int = rig._coat + 2
			var start: Vector2 = rig._bone[neck].origin
			var highest := start.y
			var exposed := true
			for frame in range(1, hz):
				courier.begin_step(dt, frame * dt)
				courier.pose("down", minf(1., frame * dt * rate))
				highest = minf(highest, rig._bone[neck].origin.y)
				var chest: Vector2 = rig._bone[rig._coat + 1] * Vector2(0, -33)
				exposed = exposed and courier.hit(courier.transform * chest)
			check(highest >= start.y - 1., "Fall from the crouch without standing at %d Hz" % hz)
			check(rig._bone[neck].origin.y > -27., "The shoulder lands on the ground")
			check(exposed, "The moving coat stays in the hit mask throughout the fall")

	cast.reset()
	var guard = cast._watch
	var staff = cast.staff
	var plant: Vector2 = staff.position
	var off_line := 0.
	var airborne := false
	var sliding := 0.
	for frame in range(1, 630):
		cast.update_scene(1. / 60., frame / 60., false, car)
		var hand: Vector2 = staff.transform.affine_inverse() * guard.hand_point()
		off_line = maxf(off_line, absf(hand.x))
		if is_equal_approx(staff.position.y, staff.floor_y):
			if plant == Vector2.INF:
				plant = staff.position
			sliding = maxf(sliding, absf(staff.position.x - plant.x))
		else:
			plant = Vector2.INF
			if frame > 540 and staff.position.y < staff.floor_y - 6.:
				airborne = true
				break
	check(airborne and sliding < .02, "Staff stays planted until the guard lifts it")
	check(off_line < .01, "Staff stays inside the moving grip")
	var floor_y: float = staff.floor_y
	check(cast.spear_at(staff.transform * staff.TIP), "Hit the raised spear by its tip")
	for frame in 35:
		cast.update_scene(1. / 60., cast.clock + 1. / 60., false, car)
	check(absf(staff.position.y - floor_y) < .01, "Released spear lands on the original plane")

	cast.reset()
	for frame in 360:
		cast.update_scene(1. / 60., frame / 60., false, car)
	cast.alarm(SKY)
	for frame in 30:
		cast.update_scene(1. / 60., 6. + frame / 60., false, car)
	var stance = courier.rig._stance
	check(stance.hand_shape == stance.PINCH and stance.rear_shape == stance.OPEN,
		"Only the free hand opens in alarm")
	check(cast.letter.distance_to(courier.hand_point(19.)) < .1,
		"Draw the envelope in without losing the grip")
	car.disabled = true
	for frame in 60:
		cast.update_scene(1. / 60., 6.5 + frame / 60., true, car)
	check(courier.action == "duck" and courier.rig._stance.kneel > .98,
		"Trapped carrier takes cover after dropping the envelope")
	cast.queue_free()
	car.queue_free()


func test_reaction() -> void:
	restart()
	var crowd = game.stage.crowd
	var post = crowd.post
	check(not post.visible and game.stage.sight(crowd.letter) != "paper", "Seal is concealed")
	tick(129)
	check(post.visible and post.scale.x < 1., "Envelope turns out of the sash")
	var tip: Vector2 = post.transform * Vector2(-17, 11)
	check(game.stage.sight(tip) == "paper" and crowd.panic < 0., "Aiming never starts chase")
	shoot(tip, "paper")
	restart()
	shoot(Vector2(916, 221), "rope")
	check(game.stage.pending, "Wait for falling oranges")
	tick(155)
	check(crowd.loose and not game.stage.pending, "Loose envelope after spill")
	var floor_point: Vector2 = crowd.letter
	tick(40)
	check(crowd.letter.is_equal_approx(floor_point), "Letter stays on pavement until pickup")
	tick(17)
	check(
		not crowd.loose and crowd.letter.distance_to(crowd.actors[0].hand_point(19.)) < .1,
		"Grip the envelope before lifting"
	)
	tick(30)
	shoot(crowd.letter, "paper")
	check(game.result == "paper", "Recovering the envelope closes the spill solution")
	restart()
	tick(1125)
	shoot(CABLE, "rope")
	check(game.result == "escaped", "A late hoist cut cannot reverse a completed crossing")


func test_crossing() -> void:
	game.load_contract(load("res://missions/crossing.tres"))
	var stage = game.stage
	tick(254)
	check(stage.clock == 0. and stage.exposure_fraction() == 0., "Watchlights wait for launch")
	game.start()
	tick(186)
	check(stage.left.locked and stage.exposure_fraction() > 0., "First beam catches the courier")
	tick(72)
	check(game.result == "spotted", "Active beam catches an unprotected courier")
	game.reset()
	check(
		stage.sight(stage.runner.position - Vector2(0, 110)) == "body", "Sight warns on the courier"
	)
	shoot(stage.runner.position - Vector2(0, 110), "body")
	check(game.result == "injured", "Protect the runner")
	game.reset()
	tick(182)
	shoot(stage.left.position, "lamp")
	tick(80)
	check(stage.exposure_fraction() == 0., "Cut light releases the courier")
	shoot(stage.right.position, "lamp")
	tick(290)
	check(game.result == "safe", "Crossing through broken lights")
	game.reset()
	for lamp in stage.lamps:
		check(not lamp.off and not lamp.broken and not lamp.fallen, "Fresh guard and lens")
		check(stage.sight(lamp.position) == "lens", "Live lens is a distinct target")
		check(stage.sight(lamp.operator_at) == "operator", "Aiming at a guard is permitted")
		var knot: Vector2 = lamp.position + lamp._guard.scale * (lamp._guard._head * Vector2(-18,2))
		check(stage.sight(knot) == "operator", "Trailing head wrap follows the guard")
		check(stage.sight(lamp.position-Vector2(0,83)) == "", "No invisible suspension cable")
	tick(187)
	var guard: Vector2 = stage.left.operator_at
	shoot(guard, "operator")
	check(stage.left.fallen and not stage.left.broken, "The guard can fall with the lens intact")
	check(not stage.left.locked and not stage.right.off, "Only the first lock releases")
	tick(62)
	check(stage.sight(guard) == "" and stage.sight(stage.left.position) == "lens",
		"An empty post has no hidden body target")
	check(stage.exposure_fraction() == 0., "An unmanned lamp cannot report the courier")
	shoot(stage.right.operator_at, "operator")
	tick(350)
	check(game.result == "watch" and not stage.right.broken, "Clear both guards")
	game.reset()
	var hand: Vector2 = stage.right._guard._hand
	shoot(stage.right.position, "lamp")
	check(hand.is_equal_approx(stage.right._guard._hand), "The guard reacts after the impact")
	tick(48)
	check(hand.distance_to(stage.right._guard._hand) > 18., "The guard raises an arm to shield his face")
	check(stage.right.broken and not stage.right.fallen, "The operator survives a broken lens")
	check(stage.sight(stage.right.operator_at) == "operator", "A startled guard is still present")
	shoot(stage.left.operator_at, "operator")
	tick(432)
	check(game.result == "watch", "A mixed solution records the casualty")
	game.reset()
	shoot(stage.left.position + Vector2(-78, 60), "stone")
	check(not stage.left.off and stage.left._support.marks.size() == 1, "Parapet catches a miss")
	game.reset()
	check(stage.left._support.marks.is_empty(), "Restore tower masonry on retry")
	tick(143)
	shoot(Vector2(826, 642), "pot")
	check(stage.right.diverted > 0. and stage.left.diverted == 0., "A jar draws only one guard")
	tick(190)
	check(game.result == "spotted", "One noise cannot blind both guards")
	game.reset()
	shoot(stage.left.position, "lamp")
	tick(146)
	shoot(Vector2(826, 642), "pot")
	tick(219)
	check(game.result == "spotted", "A sentry sees the courier in a settled diverted beam")
	game.reset()
	tick(155)
	shoot(Vector2(225, 634), "pot")
	check(stage.left.diverted > 0. and stage.right.diverted == 0., "Only nearby guards listen")
	tick(192)
	shoot(Vector2(826, 642), "pot")
	tick(204)
	check(
		not stage.left.off and not stage.right.off and game.result == "ghost", "Divert both beams"
	)
	check(game.solutions.size() == 3, "Discover all three rooftop paths")
	test_watchmen(stage)
	for hz in [30, 60, 120]:
		stage.start()
		stage.shoot(stage.left.position)
		stage.shoot(stage.right.position)
		follow_lanes(stage, [stage.runner], 8., hz, "Rooftop sprint through the arch")
		var jamb: float = stage.get_node("Arch").position.x + stage.right_jamb
		check(
			not stage.runner.visible and scarf_cleared(stage.runner, jamb),
			"The whole scarf clears the rooftop arch"
		)


func test_watchmen(stage) -> void:
	stage.start()
	for lamp in stage.lamps:
		var guard = lamp._guard
		for sweep in [-350., -160., 0., 160., 350.]:
			lamp.aim = sweep
			lamp._refresh_art()
			var rod: Vector2 = lamp._handle()
			var contact := Geometry2D.get_closest_point_to_segment(guard._grip, Vector2(-22, 5), rod)
			check(guard._grip.distance_to(contact) < .01 and guard._hand.distance_to(rod) < .01,
				"Both hands stay on the moving lever")
	var west = stage.left
	var man = west._guard
	for hz in [30, 60, 120]:
		var dt: float = 1. / hz
		stage.start()
		var previous: Vector2 = man._hand
		var chip: Vector2 = west.position + Vector2(-78, 60)
		check(stage.shoot(chip) == "stone", "Parapet chip starts a flinch")
		var fastest := 0.
		for frame in int(hz * .7):
			stage.advance(dt)
			if frame == int(hz * .1):
				var remaining: float = west._recoil
				stage.shoot(west.position + Vector2(0, 28))
				check(remaining > 0. and west._recoil == remaining, "Do not replay a flinch")
			fastest = maxf(fastest, previous.distance_to(man._hand) * hz)
			previous = man._hand
		check(fastest < 710., "No wrist pop after a stone or metal impact at %d Hz" % hz)
		check(man._hand.distance_to(west._handle()) < .01, "Regrip the live control")
		stage.shoot(west.position)
		for frame in int(hz * .8):
			stage.advance(dt)
		var tip: Vector2 = man._hand + Vector2(1, -10).rotated(-.42)
		check(stage.sight(west.position + tip * man.scale) == "operator", "Pick the raised fingers")
		stage.shoot(chip)
		previous = man._hand
		stage.advance(dt)
		check(previous.distance_to(man._hand) < 4. and man._dark == 1.,
			"The hand stays raised after the lens is gone")

		# A flinch in the middle of a stride cannot produce a second
		# splash on the supporting side when the courier starts up again.
		stage.start()
		stage.shoot(west.position)
		stage.shoot(stage.right.position)
		var rain = stage.get_node("Rain")
		var foot := -1
		var count := 0
		var grounded := true
		for frame in int(hz * 3.4):
			if frame == int(hz * 1.8):
				stage.shoot(Vector2(825, 116))
			var mark: Vector3 = rain._heel
			stage.advance(dt)
			if mark == rain._heel:
				continue
			count += 1
			grounded = grounded and foot != rain._last_foot and rain._heel.y == stage.runner.position.y
			foot = rain._last_foot
		check(grounded and count >= 5, "Wet prints follow alternating landings at %d Hz" % hz)


func test_cutoff() -> void:
	var contract = game.catalog[0].duplicate(true)
	contract.deadline = .79
	contract.id = "deadline"
	game.load_contract(contract, false)
	check(game.limit == contract.deadline, "Use shorter authored deadline")
	shoot(WHEEL, "wheel")
	tick(42)
	shoot(CABLE, "rope")
	tick(8)
	check(game.result == "" and game.stage.pending, "Committed shot still falling at deadline")
	tick(35)
	check(game.result == "trapped", "Last legal action receives full credit")
	var trial = game.RoundSession.new(contract)
	trial.advance(.8, true)
	check(not trial.ready_to_fire(), "No extra shot while waiting on physics")
	trial.advance(2., true)
	check(trial.outcome.id == "timeout", "A stuck prop cannot stop the clock forever")


# Silhouettes matter at both ends of the zoom dial. A wardrobe rebuild
# must also update the bit mask used for shots on Android.
func test_art() -> void:
	var source := Image.new()
	var png := FileAccess.get_file_as_bytes("res://src/rig/wardrobe.png")
	check(source.load_png_from_buffer(png) == OK, "Load the wardrobe atlas")
	var mask := BitMap.new()
	mask.create_from_image_alpha(source, .2)
	var packed := preload("res://src/rig/wardrobe.res")
	check(
		mask.get_size() == packed.get_size()
		and mask.convert_to_image().get_data() == packed.convert_to_image().get_data(),
		"Picking mask agrees with all five costumes"
	)

	var pot := preload("res://src/props/pot.tscn").instantiate()
	pot.position = Vector2(165, 420)
	pot.scale = Vector2(1.12, 1.12)
	for side in [-1., 1.]:
		vessel_point(pot, Vector2(side * 31, -67), true)
		vessel_point(pot, Vector2(side * 21, -70), false)
		vessel_point(pot, Vector2(side * 2, -1), true)
	pot.glaze = 1
	vessel_point(pot, Vector2(31, -67), false)
	vessel_point(pot, Vector2(26, -41), true)
	vessel_point(pot, Vector2(4, -94), false)
	pot.urn = true
	vessel_point(pot, Vector2(29, -48), true)
	vessel_point(pot, Vector2(0, -96), true)
	vessel_point(pot, Vector2(20, -84), true)
	vessel_point(pot, Vector2(20, -93), false)
	pot.free()


func vessel_point(pot, local: Vector2, solid: bool) -> void:
	var point: Vector2 = pot.transform * local
	var expected := "pot" if solid else ""
	check(
		pot.strike(point) == expected and pot.strike(point) == "",
		"Breakable pottery silhouette at %s, solid %s" % [local, solid]
	)
	pot.reset()

func test_light_occlusion() -> void:
	var stage = preload("res://missions/harbor/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	var wharf = stage.tackle
	var lights = wharf.light_layer
	var crate = lights._cargo[0]
	var basket = lights._cargo[1]
	var jar = lights._bounce[0]
	var pane = lights._windows[1]
	var initial: Transform2D = crate.patch.transform
	for i in 60:
		wharf.update_scene(1. / 60., i / 60.)
	check(initial != crate.patch.transform, "Swing moves the shadow across the paving")
	check(wharf.strike(CABLE) == "rope", "Release the hoist above the arch")
	var occludes := false
	var continuous := true
	var clearance := 1.
	var covered := 0.
	for i in 40:
		wharf.update_scene(1. / 60., 1. + i / 60.)
		var height: float = crate.shader.get_shader_parameter("clearance")
		var shade: float = wharf.architecture.material.get_shader_parameter("obstruction")
		continuous = continuous and height <= clearance and shade >= covered
		if height < .7 and height > .35 and shade > 0.:
			occludes = true
		clearance = height
		covered = shade
	check(continuous and occludes, "Light recedes gradually as the crate falls")
	check(clearance == 0. and covered == 1., "Grounded crate blocks the archway light")
	wharf.strike(Vector2(916, 221))
	for i in 70:
		wharf.update_scene(1. / 60., 2. + i / 60.)
	check(not basket.patch.visible, "The burst basket leaves no hanging shadow")
	wharf.strike(Vector2(1549, 355))
	check(not pane.patch.visible and lights._windows[0].patch.visible, "Window shafts separate")
	wharf.strike(Vector2(127, 329))
	check(not jar.patch.visible and jar.shadow.visible, "Pot loses warm rim, keeps moon shadow")
	wharf.strike(Vector2(87, 640))
	check(not jar.shadow.visible, "Shattered pottery leaves no solid shadow")
	wharf.reset()
	check(jar.shadow.visible and jar.patch.visible and pane.patch.visible, "Lighting restored")
	check(wharf.obstruction == 0. and basket.patch.visible, "New round clears all obstructions")
	stage.queue_free()


func test_wet_quay() -> void:
	var dry = preload("res://missions/harbor/stage.tscn").instantiate()
	root.add_child(dry)
	check(not dry.has_node("Bounce/WetQuay"), "Clear weather allocates no reflection strip")
	dry.queue_free()
	# Exercise the actual contract scenes. The reusable workshop stage stays dry.
	var ferry = game.catalog[0].stage.instantiate()
	root.add_child(ferry)
	ferry.start()
	var shower = ferry.get_node("Rain")
	var paving = ferry.get_node("Bounce/WetQuay")
	check(ferry.rain and shower.intensity > 0. and shower.drops > 0, "Rain on The Last Ferry")
	for i in 120:
		ferry.advance(1. / 60.)
		ferry.present(Vector2.ZERO)
		if not shower._steps.is_empty():
			break
	check(not shower._steps.is_empty(), "Walking on wet paving throws up a splash")
	check(
		shower._clock > 0.
		and is_equal_approx(shower._clock, paving.material.get_shader_parameter("clock")),
		"Rain and its reflections advance together"
	)
	ferry.start()
	ferry.present(Vector2.ZERO)
	check(shower._steps.is_empty() and shower._clock == 0., "Replay clears old splashes")
	var other = game.catalog[0].stage.instantiate()
	root.add_child(other)
	check(other.get_node("Rain").bank.material != shower.bank.material, "Independent rain shaders")
	other.queue_free()
	var lamp = ferry.tackle.market_lamp
	for i in 5:
		ferry.advance(1./60.)
		ferry.present(Vector2.ZERO)
	var pool: Vector4 = shower._pools[1]
	check(Vector2(pool.x, pool.y).is_equal_approx(lamp.at), "Rain light follows the swinging lamp")
	check(pool.w > .7 and paving._arch == 1., "Intact lights reach the air and paving")
	check(ferry.tackle.strike(lamp.at) == "lamp", "Break one lamp")
	ferry.present(Vector2.ZERO)
	check(shower._pools[1].w == 0. and shower._pools[2].w > .7, "Rain loses only the broken source")
	for i in 18:
		ferry.advance(1./60.)
		ferry.present(Vector2.ZERO)
	check(is_equal_approx(paving._arch,.5), "Arch reflection fades to half power")
	ferry.tackle.strike(ferry.tackle.gate_lamp.at)
	for i in 18:
		ferry.advance(1./60.)
		ferry.present(Vector2.ZERO)
	check(paving._arch == 0. and shower._pools[3].w == 0., "No amber spill after both lamps break")
	ferry.start()
	ferry.present(Vector2.ZERO)
	check(paving._arch == 1. and shower._pools[3].w > .7, "Replay restores rain and wet paving")
	follow_lanes(ferry, ferry.crowd.actors, 8., 60, "Rainy handoff")
	ferry.shoot(SKY)
	follow_lanes(ferry, ferry.crowd.actors, 6., 60, "Rainy departure")
	check(ferry.crowd.escaped and not ferry.crowd.actors[1].visible, "Buyer clears the rainy arch")
	ferry.queue_free()


func test_impact() -> void:
	game.load_contract(game.catalog[0], false)
	shoot(SKY, "air")
	check(not game.impact.active, "A miss gets no ink")
	tick(44)
	shoot(CABLE, "rope")
	tick(40)
	check(not game.impact.active, "An ordinary landing gets no ink")
	game.reset()
	shoot(WHEEL, "wheel")
	tick(43)
	shoot(CABLE, "rope")
	check(not game.impact.active, "The chain is not the winning event")
	tick(39)
	check(game.won() and game.impact.active, "The decisive cargo landing earns ink")
	for rate in [30., 60., 120.]:
		game.reset()
		tick(159)
		shoot(game.stage.crowd.letter, "paper")
		var frames := 0
		var ink := 0
		while frames < rate and game.impact.active:
			game._process(1. / rate)
			frames += 1
			ink += int(game.impact.ink)
		check(ink == 2 and frames / rate < .5, "Two inverted ticks and short wash at %d Hz" % rate)
	game.reset()
	game.command("flashes")
	game.reset()
	tick(159)
	shoot(game.stage.crowd.letter, "paper")
	check(
		(
			game.impact.active
			and game.impact.reduced
			and not game.impact.ink
			and game.film.get_shader_parameter("flash") == 0.
		),
		"Reduced flashes survive restart"
	)
	game.command("flashes")
	game.load_contract(game.catalog[1], false)
	shoot(game.stage.left.position, "lamp")
	check(not game.impact.active, "First light out does not clear the route")
	tick(41)
	shoot(game.stage.right.operator_at, "operator")
	check(
		game.impact.active and not game.won(),
		"Clearance starts the panel without awarding early success"
	)
	tick(44)
	shoot(SKY, "air")
	check(not game.impact.active, "An extra shot cannot repeat the effect")


func test_scene_lights() -> void:
	game.load_contract(game.catalog[0], false)
	tick(354)
	var quay = game.stage
	var light = quay.get_node("Bounce").light_map
	var tex: Texture2D = light.texture
	var fixture = quay.tackle.market_lamp
	var buyer = quay.crowd.actors[1]
	var point: Vector2 = buyer.position - Vector2(0, 103)
	var lit: Color = light.sample(point)
	check(
		(
			buyer.rig.material.get_shader_parameter("light_field") == tex
			and quay.fx.light_map == light
			and quay.get_node("Rain").bank.material.get_shader_parameter("stage_glow") == tex
		),
		"People, vapor and rain share one map"
	)
	check(
		quay.tackle.jars[0].material.get_shader_parameter("light_field") == tex,
		"Nearby pottery receives the same map"
	)
	shoot(fixture.at, "lamp")
	check(light.sample(point).r < lit.r - .15, "Light leaves the buyer in the shot frame")
	game.reset()
	check(
		light.texture == tex and light.sample(fixture.at).r > .45,
		"Replay reuses and restores the field"
	)
	game.load_contract(game.catalog[1], false)
	tick(207)
	var watch = game.stage
	var chest: Vector2 = watch.runner.position - Vector2(0, 103)
	var before: Color = watch.light_map.sample(chest)
	shoot(watch.left.position, "lamp")
	check(
		watch.light_map.sample(chest).r < before.r - .25,
		"A broken searchlight releases the courier immediately"
	)


func test_register() -> void:
	# Simulate a profile from the previous session. A briefing has to
	# reserve a different room without consuming the next attempt.
	game.profile.last_room = 15
	var previous := 15
	game.load_contract(game.catalog[2])
	var pending: int = game.stage.target.index
	game.command("book")
	game.command("pick_2")
	check(
		(
			not game.ledger_open
			and game.profile.last_room == previous
			and game.stage.target.index == pending
		),
		"Browsing the contract book keeps the reservation"
	)
	game.start()
	var city = game.stage
	var seen := []
	for i in 12:
		if i > 0:
			game.command("replay")
		var n: int = city.target.index
		check(n != previous and game.profile.last_room == n, "New address on replay %d" % i)
		check(n in city.REGISTER and n not in seen, "Each room once per shuffle")
		seen.append(n)
		if seen.size() == city.REGISTER.size():
			seen.clear()
		check(city.rooms[n].mark != null and city.rooms[n].motif == "suite", "Grey has both clues")
		var other = city.rooms[city.visitor_room]
		check(
			other.role == "guard" and other.motif == "suite" and other.mark == null,
			"Another room fits the same description"
		)
		if i == 0:
			game.pause(true)
			game.command("replay")
			game.command("cancel")
			game.pause(false)
			check(city.target.index == n, "Cancelled replay leaves the room untouched")
		# Check the independent line at every address with the receiver
		# still on the desk. Firing again cannot reset the ring or reveal.
		var line: Vector2 = city.service.transform * city.service.BELL
		check(city.shoot(line) == "phone" and city.target.route == "phone", "Ring the booked room")
		city.advance(.3)
		game.refresh()
		check(
			city.target.interior._rattle != 0. and other.interior._rattle == 0.,
			"Only the target handset moves"
		)
		var reveal: float = city.target.reveal_at
		check(city.shoot(line) == "metal" and city.target.reveal_at == reveal, "No second call")
		previous = n
	check(game.solutions.is_empty(), "No seal for changing rooms")
	game.command("briefing")
	game.start()
	check(game.stage.target.index != previous, "A briefing retry also changes rooms")


func test_repeat_fire() -> void:
	game.load_contract(game.catalog[0], false)
	var cast = game.stage.crowd
	game.fire(SKY)
	tick(60)
	var age: float = cast._route_age
	var reaction: float = cast._watch.reaction
	cast.alarm(cast._owner.position - Vector2(0, 50))
	cast.alarm(cast._watch.position)
	check(age > 0. and cast._route_age == age, "A nearby report cannot restart the escape")
	check(reaction > 0. and cast._watch.reaction == reaction, "The lookout keeps taking cover")

	game.load_contract(game.catalog[1], false)
	var roof = game.stage
	roof.shoot(SKY)
	tick(9)
	var flinch: float = roof._flinch
	roof.shoot(SKY)
	check(flinch > 0. and roof._flinch == flinch, "A courier flinches once per reaction")
	game.reset()
	tick(186)
	roof.shoot(SKY)
	check(roof.left.locked and roof._flinch <= 0., "No delayed flinch under a beam")
	roof.shoot(roof.left.position)
	tick(1)
	check(not roof.left.locked and roof._flinch <= 0., "Resume the run without replaying shock")

	game.load_contract(game.catalog[2], false)
	var city = game.stage
	tick(300)
	var suite = city.rooms[0]
	var glass: Vector2 = city.room_point(0, Vector2(30., 9.))
	check(game.fire(glass) != "" and suite._startle >= 0., "Report by an occupied window")
	tick(44)
	var origin: float = suite._startle
	var depth: float = suite.guest._progress
	var end: float = suite._safe_at
	var pos: Vector2 = suite.guest.position
	check(suite.guest._action == "duck" and depth > 0. and depth < 1., "Mid-duck after first round")
	check(game.fire(glass) != "", "Second round during duck")
	game.refresh()
	check(suite._startle == origin and suite._safe_at > end, "Extend cover without new shock")
	check(suite.guest._action == "duck" and suite.guest._progress >= depth, "No snapped posture")
	tick(50)
	shoot(city.service.transform * city.service.box_at(1), "fuse")
	tick(45)
	check(suite.guest._action == "duck" and suite.guest._progress == 1., "Power loss keeps cover")
	check(suite.guest.position == pos, "Hidden walkers do not slide along their window")
	var reveal: float = city.target.reveal_at
	shoot(city.service.transform * city.service.BELL, "phone")
	check(city.target.reveal_at == reveal, "An active match route cannot restart on a phone hit")

	# Catch a guest half way back up. Reverse the lift from its current
	# height, hold again, then return to the independent room routine.
	var now: float = suite._safe_at + suite.RECOVERY * .5
	suite.present(now, now, false, 0., 0.)
	depth = suite.guest._progress
	suite.react(now, true)
	suite.present(now, now, false, 0., 0.)
	check(is_equal_approx(depth, .5) and suite.guest._progress == depth, "No snap on recovery")
	suite.present(now + .22, now + .22, false, 0., 0.)
	check(suite.guest._progress > depth, "Recovery turns back into cover")
	now = suite._safe_at + 1.
	suite.present(now, now, false, 0., 0.)
	check(suite.guest._action not in ["shock", "duck"], "Recovery eventually completes")

	game.reset()
	var target = city.target
	target.present(5., 5., true, 0., 0.)
	target.draw_out(5., "phone")
	target.present(5.78, 5.78, true, 0., 0.)
	reveal = target.reveal_at
	pos = target.guest.position
	target.blackout(5.78)
	target.present(5.78, 5.78, false, 0., 0.)
	check(target.guest.position == pos and target.reveal_at == reveal, "Preserve the visitor's exit")
	target.present(reveal + .74, reveal + .74, false, 0., 0.)
	check(target.mark.visible and target.route == "match", "The next cue changes the arrival action")

	game.reset()
	target = city.target
	target.advance(19.8)
	target.present(30.6, 30.6, true, 0., 0.)
	pos = target.mark.position
	target.blackout(30.6)
	target.present(30.6, 30.6, false, 0., 0.)
	check(target.mark.position == pos and pos.x > target.DESK, "No teleport on the way out")
	target.advance(31.7)
	target.present(31.7, 31.7, false, 0., 0.)
	check(not target.mark.visible and target.route == "match", "New action waits for exit")
	target.present(32.8, 32.8, false, 0., 0.)
	check(target.mark.visible and target.mark.position.x < target.DESK, "Return from the jamb")

	game.reset()
	target = city.target
	target.draw_out(.1, "phone")
	target.present(5., 5., true, 0., 0.)
	check(target.mark.visible and not target.guest.visible, "An early call cancels the visitor")


func test_rail_signal() -> void:
	game.reset()
	var city = game.stage
	var line = city.street
	var pole = line.viaduct
	var point: Vector2 = pole.position + pole.SIGNAL
	shoot(point, "signal")
	check(city._trigger(point) == "metal", "A ruined signal stays broken")
	city.advance(16.)
	game.refresh()
	check(not line._pass.has_area(), "A red signal holds the next train")
	game.reset()
	city.advance(16.)
	game.refresh()
	var nose: float = line._pass.position.x
	check(line._pass.has_area() and not pole.cut, "Reset opens the block")
	shoot(pole.position + pole.SIGNAL, "signal")
	city.advance(.4)
	game.refresh()
	check(line._pass.has_area() and line._pass.position.x < nose, "A passing train clears the signal")
	city.advance(26.)
	game.refresh()
	check(not line._pass.has_area(), "After passage the next train remains off screen")


func test_reaction_hits() -> void:
	game.reset()
	var city = game.stage
	var guest = city.rooms[0]
	guest.present(5., 5., true, 0., 0.)
	guest.react(5., true)
	guest.present(5.19, 5.19, true, 0., 0.)
	var hit: Vector2 = guest.guest.transform * Vector2(0., -48.)
	check(guest.strike(hit) == "body", "A visible guest can be hit during a reaction")
	guest.present(5.26, 5.26, true, 0., 0.)
	guest.strike(Vector2(9., 9.))
	check(guest._down == 5.19, "A new impact cannot restart a fall")

	var pavement = city.sidewalk
	pavement.present(3., true, 0.)
	pavement.scare(pavement.people[1].anchor)
	var first: float = pavement.people[1].alarm
	pavement.present(3.62, true, 0.)
	pavement.scare(pavement.people[1].anchor)
	check(first < 3.62 and pavement.people[1].alarm == first, "Street panic starts once")
	check(pavement.strike(pavement.chest(1)) == "body", "A startled porter is still exposed")
	pavement.present(3.7, true, 0.)
	pavement.strike(pavement.chest(1))
	check(pavement.people[1].hit_at == 3.62, "A street hit cannot rewind a fall")


func test_umbrella() -> void:
	game.reset()
	var city = game.stage
	var walk = city.sidewalk
	var lady = walk.people[walk.Cuts.LADY]
	var held: Vector2 = walk.prop(walk.Cuts.LADY)
	var silk: ShaderMaterial = lady.paper.material
	var tilt: Vector4 = silk.get_shader_parameter("canopy")
	var tip: Vector2 = lady.bones[walk.Cuts.OBJECT] * walk.RIBS[2]
	check(
		silk.get_shader_parameter("covered") == 1.
		and lady.glass.material.get_shader_parameter("covered") == 1.
		and Vector2(tilt.z, tilt.w).is_equal_approx(tip)
		and walk.people[walk.Cuts.PORTER].paper.material.get_shader_parameter("covered") == 0.,
		"The held canopy shades only its carrier and follows its tilt"
	)
	shoot(walk.transform * held, "metal")
	city.advance(1.)
	game.refresh()
	check(silk.get_shader_parameter("covered") == 0., "The shade leaves with the umbrella")
	var flying: Vector2 = walk.prop(walk.Cuts.LADY)
	game.pause(true)
	tick(3)
	check(walk.prop(walk.Cuts.LADY) == flying, "Pause holds the umbrella in flight")
	game.pause(false)
	var release: float = lady.released
	check(
		walk.strike(flying) == "metal" and lady.released == release,
		"A second hit leaves the umbrella in flight"
	)
	city.advance(4.)
	game.refresh()
	# A phone can show up to 300 more points on the left. Allow room
	# for the reflection displaced by the height above the pavement.
	var west: float = game.MID.x - .5 * game.MAX_WIDTH
	var pose: Transform2D = walk.transform * lady.bones[walk.Cuts.OBJECT]
	var right := -INF
	for pt in pose * lady.art.vertices[walk.Cuts.OBJECT]:
		right = maxf(right, pt.x)
	check(right + 32. < west, "The umbrella and its reflection clear the widest screen")
	game.reset()
	check(walk.prop(walk.Cuts.LADY) == held, "Retry restores the umbrella to its owner")
	check(silk.get_shader_parameter("covered") == 1., "Retry restores the canopy's shade")
