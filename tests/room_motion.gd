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
			var at: Vector2 = wrist(actor, joint) + room._cast_layer.position
			check(absf(at.y - rail) < .1, "Both wrists follow the moving rail at 4×")
			check(room.glass.blocks_rail(at - Vector2(0., 2.)), "Grip meets the brass pull")
		check(not room.glass.blocks_rail(Vector2(54., rail - 2.)), "Centre of pane is clear")
		contacts += 1
	check(contacts >= 10, "Sustained contact while opening")
	var rise: float = room.glass._rise
	room.react(room._now, true)
	room.present(room._now, room._now, true, 0., 0., view)
	check(room.glass._rise == rise, "No instant snap on a report halfway up")
	room.free()


func test_handset() -> void:
	var room := Room.new()
	root.add_child(room)
	room.furnish(8, "suite", "target")
	room.draw_out(0., "phone")
	var actor = room.mark
	var previous := Vector2.INF
	var peak := 0.
	var held := 0
	for frame in range(188, 468):
		var now := frame / 60.
		room.present(now, now, true, 0., 0., Vector2(.58, -.24))
		var finger: Vector2 = actor.transform * actor._joint[actor.L_HAND] * Vector2(-1., 4.4)
		if previous.is_finite():
			peak = maxf(peak, previous.distance_to(finger))
		previous = finger
		if actor._pickup < .995:
			continue
		var head: Transform2D = actor.transform * actor._joint[actor.HEAD]
		var chin := head * Vector2(4., .1)
		var speaker := receiver(actor) * Vector2(8.5, 3.)
		check(speaker.x > chin.x + 2. and absf(speaker.y - chin.y) < 1., "Clear the jaw")
		var grip: Vector2 = receiver(actor).origin + room._cast_layer.position
		check(room.is_visible_at(actor, grip), "Knuckles around the receiver are hittable")
		held += 1
	check(held == 127, "Keep the original answer window at 60 Hz")
	check(peak < 5., "Continuous hand arc from latch to cradle and release")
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


func test_receiver_shot(index: int) -> void:
	# The mouthpiece is beyond the jaw. Aim at the exposed end, then at
	# the turning brass as it falls, in each suite and in the study.
	var room := Room.new()
	root.add_child(room)
	var study := index == 0
	room.furnish(index, "" if study else "suite", "guest" if study else "target")
	var actor = room.guest if study else room.mark
	if not study:
		room.draw_out(0., "phone")
	var view := Vector2(.52, -.37)
	room.present(5., 5., true, 0., 0., view)
	var offset: Vector2 = room._cast_layer.position
	var held := receiver(actor)
	var tip := Vector2(10., 4.)
	var point := held * tip + offset
	check(room.is_visible_at(actor, held.origin + offset), "Fingers cover the handle")
	check(room._contact(actor, point) == "receiver", "Exposed speaking cup %d" % index)
	check(room.strike(point) == "metal" and not room._dead, "Only metal hit %d" % index)
	room.react(5., true)
	room.present(5., 5., true, 0., 0., view)
	check(not actor.on_call() and room.interior._off_hook, "Release without hanging up")
	check(held.is_equal_approx(receiver(actor)), "Fall starts at the last visible grip")
	room.present(5.1, 5.1, true, 0., 0., view)
	var falling := receiver(actor)
	check(room._contact(actor, point) != "receiver", "No ghost at the original grip")
	check(room.strike(falling * tip + offset) == "metal", "Falling receiver can be struck")
	room.present(5.1, 5.1, true, 0., 0., view)
	check(actor._fallen_at == 5. and falling.is_equal_approx(receiver(actor)),
		"Refire and pause leave the fall on its original clock")
	room.present(5.7, 5.7, true, 0., 0., view)
	check(receiver(actor).origin.y > room.SIZE.y, "Dropped receiver clears sill")
	room.present(7., 7., true, 0., 0., view)
	check(room.interior._off_hook, "No replacement receiver after the guest leaves")
	if study:
		room.present(29., 29., true, 0., 0., view)
		check(not actor.on_call() and actor._action != "phone", "No empty-handed call")
	else:
		room.advance(23.)
		room.present(28., 28., true, 0., 0., view)
		check(actor.visible and actor._action == "smoke", "Next smoke break is available")
	room.free()


