extends SceneTree
## Use real viewport events so a misplaced control, disconnected trigger or
## zoom-dependent coordinate error fails the run even if simulation tests pass.
var game
var failed := 0
var checks := 0
var out_dir := "res://build"


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func _initialize() -> void:
	main.call_deferred()


func snap(id: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame.save_png(out_dir + "/" + id + ".png") == OK, "Write frame " + id)
	print(id, "  ", game.result, "  ", game.last_kind, "  ", game.rounds)


func tick(n: int) -> void:
	for i in n:
		game._process(1. / 60.)


func touch(pos: Vector2, press: bool, index := 0) -> void:
	var finger := InputEventScreenTouch.new()
	finger.index = index
	finger.position = pos
	finger.pressed = press
	root.push_input(finger, true)


func tap(pos: Vector2) -> void:
	touch(pos, true)
	touch(pos, false)


func drag(pos: Vector2) -> void:
	var finger := InputEventScreenDrag.new()
	finger.index = 0
	finger.position = pos
	root.push_input(finger, true)


func shoot(pos: Vector2) -> void:
	tap(game.screen(pos))
	tap(game.hud.FIRE)


func state() -> Array:
	var crowd = game.stage.crowd
	var cargo = game.stage.tackle.loads[0]
	var snapshot := [
		game.session.get_instance_id(),
		game.stage.get_instance_id(),
		game.session.elapsed,
		game.rounds,
		game.cooldown,
		game.shake,
		game.time,
		game.aim,
		game.zoom,
		game.power,
		game.get_node("World").transform,
		game.stage.clock,
		game.stage.offset,
		game.stage.car.position,
		crowd.panic,
		crowd.letter,
		crowd.carrier,
		cargo.at,
		cargo.angle,
		cargo.speed,
		game.session.facts.duplicate(),
		game.session.shots.duplicate(true)
	]
	for person in crowd.actors:
		snapshot.append([person.position, person.stride, person.rig.hand])
	return snapshot


func frame_pixels() -> PackedByteArray:
	for i in 2:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_data()


# Hide only the live rig. A real passenger must change the pixels in the
# glass while the visible side of the door remains opaque throughout.
func check_passenger() -> void:
	var actor = game.stage.crowd.actors[0]
	var car = game.stage.car
	var lit := root.get_texture().get_image()
	var ratio: Vector2 = Vector2(lit.get_size()) / game.SIZE
	var view: Transform2D = car.transform * car._chassis.transform
	var top_left: Vector2 = game.screen(view * Vector2(155, -113)) * ratio
	var sill: Vector2 = game.screen(view * Vector2(153, -77)) * ratio
	var pane := Rect2i(Vector2i(top_left), Vector2i(Vector2(32, 25) * ratio))
	var panel := Rect2i(Vector2i(sill), Vector2i(Vector2(90, 42) * ratio))
	actor.rig.hide()
	await RenderingServer.frame_post_draw
	var empty := root.get_texture().get_image()
	actor.rig.show()
	await RenderingServer.frame_post_draw
	var restored := root.get_texture().get_image()
	var driver := lit.get_region(pane).get_data()
	check(driver != empty.get_region(pane).get_data(), "The carrier is visible through glass")
	check(
		lit.get_region(panel).get_data() == empty.get_region(panel).get_data(),
		"The near door covers the carrier"
	)
	check(driver == restored.get_region(pane).get_data(), "Window mask is stable at rest")


