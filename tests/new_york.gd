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
	var cell := Vector2(n % 4 + .5, n / 4 + .5)
	tap(rect.position + cell * rect.size / Vector2(4, 6))
	check(game.aim.distance_to(game.stage.center(n)) < .01, "Directory pans to %s" % n)


func room_point(room, local: Vector2) -> Vector2:
	return room.position + local * room.scale


func pixels() -> PackedByteArray:
	for i in 2:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_data()


func check_outage(s) -> void:
	check(not s.service.powered and s.service.connected, "Hotel dark, phone line still live")
	check(
		s.hotel.marquee_power == 0. and s.hotel.blade_power == 0. and s.hotel.dark_lamps() == 15,
		"Outage extinguishes the marquee and all four entrance lamps"
	)
	var street = s.street.get_node("MarloweAvenue")
	check(
		street.marquee == 0. and street.blade == 0. and street.dark_lamps == 15,
		"No reflection from unpowered fixtures"
	)
	for i in 24:
		check(not s.rooms[i].lit and not s.shades[i].lit, "Suite %d and annex are dark" % i)


func check_repair(s) -> void:
	check(s.service.powered and s.service.connected, "Replay restores the grid and phone line")
	check(
		s.hotel.marquee_power == 1. and s.hotel.blade_power == 1. and s.hotel.dark_lamps() == 0,
		"Replay restores all entrance lights"
	)
	for i in 24:
		check(s.rooms[i].lit and s.shades[i].lit, "Suite %d and annex have power again" % i)


