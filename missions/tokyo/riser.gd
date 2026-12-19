extends "res://src/ink.gd"
## One brass union on each landing. The vapour runs on the stage clock,
## including the quiet vents, so neither the pause file nor aiming can
## advance a breach independently of a runner.
const Breeze = preload("res://src/air/breeze.gd")
const Route := preload("res://missions/tokyo/itinerary.gd")
const X := 902.
const LIFT := 87.
const STEAM := preload("res://missions/new_york/street_steam.gdshader")
const GLAZE := [Color("ffb552"), Color("ff556a"), Color("58e2ff")]
var opened := Vector3(INF, INF, INF)
var _jets: Array[Polygon2D] = []
var _lights := Vector3.ONE
var _time := 0.
var _calm := true


func _ready() -> void:
	for i in 3:
		var jet := Polygon2D.new()
		jet.material = ShaderMaterial.new()
		jet.material.shader = STEAM
		jet.polygon = pts([-145, 0, 80, 0, 80, -320, -145, -320])
		jet.position = joint(i) + V(10, 0)
		_jets.append(jet)
		add_child(jet)


func joint(row: int) -> Vector2:
	return V(X, Route.FLOORS[row] - LIFT)


func reset() -> void:
	opened = Vector3(INF, INF, INF)
	queue_redraw()


func present(t: float, power: Vector3, reduced: bool) -> void:
	_time = t
	_lights = power
	_calm = reduced
	for i in 3:
		var jet := _jets[i]
		var age := t - opened[i]
		var blow := smoothstep(0., .22, age) * (1. - smoothstep(1.48, 3.8, age))
		var drift := .58 + .42 * sin(t * 2.2 + i * 13.)
		var strength := blow + .05 * drift
		jet.scale = V(.12 + .55 * strength, .105 + .53 * strength)
		var gust := .5 if reduced else Breeze.pulse(t, jet.position.x)
		jet.rotation = lerpf(-.09 - .36 * gust, 1.64, blow)
		jet.modulate = Color.WHITE.lerp(GLAZE[i], .27 * power[i])
		jet.modulate.a = minf(1., .13 + drift * .21 + .65 * blow)
		jet.material.set_shader_parameter("steam", strength)
		jet.material.set_shader_parameter("clock", t + 4. * i)
		jet.material.set_shader_parameter("lamp", .15 + .8 * power[i])
	queue_redraw()


func strike(at: Vector2) -> String:
	if at.x < X - 9. or at.x > X + 14. or at.y < 84. or at.y > 565.:
		return ""
	for i in 3:
		if absf(at.y - joint(i).y) < 15.:
			if opened[i] < INF:
				return "metal"
			opened[i] = _time
			return "steam"
	return "metal" if absf(at.x - X) <= 4. else ""


func _draw() -> void:
	box("030a2099", X - 8, 83, 15, 478)
	box("0c0b21", X - 5, 83, 10, 478)
	g("93563e", "2c1e38", [X - 3, 84, X + 4, 84, X + 4, 560, X - 3, 560], 0)
	box("f1a75a", X - 2.4, 84, .67, 475)
	for i in 3:
		draw_set_transform(joint(i))
		var warm := Color("69566a").lerp(GLAZE[i], _lights[i])
		box(Color(warm, .74), 3, -34, .85, 94)
		for y in [-22., 20., 60.]:
			box("08071a", -6, y, 12, 6)
			box("604148", -5.5, y + 1., 11, 3)
			box(warm, -4, y, 7, .81)
		box("231228", -6, -6, 15, 13)
		box("744131", 5, -3, 7, 7)
		box(warm, 5, -3, 7, 1.)
		dot("170d25", 0, 0, 8)
		draw_arc(Vector2.ZERO, 6.5, 0., TAU, 21, Color("b84220"), 2., true)
		for k in 3:
			draw_line(Vector2.ZERO, V(0, 6).rotated(k * TAU / 3.), Color("953233"), 1.5, true)
		draw_arc(Vector2.ZERO, 6.7, 3., 5.7, 14, warm, 1., true)
		dot("f3a94e", 0, 0, 2.4)
		dot("662726", 0, .6, 1.6)
		var age := _time - opened[i]
		if age < 0.:
			continue
		dot("140b1a", 5, .5, 3.)
		if age < 3.12:
			_spray(age, warm)
	draw_set_transform(Vector2.ZERO)


func _spray(age: float, tint: Color) -> void:
	var flow := 1. - smoothstep(1.46, 3.1, age)
	if not _calm:
		glow(V(12, 0), 36., Color(tint, .42 * flow), .36)
	for j in 40:
		var f := j * .023
		var dt := fposmod(age - f, .69)
		if dt > age:
			continue
		var launch := V(46. + 159. * fmod(j * .387, 1.), -46. + 123. * fmod(j * .773, 1.))
		launch *= flow
		var d := V(10, 0) + dt * (launch + Vector2.DOWN * 258. * dt)
		if d.y >= LIFT:
			continue
		var c := Color("daf7ff").lerp(tint, f)
		c.a = flow * .87 * (1. - smoothstep(.25, .64, dt))
		draw_line(d, d + (launch + Vector2.DOWN * dt * 516.) * .021, c, .88, true)
