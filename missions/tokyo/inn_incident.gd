extends RefCounted
## Small incident-light sampler shared by the three Tokyo interiors and
## the stair. Weight colours before exposure so an overlapping lamp can
## change the light even when the first lamp is already bright.
var _sum := Color(0., 0., 0., 0.)
var _bearing := 0.


func add(hue: Color, strength: float, dx: float) -> void:
	if strength <= 0.:
		return
	_sum += hue * strength
	_bearing += strength * clampf(dx / 37., -1., 1.)


func sample(sky := Color("293665")) -> Color:
	var watt := _sum.a
	var key := sky.lerp(_sum / maxf(.001, watt), 1. - exp(-1.72 * watt))
	key.a = .5 + .5 * _bearing / (.12 + watt)
	_sum = Color(0., 0., 0., 0.)
	_bearing = 0.
	return key
