extends "res://src/ink.gd"
## Water breaks free of the sill and catches the light of its own window.
## Rings are on the near side of the curb, below the two traffic lanes.
const Building = preload("res://missions/new_york/hotel.gd")
var _clock := 0.
var _rooms: Array
var _light := 1.


func present(t: float, rooms: Array, light: float) -> void:
	_clock = t
	_rooms = rooms
	_light = light
	queue_redraw()


# The coal flues keep drawing in a power cut. Small banks of steam curl
# away from the lip, then shear sideways in the same wind as the rain.
func _draft(mouth: Vector2, phase: float) -> void:
	var top := mouth + V(0., -12.)
	var time := _clock * .29 + phase
	for i in 17:
		var u := fposmod(time + i / 17., 1.)
		var w := smoothstep(.0, .56, u)
		var x := sin(u * 9. - time * 3.1) * (.9 + 4. * w) - u * u * 62.
		var center := top + V(x, -u * 59.)
		var width := 6.8 + 21. * u + 2. * sin(2.4 * i + phase)
		var opacity := smoothstep(0., .085, u) * (1. - smoothstep(.25, .98, u))
		glow(center, width, Color(.51, .62, .84, opacity * .19), 1.14)
		glow(center - V(1. + u * 7., 2.), width * .53, Color(.63, .75, .91, .14 * opacity))


func _draw() -> void:
	_draft(Building.STACKS[1], .58)
	_draft(Building.STACKS[3], 2.71)
	var cool := Color("839ed6")
	var gold := Color("ffe2a3")
	for room in _rooms:
		var id: int = room.index
		var rate := .288 + .036 * (id % 8)
		var cycle := _clock * rate + id * .714
		var t := fposmod(cycle, 1.) / rate
		if t > .83:
			continue
		var edge: Vector2 = (
			room.position + V(2. + fposmod(float(id) * .456 + floorf(cycle) * .39, 1.) * 95., 55.4)
		)
		var color: Color = room.interior.spill.lerp(gold, .47) if room.lit else cool
		var u := smoothstep(.0, .44, t)
		var delta := maxf(0., t - .44)
		var at := edge + V(-1.5 * delta, u * .42 + 125. * delta * delta)
		var power := .82 * u * (1. - smoothstep(.47, .82, t))
		var drop := Color(color, power)
		draw_line(at, at - V(0., u * .92 + delta * 7.), drop, .39, true)
		draw_circle(at, .47, drop, true, -1., true)
		if room.lit:
			glass_glint(edge, 9., Color(color, power * .61))
	for i in 38:
		var phase := _clock * (.88 + i % 3 * .2) + i * .62
		var t := fposmod(phase, 1.)
		if t > .59:
			continue
		var x := fposmod(i * 63.43 + floorf(phase) * 165.22, 1540.) + 30.
		var y := 844. + fposmod(i * 37.46 + floorf(phase) * 18.54, 39.)
		var warmth := _light * (1. - smoothstep(.0, 198., absf(x - 800.)))
		var c := cool.lerp(gold, warmth)
		draw_set_transform(V(x, y), 0., V(1, .12))
		draw_arc(
			Vector2.ZERO,
			3. + t * 23.,
			i * .57,
			i * .57 + 4.,
			12,
			Color(c, .58 * (1. - smoothstep(.0, .59, t))),
			.88,
			true
		)
		if t < .22:
			draw_line(V(0, -17. + 68. * t), V(1, 1), Color(c, .64 - 2. * t), 1., true)
	draw_set_transform(Vector2.ZERO)