func mean_luma(frame: Image, area: Rect2i) -> float:
	var total := 0.
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			total += frame.get_pixel(x, y).get_luminance()
	return total / area.get_area()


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
	check(s.shades.size() == 24, "Each suite has a curtained annex")
	var rooms := 0
	for r in s.rooms:
		if r.motif == "suite":
			rooms += 1
		var index: int = r.index
		var origin := Vector2(575 + 116 * (index % 4), 155 + 85 * (index / 4))
		check(
			r.position.is_equal_approx(origin) and r.scale.is_equal_approx(Vector2(.6, .6))
			and s.center(index).is_equal_approx(room_point(r, Vector2(54, 44))),
			"Room %d uses the visible grid" % index
		)
		check(s.room_at(s.center(index)) == r, "Panes share hit geometry")
		var shade_center: Vector2 = s.annex_at(index) + Vector2(15.5, 26.4)
		check(
			s.suite_at(shade_center) == r and s.room_at(shade_center) == null
			and s.focus_label(shade_center) == s.focus_label(s.center(index))
			and s.shades[index].lit == r.lit and not s.shades[index].torn,
			"Annex %d is distinct and starts on the same circuit" % index
		)
	check(rooms == 2, "Two rooms fit the dossier")
	run_for(5.)
	await snap("nyc-wide")
	var lit := root.get_texture().get_image()
	check(
		s.service.LINE == 2 and s.service.lookup(s.service.BELL) == s.service.LINE,
		"The switchboard is separate from the pair of transformers"
	)
	for i in 2:
		check(s.service.lookup(s.service.box_at(i)) == i, "Transformer %d has its own hit area" % i)
	tap(s.center(a))
	for power in [2, 4, 8, 12]:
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
	tap(s.service.box_at(0))
	tap(game.hud.FIRE)
	check(game.last_kind == "fuse" and cues.count("breaker") == 1, "First transformer opens circuit")
	check_outage(s)
	for i in 32:
		game._process(.05)
		check(not (t.guest.visible and t.mark.visible), "Cross the jamb before swapping guests")
	check(game.zoom == 1., "Review the whole dark hotel")
	await snap("nyc-dark")
	var dark := root.get_texture().get_image()
	# Read broad patches, keeping the wet road sample below the passing cab.
	var samples := {
		"Marquee": Rect2i(685, 667, 230, 29),
		"Lobby": Rect2i(720, 709, 160, 43),
		"Reflection": Rect2i(720, 820, 160, 35)
	}
	for label in samples:
		var area: Rect2i = samples[label]
		var drop := mean_luma(lit, area) - mean_luma(dark, area)
		print(label, " light change Δ", roundi(drop * 255.))
		check(drop > .07, label + " visibly darkens when the feed trips")
	tap(game.hud.SCOPE)
	run_for(.65)
	for i in 24:
		select_room(i)
	select_room(a)
	tap(game.hud.SCOPE)
	run_for(.65)
	tap(game.hud.SCOPE)
	run_for(.65)
	tap(game.hud.SCOPE)
	run_for(3.9)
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
	check(not game.paused and game.power == 12 and game.rounds == 4, "Resume at 12× without a reset")
	winner("match")
	await snap("nyc-win")
	tap(game.hud.AGAIN.get_center())
	check(game.result == "" and s.target.index != a, "New solution changes address")
	check_repair(s)
	t = s.target
	run_for(1.)
	tap(s.service.BELL)
	tap(game.hud.FIRE)
	check(
		game.last_kind == "phone" and not s.service.connected and s.service.powered and "ring" in cues,
		"Ring the suite without cutting power"
	)
	run_for(4.3)
	tap(s.center(t.index))
	for i in 4:
		tap(game.hud.SCOPE)
	run_for(1.)
	check(
		game.zoom == 12 and t.mark.visible and t.mark.on_call() and t.interior._off_hook,
		"Inspect the receiver at 12×"
	)
	await snap("nyc-call")
	run_for(5.3)
	check(not t.mark.on_call() and not t.interior._off_hook, "Return the receiver")
	winner("phone")
	game.reset()
	t = s.target
	run_for(15.95)
	check(
		s.street.train_rect().has_point(s.center(17)) and "rail" in cues,
		"Train arrives after warning"
	)
	await snap("nyc-train")
	check(
		game.fire(s.center(17)) == "train" and s.rooms[17].glass.marks.is_empty(),
		"Steel stops the shot"
	)
	run_for(7.65)
	check(t.mark.visible and t.route == "wait", "Natural break after train")
	var sill_y: float = t.mark.position.y
	var pose_scale: Vector2 = t.mark.scale
	check(
		pose_scale.x > 1.5 and sill_y > t.size.y + 30.,
		"Window frames the smoker above the waist"
	)
	var miss := room_point(t, Vector2(7, 9))
	check(game.fire(miss) == "glass" and t.glass.marks.size() == 1, "Miss breaks glazing")
	run_for(2.)
	check(not t.mark.visible and t.mark.position.x > t.size.x, "Smoker left through the side")
	run_for(13.45)
	check(
		t.mark.visible and is_equal_approx(t.mark.position.y, sill_y)
		and t.mark.scale.is_equal_approx(pose_scale),
		"Second opportunity, same plane"
	)
	tap(s.center(t.index))
	for i in 4:
		tap(game.hud.SCOPE)
	run_for(1.5)
	await snap("nyc-smoke")
	winner("smoke")
	check(game.solutions.size() == 3, "All solutions tracked")
	game.reset()
	var tank := Vector2(680, 42)
	var sky := Vector2(800, 12)
	check(s.hotel.roof_at(tank) and game.fire(tank) == "metal", "Water tank catches the shot")
	run_for(1.)
	check(not s.hotel.roof_at(sky) and game.fire(sky) == "air", "No invisible wall above the roof")
	game.reset()
	t = s.target
	run_for(5.3)
	var guest = s.rooms[4]
	check(
		(
			game.fire(room_point(guest, guest.guest.transform * Vector2(0, -48))) == "body"
			and game.result == "innocent"
		),
		"A civilian is protected"
	)
	game.reset()
	# The narrow window is a separate surface, even on an occupied suite.
	var annex: Vector2 = s.annex_at(s.target.index) + Vector2(15.5, 26.4)
	check(
		game.fire(annex) == "curtain" and s.shades[s.target.index].torn
		and s.target.glass.marks.is_empty() and game.result == "",
		"Cut a curtain without breaking the neighboring sash"
	)
	for i in 24:
		check(s.shades[i].torn == (i == s.target.index), "Curtain damage stays local")
	game.reset()
	check(not s.shades[s.target.index].torn, "Retry repairs the curtains")
	# Inspect the pair at 4×, then hit the second transformer through the lens.
	var bank: Vector2 = s.service.box_at(0).lerp(s.service.box_at(1), .5)
	tap(bank - Vector2(3, 21))
	for i in 2:
		tap(game.hud.SCOPE)
	run_for(1.)
	check(game.zoom == 4. and s.service.lookup(game.aim) == 0, "Inspect the bank at 4×")
	await snap("nyc-utility")
	var trips := cues.count("breaker")
	tap(game.screen(s.service.box_at(1)))
	tap(game.hud.FIRE)
	check(game.last_kind == "fuse" and cues.count("breaker") == trips + 1, "Second transformer")
	check_outage(s)
	for i in 2:
		run_for(1.3)
		check(
			game.fire(s.service.box_at(i)) == "metal" and cues.count("breaker") == trips + 1,
			"An unpowered transformer cannot trip the grid twice"
		)
	run_for(1.3)
	check(
		game.fire(s.service.BELL) == "phone" and not s.service.powered and not s.service.connected,
		"The independent switchboard still works in the dark"
	)
	game.reset()
	check_repair(s)
	check(game.fire(Vector2(573, 695)) == "neon" and s.hotel.blade_power < 1., "Neon goes out")
	run_for(1.)
	var r = s.rooms[0]
	check(
		game.fire(room_point(r, r.interior.fixture)) == "lamp"
		and not r.lit and not s.shades[0].lit and s.shades[1].lit,
		"Independent lamp failure"
	)
	run_for(1.)
	check(
		game.fire(s.service.BELL) == "phone" and s.target.lit, "A broken lamp leaves the phone intact"
	)
	run_for(1.)
	check(
		game.fire(Vector2(800, 682)) == "neon" and s.hotel.marquee_power == 0., "Marquee goes out"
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
