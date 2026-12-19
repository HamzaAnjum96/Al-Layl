extends RefCounted
## Completed paths, preferences and the last occupied hotel room persist.
## Draft runs and automated tests never write over a player's discoveries.
const FILE := "user://layl_progress.cfg"
var settings := ConfigFile.new()
var last_room := -1
var last_trip := Vector3i(-1, 0, 0)


func restore(contracts: Array, history: Dictionary) -> bool:
	if settings.load(FILE) != OK:
		return false
	var room = settings.get_value("marlowe", "last_room", -1)
	last_room = room if room is int else -1
	var trip = settings.get_value("network", "trip", last_trip)
	if trip is Vector3i:
		last_trip = trip
	for contract in contracts:
		var cleared := {}
		for rule in contract.endings:
			if rule and rule.success and settings.get_value(contract.id, rule.id, false) == true:
				cleared[rule.id] = true
		history[contract.id] = cleared
	return settings.get_value("sound", "muted", false) == true


func reduced_flashes() -> bool:
	return settings.get_value("accessibility", "reduce_flashes", false) == true


func haptics_enabled() -> bool:
	return settings.get_value("accessibility", "haptics", true) == true


func save(muted: bool, history: Dictionary, reduced: bool, haptics: bool) -> void:
	settings.set_value("accessibility", "haptics", haptics)
	settings.set_value("accessibility", "reduce_flashes", reduced)
	settings.set_value("marlowe", "last_room", last_room)
	settings.set_value("network", "trip", last_trip)
	settings.set_value("sound", "muted", muted)
	for key in history:
		for won in history[key]:
			settings.set_value(key, won, true)
	if settings.save(FILE) != OK:
		push_warning("Could not save mission progress.")
