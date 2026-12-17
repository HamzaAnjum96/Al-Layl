@tool
extends Resource
## One mission per file. Resources are immutable while playing. Put changing
## state in the stage, never in this shared definition.
const Stage = preload("res://src/runtime/stage.gd")
const Rule = preload("res://src/runtime/rule.gd")

@export_group("Brief")
@export var id: String = ""
@export var title: String = ""
@export var objective: String
@export_multiline var brief: String
@export var stage: PackedScene
## Artwork on the contracts page. Empty uses the campaign crest.
@export var motif: String = ""
@export_group("Timing")
@export_enum("4:4", "8:8", "12:12") var max_power := 4
## Optional advance button for missions with a quiet opening. Simulates every step.
@export_range(0., 30., .05) var skip_to := 0.
@export var skip_label := "Skip ahead"
@export_range(1, 8) var rounds: int = 3
@export_range(1., 90., .1, "or_greater") var deadline: float = 20.
@export_range(.1, 10., .05) var recovery: float = .62
@export_group("Rules")
## First match wins. Put safety conditions above wins, and timeouts below.
## Optional point of no return for an escort. Trigger the panel when
## a shot makes this fact true, instead of waiting for the arrival.
@export var decisive_fact := ""
@export var endings: Array[Rule]
## First matching hint replaces the objective while the round runs.
@export var hints: Array[Rule]


func lens_stops() -> Array[int]:
	var values: Array[int] = [1, 2, 4]
	if max_power >= 8:
		values.append(8)
	if max_power >= 12:
		values.append(12)
	return values


func solution_count() -> int:
	var n := 0
	for rule in endings:
		if rule.success:
			n += 1
	return n


func find(rules: Array[Rule], facts: Dictionary) -> Rule:
	for rule in rules:
		if rule.matches(facts):
			return rule
	return null


# Inspect the packed scene without instantiating scripts in the editor.
func _supports_stage() -> bool:
	var scene := stage.get_state()
	while scene:
		for i in scene.get_node_property_count(0):
			if scene.get_node_property_name(0, i) == &"script":
				var script: Script = scene.get_node_property_value(0, i)
				while script:
					if script == Stage:
						return true
					script = script.get_base_script()
				return false
		var parent := scene.get_node_instance(0)
		scene = parent.get_state() if parent else null
	return false


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if id.is_empty() or not id.is_valid_identifier():
		problems.append("Use a stable mission ID with letters, digits and underscores.")
	if title.strip_edges().is_empty() or objective.strip_edges().is_empty():
		problems.append("Set the title and objective.")
	if stage == null or not stage.can_instantiate():
		problems.append("Assign a playable stage scene.")
	elif not _supports_stage():
		problems.append("The stage root must extend src/runtime/stage.gd.")
	if skip_to < 0. or skip_to >= deadline:
		problems.append("A skippable opening must end before the deadline.")
	if max_power not in [4, 8, 12]:
		problems.append("Scope must stop at 4×, 8× or 12×.")
	if rounds < 1 or rounds > 8 or recovery <= 0 or deadline <= 0:
		problems.append("Check ammunition, shot recovery and time limit.")
	var wins := 0
	var seen := {}
	for rule in endings + hints:
		if not rule:
			problems.append("A rule slot is empty.")
			continue
		if rule.id == "" or seen.has(rule.id):
			problems.append("A rule ID is missing or duplicated (%s)." % rule.id)
		seen[rule.id] = true
		if rule.requires.is_empty() or rule.title.is_empty():
			problems.append("%s needs a required fact and title." % rule.id)
		for flag in rule.requires:
			if flag.is_empty() or flag in rule.excludes:
				problems.append("%s has an impossible condition." % rule.id)
		if rule in endings and rule.success:
			wins += 1
	if wins == 0:
		problems.append("Add at least one successful ending.")
	return problems
