@tool
extends "res://src/ink.gd"
const Breeze := preload("res://src/air/breeze.gd")
enum { BIRDS, WIND, MOTES }
var band: int = BIRDS
var clock := 0.
var fright := -1000.
var origin := Vector2.ZERO


func _draw() -> void:
	match band:
		BIRDS:
			_flock()
		WIND:
			_veils()
		MOTES:
			_dust()


func _flock() -> void:
	var dt := clock - fright if fright >= 0. else 0.
	if dt > 3.64:
		return
	for i in 7:
		var scale_factor := .54 + .2 * sin(i * 2.9)
		var f := i * 3.2
		var angle := f + clock * .91
		var x := fposmod(906. + i * 31. + clock * 34., 2400.) - 400.
		var y := 138. - i * 6.1 + sin(f * 1.12) * 31. + sin(angle) * 8.
		var at := V(x, y) + V(13. + 23. * sin(f), -64. - 6. * i) * dt * dt
		draw_set_transform(at, .11 * sin(angle) + .034 - dt * .39, Vector2.ONE * scale_factor)
		var lift := 4. + 8. * sin(10. * clock + f * 3.1) * smoothstep(-.31, .82, sin(angle * 2.))
		p(
			"101640",
			[
				-22,
				-lift,
				-10,
				-lift * .58 - 2,
				0,
				0,
				10,
				-lift * .55 - 2,
				21,
				-lift,
				10,
				-lift * .55 + 1,
				1,
				4,
				-2,
				4,
				-10,
				-lift * .58 + 1
			]
		)


func _veils() -> void:
	var drift := Breeze.drift(clock)
	for i in 9:
		var phase := i * 3.8
		var x := fposmod(phase * 123. + drift * (28. + i), 2500.) - 523.
		var y := 430. + i * 21. + 4. * cos(phase + .6 * clock)
		var strength := (.12 + .14 * Breeze.pulse(clock,x)) * (1. + .57 * sin(phase + clock))
		var tint := Color(.51, .62, 1., strength)
		var end := Color(.41, .52, 1., 0.)
		g(
			end,
			tint,
			[x - 230, y + 33, x + 132, y - 22, x + 331, y - 32, x + 354, y - 30, x + 65, y],
			0
		)


func _dust() -> void:
	var age := clock - fright
	var drift := Breeze.drift(clock)
	for i in 53:
		var phase := i * 7.618
		var wind := sin(phase * 1.47)
		var x := fposmod(phase * 631. + drift * (30. + wind * 17.), 1770.) - 84.
		var y := fposmod(phase * 15.27 - clock * 6.4, 473.) + 239. + 9. * sin(.8 * clock + phase)
		var a := smoothstep(239., 299., y) * smoothstep(0., 43., 737. - y)
		var pulse := a * smoothstep(-.37, 1., sin(phase * 1.41 + clock * 1.74))
		if pulse < .1:
			continue
		var spot := V(x, y)
		if age < 2.:
			var gap := spot - origin
			spot += (
				gap.normalized()
				* sin(age * PI * .5)
				* 58.
				* (1. - smoothstep(0., 210., gap.length()))
			)
		if pulse > .53 and wind > .23:
			glow(spot, 16., Color(1., .41, .04, (pulse - .53) * 1.27))
		draw_set_transform(spot, -.36)
		var r := 1.07 + wind * .46
		p(Color(1., .88, .52, .95 * pulse), [-r * 2., 0., 0., -r, r * 1.85, 0., 0., r])
		draw_set_transform(Vector2.ZERO)
