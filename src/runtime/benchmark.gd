extends "res://src/ui/drawing.gd"
## A fixed workload for comparing builds on the same handset. The simulation
## advances once per draw. Only a monotonic wall clock measures those draws.
const WARM := 36
const FRAMES := 300
const SHOT := 133
const ROUTES := ["last_ferry", "crossing", "new_york", "tokyo"]
const PLACES := ["Ferry", "Crossing", "Marlowe", "Tokyo"]
const RUN := Rect2(1116, 755, 382, 96)
const EXIT := Rect2(96, 755, 270, 96)
const STATS := ["median", "p95", "slowest_1pct"]
const Record = preload("res://src/runtime/record.gd")
var game
var rows: Array[Dictionary] = []
var previous: Array[Dictionary] = []
var running := false
var _saved := {}
var _device := {}
var _route := 0
var _frame := 0
var _time := 0
var _samples := PackedFloat64Array()
var _warning := ""
var _pressed := -1
var _action := ""


func _ready() -> void:
	game = get_parent().game
	set_process(false)
	_device = _system()
	get_viewport().size_changed.connect(_resize)


func _resize() -> void:
	if running:
		stop("Screen size changed. Repeat the test.")
	queue_redraw()


func _system() -> Dictionary:
	var hz := DisplayServer.screen_get_refresh_rate()
	return {
		"build": str(ProjectSettings.get_setting("application/config/build_number", "local")),
		"model": OS.get_model_name(), "os": OS.get_name(), "version": OS.get_version(),
		"hz": snappedf(hz, .01) if hz > 0. else 0., "cap": Engine.max_fps,
		"width": get_viewport().size.x, "height": get_viewport().size.y
	}


func start() -> void:
	if running or not game.ledger_open:
		return
	# Match contract IDs instead of assuming an order in a custom catalog.
	var indices: Array[int] = []
	for id in ROUTES:
		var index: int = game.catalog.find_custom(func(c): return c.id == id)
		if index < 0:
			_warning = "All four original contracts are required."
			queue_redraw()
			return
		indices.append(index)
	var current := _system()
	if current != _device:
		rows.clear()
		previous.clear()
	_device = current
	if not rows.is_empty():
		previous = rows
	rows = []
	_warning = ""
	_saved = {
		"selection": game.selection, "page": game.page, "process": game.is_processing(),
		"persistent": game.persistent, "record": game.record, "profile": game.profile,
		"rooms": game._rooms_left, "haptics": game.haptics.enabled, "indices": indices,
		"stamp": game.daily.stamp
	}
	game.set_process(false)
	game.persistent = false
	game.haptics.enabled = false
	game.record = {}
	game.profile = Record.new()
	game._rooms_left = [] as Array[int]
	running = true
	set_process(true)
	_samples.resize(FRAMES)
	_prepare(0)


func _prepare(index: int) -> void:
	_route = index
	_frame = -WARM
	var scene: int = _saved.indices[index / 2]
	game.selection = scene
	seed(73403 + index / 2)
	if index % 2 == 0:
		game.load_contract(game.catalog[scene], false)
	else:
		# Rewind the room / route draw as well as the mission clock.
		game.profile = Record.new()
		game._rooms_left.clear()
		game.reset()
		game.power = 4
		game.zoom = 4.
	queue_redraw()


func _process(_dt: float) -> void:
	_sample(Time.get_ticks_usec())


func _sample(now: int) -> void:
	if _frame > 0:
		_samples[_frame - 1] = (now - _time) * .001
	_time = now
	if _frame == FRAMES:
		var row := distribution(_samples)
		row.contract = game.contract.id
		row.zoom = game.power
		if not previous.is_empty():
			row.max_change_pct = change(row, previous[_route])
		rows.append(row)
		if rows.size() == ROUTES.size() * 2:
			stop()
		else:
			_prepare(_route + 1)
		return
	var travel := smoothstep(0., float(FRAMES), _frame)
	var s = game.stage
	var shot := ""
	match _route:
		0:
			game.aim = s.tackle.market_lamp.at
			shot = "lamp"
		1:
			# Look just past the shoulder so the warning marker never
			# covers the deckhand's silhouette against the headlight haze.
			var light: Vector2 = s.car.headlight_at(0) + V(68, -43)
			game.aim = light.lerp(s.crowd.actors[4].position + V(49, -100), travel)
		2:
			game.aim = s.left.position
			shot = "lamp"
		3:
			game.aim = s.left.operator_at.lerp(s.left.position, travel)
		4:
			game.aim = s.service.transform * s.service.box_at(1)
			shot = "fuse"
		5:
			game.aim = s.center(6).lerp(s.center(11), travel)
		6:
			game.aim = s.pole._span(.26)
			shot = "cabinet"
		7:
			game.aim = V(1030, 695).lerp(V(1290, 699), travel)
	if _frame == SHOT and not shot.is_empty() and game.fire(game.aim) != shot:
		stop("Scene changed. Check the %s shot." % PLACES[_route / 2])
		return
	game._process(1. / 60.)
	if game.session.outcome:
		stop("The %s round ended early." % PLACES[_route / 2])
		return
	_frame += 1


static func change(row: Dictionary, prior: Dictionary) -> float:
	var biggest := 0.
	for key in STATS:
		var ratio: float = row[key] / maxf(.001, prior[key])
		biggest = maxf(biggest, absf(ratio - 1.) * 100.)
	return snappedf(biggest, .001)


