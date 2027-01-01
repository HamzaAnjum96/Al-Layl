extends RefCounted
## One round played without a screen: the stage, the rules and a list of shots.
const BRIEF := preload("res://src/level/handoff.tres")
const Round := preload("res://src/runtime/round.gd")
const Aim := preload("res://tests/aim.gd")
const STEP := 1. / 60.

var stage
var session: Round
var kinds := []             # what each round struck
var cues := {}              # how often each sound was asked for
var when := 0.              # when it was decided
var every := Callable()     # called after each step


func _init(root: Node) -> void:
	stage = BRIEF.stage.instantiate()
	root.add_child(stage)
	stage.fact.connect(func(key: String, on: bool) -> void:
		if session:
			session.flag(key, on))
	stage.cue.connect(func(what: String, _at: Vector2) -> void: cues[what] = cues.get(what, 0) + 1)


func begin() -> void:
	session = null
	stage.start()
	session = Round.new(BRIEF)
	kinds = []
	cues = {}
	when = 0.


func fire(at: Vector2) -> String:
	if not session.ready_to_fire():
		return "wait"
	var kind: String = stage.shoot(at)
	session.register(at, kind)
	session.advance(0., stage.pending)
	kinds.append(kind)
	return kind


func step(dt := STEP) -> void:
	stage.advance(dt)
	stage.present(Vector2.ZERO)
	session.advance(dt, stage.pending)
	if session.outcome and when == 0.:
		when = session.elapsed
	if every.is_valid():
		every.call()


## Plays until it's decided, or for so long. Gives the ending's name.
func play(shots: String, to := 48., past := false) -> String:
	begin()
	var list := Aim.read(shots)
	while session.elapsed < to and (past or not session.outcome):
		while not list.is_empty() and stage.clock >= list[0][0] - .0001:
			fire(Aim.at(stage, list.pop_front()[1]))
		step()
	return session.outcome.id if session.outcome else ""


## Everything on the stage that a round could have changed.
func state() -> Dictionary:
	var out := {}
	_read(stage, "", out)
	return out


func _read(node: Node, path: String, out: Dictionary) -> void:
	var n := 0
	for child in node.get_children():
		if child.is_queued_for_deletion():
			continue
		var key := "%s/%d" % [path, n]
		n += 1
		# Only what can be seen counts.
		if child is Node2D and not child.visible:
			continue
		if child is Node2D:
			var script: Script = child.get_script()
			out[key] = [script.resource_path.get_file() if script else child.get_class(), child.position, child.rotation, child.scale, child.modulate]
		_read(child, key, out)


## To within what an eye would notice.
static func _same(a: Array, b: Array) -> bool:
	return a[0] == b[0] and a[1].distance_to(b[1]) < 3. and absf(angle_difference(a[2], b[2])) < .06 and a[3].distance_to(b[3]) < .08 and a[4].is_equal_approx(b[4])


static func differ(a: Dictionary, b: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for key in a:
		if not b.has(key):
			out.append("%s is missing: %s" % [key, a[key]])
		elif not _same(a[key], b[key]):
			out.append("%s was %s, now %s" % [key, a[key], b[key]])
	for key in b:
		if not a.has(key):
			out.append("%s is left over: %s" % [key, b[key]])
	return out
