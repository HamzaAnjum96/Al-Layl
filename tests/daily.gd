extends SceneTree
## Play the whole calendar, including every advertised solution in each deal.
## Run after import with godot --headless --script tests/daily.gd.
const Daily = preload("res://src/runtime/daily.gd")
const EPOCH := 20796  # 2026-12-09 UTC, first day of one 12-day cycle.
const SOLUTIONS := [
	["paper", "spill", "trapped"], ["safe", "watch", "ghost"],
	["phone", "match", "smoke"], ["lead", "middle", "tail"]
]
var checks := 0
var failed := 0
var wins := 0
var g
var s


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(message)


func run() -> void:
	g = load("res://main.tscn").instantiate()
	g.persistent = false
	root.add_child(g)
	g.set_process(false)
	g.profile.last_trip = Vector3i(1, 4, 5)
	g.profile.last_room = 12
	g._rooms_left.assign([8, 3])
	var original: Dictionary = g.record.duplicate(true)
	g.command("book")
	var ui = g.hud
	check(ui.button_at(ui.transform * (ui.top_right + ui.DAILY.get_center())) == "daily", "Book")
	var today := Time.get_date_string_from_system(true)
	for down in [true, false]:
		var tap := InputEventScreenTouch.new()
		tap.position = root.get_final_transform() * ui.transform * (ui.top_right + ui.DAILY.get_center())
		tap.pressed = down
		root.push_input(tap)
	check(g.readying and g.daily.stamp in [today, Time.get_date_string_from_system(true)], "Today's deal")
	for i in Daily.DEALS.size():
		await play(i)
	check(g.record == original and not g.profile.settings.has_section("last_ferry"), "No campaign win")
	check(g.profile.last_trip == Vector3i(1, 4, 5), "Retain campaign associates")
	check(g.profile.last_room == 12 and g._rooms_left == [8, 3], "Retain campaign bookings")
	g.command("book")
	g.pick(0)
	check(not g.daily.active and g.contract == g.catalog[0], "Campaign restored")
	check(g.rounds == 3 and g.lens_stops() == [1, 2, 4] and g.solutions.is_empty(), "No modifiers")
	test_archive()
	g.sound.mute(true)
	g.queue_free()
	for frame in 8:
		await process_frame
	await create_timer(.45).timeout
	print("Daily deals: 12 played, %d wins, %d checks, %d failed" % [wins, checks, failed])
	quit(int(failed > 0))


func test_archive() -> void:
	# Exercise an isolated file so a local run can never overwrite the player's.
	var test := Daily.new()
	test.path = "user://daily_test_%d.cfg" % OS.get_process_id()
	var date := "2026-12-09"
	var c = test.deal(g.catalog[0], date)
	var attempt = g.RoundSession.new(c)
	attempt.outcome = c.find(c.endings, {"shot.paper": true})
	attempt.elapsed = 2.6
	test.complete(attempt, true)
	attempt.elapsed = 4.8
	test.complete(attempt, true)
	var fresh := Daily.new()
	fresh.path = test.path
	fresh.restore()
	fresh.deal(g.catalog[0], date)
	check(fresh.history(c) == {"paper": true}, "Daily result reloads")
	check(fresh.best("paper") == 2.6, "Best time retained")
	fresh.deal(g.catalog[0], "2026-12-13")
	check(fresh.history(c).is_empty(), "Same scene, different date")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test.path))
	DirAccess.remove_absolute(test.path + ".bak")


func route() -> Vector3i:
	match g.contract.id:
		"new_york": return Vector3i(s.grey_room, s.visitor_room, 0)
		"tokyo": return s.case.trip.roster
	return Vector3i.ZERO


