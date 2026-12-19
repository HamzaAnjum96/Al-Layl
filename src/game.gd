extends Node2D
## Play shell. A mission supplies the set, the objectives and the rules.
## This script can play any stage with the runtime/stage.gd interface.
const MAX_POWER := 4
const LENS_STOPS := [1, 2, MAX_POWER]
const Contract = preload("res://src/runtime/contract.gd")
const RoundSession = preload("res://src/runtime/round.gd")
const Photo = preload("res://src/runtime/photo.gd")
const Controls = preload("res://src/runtime/controls.gd")
const TOKYO_GLASS = preload("res://missions/tokyo/night.gdshader")
const GLASS = preload("res://src/film.gdshader")
const NIGHT_GLASS = preload("res://missions/new_york/night.gdshader")
# Stage coordinates never move. Wide phones see extra scenery to either side.
const MID = Vector2(800, 450)
const SIZE = MID * 2.
const MAX_WIDTH := 2200.
const RESULTS_AT := 1.12
const MATERIALS := {
	"cabinet": "metal",
	"needle": "metal",
	"radio": "metal",
	"tank": "water",
	"gate": "metal",
	"tyre": "metal",
	"tube": "glass",
	"cloth": "rope",
	"curtain": "glass",
	"mark": "body",
	"decoy": "body",
	"train": "metal",
	"signal": "glass",
	"phone": "metal",
	"fuse": "metal",
	"neon": "glass",
	"window": "glass",
	"steam": "metal",
	"operator": "body",
	"wheel": "metal",
	"engine": "metal",
	"boat": "wood",
	"sail": "rope",
	"fruit": "fruit",
	"headlight": "glass",
	"lamp": "glass"
}
const FEEDBACK := {
	"cabinet": "Circuit cut",
	"needle": "Needle lifted",
	"radio": "Radio silent",
	"tank": "Tank breached",
	"gate": "Crossing jammed",
	"tyre": "Tyre hit",
	"tube": "Tube broken",
	"cloth": "Umbrella loose",
	"curtain": "Curtain torn",
	"train": "Train in the way",
	"signal": "Next train held",
	"fuse": "Hotel dark",
	"phone": "Line ringing",
	"neon": "Light out",
	"window": "Light out",
	"steam": "Steam released",
	"operator": "Guard down",
	"rope": "Line cut",
	"wheel": "Tire hit",
	"engine": "Engine stalled",
	"lamp": "Light out",
	"headlight": "Light out",
	"sail": "Sail down",
	"pot": "Clay shattered",
	"glass": "Glass shattered",
	"fruit": "Fruit spilled"
}

@export var catalog: Array[Contract]
var contract: Contract
var stage
var session: RoundSession
var controls := Controls.new()
var photo: Photo
var profile := preload("res://src/runtime/record.gd").new()
# Load once with the game. A typed preload keeps the motor script
# referenced at shutdown in Godot 4.6.1 bytecode exports.
var haptics = load("res://src/runtime/haptics.gd").new()
var impact := preload("res://src/runtime/impact.gd").new()
var _landing := Vector2.INF
var _depth_plate
var _wireless
var _impact_flash := false
var persistent := true
var lead := 0.
var solutions: Dictionary = {}
var _rooms_left: Array[int] = []
var record: Dictionary = {}
var selection := 0
var preview := false
var ledger_open := false:
	set(value):
		ledger_open = value
		book_age = 0.
var book_age := 0.
var page := 0
var discovered := false
var _seeking := false
var readying := true
var paused := false
var pending_action := ""
var _owns_pause := false
var muted := false
var finish := 0.
var _body_first := false
var time := 0.
var view_size := SIZE
var view_mid := MID
var field := Rect2(Vector2.ZERO, SIZE)
var _cover := 1.
var _safe_pixels := Rect2i()
var _inset_clock := 0.
var aim := MID
var drift := Vector2.ZERO
var zoom := 1.
var power := 1
var _lens_velocity := 0.
var _pan := Vector2.ZERO
var _pan_age := 0.
var _pan_duration := 0.
var cycle_age := INF
var shake := 0.
var message := ""
var message_time := 0.
var last_impact := Vector2.ZERO
var last_kind := ""
var sight := ""
var flash_left := 0.
var resisted := 0.
var highlight := 0.
var limit := 0.
var brief_time := 0.
var _rain_strength := 0.
var _can_inspect := false
var _danger := false
var result: String:
	get:
		return session.outcome.id if session and session.outcome else ""
var rounds: int:
	get:
		return session.rounds
