extends Node2D
## The player's side of the night: the lens, the trigger, the rules and the
## screens round them. The stage plays on without knowing about any of it.
const BRIEF := preload("res://src/level/handoff.tres")
const Round := preload("res://src/runtime/round.gd")
const Contract := preload("res://src/runtime/contract.gd")
const Save := preload("res://src/runtime/save_file.gd")
const Controls := preload("res://src/runtime/controls.gd")
const Haptics := preload("res://src/runtime/haptics.gd")
const Print := preload("res://src/view/print.gd")
const Sound := preload("res://src/sound.gd")
const Hud := preload("res://src/ui/hud.gd")
const Sight := preload("res://src/ui/sight.gd")
const Card := preload("res://src/ui/card.gd")

enum { TITLE, PLAY, PAUSE, RESULT }
const SIZE := Vector2(1600., 900.)
const MID := SIZE * .5
const STOPS := [1, 2, 4]                            # what the scope's dial says
const GROW := {1: 1., 2: 1.72, 4: 2.8}              # and how much larger things look: room for the setting round them
const MOST := 2.8
const RATE := 25.
const PAINTED := Vector2(2340., 1230.)              # as much of the set as there is
const REACH := Rect2(-380., -235., 2360., 1330.)    # as far as the lens can look
const SCOPE := 617.
const SHUT := .30           # seconds for the circle to close between rounds
const OPEN := .80
const BIG := ["letter", "rope", "lamp", "body"]
## Where the title's scope wanders: a place on the stage and a zoom.
const TOUR := [
	Vector3(318., 610., 1.75), Vector3(790., 640., 2.05), Vector3(1246., 590., 1.85), Vector3(1240., 205., 2.25), Vector3(980., 300., 1.7)
]
const TOUR_STOP := 6.4


## One way of looking at the stage.
class Pose:
	var focus := MID        # a place on the stage
	var zoom := 1.
	var anchor := MID       # where that place comes out on the canvas
	var eye := MID          # the middle of the bright circle, on the canvas
	var radius := 1000.
	var night := 0.         # how dark it is outside the circle

	static func between(a: Pose, b: Pose, t: float) -> Pose:
		var p := Pose.new()
		p.zoom = exp(lerpf(log(a.zoom), log(b.zoom), t))
		# Lean on the closer view, so a zoom goes straight for its subject.
		var w := t if is_equal_approx(a.zoom, b.zoom) else (1. / a.zoom - 1. / p.zoom) / (1. / a.zoom - 1. / b.zoom)
		p.focus = a.focus.lerp(b.focus, clampf(w, 0., 1.))
		p.anchor = a.anchor.lerp(b.anchor, t)
		p.eye = a.eye.lerp(b.eye, t)
		p.radius = exp(lerpf(log(a.radius), log(b.radius), t))
		p.night = lerpf(a.night, b.night, t)
		return p


var contract: Contract = BRIEF
var session: Round
var stage
var frame: Print
var sound := Sound.new()
var hud := Hud.new()
var sight := Sight.new()
var card := Card.new()
var controls := Controls.new()
var haptics = Haptics.new()

var state := TITLE
var canvas := SIZE
var field := Rect2(Vector2.ZERO, SIZE)
var cover := 1.
var aim := MID
var zoom := 1.
var power := 1
var hover := ""
var muted := false
var calm := false           # no full-screen flashes
var found := {}
var keeps := true           # tests leave no save behind
var save_at := "user://flat.cfg"
var drift := Vector2.ZERO
var finish := 0.            # seconds since it was decided
var time := 0.
var held: String:
	get:
		return controls.held

var _speed := 0.
var _pan := Vector2.ZERO
var _pan_age := 0.
var _pan_long := 0.
var _shake := 0.
var _plate := 0.
var _card := 1.             # 0 in a round, 1 at a card
var _card_rate := 1.
var _wipe := 1.             # 1 is a closed circle
var _wipe_way := -1         # closing 1, opening -1
var _next := &""
var _tour := 0.
var _end := Vector3(800., 450., 1.)
var _from := Pose.new()     # the round's own view, kept while a card is up
var _safe := Rect2i()
var _inset := 0.
var _view := Transform2D()
var _new := ""
var _tested := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	assert(contract.validate().is_empty())
	stage = contract.stage.instantiate()
	frame = Print.new(stage, REACH)
	add_child(frame)
	add_child(sound)
	var over := CanvasLayer.new()
	over.layer = 1
	add_child(over)
	for part in [sight, card, hud]:
		part.game = self
		over.add_child(part)
	controls.game = self
	stage.fact.connect(func(key: String, on: bool) -> void: session.flag(key, on))
	stage.impact.connect(_landed)
	stage.cue.connect(_cue)
	session = Round.new(contract)
	_restore()
	get_viewport().size_changed.connect(_resize)
	_resize()
	stage.start()
	card.open(&"title", found)
	_compose(0.)


