extends RefCounted
## The faster steam at the base follows the street wind. Older curls near
## the top carry the previous gust, so a plume bends instead of pivoting.
const Breeze = preload("res://src/air/breeze.gd")


static func profile(t: float, x: float) -> Vector3:
	return Vector3(Breeze.pulse(t, x), Breeze.pulse(t - .78, x), Breeze.pulse(t - 1.64, x))