var cooldown: float:
	get:
		return session.cooldown
var held: String:
	get:
		return controls.held

@onready var front = $Foreground
@onready var sound = $Sound
@onready var hud = $HUD
@onready var film: ShaderMaterial = $Optics.material


func _ready() -> void:
	# The controller and HUD handle Resume even while the simulation is suspended.
	process_mode = Node.PROCESS_MODE_ALWAYS
	$World.process_mode = Node.PROCESS_MODE_PAUSABLE
	$Foreground.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud.game = self
	controls.game = self
	get_viewport().size_changed.connect(_resize_view)
	_resize_view()
	preview = contract != null
	persistent = persistent and not preview
	if persistent:
		muted = profile.restore(catalog, record)
		impact.reduced = profile.reduced_flashes()
		haptics.enabled = profile.haptics_enabled()
		sound.mute(muted)
	var completed := false
	if not preview:
		# The next open contract is the landing page on a return visit.
		# A finished campaign opens the route book instead.
		if persistent:
			completed = true
			for i in catalog.size():
				if record.get(catalog[i].id, {}).is_empty():
					selection = i
					completed = false
					break
		contract = catalog[selection]
	load_contract(contract, not preview)
	if completed:
		ledger_open = true


func _resize_view() -> void:
	# The physical display, the expanded canvas and the authored stage occupy
	# different coordinate spaces. Keep the scope and touch in canvas units.
	view_size = get_viewport_rect().size
	view_mid = view_size * .5
	$Optics.size = view_size
	film.set_shader_parameter("view_size", view_size)
	front.position = Vector2(0., view_size.y - SIZE.y)
	_fit_plate()
	_layout_safe_area(DisplayServer.get_display_safe_area())
	if session:
		refresh()


func _fit_plate() -> void:
	# Tall displays can reveal the extra roofs and foreground authored for
	# Tokyo. Keep the railway and upper suite visible together.
	var height := 1600. if contract and contract.motif == "tokyo" else SIZE.y
	_cover = maxf(1., maxf(view_size.y / height, view_size.x / MAX_WIDTH))
	var span := SIZE.max(view_size / _cover)
	field = Rect2(MID - span * .5, span)
	aim = clamp_aim(aim)


func _layout_safe_area(pixels: Rect2i) -> void:
	controls.clear()
	_safe_pixels = pixels
	var canvas := Rect2(Vector2.ZERO, view_size)
	# Insets are in screen pixels. Convert to window pixels and undo Godot's
	# stretch before positioning the controls. Scenery still fills the glass.
	var local := Rect2(pixels)
	local.position -= Vector2(DisplayServer.window_get_position())
	var safe := canvas.intersection(get_viewport().get_final_transform().affine_inverse() * local)
	hud.layout(view_size, safe if safe.has_area() else canvas)


func clamp_aim(at: Vector2) -> Vector2:
	return at.clamp(field.position, field.end)


func load_contract(definition: Contract, briefing := true) -> void:
	var issues := definition.validate()
	if not issues.is_empty():
		push_error("Invalid contract: " + ", ".join(issues))
		return
	if stage:
		if photo:
			photo.leave()
		$World.remove_child(stage)
		stage.queue_free()
	contract = definition
	_fit_plate()
	front.tokyo = contract.motif == "tokyo"
	film.shader = { "city": NIGHT_GLASS, "tokyo": TOKYO_GLASS }.get(contract.motif, GLASS)
	film.set_shader_parameter("view_size", view_size)
	stage = contract.stage.instantiate()
	$World.add_child(stage)
	_depth_plate = stage.get("lens")
	_wireless = stage.get("receiver")
	film.set_shader_parameter("depth_field", null)
	film.set_shader_parameter("focus_pull", Vector2.ZERO)
	_can_inspect = stage.has_method("sight")
	_danger = stage.has_method("exposure_fraction")
	stage.fact.connect(_on_fact)
	stage.impact.connect(_land)
	impact.bind(stage)
	stage.cue.connect(_cue)
	if not record.has(contract.id):
		record[contract.id] = {}
	solutions = record[contract.id]
	reset(briefing)


