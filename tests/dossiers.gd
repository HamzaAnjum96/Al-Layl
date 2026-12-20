extends SceneTree
## Campaign-only awards, save migration, plate identity and print touch targets.
## Run headless or at 780×360 with GLES to save the proof images to build/.
const Book := preload("res://src/runtime/record.gd")
const Round := preload("res://src/runtime/round.gd")
const Plates := preload("res://src/ui/solution_plates.gd")
var checks := 0
var failed := 0
var game
var ui


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		failed += 1


func save_test() -> void:
	var old := ConfigFile.new()
	var path := "user://test_case_file_%d.cfg" % OS.get_process_id()
	old.set_value("sound", "muted", true)
	old.set_value("tokyo", "tail", true)
	old.set_value("new_york", "phone", true)
	old.set_value("new_york", "wrong", true)
	old.set_value("marlowe", "last_room", 8)
	old.set_value("accessibility", "reduce_flashes", true)
	check(old.save(path) == OK, "Build legacy save in a disposable file")
	var history := {}
	var profile := Book.new()
	profile.path = path
	check(profile.restore(game.catalog, history), "Mute preference survives upgrade")
	check(history.new_york == {"phone": true} and history.tokyo == {"tail": true},
		"Unlock only discovered successes")
	check(profile.last_room == 8 and profile.reduced_flashes(), "Keep settings and room")
	check(profile.dossier("new_york", "phone").is_empty(), "No invented win times")
	var count := 0
	for mission in game.catalog:
		for rule in mission.endings:
			var key: String = mission.id + " " + rule.id
			if not rule.success:
				var failure := Round.new(mission)
				failure.outcome = rule
				profile.award(failure)
				check(failure.award.is_empty(), key + " has no award")
				continue
			count += 1
			check(rule.id in Plates.ORDER[mission.id], "Art exists for " + key)
			var par: int = Book.PAR[mission.id][rule.id]
			for extra in range(mini(3, mission.rounds - par + 1)):
				for trial in 2:
					var session := Round.new(mission)
					if mission.id == "crossing" and trial == 1:
						session.flag("in.beam")
						session.flag("in.beam", false)
					session.elapsed = 12.34 - extra
					for i in par + extra:
						session.register(Vector2.ZERO, "test")
					session.outcome = rule
					profile.award(session)
					check(session.award.grade == Book.GRADES[extra], key + " stable rank")
					check(("One round" in session.award.feats) == (par + extra == 1), key + " one")
					check(("Nobody noticed" in session.award.feats)
						== (mission.id == "crossing" and trial == 0), key + " remembers beam")
					history[mission.id][rule.id] = true
	check(count == 12, "Every route included")
	profile.save(true, history, true, false)
	var reloaded := Book.new()
	reloaded.path = path
	var restored := {}
	check(reloaded.restore(game.catalog, restored) and restored == history, "Discovery round trip")
	var roll := reloaded.dossier("last_ferry", "paper")
	check(roll.best_ms == 10340 and roll.grade == "S", "Fastest run and best grade independent")
	check(roll.feats.count("One round") == 1, "Reruns never duplicate awards")
	check(not reloaded.haptics_enabled() and reloaded.reduced_flashes(), "Settings round trip")
	check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Discard test file")
	DirAccess.remove_absolute(path + ".bak")