func check_pause() -> void:
	var ui = game.hud
	var before := state()
	var original: PackedByteArray = await frame_pixels()
	tap(ui.PAUSE)
	check(
		paused and game.paused and not game.stage.can_process(), "Tree, world and clock suspended"
	)
	await snap("suspended")
	tick(97)
	tap(ui.FIRE)
	tap(ui.SCOPE)
	tap(ui.RESTART.get_center())
	check(
		game.pending_action == "replay" and state() == before,
		"Restart requires explicit confirmation"
	)
	tap(ui.CONTINUE.get_center())
	tap(ui.LEAVE.get_center())
	check(game.pending_action == "brief", "Leaving also requires confirmation")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.paused and game.pending_action == "", "Android Back dismisses a prompt")
	tap(ui.PAUSE)
	check(not paused and not game.paused and not game.muted, "Same control resumes")
	check(state() == before, "Scope, recoil, actors, spent shot and falling load survive pause")
	var after: PackedByteArray = await frame_pixels()
	check(after == original, "Resumed frame is pixel-identical")
	touch(Vector2(427, 500), true)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	touch(Vector2(427, 500), false)
	tick(30)
	check(
		paused and game.controls.finger == -1 and state() == before,
		"Focus loss cancels drag and never restarts"
	)
	tap(ui.CONTINUE.get_center())
	check(not paused and state() == before, "Foreground resume keeps the same live round")


func check_lens() -> void:
	var ui = game.hud
	tap(ui.tile_rect(0).get_center())
	tap(ui.RESUME.get_center())
	touch(game.MID, true)
	touch(ui.SCOPE, true, 1)
	touch(ui.SCOPE, false, 1)
	tick(1)
	check(game.power == 2 and game.zoom > 1. and game.zoom < 1.12, "Lens accelerates from rest")
	var movement := Vector2(72, -19)
	drag(game.MID + movement)
	var motion: Vector2 = (game.aim - game.MID) * game.zoom
	check(motion.distance_to(movement) < .01, "Drag matches visible magnification")
	touch(game.MID + movement, false)
	tap(ui.SCOPE)
	tick(34)
	check(game.power == 4 and game.zoom == 4., "Interrupted transition settles at full power")
	var pixel := Vector2(1232, 316)
	var mark: Vector2 = game.unproject(pixel)
	tap(pixel)
	check(game.aim == mark, "Immediate shot uses the touched world point")
	check(game.screen(mark).distance_to(pixel) < .01, "Scoped tap starts from current view")
	tick(3)
	var in_flight: Vector2 = game.screen(mark)
	check(in_flight.x < pixel.x and in_flight.x > game.MID.x, "View tracks into the tapped point")
	tap(ui.PAUSE)
	tick(36)
	tap(ui.PAUSE)
	check(game.screen(mark) == in_flight, "Pause holds the moving lens")
	tick(14)
	check(game.screen(mark).distance_to(game.MID) < .01, "Scoped pan settles on the hit point")


func check_depth_and_sound() -> void:
	# Use the signed game's normal refresh path. The stage, camera and
	# cast should not advance while we rack focus on a frozen exposure.
	var far := [Vector2(420, 177), Vector2(800, 96), Vector2(251, 302)]
	var middle := [Vector2(1253, 433), Vector2(510, 256), Vector2(850, 255)]
	var near := [Vector2(127, 329), Vector2(826, 624), Vector2.ZERO]
	for i in 3:
		game.selection = i
		game.load_contract(game.catalog[i], false)
		var s = game.stage
		var receiver = s.receiver
		var label: String = game.contract.id
		if i == 2:
			near[i] = s.bridge.lamp_at()
		check(game.film.get_shader_parameter("focus_pull") == Vector2.ZERO, label + " sharp at 1×")
		check(receiver.alive and game.sound._record_alive, label + " music starts")
		game.power = 4
		game.zoom = 4.
		game.lead = 1.
		var held: float = s.clock
		var previous := -1.
		for p in [far[i], middle[i], near[i]]:
			game.aim = p
			for frame in 15:
				game.refresh(1. / 60.)
			var pull: Vector2 = game.film.get_shader_parameter("focus_pull")
			check(pull.y == 1. and pull.x > previous, label + " focus order " + str(pull))
			check(is_equal_approx(pull.x, s.lens.subject), label + " settles within 250 ms")
			previous = pull.x
			if i == 2:
				await snap("nyc-focus-" + ("near" if p == near[i] else "middle" if p == middle[i] else "far"))
		check(s.clock == held, label + " focus is optical only")
		var frozen: Vector2 = game.film.get_shader_parameter("focus_pull")
		game.pause(true)
		game.command("photo")
		check(game.film.get_shader_parameter("focus_pull") == Vector2.ZERO, label + " clean photo")
		game.pause(false)
		check(game.film.get_shader_parameter("focus_pull") == frozen, label + " restore pull")
		game.aim = game.unproject(receiver.to_global(receiver.CENTRE))
		for frame in 15:
			game.refresh(1. / 60.)
		await snap(label + "-wireless")
		var target: Vector2 = game.unproject(receiver.to_global(receiver.CENTRE))
		check(game.fire(target) == "radio", label + " radio can be hit")
		check(not receiver.alive and not game.sound._record_alive, label + " music cut")
		check(game.result == "" and not game.session.shots.is_empty(), label + " no free solution")
		game.sound._process(.22)
		check(not game.sound._music.playing and game.sound._location.playing, label + " keep ambience")
		check(s.shoot(target) == "metal", label + " single cut")
		game.reset()
		check(receiver.alive and game.sound._music.playing, label + " music on retry")