static func distribution(values: PackedFloat64Array) -> Dictionary:
	var ordered := values.duplicate()
	ordered.sort()
	var count := ordered.size()
	var slow := ceili(count * .01)
	var total := 0.
	for i in slow:
		total += ordered[count - 1 - i]
	# Standard median, nearest rank P95 and mean of the longest intervals.
	return {
		"median": (ordered[(count - 1) / 2] + ordered[count / 2]) * .5,
		"p95": ordered[ceili(count * .95) - 1],
		"slowest_1pct": total / slow,
		"frames": count
	}


func stop(reason := "") -> void:
	if not running:
		return
	set_process(false)
	running = false
	_warning = reason
	if reason.is_empty():
		# Emit only complete runs and do all formatting outside the samples.
		for row in rows:
			print("AlLaylBench ", JSON.stringify(_device.merged(row)))
	else:
		rows.clear()
	randomize()
	game.selection = _saved.selection
	game.page = _saved.page
	game.record = _saved.record
	game.profile = _saved.profile
	game.haptics.enabled = _saved.haptics
	game._rooms_left = _saved.rooms
	game.load_contract(game.catalog[game.selection], true, _saved.stamp)
	game.ledger_open = true
	game.persistent = _saved.persistent
	game.set_process(_saved.process)
	_saved.clear()
	queue_redraw()


func interrupt() -> void:
	_pressed = -1
	stop("Interrupted. Partial times discarded.")


func close() -> void:
	if running:
		stop("Run cancelled. Partial times discarded.")
		return
	game.benchmark = null
	game.controls.clear()
	queue_free()


func _button(pixel: Vector2) -> String:
	var ui = game.hud
	var point: Vector2 = ui.transform.affine_inverse() * pixel
	if running:
		return "back" if point.distance_to(ui.PAUSE + ui.top_right) < 65. else ""
	point -= ui.middle
	if RUN.has_point(point):
		return "run"
	return "back" if EXIT.has_point(point) else ""


func handle(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if not event.echo:
			close()
		return
	if not (event is InputEventScreenTouch or event is InputEventMouseButton):
		return
	var id: int = event.index if event is InputEventScreenTouch else -2
	var action := _button(event.position)
	if event.pressed and _pressed == -1:
		_pressed = id
		_action = action
	elif not event.pressed and _pressed == id:
		_pressed = -1
		if event.canceled or _action != action:
			return
		if action == "run":
			start()
		elif action == "back":
			close()


func _draw() -> void:
	var ui = game.hud
	if running:
		draw_set_transform(ui.bottom_center)
		panel(Rect2(588, 817, 424, 64), 12., BLUE, GOLD)
		label("%d / 8    %s    %d×" % [_route + 1, PLACES[_route / 2], game.power], V(800, 860), 30, GOLD, FONT)
		return
	draw_rect(ui._screen, Color("070920"))
	draw_set_transform(ui.middle)
	glow(V(800, 62), 780., "49378952", .36)
	label("Frame timing", V(800, 87), 58)
	for side in [-1., 1.]:
		diamond(V(800. + 224. * side, 69), 14., GOLD)
	var hz := str(_device.hz) + " Hz" if _device.hz else "Unknown Hz"
	var model := "%s   ·   %s %s   ·   %d × %d   ·   %s" % [
		_device.model, _device.os, _device.version, _device.width, _device.height, hz
	]
	if _device.cap > 0:
		model += "   ·   %d fps cap" % _device.cap
	model += "   ·   Build " + _device.build
	var width := FONT.get_string_size(model, HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x
	label(model, V(800, 148), mini(29, floori(1360. * 29. / width)), SKY, FONT)
	plate(Rect2(96, 180, 1402, 531), 19., COPPER, DARK)
	if rows.is_empty():
		label("Four contracts at 1× and 4×", V(800, 318), 48)
		label("Look for the lantern glass and the haze behind the deckhand.", V(800, 412), 33, GOLD, FONT)
		label("Keep this app in front. Tap Pause to cancel.", V(800, 487), 33, PALE, FONT)
		label("Your progress and settings stay intact.", V(800, 551), 33, PALE, FONT)
	else:
		_table()
	plate(EXIT, 15., GOLD, BLUE)
	label("Back", EXIT.get_center() + V(0, 12), 36)
	plate(RUN, 15., GOLD, ACCENT)
	label("Run test" if rows.is_empty() else "Run again", RUN.get_center() + V(0, 12), 36, DARK)
	var note := _warning
	if note.is_empty():
		note = "300 frames per view" if rows.is_empty() else "Milliseconds per frame"
		if not rows.is_empty() and not previous.is_empty():
			note = "Frame times in ms   ·   Amber above 5%"
	label(note, V(741, 813), 28, PALE, FONT)


func _table() -> void:
	var cols := [576., 800., 1040., 1315.]
	left("Scene", 156., 230., 30, GOLD, FONT)
	var columns := ["Median", "P95", "Worst 1%", "Max change"]
	for j in cols.size():
		label(columns[j], V(cols[j], 230), 30, GOLD, FONT)
	for i in rows.size():
		var y := 288. + 56. * i
		if i % 2 == 0:
			box("171a38", 101, y - 38., 1392, 54)
		left(PLACES[i / 2] + "    %d×" % rows[i].zoom, 156, y, 34)
		for j in STATS.size():
			var key: String = STATS[j]
			var value: float = rows[i][key]
			label("%.2f" % value, V(cols[j], y), 33, PALE, FONT)
		var pct: float = rows[i].get("max_change_pct", -1.)
		var diff := "—" if pct < 0. else "%.1f%%" % pct
		label(diff, V(cols[3], y), 31, ACCENT if pct > 5. else SKY, FONT)
