extends "res://src/ink.gd"
## A dislodged cigarette stays in the guest's plane while the owner leaves.
## Positions are absolute in the suite. Animation and picks share the same clock.
const SILL := 84.3
var released := -INF
var age := 0.
var heat := 0.
var tip := Vector2.ZERO
var stem := Vector2.ZERO
var _from := Vector2.ZERO
var _angle := 0.
var _half := 0.
var _landing := 0.
var _speed := 0.
var _fire := .0
var _wind := .0
var _splintered := false
var _burst := Vector2.ZERO
var _burst_at := .0
var _smoke := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func drop(actor, now: float, struck: bool) -> void:
	if visible or not actor.visible or actor._action not in ["match", "smoke"]:
		return
	released = now
	var pose: Transform2D = actor.transform * actor._reflect
	# Before the first drag the burning object is still the wooden match.
	var stick: bool = actor._match > actor._breath
	var grip: Vector2 = actor._joint[actor.R_HAND] * V(0., 2.55)
	var start: Vector2 = pose * (grip if stick else actor.filter_end())
	var end: Vector2 = pose * (actor._spark if stick else actor._tip)
	_fire = maxf(actor._match, actor._breath * .68)
	_splintered = struck or stick
	_wind = actor.draft
	_from = (start + end) * .5
	_burst = _from
	_burst_at = 0.
	_half = maxf(.9, start.distance_to(end) * .5)
	_angle = (end - start).angle()
	# Solve the first contact with the sill once, independent of frame rate.
	_landing = (15. + sqrt(225. + 1140. * maxf(0., SILL - _from.y))) / 570.
	_speed = 26. + (14. if struck else 0.)
	_smoke.clear()
	if actor._breath > .01:
		actor._plume()
		_smoke = pose * actor._wash
		_colors = actor._wash_colors
		_indices = actor._wash_indices
	show()
	present(now)


func present(now: float) -> void:
	if not visible:
		return
	age = maxf(0., now - released)
	if age >= 1.08:
		hide()
		heat = 0.
		return
	var t := minf(age, _landing)
	var bounce := maxf(0., age - _landing)
	var center := _from + V(_speed * t, (285. * t - 15.) * t)
	center.x += 5.5 * (1. - pow(1. - minf(bounce / .33, 1.), 2.))
	center.y -= maxf(0., 183. * bounce * (.25 - bounce))
	var roll := lerpf(_angle, TAU - .14, t / _landing)
	roll += .14 * smoothstep(.0, .24, bounce) + .54 * sin(PI * minf(1., bounce / .25))
	var axis := Vector2.from_angle(roll) * _half
	stem = center - axis
	tip = center + axis
	heat = _fire * (1. - smoothstep(_landing, _landing + .36, age))
	queue_redraw()


func hit(at: Vector2) -> bool:
	return visible and not _splintered and at.distance_to(
		Geometry2D.get_closest_point_to_segment(at, stem, tip)) < .84


func shatter() -> void:
	_burst = (tip + stem) * .5
	_burst_at = age
	_splintered = true
	queue_redraw()


func _draw() -> void:
	# The existing smoke unrolls independently of the falling coal.
	if age < .8 and not _smoke.is_empty():
		var drift := V(-12. * _wind - 3., -19.) * age
		draw_set_transform(drift)
		var tint := _colors.duplicate()
		for i in tint.size():
			tint[i].a *= 1. - smoothstep(.0, .8, age)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, _smoke, tint)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	var color := Color("ffd299").lerp(Color("423145"), smoothstep(_landing, 1.08, age))
	if not _splintered:
		draw_line(stem, tip, color, 1.53, true)
		draw_line(stem, stem.lerp(tip, .24), Color("8d4335"), 1.54, true)
	if heat > 0.:
		glow(tip, 17., Color("ff4b13", .84 * heat))
		glow(tip, 6., Color("ff8e35", heat))
		glass_glint(tip, 9., Color("ff9e42", .62 * heat))
		dot(Color("fff4be", heat), tip.x, tip.y, 1.15)
		if age > _landing:
			glow(V(tip.x, SILL + 1.), 13., Color("ff6325", heat), .18)
	if _splintered:
		_scatter(age - _burst_at, _burst)
	_scatter(age - _landing, _from + V(_speed * _landing + _half, SILL - _from.y))


func _scatter(dt: float, at: Vector2) -> void:
	if dt < 0. or dt > .39:
		return
	for i in 9:
		var velocity := Vector2.from_angle(-.25 - .34 * i) * (37. + (i * 17 % 43))
		var end := at + dt * (velocity + V(0., 219. * dt))
		if end.y > SILL + 1.:
			continue
		var tail := end - (velocity + V(0., 438. * dt)) * minf(dt, .035)
		var tint := Color("bc9580").lerp(Color("ff8c39") if i % 2 else Color("fffdae"), _fire)
		draw_line(tail, end, Color(tint, 1. - smoothstep(.07, .39, dt)), .63, true)
