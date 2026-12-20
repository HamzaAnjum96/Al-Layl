extends SceneTree
## Drive the hidden on-device test with a controlled wall clock so percentile
## math and cancellation can be checked without asserting desktop frame speed.
const Timing = preload("res://src/runtime/benchmark.gd")
var game
var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_final_transform() * (game.hud.transform * at)
	event.pressed = pressed
	root.push_input(event)


func tap(point: Vector2) -> void:
	touch(point, true)
	touch(point, false)


func title() -> void:
	var at: Vector2 = game.hud.top_center + Vector2(800, 94)
	tap(at)
	check(not game.benchmark, "A normal tap keeps the ledger open")
	touch(at, true)
	var release := Time.get_ticks_msec() + 2020
	while Time.get_ticks_msec() < release:
		await process_frame
	touch(at, false)
	check(game.benchmark != null, "Holding Contracts opens timing")


func run() -> void:
	var sample := PackedFloat64Array()
	for i in range(300, 0, -1):
		sample.append(i)
	var stats := Timing.distribution(sample)
	check(stats.median == 150.5 and stats.p95 == 285., "Median and nearest-rank P95")
	check(stats.slowest_1pct == 299., "Mean of the three longest frames")
	var slower := stats.duplicate()
	slower.p95 *= 1.06
	check(Timing.change(slower, stats) == 6., "Compare all metrics, including the tail")
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	game.pick(2)
	game.command("book")
	game.profile.last_room = 11
	game.profile.last_trip = Vector3i(2, 4, 1)
	game.record[game.contract.id]["smoke"] = true
	var rooms: Array = game._rooms_left.duplicate()
	var ledger: Dictionary = game.record.duplicate(true)
	var profile = game.profile
	await title()
	if not game.benchmark:
		quit(1)
		return
	var test = game.benchmark
	var run_button: Vector2 = game.hud.middle + Timing.RUN.get_center()
	tap(run_button)
	check(test.running and not game.persistent, "Only Run enters simulation")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not test.running and test.rows.is_empty(), "Focus loss discards partial measurements")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(game.ledger_open and game.selection == 2, "Return to the correct contract")
	tap(run_button)
	game._back()
	check(not test.running and not game.paused, "Android Back cancels timing")
	tap(run_button)
	test.set_process(false)
	var clock := 0
	for segment in 8:
		var expected: int = 4 if segment % 2 else 1
		check(game.contract.id == Timing.ROUTES[segment / 2], "Catalog ID")
		check(game.power == expected, "Camera power")
		var clear := true
		for f in Timing.WARM + Timing.FRAMES + 1:
			clock += 60000 if f <= Timing.WARM else 16500
			test._sample(clock)
			if segment == 1 and game.sight == "body":
				clear = false
			if not test.running:
				break
		if segment == 1:
			check(clear, "No hold-fire warning over the deckhand")
		check(test.rows.size() == segment + 1, "Complete measurement " + test._warning)
		if test.rows.size() < segment + 1:
			break
		var row: Dictionary = test.rows[segment]
		check(row.frames == 300 and row.zoom == expected, "300 measured frames at the chosen zoom")
		for key in Timing.STATS:
			check(row[key] == 16.5, "Discard slow warm-up frames")
		await process_frame
	check(game.ledger_open and not game.paused and game.readying, "Restore ledger without playback")
	check(game.record == ledger and game.profile == profile, "No benchmark progress in player profile")
	check(game._rooms_left == rooms and profile.last_room == 11, "No consumed booking")
	check(profile.last_trip == Vector3i(2, 4, 1), "Tokyo route intact")
	tap(run_button)
	check(test.previous.size() == 8 and test.rows.is_empty(), "Repeat keeps comparison data")
	tap(game.hud.PAUSE + game.hud.top_right)
	check(not test.running, "On-screen Pause cancels")
	tap(game.hud.middle + Timing.EXIT.get_center())
	check(not game.benchmark and game.hud.game == game, "Return to live controls")
	game.open_daily("2026-09-03")
	game.command("book")
	await title()
	tap(run_button)
	check(not game.daily.active, "Daily modifiers are separate from the test")
	game._back()
	check(game.daily.stamp == "2026-09-03", "Restore the daily briefing")
	game._back()
	game.sound.mute(true)
	game.queue_free()
	for i in 6:
		await process_frame
	await create_timer(.65).timeout
	print("Frame timing checks: ", checks, " failed: ", failures)
	quit(int(failures > 0))
