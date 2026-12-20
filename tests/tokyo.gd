extends SceneTree
## Run on phones and 4∶3 tablets. Take shots through the actual touch paths,
## then probe the clock boundaries and interactive scenery independently.
const OUT := "res://build"
var g
var ui
var s
var failed := 0
var checks := 0


func _initialize() -> void:
	main.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func tap(point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = root.get_final_transform() * point
		event.pressed = down
		root.push_input(event)


func step(dt: float) -> void:
	while dt > .000001:
		g._process(minf(dt, 1. / 15.))
		dt -= 1. / 15.


func shot(target: Vector2, expected: String) -> void:
	var before: int = g.rounds
	tap(g.screen(target))
	tap(ui.transform * (ui.bottom_right + ui.FIRE))
	check(
		g.rounds == before - 1 and g.last_kind == expected,
		"Expected %s under touch at %s, got %s" % [expected, target, g.last_kind]
	)


func snap(label: String) -> void:
	for frame in 2:
		await RenderingServer.frame_post_draw
	var photo := root.get_texture().get_image()
	var name := OUT + "/tokyo-%d-" % photo.get_width() + label + ".png"
	check(photo.save_png(name) == OK, name)


func finger(id: int, pt: Vector2, kind: String) -> void:
	var event = InputEventScreenDrag.new() if kind == "move" else InputEventScreenTouch.new()
	event.position = root.get_final_transform() * pt
	event.index = id
	if kind != "move":
		event.pressed = kind == "press"
	root.push_input(event)


func check_inn_light() -> void:
	var pose: Transform2D = s.district._room.global_transform
	var recovery: Vector3 = s.district._back_light.get_shader_parameter("plane")
	var counter := Vector2(1330., 340.)
	var local := (pose * counter - Vector2(recovery.x, recovery.y)) * recovery.z
	check(local.distance_to(counter) < .01, "Karaoke lamps stay over their furniture")


func check_camera() -> void:
	var time_before: float = s.clock
	var aim: Vector2 = g.aim
	var bullets: int = g.rounds
	var was_visible: bool = g.front.visible
	var world: Transform2D = g.get_node("World").transform
	var middle: Vector2 = g.view_mid
	tap(ui.transform * (ui.bottom_center + ui.PHOTO.get_center()))
	check(g.photo != null and g.paused, "Photo mode opens on the frozen stage")
	if not g.photo:
		return
	check(not g.front.visible and not s._badges.visible, "Clear the foreground and contact pins")
	finger(0, middle - Vector2(40, 0), "press")
	finger(1, middle + Vector2(40, 0), "press")
	finger(1, middle + Vector2(120, 0), "move")
	check(is_equal_approx(g.photo.scale, 2.), "Two-finger zoom")
	finger(1, middle + Vector2(410, 0), "move")
	check(g.photo.scale == 4., "Wide pinch stops at 4×")
	finger(1, middle + Vector2(410, 0), "release")
	var focus: Vector2 = g.photo.centre
	finger(0, middle + Vector2(110, 0), "move")
	finger(0, middle + Vector2(110, 0), "release")
	step(.32)
	check(g.photo.centre.x < focus.x and g.photo.tip == 0., "Drag hides the guide and pans")
	check(g.film.get_shader_parameter("scope") == 0., "No scope on the photograph")
	await snap("framed")
	check_inn_light()
	tap(middle)
	await RenderingServer.frame_post_draw
	check_inn_light()
	check(g.photo == null and g.paused, "A tap goes back to pause")
	check(g.front.visible == was_visible and s._badges.visible, "Gameplay layers restored")
	check(g.aim == aim and g.get_node("World").transform == world, "Original camera restored")
	check(g.rounds == bullets and s.clock == time_before, "Neither firing nor time in photo mode")


func check_stops() -> void:
	var dial: Vector2 = ui.transform * (ui.bottom_right + ui.SCOPE)
	for stop in [2, 4, 1]:
		tap(dial)
		step(.76)
		check(g.power == stop and g.zoom == stop, "Tokyo dial at %d×" % stop)
		if stop == 4:
			var wheel := InputEventMouseButton.new()
			wheel.button_index = MOUSE_BUTTON_WHEEL_UP
			wheel.pressed = true
			wheel.position = root.get_final_transform() * g.view_mid
			root.push_input(wheel)
			check(g.power == 4, "Wheel stays at the last stop")
			g.pause(true)
			g.command("photo")
			check(g.photo != null and g.photo.scale == 4., "Framing starts at current zoom")
			step(3.)
			check(g.photo.tip == 0., "Help clears on an untouched frame")
			g._back()
			check(
				g.paused and not g.photo and g.film.get_shader_parameter("scope") == 1.,
				"Back restores optics"
			)
			g.pause(false)


func main() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	g = load("res://main.tscn").instantiate()
	g.persistent = false
	root.add_child(g)
	g.set_process(false)
	await process_frame
	ui = g.hud
	tap(ui.transform * (ui.top_right + ui.OPEN_BOOK.get_center()))
	step(.8)
	check(g.ledger_open and ui.BOOK_SIZE == 4, "Four contracts at a glance")
	tap(ui.transform * ui.tile_rect(3).get_center())
	s = g.stage
	step(1.6)
	check(
		g.readying and g.contract.id == "tokyo" and s.clock == 0., "Briefing keeps all 90 seconds"
	)
	await snap("brief")
	tap(ui.transform * (ui.bottom_right + ui.RESUME.get_center()))
	step(.81)
	check(not g.readying and not g.paused, "Start Tokyo")
	await snap("rain")
	check(g.limit == 90. and s.cast.size() == 15, "Full observation window and live cast")
	check(s.case.trip.roster.x == 0 and s.cast[0].case_at.x > 300., "First arrival on bridge")
	await snap("train")
	tap(ui.transform * ui.CASE_FILE.get_center())
	var feet: Vector2 = s.case.trip.feet
	var old_clock: float = s.clock
	step(.35)
	check(g.paused and old_clock == s.clock and feet == s.case.trip.feet, "File freezes approach")
	await snap("notes")
	await check_camera()
	g.pause(false)
	await mission(1, true)
	for order in [0, 2]:
		replay()
		await mission(order, false)
	check(g.solutions.size() == 3, "Three shot orders")
	replay()
	var stranger: int = 1
	while s.case.suspect(stranger):
		stranger += 1
	shot(s.cast[stranger].center(), "body")
	check(g.result == "innocent" and s.case.hits[stranger] == 0., "Civilian takes hit first")
	step(.47)
	check(g.finish < g.RESULTS_AT, "Allow the fall to play")
	replay()
	shot(s.cast[0].center(), "body")
	check(g.result == "early" and s.case.hits[0] == 0., "Broken trail")
	replay()
	var greeting: float = s.case.trip.meetings[0].x
	until(greeting + 2.)
	check(s.case.known.is_empty(), "Time alone reveals nobody")
	watch(0)
	watch(1)
	shot(Vector2(157, 252), "glass")
	var first: float = s.case.rush
	check(first == s.clock and s.street.lantern == 0., "Scenery hit starts escape and kills lamp")
	step(.69)
	# A fleeing pedestrian now crosses the left edge of the gutter.
	# Aim at the exposed grate so this second shot only tests the timer.
	shot(Vector2(265, 783), "metal")
	check(s.case.rush == first and s.case.seconds_left() < 6.3, "No second escape timer")
	step(6.65)
	check(g.result == "escape", "A live target got away")
	replay()
	until(90.05)
	check(g.result == "timeout", "Observation deadline")
	replay()
	shot(s.kitchen.turntable.SOURCE, "needle")
	check(not s.kitchen.turntable.alive and not g.sound._record_alive, "Stop record")
	step(.61)
	shot(Vector2(965, 594), "rope")
	check(s.kitchen.fixtures().x == 0., "Lantern drops and takes reflection with it")
	replay()
	check(s.kitchen.turntable.alive and g.sound._record_alive, "Replay restores music")
	shot(Vector2(1411, 657), "glass")
	var can = s.kitchen._props._spills[0]
	check(can.visible and s.kitchen.fixtures().z == 0., "Can ejected, backlight off")
	step(.3)
	var before: float = can.age
	g.pause(true)
	step(.61)
	check(can.age == before, "Pause in flight")
	g.pause(false)
	step(.38)
	shot(Vector2(1411, 657), "glass")
	check(can.age > .6, "Follow-up leaves rolling can alone")
	replay()
	shot(Vector2(564, 529), "rope")
	step(.60)
	shot(Vector2(596, 529), "rope")
	step(1.1)
	await snap("drop")
	check(s.gallery.signboard.position.y > 655., "Both hangers let go")
	replay()
	shot(s.district.BLADE.get_center(), "neon")
	check(s.district.blade == 0. and s.kitchen.ramen == 1., "Independent neon")
	replay()
	check_stops()
	# Both clarity and distance are derived from the same camera transform.
	replay()
	g.aim = Vector2(156, 256)
	g.power = 4
	step(.84)
	check(s.lens.distance == s.lens.LANTERN, "Foreground in focus")
	await snap("lantern")
	g.aim = Vector2(305, 182)
	step(.11)
	var depth: float = s.lens.distance
	check(depth > s.lens.SKY and depth < s.lens.LANTERN, "Rack to tower takes time")
	g.pause(true)
	step(.31)
	check(depth == s.lens.distance, "Pause during focus pull")
	g.pause(false)
	step(.41)
	check(s.lens.distance == s.lens.SKY, "Tower in focus")
	await snap("tower")
	replay()
	# At the start of this gust the ivory coat covers the old aim point.
	# A visible hem takes a hit. Its reflection on the wet road cannot.
	check(s.cast[11].pick(Vector2(234, 764)) == "body", "Wind-blown hem is still hittable")
	var puddle := Vector2(234, 813)
	shot(puddle, "water")
	step(.6)
	shot(puddle, "water")
	check(
		g.result == "" and s.case.known.is_empty(), "Clear puddle on both shots, no free identities"
	)
	replay()
	var soles := 0
	for i in 30:
		step(.033)
		for foot in s.splash._contacts:
			if foot.w > 0. and foot.z == 0.:
				soles += 1
	check(soles >= 2, "Heel contacts survive restart")
	g.reset(true)
	g.command("book")
	step(.7)
	await snap("book")
	check(g.solutions.size() == 3 and g.ledger_open, "Return to book")
	print("Tokyo checks: ", checks - failed, " passed, ", failed, " failed")
	g.sound.mute(true)
	g.queue_free()
	for i in 6:
		await process_frame
	await create_timer(.4).timeout
	quit(int(failed > 0))


func replay() -> void:
	var last: Vector3i = s.case.trip.roster
	g.reset()
	var next: Vector3i = s.case.trip.roster
	check(
		last.x != next.x and next.y not in [last.y, last.z] and next.z not in [last.y, last.z],
		"Approach and both associates changed"
	)
	check(s.case.known.is_empty() and s.case.rush == INF and s.case.kills.is_empty(), "Clean file")


func until(t: float) -> void:
	# Run long waits at the same bounded physics step as the live game.
	while s.clock < t - .00001 and g.result == "":
		g._process(minf(.12, t - s.clock))


func watch(index: int) -> void:
	until(s.case.trip.meetings[index].x + .67)
	var id: int = s.case.trip.pair[index]
	check(s.case.trip.contact == id, "Contact present")
	tap(g.screen(s.case.between()))
	step(.42)
	check(s.case.known.has(id), "Observed greeting")


func mission(order: int, capture: bool) -> void:
	watch(0)
	if capture:
		for i in 2:
			tap(ui.transform * (ui.bottom_right + ui.SCOPE))
		step(.81)
		check(g.zoom == 4., "4x sight")
		await snap("grip")
		tap(ui.transform * (ui.bottom_right + ui.SCOPE))
		step(.8)
		check(g.zoom == 1., "Wide view")
	watch(1)
	if capture:
		await snap("handoff")
		g.pause(true)
		await snap("file")
		g.pause(false)
	var ids: PackedInt32Array = s.case.trip.pair.duplicate()
	ids.insert(order, 0)
	g.impact.reduced = order == 2
	for i in 3:
		shot(s.cast[ids[i]].center(), "body")
		check(s.case.kills.size() == i + 1, "Mark hit " + str(i))
		if i == 0:
			g.pause(true)
			var at: float = s.case.seconds_left()
			step(.61)
			check(s.case.seconds_left() == at, "Escape stops for pause")
			g.pause(false)
			tap(ui.transform * (ui.bottom_right + ui.FIRE))
			check(g.rounds == 4, "No double fire")
		if i == 2:
			break
		step(.70)
	check(g.result == ["lead", "middle", "tail"][order] and g.won(), "Trio resolved in order")
	check(g.impact.ink == (order != 2), "Decisive frame honors setting")
	step(1.6)
	if capture:
		await snap("clear")
	g.impact.reduced = false
