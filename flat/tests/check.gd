extends SceneTree
## Plays the level many ways without drawing it, and checks what must be true.
##   godot --headless --script tests/check.gd -- only=endings,props
const Night := preload("res://tests/night.gd")
const Aim := preload("res://tests/aim.gd")
const Game := preload("res://src/game.gd")
const SUITES := ["endings", "props", "reset", "chance", "touches", "screens", "keeping"]

var passed := 0
var failed := 0


func _initialize() -> void:
	run.call_deferred()


func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return other


func run() -> void:
	for suite in arg("only", ",".join(SUITES)).split(","):
		var before := failed
		var count := passed
		await call(suite)
		print("%-8s %d passed, %d failed" % [suite, passed - count, failed - before])
	quit(1 if failed else 0)


func check(what: String, ok: bool, more := "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAILED  %s%s" % [what, "  (%s)" % more if more else ""])


# --- How a night can end ------------------------------------------------------


const WAYS := [
	["nobody does anything", "", "away"],
	["the letter as it comes out", "12.9:letter", "torn"],
	["the letter between two hands", "14.3:letter", "torn"],
	["the letter under the buyer's nose", "15.6:letter", "torn"],
	["the chain over the letter", "13.9:hall.chain", "burnt"],
	["the rope once the letter's pocketed", "19.0:rope", "gate"],
	["the rope in the nick of time", "21.4:rope", "gate"],
	["the rope a moment too late", "22.3:rope", "away"],
	["the hall lamp once the letter's pocketed", "18.6:hall", "dark"],
	["the hall lamp's chain once it's pocketed", "18.6:hall.chain", "dark"],
	["the rope before they meet", "10.0:rope", "bolted"],
	["the rope before he sets out", "1.0:rope", "gate"],
	["the hall lamp before they meet", "6.0:hall", "bolted"],
	["the tower's lamp before they meet", "10.0:tower", "bolted"],
	["the tower's lamp once the letter's pocketed", "18.6:tower", "away"],
	["the courier's hat on the way in", "9.0:courier.hat", "bolted"],
	["a stray round by the balcony", "12.0:1180:330", "bolted"],
	["the courier", "9.0:courier", "hit"],
	["the buyer", "5.0:buyer", "hit"],
	["the guard", "4.0:guard", "hit"],
	["the porter", "4.0:porter", "hit"],
	["the server", "4.0:server", "hit"],
	["the patron", "4.0:patron", "hit"],
	["three in the sky, early", "1.0:60:40;2.0:60:40;3.0:60:40", "away"],
]


func endings() -> void:
	var night := Night.new(root)
	for way in WAYS:
		var end := night.play(way[1])
		check(way[0] + " ends in " + way[2], end == way[2], "%s at %.1f s, struck %s" % [end, night.when, night.kinds])
		check(way[0] + " is decided in time", night.when > 0. and night.when <= night.session.contract.deadline + 1.6, "%.1f s" % night.when)
	# The guard's under the load when it drops.
	var end := ""
	for i in 24:
		night.begin()
		while night.stage.clock < 3. + i * .5:
			night.step()
		if absf(night.stage.guard.place() - night.stage.gate.load_at.x) < 20.:
			night.fire(Aim.at(night.stage, "rope"))
			while not night.session.outcome and night.session.elapsed < 46.:
				night.step()
			end = night.session.outcome.id
			break
	check("the load on the guard ends in crushed", end == "crushed", end)


# --- Everything a round can change ----------------------------------------------


