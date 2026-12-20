extends SceneTree
## Replay the same interrupted poses on a common 30 Hz sampling grid.
## The reference gets one report. Each replay gets a second while in cover.
const Room := preload("res://missions/new_york/room.gd")
const Tokyo := preload("res://missions/tokyo/avenue.gd")
const Cel := preload("res://missions/tokyo/cast_ink.gd")
const GRID := 30
const REFIRE := 21  # +0.70 s
const FREEZE := 12  # +0.40 s, cup halfway down
const END := 48  # +1.60 s, paper on pavement
var quay
var car
var study
var walk
# In Godot 4.6, preloading the sidewalk alongside the Tokyo rig retains
# the sidewalk drawing script even when no actors are instantiated.
# Keep the scripts on the test instance so they release with its tree.
var Street := load("res://missions/new_york/sidewalk.gd")
var Cut: Script = Street.Cuts
var diner := Tokyo.Person.new()
var pursuit := preload("res://missions/tokyo/network.gd").new()
var checks := 0
var failed := 0
var reference: Array[Dictionary] = []
var worst := 0.


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		if failed <= 16:
			push_error(label)


func snapshot() -> Dictionary:
	var courier = quay._sender
	var rig = courier.rig
	var caller = study.guest
	var room: Transform2D = caller.transform * caller._reflect
	var receiver := Vector2(33, 60)
	if caller.off_hook():
		receiver = room * caller._receiver_pose().origin
	var reader = walk.people[Cut.READER]
	return {
		"Quay head": courier.transform * rig._bone[rig._coat + 2].origin,
		"Quay hand": courier.hand_point(),
		"Quay letter": quay.letter,
		"Marlowe head": room * caller._joint[caller.HEAD].origin,
		"Marlowe hand": room * caller._joint[caller.L_HAND].origin,
		"Marlowe telephone": receiver,
		"Sidewalk head": reader.bones[Cut.HEAD].origin,
		"Sidewalk hand": reader.bones[Cut.HAND].origin,
		"Sidewalk paper": walk.prop(Cut.READER),
		"Tokyo head": diner._bones[Cel.PROFILE].origin,
		"Tokyo hand": diner._bones[Cel.BACK_SLEEVE] * Vector2(0, 30),
		"Tokyo cup": diner._bones[Cel.UTENSIL].origin
	}


func compare(actual: Dictionary, expected: Dictionary, hz: int, t: float, frozen := false) -> void:
	# A quarter scene unit is one pixel at 4× on the native canvas.
	var limit := .001 if frozen else .25
	for joint in expected:
		var distance: float = actual[joint].distance_to(expected[joint])
		worst = maxf(worst, distance)
		check(
			distance <= limit,
			"%s at +%.3fs, %d Hz%s moved %.4f from %s to %s" % [
				joint, t, hz, " paused" if frozen else "", distance, expected[joint], actual[joint]
			]
		)


func step(t: float, dt: float) -> void:
	quay.update_scene(dt, 6. + t, true, car)
	study.present(5. + t, 5. + t, true, 0., 0.)
	walk.present(1.58 + t, true, 0.)
	# The clerk at the second stool gets the same delay as on the street.
	var now := 2.1 + t
	if dt > 0.:
		pursuit.study(now, dt)
	diner.interrupted_at = pursuit.alarm
	var timing: Vector2 = Tokyo.REACTION[1]
	var cover := clampf((now - pursuit.alarm - timing.x) / timing.y, 0., 1.)
	diner.pose(now, Tokyo.DINERS[1], 1., 0., 0., -cover, -1., Color.WHITE)


func replay(hz: int, baseline := false) -> void:
	seed(97)
	study = Room.new()
	root.add_child(study)
	study.furnish(0, "", "guest")
	walk.reset()
	quay.reset()
	car.reset()
	car.disabled = true
	pursuit.reset(Vector3i(-1, 0, 0))
	diner.reset()
	var interval := hz / GRID
	# Half a second for the handoff and the phone to settle into position.
	for frame in range(1 - hz / 2, END * interval + 1):
		var t := frame / float(hz)
		step(t, 1. / hz)
		if frame < 0 or frame % interval != 0:
			continue
		var sample := frame / interval
		if sample == 0 or (not baseline and sample == REFIRE):
			quay.alarm(Vector2(810, 96))
			study.react(5. + t, true)
			if sample == 0:
				check(study.guest.on_call(), "Marlowe handset lifted")
				check(walk.strike(walk.prop(Cut.READER)) == "paper", "Reader drops newspaper")
			else:
				walk.scare(walk.chest(Cut.READER))
			pursuit.report(-1)
		var joints := snapshot()
		if baseline:
			reference.append(joints)
		else:
			compare(joints, reference[sample], hz, t)
			if sample == FREEZE:
				# Re-present the same instant, then continue against the
				# uninterrupted reference to catch drift on resume.
				step(t, 0.)
				compare(snapshot(), joints, hz, t, true)
	var finish := snapshot()
	check(quay._sender.rig._stance.kneel > .98, "Quay courier kneels at %d Hz" % hz)
	check(not study.guest.off_hook(), "Marlowe handset returned at %d Hz" % hz)
	for prop in ["Quay letter", "Marlowe telephone", "Sidewalk paper", "Tokyo cup"]:
		var distance: float = reference[0][prop].distance_to(finish[prop])
		check(distance > 10., "%s stationary after +1.60s at %d Hz" % [prop, hz])
	study.free()