# Android runs these waveforms in hardware. Capture the same calls in CI.
class TestMotor:
	var patterns: Array[PackedInt64Array] = []
	var active := false

	func vibrate(wave: PackedInt64Array, repeat: int) -> void:
		assert(repeat == -1)
		patterns.append(wave)
		active = true

	func cancel() -> void:
		active = false


func check_haptics() -> void:
	game.selection = 0
	game.load_contract(game.catalog[0], false)
	var motor := TestMotor.new()
	var ui = game.hud
	var pad: Vector2 = ui.transform * (ui.bottom_center + ui.HAPTICS.get_center())
	var pause_at: Vector2 = ui.transform * (ui.top_right + ui.PAUSE)
	var resume_at: Vector2 = ui.transform * (ui.bottom_center + ui.CONTINUE.get_center())
	game.haptics._motor = motor
	game.fire(Vector2(810, 96))
	check(motor.patterns == [PackedInt64Array([0, 22])], "Air gives one recoil pulse")
	game.fire(game.stage.crowd.letter)
	check(motor.patterns.size() == 1, "A blocked trigger makes no pulse")
	tap(pause_at)
	check(game.paused and not motor.active, "Pause cancels the motor immediately")
	tap(pad)
	check(not game.haptics.enabled and game.paused, "Turn off haptics while paused")
	tap(resume_at)
	game.reset()
	tick(159)
	game.fire(game.stage.crowd.letter)
	tick(60)
	check(game.won() and motor.patterns.size() == 1, "Hit and result stay silent across a retry")
	game.reset()
	tap(pause_at)
	tap(pad)
	await snap("haptics")
	check(game.haptics.enabled and not motor.active, "Enable without buzzing on pause")
	tap(resume_at)
	tick(159)
	game.fire(game.stage.crowd.letter)
	check(motor.patterns.back().size() == 6, "A hit adds two ticks")
	tick(60)
	check(motor.patterns.size() == 3 and motor.patterns.back()[1] > 50, "Long pulse on result")
	game.reset()
	check(not motor.active, "Retry cancels feedback")
	game.fire(Vector2(810, 96))
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(game.paused and not motor.active, "Focus loss stops the motor")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	tick(24)
	check(game.paused and not motor.active, "No stale pulses on return")
	game.pause(false)
	game.haptics._motor = null