func test_desk_phone(index: int) -> void:
	var room := Room.new()
	root.add_child(room)
	room.furnish(index, "suite", "target")
	var view := Vector2(.52, -.37)
	room.present(.75, .75, true, 0., 0., view)
	var phone = room.interior.phone
	var desk: Vector2 = room.interior.offset + phone.at
	var tip := Vector2(8., 2.)
	var resting: Vector2 = desk + phone.handle * tip
	check(room.strike(resting) == "metal", "Resting handset %d" % index)
	room.react(.75, true)
	check(not room._dead and room.route.is_empty() and not room.broken,
		"Desk hit leaves lamp, bell and occupants alone")
	room.present(.93, .93, true, 0., 0., view)
	var flying: Transform2D = phone.handle
	check(flying.origin.y < phone.REST.y - 10., "Handset springs off the hook")
	check(room.strike(resting) == "glass", "No ghost on the empty hook")
	check(room.strike(desk + flying * tip) == "metal", "Cup moving under parallax")
	room.present(.93, .93, true, 0., 0., view)
	check(phone.released == .75 and phone.handle == flying, "Pause and refire preserve the hop")
	room.present(1.35, 1.35, true, 0., 0., view)
	check(phone.handle.origin == phone.REST and not is_finite(phone.chipped),
		"Hook catches handset and dial stays put")
	check(room.strike(desk + phone.DIAL) == "metal", "Dial on the foot")
	room.present(1.90, 1.90, true, 0., 0., view)
	check(phone.wheel.origin.x > 9., "Dial knocked free")
	room.draw_out(2., "phone")
	room.present(2.27, 2.27, true, 0., 0., view)
	check(room.interior._rattle != 0. and room.route == "phone", "Incoming call after damage")
	check(room.strike(desk + phone.handle * tip) == "metal", "Rattling bell")
	room.react(2.27, true)
	room.present(7., 7., true, 0., 0., view)
	check(room.mark.on_call() and room.interior._off_hook, "Handset still answers")
	check(not room.interior.strike_phone(resting - room.interior.offset), "No spare handset")
	room.present(10., 10., true, 0., 0., view)
	# In 204 the cigarette crosses the speaker after the call. Check
	# the exposed lower edge of the cup.
	if index == 15:
		check(room._contact(room.mark, resting) == "ash", "Cigarette shields the speaker")
	check(not room.interior._off_hook and room.strike(resting + Vector2(0, 2)) == "metal",
		"After hangup")
	room.interior.reset()
	phone = room.interior.phone
	check(phone.handle.origin == phone.REST and phone.wheel.origin == phone.DIAL
		and not is_finite(phone.chipped), "Replay restores the desk")
	room.free()


