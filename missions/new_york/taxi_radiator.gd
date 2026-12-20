extends "res://src/ink.gd"
## Only the nozzle rides the suspension. Spray is launched into the
## axle line's unrotated frame, where gravity and the road stay level.
const Breeze = preload("res://src/air/breeze.gd")
const Fog = preload("res://missions/new_york/taxi_radiator.gdshader")
const Avenue = preload("res://missions/new_york/street_avenue.gd")
const LIFE := 6.4
const STEP := .073
const JETS := 41
var born := -1.
var breach := Vector2.ZERO
var tip := Vector2.ZERO
var _age := 0.
var _cloud := ShaderMaterial.new()
var _jets := PackedVector2Array()
var _shine := Color.WHITE
var _road_x := 0.


func _init() -> void:
	var plane := Polygon2D.new()
	plane.polygon = pts([86, -226, 402, -226, 402, 79, 86, 79])
	_cloud.shader = Fog
	_cloud.set_shader_parameter("grit", Avenue.aggregate())
	plane.material = _cloud
	plane.show_behind_parent = true
	add_child(plane)
	reset()


func reset() -> void:
	born = -1.
	_jets.clear()
	hide()


func start(point: Vector2, now: float) -> void:
	born = now
	breach = point
	_age = 0.


func advance(clock: float, road: Transform2D, light: Vector2, weather: Vector4, x: float) -> void:
	if born < 0.:
		return
	var age := clock - born
	if age >= LIFE:
		hide()
		return
	transform = road
	var body := road.affine_inverse()
	var nozzle := body * breach
	# Record where the nozzle was when each packet actually left it.
	# A flat tyre after launch cannot drag earlier drops down with the body.
	if _jets.is_empty():
		tip = nozzle
	while _jets.size() < JETS and _jets.size() * STEP <= age:
		var launch := _jets.size() * STEP
		var fraction := (launch - _age) / maxf(.0001, age - _age)
		_jets.append(tip.lerp(nozzle, clampf(fraction, 0., 1.)))
	tip = nozzle
	_age = age
	_road_x = x
	var gust := -Breeze.displacement(clock, 1., x)
	var light_sum := light.dot(Vector2(.45, .55))
	_shine = Color("85b4ec").lerp(Color("ffda85"), light_sum).lightened(.36 * weather.y)
	_cloud.set_shader_parameter("nozzle", tip)
	_cloud.set_shader_parameter("cap", body * Vector2(220., -57.))
	_cloud.set_shader_parameter("air", Vector3(age, gust, weather.y))
	_cloud.set_shader_parameter("lamps", Vector4(light.x, light.y, weather.z, weather.w))
	_cloud.set_shader_parameter("lean", body.get_rotation())
	show()
	queue_redraw()


func _draw() -> void:
	for i in _jets.size():
		var age := _age - STEP * i
		if age > .98:
			continue
		var speed := 1. - .76 * smoothstep(.32, 3., STEP * i)
		var v := V(171. + 67. * sin(i * 9.34), -119. + 61. * cos(i * 6.99)) * speed
		var start := _jets[i]
		# Analytic intersection with the road at y=0, including the decaying
		# pressure and the height at which the droplet left the grille.
		var hit := (sqrt(v.y * v.y - 1650. * start.y) - v.y) / 825.
		var t := minf(hit, age)
		var at := start + v * t + V(0., 412.5 * t * t)
		at.x += 27. * Breeze.displacement(born + i * STEP + t, t, _road_x)
		if age < hit:
			var tail := (v + V(-19., 825. * t)) * .019
			l(Color(_shine, .71), [at.x - tail.x, at.y - tail.y, at.x, at.y], .78)
			dot(_shine, at.x, at.y, .75)
			if t < .18:
				glow(at, 7., Color(_shine, .34), .59)
		else:
			var u := (age - hit) / .31
			if u >= 1.:
				continue
			var w := 2. + u * 14.
			var x := at.x
			var crest := Color(_shine, .73 * (1. - u))
			l(crest, [x - w, 0., x - w * .6, .96 * u, x + w * .56, 1.68 * u], .72)
			l(crest, [x + w, 0., x + w * .8, -u, x + w * .33, -1.59 * u], .56)
			if u < .53:
				dot(crest, x + w * .74, -5.2 * speed * sin(u * PI / .53), .68)
				dot(crest, x - w * .53, -3.1 * speed * sin(u * PI / .53), .55)
