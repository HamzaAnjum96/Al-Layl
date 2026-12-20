extends "res://tests/phone.gd"
## Uses a disposable progress file. Works headless and as a touch replay at
## 780×360 or 1024×768. The campaign is always exactly four contracts.
var path := "user://first_watch_%d.cfg" % OS.get_process_id()


func boot() -> void:
	game = load("res://main.tscn").instantiate()
	game.profile.path = path
	root.add_child(game)
	game.set_process(false)
	game.sound.mute(true)
	ui = game.hud
	pixels = root.size
	var notch := Vector2i(pixels.x*.04, pixels.y*.02)
	game._layout_safe_area(Rect2i(DisplayServer.window_get_position()+notch, pixels-2*notch))


func advance(seconds: float) -> void:
	while seconds > .00001:
		var step := minf(.05, seconds)
		game._process(step)
		seconds -= step


func trigger(at: Vector2) -> void:
	tap(game.screen(at))
	tap(ui.transform * ui.fire_at())


func drills() -> void:
	check(game.readying and game.contract == game.opening.PRACTICE, "Fresh save sees the perch")
	check(game.catalog.size()==4 and not game.catalog.has(game.contract), "Practice stays separate")
	check(game.contract.validate().is_empty(), "Practice validates")
	tap(game.view_mid)
	check(not game.readying and game.stage.porter.visible, "Tap skips the opening animation")
	advance(.55)
	var urn := Vector2(738,544)
	var stage = game.stage
	check(stage.bell.pick(Vector2(1141,498))=="", "The closed shade masks the full hammer")
	tap(game.screen(urn))
	tap(ui.transform * ui.lens_at())
	advance(.8)
	check(game.power==2 and stage.inspected < INF, "Live controls magnify the urn")
	check(stage.sight(urn)=="body", "The porter blocks the shot before the urn")
	tap(ui.transform * (ui.top_right + ui.PAUSE))
	var t: float = stage.clock
	advance(1.)
	check(game.paused and stage.clock==t, "Pause preserves the hold-fire lesson")
	tap(ui.transform * (ui.top_right + ui.PAUSE))
	trigger(urn)
	check(game.result=="civilian" and stage.wound < INF and not stage.pot.broken, "Hit before failure")
	advance(1.75)
	tap(ui.transform * (ui.bottom_right + ui.AGAIN.get_center()))
	check(not game.readying and game.result=="" and stage.wound==INF, "Restart after a mistake")
	for hammer in [false,true]:
		tap(game.screen(urn))
		tap(ui.transform * ui.lens_at())
		advance(3.7)
		check(stage.sight(urn)=="lens", "Porter moves away on one plane")
		trigger(urn)
		check(stage.pot.broken and game.result=="", "Urn releases the screen")
		advance(1.)
		check(stage.bell.lift==1., "Screen rolls up")
		if hammer:
			tap(ui.transform * ui.lens_at())
			advance(.5)
			tap(ui.transform * ui.lens_at())
			advance(.5)
			var head: Vector2 = stage.bell.hammer * Vector2(0,stage.bell.ARM)
			trigger(head)
			check(stage.pending and game.result=="", "The hammer earns nothing before contact")
			advance(.44)
		else:
			trigger(Vector2(920,512))
		var route := "swing" if hammer else "direct"
		check(game.result==route and game.won(), "Practice solution " + route)
		check(not game.record.has("training") and game.session.award.is_empty(), "No campaign awards")
		advance(1.75)
		if not hammer:
			tap(ui.transform * (ui.bottom_right + ui.AGAIN.get_center()))
	tap(ui.transform * (ui.bottom_right + ui.RESUME.get_center()))
	check(game.contract==game.catalog[0] and game.readying, "Continue to first campaign brief")
	tap(ui.transform * (ui.top_right + ui.OPEN_BOOK.get_center()))
	tap(ui.transform * (ui.bottom_left + game.opening.TRAIN.get_center()))
	check(game.contract==game.opening.PRACTICE and not game.readying, "Practice from the book")
	tap(ui.transform * (ui.top_right + game.opening.SKIP.get_center()))
	check(game.ledger_open and game.contract==game.catalog[0], "Skip back to same book")
	game.open_daily("2026-12-09")
	var flags: int = game.daily.flags
	tap(ui.transform * (ui.top_right + ui.OPEN_BOOK.get_center()))
	tap(ui.transform * (ui.bottom_left + game.opening.TRAIN.get_center()))
	check(game.contract == game.opening.PRACTICE and not game.daily.active,
		"Practice never inherits the daily restrictions")
	tap(ui.transform * (ui.top_right + game.opening.SKIP.get_center()))
	game._back()
	check(game.readying and not game.ledger_open and game.daily.stamp == "2026-12-09"
		and game.daily.flags == flags and game.rounds == 1, "Training preserves the daily briefing")


