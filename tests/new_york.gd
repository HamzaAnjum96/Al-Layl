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


func touch(pos: Vector2, press: bool, index := 0) -> void:
	var finger := InputEventScreenTouch.new()
	finger.index = index
	finger.position = pos
	finger.pressed = press
	root.push_input(finger, true)


func tap(pos: Vector2) -> void:
	touch(pos, true)
	touch(pos, false)


func run_for(seconds: float) -> void:
	for i in roundi(seconds * 20.):
		game._process(.05)


func select_room(n: int) -> void:
	var rect: Rect2 = game.hud.DIRECTORY
	var cell := Vector2(n % 6 + .5, n / 6 + .5)
	tap(rect.position + cell * rect.size / Vector2(6, 4))
	check(game.aim.distance_to(game.stage.center(n)) < .01, "Directory pans to %s" % n)


func pixels() -> PackedByteArray:
	for i in 2:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_data()


func winner(id: String) -> void:
	tap(game.hud.FIRE)
	check(game.last_kind == "mark" and game.result == id and game.won(), "Correct route " + id)
	check(game.impact.active, "Decisive frame at the window")
	run_for(1.65)


func main() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	tap(game.hud.PREV.get_center())
	run_for(.75)
	check(game.selection == 2 and game.contract.id == "new_york", "Third contract")
	var s = game.stage
	var t = s.target
	var cues: Array[String] = []
	s.cue.connect(func(id, _at): cues.append(id))
	await snap("nyc-brief")
	tap(game.hud.RESUME.get_center())
	check(not game.readying and s.rooms.size() == 24 and game.rounds == 5, "Start with 24 suites")
	check(not t.mark.visible and not t.guest.visible, "Target starts behind the jamb")
	var a: int = t.index
	var rooms := 0
	for r in s.rooms:
		if r.motif == "suite":
			rooms += 1
		check(s.room_at(s.center(r.index)) == r, "Panes share hit geometry")
	check(rooms == 2, "Two rooms fit the dossier")
	run_for(5.)
	await snap("nyc-wide")
	tap(s.center(a))
	for power in [2, 4, 8]:
		tap(game.hud.SCOPE)
		run_for(.65)
		check(game.zoom == power and game.power == power, "Discrete scope stop %s" % power)
		check(game.sight == "", "No aim assist over the visitor")
		if power == 4:
			await snap("nyc-4x")
	check(t.guest.visible and not t.mark.visible, "Fedora in the right room")
	await snap("nyc-visitor")
	tap(game.hud.FIRE)
	check(game.result == "wrong", "Visitor is a losing shot")
	run_for(1.6)
	tap(game.hud.RESUME.get_center())
	check(game.result == "" and s.target.index == a, "Retries keep the original room")
	t = s.target
	for i in 100:
		game._process(.05)
		check(not t.mark.visible, "No premature appearance")
	tap(s.service.box_at(a / 6))
	tap(game.hud.FIRE)
	check(game.last_kind == "fuse" and "breaker" in cues and not t.lit, "Floor fuse")
	for i in 24:
		check(s.rooms[i].lit == (i / 6 != a / 6), "Only one floor goes dark")
	for i in 32:
		game._process(.05)
		check(not (t.guest.visible and t.mark.visible), "Cross the jamb before swapping guests")
	await snap("nyc-dark")
	tap(game.hud.SCOPE)
	run_for(.65)
	for i in 24:
		select_room(i)
	select_room(a)
	tap(game.hud.SCOPE)
	run_for(.65)
	tap(game.hud.SCOPE)
	run_for(4.55)
	check(
		t.mark.visible and t.open > .97 and t._flare > .5 and "match" in cues,
		"Match illuminates open sash"
	)
	await snap("nyc-match")
	tap(game.hud.CASE_FILE.get_center())
	check(game.paused, "Open case file")
	await snap("nyc-file")
	var paused: PackedByteArray = await pixels()
	var at: float = s.clock
	run_for(1.)
	check(at == s.clock and paused == await pixels(), "Frozen scene, optics and match during pause")
	tap(game.hud.CONTINUE.get_center())
	check(not game.paused and game.power == 8 and game.rounds == 4, "Resume at 8× without a reset")
	winner("match")
	await snap("nyc-win")
	tap(game.hud.AGAIN.get_center())
	check(
		game.result == "" and s.target.index != a and s.service.mask == 15,
		"New solution changes address"
	)
	t = s.target
	run_for(1.)
	tap(s.service.BELL)
	tap(game.hud.FIRE)
	check(
		game.last_kind == "phone" and not s.service.connected and "ring" in cues, "Ring the suite"
	)
	run_for(4.3)
	tap(s.center(t.index))
	for i in 3:
		tap(game.hud.SCOPE)
	run_for(1.)
	check(t.mark.visible and t.mark.on_call() and t.interior._off_hook, "Lift the receiver")
	await snap("nyc-call")
	run_for(5.3)
	check(not t.mark.on_call() and not t.interior._off_hook, "Return the receiver")
	winner("phone")
	game.reset()
	t = s.target
	run_for(15.95)
	check(
		s.street.train_rect().has_point(s.center(22)) and "rail" in cues,
		"Train arrives after warning"
	)
	await snap("nyc-train")
	check(
		game.fire(s.center(22)) == "train" and s.rooms[22].glass.marks.is_empty(),
		"Steel stops the shot"
	)
	run_for(7.65)
	check(t.mark.visible and t.route == "wait", "Natural break after train")
	var miss: Vector2 = t.position + Vector2(7, 9)
	check(game.fire(miss) == "glass" and t.glass.marks.size() == 1, "Miss breaks glazing")
	run_for(2.)
	check(not t.mark.visible, "Smoker left through the side")
	run_for(13.45)
	check(t.mark.visible and t.mark.position.y == 94., "Second opportunity, same plane")
	tap(s.center(t.index))
	for i in 3:
		tap(game.hud.SCOPE)
	run_for(1.5)
	await snap("nyc-smoke")
	winner("smoke")
	check(game.solutions.size() == 3, "All solutions tracked")
	game.reset()
	t = s.target
	run_for(5.3)
	var guest = s.rooms[4]
	check(
		(
			game.fire(guest.position + guest.guest.position + Vector2(0, -48)) == "body"
			and game.result == "innocent"
		),
		"A civilian is protected"
	)
	game.reset()
	check(game.fire(Vector2(331, 252)) == "neon" and s.hotel.blade_power < 1., "Neon goes out")
	run_for(1.)
	var r = s.rooms[0]
	check(
		game.fire(r.position + r.interior.fixture) == "lamp" and not r.lit,
		"Independent lamp failure"
	)
	run_for(1.)
	check(
		game.fire(s.service.box_at(0)) == "fuse" and s.target.lit, "Wrong floor remains recoverable"
	)
	run_for(1.)
	check(
		game.fire(Vector2(780, 690)) == "neon" and s.hotel.marquee_power == 0., "Marquee goes out"
	)
	run_for(1.)
	game.fire(Vector2(1455, 100))
	run_for(1.1)
	check(game.result == "spent", "Ammunition exhausted")
	game.reset()
	check(
		s.hotel.blade_power == 1. and s.hotel.marquee_power == 1. and s.rooms[0].lit,
		"All damage resets"
	)
	s.advance(95.6)
	game.session.advance(95.6, false)
	run_for(.6)
	check(game.result == "timeout", "Hotel deadline")
	game.reset(true)
	game.command("book")
	run_for(.6)
	await snap("nyc-book")
	game.command("book")
	game.pick(0)
	check(
		game.contract.max_power == 4 and game.film.get_shader_parameter("optic_scale") == 1.,
		"Leave the hotel lens behind"
	)
	print("NYC checks: ", checks, " failed: ", failed)
	game.queue_free()
	for i in 6:
		await process_frame
	await create_timer(.65).timeout
	quit(int(failed > 0))
