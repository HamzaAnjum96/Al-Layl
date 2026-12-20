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
	touch(ui.transform * ui.steady_at(), down, 1)


func drag_contact(point: Vector2, index: int) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = root.get_final_transform() * point
	root.push_input(event)


func dial() -> void:
	tap(ui.transform * ui.lens_at())


func trigger() -> void:
	tap(ui.transform * ui.fire_at())


func pinch_and_drag() -> void:
	game.load_contract(game.catalog[0], false)
	var middle: Vector2 = game.view_mid
	var start := middle - Vector2(90, 0)
	var end := middle + Vector2(90, 0)
	var fire: Vector2 = ui.transform * ui.fire_at()
	for lifted in [0, 1]:
		game.reset()
		var rounds: int = game.rounds
		touch(start, true)
		touch(end, true, 1)
		drag_contact(start + Vector2(260, 0), 1)
		drag_contact(start + Vector2(380, 0), 1)
		check(game.power == 4, "Pinch moves through both stops")
		advance(.74)
		# Continue spreading past maximum power, then reverse a third.
		drag_contact(start + Vector2(540, 0), 1)
		drag_contact(start + Vector2(350, 0), 1)
		check(game.power == 2, "Reverse from the actual maximum spread")
		var target: Vector2 = game.aim
		touch(fire, false, lifted)
		var remaining := start if lifted == 1 else start + Vector2(350, 0)
		var travel := Vector2(-39, 32)
		drag_contact(remaining + travel, 1 - lifted)
		var actual: Vector2 = game.screen(game.aim) - game.screen(target)
		check(actual.distance_to(travel) < .01, "Continue panning with thumb %d" % (1 - lifted))
		touch(fire, false, 1 - lifted)
		check(game.rounds == rounds and game.controls.finger == -1, "Neither release can shoot")
		check(game.screen(game.aim).distance_to(game.screen(target) + travel) < .01,
			"The last release cannot turn into a tap")
	game.reset()
	dial()
	dial()
	advance(.74)
	touch(start, true)
	touch(end, true, 1)
	drag_contact(start + Vector2(24, 0), 1)
	drag_contact(start + Vector2(25, 0), 1)
	check(game.power == 2, "No second zoom step from jitter at contact")
	touch(start, false, 0, true)
	drag_contact(middle, 1)
	touch(middle, false, 1)
	check(game.controls.finger == -1 and game.controls.other == -1, "Cancel drops both contacts")
	advance(.74)
	var before: Vector2 = game.aim
	var shot: Vector2 = game.sight_point()
	touch(end, true)
	touch(fire, true, 1)
	touch(fire, false, 1)
	touch(end, false)
	check(game.last_impact == shot and game.aim == before, "Two-thumb shot consumes the pending tap")
	game.reset()


func contacts_clear() -> bool:
	var pad = game.controls
	return pad.finger == -1 and pad.other == -1 and pad.held.is_empty() and game.options.finger == -1


func edge_cancels() -> void:
	var center: Vector2 = game.view_mid
	var fire: Vector2 = ui.transform * ui.fire_at()
	var steady: Vector2 = ui.transform * ui.steady_at()
	for side in [-1., 1.]:
		game.reset()
		dial()
		dial()
		advance(.74)
		var edge := Vector2(1. if side < 0 else game.view_size.x - 1., center.y)
		var prefix := "%d Hz, edge %d: " % [rate, side]
		var target: Vector2 = game.aim
		var rounds: int = game.rounds
		# End a two-finger pinch at either system edge, with either finger
		# receiving Android's cancellation first. Reuse its ID right away.
		for first in [0, 1]:
			touch(center, true)
			touch(edge - Vector2(side * 80., 0), true, 1)
			drag_contact(edge, 1)
			check(game.controls.other == 1 and game.zoom == 4., prefix + "pinch armed")
			touch(edge if first else center, false, first, true)
			check(contacts_clear(), prefix + "first cancel clears pinch")
			drag_contact(center, 1 - first)
			touch(fire, false, 1 - first, true)
			check(game.aim == target and game.rounds == rounds and game.power == 4,
				prefix + "late pinch events cannot pan, shoot or zoom")
			touch(center, true, first)
			var delta := Vector2(side * 40., 0.)
			drag_contact(center + delta, first)
			check((game.screen(game.aim) - game.screen(target)).distance_to(delta) < .01,
				prefix + "next drag starts on first sample")
			drag_contact(center, first)
			touch(center, false, first)
		# An edge gesture can interrupt the aiming thumb while Steady is
		# still down. Its remaining release may be missing or arrive late.
		touch(steady, true, 2)
		touch(edge, true, 1)
		advance(.16)
		check(game.options.strength == 1., prefix + "Steady engaged")
		touch(edge, false, 1, true)
		check(contacts_clear(), prefix + "cancel releases Steady too")
		advance(.38)
		check(game.options.strength == 0., prefix + "breath recovers")
		touch(steady, false, 2, true)
		touch(steady, true, 2)
		touch(center, true)
		touch(edge, true, 1)
		game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		touch(fire, false)
		touch(edge, false, 1)
		touch(steady, false, 2)
		check(game.paused and contacts_clear(), prefix + "app switch clears all contacts")
		tap(ui.transform * (ui.bottom_center + ui.PHOTO.get_center()))
		touch(center, true)
		touch(edge, true, 1)
		touch(edge, false, 1, true)
		check(game.photo and game.photo.contacts.is_empty(), prefix + "photo gesture abandoned")
		touch(center, false)
		tap(center)
		tap(ui.transform * (ui.bottom_center + ui.CONTINUE.get_center()))
		check(not game.paused and game.rounds == rounds and game.aim.is_equal_approx(target)
			and game.power == 4, prefix + "explicit resume preserves the sight")
		# Interrupt Fire by cancelling the support finger first. Even an
		# ordinary release from the abandoned button must now be harmless.
		touch(steady, true, 2)
		touch(fire, true)
		check(game.controls.held == "fire", prefix + "trigger armed")
		touch(steady, false, 2, true)
		check(contacts_clear(), prefix + "cancel disarms trigger")
		touch(fire, false)
		check(game.rounds == rounds and game.aim.is_equal_approx(target), prefix + "no stray shot")
	game.reset()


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
	DirAccess.remove_absolute(path + ".bak")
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
		pinch_and_drag()
		edge_cancels()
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