func test_desk_routes() -> void:
	# Include real occluders, impulse reactions and the alley service equipment.
	var stage = load("res://missions/new_york/stage.tscn").instantiate()
	root.add_child(stage)
	for index in stage.REGISTER:
		for route in ["wait", "match", "phone"]:
			stage.grey_room = index
			stage.visitor_room = 8 if index != 8 else 3
			stage.start()
			var room: Room = stage.target
			var phone = room.interior.phone
			var bank = stage.service
			var label := "Suite %d, %s" % [index, route]
			check(not is_finite(phone.chipped) and not is_finite(phone.released), label + " reset")
			for point in [Vector2(85., 60.), Vector2(77., 66.)]:
				stage.advance(.75)
				stage.present(Vector2.ZERO)
				var at: Vector2 = room.interior.offset + point
				check(stage.shoot(stage.room_point(index, at)) == "metal", label + " desk")
			stage.advance(.75)
			stage.present(Vector2.ZERO)
			check(bank.connected and bank.powered and room.route.is_empty(), label + " no cue")
			match route:
				"phone":
					check(stage.shoot(bank.transform * bank.BELL) == "phone", label + " wall")
				"match":
					check(stage.shoot(bank.transform * bank.box_at(1)) == "fuse", label + " feed")
				"wait":
					stage.advance(18.)
					stage.present(Vector2.ZERO)
			stage.advance(5.)
			stage.present(Vector2.ZERO)
			var aim: Vector2 = room.mark.transform * Vector2(0., -48.)
			if route == "phone":
				check(room.mark.on_call(), label + " answering despite the loose dial")
				aim = receiver(room.mark).origin # Fingers over the grip take priority.
			var shot: Vector2 = stage.room_point(index, aim + room._cast_layer.position)
			check(room.route == route and stage.shoot(shot) == "mark",
				label + " solution after the receiver and dial have both been hit")
	stage.free()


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


func ready_guest(index: int) -> Room:
	var room := Room.new()
	root.add_child(room)
	room.furnish(index, "suite" if index == 8 else "", "guard" if index == 8 else "guest")
	var now := fposmod(7. - room._shift, 24.)
	room.present(now, now, true, 0., 0., Vector2(.51, -.38))
	return room


func prop_point(room: Room, point: Vector2) -> Vector2:
	var actor = room.guest
	return room._cast_layer.position + actor.transform * actor._prop.transform * point


func test_accessory(index: int, local: Vector2, material_name: String, bow := false) -> void:
	var room := ready_guest(index)
	var actor = room.guest
	var prop = actor._prop
	if bow:
		local = prop.bow * local
	var point := prop_point(room, local)
	var fatal := material_name in ["body", "decoy"]
	check(room.is_visible_at(actor, point) == fatal, "Skin takes priority over held items")
	check(room.strike(point) == material_name, "Material at %s in room %d" % [local, index])
	check((room._dead == actor) == fatal, "Only the guest's silhouette counts as a body shot")
	if not fatal:
		var start: float = prop._released
		var now := room._now
		room.react(now, true)
		room.present(now, now, true, 0., 0.)
		check(prop.dropped and actor._action == "shock", "Exposed prop releases into cover")
		if material_name in ["glass", "paper"]:
			check(not prop.visible and prop.surface(prop.transform * local) == "", "No ghost shards")
		else:
			room.present(now + .08, now + .08, true, 0., 0.)
			check(prop.visible, "The released prop is visible")
			check(prop.surface(prop.transform * local) == material_name, "Pick the falling shape")
			prop.struck(now + .08, material_name)
			check(prop._released == start, "A second hit cannot restart the fall")
		room.present(now + 1., now + 1., true, 0., 0.)
		check(not prop.visible and prop._released == start, "Clear the sill only once")
	room.free()


func test_occlusion() -> void:
	var room := ready_guest(12)
	var actor = room.guest
	var flash := Vector2(-1.34, -11.45)
	var point := prop_point(room, flash)
	# The flash is round. Its bounding square has empty corners.
	check(room._contact(actor, prop_point(room, flash + Vector2(3.8, -3.8))) == "", "Empty corner")
	actor.hide()
	check(room._contact(actor, point) == "", "Hidden guest")
	actor.show()
	for blocked in [Vector2(4., 54.), Vector2(55., 87.), Vector2(55., 91.)]:
		actor.position += blocked - prop_point(room, flash)
		check(room._contact(actor, blocked) == "", "Masked point %s" % blocked)
	room.free()
	room = ready_guest(7)
	room.open = 1.
	var drink := prop_point(room, Vector2(1.3, -8.4))
	check(room.strike(drink) == "glass" and room.glass.marks.is_empty(), "Break only the glass")
	room.free()