## When, what, what it says it is, and the sounds it must make.
const THINGS := [
	[4., "lantern", "lamp", []], [4., "lantern.chain", "metal", []], [4., "hall", "lamp", []], [4., "hall.chain", "metal", []],
	[4., "tower", "lamp", []], [4., "tower.chain", "metal", []], [4., Vector2(1540., 28.), "crate", []], [4., Vector2(1613., 120.), "crate", []],
	[4., "rope", "rope", []], [4., "load", "crate", []], [4., "crate", "crate", []], [4., "glass", "glass", []], [4., "dallah", "metal", ["brass"]],
	[4., "teapot", "metal", ["brass"]], [4., "cup", "glass", []], [4., "box", "crate", ["box"]], [4., "window", "lamp", []], [4., "spear", "metal", []],
	[4., "guard.hat", "hat", []], [4., "porter.hat", "hat", []], [4., "server.hat", "hat", []], [9., "courier.hat", "hat", []],
	[4., "dish", "crock", []], [4., "pot", "metal", ["brass"]], [4., "jar", "crock", []], [4., "vase", "crock", []], [4., "flask", "crock", []], [4., "horn", "crock", []],
	[4., "pot0", "pot", []], [4., "pot1", "pot", []], [4., "pot2", "pot", []],
	[4., Vector2(300., 350.), "cloth", []], [4., Vector2(1000., 560.), "stone", []], [4., Vector2(1000., 800.), "stone", []], [4., Vector2(1000., 320.), "crate", []],
	[4., Vector2(300., 130.), "air", []], [4., Vector2(700., 60.), "air", []],
]


func props() -> void:
	var night := Night.new(root)
	for row in THINGS:
		night.begin()
		while night.stage.clock < row[0]:
			night.step()
		var kind := night.fire(Aim.at(night.stage, row[1]))
		check("%s gives %s" % [row[1], row[2]], kind == row[2], kind)
		for i in 240:
			night.step()
		for sound in row[3]:
			check("%s sounds like %s" % [row[1], sound], night.cues.has(sound), str(night.cues))
		check("%s hurts nobody" % row[1], not night.stage.facts.get("hurt", false))
		check("%s settles" % row[1], not night.stage.pending)


# --- A new night starts clean ---------------------------------------------------


const EVERYTHING := [
	"4.0:lantern;4.1:hall;4.2:rope;4.3:load;4.4:crate;4.5:glass;4.6:dallah;4.7:teapot;4.8:box;4.9:window;5.0:spear;5.2:guard.hat;5.3:porter.hat;5.4:server.hat;5.5:dish;5.6:pot;5.7:jar;5.8:vase;5.9:flask;6.0:horn;6.1:pot0;6.2:pot1;6.3:pot2;6.4:300:350;6.5:1000:560;6.6:1000:320;6.7:300:130;6.9:lantern.chain;7.1:hall.chain;7.3:tower;7.5:1540:28;7.7:tower.chain",
	"4.0:lantern.chain;4.2:hall.chain;4.4:tower.chain;5.0:cup;6.0:guard;6.2:porter;6.4:server;6.6:patron;7.0:courier;7.2:buyer",
	"13.9:hall.chain",
	"12.9:letter",
	"18.6:hall",
	"19.0:rope",
]


func reset() -> void:
	var fresh := Night.new(root)
	var used := Night.new(root)
	for i in EVERYTHING.size():
		used.begin()
		var list := Aim.read(EVERYTHING[i])
		while used.stage.clock < [14., 14., 24., 26., 34., 34.][i]:
			while not list.is_empty() and used.stage.clock >= list[0][0]:
				used.stage.shoot(Aim.at(used.stage, list.pop_front()[1]))
			used.step()
		used.begin()
		fresh.begin()
		var odd := Night.differ(fresh.state(), used.state())
		check("night %d leaves nothing behind" % i, odd.is_empty(), "\n    ".join(odd.slice(0, 8)))
		for s in 16 * 60:
			fresh.step()
			used.step()
		odd = Night.differ(fresh.state(), used.state())
		check("the night after %d goes the same way" % i, odd.is_empty(), "\n    ".join(odd.slice(0, 8)))


# --- Three rounds anywhere, at any time --------------------------------------------