func dispatches() -> void:
	for i in game.catalog.size():
		game.pick(i)
		var play: Vector2 = ui.transform * (ui.bottom_right + ui.RESUME.get_center())
		tap(play)
		check(game.readying and game.opening.letter, "First dispatch for " + game.contract.id)
		advance(.55)
		check(game.session.elapsed == 0., "Reading spends no time")
		if i==0:
			game._back()
			check(game.readying and not game.opening.letter, "Back to the briefing")
			tap(play)
		tap(game.view_mid)
		check(not game.readying and not game.opening.letter and game.rounds==game.contract.rounds,
			"Dismissal starts play without firing")
		game.reset(true)
		tap(play)
		check(not game.readying and not game.opening.letter, "No duplicate dispatch on replay")
		game.reset(true)


func check_relaunch() -> void:
	# A pre-training version may have a route and no opening marker.
	var legacy := ConfigFile.new()
	legacy.set_value("last_ferry", "paper", true)
	check(legacy.save(path) == OK, "Create legacy profile")
	boot()
	check(game.contract == game.catalog[1] and game.record.last_ferry.has("paper"),
		"A legacy player keeps the next contract and the letter")
	game.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")

	boot()
	tap(game.view_mid)
	tap(ui.transform * (ui.top_right + ui.PAUSE))
	tap(ui.transform * (ui.top_right + ui.MUTE.get_center()))
	tap(ui.transform * (ui.bottom_center + ui.PAUSE_FLASHES.get_center()))
	check(game.paused and game.muted and game.impact.reduced, "Save preferences during training")
	game.free()
	boot()
	check(game.contract == game.opening.PRACTICE and game.readying and game.muted
		and game.impact.reduced, "Settings alone never count as skipping the lesson")
	if game.contract == game.opening.PRACTICE:
		tap(game.view_mid)
		tap(game.screen(Vector2(738, 544)))
		tap(ui.transform * ui.lens_at())
		advance(3.7)
		trigger(Vector2(738, 544))
		advance(1.)
		trigger(Vector2(920, 512))
		check(game.won(), "Ring the bell before leaving directly from the result")
	game.free()
	boot()
	check(game.contract == game.catalog[0] and game.readying and game.muted
		and game.impact.reduced, "The bell is remembered without pressing Continue")
	game.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")


func main() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	check_relaunch()
	boot()
	tap(ui.transform * (ui.top_right + game.opening.SKIP.get_center()))
	check(game.readying and game.contract==game.catalog[0], "Skip straight from title to campaign")
	game.free()
	boot()
	check(game.readying and game.contract == game.catalog[0], "Deliberate skip survives relaunch")
	game.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	boot()
	drills()
	dispatches()
	game.free()
	boot()
	check(game.contract==game.catalog[0] and game.readying, "A returning player bypasses training")
	game.start()
	check(not game.readying, "Read dispatches survive relaunch")
	check(not game.sound._music.playing, "Silent start defers music")
	game.pause(true)
	game.sound.mute(false)
	check(game.sound._music.stream_paused, "Unmuting in pause leaves the new score paused")
	game.pause(false)
	check(game.sound._music.playing and not game.sound._music.stream_paused
		and game.sound._location.playing and game.sound._rain.playing,
		"Resume starts the current score, location and rain")
	game.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	for i in 6:
		await process_frame
	# Give the dummy audio mixer a chance to retire the last environment.
	await create_timer(.45).timeout
	print("First watch checks: %d failed: %d" % [checks, failed])
	quit(int(failed > 0))