func test_ember(index: int, cue: String, hit_tip: bool) -> void:
	var room := Room.new()
	root.add_child(room)
	room.furnish(index, "suite", "target")
	room.draw_out(0., cue)
	var now := 4.9 if cue == "match" else 8.
	var view := Vector2(.59, -.41)
	room.present(now, now, cue != "match", 0., 0., view)
	var actor = room.mark
	var point: Vector2 = actor.ignition_point() + room._cast_layer.position
	var body: Vector2 = actor.shadow_anchor() + room._cast_layer.position
	var coal = room.ember
	check(not coal.visible, "No coal before impact")
	check(room.is_visible_at(actor, body), "Body priority at the jaw")
	check(room._contact(actor, point) == "ash", "Exposed tip in suite %d, %s" % [index, cue])
	if hit_tip:
		check(room.strike(point) == "ash" and not room._dead, "A clipped tip spares Grey")
		room.react(now, true)
	else:
		check(room.strike(body) == "mark" and room.route == cue, "Owner gets hit first")
	room.present(now, now, false, 0., 0., view)
	check(coal.tip.distance_to(point - room._cast_layer.position) < .01,
		"Detached object starts at the original light source")
	check(coal.visible and coal.heat > 0., "Coal carries the glow")
	room.present(now + .19, now + .19, false, 0., 0., view)
	var mid: Vector2 = coal.tip
	check(room.glass.flame.is_equal_approx(mid + room._cast_layer.position), "Bounce follows coal")
	var wall: Vector2 = room.interior.material.get_shader_parameter("flame")
	check(wall.is_equal_approx(room.glass.flame), "Same source on the wall and glass")
	room.react(now + .19, true)
	room.present(now + .19, now + .19, false, 0., 0., -view)
	check(coal.tip == mid and coal.released == now, "Pause, refire and parallax preserve the path")
	if cue == "wait" and not hit_tip:
		check(coal.hit(coal.tip), "Falling paper can take a hit")
		coal.shatter()
		check(not coal.hit(coal.tip) and coal.released == now, "No solid tip after shattering")
	else:
		check(not coal.hit(coal.tip), "Hot fragments are never solid")
	room.present(now + 1.13, now + 1.13, false, 0., 0., view)
	check(not coal.visible and room._flare == 0., "No phantom light after quenching")
	room.free()


func test_last_drag() -> void:
	var room := Room.new()
	root.add_child(room)
	room.furnish(8, "suite", "target")
	room.draw_out(0., "wait")
	var at := room.reveal_at + 10.18
	room.present(at, at, true, 0., 0.)
	var origin: Vector2 = room.mark.ignition_point()
	room.present(at + .04, at + .04, true, 0., 0.)
	var coal = room.ember
	check(room.mark._action == "walk" and coal.tip.distance_to(origin) < .01,
		"Leave the last coal behind when walking out")
	room.present(at + .71, at + .71, true, 0., 0.)
	var point: Vector2 = coal.stem.lerp(coal.tip, .4)
	check(room.is_visible_at(room.mark, point), "Grey steps in front of the coal")
	room.present(at + .95, at + .95, true, 0., 0.)
	check(room.strike(point) == "ash" and not room._dead, "Exposed butt takes a hit on the sill")
	check(not coal.hit(point), "No stationary collider once the paper is gone")
	room.free()


