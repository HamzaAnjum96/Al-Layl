extends Node2D
## Play shell. A mission supplies the set, the objectives and the rules.
## This script can play any stage with the runtime/stage.gd interface.
const Contract = preload("res://src/runtime/contract.gd")
const RoundSession = preload("res://src/runtime/round.gd")
const Controls = preload("res://src/runtime/controls.gd")
const MID = Vector2(800, 450)
const SIZE = MID * 2.
const RESULTS_AT := 1.12
const MATERIALS := {
	"wheel": "metal",
	"engine": "metal",
	"boat": "wood",
	"sail": "rope",
	"fruit": "fruit",
	"headlight": "glass",
	"lamp": "glass"
}
const FEEDBACK := {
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
var profile := preload("res://src/runtime/record.gd").new()
var persistent := true
var lead := 0.
var solutions: Dictionary = {}
var record: Dictionary = {}
var selection := 0
var preview := false
var readying := true
var paused := false
var pending_action := ""
var _owns_pause := false
var muted := false
var finish := 0.
var time := 0.
var aim := MID
var drift := Vector2.ZERO
var zoom := 1.
var power := 1
var shake := 0.
var message := ""
var message_time := 0.
var last_impact := Vector2.ZERO
var last_kind := ""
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
	preview = contract != null
	persistent = persistent and not preview
	if persistent:
		muted = profile.restore(catalog, record)
		sound.mute(muted)
	if not preview:
		contract = catalog[selection]
	load_contract(contract, not preview)


func load_contract(definition: Contract, briefing := true) -> void:
	var issues := definition.validate()
	if not issues.is_empty():
		push_error("Invalid contract: " + ", ".join(issues))
		return
	if stage:
		$World.remove_child(stage)
		stage.queue_free()
	contract = definition
	stage = contract.stage.instantiate()
	$World.add_child(stage)
	stage.fact.connect(_on_fact)
	stage.impact.connect(_land)
	stage.cue.connect(_cue)
	if not record.has(contract.id):
		record[contract.id] = {}
	solutions = record[contract.id]
	reset(briefing)


func reset(briefing := false) -> void:
	if paused:
		pause(false)
	pending_action = ""
	session = RoundSession.new(contract)
	session.ended.connect(_outcome)
	time = 0.
	finish = 0.
	paused = false
	readying = briefing
	lead = 0. if briefing else 1.
	zoom = 1.
	power = 1
	aim = MID
	drift = Vector2.ZERO
	shake = 0.
	last_kind = ""
	message_time = 0.
	controls.clear()
	sound.reset()
	sound.set_rain(stage.rain)
	stage.start()
	_process(0.)


func start() -> void:
	if not readying:
		return
	readying = false
	controls.clear()
	sound.unseal()
	sound.play("fade")
	hud.queue_redraw()


func _on_fact(key: String, value: bool) -> void:
	session.flag(key, value)


func _cue(kind: String, at: Vector2) -> void:
	sound.play(kind, at.x / MID.x - 1.)


func _land(at: Vector2, kind: String) -> void:
	stage.burst(at, kind)
	var cue := "crate" if kind == "crate" else "glass" if kind == "lamp" else "wood"
	_cue(cue, at)
	if kind == "crate":
		shake = maxf(shake, .44)
		vibrate(28)


func vibrate(ms: int) -> void:
	if OS.get_name() == "Android":
		Input.vibrate_handheld(ms)


func _outcome(rule) -> void:
	if rule.success:
		solutions[rule.id] = true
		if persistent:
			profile.save(muted, record)
	finish = 0.
	message_time = 0.
	controls.clear()
	sound.play("win" if rule.success else "lose")
	vibrate(45)


func won() -> bool:
	return session.outcome != null and session.outcome.success


func fire(at: Vector2) -> String:
	if paused or readying or not session.ready_to_fire():
		return ""
	shake = 1.
	sound.play("shot")
	vibrate(21)
	var kind: String = stage.shoot(at)
	last_impact = at
	last_kind = kind
	session.register(at, kind)
	var surface: String = MATERIALS.get(kind, kind)
	_cue("wood" if surface == "fruit" else surface, at)
	stage.burst(at, "lamp" if kind == "lamp" else surface)
	sound.chase(true)
	message = FEEDBACK.get(kind, "")
	message_time = 1.15
	session.advance(0., stage.pending)
	# Capture the muzzle flash even on slow displays.
	refresh()
	return kind


func _process(delta: float) -> void:
	if paused or not session:
		return
	# Advance the clock in bounded steps. Render and move the optics only once.
	var frame := minf(delta, .12)
	var dt := frame
	if not readying:
		lead = minf(1., lead + frame * 2.3)
	if readying:
		stage.offset += dt
		stage.idle(dt, stage.offset)
	elif not result.is_empty():
		finish += dt
		if finish > .5:
			power = 1
		if finish >= 2.2:
			stage.offset += dt
			stage.aftermath(dt, stage.clock + stage.offset)
		else:
			stage.advance(dt)
	else:
		# The scope buys a moment for a precise shot at a moving object.
		dt *= lerpf(1., .62, clampf((zoom - 1.) / 3., 0., 1.))
		var remaining := dt
		var before := cooldown
		while remaining > 0. and not session.outcome:
			var step := minf(remaining, .03333334)
			stage.advance(step)
			session.advance(step, stage.pending)
			remaining -= step
		if before > .33 and cooldown <= .33 and rounds > 0 and not session.outcome:
			sound.play("bolt")
		var arrows := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if not arrows.is_zero_approx():
			aim = (aim + arrows * frame * 451. / zoom).clamp(Vector2.ZERO, SIZE)
	time += dt
	shake = maxf(0., shake - frame * 3.9)
	message_time = maxf(0., message_time - frame)
	zoom = lerpf(zoom, power, 1. - exp(-frame * 14.))
	if absf(zoom - power) < .002:
		zoom = power
	var target := (aim - MID) / MID
	if readying:
		target = Vector2(.53 * sin(time * .36), .35 * cos(time * .45))
	drift = drift.lerp(target, 1. - exp(-frame * 8.))
	refresh()


func refresh() -> void:
	stage.present(drift)
	var bound := MID / zoom
	var centre := aim.clamp(bound, SIZE - bound)
	$World.scale = Vector2.ONE * zoom
	var recoil := Vector2(sin(shake * 7.) * 2.5, 10.) * shake * shake
	$World.position = MID - centre * zoom + recoil
	front.update_scene(time, drift, shake, zoom)
	front.raise = smoothstep(0., 1., lead) * (1. - smoothstep(.44, 1.24, finish))
	hud.modulate.a = 1. if readying or paused else smoothstep(0., .75, lead)
	film.set_shader_parameter("scope", smoothstep(1.05, 1.62, zoom))
	film.set_shader_parameter("flash", smoothstep(.72, 1., shake))
	film.set_shader_parameter("centre", screen(aim))
	hud.queue_redraw()


func screen(at: Vector2) -> Vector2:
	return $World.transform * at


func unproject(pixel: Vector2) -> Vector2:
	return ($World.transform.affine_inverse() * pixel).clamp(Vector2.ZERO, SIZE)


func change_power(dir := 1) -> void:
	if paused or result != "" or readying:
		return
	if dir > 0:
		power = 1 if power == 4 else power * 2
	else:
		power = maxi(1, power >> 1)
	sound.play("scope")
	hud.queue_redraw()


func pause(value: bool) -> void:
	if result != "" or readying:
		return
	controls.clear()
	if value == paused:
		return
	paused = value
	pending_action = ""
	if value:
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
	_release_tree()


func _back() -> void:
	if pending_action != "":
		pending_action = ""
		controls.clear()
		hud.queue_redraw()
	elif result != "":
		reset(true)
	else:
		pause(not paused)


func _notification(what: int) -> void:
	if not is_node_ready() or not session:
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		controls.clear()
		pending_action = ""
		pause(true)
		hud.queue_redraw()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()


func command(cmd: String) -> void:
	if paused:
		# A tap on a navigation action can never discard the current round.
		if cmd in ["replay", "brief", "cancel"]:
			pending_action = "" if cmd == "cancel" else cmd
			hud.queue_redraw()
			return
		if cmd == "confirm" and pending_action != "":
			cmd = pending_action
			pause(false)
		elif cmd not in ["pause", "mute"]:
			return
	match cmd:
		"start":
			start()
		"pause":
			pause(not paused)
		"replay":
			reset()
		"brief":
			reset(true)
		"next", "prev":
			if not preview:
				selection = posmod(selection + (1 if cmd == "next" else -1), catalog.size())
				load_contract(catalog[selection])
		"zoom":
			change_power()
		"fire":
			fire(aim)
		"mute":
			muted = not muted
			sound.mute(muted)
			if persistent:
				profile.save(muted, record)
			hud.queue_redraw()
	if cmd in ["pause", "replay", "mute", "next", "prev", "brief"]:
		sound.play("click")


func _input(event: InputEvent) -> void:
	if session:
		controls.handle(event)
