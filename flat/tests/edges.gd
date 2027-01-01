extends SceneTree
## Looks for pieces of the cast whose outline runs the wrong way round. Their
## soft edge then falls inside them and they come out jagged.
## Plays an evening and prints every such piece. Arguments: to= shots= step=
const Handoff := preload("res://src/level/handoff.gd")
const Aim := preload("res://tests/aim.gd")


func _initialize() -> void:
	run.call_deferred()


func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return other


## Every outline in a mesh, as the control points it runs through.
func outlines(mesh: ArrayMesh) -> Array:
	var out := []
	var all := mesh.surface_get_arrays(0)
	var k0: PackedFloat32Array = all[Mesh.ARRAY_CUSTOM0]
	var k1: PackedFloat32Array = all[Mesh.ARRAY_CUSTOM1]
	var n := k0.size() / 4
	var i := 0
	while i < n:
		if absf(k1[i * 4 + 3]) > .5:
			i += 1
			continue    # hands turn over by themselves and slivers have no outline
		var run := PackedInt32Array([int(k0[i * 4])])
		var j := i
		while j + 1 < n and int(k0[j * 4 + 2]) == int(k0[(j + 1) * 4]) and k0[j * 4 + 3] == k0[(j + 1) * 4 + 3] and int(k0[j * 4 + 2]) != run[0]:
			j += 1
			run.append(int(k0[j * 4]))
		if run.size() > 2 and int(k0[j * 4 + 2]) == run[0]:
			if out.is_empty() or out[-1] != run:
				out.append(run)
		i = j + 1
	return out


func run() -> void:
	var stage := Handoff.new()
	root.add_child(stage)
	stage.start()
	var shots := Aim.read(arg("shots", ""))
	var cast := {"courier": stage.courier, "buyer": stage.buyer, "guard": stage.guard, "porter": stage.porter, "server": stage.server, "patron": stage.patron}
	var rings := {}
	for name in cast:
		rings[name] = []
		for sheet: MeshInstance2D in cast[name].who.layers:
			rings[name].append(outlines(sheet.mesh))
	var seen := {}
	var wrong := {}
	var step := float(arg("step", ".1"))
	var last := -1.
	while stage.clock < float(arg("to", "26")):
		Aim.fire(stage, shots)
		stage.advance(1. / 60.)
		stage.present(Vector2.ZERO)
		if stage.clock - last < step:
			continue
		last = stage.clock
		for name in cast:
			var who = cast[name].who
			if not who.visible:
				continue
			for l in rings[name].size():
				if not who.layers[l].visible:
					continue
				for q in rings[name][l].size():
					var run: PackedInt32Array = rings[name][l][q]
					var area := 0.
					for i in run.size():
						area += who.pts[run[i]].cross(who.pts[run[(i + 1) % run.size()]])
					var key := "%s layer %d from %d of %d" % [name, l, run[0], run.size()]
					seen[key] = seen.get(key, 0) + 1
					if area < -12.:
						var row: Array = wrong.get(key, [0, 0., 0.])
						row[0] += 1
						if area < row[1]:
							row[1] = area
							row[2] = stage.clock
						wrong[key] = row
	for key in wrong:
		print("%s: %d of %d times, worst %.0f at %.2f" % [key, wrong[key][0], seen[key], wrong[key][1] * .5, wrong[key][2]])
	print("%d pieces looked at, %d run the wrong way at some time" % [seen.size(), wrong.size()])
	quit()