func test_grey_acting() -> void:
	var room := Room.new()
	root.add_child(room)
	room.furnish(8, "suite", "target")
	room.draw_out(0., "match")
	var actor = room.mark
	var strike := 0.
	var lean := 0.
	var high := 0.
	var low := 0.
	for i in range(9, 181):
		var t := room.reveal_at + 2.25 + i / 60.
		room.present(t, t, false, 0., 0.)
		var angle: float = actor._joint[actor.HEAD].get_rotation()
		if i == 45:
			strike = angle
		if i == 102:
			lean = angle
		high = maxf(high, actor._swing)
		low = minf(low, actor._swing)
		if i in [21, 40, 82, 116, 164]:
			var hand: Transform2D = actor._joint[actor.R_HAND]
			var spark: Vector2 = actor._spark
			var tie: float = actor._swing
			check(hand.origin.distance_to(spark) < 7., "Stick remains in his fingers")
			room.present(t, t, false, 0., 0.)
			check(actor._spark == spark and actor._swing == tie and actor._joint[actor.R_HAND] == hand,
				"Match, grip and silk freeze together")
	check(lean - strike > .31, "Lean away on ignition, then shelter the flame")
	check(high - low > .65, "Pinned tie catches the draught")
	var then := room.reveal_at + 5.25
	room.present(then - 1./120., then - 1./120., false, 0., 0.)
	var tips := PackedVector2Array()
	for joint in [actor.L_HAND, actor.R_HAND]:
		tips.append(actor._joint[joint] * Vector2(-1., 4.4))
	room.present(then + .0001, then + .0001, false, 0., 0.)
	for joint in [actor.R_HAND, actor.L_HAND]:
		var tip: Vector2 = actor._joint[joint] * Vector2(-1., 4.4)
		check(tip.distance_to(tips[-1]) < .1, "Keep fingers steady as the spent match falls")
		tips.resize(tips.size()-1)
	room.free()


func test_match_shadow() -> void:
	for index in [3, 8, 12, 15]:
		var room := Room.new()
		root.add_child(room)
		room.furnish(index, "suite", "target")
		room.draw_out(0., "match")
		var actor = room.mark
		var at := room.reveal_at + 2.25 + 1.78
		var first := Transform2D.IDENTITY
		for shift in [Vector2(.6, -.34), Vector2(-.6, .34)]:
			room.present(at, at, false, 0., 0., shift)
			var head: Transform2D = actor.transform * actor._reflect * actor._joint[actor.HEAD]
			var origin := head.origin + room._cast_layer.position
			var pose: Vector4 = room.interior.material.get_shader_parameter("profile")
			check(pose.is_equal_approx(Vector4(origin.x, origin.y, head.x.x, head.x.y)),
					"Shadow registers to tilted head as the lens moves")
			var hand: Transform2D = actor._screen_hand()
			check(actor._shield > .99, "Open palm shelters the flame")
			if shift.x > 0.:
				first = hand
			else:
				check(first == hand, "Lens shift cannot change the grip")
			var finger: Vector2 = actor._reflect * hand * Vector2(.64, 6.41)
			var point: Vector2 = actor.transform * finger + room._cast_layer.position
			check(room.is_visible_at(actor, point), "Open fingers cover the lit paper")
			check(room._contact(actor, room.glass.flame) == "ash", "Match head stays exposed")
		room.react(at, true)
		room.present(at, at, false, 0., 0.)
		check(first.is_equal_approx(actor._screen_hand()), "Interrupted grip survives first frame")
		check(room.interior.material.get_shader_parameter("profile") == Vector4.ZERO,
				"The dropped match cannot leave his shadow on the wall")
		room.present(at + .28, at + .28, false, 0., 0.)
		check(actor._shield == 0., "His fingers curl in before the exit")
		room.free()


func test_at_the_vanity() -> void:
	var room := ready_guest(3)
	var actor = room.guest
	var contact := false
	var dabs := 0
	for frame in 181:
		var now := 3.4 + frame / 60.
		room.present(now, now, true, 0., 0.)
		var prop = actor._prop
		var rouge: Transform2D = prop.transform * prop.secondary
		var mouth: Vector2 = actor._reflect * actor._joint[actor.HEAD] * Vector2(4.1, -2.45)
		var at_lip := mouth.distance_to(rouge * prop.ROUGE_TIP) < .91
		if at_lip and not contact:
			dabs += 1
		contact = at_lip
		var grip: Vector2 = actor._reflect * actor._joint[actor.L_HAND].origin
		check(rouge.origin.distance_to(grip) < .001, "Lipstick stays in the near hand")
	check(dabs == 2, "Two short strokes before checking the mirror")
	room.free()


