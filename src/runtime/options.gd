extends RefCounted
## The grip and lens belong to the player, independent of the campaign save.
const SaveFile := preload("res://src/runtime/save_file.gd")
const FILE := "user://layl_controls.cfg"
const KEYS := ["left", "large", "sway", "saver"]
const HOLD := 3.
const RECOVER := 2.4
var left := false
var large := false
var sway := false
var saver := false
var opened := false
var charge := 1.
var strength := 0.
var recovering := false
var finger := -1
var clock := 0.
var _prior_limit := -1


func restore(path := FILE) -> void:
	var file := SaveFile.restore(path)
	if file.has_section("controls"):
		for key in KEYS:
			var value = file.get_value("controls", key, false)
			set(key, value is bool and value)
	apply_limit()


func save(path := FILE) -> void:
	var file := SaveFile.restore(path)
	for key in KEYS:
		file.set_value("controls", key, get(key))
	if not SaveFile.save(path, file):
		push_warning("Could not save controls.")


func choose(key: String, enabled: bool, persistent: bool) -> bool:
	if key not in KEYS or get(key) == enabled:
		return false
	set(key, enabled)
	if key == "saver":
		apply_limit()
	if key == "sway" and not sway:
		_release()
	if persistent:
		save()
	return true


func apply_limit() -> void:
	if _prior_limit < 0:
		_prior_limit = Engine.max_fps
	Engine.max_fps = 30 if saver else 60


func leave() -> void:
	if _prior_limit >= 0:
		Engine.max_fps = _prior_limit
		_prior_limit = -1


func reset() -> void:
	opened = false
	_release()


func _release() -> void:
	charge = 1.
	strength = 0.
	recovering = false
	finger = -1
	clock = 0.


func press(id: int) -> void:
	if finger == -1 and not recovering:
		finger = id


func advance(dt: float, zoom: float) -> void:
	# Run on presentation time. Lens slow motion must never extend a hold.
	if not sway:
		return
	clock += dt
	if zoom <= 1.1:
		finger = -1
	var held := finger != -1 and not recovering
	if held:
		charge = maxf(0., charge - dt / HOLD)
		if charge < .00001:
			charge = 0.
			recovering = true
			finger = -1
	else:
		charge = minf(1., charge + dt / RECOVER)
		if charge > .99999:
			charge = 1.
			recovering = false
	strength = move_toward(strength, float(held), dt * (8. if held else 3.))


func offset(zoom: float) -> Vector2:
	if not sway or zoom <= 1. or strength == 1.:
		return Vector2.ZERO
	# At 4× the crest moves 14 canvas points. The second harmonic gives
	# exhalation a longer tail than inhalation without moving the camera.
	var phase := TAU * clock / 5.25
	var lateral := .59 * sin(phase * .5) + .13 * sin(phase * 2.)
	var height := .87 * sin(phase) - .18 * sin(phase * 2.)
	var amplitude := 1.2 * (zoom - 1.) * (1. - smoothstep(0., 1., strength))
	return Vector2(lateral, height) * amplitude
