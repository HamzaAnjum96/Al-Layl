extends RefCounted
## A value that follows its goal like a weight on a spring. `hz` is how fast
## it answers, `ease` how much it rings (1 doesn't), `lead` how eagerly it
## starts: above 1 it overshoots, below 0 it winds up first. A goal that jumps
## is taken up over a few frames, since nothing alive starts at full speed.
const TAKE_UP := 20.

var at := Vector3.ZERO
var speed := Vector3.ZERO
var goal := Vector3.ZERO

var _k1 := 0.
var _k2 := 0.
var _k3 := 0.


func _init(hz := 2., ease := 1., lead := 0., start := Vector3.ZERO) -> void:
	tune(hz, ease, lead)
	at = start
	goal = start


func tune(hz: float, ease := 1., lead := 0.) -> void:
	_k1 = ease / (PI * hz)
	_k2 = 1. / pow(TAU * hz, 2.)
	_k3 = lead * ease / (TAU * hz)


func step(want: Vector3, dt: float) -> Vector3:
	if dt <= 0.:
		return at
	var next := goal.lerp(want, 1. - exp(-TAKE_UP * dt))
	var drift := (next - goal) / dt
	goal = next
	# Long frames stay stable.
	var k2 := maxf(_k2, maxf(dt * dt * .5 + dt * _k1 * .5, dt * _k1))
	at += speed * dt
	speed += (goal + drift * _k3 - at - speed * _k1) * (dt / k2)
	return at


func snap(to: Vector3) -> void:
	at = to
	goal = to
	speed = Vector3.ZERO