func capture(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	ui.queue_redraw()
	for i in 2:
		await RenderingServer.frame_post_draw
	var destination := ProjectSettings.globalize_path("res://build")
	DirAccess.make_dir_recursive_absolute(destination)
	var image := root.get_texture().get_image()
	check(image.save_png(destination.path_join("dossier-" + id + ".png")) == OK, "Capture " + id)


func tap(local: Vector2, hold := 0.) -> void:
	for pressed in [true, false]:
		var finger := InputEventScreenTouch.new()
		finger.pressed = pressed
		finger.position = root.get_final_transform() * (ui.transform * local)
		root.push_input(finger)
		if pressed:
			game.book_age += hold


func solve() -> void:
	for i in 354:
		game._process(1. / 60.)
	check(game.fire(game.stage.crowd.letter) == "paper", "One-shot finish")
	check(game.session.award.grade == "S", "Award unlocked at the decisive shot")
	for i in 119:
		game._process(1. / 60.)


func opening_targets() -> void:
	var training: Rect2 = Rect2(game.opening.TRAIN.position + ui.bottom_left, game.opening.TRAIN.size)
	for age in [0., .11, .21, .42]:
		game.book_age = age
		for i in game.catalog.size():
			var tile: Rect2 = ui._moving_tile(i)
			var upper := tile.position + Vector2(44., -10.)
			var lower := tile.end - Vector2(44., 6.)
			check(not tile.grow(6.).intersects(training), "Card clears training during entry")
			check(ui.button_at(ui.transform * upper).is_empty(), "Empty margin stays inert")
			check(ui.button_at(ui.transform * lower) == "pick_%d" % i, "Follow card during entry")


func print_targets() -> void:
	# The headless window starts at 64 × 64. Resize it to real test surfaces.
	# A rendered run keeps the requested physical window throughout.
	var original := root.size
	var sizes := [Vector2i(568, 320), Vector2i(780, 360), Vector2i(1024, 768)]
	for pixels in sizes if DisplayServer.get_name() == "headless" else [original]:
		root.size = pixels
		for left in [false, true]:
			game.options.left = left
			var inset := Vector2i(pixels.x * (.02 if left else .071), pixels.y * .026)
			var available: Vector2i = pixels - Vector2i(pixels.x * .091, pixels.y * .062)
			game._layout_safe_area(Rect2i(DisplayServer.window_get_position() + inset, available))
			var scale: Vector2 = (root.get_final_transform() * ui.transform).get_scale()
			for age in [.04, 1.]:
				for i in game.catalog.size():
					game.book_age = age
					var tile: Rect2 = ui._moving_tile(i)
					check(ui.button_at(ui.transform * tile.get_center()) == "pick_%d" % i,
						"Complete cards still open the briefing")
					var mission = game.catalog[i]
					var slot := 0
					for n in mission.endings.size():
						if not mission.endings[n].success:
							continue
						var rect := Plates.place(tile.position, mission.solution_count(), slot)
						slot += 1
						# Reach just past each edge of the printed image in screen
						# pixels. Hold while the card rises, then release in place.
						var edge := rect.size * .5 + Vector2(2., 3.) / scale
						for offset in [Vector2.ZERO, Vector2(-edge.x, 0), Vector2(edge.x, 0),
								Vector2(0, -edge.y), Vector2(0, edge.y + 1. / scale.y)]:
							game.book_age = age
							tap(rect.get_center() + offset, .12)
							check(game.ledger_open and game.exhibit == Vector2i(i, n),
								"Print %s %s left=%s age=%s offset=%s" % [
									mission.endings[n].id, pixels, left, age, offset])
							if not game.ledger_open:
								return
							game.command("close_print")
	root.size = original


func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	ui = game.hud
	game.set_process(false)
	game.sound.mute(true)
	save_test()
	check(Plates.target(1, 1) == "Target met", "No duplicate advice at par")
	check(Plates.target(1, 2) == "Target met", "A more efficient shot qualifies too")
	check(Plates.target(2, 1) == "S rank in 1 shot", "Explain the one-shot route")
	check(Plates.target(4, 3) == "S rank in 3 shots", "Explain the three-shot route")
	game.command("book")
	opening_targets()
	game.book_age = 1.
	var tile: Rect2 = ui.tile_rect(0)
	game.command("print_0_2")
	check(game.exhibit.x < 0, "Reject attempts to reveal hidden cards")
	await capture("blank")
	tap(tile.get_center())
	tap(ui.RESUME.get_center() + ui.bottom_right)
	solve()
	await capture("first")
	check("One round" in game.session.award.feats, "Rendering the score preserves the feat")
	tap(ui.AGAIN.get_center() + ui.bottom_right)
	check(game.result == "" and game.session.award.is_empty(), "Replay starts a clean run")
	solve()
	tap(ui.RESUME.get_center() + ui.bottom_right)
	check(game.selection == 1 and game.readying, "Next reaches the Crossing")
	game.command("book")
	game.book_age = 1.
	await capture("earned")
	var blank := Plates.place(ui.tile_rect(0).position, 3, 0)
	tap(blank.get_center())
	check(game.ledger_open and game.exhibit.x < 0, "A blank next to an earned print stays inert")
	for i in game.catalog.size():
		var mission = game.catalog[i]
		if not game.record.has(mission.id):
			game.record[mission.id] = {}
		var slot := 0
		for n in mission.endings.size():
			var rule = mission.endings[n]
			if not rule.success:
				continue
			game.record[mission.id][rule.id] = true
			var bounds := Plates.place(ui.tile_rect(i).position, mission.solution_count(), slot)
			tap(bounds.get_center())
			check(game.exhibit == Vector2i(i, n), "Open the specific print for " + rule.id)
			if rule.id in ["paper", "phone"]:
				await capture(rule.id)
			if slot % 2:
				tap(ui.RETURN.get_center())
			else:
				game._back()
			check(game.ledger_open and game.exhibit.x < 0, "Back returns to the same book")
			slot += 1
	await capture("complete")
	print_targets()
	game.queue_free()
	for frame in 8:
		await process_frame
	await create_timer(.35).timeout
	print("Dossier checks: %d failed: %d" % [checks, failed])
	quit(int(failed > 0))