func playing() -> bool:
	return state == PLAY


# --- The window -------------------------------------------------------------


func _resize() -> void:
	canvas = get_viewport_rect().size
	cover = maxf(1., maxf(canvas.x / PAINTED.x, canvas.y / PAINTED.y))
	var span := SIZE.max(canvas / cover)
	field = Rect2(MID - span * .5, span)
	aim = aim.clamp(field.position, field.end)
	frame.fit(Vector2(get_window().size), canvas)
	_inlay(DisplayServer.get_display_safe_area())
	if session:
		_compose(0.)


## Keeps the interface clear of cutouts and bars. The picture still fills the
## glass.
func _inlay(pixels: Rect2i) -> void:
	_safe = pixels
	controls.clear()
	var whole := Rect2(Vector2.ZERO, canvas)
	var local := Rect2(pixels)
	local.position -= Vector2(DisplayServer.window_get_position())
	var safe := whole.intersection(get_viewport().get_final_transform().affine_inverse() * local)
	if not safe.has_area() or not OS.has_feature("mobile"):
		safe = whole
	hud.fit(safe)
	card.fit(canvas, safe)


# --- Rounds -------------------------------------------------------------------


## Shuts the circle, sets the stage for another night, and opens it again.
func begin() -> void:
	if _next == &"round":
		return
	_next = &"round"
	_wipe_way = 1
	controls.clear()
	sound.unseal()
	sound.play("cloth")


func _set_out() -> void:
	session = Round.new(contract)
	session.ended.connect(_decided)
	sound.reset()
	sight.reset()
	hud.reset(contract.objective, contract.rounds)
	stage.start()
	state = PLAY
	_card = 0.
	aim = MID
	zoom = 1.
	power = 1
	_speed = 0.
	_pan_long = 0.
	_shake = 0.
	_plate = 0.
	finish = 0.
	drift = Vector2.ZERO
	controls.clear()


func _decided(rule) -> void:
	finish = 0.
	_new = ""
	controls.clear()
	if rule.success:
		if not found.has(rule.id):
			_new = rule.id
		found[rule.id] = true
		_keep()
	_end = stage.finale(rule.id)
	sound.chase(false)
	if rule.id != "hit":
		sound.play("win" if rule.success else "lose")


## How long the scene plays on before the card comes up.
func _beat() -> float:
	return {"torn": 1.35, "burnt": 1.9, "gate": 1.5, "dark": 1.1, "hit": 1.15, "crushed": 1.0}.get(session.outcome.id, .7)


func fire(at: Vector2) -> String:
	if state != PLAY or session.outcome or _wipe > .3:
		return ""
	if not session.ready_to_fire():
		hud.dry()
		return ""
	var kind: String = stage.shoot(at)
	session.register(at, kind)
	hud.spend(session.rounds)
	_shake = 1.
	var muzzle := screen(Vector2(664., 824.)) if zoom < 1.3 else Vector2(canvas.x * .5 - 40., canvas.y + 30.)
	sight.fire(muzzle, at, kind)
	stage.kick()
	sound.play("shot")
	var pan := at.x / MID.x - 1.
	if kind != "air":
		sound.play("brass" if kind == "metal" and stage.last_brass else kind, pan)
	sound.chase(true)
	haptics.play(haptics.SHOT if kind == "air" else haptics.HIT)
	if kind in BIG and not calm:
		_plate = .075
	session.advance(0., stage.pending)
	_compose(0.)
	return kind


func _landed(at: Vector2, what: String) -> void:
	_cue({"crate": "crash", "gate": "gate"}.get(what, what), at)
	if what == "gate":
		_cue("thud", at)
	_shake = maxf(_shake, .5)
	haptics.play(haptics.LAND)


func _cue(what: String, at: Vector2) -> void:
	var pan := at.x / MID.x - 1.
	if what == "step" or what == "run":
		sound.step(pan, -3. if what == "run" else -13.)
	else:
		sound.play(what, pan)


