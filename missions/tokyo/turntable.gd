extends "res://src/ink.gd"
## A portable record player on the counter. Its speaker and stylus share
## a single damage latch with the audible record in the room mix.
const SOURCE := Vector2(1230, 695)
const BODY := Rect2(-21, -11, 42, 20)
var alive := true
var _spin := 0.
var _crack := Vector2.ZERO
var _hit := INF
var _age := 0.


func _init() -> void:
	position = SOURCE
	scale = Vector2.ONE * .72


func reset() -> void:
	alive = true
	_hit = INF
	_age = 0.
	queue_redraw()


func strike(at: Vector2, t: float) -> String:
	if not BODY.has_point(at - SOURCE):
		return ""
	if not alive:
		return "metal"
	_hit = t
	_crack = (at - SOURCE) / scale
	alive = false
	queue_redraw()
	return "needle"


func present(t: float, lamp: float) -> void:
	var age := clampf(t - _hit, 0., 1.2)
	var spin := minf(t, _hit) + age * (1. - .5 * age / 1.2)
	modulate = Color("887097").lerp(Color.WHITE, lamp)
	if not alive and age == _age:
		return
	_spin = spin * TAU * 5. / 9.
	_age = age
	queue_redraw()


func _draw() -> void:
	# Plinth, pressed walnut, woven speaker grille and backlit tuning scale.
	box("68102c", -26, 10, 5, 3)
	box("68102c", 19, 10, 5, 3)
	g("321835", "1c1029", [-29, -5, 29, -5, 29, 11, -29, 11])
	p("915135", [-29, -5, -26, -12, 26, -12, 29, -5])
	l("ffd084", [-29, -5, -26, -12, 26, -12, 29, -5], .84)
	box("b0583a", -29, -5, 58, 1)
	box("913723", -29, 9, 58, .92)
	for i in 15:
		l("b65d45", [-25 + 1.7 * i, -2, -25 + 1.7 * i, 7], .7)
	box("0c0e22", 3, -2, 15, 7)
	box("f7a94a" if alive else "6b3638", 4, -1, 13, 5)
	for i in 6:
		box("692932", 5 + i * 2, -1, .58, 2 if i % 2 else 3)
	dot("0c0a27", 23, 2, 3.5)
	dot("ffb35d", 23, 1.8, 2.3)
	dot("9b4c42", 23.6, 2.2, 1.6)
	if alive:
		var light := .54 + .19 * sin(2.1 * _spin) + .073 * sin(9.2 * _spin)
		glow(V(11, 2), 15, Color(1., .49, .09, light), .67)
		l("f33b32", [9 + 3 * light, -1, 9 + 3 * light, 4], .92)
	else:
		dot("ae653b", _crack.x, _crack.y, 3.8)
		dot("0e071b", _crack.x, _crack.y, 3.35)
	# The platter keeps turning after the stylus springs free.
	var kick := sin(_age * 19.) * exp(-_age * 6.)
	draw_set_transform(V(-6, -9), -.094 * kick, V(1., .22))
	dot("db8b56", 0, 3, 18.8)
	dot("111127", 0, 0, 18.8)
	draw_arc(Vector2.ZERO, 16.4, 0, TAU, 28, Color("37304f"), 1.1, true)
	for i in 2:
		var a := _spin + PI * i
		p("78638d84", [0, 0, 16 * cos(a), 16 * sin(a), 17 * cos(a + .44), 17 * sin(a + .44)])
	dot("ec4142", 0, 0, 6.)
	draw_set_transform(Vector2.ZERO, 0.)
	dot("ffdc85", -6, -9, 1.)
	dot("2d1c39", 22, -10, 3.)
	var lift := smoothstep(0., .16, _age)
	var end := V(4 + 11 * lift, -9 - 4 * lift - 8 * kick)
	l("301428", [22, -10, 19, -15, end.x, end.y], 2.2)
	l("ffd491", [22, -10, 19, -15.6, end.x, end.y - .7], .82)
	box("261933", end.x - 2.1, end.y - 1, 5, 2.7)
	if _age > 0. and _age < .75:
		for i in 3:
			var u := _age / .75
			var pos := _crack + V(-6 * i + 8 + sin(u * 5. + i) * 4., -31 * u * (1. + i * .3))
			glow(pos, 9. * u + 2., Color(.75, .58, .6, (1. - u) * .8))
