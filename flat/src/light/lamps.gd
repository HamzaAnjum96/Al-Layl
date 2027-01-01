extends RefCounted
## The night's lamps. Each one paints its own part of the town, warms whoever
## comes near, and can be shot out.


class Lamp:
	var at := Vector2.ZERO      # the flame on the stage
	var z := 0.                 # its depth, towards the viewer
	var reach := 300.           # how far off it still warms a person
	var alive := true
	var level := 1.
	var beat := 0.
	var out_for := 0.
	var spill := 0.             # seconds of oil still burning on the ground

	func _init(at_: Vector2, z_: float, reach_: float, beat_: float) -> void:
		at = at_
		z = z_
		reach = reach_
		beat = beat_

	func kill() -> void:
		if alive:
			alive = false
			out_for = 0.

	## Smashed with the flame still in it.
	func spill_out(seconds: float) -> void:
		kill()
		spill = seconds

	func advance(dt: float, clock: float) -> void:
		if spill > 0.:
			# Up in a flare, then lower and lower.
			spill = maxf(0., spill - dt)
			out_for += dt
			var f := sin(clock * 17. + beat) * .5 + sin(clock * 27.3 + beat * 2.) * .3
			level = smoothstep(0., 1.9, spill) * (.80 + .20 * exp(-out_for * 5.) + .11 * f)
			return
		if alive:
			# A flame is never quite still.
			var f := sin(clock * 7.3 + beat) * .5 + sin(clock * 11.9 + beat * 2.3) * .3 + sin(clock * 3.1 + beat) * .4
			level = 1. - .028 * (1. + f)
			return
		out_for += dt
		if level <= 0.:
			return
		# It gutters once and goes.
		level = maxf(0., 1. - out_for / .07) + .34 * maxf(0., sin((out_for - .07) * 34.)) * float(out_for > .07 and out_for < .165)


var cafe := Lamp.new(Vector2(262., 566.), -90., 420., 0.)
var lantern := Lamp.new(Vector2(78., 435.), 40., 300., 1.7)
var hall := Lamp.new(Vector2(1165., 112.), 62., 460., 3.1)
var gate := Lamp.new(Vector2(1540., 560.), -90., 250., 4.4)
var tower := Lamp.new(Vector2(1706., 222.), 30., 200., 5.3)     # paints with its own halo
var all: Array[Lamp] = [cafe, lantern, hall, gate, tower]


func reset() -> void:
	for lamp in all:
		lamp.alive = true
		lamp.level = 1.
		lamp.out_for = 0.
		lamp.spill = 0.


func advance(dt: float, clock: float) -> void:
	for lamp in all:
		lamp.advance(dt, clock)


func show() -> void:
	RenderingServer.global_shader_parameter_set("lamps", Vector4(cafe.level, lantern.level, hall.level, gate.level))
	RenderingServer.global_shader_parameter_set("lantern_at", Vector4(lantern.at.x, lantern.at.y, 156., 0.))
	RenderingServer.global_shader_parameter_set("hall_at", Vector4(hall.at.x, hall.at.y, 620., 0.))


## Sums what reaches a person: which way it comes from and how strong it is.
func upon(at: Vector2, only: Array) -> Vector3:
	var warm := 0.
	var from := Vector2.ZERO
	for lamp: Lamp in only:
		var d := lamp.at - at
		var w := lamp.level * (1. - smoothstep(lamp.reach * .5, lamp.reach, d.length()))
		if w <= 0.:
			continue
		from += Vector2(d.x, lamp.z + 34.).normalized() * w
		warm += w * (1. - warm)
	return Vector3(from.x, from.y, warm)
