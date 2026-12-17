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


func main() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	tick(26)
	await snap("briefing")
	check(game.readying and game.session.elapsed == 0., "Briefing holds the clock")
	for font in [game.hud.HEAD, game.hud.FONT]:
		check(font.get_supported_chars().contains("×"), "Zoom glyph in the bundled typeface")
	tap(game.hud.RESUME.get_center())
	tick(354)
	await snap("quay")
	var ui = game.hud
	tap(game.stage.crowd.letter)
	tap(ui.SCOPE)
	tick(23)
	check(game.power == 2, "Focus scope")
	tap(ui.SCOPE)
	tick(21)
	check(game.power == 4 and game.screen(game.aim).distance_to(game.MID) < 1., "Letter in centre")
	await snap("seal")
	tap(ui.FIRE)
	check(game.result == "paper", "Sealed letter destroyed at 4x")
	tick(8)
	await snap("shards")
	tick(110)
	tap(ui.RESUME.get_center())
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
	shoot(Vector2(402, 663))
	tick(92)
	check(game.result == "trapped", "Two-shot win")
	await snap("stopped")
	tap(ui.RESUME.get_center())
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
	check(game.stage.car._door.visible and game.stage.crowd.board > 0., "Door swings open")
	await snap("boarding")
	tick(51)
	check(not game.stage.car._door.visible and game.stage.crowd.riding, "Seated in moving sedan")
	await snap("departed")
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
	touch(ui.FIRE, true, 1)
	touch(ui.FIRE, false, 1)
	touch(torso, false)
	check(game.result == "innocent", "Second finger fires")
	tick(100)
	await snap("loss")
	tap(ui.AGAIN.get_center())
	check(game.readying and game.selection == 1, "Select next mission")
	await snap("blackout")
	tap(ui.RESUME.get_center())
	tick(463)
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
	check(resumed == rainy_frame and state() == retained, "Freeze rain and a single extinguished light")
	shoot(game.stage.tackle.loads[3].at)
	tick(108)
	check(game.result == "dark" and game.won(), "Blackout ending")
	await snap("dark")
	tap(ui.LIBRARY.get_center())
	tap(ui.PREV.get_center())
	check(
		game.readying and game.selection == 0 and game.solutions.size() == 2,
		"Return to previous progress"
	)
	print("Touch checks: ", checks - failed, " passed, ", failed, " failed")
	game.sound.mute(true)
	game.queue_free()
	for frame in 8:
		await process_frame
	await create_timer(.36).timeout
	quit(int(failed > 0))
