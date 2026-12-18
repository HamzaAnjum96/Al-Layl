@tool
extends "res://src/ink.gd"
## A few neighbours investigate a sound. The backing arches stay in their
## original paint batch. This small overlay lives on that same depth plane.
const DURATION := 3.9
var reported := -INF
var apertures := PackedVector2Array()
var opening := Vector2.ZERO
var _age := INF
var _delays := PackedFloat32Array()


func setup(windows: PackedVector2Array, size: Vector2) -> void:
	apertures = windows
	opening = size
	_delays.resize(windows.size())
	reset()


func reset() -> void:
	reported = -INF
	_age = INF
	visible = false


func startle(t: float, origin: Vector2) -> void:
	if t - reported < DURATION:
		return
	reported = t
	for i in apertures.size():
		# Allow a short beat before anyone reaches the shutters. A different
		# family answers first depending on which end of the street was hit.
		_delays[i] = .29 + .14 * (i % 3) + minf(.7, absf(origin.x - apertures[i].x) * .00068)


func present(t: float) -> void:
	_age = t - reported
	visible = _age >= 0. and _age < DURATION
	if visible:
		queue_redraw()


func _draw() -> void:
	for i in apertures.size():
		var dt := _age - _delays[i]
		var end := 1.58 + .28 * ((i * 5) % 3)
		if dt <= 0. or dt >= end + .44:
			continue
		var open := smoothstep(0., .39, dt) * (1. - smoothstep(end, end + .44, dt))
		open *= 1. - .43 * absf(sin(i * 2.71 + .36))
		if open < .01:
			continue
		# A blade of light widens from the middle of the existing arch.
		# The fixed horizontal bars stay in front of the moving leaves.
		var w := opening.x * open
		var h := opening.y
		var y := h * .19 * (1. - open)
		var warmth := .65 + .35 * open
		draw_set_transform(apertures[i])
		glow(V(0., h * .57), h * 1.6, Color(1., .34, .09, .58 * open))
		arch(Color(.90, .29, .13, warmth), 0., y, w, h - y, Color(1., .83, .47, warmth))
		box(Color(1., .70, .37, open), -.5 * w, .95 * h, w, .054 * h)
		if h > 30.:
			for x in [-.32, 0., .32]:
				if absf(x) < .5 * open:
					box("48203e", x * opening.x - .6, h * .31, 1.2, h * .64)
			box("582142", -.5 * w, .42 * h, w, 1.3)
		box("48213b", -.5 * w, .70 * h, w, maxf(.8, h * .028))
	draw_set_transform(Vector2.ZERO)