func check_squall() -> void:
	for i in 2:
		game.selection = i
		game.load_contract(game.catalog[i], false)
		var stage = game.stage
		var flag = stage.harbor.dhow.pennant if i == 0 else stage.pennant
		var tie: Vector2 = stage.harbor.dhow.transform * flag.tether if i == 0 else flag.tether
		check(game.fire(tie) == "rope", "Cut the pennant at its visible tie")
		tick(48)
		var drift: Vector2 = flag.knot
		check(drift.x < flag.tether.x and drift.y > flag.tether.y, "Silk falls downwind")
		game.pause(true)
		tick(32)
		check(flag.knot == drift, "Pause holds the severed silk")
		game.pause(false)
		var cut: float = flag.released
		var muzzle: Vector2 = game.front._smoke
		var fired: float = game.front._shot
		game.fire(tie)
		check(
			game.front._shot > fired
			and game.front._previous_plume == Vector3(muzzle.x, muzzle.y, fired),
			"New flash leaves the first plume in flight"
		)
		tick(8)
		check(flag.released == cut and flag.knot.y > drift.y, "Repeat shot leaves silk in flight")
		game.reset()
		check(flag.released < 0. and flag.knot == flag.tether, "Retry ties the pennant")
		check(game.front._previous_plume.z < 0., "Retry clears lingering smoke")

	var roof = game.stage
	var rain = roof.get_node("Rain")
	var point := Vector2(720., 702.)
	check(roof.shoot(point) == "stone" and rain._hit.x == point.x, "Puddle catches a miss")
	tick(4)
	var lit: Vector4 = rain.paving.get_shader_parameter("west")
	roof.shoot(roof.left.position)
	game.refresh()
	var west: Vector4 = rain.paving.get_shader_parameter("west")
	var east: Vector4 = rain.paving.get_shader_parameter("east")
	check(lit.z > 0. and west.z == 0. and east.z > 0., "Shattered lamp loses its own pool")
	game.reset()
	check(rain._hit.z < -90., "Reset clears the ripple")


