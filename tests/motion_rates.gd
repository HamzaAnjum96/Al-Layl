extends SceneTree
## Replay the same interrupted poses on a common 30 Hz sampling grid.
## The reference gets one report. Each replay gets a second while in cover.
const Street := preload("res://missions/new_york/sidewalk.gd")
const Room := preload("res://missions/new_york/room.gd")
const Tokyo := preload("res://missions/tokyo/avenue.gd")
const Cel := preload("res://missions/tokyo/cast_ink.gd")
const Cut := Street.Cuts
const GRID := 30
const REFIRE := 21  # +0.70 s
const FREEZE := 12  # +0.40 s, cup halfway down
const END := 48  # +1.60 s, paper on pavement
var quay
var car
var study
var walk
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


func run() -> void:
	quay = load("res://src/actors/company.tscn").instantiate()
	car = load("res://src/motor.gd").new()
	walk = Street.new()
	diner.configure(Cel.CLERK)
	for node in [quay, car, walk, diner]:
		root.add_child(node)
	replay(120, true)
	for hz in [30, 60, 120]:
		replay(hz)
	for node in [quay, car, walk, diner]:
		node.free()
	print("Worst joint difference at 30/60/120 Hz: %.4f" % worst)
	print("Motion rate checks: ", checks, " failed: ", failed)
	await process_frame
	quit(int(failed != 0))
