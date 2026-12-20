extends "res://tests/phone.gd"
## Run at 780×360 and 1024×768. The real touch path is exercised with a
## simulated cutout. The comparison at 60 and 30 Hz runs the same 12 wins.
const Options = preload("res://src/runtime/options.gd")
const Sheet = preload("res://src/ui/control_plate.gd")
var rate := 60


func advance(seconds: float) -> void:
	while seconds > .00001:
		var frame := minf(1. / rate, seconds)
		game._process(frame)
		seconds -= frame


func press_support(down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 1
	event.position = root.get_final_transform() * (ui.transform * ui.steady_at())
	event.pressed = down
	root.push_input(event)


func dial() -> void:
	tap(ui.transform * ui.lens_at())


func trigger() -> void:
	tap(ui.transform * ui.fire_at())


func aim_and_fire(at: Vector2) -> void:
	# On a tall tablet a 1× shot at the opposite edge may be out of view.
	if not Rect2(Vector2.ZERO, game.view_size).has_point(game.screen(at)):
		tap(game.screen(game.MID))
	tap(game.screen(at))
	trigger()


func expect_win(id: String) -> void:
	check(game.won() and game.result == id, "%d Hz %s ended %s" % [rate, id, game.result])


func settings() -> void:
	var opt = game.options
	check(not opt.left and not opt.large and not opt.sway and not opt.saver, "Default kit")
	check(ui.fire_at() == ui.bottom_right + ui.FIRE, "Unchanged right-handed grip")
	var before: float = game.time
	tap(ui.transform * (ui.top_right + ui.PAUSE))
	tap(ui.transform * (ui.bottom_center + Sheet.OPEN.get_center()))
	check(game.paused and opt.opened, "Open controls from pause")
	for row in 4:
		tap(ui.transform * (ui.middle + Sheet.choice(row, 1).get_center()))
		check(opt.get(opt.KEYS[row]), "Select " + opt.KEYS[row])
	advance(.4)
	check(Engine.max_fps == 30 and before == game.time, "Battery saver leaves attempt frozen")
	var path := "user://options-%s.cfg" % OS.get_process_id()
	opt.save(path)
	var loaded = Options.new()
	loaded.restore(path)
	DirAccess.remove_absolute(path)
	for key in opt.KEYS:
		check(loaded.get(key) == true, "Restore " + key)
	loaded.leave()
	game._back()
	check(not opt.opened and game.paused, "Back keeps pause")
	tap(ui.transform * (ui.bottom_center + ui.CONTINUE.get_center()))
	check(not game.paused and before == game.time, "No reset on resume")
	check(ui.fire_at().x < 160. and ui.lens_at().x < 330., "Grip on left")
	check(ui.fire_radius() > 85., "Large trigger")
	check(ui.play_button(ui.fire_at() + Vector2(0, -98)) == "fire", "Larger touch area")
	check(ui.play_button(ui.bottom_right + ui.FIRE) == "aim", "No hidden fire")
	check(ui.play_button(ui.steady_at()) == "aim", "No steady at 1×")


func breathe() -> void:
	var opt = game.options
	advance(.75)
	check(game.sight_point() == game.aim, "No drift while unscoped")
	check(opt.offset(4.).length() > opt.offset(2.).length(), "Stronger at 4×")
	dial()
	dial()
	advance(.72)
	check(game.zoom == 4. and game.aim != game.sight_point(), "Scoped drift")
	check(
		game.film.get_shader_parameter("centre").distance_to(game.screen(game.sight_point())) < .01,
		"Optics and trigger coincide"
	)
	press_support(true)
	advance(.22)
	check(opt.strength == 1. and game.sight_point() == game.aim, "Hold settles within .22 seconds")
	check(game.sound._pulse_filter.cutoff_hz < 230., "Only the low heartbeat passes")
	var clock: float = opt.clock
	var full: float = opt.charge
	tap(ui.transform * (ui.top_right + ui.PAUSE))
	advance(.9)
	check(game.paused and opt.clock == clock and opt.charge == full, "Pause preserves breath")
	tap(ui.transform * (ui.bottom_center + ui.CONTINUE.get_center()))
	advance(2.7)
	check(not opt.recovering and opt.strength == 1., "Steady through 2.92 seconds")
	advance(.1)
	press_support(false)
	check(opt.recovering, "Exhaust at three seconds")
	press_support(true)
	advance(.5)
	check(opt.strength == 0. and opt.charge > 0., "No override during recovery")
	press_support(false)
	advance(2.)
	check(not opt.recovering and opt.charge == 1., "Ready after 2.4 seconds")
	var shown: Vector2 = game.sight_point()
	trigger()
	check(game.last_impact == shown, "Shot uses drifting reticle")
	game.reset()
	check(opt.charge == 1. and opt.clock == 0., "Fresh lungs on replay")


func ferry() -> void:
	game.selection = 0
	game.load_contract(game.catalog[0], false)
	breathe()
	advance(5.)
	tap(game.screen(game.stage.crowd.letter))
	dial()
	dial()
	advance(.75)
	press_support(true)
	advance(.25)
	aim_and_fire(game.stage.crowd.letter)
	press_support(false)
	expect_win("paper")
	game.reset()
	aim_and_fire(Vector2(916, 221))
	advance(2.58)
	aim_and_fire(game.stage.crowd.letter)
	expect_win("spill")
	game.reset()
	aim_and_fire(Vector2(1253, 270))
	advance(.8)
	aim_and_fire(Vector2(393, 698))
	advance(.8)
	expect_win("trapped")


func crossing() -> void:
	game.selection = 1
	game.load_contract(game.catalog[1], false)
	var s = game.stage
	advance(2.)
	aim_and_fire(s.left.position)
	advance(1.)
	aim_and_fire(s.right.position)
	advance(5.)
	expect_win("safe")
	game.reset()
	advance(3.1)
	aim_and_fire(s.left.operator_at)
	advance(1.)
	aim_and_fire(s.right.operator_at)
	advance(4.6)
	expect_win("watch")
	game.reset()
	advance(2.58)
	aim_and_fire(Vector2(225, 634))
	advance(3.2)
	aim_and_fire(Vector2(826, 642))
	advance(3.4)
	expect_win("ghost")


func suites() -> void:
	game.selection = 2
	game.load_contract(game.catalog[2], false)
	var s = game.stage
	for route in ["match", "phone", "smoke"]:
		game.reset()
		if route == "smoke":
			advance(23.7)
		else:
			advance(1.)
			var prop: Vector2 = s.service.box_at(0) if route == "match" else s.service.BELL
			aim_and_fire(s.service.transform * prop)
			advance(5.4)
		tap(game.screen(s.center(s.target.index)))
		dial()
		dial()
		advance(.7)
		press_support(true)
		advance(.2)
		tap(s.target.mark.to_global(Vector2(0., -48.)))
		trigger()
		press_support(false)
		expect_win(route)


func neon() -> void:
	game.selection = 3
	game.load_contract(game.catalog[3], false)
	var s = game.stage
	for order in 3:
		game.reset()
		for i in 2:
			var at: float = s.case.trip.meetings[i].x + .67
			while s.clock < at - .0001 and game.result == "":
				# Fast-forward the empty walk only. Observe and shoot at the
				# selected cadence, once each associate is within sight.
				game._process(minf(at - s.clock, .1))
			tap(game.screen(s.case.between()))
			advance(.42)
		check(s.case.known.size() == 2, "Recognise both associates")
		var order_ids: PackedInt32Array = s.case.trip.pair.duplicate()
		order_ids.insert(order, 0)
		for i in 3:
			aim_and_fire(s.cast[order_ids[i]].center())
			advance(.7)
		expect_win(["lead", "middle", "tail"][order])


func main() -> void:
	var initial := Engine.max_fps
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	ui = game.hud
	pixels = root.size
	var notch := Vector2i(pixels.x * .055, pixels.y * .018)
	var inset := notch + Vector2i(pixels.x * .025, pixels.y * .048)
	game._layout_safe_area(Rect2i(DisplayServer.window_get_position() + notch, pixels - inset))
	game.start()
	settings()
	for hz in [30, 60]:
		rate = hz
		seed(117)
		game.options.left = hz == 30
		game.options.large = hz == 30
		game.options.saver = hz == 30
		game.options.apply_limit()
		check(Engine.max_fps == hz, "Apply frame limit")
		ferry()
		crossing()
		suites()
		neon()
	game.sound.mute(true)
	game.queue_free()
	for i in 8:
		await process_frame
	check(Engine.max_fps == initial, "Return frame limit to host")
	await create_timer(.3).timeout
	print("Controls %s: %d checks, %d failed" % [pixels, checks, failed])
	quit(int(failed > 0))