func main() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	tick(26)
	await snap("briefing")
	tap(Vector2(700, 220))
	check(game.readying, "Scouting the artwork never starts the round")
	tap(game.hud.OPEN_BOOK.get_center())
	check(game.ledger_open and game.readying, "Open the contracts book")
	tick(29)
	await snap("book")
	for key in game.stage.crowd.actors:
		check(
			(
				key.z_index < game.get_node("Optics").z_index
				and game.get_node("Optics").z_index < game.hud.z_index
			),
			"World cannot cover optics or controls"
		)
	tap(game.hud.tile_rect(0).get_center())
	check(not game.ledger_open and game.selection == 0, "Choose first contract")
	check(game.readying and game.session.elapsed == 0., "Briefing holds the clock")
	tap(game.hud.FLASHES.get_center())
	check(game.impact.reduced and game.readying, "Reduce flashes is available before play")
	tap(game.hud.FLASHES.get_center())
	for font in [game.hud.HEAD, game.hud.FONT]:
		check(font.get_supported_chars().contains("×"), "Zoom glyph in the bundled typeface")
	tap(game.hud.RESUME.get_center())
	tick(354)
	await snap("quay")
	var shower: float = game.film.get_shader_parameter("wet")
	var rain_level: float = game.sound._rain_level
	check(
		shower > 0. and is_equal_approx(shower, game.stage.get_node("Rain").intensity)
		and game.sound._wet and game.sound._rain.playing,
		"The first contract starts the rain track and wets the scope"
	)
	var ui = game.hud
	tap(game.stage.crowd.letter)
	tap(ui.SCOPE)
	tick(23)
	check(game.power == 2, "Focus scope")
	tap(ui.SCOPE)
	tick(21)
	check(game.power == 4 and game.screen(game.aim).distance_to(game.MID) < 1., "Letter in centre")
	await snap("seal")
	var wet_scope: PackedByteArray = await frame_pixels()
	tap(ui.PAUSE)
	tick(88)
	check(game.paused and game.sound._rain.stream_paused, "Pause suspends the shower audio")
	tap(ui.PAUSE)
	check(await frame_pixels() == wet_scope, "Resume at 4× restores every drop and the sight")
	check(not game.sound._rain.stream_paused, "Resume restores the shower audio")
	tap(ui.FIRE)
	check(game.result == "paper", "Sealed letter destroyed at 4x")
	tick(1)
	check(game.impact.ink, "A decisive hit gets an ink frame")
	await snap("ink-seal")
	var cut: PackedByteArray = await frame_pixels()
	var shot_age: float = game.impact.age
	tap(ui.PAUSE)
	tick(60)
	check(paused and game.impact.age == shot_age, "Pause holds a finished shot and its ink")
	tap(ui.CONTINUE.get_center())
	check(await frame_pixels() == cut and not paused, "Resume restores the impact plate")
	tick(7)
	check(game.impact.active and not game.impact.ink, "Brief red wash follows the ink")
	await snap("shards")
	tap(ui.FIRE)
	check(not game.impact.active and game.result == "paper" and game.rounds == 2, "Tap dismisses the panel without firing")
	tick(110)
	await snap("success")
	tap(ui.AGAIN.get_center())
	check(game.rounds == 3 and game.result == "" and game.power == 1, "Replay")
	var cable := Vector2(1253, 269)
	touch(Vector2(850, 265), true)
	drag(cable)
	touch(cable, false)
	check(game.aim.distance_to(cable) < .1, "Pan to hoist")
	tap(ui.SCOPE)
	tick(24)
	await snap("derrick")
	tap(ui.FIRE)
	check(game.stage.tackle.falling, "Released cargo")
	tick(13)
	await snap("fall")
	await check_pause()
	tap(ui.SCOPE)
	tap(ui.SCOPE)
	tick(28)
	check(game.stage.tackle.gate_blocked and game.stage.crowd.exit == "car", "Buyer changes route")
	await snap("impact")
	tap(ui.PAUSE)
	var still: float = game.time
	tick(113)
	check(game.paused and is_equal_approx(still, game.time), "Pause freezes world and escape clock")
	tap(ui.MUTE.get_center())
	check(game.muted, "Mute")
	tap(ui.MUTE.get_center())
	await snap("brief")
	tap(ui.CONTINUE.get_center())
	tick(18)
	check(not game.paused and not game.muted, "Resume with sound")
	await snap("flight")
	shoot(game.stage.car.transform * game.stage.car.AXLES[0])
	tick(92)
	check(game.result == "trapped", "Two-shot win")
	await snap("stopped")
	tap(ui.AGAIN.get_center())
	shoot(Vector2(87, 630))
	tick(10)
	await snap("clay")
	tick(36)
	shoot(Vector2(916, 220))
	tick(44)
	check(game.stage.tackle.loads[4].smashed, "Basket breaks when it falls")
	shoot(Vector2(127, 329))
	tick(142)
	check(game.result == "empty", "Missed targets")
	await snap("empty")
	tap(ui.RESUME.get_center())
	shoot(Vector2(810, 120))
	tick(259)
	check(game.stage.crowd.exit == "gate" and not game.stage.crowd.escaped, "Enter the arch")
	await snap("passage")
	tick(144)
	check(game.result == "escaped", "Left through the arch")
	tap(ui.RESUME.get_center())
	shoot(cable)
	tick(132)
	check(game.stage.car._cab.visible and game.stage.crowd.board > 0., "Far door opens")
	await snap("boarding")
	await check_passenger()
	tick(51)
	check(not game.stage.car._cab.visible and game.stage.crowd.riding, "Seated in moving sedan")
	await snap("departed")
	await check_passenger()
	tick(259)
	check(game.result == "escaped", "Left in the sedan")
	tap(ui.RESUME.get_center())
	tap(game.hud.PAUSE)
	check(game.paused and game.hud.modulate.a == 1., "Pause visible on launch frame")
	tap(ui.RESTART.get_center())
	tap(ui.ACCEPT.get_center())
	check(game.rounds == 3 and game.result == "" and not game.paused, "Restart from pause")
	touch(Vector2(722, 480), true)
	var torso := Vector2(game.stage.crowd.actors[0].position) - Vector2(0, 125)
	drag(torso)
	check(game.sight == "body" and game.stage.crowd.panic < 0., "Sight warns before a civilian hit")
	touch(ui.FIRE, true, 1)
	touch(ui.FIRE, false, 1)
	touch(torso, false)
	check(game.result == "innocent", "Second finger fires")
	tick(100)
	await snap("loss")
	tap(ui.LIBRARY.get_center())
	check(game.ledger_open, "Loss opens contracts only by choice")
	tap(ui.tile_rect(0).get_center())
	check(game.readying and game.selection == 0, "Reopen the ferry briefing")
	tap(ui.RESUME.get_center())
	tick(400)
	await snap("rain")
	check(
		is_equal_approx(game.film.get_shader_parameter("wet"), shower)
		and is_equal_approx(game.sound._rain_level, rain_level) and game.sound._rain.playing,
		"Reopening the ferry restores its rain and storm mix"
	)
	var quay = game.stage.get_node("Bounce/WetQuay")
	var strip: SubViewport = quay.get_node("ReflectedInks")
	# Sample the same paving under the arch even if the reflection strip
	# grows at either end to cover a wider phone.
	var gate_uv: Vector2 = (Vector2(1280, 690) - quay.AREA.position) / quay.AREA.size
	var gate_pixel := Vector2i(gate_uv * Vector2(strip.size))
	var lit_arch := strip.get_texture().get_image().get_pixelv(gate_pixel)
	check(lit_arch.r > lit_arch.b + .2, "Wet stone reflects amber at the gate")
	tick(63)
	check(game.session.facts.get("passed", false), "Wait for the transfer")
	shoot(game.stage.tackle.loads[2].at)
	tick(84)
	check(game.result == "" and game.stage.tackle.loads[2].smashed, "First lamp")
	await snap("dim")
	var rainy_frame: PackedByteArray = await frame_pixels()
	var retained := state()
	touch(game.screen(game.aim), true)
	touch(ui.PAUSE, true, 1)
	touch(ui.PAUSE, false, 1)
	touch(game.screen(game.aim), false)
	check(game.paused and game.controls.finger == -1, "Second thumb pauses while aiming")
	tick(38)
	tap(ui.CONTINUE.get_center())
	var resumed: PackedByteArray = await frame_pixels()
	check(
		resumed == rainy_frame and state() == retained,
		"Freeze rain and a single extinguished light"
	)
	shoot(game.stage.tackle.loads[3].at)
	tick(1)
	check(not game.impact.active and game.stage.tackle.gate_lamp.smashed, "Second lamp is incidental")
	tick(48)
	check(
		game.result == "" and game.rounds == 1 and game.stage.tackle.power == Vector2.ZERO,
		"The ferry round continues in the dark"
	)
	await snap("dark")
	var cold_arch := strip.get_texture().get_image().get_pixelv(gate_pixel)
	check(cold_arch.r < lit_arch.r - .2, "Turning off the lights removes the arch reflection")
	tap(ui.PAUSE)
	tap(ui.LEAVE.get_center())
	tap(ui.ACCEPT.get_center())
	check(game.ledger_open and not paused, "Leave the quay after both lamps break")
	tap(ui.tile_rect(0).get_center())
	check(
		game.readying and game.selection == 0 and game.solutions.size() == 2,
		"Return to previous progress"
	)
	tap(ui.RESUME.get_center())
	touch(Vector2(682, 469), true)
	touch(Vector2(900, 469), true, 1)
	drag(Vector2(550, 469))
	drag(Vector2(361, 469))
	touch(Vector2(900, 469), false, 1)
	touch(Vector2(361, 469), false)
	check(
		(
			game.power == 4
			and game.rounds == 3
			and game.controls.finger == -1
			and game.aim == Vector2(791, 469)
		),
		"Pinch to zoom without firing"
	)
	tap(ui.PAUSE)
	tap(ui.LEAVE.get_center())
	tap(ui.ACCEPT.get_center())
	check(game.ledger_open and not paused, "Confirming leave opens contracts")
	tap(ui.tile_rect(1).get_center())
	check(game.readying and game.contract.id == "crossing", "Advance to the rooftops")
	tick(40)
	await snap("nightwatch")
	tap(ui.RESUME.get_center())
	tick(86)
	await snap("crossing")
	check(
		game.stage.rain and game.stage.has_node("Rain")
		and game.film.get_shader_parameter("wet") > 0. and game.sound._rain.playing,
		"Rain and the wet lens continue across the roof"
	)
	tick(121)
	check(game.exposure() > 0., "Courier exposed by first beam")
	await snap("beams")
	var full_light: PackedByteArray = await frame_pixels()
	tap(ui.PAUSE)
	tick(104)
	tap(ui.PAUSE)
	var back_in_light: PackedByteArray = await frame_pixels()
	check(back_in_light == full_light, "Searchlight lock survives pause")
	shoot(Vector2(510, 256))
	tick(67)
	shoot(Vector2(1120, 219))
	tick(1)
	check(game.result == "" and game.impact.ink, "Last lens clears the route before arrival")
	await snap("ink-crossing")
	tap(game.MID)
	check(not game.impact.active and game.rounds == 1, "Skip the rooftop panel without aiming or firing")
	tick(262)
	check(game.result == "safe", "Escort across the roof")
	await snap("shelter")
	tap(ui.AGAIN.get_center())
	tick(155)
	shoot(Vector2(225, 634))
	tick(192)
	shoot(Vector2(826, 642))
	tick(44)
	await snap("diversion")
	tick(200)
	check(game.result == "ghost", "Intact lamps alternate ending")
	await snap("ghost")
	tap(ui.AGAIN.get_center())
	tick(62)
	var watch = game.stage
	tap(game.screen(watch.left.operator_at))
	tap(ui.SCOPE)
	tap(ui.SCOPE)
	tick(32)
	check(game.sight == "operator" and game.power == 4, "Identify the left guard through the scope")
	await snap("watchman")
	tap(ui.FIRE)
	tick(18)
	check(watch.left.fallen and not watch.left.broken, "Hit the operator separately at 4×")
	var falling: PackedByteArray = await frame_pixels()
	tap(ui.PAUSE)
	tick(90)
	tap(ui.PAUSE)
	check(await frame_pixels() == falling, "Guard and lamp motion freeze together")
	tap(ui.PAUSE)
	tap(ui.PAUSE_FLASHES.get_center())
	check(game.paused and game.impact.reduced, "Pause menu changes the accessibility preference")
	tap(ui.PAUSE)
	tap(ui.SCOPE)
	tick(53)
	await snap("unmanned")
	shoot(watch.right.operator_at)
	tick(1)
	check(game.impact.active and not game.impact.ink and game.film.get_shader_parameter("strike").w == 0., "No white panel with reduced flashes")
	tick(423)
	check(game.result == "watch" and game.solutions.size() == 3, "The third rooftop seal")
	await snap("watch")
	tap(ui.RESUME.get_center())
	check(game.readying and game.contract.id == "new_york", "The Crossing opens New York next")
	tap(ui.OPEN_BOOK.get_center())
	check(game.ledger_open, "Return from the New York briefing to the contracts book")
	tick(30)
	await snap("ledger")
	tap(ui.tile_rect(0).get_center())
	tap(ui.RESUME.get_center())
	shoot(Vector2(916, 221))
	tick(5)
	tap(ui.FIRE)
	check(game.resisted > 0. and game.rounds == 2, "Cycling is indicated, no buffered shot")
	tick(150)
	shoot(game.stage.crowd.letter)
	tick(93)
	check(
		game.result == "spill" and game.solutions.size() == 3, "Third solution in the first mission"
	)
	tap(ui.RESUME.get_center())
	check(game.selection == 1 and game.readying, "The ferry opens The Crossing next")
	tap(ui.OPEN_BOOK.get_center())
	tick(32)
	check(game.ledger_open, "Return from The Crossing to the contracts book")
	for i in 2:
		var mission = game.catalog[i]
		check(
			game.record[mission.id].size() == mission.solution_count(),
			"Every " + mission.title + " solution from touch input"
		)
	check(game.record["new_york"].is_empty(), "New York starts with no inherited seals")
	await snap("first-six")
	check_lens()
	await check_depth_and_sound()
	await check_haptics()
	check_squall()
	print("Touch checks: ", checks - failed, " passed, ", failed, " failed")
	game.sound.mute(true)
	game.queue_free()
	for frame in 8:
		await process_frame
	await create_timer(.36).timeout
	quit(int(failed > 0))
