extends RefCounted
## The calendar is UTC and the deal is independent of frame rate, save history,
## device locale, random seeds and the order of entries in the contract book.
const SaveFile := preload("res://src/runtime/save_file.gd")
const Contract := preload("res://src/runtime/contract.gd")
const GRAIN := preload("res://missions/new_york/street_avenue.gd")
const BANK := preload("res://src/runtime/daily_fog.gdshader")
const SHORT_LENS := [1, 2]
enum { FOG = 1, ONE = 2, FAST = 4, SHORT = 8, MOONLESS = 16 }
const MISSIONS := ["last_ferry", "crossing", "new_york", "tokyo"]
# One round limits the ferry to Broken seal and New York to Smoke break.
# All other modifiers preserve all three endings. Keep Tokyo at real speed
# to leave time for both sightings and all three shots on a small screen.
const DEALS := [
	FOG | ONE, FAST | SHORT, FOG | SHORT, MOONLESS | FOG,
	SHORT | FAST, FOG | SHORT, ONE | FAST, MOONLESS | SHORT,
	FOG | SHORT, FAST | FOG, FOG | FAST, FOG | SHORT
]
const LABELS := {
	ONE: "One round", SHORT: "2× limit", FAST: "Double speed", MOONLESS: "Moonless", FOG: "Fog"
}
var stamp := ""
var active: bool:
	get: return not stamp.is_empty()
var flags := 0
var path := "user://layl_daily.cfg"
var _archive := ConfigFile.new()
var _sequence := 0
var _banks: Array[ShaderMaterial] = []


static func day(date: String) -> int:
	return floori(Time.get_unix_time_from_datetime_string(date + "T00:00:00") / 86400.)


static func index_for(catalog: Array, date: String) -> int:
	var id: String = MISSIONS[posmod(day(date), MISSIONS.size())]
	for i in catalog.size():
		if catalog[i].id == id:
			return i
	return -1


func description() -> String:
	var labels := PackedStringArray()
	for key in LABELS:
		if flags & key:
			labels.append(LABELS[key])
	return "   ·   ".join(labels)


func deal(original: Contract, date: String) -> Contract:
	_banks.clear()
	stamp = date
	flags = 0
	if not active:
		return original
	var serial := day(date)
	flags = DEALS[posmod(serial, DEALS.size())]
	_sequence = floori(serial / float(MISSIONS.size()))
	if (flags & ONE) == 0:
		return original
	# Duplicate just the contract. Its rule resources remain immutable.
	var copy := original.duplicate() as Contract
	copy.rounds = 1
	copy.endings = original.endings.filter(
		func(rule): return not rule.success or rule.id in ["paper", "smoke"]
	)
	return copy


func restore() -> void:
	_archive = SaveFile.restore(path)


func cleared_today() -> bool:
	return _archive.has_section(Time.get_date_string_from_system(true))


func history(contract: Contract) -> Dictionary:
	var won := {}
	for rule in contract.endings:
		if rule.success and _archive.has_section_key(stamp, rule.id):
			won[rule.id] = true
	return won


func best(key: String) -> float:
	var prior = _archive.get_value(stamp, key, INF)
	return prior if prior is float and prior >= 0. else INF


func complete(session, persistent: bool) -> void:
	var key: String = session.outcome.id
	if best(key) <= session.elapsed:
		return
	_archive.set_value(stamp, key, session.elapsed)
	if persistent and not SaveFile.save(path, _archive):
		push_warning("Could not save daily result.")


func prepare(stage, motif: String) -> void:
	# Reserve two different rooms, or one of the 48 possible journeys.
	# Never draw from the campaign's booking queue.
	if motif == "city":
		var rooms: Array = stage.REGISTER.duplicate()
		stage.grey_room = rooms.pop_at(posmod(_sequence, rooms.size()))
		stage.visitor_room = rooms[posmod(floori(_sequence / 4.), rooms.size())]
	elif motif == "tokyo":
		stage.previous = Vector3i(0 if _sequence % 2 else -1, 0, 0)
		stage.case.trip.daily_pair = posmod(floori(_sequence / 2.), 24)


func atmosphere(stage, motif: String) -> void:
	if flags & MOONLESS:
		stage.rail._bay._cloud.material.set_shader_parameter("moonless", true)
		stage.rail._bay._towers.modulate = Color(.81, .83, .93)
	if (flags & FOG) == 0:
		return
	# Place the heavy distant bank behind people, buildings and props.
	# A thinner layer catches the curb and never obscures the HUD or lens.
	match motif:
		"letter": _bank(stage, stage.get_node("Quay"), 503., 132., .56)
		"watch": _bank(stage, stage.left, 335., 187., .50)
		"city": _bank(stage, stage.hotel, 472., 172., .56)
		"tokyo": _bank(stage, stage.street, 403., 148., .47)
	_bank(stage, null, 678. if motif in ["letter", "watch"] else 738., 102., .24)


func _bank(stage, before, height: float, width: float, density: float) -> void:
	var veil := ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.size = Vector2(2460., width * 4.)
	veil.position = Vector2(-430., height - width * 2.)
	var ink := ShaderMaterial.new()
	ink.shader = BANK
	ink.set_shader_parameter("grit", GRAIN.aggregate())
	ink.set_shader_parameter("density", density)
	veil.material = ink
	_banks.append(ink)
	stage.add_child(veil)
	if before:
		stage.move_child(veil, before.get_index())


func drift(t: float) -> void:
	for ink in _banks:
		ink.set_shader_parameter("seconds", t)
