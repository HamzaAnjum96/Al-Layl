extends "res://src/runtime/stage.gd"
## Wiring for the port set. The same location supports different contracts.
const Lighting = preload("res://src/lighting/lanterns.gd")
var _alarm := false
var _steps := {}
var _last_step := -1.
var _engine := false

@onready var harbor = $Waterfront/Harbor
@onready var car = $Transport/Sedan
@onready var crowd = $Company/People
@onready var tackle = $Rigging/Wharf
@onready var fx = $Effects


const Wireless := preload("res://src/props/wireless.gd")
var receiver := Wireless.new()
var lens := preload("res://src/runtime/shore_focus.gd").new()


func _ready() -> void:
	add_child(lens)
	receiver.fit(Vector2(908, 568), Wireless.Finish.INLAY, 43.)
	add_child(receiver)
	move_child(receiver, $Rigging.get_index())
	yard = Vector2(1152., 408.)
	var lights := Lighting.new()
	lights.name = "Bounce"
	add_child(lights)
	move_child(lights, $Rigging.get_index())
	crowd.vehicle = car
	crowd.post.wet = rain
	crowd.post.key_at = lights._sample
	lights.setup(crowd, tackle, car, rain)
	super()
	tackle.landed.connect(_landed)
	harbor.dhow.lamp.quenched.connect(_quench)
	tackle.spilled.connect(_spill)
	crowd.passed.connect(_transfer)
	crowd.dropped.connect(_dropped)
	crowd.changed.connect(_phase)


func start() -> void:
	_steps.clear()
	_last_step = -1.
	_engine = false
	_alarm = false
	super()
	fx.reset()
	publish("phase.approach")


func _spill(at: Vector2) -> void:
	publish("spilled")
	crowd.spill(at)
	cue.emit("spill", at)


func _dropped(_at: Vector2) -> void:
	publish("dropped")


func _transfer(_from: String, _to: String) -> void:
	publish("passed")
	cue.emit("cloth", crowd.letter)


func _phase(phase: String) -> void:
	for step in ["approach", "exchange", "departure", "chase"]:
		publish("phase." + step, step == phase)


func _quench(at: Vector2) -> void:
	cue.emit("water", $Waterfront.transform * harbor.dhow.transform * at)


func _landed(at: Vector2, kind: String) -> void:
	impact.emit(at, kind)


func _observe() -> void:
	pending = tackle.unsettled()
	publish("letter.loose", crowd.loose)
	publish("letter.exposed", crowd.visible_letter and crowd.post.visible)
	publish("cargo.released", tackle.falling or tackle.gate_blocked)
	publish("gate.blocked", tackle.gate_blocked)
	publish("car.disabled", car.disabled)
	publish("escaped", crowd.escaped or (_alarm and crowd.past_gate))
	publish("riding", crowd.riding)
	publish("sail.down", not harbor.cuts.is_empty())
	for fixture in tackle.loads:
		if fixture.kind == "lamp":
			var key := String(fixture.name).to_snake_case()
			publish("out." + key, fixture.smashed)
			publish("cut." + key, fixture.cut)


func quiet_deadline() -> float:
	return crowd.deadline


func sight(at: Vector2) -> String:
	# Share the same picker as a shot, including cover, without firing.
	var who: int = crowd.target($Company.transform.affine_inverse() * at)
	if who == crowd.actors.size():
		return "paper"
	if who >= 0: return "body"
	var deck: Vector2 = harbor.dhow.transform.affine_inverse() * at
	return "body" if harbor.dhow.crew_at(deck) >= 0 else ""


func shoot(at: Vector2) -> String:
	var intact: bool = not tackle.get_node("Oranges").smashed
	var kind := super(at)
	if kind == "fruit":
		cue.emit("wicker" if intact else "orange", at)
	if not _alarm:
		_alarm = true
		cue.emit("alert", Vector2(1050., 590.))
	if kind in ["stone", "wood"] and at.y > 620.:
		tackle.scar(at, kind)
	_observe()
	return kind


func advance(dt: float) -> void:
	super(dt)
	_foley()
	fx.update_scene(dt, clock + offset)
	_observe()


func burst(at: Vector2, kind: String) -> void:
	# The full folds and seal have their own motion. Add only a few
	# small scraps from the point of impact, on the same plane.
	if kind == "paper" and crowd.torn.visible:
		fx.burst(at, "newsprint", crowd.torn.deck)
	else:
		fx.burst(at, kind)


func idle(dt: float, at: float) -> void:
	$Rigging.simulate(dt, at)
	car.update_scene(at, 0.)
	fx.update_scene(dt, at)
	if crowd.has_method("standby"):
		crowd.standby(dt, at)


func _foley() -> void:
	if crowd.riding and not _engine:
		_engine = true
		cue.emit("engine", car.position)
	for actor in crowd.actors:
		if not actor.visible or actor.action not in ["walk", "carry", "sprint", "run"]:
			continue
		var stance: int = floori(actor.stride * 2.)
		if _steps.get(actor, stance) != stance and clock - _last_step > .19:
			cue.emit("step", actor.position)
			_last_step = clock
		_steps[actor] = stance


func aftermath(dt: float, at: float) -> void:
	$Rigging.simulate(dt, at)
	car.update_scene(at, 0.)
	fx.update_scene(dt, at)