func reset(briefing := false) -> void:
	haptics.cancel()
	if paused:
		pause(false)
	pending_action = ""
	ledger_open = false
	discovered = false
	impact.clear()
	_landing = Vector2.INF
	_impact_flash = false
	brief_time = 0.
	sight = ""
	resisted = 0.
	highlight = 0.
	flash_left = 0.
	limit = contract.deadline
	if stage.has_method("quiet_deadline"):
		limit = minf(limit, stage.quiet_deadline())
	session = RoundSession.new(contract)
	session.ended.connect(_outcome)
	time = 0.
	finish = 0.
	_body_first = false
	paused = false
	readying = briefing
	lead = 0. if briefing else 1.
	zoom = 1.
	power = 1
	_lens_velocity = 0.
	_pan = Vector2.ZERO
	_pan_duration = 0.
	aim = MID
	drift = Vector2.ZERO
	shake = 0.
	cycle_age = INF
	last_kind = ""
	message_time = 0.
	controls.clear()
	sound.reset()
	var shower = stage.get_node_or_null("Rain")
	_rain_strength = (
		shower.intensity if stage.rain and shower and "intensity" in shower else float(stage.rain)
	)
	sound.set_rain(stage.rain, _rain_strength)
	film.set_shader_parameter("wet", _rain_strength)
	sound.set_rooftop(contract.motif == "watch", contract.motif == "city", contract.motif == "tokyo")
	film.set_shader_parameter("optic_scale", 1.20 if contract.motif in ["city","tokyo"] else 1.)
	if contract.motif == "city":
		stage.reserve(_rooms_left, profile.last_room)
	elif contract.motif == "tokyo":
		stage.previous = profile.last_trip
	stage.start()
	if not briefing:
		_begin_attempt()
	_process(0.)


func _save_progress() -> void:
	if persistent:
		profile.save(muted, record, impact.reduced, haptics.enabled)


func _begin_attempt() -> void:
	if contract.motif == "tokyo":
		profile.last_trip = stage.case.trip.roster
		_save_progress()
	elif contract.motif == "city":
		profile.last_room = _rooms_left.pop_back()
		_save_progress()


func start() -> void:
	if not readying or ledger_open:
		return
	readying = false
	_begin_attempt()
	controls.clear()
	sound.unseal()
	sound.play("fade")
	hud.queue_redraw()


func _on_fact(key: String, value: bool) -> void:
	session.flag(key, value)
	if value and contract.motif == "tokyo" and key in ["first", "identified"]:
		highlight = 1.1
		message = "Contact logged" if key == "first" else "Both identified   ·   Take out all three"
		message_time = 1.65
	if value and key == "passed" and contract.skip_to > 0. and not session.outcome:
		highlight = 1.2
		if not _seeking:
			sound.play("ready")


func _cue(kind: String, at: Vector2) -> void:
	if _seeking:
		return
	sound.play(kind, at.x / MID.x - 1.)


func _land(at: Vector2, kind: String) -> void:
	_landing = at
	stage.burst(at, kind)
	var cue: String = {"crate":"crate", "lamp":"glass", "water":"water"}.get(kind, "wood")
	_cue(cue, at)
	if kind == "crate":
		shake = maxf(shake, .44)
		haptics.play(haptics.LAND)


func _outcome(rule) -> void:
	if rule.success:
		discovered = not solutions.has(rule.id)
		solutions[rule.id] = true
		_save_progress()
		# A rope may settle the puzzle several steps after its bullet.
		# Do not give a later miss credit for the landing.
		if contract.decisive_fact.is_empty() and not session.shots.is_empty():
			var shot: Dictionary = session.shots.back()
			if _landing.is_finite():
				impact.strike(_landing)
			elif shot.time == session.elapsed and shot.kind != "air":
				impact.strike(shot.position)
	finish = 0.
	message_time = 0.
	controls.clear()
	# Lock the attempt immediately. Give the victim the full reaction
	# before playing the failure sting or pulling the camera out.
	_body_first = not rule.success and MATERIALS.get(last_kind, last_kind) == "body"
	if not _body_first:
		sound.play("win" if rule.success else "lose")


func won() -> bool:
	return session.outcome != null and session.outcome.success