# --- Time -----------------------------------------------------------------------


func _process(delta: float) -> void:
	var dt := minf(delta, .1)
	if OS.has_feature("mobile"):
		_inset -= delta
		if _inset <= 0.:
			_inset = .5
			var pixels := DisplayServer.get_display_safe_area()
			if pixels != _safe:
				_inlay(pixels)
	step(dt)


## One frame of everything. Tests call this themselves.
func step(dt: float) -> void:
	time += dt
	_plate = maxf(0., _plate - dt)
	_turn_circle(dt)
	match state:
		TITLE:
			_tour += dt
			stage.idle(dt, 0.)
		PLAY:
			_play(dt)
		RESULT:
			_run_stage(dt)
	_card = move_toward(_card, 0. if state == PLAY else 1., dt * _card_rate)
	_shake = maxf(0., _shake - dt * 3.9)
	_move_lens(dt)
	var target := ((aim - MID) / (field.size * .5)).limit_length(1.2)
	drift = drift.lerp(target, 1. - exp(-dt * 7.))
	_compose(dt)


func _turn_circle(dt: float) -> void:
	if _wipe_way > 0:
		_wipe = minf(1., _wipe + dt / SHUT)
		if _wipe >= 1.:
			_wipe_way = -1
			if _next == &"round":
				_set_out()
			elif _next == &"title":
				_show_title()
			_next = &""
	else:
		_wipe = maxf(0., _wipe - dt / OPEN)


func _play(dt: float) -> void:
	if _wipe > .75:
		return
	if session.outcome:
		var before := finish
		finish += dt
		if session.outcome.id == "hit" and finish >= .85 and before < .85:
			sound.play("lose")
		# A direct hit gets a moment to be seen.
		var slow := lerpf(.32, 1., smoothstep(.25, .9, finish)) if session.outcome.id in ["torn", "hit"] else 1.
		_run_stage(dt * slow)
		if finish >= _beat() and before < _beat():
			_show_result()
		return
	hud.remind(dt if power == 1 and session.shots.is_empty() and found.is_empty() else 0.)
	# Looking closely slows the world down a little.
	var left := dt * lerpf(1., .62, clampf((zoom - 1.) / (MOST - 1.), 0., 1.))
	var before := session.cooldown
	while left > 0. and not session.outcome:
		var h := minf(left, 1. / 30.)
		stage.advance(h)
		session.advance(h, stage.pending)
		left -= h
	if before > .33 and session.cooldown <= .33 and session.rounds > 0 and not session.outcome:
		sound.play("bolt")
	hud.say(session.hint.title if session.hint else contract.objective)
	var arrows := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if not arrows.is_zero_approx():
		drag_aim(arrows * dt * 451.)


func _run_stage(dt: float) -> void:
	var left := dt
	while left > 0.:
		var h := minf(left, 1. / 30.)
		stage.advance(h)
		left -= h


# --- The lens ---------------------------------------------------------------------


func change_power(dir := 1) -> void:
	if state != PLAY or session.outcome:
		return
	var i := STOPS.find(power)
	power = STOPS[(i + 1) % STOPS.size()] if dir > 0 else STOPS[maxi(i - 1, 0)]
	hud.lens(power)
	sound.play("scope")


## A critically damped spring in the logarithm of the zoom: every stop takes
## the same time, and a second press carries on from wherever the lens is.
func _move_lens(dt: float) -> void:
	if _pan_long > 0.:
		_pan_age += dt
		if _pan_age >= _pan_long:
			_pan_long = 0.
	var goal: float = GROW[power]
	if state == PAUSE or (zoom == goal and _speed == 0.):
		return
	var error := log(zoom / goal)
	var decay := exp(-RATE * dt)
	var slope := _speed + RATE * error
	error = (error + slope * dt) * decay
	_speed = (_speed - RATE * slope * dt) * decay
	if absf(error) < .00005 and absf(_speed) < .0015:
		zoom = goal
		_speed = 0.
	else:
		zoom = clampf(goal * exp(error), 1., MOST)


## The place in the middle of the picture.
func _centre() -> Vector2:
	var half := canvas * .5 / (zoom * cover)
	var free := smoothstep(1., 1.5, zoom)
	var low := field.position.lerp(REACH.position, free) + half
	var high := (field.end.lerp(REACH.end, free) - half).max(low)
	var at := aim.clamp(low, high)
	if _pan_long > 0.:
		at = (at + _pan * (1. - smoothstep(0., _pan_long, _pan_age))).clamp(low, high)
	return at


