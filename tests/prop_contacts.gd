extends SceneTree
## Exercise the public cues through the same shots, clock and redraws as play.
const Cel = preload("res://missions/tokyo/cast_ink.gd")
var game
var stage
var events := {}
var failures := 0
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		failures += 1


func record(kind: String, at: Vector2) -> void:
	if kind.begins_with("prop_"):
		if not events.has(kind):
			events[kind] = []
		events[kind].append(Vector3(at.x, at.y, stage.clock))


func tick(t: float) -> void:
	while stage.clock < t - .00001:
		game._process(minf(.04, t - stage.clock))


func replay() -> void:
	game.reset()
	events.clear()


func tea() -> void:
	replay()
	tick(2.1)
	var clerk = stage.cast[Cel.CLERK]
	check(game.fire(Vector2(380, 838)) == "water", "Interrupt a sip")
	tick(2.48)
	check(events.is_empty(), "Cup still in the air")
	game.pause(true)
	game._process(.12)
	game.pause(false)
	check(events.is_empty(), "No clink on pause")
	tick(2.68)
	for i in 5:
		game.refresh()
	game.fire(Vector2(380, 838))
	tick(3.8)
	var taps: Array = events.get("prop_tea", [])
	check(taps.size() == 1, "Clink once on the wood")
	if taps.size() == 1:
		check(absf(taps[0].x - clerk._bones[Cel.UTENSIL].origin.x) < .5, "Cup pan follows the ledge")
		check(absf(taps[0].z - 2.58) < .06, "Ceramic follows the hand")
	replay()
	tick(2.1)
	check(game.fire(clerk._bones[Cel.UTENSIL] * Vector2(0., -6.)) == "glass", "Shatter the cup")
	tick(3.9)
	check(not events.has("prop_tea"), "No set-down after breaking the cup")
	replay()
	tick(4.)
	check(events.get("prop_tea", []).size() == 1, "Normal sip ends with one contact")
	replay()
	tick(.5)
	var courier = stage.cast[Cel.COURIER]
	check(game.fire(courier.center()) == "body", "Courier struck during the approach")
	tick(1.4)
	var drops: Array = events.get("prop_case", [])
	check(drops.size() == 1, "Case latch rattles once")
	if drops.size() == 1:
		check(absf(drops[0].y - courier._floor) < .01, "Use the correct flight of stairs")


func pavement() -> void:
	replay()
	tick(1.6)
	var street = stage.sidewalk
	var paper: Vector2 = street.transform * street.prop(2)
	check(game.fire(paper) == "paper", "Reader drops newsprint")
	check(stage.fx._hits[-1].pieces.size() > 0, "Wet newsprint tears")
	for fragment in stage.fx._hits[-1].pieces:
		check(fragment.style == "scrap", "Only scraps on a torn newspaper")
	tick(2.23)
	check(not events.has("prop_news"), "Paper is still descending")
	game.fire(Vector2(185, 823))
	tick(3.5)
	for i in 4:
		game.refresh()
	var rustles: Array = events.get("prop_news", [])
	check(rustles.size() == 1, "One rustle when the paper lands")
	if rustles.size() == 1:
		check(absf(rustles[0].z - 3.13) < .05, "Paper finishes fluttering before it lands")
	check(events.get("prop_case", []).size() == 1, "The porter releases the other case")
	replay()
	tick(1.6)
	game.fire(street.transform * street.prop(1))
	tick(1.8)
	replay()
	tick(2.)
	check(events.is_empty(), "No pending sound survives a replay")


func accessories() -> void:
	# Same room, a few pixels apart. The thumb must still win against
	# the much larger shape behind it, even through the zoom transform.
	seed(44)
	var shots := [
		[3, Vector2(0., -9.8), "glass"],
		[4, Vector2(4., -6.), "metal"],
		[5, Vector2(22., 13.), "metal"],
		[7, Vector2(1.3, -8.4), "glass"],
		[7, Vector2(0., -2.), "body"],
		[10, Vector2(23., -1.1), "wood"],
		[11, Vector2(-2., -6.), "paper"],
		[11, Vector2(-2., -1.), "body"],
		[12, Vector2(-1.34, -11.45), "metal"]
	]
	for shot in shots:
		replay()
		var room = stage.rooms[shot[0]]
		for attempt in 12:
			if room.role == "guest":
				break
			replay()
			room = stage.rooms[shot[0]]
		stage.offset = 0.
		stage.clock = fposmod(7. - room._shift, 24.)
		game.zoom = 4.
		game.aim = stage.center(room.index)
		game.refresh()
		var actor = room.guest
		var local: Vector2 = room._cast_layer.position + actor.transform * actor._prop.transform * shot[1]
		var point: Vector2 = stage.room_point(room.index, local)
		var kind: String = game.fire(game.unproject(game.screen(point)))
		check(kind == shot[2], "Room %s expected %s, found %s" % [room.index, shot[2], kind])
		if shot[2] == "body":
			check(game.result == "innocent" and actor._action == "die", "Visible thumb takes the hit")
		else:
			check(game.result.is_empty() and actor._prop.dropped, "Only the exposed item falls")


func run() -> void:
	game = preload("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	game.sound.mute(true)
	for id in [3, 2]:
		game.load_contract(game.catalog[id], false)
		stage = game.stage
		stage.cue.connect(record)
		if id == 3:
			tea()
		else:
			pavement()
			accessories()
	for key in ["prop_tea", "prop_news", "prop_case"]:
		check(game.sound.CUES[key].get_length() > .3, "Packed sound %s" % key)
	print("Prop contact checks: ", checks, " failed: ", failures)
	game.free()
	quit(int(failures > 0))
