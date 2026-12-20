extends SceneTree
## Each scenario runs in a temporary directory, with real ConfigFiles and
## atomic replacements. No test touches the player's save locations.
const Store := preload("res://src/runtime/save_file.gd")
const Record := preload("res://src/runtime/record.gd")
const Daily := preload("res://src/runtime/daily.gd")
const Controls := preload("res://src/runtime/options.gd")
const Ferry := preload("res://missions/last_ferry.tres")
var checks := 0
var failures := 0
var dir := "user://writes-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]


func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(note)


func replace(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func campaign() -> void:
	var path := dir.path_join("progress.cfg")
	var old := ConfigFile.new()
	old.set_value("last_ferry", "paper", true)
	old.set_value("dispatches", "last_ferry", true)
	old.set_value("network", "trip", Vector3i(1, 2, 3))
	old.set_value("opening", "finished", true)
	check(old.save(path) == OK, "Legacy save")
	var live := Record.new()
	live.path = path
	var history := {}
	live.restore([Ferry], history)
	check(history.last_ferry.has("paper"), "Read a legacy discovery")
	live.save(true, history, true, false)
	var plain := ConfigFile.new()
	check(plain.load(path) == OK and plain.get_value("dispatches", "last_ferry", false),
		"Older readers can still read the updated file")
	var saved := FileAccess.get_file_as_string(path)
	check(FileAccess.get_file_as_string(path + ".bak") == saved, "Mirror is current")

	# Lose the final sections while leaving syntactically valid INI.
	var damaged := saved.left(saved.find("[network]"))
	replace(path, damaged)
	var fresh := Record.new()
	fresh.path = path
	var restored := {}
	check(fresh.restore([Ferry], restored), "Recover mute from the intact mirror")
	check(fresh.reduced_flashes() and not fresh.haptics_enabled(), "Preferences recovered")
	check(restored == history and fresh.last_trip == Vector3i(1, 2, 3), "Campaign recovered")
	check(FileAccess.get_file_as_string(path + ".damaged") == damaged, "Keep damaged bytes")
	check(FileAccess.get_file_as_string(path) == saved, "Repair primary on load")
	DirAccess.remove_absolute(path)
	check(Store.restore(path).get_value("opening", "finished", false)
		and FileAccess.file_exists(path), "Missing primary repaired before the opening")
	# Block creation of the staging file. Neither existing copy may change.
	check(DirAccess.make_dir_absolute(path + ".tmp") == OK, "Block staging")
	old.set_value("last_ferry", "paper", false)
	check(not Store.save(path, old), "Write failure is reported")
	check(FileAccess.get_file_as_string(path) == saved and
		FileAccess.get_file_as_string(path + ".bak") == saved, "Failed write leaves both files intact")
	DirAccess.remove_absolute(path + ".tmp")


func settings() -> void:
	var path := dir.path_join("controls.cfg")
	var opt := Controls.new()
	opt.left = true
	opt.large = true
	opt.save(path)
	replace(path, "")
	var fresh := Controls.new()
	fresh.restore(path)
	check(fresh.left and fresh.large and not fresh.sway, "Restore layout after empty primary")
	fresh.leave()
	# With neither copy usable, preserve both originals before a new save.
	var torn := Store.HEADER + "broken\n[controls]\nleft=true\n"
	replace(path, torn)
	replace(path + ".bak", torn)
	check(Store.restore(path).get_sections().is_empty(), "Ignore invalid payloads")
	opt.save(path)
	check(FileAccess.get_file_as_string(path + ".damaged.1") == torn and
		FileAccess.get_file_as_string(path + ".bak.damaged") == torn,
		"Repeated damage keeps each original")


func daily() -> void:
	var path := dir.path_join("daily.cfg")
	var date := "2026-12-09"
	var first := Daily.new()
	first.path = path
	first.deal(Ferry, date)
	first.complete({"outcome": {"id": "paper"}, "elapsed": 2.5}, true)
	replace(path, Store.HEADER + "torn\n[" + date + "]\npaper=1.0\n")
	var again := Daily.new()
	again.path = path
	again.restore()
	again.deal(Ferry, date)
	check(again.history(Ferry) == {"paper": true} and again.best("paper") == 2.5,
		"Recover the daily win, ignore corrupt faster time")
	again.deal(Ferry, "2026-12-13")
	check(again.history(Ferry).is_empty(), "Recovery does not unlock another date")


func _initialize() -> void:
	if DirAccess.make_dir_absolute(dir) != OK:
		quit(1)
		return
	campaign()
	settings()
	daily()
	for name in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(name))
	check(DirAccess.remove_absolute(dir) == OK, "Clean up all fixtures")
	print("Save recovery checks: %d failed: %d" % [checks, failures])
	quit(int(failures > 0))