func drag_aim(by: Vector2) -> void:
	aim = (aim + by / _view.x.x).clamp(field.position, field.end)


## The aim jumps to the finger at once. Only the picture takes a moment.
func tap_aim(at: Vector2) -> void:
	var before := _centre()
	aim = (_view.affine_inverse() * at).clamp(field.position, field.end)
	_pan_long = 0.
	if zoom == 1.:
		return
	_pan = before - _centre()
	_pan_age = 0.
	_pan_long = .10 + .12 * smoothstep(0., 700., _pan.length() * zoom)


func screen(at: Vector2) -> Vector2:
	return _view * at


# --- The picture --------------------------------------------------------------------


func _round_pose() -> Pose:
	var p := Pose.new()
	p.zoom = zoom
	p.focus = _centre()
	p.anchor = canvas * .5
	p.eye = p.anchor + (aim - p.focus) * zoom * cover
	# The scope's rim sweeps in from beyond the furthest corner.
	var up := smoothstep(1.02, 1.62, zoom)
	var far := (p.eye.abs().max((canvas - p.eye).abs())).length()
	p.radius = exp(lerpf(log(far + 60.), log(lerpf(SCOPE, 552., smoothstep(GROW[2], GROW[4], zoom)) * canvas.y / 900.), up))
	return p


func _card_pose() -> Pose:
	var p := Pose.new()
	p.eye = card.eye_at()
	p.anchor = p.eye
	p.radius = card.eye_radius()
	p.night = 1.
	var k := p.radius / 392. / cover
	match state:
		TITLE:
			var n := TOUR.size()
			var i := int(_tour / TOUR_STOP) % n
			var u := fmod(_tour, TOUR_STOP) / TOUR_STOP
			var a: Vector3 = TOUR[i]
			var b: Vector3 = TOUR[(i + 1) % n]
			var go := smoothstep(.62, 1., u)
			go = go * go * (3. - 2. * go)
			var spot := a.lerp(b, go)
			# It's a hand that holds the scope.
			p.focus = Vector2(spot.x + 12. * sin(_tour * .31), spot.y + 7. * sin(_tour * .43 + 1.))
			p.zoom = spot.z * k * (1. - .10 * sin(PI * go))
		PAUSE:
			p.focus = _from.focus if zoom > 1.2 else MID
			p.zoom = maxf(1.0, _from.zoom * .86) * k
		_:
			p.focus = Vector2(_end.x, _end.y)
			p.zoom = _end.z * k * (1. + .07 * smoothstep(0., 9., finish + card.age))
	return p


## Outside the scope the town is as far off as it ever was. What's under the
## aim lies behind the middle of the lens.
func _look_past(p: Pose) -> void:
	var half := canvas * .5 / cover
	var low := REACH.position + half
	var at := aim if state != TITLE else p.focus
	at = (at - (p.eye - canvas * .5) / cover).clamp(low, (REACH.end - half).max(low))
	var far := (p.eye.abs().max((canvas - p.eye).abs())).length()
	frame.past(MID.lerp(at, smoothstep(1., 1.5, p.zoom)), cover, p.radius < far)