func play(i: int) -> void:
	var date := Time.get_date_string_from_unix_time((EPOCH + i) * 86400)
	check(Daily.day(date) == EPOCH + i, "Date round trip")
	g.command("book")
	g.open_daily(date)
	s = g.stage
	var daily: Daily = g.daily
	var scene := i % 4
	check(g.contract.id == Daily.MISSIONS[scene] and daily.flags == Daily.DEALS[i], date)
	check(g.contract.validate().is_empty(), "Valid rules")
	var initial := route()
	if scene == 2:
		check(initial.x != initial.y, "Two suites")
	seed(537 + i)
	for j in 4:
		g._process(.11)
	g.start()
	check(s.offset == 0. and s.clock == 0., "Start timetable on Begin")
	g._process(.05)
	check(absf(s.clock - (.1 if daily.flags & Daily.FAST else .05)) < .0001, "Pace")
	g.pause(true)
	var at: float = s.clock
	g._process(.12)
	check(at == s.clock, "No challenge time passes on pause")
	g.command("photo")
	g.photo._frame(g.view_mid, g.view_mid, 10.)
	check(g.photo.scale == (2. if daily.flags & Daily.SHORT else 4.), "Inspect limit")
	g.pause(false)
	g.change_power()
	g.change_power()
	check(g.power == (1 if daily.flags & Daily.SHORT else 4), "Scope limit")
	var one: bool = (daily.flags & Daily.ONE) != 0
	check(g.rounds == (1 if one else g.catalog[scene].rounds), "Ammo")
	check(daily._banks.size() == (2 if daily.flags & Daily.FOG else 0), "Fog planes")
	if daily.flags & Daily.MOONLESS:
		check(s.rail._bay._cloud.material.get_shader_parameter("moonless"), "No crescent")
	if one:
		check(g.fire(Vector2(810, 96)) != "", "First shot")
		check(g.rounds == 0 and g.fire(Vector2(810, 96)).is_empty(), "No second shot")
	var solutions: Array = SOLUTIONS[scene] if not one else ["paper" if scene == 0 else "smoke"]
	check(g.contract.solution_count() == solutions.size(), "Advertise only possible solutions")
	check(g.catalog[scene].solution_count() == 3, "Unmodified catalog resource")
	for id in solutions:
		g.reset()
		check(route() == initial, "Retry retains route")
		match scene:
			0: ferry(id)
			1: watch(id)
			2: hotel(id)
			3: tokyo(id)
		check(g.won() and g.result == id, "%s expected %s, got %s" % [date, id, g.result])
		if g.won() and g.result == id:
			wins += 1
		check(daily.best(id) == g.session.elapsed, "Best time belongs to this ending")
		check(g.session.award.is_empty() and g.hud.primary_action() == "book", "Daily result only")
		await process_frame
	check(g.solutions.size() == solutions.size(), "Separate daily register")
	print(date, "   ", g.contract.title, "   ", daily.description(), "   ", g.solutions.keys())


func wait_for(t: float) -> void:
	var speed := 2. if g.daily.flags & Daily.FAST else 1.
	while s.clock < t - .0001 and g.result.is_empty():
		g._process(minf(.12, (t - s.clock) / speed))


func ferry(id: String) -> void:
	match id:
		"trapped":
			g.fire(Vector2(1253, 270))
			wait_for(.72)
			g.fire(Vector2(393, 698))
			wait_for(1.5)
		"spill":
			g.fire(Vector2(916, 221))
			wait_for(2.58)
			g.fire(s.crowd.letter)
		"paper":
			wait_for(3.)
			g.fire(s.crowd.letter)


func watch(id: String) -> void:
	if id == "ghost":
		wait_for(2.59)
		g.fire(Vector2(225, 634))
		wait_for(5.79)
		g.fire(Vector2(826, 642))
	else:
		wait_for(3.06)
		g.fire(s.left.position if id == "safe" else s.left.operator_at)
		wait_for(4.25)
		g.fire(s.right.position if id == "safe" else s.right.operator_at)
	wait_for(11.)


func hotel(id: String) -> void:
	if id != "smoke":
		wait_for(.8)
		var device: Vector2 = s.service.BELL if id == "phone" else s.service.box_at(0)
		g.fire(s.service.transform * device)
		wait_for(6.5)
	else:
		wait_for(23.6)
	g.fire(s.to_local(s.target.mark.to_global(Vector2(0., -48.))))


func tokyo(id: String) -> void:
	for i in 2:
		wait_for(s.case.trip.meetings[i].x + .67)
		g.aim = s.case.between()
		wait_for(s.clock + .45)
		check(s.case.known.size() == i + 1, "Both greetings required")
	var order: PackedInt32Array = s.case.trip.pair.duplicate()
	order.insert(SOLUTIONS[3].find(id), 0)
	for who in order:
		g.fire(s.cast[who].center())
		wait_for(s.clock + .70)
