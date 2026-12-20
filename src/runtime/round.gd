extends RefCounted
## A fresh, deterministic rules session. No scene paths or rendering dependencies.
signal changed(key: String, value: bool)
signal ended(outcome: Rule)
const Contract = preload("res://src/runtime/contract.gd")
const Rule = preload("res://src/runtime/rule.gd")
var contract: Contract
var facts: Dictionary = {}
var elapsed := 0.0
var rounds := 0
var cooldown := 0.0
var outcome: Rule
var hint: Rule
var shots: Array[Dictionary] = []
var seen_by_watch := false
var award: Dictionary = {}
var _grace := 0.0


func _init(definition: Contract) -> void:
	contract = definition
	rounds = definition.rounds


func flag(key: String, value: bool = true) -> void:
	if outcome or facts.get(key, false) == value:
		return
	facts[key] = value
	if key == "in.beam" and value:
		seen_by_watch = true
	changed.emit(key, value)


func ready_to_fire() -> bool:
	return outcome == null and rounds > 0 and cooldown <= 0. and elapsed < contract.deadline


func register(at: Vector2, kind: String) -> void:
	shots.append({"time": elapsed, "position": at, "kind": kind})
	rounds -= 1
	cooldown = contract.recovery
	_grace = .95
	flag("shot." + kind)
	flag("alarm")


func advance(dt: float, pending: bool) -> void:
	if outcome:
		return
	elapsed += dt
	cooldown = maxf(0., cooldown - dt)
	_grace = maxf(0., _grace - dt)
	if not pending and rounds == 0 and _grace <= 0.:
		flag("spent")
	# A last legal shot can still complete a physical reaction after zero.
	# Bound the wait even if a custom stage never settles.
	if elapsed >= contract.deadline and (not pending or elapsed >= contract.deadline + 1.5):
		flag("timeout")
	hint = contract.find(contract.hints, facts)
	outcome = contract.find(contract.endings, facts)
	if outcome:
		ended.emit(outcome)