func _compose(dt: float) -> void:
	var p := _round_pose()
	if state != PLAY or _card > 0.:
		if state == PLAY or state == PAUSE:
			_from = p
		var t := _card * _card * _card * (_card * (_card * 6. - 15.) + 10.)
		p = Pose.between(p, _card_pose(), t) if _card < 1. else _card_pose()
	# Between rounds the circle shuts on the dark.
	var shut := smoothstep(0., 1., _wipe)
	p.radius *= 1. - shut
	p.night = maxf(p.night, smoothstep(0., .4, _wipe))
	var scale_ := p.zoom * cover
	var kick := Vector2(sin(_shake * 7.) * 2.5, 10.) * _shake * _shake * float(state == PLAY)
	_view = Transform2D(0., Vector2.ONE * scale_, 0., p.anchor - p.focus * scale_ + kick)
	stage.raise = smoothstep(1.02, 1.6, zoom) if state != TITLE else 1.
	stage.raise = maxf(stage.raise, _card)
	stage.present(drift)
	frame.look(_view, p.zoom)
	_look_past(p)
	frame.scope(p.eye, p.radius, p.night)
	frame.plate(screen(aim), float(_plate > 0.))
	var word := smoothstep(.45, 1., _card) * (1. - smoothstep(0., .5, _wipe))
	card.show = word
	card.eye = p.eye
	card.eye_r = p.radius
	card.rings = smoothstep(.5, 1., _card) * (1. - smoothstep(.85, 1., _wipe))
	card.advance(dt)
	hud.show = (1. - smoothstep(0., .4, _card)) * (1. - smoothstep(.0, .55, _wipe)) * (1. - smoothstep(.0, .35, finish))
	hud.advance(dt)
	sight.at = screen(aim)
	sight.near = smoothstep(1.15, 1.7, zoom)
	sight.radius = p.radius
	sight.strength = (1. - smoothstep(0., .25, _card)) * (1. - smoothstep(0., .5, _wipe)) * (1. - smoothstep(.0, .3, finish))
	sight.advance(dt)
	sound.focus(zoom if state == PLAY else 1., (screen(Vector2(300., 600.)).x / (canvas.x * .5) - 1.) * .8)


# --- Screens ----------------------------------------------------------------------------


func _show_result() -> void:
	state = RESULT
	_card_rate = 1.15
	card.open(&"result", found, session.outcome, _new)
	if _new:
		get_tree().create_timer(.95).timeout.connect(func() -> void: sound.play("seal"))
	haptics.play(haptics.RESULT)


func _show_title() -> void:
	state = TITLE
	_card = 1.
	zoom = 1.
	power = 1
	_speed = 0.
	finish = 0.
	session = Round.new(contract)
	sound.reset()
	stage.start()
	card.open(&"title", found)


func pause(on: bool) -> void:
	if on == (state == PAUSE) or (on and (state != PLAY or session.outcome)):
		return
	controls.clear()
	state = PAUSE if on else PLAY
	_card_rate = 3.2
	if on:
		haptics.cancel()
		card.open(&"pause", found)
	sound.pause(on)


func back() -> void:
	match state:
		PLAY, PAUSE:
			pause(state == PLAY)
		RESULT:
			command("title")
		TITLE:
			get_tree().quit()


func button_at(at: Vector2) -> String:
	if _wipe > .3:
		return ""
	if state == PLAY:
		return "" if session.outcome else hud.button_at(at)
	return card.button_at(at)


func command(what: String) -> void:
	match what:
		"fire":
			fire(aim)
		"zoom":
			change_power()
		"start", "again":
			if what == "start" and state != TITLE or what == "again" and not state in [PAUSE, RESULT]:
				return
			if state == PAUSE:
				sound.pause(false)
			begin()
		"pause":
			pause(state != PAUSE)
			sound.play("click")
		"title":
			if state in [PAUSE, RESULT] and _next == &"":
				if state == PAUSE:
					sound.pause(false)
				_next = &"title"
				_wipe_way = 1
				sound.play("cloth")
		"sound":
			muted = not muted
			sound.mute(muted)
			sound.play("click")
			_keep()
		"buzz":
			haptics.enabled = not haptics.enabled
			haptics.play(haptics.HIT)
			sound.play("click")
			_keep()
		"calm":
			calm = not calm
			sound.play("click")
			_keep()


func _input(event: InputEvent) -> void:
	if session:
		controls.handle(event)


func _notification(what: int) -> void:
	if not is_node_ready() or not session:
		return
	match what:
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			haptics.focused = true
			if state != PAUSE:
				sound.pause(false)
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			haptics.focused = false
			haptics.cancel()
			controls.clear()
			pause(true)
			sound.pause(true)
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back()


# --- Keeping --------------------------------------------------------------------------------


func _restore() -> void:
	if not keeps:
		return
	var data := Save.restore(save_at)
	for id in data.get_section_keys("found") if data.has_section("found") else []:
		found[id] = true
	muted = data.get_value("set", "muted", false)
	calm = data.get_value("set", "calm", false)
	haptics.enabled = data.get_value("set", "buzz", true)
	sound.mute(muted)


func _keep() -> void:
	if not keeps:
		return
	var data := ConfigFile.new()
	for id in found:
		data.set_value("found", id, true)
	data.set_value("set", "muted", muted)
	data.set_value("set", "calm", calm)
	data.set_value("set", "buzz", haptics.enabled)
	Save.save(save_at, data)
