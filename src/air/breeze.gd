extends RefCounted
## A right-to-left gust moving down the block. Sample at the attachment
## point, in stage units. A lagging hem samples an earlier instant.
const TRAVEL := 1. / 990.


static func pulse(t: float, x := 800.) -> float:
	var phase := t + (x - 800.) * TRAVEL
	return .5 + .31 * sin(phase * 1.72 - .65) + .19 * sin(phase * 3.01 + .46)


static func flow(t: float, x := 800.) -> float:
	return -.5 - .5 * pulse(t, x)


# Integral of flow(t, 800). Use for emitters and drifting texture coordinates.
# Multiplying the current gust by elapsed time makes distant particles jump.
static func drift(t: float) -> float:
	return (
		-.75 * t
		+ (.155 / 1.72) * (cos(t * 1.72 - .65) - cos(.65))
		+ (.095 / 3.01) * (cos(t * 3.01 + .46) - cos(.46))
	)


# Distance travelled by a free particle since it left its emitter.
static func displacement(t: float, age: float, x: float) -> float:
	var local := t + (x - 800.) * TRAVEL
	return drift(local) - drift(local - age)
