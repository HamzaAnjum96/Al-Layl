@tool
extends Resource
## All required facts must hold at the same instant. An excluded fact vetoes the rule.
## Used for both story beats (live hints) and terminal outcomes.
@export var id: String = ""
@export var requires: PackedStringArray
@export var excludes: PackedStringArray
@export var title: String
@export_multiline var description: String
@export var success: bool = false
## Optional clue unlocked on the ledger after the first solution.
@export var clue: String


func matches(facts: Dictionary) -> bool:
	for flag in requires:
		if not facts.get(flag, false):
			return false
	for flag in excludes:
		if facts.get(flag, false):
			return false
	return true