func fire(at: Vector2) -> String:
	if paused or readying or session.outcome:
		return ""
	if not session.ready_to_fire():
		if cooldown > 0. and rounds > 0:
			resisted = minf(cooldown, .28)
			hud.queue_redraw()
		return ""
	_impact_flash = false
	cycle_age = 0.
	flash_left = .32
	shake = 1.
	sound.play("shot")
	var key := contract.decisive_fact
	var previously_clear: bool = not key.is_empty() and session.facts.get(key, false)
	var kind: String = stage.shoot(at)
	haptics.play(haptics.SHOT if kind == "air" else haptics.HIT)
	last_impact = at
	last_kind = kind
	session.register(at, kind)
	var surface: String = stage.impact_material(at, kind, MATERIALS.get(kind, kind))
	if kind == "cabinet":
		_cue("breaker", at)
	elif kind in ["needle", "radio"]:
		_cue("needle", at)
		if kind == "radio":
			_cue("glass" if contract.motif == "city" else "metal", at)
	elif kind == "tyre" or (kind == "wheel" and contract.motif == "city"):
		_cue("puncture", at)
	else:
		_cue("wood" if surface == "fruit" else surface, at)
	stage.burst(at, "lamp" if kind == "lamp" else surface)
	sound.chase(true)
	message = FEEDBACK.get(kind, "")
	message_time = 1.15
	session.advance(0., stage.pending)
	if (
		not key.is_empty()
		and not previously_clear
		and session.facts.get(key, false)
		and kind != "air"
	):
		impact.strike(at)
	# Capture the muzzle flash even on slow displays.
	refresh()
	return kind


func _process(delta: float) -> void:
	# A system bar or cutout can change independently of the surface size,
	# including when a mobile app returns from the background into pause.
	if OS.has_feature("mobile"):
		_inset_clock -= delta
		if _inset_clock <= 0.:
			_inset_clock = .5
			var pixels := DisplayServer.get_display_safe_area()
			if pixels != _safe_pixels:
				_layout_safe_area(pixels)
	if photo:
		photo.tick(delta)
	if paused or not session:
		return
	# Advance the clock in bounded steps. Render and move the optics only once.
	if contract.motif == "tokyo":
		stage.case.aim = aim
		stage.case.magnification = zoom
	var frame := minf(delta, .12)
	impact.advance(frame)
	var dt := frame
	if not readying:
		lead = minf(1., lead + frame * 2.3)
	if ledger_open:
		book_age += dt
		brief_time += dt
		hud.queue_redraw()
		return
	if readying:
		brief_time += dt
		stage.offset += dt
		stage.idle(dt, stage.offset)
	elif not result.is_empty():
		finish += dt
		if discovered and finish >= .59 and finish - dt < .59:
			sound.play("seal")
		if _body_first and finish >= .88 and finish - dt < .88:
			sound.play("lose")
		# Give the impact ticks space before the longer closing pulse.
		var response := .88 if _body_first else .29
		if finish >= response and finish - dt < response:
			haptics.play(haptics.RESULT)
		if finish > (.9 if _body_first else .55):
			power = 1
		if finish >= 2.2:
			stage.offset += dt
			stage.aftermath(dt, stage.clock + stage.offset)
		else:
			# Give paper fragments time to separate before pulling the scope back.
			if last_kind == "paper" and finish < .55:
				dt *= .48
			stage.advance(dt)
	else:
		# The scope buys a moment for a precise shot at a moving object.
		dt *= lerpf(1., .62, clampf((zoom - 1.) / 3., 0., 1.))
		var remaining := dt
		var before := cooldown
		while remaining > 0. and not session.outcome:
			var step := minf(remaining, .03333334)
			_landing = Vector2.INF
			stage.advance(step)
			session.advance(step, stage.pending)
			_landing = Vector2.INF
			remaining -= step
		if before > .33 and cooldown <= .33 and rounds > 0 and not session.outcome:
			sound.play("bolt")
		var arrows := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if not arrows.is_zero_approx():
			drag_aim(arrows * frame * 451.)
	time += dt
	if cycle_age < contract.recovery:
		cycle_age += dt
		if cycle_age >= contract.recovery:
			cycle_age = INF
	resisted = maxf(0., resisted - frame)
	highlight = maxf(0., highlight - frame)
	flash_left = maxf(0., flash_left - frame)
	shake = maxf(0., shake - frame * 3.9)
	message_time = maxf(0., message_time - frame)
	_move_lens(frame)
	var target := (aim - MID) / (field.size * .5)
	if readying:
		target = Vector2(.53 * sin(time * .36), .35 * cos(time * .45))
	drift = drift.lerp(target, 1. - exp(-frame * 8.))
	refresh(frame)


func _move_lens(frame: float) -> void:
	if _pan_duration > 0.:
		_pan_age += frame
		if _pan_age >= _pan_duration:
			_pan = Vector2.ZERO
			_pan_duration = 0.
	if zoom == power and _lens_velocity == 0.:
		return
	# Exact critically damped response in log magnification. Both stops take
	# the same time, even on a slower display. A quick pinch can retarget
	# the lens without a velocity cut or jumping to the intermediate power.
	const RATE := 25.
	var error := log(zoom / power)
	var decay := exp(-RATE * frame)
	var slope := _lens_velocity + RATE * error
	error = (error + slope * frame) * decay
	_lens_velocity = (_lens_velocity - RATE * slope * frame) * decay
	if absf(error) < .00005 and absf(_lens_velocity) < .0015:
		zoom = power
		_lens_velocity = 0.
	else:
		zoom = clampf(power * exp(error), 1., MAX_POWER)


