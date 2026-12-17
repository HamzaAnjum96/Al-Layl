extends "res://src/runtime/stage.gd"
## A single protected route. Stage facts describe the world; the contract
## decides which ways of changing that world are wins.
@export var lock_time := 1.32
@export var right_jamb := 77.
@export var run_delay := .98

@onready var runner = $Courier
@onready var left = $West
@onready var right = $East
@onready var lamps := [left, right]
@onready var cast = $Shadows/Cast
@onready var pots := $Pots.get_children()
@onready var fx = $Effects

var _exposure := 0.
var _caught := false
var _safe := false
var _wound := -1.
var _flinch := 0.
var _step := 0
var _base := Vector2.ONE
var _sun := 0.
var _pick_up := false


func _ready() -> void:
	_base = runner.scale
	cast.draw.connect(_shadow)
	set_notify_transform(true)
	super()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		_clip()


func _clip() -> void:
	var plane: float = to_global($Arch.position + Vector2(right_jamb, 0.)).x
	runner.rig.material.set_shader_parameter("jamb", plane)


func start() -> void:
	super()
	fx.reset()
	_exposure = 0.
	_caught = false
	_safe = false
	_wound = -1.
	_flinch = 0.
	_step = 0
	_pick_up = false
	runner.scale = _base
	runner.reset()
	runner.pose("look", .71)
	for pot in pots:
		pot.reset()
	_clip()
	_relight()


func exposure_fraction() -> float:
	return _exposure


func sight(at: Vector2) -> String:
	if at.x >= $Arch.position.x + right_jamb:
		return ""
	if runner.hit(at):
		return "body"
	for lamp in lamps:
		if not lamp.off and lamp.position.distance_to(at) < 36.:
			return "lens"
	return ""


func shoot(at: Vector2) -> String:
	if sight(at) == "body":
		_wound = 0.
		return "body"
	for pot in pots:
		if pot.strike(at) != "":
			for lamp in lamps:
				lamp.distract(pot.at)
			publish("diversion")
			_observe()
			return "pot"
	var kind := super(at)
	if kind not in ["lamp", "rope"]:
		if kind == "air" and (at.y > 626. or at.x < 160. or at.x > 1390.):
			kind = "stone"
		_flinch = .42
	_observe()
	return kind


func _observe() -> void:
	var west: bool = left.off or runner.position.x > left.position.x + 234.
	var east: bool = right.off or runner.position.x > right.position.x + 234.
	publish("west.out", left.off)
	publish("east.out", right.off)
	publish("west.clear", west)
	publish("clear", west and east)
	publish("in.beam", left.locked or right.locked)
	publish("detected", _caught)
	publish("sheltered", _safe)
	# Even with the last round spent, the runner can still clear the bridge.
	pending = false


func advance(dt: float) -> void:
	super(dt)
	var t := clock + offset
	runner.begin_step(dt, t)
	for lamp in lamps:
		lamp.tick(dt, t, runner.position - Vector2(0, 102), _exposure)
	if _wound >= 0.:
		_wound += dt
		runner.pose("down", _wound * 1.74)
	elif _safe:
		if runner.advance($Arch.position + Vector2(right_jamb + 148., -21.), runner.sprint, "run"):
			runner.hide()
	elif _caught:
		runner.pose("duck", 1.)
	elif left.locked or right.locked:
		_exposure = minf(1., _exposure + dt / maxf(.1, lock_time))
		_caught = _exposure >= 1.
		runner.speed = 0.
		runner.pose("duck", minf(1., _exposure * 2.5))
	else:
		_exposure = move_toward(_exposure, 0., dt * 2.7)
		if _flinch > 0.:
			_flinch -= dt
			runner.speed = 0.
			runner.pose("startle", 1. - _flinch / .42)
		elif clock < run_delay:
			runner.pose("look", .74 + .16 * sin(4. * t))
		else:
			var clear: bool = right.off and (left.off or runner.position.x > left.position.x + 235.)
			var pace: float = runner.sprint * (1.32 if clear else 1.)
			if not _pick_up:
				_pick_up = true
				cue.emit("cloth", runner.position)
			if runner.advance($Arch.position, pace, "run"):
				_safe = true
				cue.emit("cloth", runner.position)
			var step := floori(runner.stride * 2.)
			if step != _step:
				_step = step
				cue.emit("step", runner.position)
	_relight()
	_observe()
	fx.update_scene(dt, t)


func idle(dt: float, t: float) -> void:
	for lamp in lamps:
		lamp.idle(t)
	runner.begin_step(dt, t)
	runner.pose("look", .74 + .16 * sin(4. * t))
	_relight()
	fx.update_scene(dt, t)


func aftermath(dt: float, t: float) -> void:
	fx.update_scene(dt, t)
	for lamp in lamps:
		if not lamp.off and not lamp.locked:
			lamp.idle(t)


func _relight() -> void:
	var at: Vector2 = runner.position
	var center := at - Vector2(0, 102)
	_sun = smoothstep($Arch.position.x - 140., $Arch.position.x + 53., at.x)
	runner.scale = _base * (1. - .24 * _sun)
	runner.rig.material.set_shader_parameter(
		"incidence", maxf(left.reach(center), right.reach(center))
	)
	runner.rig.material.set_shader_parameter("exposure", _exposure)
	runner.rig.material.set_shader_parameter("arch", _sun)
	cast.queue_redraw()


func _shadow() -> void:
	if not runner.visible:
		return
	var point: Vector2 = runner.position
	var east: float = (point.x - 696.) * .002
	for lamp in lamps:
		var influence: float = lamp.reach(point - Vector2(0, 102))
		east = lerpf(east, (point.x - lamp.position.x) * .006, influence)
	var length: float = runner.scale.y * (1. - _sun)
	if length <= .001:
		return
	var projection := Transform2D(
		Vector2.RIGHT * runner.scale.x, Vector2(-east, -.244) * length, point
	)
	runner.rig.draw_shadow(cast, projection, Color("1a0e35"))


func burst(at: Vector2, kind: String) -> void:
	fx.burst(at, kind)
