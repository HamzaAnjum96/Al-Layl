extends RefCounted
## Only completed paths and the sound setting persist. Draft runs and automated
## tests never write over a player's discoveries.
const FILE := "user://layl_progress.cfg"
var settings := ConfigFile.new()


func restore(contracts: Array, history: Dictionary) -> bool:
	if settings.load(FILE) != OK:
		return false
	for contract in contracts:
		var cleared := {}
		for rule in contract.endings:
			if rule and rule.success and settings.get_value(contract.id, rule.id, false) == true:
				cleared[rule.id] = true
		history[contract.id] = cleared
	return settings.get_value("sound", "muted", false) == true


func save(muted: bool, history: Dictionary) -> void:
	settings.set_value("sound", "muted", muted)
	for key in history:
		for won in history[key]:
			settings.set_value(key, won, true)
	if settings.save(FILE) != OK:
		push_warning("Could not save mission progress.")