func _centre() -> Vector2:
	var bound := view_mid / (zoom * _cover)
	var low := field.position + bound
	var high := field.end - bound
	var focus := aim.clamp(low, high)
	if _pan_duration > 0.:
		focus += _pan * (1. - smoothstep(0., _pan_duration, _pan_age))
		# A second gesture can narrow the view while the pan is travelling.
		focus = focus.clamp(aim - bound, aim + bound).clamp(low, high)
	return focus


func drag_aim(delta: Vector2) -> void:
	aim = clamp_aim(aim + delta / $World.scale.x)


func tap_aim(pixel: Vector2) -> void:
	# Aim and hit testing land on the touched world point immediately. Only
	# the camera follows it, starting from the view that was actually tapped.
	var previous := _centre()
	aim = unproject(pixel)
	_pan_duration = 0.
	if zoom == 1.:
		return
	_pan = previous - _centre()
	_pan_age = 0.
	_pan_duration = .10 + .12 * smoothstep(0., 700., _pan.length() * zoom)


func refresh(frame := 0.) -> void:
	if photo:
		photo.compose()
		return
	if contract.motif in ["city","tokyo"]:
		stage.reduced = impact.reduced
	$World.scale = Vector2.ONE * zoom * _cover
	var recoil := Vector2(sin(shake * 7.) * 2.5, 10.) * shake * shake
	$World.position = view_mid - _centre() * $World.scale + recoil
	stage.present(drift)
	sight = stage.sight(aim) if _can_inspect and not readying and result == "" else ""
	sound.focus(zoom)
	if _depth_plate:
		var visible_area: Rect2 = $World.transform.affine_inverse() * Rect2(Vector2.ZERO, view_size)
		_depth_plate.adjust(film, aim, zoom, frame, visible_area)
	if contract.motif == "tokyo":
		sound.neon(stage.district.blade)
		var source := screen(stage.kitchen.turntable.SOURCE)
		sound.radio(stage.kitchen.turntable.alive, clampf(source.x / view_mid.x - 1., -1., 1.))
	elif _wireless:
		var centre: Vector2 = _wireless.to_global(_wireless.CENTRE)
		sound.radio(_wireless.alive, centre.x / view_mid.x - 1.)
	front.cycle(cycle_age, contract.recovery, zoom, field)
	front.update_scene(time, drift, shake, zoom)
	front.raise = smoothstep(0., 1., lead) * (1. - smoothstep(.44, 1.24, finish))
	hud.modulate.a = 1. if readying or paused else smoothstep(0., .75, lead)
	film.set_shader_parameter("scope", smoothstep(1.05, 1.62, zoom))
	_impact_flash = _impact_flash or impact.active
	film.set_shader_parameter(
		"flash", 0. if impact.reduced or _impact_flash else smoothstep(.72, 1., shake)
	)
	impact.paint(film, screen(impact.point))
	film.set_shader_parameter("centre", screen(aim))
	film.set_shader_parameter("clock", time)
	hud.queue_redraw()


func screen(at: Vector2) -> Vector2:
	return $World.transform * at


func unproject(pixel: Vector2) -> Vector2:
	return clamp_aim($World.transform.affine_inverse() * pixel)


func change_power(dir := 1) -> void:
	if paused or result != "" or readying:
		return
	var powers := LENS_STOPS
	var stop := powers.find(power)
	power = powers[(stop + 1) % powers.size()] if dir > 0 else powers[maxi(stop - 1, 0)]
	sound.play("scope")
	hud.queue_redraw()


func pause(value: bool) -> void:
	if photo:
		photo.leave()
	if readying or (result != "" and not impact.active and not paused):
		return
	controls.clear()
	if value == paused:
		return
	paused = value
	pending_action = ""
	if value:
		haptics.cancel()
		_owns_pause = not get_tree().paused
		get_tree().paused = true
		# The opening HUD fades in. A pause on frame one still needs visible controls.
		hud.modulate.a = 1.
	else:
		_release_tree()
		hud.modulate.a = smoothstep(0., .75, lead)
	sound.pause_scene(value)
	hud.queue_redraw()


