extends SceneTree
## Run on phones and 4∶3 tablets. Take shots through the actual touch paths,
## then probe the clock boundaries and interactive scenery independently.
const CABINET := Vector2(567, 424)
const HUB := Vector2(1415, 605)
const TANK := Vector2(968, 75)
const REAR := Vector2(1076, 755)
const FRONT := Vector2(1276, 755)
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
		g._process(minf(dt, 1. / 30.))
		dt -= 1. / 30.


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
		g.readying and g.contract.id == "tokyo" and s.clock == 0., "Briefing keeps all 15 seconds"
	)
	await snap("brief")
	tap(ui.transform * (ui.bottom_right + ui.RESUME.get_center()))
	step(.81)
	check(not g.readying and not g.paused, "Start Tokyo")
	await snap("rain")
	step(2.44)
	await snap("train")
	shot(Vector2(925, 229), "tube")
	check(s.levels.y > .87 and g.result == "", "A broken tube leaves the circuit live")
	step(.23)
	var age: float = g.cycle_age
	var before: float = s.clock
	var at: Vector2 = s.cast.case_at
	tap(ui.transform * (ui.top_right + ui.PAUSE))
	step(.81)
	check(
		g.paused and g.cycle_age == age and s.clock == before and s.cast.case_at == at,
		"Pause freezes shot and actors"
	)
	tap(ui.transform * (ui.top_right + ui.PAUSE))
	var ammo: int = g.rounds
	tap(ui.transform * (ui.bottom_right + ui.FIRE))
	check(g.rounds == ammo, "No re-fire while cycling")
	step(.5)
	check(is_inf(g.cycle_age), "Bolt closes")
	shot(CABINET, "cabinet")
	check(
		s.levels.y == 0. and s.levels.z == 0. and s.levels.x > .88, "Circuit change on shot frame"
	)
	check(g.won() and g.result == "dark", "Dark before exchange")
	step(.57)
	await snap("blackout")
	g.reset()
	step(.5)
	shot(TANK, "tank")
	step(.75)
	check(s.pending and not g.won(), "Water must reach street first")
	await snap("awning")
	step(.64)
	check(g.result == "tank" and s.cast.case_at.y > 619., "Case dropped at the curb")
	g.reset()
	step(10.89)
	check(not s.passed, "Courier still holds case")
	await snap("handoff")
	step(.17)
	check(
		s.passed and g.session.hint and g.session.hint.id == "chase", "Buyer signals change of plan"
	)
	shot(CABINET, "cabinet")
	step(.79)
	check(not g.won(), "Too late to cancel by light")
	step(2.37)
	shot(HUB, "gate")
	step(.85)
	check(g.result == "gate" and g.solutions.size() == 3, "Three seals, including a late gate shot")
	g.reset()
	step(.3)
	shot(REAR, "tyre")
	step(.75)
	shot(REAR, "metal")
	step(.75)
	check(not s.pending and g.result == "", "Two holes in same tyre cannot win")
	shot(FRONT, "tyre")
	step(.78)
	check(g.result == "gate" and g.solutions.size() == 3, "Both flats strand the car")
	g.reset()
	step(10.33)
	tap(g.screen(Vector2(810, 547)))
	for i in 2:
		tap(ui.transform * (ui.bottom_right + ui.SCOPE))
	step(.77)
	check(g.zoom == 4. and s.clock < 11., "Scope follows handoff in slow time")
	await snap("grip")
	shot(s.cast.buyer_at, "body")
	check(
		g.result == "blood" and g.finish == 0. and not g.won(),
		"A person takes the hit before failure"
	)
	step(.64)
	check(g.finish < g.RESULTS_AT, "Leave time for reaction")
	g.reset()
	step(.1)
	shot(Vector2(250, 116), "rope")
	step(.74)
	shot(Vector2(447, 116), "rope")
	step(1.3)
	await snap("poster")
	check(
		s.poster._contact.visible and s.poster._contact.position.y == 648.,
		"Poster reaches sidewalk"
	)
	g.reset()
	for pair in [
		[Vector2(212, 294), "tube"],
		[Vector2(1114, 401), "tube"],
		[Vector2(1068, 488), "glass"],
		[Vector2(445, 754), "water"]
	]:
		check(g.fire(pair[0]) == pair[1], "Material at " + str(pair[0]))
		step(.72)
	check(g.fire(TANK) == "tank" and g.rounds == 0, "Cistern on last round")
	step(1.4)
	check(g.result == "tank", "Pending spill beats spent")
	g.reset()
	step(14.97)
	check(g.fire(HUB) == "gate", "Last legal shot")
	step(.8)
	check(g.result == "gate", "Barrier settles past zero")
	g.reset()
	step(15.1)
	check(g.result == "timeout", "An untouched deal escapes")
	g.reset()
	check(g.fire(Vector2(506, 535)) == "cloth", "Umbrella tears independently of owner")
	step(.72)
	var alarm: float = s.cast._cast[2].alarm
	check(
		g.fire(Vector2(280, 808)) == "water" and s.cast._cast[2].alarm == alarm,
		"Second shot does not restart escape"
	)
	g.reset()
	check(g.fire(s.cast.case_at) == "metal", "Case deflects hit")
	g.reset()
	step(3.85)
	shot(s.cast.courier_at, "body")
	check(g.result == "blood", "Clear umbrella cannot shield a visible courier")
	g.reset()
	g.impact.reduced = true
	shot(CABINET, "cabinet")
	check(not g.impact.ink and g.won(), "Reduce flashes preserves result")
	g.reset(true)
	g.command("book")
	step(.7)
	await snap("book")
	check(g.solutions.size() == 3 and g.ledger_open, "Return to contract book")
	print("Tokyo checks: ", checks - failed, " passed, ", failed, " failed")
	g.sound.mute(true)
	g.queue_free()
	for i in 6:
		await process_frame
	await create_timer(.4).timeout
	quit(int(failed > 0))