func test_room_service() -> void:
	var room := ready_guest(4)
	var actor = room.guest
	var prop = actor._prop
	var top := 0.
	for frame in 67:
		var now := 3.4 + frame / 60.
		var view := Vector2(.52, -.36)
		room.present(now, now, true, 0., 0., view)
		if actor._inspect > .01:
			var handle: Vector2 = prop.transform * prop.secondary * prop.KNOB
			var thumb: Vector2 = actor._reflect * actor._joint[actor.L_HAND] * Vector2(0., 2.64)
			check(thumb.distance_to(handle) < .001, "Left hand and silver knob travel together")
			var shade: Vector4 = room.interior.material.get_shader_parameter("accessory")
			var center := prop_point(room, prop.secondary * Vector2(0., -5.))
			check(center.distance_to(Vector2(shade.x, shade.y)) < .001, "Dome shadow in room space")
			top = maxf(top, -prop.secondary.origin.y)
	check(top > 9., "Enough clearance to see the dinner")
	var lid: Transform2D = prop.secondary
	var local: Vector2 = lid * Vector2(5.5, -5.)
	var hit := prop_point(room, local)
	check(room.strike(hit) == "metal", "Exposed silver lid remains interactive")
	room.react(4.5, true)
	room.present(4.5, 4.5, true, 0., 0.)
	check(prop.dropped and prop.secondary.is_equal_approx(lid), "Lid releases from its raised pose")
	room.present(4.62, 4.62, true, 0., 0.)
	var free: Transform2D = prop.secondary
	check(not free.is_equal_approx(lid), "Lifted lid tumbles apart from the plate")
	room.react(4.62, true)
	room.present(4.62, 4.62, true, 0., 0.)
	check(free.is_equal_approx(prop.secondary), "A second impact preserves the fall")
	room.present(5.6, 5.6, true, 0., 0.)
	check(actor.prop_shadow(Vector2.ZERO) == Vector4.ZERO, "No floating shadow after release")
	room.free()


func run() -> void:
	test_at_the_vanity()
	test_room_service()
	test_grey_acting()
	test_match_shadow()
	test_last_drag()
	test_sash()
	test_handset()
	for event in ["exit", "study", "hit", "power"]:
		test_call(event)
	for index in [0, 3, 8, 12, 15]:
		test_receiver_shot(index)
		if index != 0:
			test_desk_phone(index)
			for cue in ["wait", "match"]:
				test_ember(index, cue, true)
				test_ember(index, cue, false)
	test_desk_routes()
	test_clerk()
	test_grip("match", 5.)
	test_grip("smoke", 8.)
	test_grip("type", 6.)
	test_accessory(3, Vector2(0., -9.8), "glass") # Mirror
	test_accessory(3, Vector2(0., -4.), "metal") # Handle
	test_accessory(4, Vector2(4., -6.), "metal") # Serving tray
	test_accessory(5, Vector2(22., 13.), "metal") # Horn
	test_accessory(7, Vector2(1.3, -8.4), "glass") # Coupe
	test_accessory(10, Vector2(23., -1.1), "wood") # Violin
	test_accessory(10, Vector2(24., -.84), "wood", true) # Moving bow
	test_accessory(11, Vector2(-2., -6.), "paper") # Newspaper
	test_accessory(12, Vector2(-1.34, -11.45), "metal") # Flash
	test_accessory(7, Vector2(0., -2.), "body") # Thumb over stem
	test_accessory(8, Vector2(0., 8.23), "decoy") # Cuff under watch
	test_accessory(10, Vector2(13., -2.), "body") # Fingering a string
	test_accessory(11, Vector2(-2., -1.), "body") # Gloved thumb
	test_occlusion()
	print("Marlowe room motion checks: ", checks, " failed: ", failed)
	quit(int(failed != 0))