func _release_tree() -> void:
	if _owns_pause and get_tree():
		get_tree().paused = false
	_owns_pause = false


func _exit_tree() -> void:
	haptics.cancel()
	_release_tree()


func _back() -> void:
	if photo:
		photo.leave()
	elif ledger_open:
		ledger_open = false
		controls.clear()
		hud.queue_redraw()
	elif pending_action != "":
		pending_action = ""
		controls.clear()
		hud.queue_redraw()
	elif result != "" and not impact.active:
		reset(true)
	else:
		pause(not paused)


func _notification(what: int) -> void:
	if not is_node_ready() or not session:
		return
	if what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		haptics.focused = true
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		haptics.focused = false
		haptics.cancel()
		controls.clear()
		pending_action = ""
		pause(true)
		hud.queue_redraw()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()


func can_skip() -> bool:
	return (
		not readying
		and not paused
		and not session.outcome
		and session.shots.is_empty()
		and session.elapsed < contract.skip_to - .35
	)


func _skip() -> void:
	if not can_skip():
		return
	# Advance through the same rules and actors. Skipping must never reset a
	# route, fire a shot, or mark "passed" before an actual transfer.
	_seeking = true
	while session.elapsed < contract.skip_to - .00001 and not session.outcome:
		var dt := minf(contract.skip_to - session.elapsed, 1. / 30.)
		stage.advance(dt)
		session.advance(dt, stage.pending)
		time += dt
	_seeking = false
	lead = 1.
	sound.play("cloth")
	refresh()


func exposure() -> float:
	return clampf(stage.exposure_fraction(), 0., 1.) if _danger else 0.


func pick(index: int) -> void:
	if preview or not readying or index < 0 or index >= catalog.size():
		return
	selection = index
	load_contract(catalog[index])
	sound.play("click")


func command(cmd: String) -> void:
	if photo:
		return
	if paused:
		if cmd == "photo" and pending_action.is_empty():
			photo = Photo.new(self)
			return
		# A tap on a navigation action can never discard the current round.
		if cmd in ["replay", "brief", "cancel"]:
			pending_action = "" if cmd == "cancel" else cmd
			hud.queue_redraw()
			return
		if cmd == "confirm" and pending_action != "":
			cmd = pending_action
			pause(false)
		elif cmd not in ["pause", "mute", "flashes", "haptics"]:
			return
	if cmd.begins_with("suite_") and contract.motif == "city" and not readying and result == "":
		var i := int(cmd.get_slice("_", 1))
		if i >= 0 and i < stage.rooms.size():
			tap_aim(screen(stage.center(i)))
			refresh()
		return
	if cmd.begins_with("pick_") and ledger_open:
		pick(int(cmd.get_slice("_", 1)))
		return
	match cmd:
		"book":
			if preview:
				return
			if not readying:
				reset(true)
			ledger_open = not ledger_open
			page = floori(selection / float(hud.BOOK_SIZE))
			controls.clear()
			sound.play("click")
			hud.queue_redraw()
		"skip":
			_skip()
		"start":
			start()
		"pause":
			pause(not paused)
		"replay":
			reset()
		"briefing":
			reset(true)
			sound.play("click")
		"brief":
			reset(true)
			ledger_open = not preview
			page = floori(selection / float(hud.BOOK_SIZE))
		"next", "prev":
			if ledger_open:
				book_age = 0.
				page = posmod(page + (1 if cmd == "next" else -1), ceili(catalog.size() / float(hud.BOOK_SIZE)))
				hud.queue_redraw()
			elif not preview:
				selection = posmod(selection + (1 if cmd == "next" else -1), catalog.size())
				load_contract(catalog[selection])
		"zoom":
			change_power()
		"fire":
			fire(aim)
		"mute":
			muted = not muted
			sound.mute(muted)
			_save_progress()
			hud.queue_redraw()
		"haptics":
			if not paused or not haptics.available:
				return
			haptics.enabled = not haptics.enabled
			_save_progress()
			hud.queue_redraw()
		"flashes":
			impact.reduced = not impact.reduced
			_save_progress()
			# Never reintroduce the white plate halfway through a pause.
			if impact.active:
				impact.clear()
			refresh()
		"skip_impact":
			impact.clear()
			refresh()
	if cmd in ["pause", "replay", "mute", "flashes", "haptics", "next", "prev", "brief"]:
		sound.play("click")


func _input(event: InputEvent) -> void:
	if session:
		controls.handle(event)
