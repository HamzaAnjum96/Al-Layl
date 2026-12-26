extends SceneTree
## Looks for anything in the cast that jumps. Plays the level at 60 steps a
## second and reports the moments a hand, knee, foot, head or hem changes
## speed too sharply. Arguments: to= shots=time:x:y;... limit=
const Handoff := preload("res://src/level/handoff.gd")
const P := preload("res://src/cast/parts.gd")
const WATCH := {
	"palm0": -1, "palm1": -2, "elbow0": -3, "elbow1": -4, "knee0": -5, "knee1": -6, "foot0": -7, "foot1": -8,
	"head": P.HEAD + 4, "hem0": P.HEM, "hem1": P.HEM + P.COLS - 1, "chest": P.CHEST + 2, "waist": P.WAIST + 2
}


## Joints by who they belong to, since the drawing swaps nearer for further.
func place(who, i: int) -> Vector2:
	match i:
		-1: return who.on_stage(who.wrist[0])
		-2: return who.on_stage(who.wrist[1])
		-3: return who.on_stage(who.elbow[0])
		-4: return who.on_stage(who.elbow[1])
		-5: return who.on_stage(who.knee[0])
		-6: return who.on_stage(who.knee[1])
		-7: return who.on_stage(who.gait.left.ankle)
		-8: return who.on_stage(who.gait.right.ankle)
	return who.pts[i]


func _initialize() -> void:
	run.call_deferred()


func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return other


func run() -> void:
	var stage := Handoff.new()
	root.add_child(stage)
	stage.start()
	var shots := []
	for s in arg("shots", "").split(";", false):
		var q := s.split(":")
		shots.append([float(q[0]), Vector2(float(q[1]), float(q[2]))])
	var cast := {"courier": stage.courier, "buyer": stage.buyer, "guard": stage.guard, "porter": stage.porter, "server": stage.server, "patron": stage.patron}
	var was := {}
	var speed := {}
	var limit := float(arg("limit", "2.2"))
	var found := {}
	while stage.clock < float(arg("to", "40")):
		if not shots.is_empty() and stage.clock >= shots[0][0]:
			stage.shoot(shots[0][1])
			shots.pop_front()
		stage.advance(1. / 60.)
		stage.present(Vector2.ZERO)
		if arg("trace", "") != "":
			var q := arg("trace", "").split(":")
			var w = cast[q[0]].who
			if stage.clock >= float(q[1]) and stage.clock <= float(q[2]):
				var g = w.gait
				print("%.3f x %.2f v %.1f pace %.1f yaw %.2f ph %.3f base %.2f hip %.2f,%.2f feet %.1f/%.1f %s%s walk %s doing %s" % [
					stage.clock, g.x * w.size, g.v, g.pace, g.yaw, g.phase, g.base, w.hips.x * w.size, w.hips.y, g.left.x * w.size, g.right.x * w.size,
					"P" if g.left.planted else "-", "P" if g.right.planted else "-", g.walking, cast[q[0]].doing
				])
		for name in cast:
			var who = cast[name].who
			if not who.visible:
				was.erase(name)
				continue
			var now := {}
			var pace := {}
			for part in WATCH:
				now[part] = place(who, WATCH[part])
				if was.has(name) and was[name].has(part):
					pace[part] = now[part] - was[name][part]
					if speed.has(name) and speed[name].has(part):
						var kick: float = (pace[part] - speed[name][part]).length()
						if kick > limit:
							var key: String = name + " " + part
							if not found.has(key):
								found[key] = []
							found[key].append([stage.clock, kick])
			was[name] = now
			speed[name] = pace
	for key in found:
		var row: Array = found[key]
		row.sort_custom(func(a, b) -> bool: return a[1] > b[1])
		var text := ""
		for i in mini(5, row.size()):
			text += " %.2fs:%.1f" % row[i]
		print("%-16s %3d%s" % [key, row.size(), text])
	print("done at %.1f" % stage.clock)
	quit()
