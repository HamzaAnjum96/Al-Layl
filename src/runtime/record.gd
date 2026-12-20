extends RefCounted
## Completed paths, preferences and the last occupied hotel room persist.
## Draft runs and automated tests never write over a player's discoveries.
const SaveFile := preload("res://src/runtime/save_file.gd")
const FILE := "user://layl_progress.cfg"
var path := FILE
var settings := ConfigFile.new()
var last_room := -1
var last_trip := Vector3i(-1, 0, 0)


func restore(contracts: Array, history: Dictionary) -> bool:
	settings = SaveFile.restore(path)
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
	if not SaveFile.save(path, settings):
		push_warning("Could not save mission progress.")


# The printed grade depends only on the route and rounds actually fired.
# Replay, pause and the player's existing best cannot change it.
const PAR := {
	"last_ferry": {"spill": 2, "paper": 1, "trapped": 2},
	"crossing": {"watch": 2, "ghost": 2, "safe": 2},
	"new_york": {"match": 2, "phone": 2, "smoke": 1},
	"tokyo": {"lead": 3, "middle": 3, "tail": 3},
}
const GRADES := ["S", "A", "B"]


func dossier(contract: String, route: String) -> Dictionary:
	var row = settings.get_value("dossiers", contract + "." + route, {})
	if row is Dictionary and row.get("best_ms") is int and row.best_ms > 0 \
			and row.get("grade") in GRADES and row.get("feats") is PackedStringArray:
		return row
	return {}


func award(session) -> void:
	if not session.outcome or not session.outcome.success or not session.award.is_empty():
		return
	var contract: String = session.contract.id
	var route: String = session.outcome.id
	var count: int = session.shots.size()
	var par: int = PAR.get(contract, {}).get(route, session.contract.rounds)
	var rank := clampi(count - par, 0, GRADES.size() - 1)
	var feats := PackedStringArray()
	if count == 1:
		feats.append("One round")
	if contract == "crossing" and not session.seen_by_watch:
		feats.append("Nobody noticed")
	if contract == "last_ferry" or (contract == "crossing" and route != "watch"):
		feats.append("No casualties")
	elif contract == "tokyo" and count == 3:
		feats.append("Three for three")
	elif contract == "new_york" and route == "smoke":
		feats.append("Patient eye")
	if feats.is_empty() and count <= par:
		feats.append("No rounds wasted")
	var old := dossier(contract, route)
	var ms := maxi(1, roundi(session.elapsed * 1000.))
	var best := mini(ms, old.get("best_ms", ms))
	session.award = {
		"grade": GRADES[rank], "feats": feats, "par": par, "time_ms": ms, "best_ms": best
	}
	# Best time, best grade and earned feats are independent. Never replace
	# a cleaner run because the player later solved the same case faster.
	var earned: PackedStringArray = old.get("feats", PackedStringArray())
	for feat in feats:
		if feat not in earned:
			earned.append(feat)
	var medal := mini(rank, GRADES.find(old.get("grade", GRADES[rank])))
	settings.set_value("dossiers", contract + "." + route, {
		"grade": GRADES[medal], "feats": earned, "best_ms": best
	})
