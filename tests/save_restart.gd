extends SceneTree
## Linux-only test worker. Each phase is a new process in the disposable
## home created by tests/save_restart.py. Only this worker can stop itself.
const Store := preload("res://src/runtime/save_file.gd")
const Profile := preload("res://src/runtime/record.gd")
const Daily := preload("res://src/runtime/daily.gd")
const Options := preload("res://src/runtime/options.gd")
const Opening := preload("res://src/perch/first_watch.gd")
const Round := preload("res://src/runtime/round.gd")
const Ferry := preload("res://missions/last_ferry.tres")
const DATE := "2026-12-09"
const LIVE := "user://restart/live-"
const NEXT := "user://restart/next-"
const OLD := "user://restart/previous-"
const FILES := ["progress.cfg", "daily.cfg", "controls.cfg"]
var failed := false


func check(valid: bool, message: String) -> void:
	if not valid:
		failed = true
		push_error(message)


func sample(prefix: String, latest: bool) -> void:
	var record := Profile.new()
	record.path = prefix + FILES[0]
	record.settings.set_value("opening", "finished", latest)
	var run = Round.new(Ferry)
	for rule in Ferry.endings:
		if rule.id == "paper":
			run.outcome = rule
	run.elapsed = 5.5 if latest else 7.5
	if not latest:
		run.register(Vector2.ZERO, "water")
	run.register(Vector2.ZERO, "paper")
	record.award(run)
	record.save(false, {"last_ferry": {"paper": true}}, true, false)
	var daily := Daily.new()
	daily.path = prefix + FILES[1]
	daily.deal(Ferry, DATE)
	daily.complete(run, true)
	var controls := Options.new()
	controls.left = latest
	controls.large = latest
	controls.sway = not latest
	controls.save(prefix + FILES[2])


func verify(latest: bool) -> void:
	var record := Profile.new()
	record.path = LIVE + FILES[0]
	var history := {}
	record.restore([Ferry], history)
	check(history.get("last_ferry") == {"paper": true}, "Discovered print")
	var print_data := record.dossier("last_ferry", "paper")
	check(print_data.get("grade") == ("S" if latest else "A"), "Print grade")
	check(print_data.get("best_ms") == (5500 if latest else 7500), "Print time")
	var show_title := Opening.new().initial({"persistent": true, "profile": record})
	check(show_title != latest, "First run flag")
	var daily := Daily.new()
	daily.path = LIVE + FILES[1]
	daily.restore()
	daily.deal(Ferry, DATE)
	check(daily.best("paper") == (5.5 if latest else 7.5), "Daily time")
	var controls := Options.new()
	controls.restore(LIVE + FILES[2])
	check(controls.left == latest and controls.large == latest
		and controls.sway != latest and not controls.saver, "Control layout")
	controls.leave()


func _initialize() -> void:
	var home := OS.get_environment("AL_LAYL_RESTART")
	var args := OS.get_cmdline_user_args()
	if OS.get_name() != "Linux" or home.is_empty() or args.size() != 1 \
			or not OS.get_user_data_dir().begins_with(home + "/"):
		push_error("Use python3 tests/save_restart.py with a disposable home")
		quit(1)
		return
	var phase := args[0]
	if phase == "seed":
		check(DirAccess.make_dir_absolute("user://restart") == OK, "Fresh test folder")
		sample(LIVE, false)
		sample(OLD, false)
		sample(NEXT, true)
	elif phase in ["cut-before-rename", "cut-after-rename"]:
		for name in FILES:
			var next := FileAccess.get_file_as_bytes(NEXT + name)
			if phase == "cut-before-rename":
				check(Store._stage(LIVE + name, next), "Stage " + name)
			else:
				check(Store._publish(LIVE + name, next), "Publish " + name)
				check(Store._stage(LIVE + name + ".bak", next), "Stage mirror " + name)
	else:
		var latest := phase != "before"
		var damage := (Store.HEADER + "incomplete\n[controls]\nleft=false\n").to_utf8_buffer()
		for name in FILES:
			var path: String = LIVE + name
			match phase:
				"before":
					check(FileAccess.file_exists(path + ".tmp"), "Interrupted primary")
				"after":
					check(FileAccess.file_exists(path + ".bak.tmp"), "Interrupted mirror")
				"missing", "blocked":
					check(DirAccess.remove_absolute(path) == OK, "Remove fixture primary")
					if phase == "blocked":
						check(DirAccess.make_dir_absolute(path + ".tmp") == OK, "Block repair")
				"damaged":
					var fixture := FileAccess.open(path, FileAccess.WRITE)
					fixture.store_buffer(damage)
					fixture.close()
					check(DirAccess.copy_absolute(OLD + name, path + ".tmp") == OK, "Stale temp")
				"recovered":
					check(DirAccess.remove_absolute(path + ".tmp") == OK, "Unblock repair")
				_:
					check(false, "Unknown restart phase")
		verify(latest)
		for name in FILES:
			var path: String = LIVE + name
			var expected := FileAccess.get_file_as_bytes((NEXT if latest else OLD) + name)
			check(FileAccess.get_file_as_bytes(path + ".bak") == expected, "Mirror " + name)
			if phase != "blocked":
				check(FileAccess.get_file_as_bytes(path) == expected, "Primary " + name)
				check(not FileAccess.file_exists(path + ".tmp")
					and not FileAccess.file_exists(path + ".bak.tmp"), "Remove stale temp " + name)
			if phase == "damaged":
				check(FileAccess.get_file_as_bytes(path + ".damaged") == damage, "Keep unreadable " + name)
	if failed:
		quit(1)
		return
	print("Save restart %s passed" % phase)
	if phase.begins_with("cut-"):
		OS.kill(OS.get_process_id())
		quit(1)
		return
	quit()
