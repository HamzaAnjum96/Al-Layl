extends Node2D
## Every mission may bring its own PackedScene. Put interactors directly under
## the root. Their draw order is also their hit priority, nearest first.
signal impact(at: Vector2, material: String)
signal fact(key: String, value: bool)
signal cue(sound: String, at: Vector2)
@export var rain := false
var pending := false
var clock := 0.0
var offset := 0.0
var _targets: Array[Node] = []
var _systems: Array[Node] = []
var _ambient: Array[Node] = []
var _responses: Array[Node] = []
# Optional offstage yard. The dog's answer travels on simulation time,
# after the first report has cleared, and only once per round.
var yard := Vector2.INF
var _answer := INF


func _ready() -> void:
	for child in get_children():
		if child.has_method("resolve_shot"):
			_targets.push_front(child)
		if child.has_method("simulate"):
			_systems.append(child)
		if child.has_method("render_world"):
			_ambient.append(child)
		if child.has_method("on_report"):
			_responses.append(child)


func start() -> void:
	offset = 0.
	_answer = INF
	pending = false
	clock = 0.
	for child in get_children():
		if child.has_method("begin_round"):
			child.begin_round()


func publish(key: String, value := true) -> void:
	fact.emit(key, value)


func shoot(at: Vector2) -> String:
	var kind := "air"
	for target in _targets:
		if target is Node2D and not target.visible and not target is Polygon2D:
			continue
		var local: Vector2 = target.transform.affine_inverse() * at if target is Node2D else at
		var hit: String = target.resolve_shot(local)
		if hit != "":
			kind = hit
			break
	return report(at, kind)


# Custom pickers also dispatch here, including the crossing's pot and
# courier hits. Scenery only observes an already resolved shot.
func report(at: Vector2, kind: String) -> String:
	if _answer == INF and yard.is_finite():
		_answer = clock + 1.13
	for component in _responses:
		component.on_report(at, kind)
	return kind


func advance(dt: float) -> void:
	var before := clock
	clock += dt
	if before < _answer and clock >= _answer:
		cue.emit("hounds", yard)
	for system in _systems:
		system.simulate(dt, clock + offset)


func present(drift: Vector2) -> void:
	for layer in _ambient:
		layer.render_world(clock + offset, drift)


func idle(_dt: float, _at: float) -> void:
	pass


# A single obstacle can have several surfaces. Keep the shot result for
# mission rules and feedback while choosing the sound and debris at contact.
func impact_material(_at: Vector2, _kind: String, fallback: String) -> String:
	return fallback


func burst(_at: Vector2, _kind: String) -> void:
	pass


func aftermath(_dt: float, _at: float) -> void:
	pass