func test_drips() -> void:
	var baseline := PackedVector3Array()
	for hz in [30, 60, 120]:
		walk.reset()
		for old in walk._drips:
			check(old.z < 0., "Restart clears runoff")
		var guest = walk.people[Cut.LADY]
		for step_index in range(1, hz + 1):
			walk.present(float(step_index) / hz, true, 0.)
		var airborne: PackedVector3Array = walk._drips.slice(0, 3)
		check(airborne[0].z > .7, "First rib has a falling drop")
		var grip: Transform2D = guest.bones[Cut.OBJECT]
		check(walk.strike(walk.prop(Cut.LADY)) == "metal", "Release on a real canopy hit")
		walk.present(1., true, 0.)
		var spray: PackedVector3Array = walk._drips.duplicate()
		check(spray.slice(0, 3) == airborne, "Detaching the canopy preserves falling beads")
		for i in Street.RIBS.size():
			var tip: Vector2 = grip * Street.RIBS[i]
			check(spray[3 + i] == Vector3(tip.x, tip.y, 1.), "Spray starts at each rib")
		if baseline.is_empty():
			baseline = spray
		for i in spray.size():
			check(spray[i].distance_to(baseline[i]) < .05, "Runoff origin at %d Hz" % hz)
		for t in [1., 1.1, 1.3, 1.7]:
			walk.scare(guest.anchor)
			walk.present(t, true, 0.)
			check(walk._drips == spray, "Pause and further reports leave the launch alone")


func test_footfalls() -> void:
	var expected := Vector3.ZERO
	for hz in [30, 60, 120]:
		walk.reset()
		var lady = walk.people[Cut.LADY]
		check(lady.prints[0] == Vector3.ZERO, "Replay clears the walking ripple")
		for frame in range(1, 8 * hz / 10 + 1):
			walk.present(frame / float(hz), true, 0.)
		var plant: Vector3 = lady.prints[0]
		var boot: Vector2 = lady.bones[Cut.FAR_SHOE] * Vector2(2, 3)
		check(absf(plant.x - boot.x) < .01 and absf(plant.y - .738095) < .001,
			"Sidewalk heel lands on time at %d Hz" % hz)
		check(walk.strike(walk.chest(Cut.LADY)) == "body", "Interrupt the planted step")
		walk.present(1., true, 0.)
		walk.present(1., true, 0.)
		boot = lady.bones[Cut.FAR_SHOE] * Vector2(2, 3)
		check(lady.prints[0] == plant and absf(boot.x - plant.x) > 1.,
			"Water stays on the paving through a hit and pause at %d Hz" % hz)
		walk.reset()
		walk.present(14., true, 0.)
		walk.present(14.2, true, 0.)
		check(lady.prints[1].z == 0., "No splash from lifting a resting shoe")

		walk.reset()
		var porter = walk.people[Cut.PORTER]
		walk.scare(porter.anchor)
		for frame in range(1, 2 * hz + 1):
			walk.present(frame / float(hz), true, 0.)
		var sprint: Vector3 = porter.prints[1]
		if hz == 30:
			expected = sprint
		check(sprint.z > 0. and sprint.distance_to(expected) < .001,
			"Running heel position and time at %d Hz" % hz)
		walk.scare(porter.anchor)
		walk.present(2.1, true, 0.)
		boot = porter.bones[Cut.SHOE] * Vector2(2, 3)
		check(porter.prints[1] == sprint and boot.y < porter.ground - 3.,
			"Ripple survives toe-off and a second report at %d Hz" % hz)
	walk.reset()


func run() -> void:
	quay = load("res://src/actors/company.tscn").instantiate()
	car = load("res://src/motor.gd").new()
	walk = Street.new()
	diner.configure(Cel.CLERK)
	for node in [quay, car, walk, diner]:
		root.add_child(node)
	test_drips()
	test_footfalls()
	replay(120, true)
	for hz in [30, 60, 120]:
		replay(hz)
	for node in [quay, car, walk, diner]:
		node.free()
	print("Worst joint difference at 30/60/120 Hz: %.4f" % worst)
	print("Motion rate checks: ", checks, " failed: ", failed)
	await process_frame
	quit(int(failed != 0))
