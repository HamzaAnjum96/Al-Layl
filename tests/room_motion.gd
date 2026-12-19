extends SceneTree
## Keep the hands, set dressing and glass on the same cue during interruptions.
const Room := preload("res://missions/new_york/room.gd")
var checks := 0
var failed := 0


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		push_error(label)


func wrist(actor, joint: int) -> Vector2:
	return actor.transform * actor._reflect * actor._joint[joint].origin


func receiver(actor) -> Transform2D:
	return actor.transform * actor._reflect * actor._receiver_pose()


func test_sash() -> void:
	var room := Room.new()
	root.add_child(room)
	room.furnish(8, "suite", "target")
	room.draw_out(0., "phone")
	var actor = room.mark
	var view := Vector2(.41, -1.1)
	var contacts := 0
	for i in 206:
		var now := i / 60.
		room.present(now, now, true, 0., 0., view)
		if room.open < .08 or room.open > .52:
			continue
		var rail: float = 88. - room.glass._rise
		for joint in [actor.L_HAND, actor.R_HAND]:
			var y: float = wrist(actor, joint).y + room._cast_layer.position.y
			check(absf(y - rail) < .1, "Both wrists follow the moving rail at 4×")
		contacts += 1
	check(contacts >= 10, "Sustained contact while opening")
	var rise: float = room.glass._rise
	room.react(room._now, true)
	room.present(room._now, room._now, true, 0., 0., view)
	check(room.glass._rise == rise, "No instant snap on a report halfway up")
	room.free()


func test_call(interrupt: String) -> void:
	var room := Room.new()
	root.add_child(room)
	var study := interrupt == "study"
	room.furnish(0 if study else 8, "" if study else "suite", "guest" if study else "target")
	var actor = room.guest if study else room.mark
	if not study:
		room.draw_out(0., "phone")
	var desk := Vector2(33., 60.) if study else Vector2(77., 58.)
	room.present(5., 5., true, 0., 0.)
	var held := receiver(actor)
	check(room.interior._off_hook and actor.on_call(), "Handset lifted")
	match interrupt:
		"exit", "study":
			room.react(5., true)
		"power":
			room.blackout(5.)
		"hit":
			check(room.strike(actor.shadow_anchor()) == "mark", "Hit the caller")
	room.present(5., 5., interrupt != "power", 0., 0.)
	check(held.is_equal_approx(receiver(actor)), "Receiver retained on interruption")
	var previous := held.origin
	var rail: float = room.open
	for i in range(1, 55):
		var now := 5. + i / 60.
		if interrupt in ["exit", "study"] and i in [5, 23]:
			room.react(now, true)
		room.present(now, now, interrupt != "power", 0., 0.)
		var current := receiver(actor).origin if actor.off_hook() else desk
		check(previous.distance_to(current) < 5., "Handset continuity during " + interrupt)
		check(room.interior._off_hook == actor.off_hook(), "One receiver on screen")
		if interrupt == "exit":
			check(room.open <= rail and room.open >= rail - .04, "Closing sash coasts down")
		if i == 7:
			var pause := receiver(actor)
			room.present(now, now, interrupt != "power", 0., 0.)
			check(pause.is_equal_approx(receiver(actor)), "Pause freezes the receiver")
		rail = room.open
		previous = current
	if interrupt == "hit":
		check(rail > .99 and room.interior._off_hook, "Receiver drops without hanging up")
		check(previous.y > room.SIZE.y, "Dropped receiver clears the sill")
	else:
		check(not room.interior._off_hook, "Receiver returned to cradle")
	if interrupt == "exit":
		check(is_zero_approx(rail), "Pane finishes closing on exit")
	if interrupt == "power":
		check(actor._action == "match", "Blackout takes over from telephone")
	room.free()


func test_clerk() -> void:
	# Address 15 can also house the smoker. Only the office has the typewriter.
	var room := Room.new()
	root.add_child(room)
	room.furnish(15, "", "guest")
	var actor = room.guest
	var high := INF
	var low := 0.
	var start := fposmod(4. - room._shift, 24.)
	for i in 240:
		var t := start + i / 60.
		room.present(t, t, true, 0., 0.)
		check(actor._action == "type" and not actor.off_hook(), "Office uses its typewriter")
		var hand := wrist(actor, actor.R_HAND)
		high = minf(high, hand.y)
		low = maxf(low, hand.y)
		check(hand.x > 71. and hand.x < 99., "Strike the keys and reach the carriage")
	check(low - high > 8., "Lift hand from keys for carriage return")
	room.free()


func test_grip(event: String, now: float) -> void:
	var room := Room.new()
	root.add_child(room)
	var office := event == "type"
	room.furnish(15 if office else 8, "" if office else "suite", "guest" if office else "target")
	var actor = room.guest if office else room.mark
	if not office:
		room.draw_out(0., "match")
	room.present(now, now, true, 0., 0.)
	check(actor._action == event, "Interrupt an active " + event)
	var left: Transform2D = actor._joint[actor.L_HAND]
	var right: Transform2D = actor._joint[actor.R_HAND]
	room.react(now, true)
	room.present(now, now, true, 0., 0.)
	# A wrist can stay fixed while the fingers flip to the opposite side.
	var tip := Vector2(-1., 4.4)
	check((left * tip).distance_to(actor._joint[actor.L_HAND] * tip) < .001, "Left fingertip")
	check((right * tip).distance_to(actor._joint[actor.R_HAND] * tip) < .001, "Right fingertip")
	room.free()


func run() -> void:
	test_sash()
	for event in ["exit", "study", "hit", "power"]:
		test_call(event)
	test_clerk()
	test_grip("match", 5.)
	test_grip("smoke", 8.)
	test_grip("type", 6.)
	print("Marlowe room motion checks: ", checks, " failed: ", failed)
	quit(int(failed != 0))