func chance() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(arg("seed", "5"))
	var night := Night.new(root)
	var names := ["letter", "rope", "hall", "hall.chain", "lantern", "lantern.chain", "tower", "tower.chain", "load", "crate", "teapot", "box", "window", "spear", "guard.hat", "porter.hat", "server.hat", "pot1", "glass", "dallah"]
	var ends := {}
	for n in int(arg("nights", "24")):
		night.begin()
		var due := []
		for i in 3:
			due.append([rng.randf_range(.5, 26.), names[rng.randi() % names.size()] if rng.randf() < .7 else Vector2(rng.randf_range(0., 1600.), rng.randf_range(0., 900.))])
		due.sort_custom(func(a, b) -> bool: return a[0] < b[0])
		var story := str(due)
		var sane := true
		while not night.session.outcome and night.session.elapsed < 48.:
			while not due.is_empty() and night.stage.clock >= due[0][0]:
				night.fire(Aim.at(night.stage, due.pop_front()[1]))
			night.step()
			for part in night.stage.parts:
				for p in [0, 20, 60, 100, 140]:
					sane = sane and part.who.pts[p].is_finite()
		var end: String = night.session.outcome.id if night.session.outcome else "nothing"
		ends[end] = ends.get(end, 0) + 1
		check("night %d ends" % n, end != "nothing", story)
		check("night %d keeps everybody whole" % n, sane, story)
		check("night %d blames a round only for a body" % n, (end == "hit") == ("body" in night.kinds), "%s %s" % [end, night.kinds])
		if night.session.outcome and night.session.outcome.success:
			check("night %d is won by the letter" % n, night.stage.facts.get("letter.out", false), "%s %s %s" % [end, night.kinds, story])
	print("  ", ends)


# --- Fingers ------------------------------------------------------------------------


var game


func open(size := Vector2i(1600, 900)) -> void:
	if game:
		game.queue_free()
		await process_frame
	root.size = size
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	game = Game.new()
	game.keeps = false
	root.add_child(game)
	game.set_process(false)
	await pass_time(1.2)


func pass_time(long: float) -> void:
	for i in ceili(long * 60.):
		game.step(1. / 60.)
	await process_frame
	await process_frame


func touch(at: Vector2, down: bool, finger := 0, lost := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = down
	e.canceled = lost
	game._input(e)


func drag(at: Vector2, finger := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = at
	game._input(e)


func tap(at: Vector2, finger := 0) -> void:
	touch(at, true, finger)
	touch(at, false, finger)


func key(code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	game._input(e)


## The middle of a button, on the canvas.
func spot(id: String) -> Vector2:
	if game.state == Game.PLAY:
		var hud = game.hud
		match id:
			"fire": return hud.transform * (hud.DIAL + Vector2(hud._right, hud._low))
			"pause": return hud.transform * (hud.PAUSE + Vector2(hud._right, 0.))
			"zoom": return hud.transform * (hud.LENS.get_center() + Vector2(0., hud._low))
	if not game.card._spots.has(id):
		return Vector2(-999., -999.)
	return game.card.transform * (game.card._spots[id] as Rect2).get_center()


func touches() -> void:
	await open()
	check("the title has a way in", game.button_at(spot("start")) == "start", str(game.card._spots))
	tap(Vector2(900., 300.))
	await pass_time(.5)
	check("a tap beside the button does nothing", game.state == Game.TITLE)
	tap(spot("start"))
	check("a tap while the circle shuts does nothing", game.state == Game.TITLE)
	tap(spot("start"))
	await pass_time(1.3)
	check("Begin starts a round", game.state == Game.PLAY and game.session.rounds == 3)

	# One finger, far out.
	touch(Vector2(700., 300.), true)
	check("at 1x the sight jumps to the finger", game.aim.distance_to(Vector2(700., 300.)) < 1., str(game.aim))
	drag(Vector2(760., 340.))
	check("and goes with it", game.aim.distance_to(Vector2(760., 340.)) < 1., str(game.aim))
	touch(Vector2(760., 340.), false)
	check("letting go leaves it there", game.aim.distance_to(Vector2(760., 340.)) < 1., str(game.aim))

	# The trigger.
	var was: Vector2 = game.aim
	tap(spot("fire"))
	check("the trigger spends a round", game.session.rounds == 2)
	tap(spot("fire"))
	check("the bolt has to go home first", game.session.rounds == 2)
	check("the trigger doesn't move the sight", game.aim == was)
	await pass_time(.9)

	# Two fingers: one aims and the other works.
	touch(Vector2(400., 400.), true, 0)
	drag(Vector2(500., 420.), 0)
	was = game.aim
	tap(spot("fire"), 1)
	check("a second finger fires", game.session.rounds == 1)
	touch(Vector2(500., 420.), false, 0)
	check("and lifting the first doesn't move the sight", game.aim == was)
	touch(Vector2(500., 420.), true, 0)
	tap(spot("zoom"), 1)
	check("a second finger works the lens", game.power == 2)
	touch(Vector2(500., 420.), false, 0)
	tap(spot("zoom"))
	check("so does the first", game.power == 4)
	tap(spot("zoom"))
	check("and round to the start again", game.power == 1)
	await pass_time(.6)

	# Pinching.
	touch(Vector2(700., 450.), true, 0)
	touch(Vector2(780., 450.), true, 1)
	for i in 12:
		drag(Vector2(700. - i * 14., 450.), 0)
		drag(Vector2(780. + i * 14., 450.), 1)
	check("spreading two fingers goes in", game.power == 4, str(game.power))
	for i in 12:
		drag(Vector2(546. + i * 15., 450.), 0)
		drag(Vector2(934. - i * 15., 450.), 1)
	check("closing them comes out", game.power == 1, str(game.power))
	touch(Vector2(700., 450.), false, 0)
	was = game.aim
	touch(Vector2(780., 450.), false, 1)
	check("neither release counts as a tap", game.aim == was)

	# Close up, a drag counts at the scale of the picture.
	tap(spot("zoom"))
	tap(spot("zoom"))
	await pass_time(1.)
	was = game.aim
	touch(Vector2(700., 450.), true)
	check("close up a touch alone moves nothing", game.aim == was)
	drag(Vector2(780., 450.))
	touch(Vector2(780., 450.), false)
	check("close up a drag goes less far, by as much as things have grown", absf(game.aim.x - was.x - 80. / game.GROW[4]) < 1.5, str(game.aim - was))
	await pass_time(.3)
	was = game.aim
	tap(Vector2(900., 450.))
	check("close up a tap moves the sight there", absf(game.aim.x - was.x - 100. / game.GROW[4]) < 2., str(game.aim - was))

	# The system takes the touch away.
	touch(Vector2(700., 450.), true)
	touch(Vector2(700., 450.), false, 0, true)
	check("a lost touch lets go", game.controls.finger == -1)
	tap(spot("zoom"))
	check("and the next one works", game.power == 1)

	# Pause and out.
	tap(spot("pause"))
	await pass_time(.8)
	check("pause", game.state == Game.PAUSE)
	var clock: float = game.stage.clock
	await pass_time(.5)
	check("nothing moves while it's paused", game.stage.clock == clock)
	tap(spot("pause"))
	await pass_time(.8)
	check("resume", game.state == Game.PLAY and game.stage.clock > clock)
	check("with the rounds that were left", game.session.rounds == 1)
	tap(spot("pause"))
	await pass_time(.8)
	tap(spot("again"))
	await pass_time(1.3)
	check("start again from pause", game.state == Game.PLAY and game.session.rounds == 3 and game.stage.clock < 1.5, str(game.stage.clock))
	tap(spot("pause"))
	await pass_time(.8)
	tap(spot("title"))
	await pass_time(1.5)
	check("leave from pause", game.state == Game.TITLE)
	tap(spot("start"))
	await pass_time(1.3)
	check("and in again", game.state == Game.PLAY)

	# Somebody's hit: the card, and on from there.
	game.aim = Aim.at(game.stage, "porter")
	tap(spot("fire"))
	check("a round in the porter ends it", game.session.outcome != null and game.session.outcome.id == "hit")
	tap(spot("fire"))
	check("and there's no second shot", game.session.rounds == 2)
	await pass_time(3.)
	check("the card comes up", game.state == Game.RESULT)
	check("nothing is marked as found", game.found.is_empty())
	tap(spot("again"))
	await pass_time(1.3)
	check("try again", game.state == Game.PLAY and game.session.outcome == null)

	# The phone's own button and the keys.
	game.back()
	check("back pauses", game.state == Game.PAUSE)
	game.back()
	check("back again resumes", game.state == Game.PLAY)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("a call pauses it", game.state == Game.PAUSE)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check("and it waits for you", game.state == Game.PAUSE)
	await pass_time(.6)
	key(KEY_ENTER)
	check("Enter resumes", game.state == Game.PLAY)
	key(KEY_Z)
	check("Z works the lens", game.power == 2)
	key(KEY_SPACE)
	check("Space fires", game.session.rounds == 2)
	key(KEY_R)
	await pass_time(1.3)
	check("R does nothing in the middle of a round", game.session.rounds == 2)
	key(KEY_ESCAPE)
	await pass_time(.5)
	key(KEY_R)
	await pass_time(1.3)
	check("R starts again from pause", game.state == Game.PLAY and game.session.rounds == 3)


# --- Every shape of screen -------------------------------------------------------------


const SIZES := [
	Vector2i(1600, 900), Vector2i(2400, 1080), Vector2i(2340, 1080), Vector2i(2520, 1080), Vector2i(1280, 720), Vector2i(800, 360),
	Vector2i(1600, 1200), Vector2i(2560, 1600), Vector2i(2208, 1840), Vector2i(1024, 768),
]


func screens() -> void:
	for size: Vector2i in SIZES:
		await open(size)
		var name := "%dx%d" % [size.x, size.y]
		var all := Rect2(Vector2.ZERO, game.canvas)
		await words(name + " title", all, ["start", "sound", "calm"])
		tap(spot("start"))
		await pass_time(1.4)
		for id in ["fire", "pause", "zoom"]:
			check("%s %s is on the glass" % [name, id], all.has_point(spot(id)) and game.button_at(spot(id)) == id, str(spot(id)))
		# The picture reaches every edge, near and far, wherever they look.
		for power in [1, 2, 4]:
			game.power = power
			for at in [Vector2.ZERO, all.size * .5, all.size]:
				game.aim = game._view.affine_inverse() * at
				await pass_time(.5)
				var painted := Rect2(Game.MID - Game.PAINTED * .5, Game.PAINTED) if power == 1 else Game.REACH
				var corners: Rect2 = game._view * painted
				check("%s is covered at %dx" % [name, power], corners.grow(1.).encloses(all), "%s in %s" % [all, corners])
		tap(spot("pause"))
		await pass_time(.8)
		await words(name + " pause", all, ["pause", "again", "title", "sound", "calm"])
		for rule in game.contract.endings:
			game.session.outcome = rule
			game._show_result()
			await pass_time(1.6)
			await words("%s %s" % [name, rule.id], all, ["again", "title"])


## Every button is on the screen, clear of the picture and of the others.
func words(where: String, all: Rect2, ids: Array) -> void:
	await process_frame
	var spots: Dictionary = game.card._spots
	var eye: Vector2 = game.card.eye_at()
	var seen := []
	for id in ids:
		if not spots.has(id):
			check("%s has %s" % [where, id], false)
			continue
		var r: Rect2 = game.card.transform * (spots[id] as Rect2)
		check("%s: %s is on the screen" % [where, id], all.encloses(r), "%s in %s" % [r, all])
		var near := eye.clamp(r.position, r.end)
		check("%s: %s is clear of the picture" % [where, id], near.distance_to(eye) > game.card.eye_radius() + 18., str(r))
		for other in seen:
			check("%s: %s is clear of %s" % [where, id, other[0]], not r.grow(-4.).intersects(other[1]), "%s %s" % [r, other[1]])
		seen.append([id, r])
	check("%s: the picture is on the screen" % where, all.grow(-4.).encloses(Rect2(eye - Vector2.ONE * game.card.eye_radius(), Vector2.ONE * game.card.eye_radius() * 2.)), str(eye))


# --- What's kept ------------------------------------------------------------------------


func keeping() -> void:
	var path := "user://check.cfg"
	for end in ["", ".bak", ".tmp", ".bak.tmp"]:
		DirAccess.remove_absolute(path + end)
	await open()
	game.keeps = true
	game.save_at = path
	game.found["torn"] = true
	game.command("calm")
	game.command("sound")
	var next = Game.new()
	next.save_at = path
	root.add_child(next)
	next.set_process(false)
	check("endings are kept", next.found.has("torn") and not next.found.has("gate"), str(next.found))
	check("so are the switches", next.calm and next.muted)
	# The file goes, and its copy takes over.
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("half a fi")
	broken.close()
	var last = Game.new()
	last.save_at = path
	root.add_child(last)
	last.set_process(false)
	check("a torn save falls back on its copy", last.found.has("torn"), str(last.found))
	for end in ["", ".bak", ".tmp", ".bak.tmp", ".damaged"]:
		DirAccess.remove_absolute(path + end)
