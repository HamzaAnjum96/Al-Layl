extends "res://src/ink.gd"
## A bounded lighting pass for the people and objects on the dock. Emitters
## follow the existing lamp bodies, so falling or striking a lamp moves its
## bounce, the rim of the lit clothing and the projected shadows together.
const Bounce = preload("res://src/lighting/bounce.gdshader")
const Umbra = preload("res://src/lighting/umbra.gdshader")
var _crowd
var _wharf
var _car
var _shadow: ShaderMaterial
var _materials: Array[ShaderMaterial] = []
# Per actor: energy, horizontal direction, floor bounce, fraction outdoors.
var _illumination: Array[Vector4] = []
# Per emitter: position, strength, reach in stage coordinates.
var _sources: Array[Vector4] = []
var _beam := 0.


func setup(crowd, wharf, sedan) -> void:
	_crowd = crowd
	_wharf = wharf
	_car = sedan
	for actor in crowd.actors:
		var fill := ShaderMaterial.new()
		fill.shader = Bounce
		actor.rig.material = fill
		_materials.append(fill)
		_illumination.append(Vector4.ZERO)
	_shadow = ShaderMaterial.new()
	_shadow.shader = Umbra
	var group: CanvasGroup = crowd.shadow.get_parent()
	group.material = _shadow
	group.self_modulate = Color.WHITE
	group.fit_margin = 5.
	group.clear_margin = 8.
	crowd.projection = draw_cast
	set_notify_transform(true)
	_calibrate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_instance_valid(_shadow):
		_calibrate()


func _calibrate() -> void:
	var origin := global_transform.origin
	var view := Vector3(origin.x, origin.y, 1. / global_transform.x.length())
	for fill in _materials:
		fill.set_shader_parameter("view", view)
	_shadow.set_shader_parameter("view", view)


func render_world(_clock: float, _drift: Vector2) -> void:
	_sources.clear()
	for lamp in _wharf.loads:
		if lamp.kind != "lamp" or not lamp.visible:
			continue
		var energy := lerpf(1., lamp.intensity(), .51)
		# Use the same quarter-second falloff as the facade after a hit.
		if lamp.smashed:
			if lamp == _wharf.market_lamp:
				energy *= _wharf.power.x
			elif lamp == _wharf.gate_lamp:
				energy *= _wharf.power.y
			else:
				continue
		_sources.append(Vector4(lamp.at.x, lamp.at.y, energy, 383.))
	# Bounce from both sides of the arch. Cargo closes the lower half of
	# this beam, though each surviving lantern still works independently.
	var open := .22 if _wharf.gate_blocked else 1.
	var gate_power: float = (_wharf.power.x + _wharf.power.y) * .5
	_sources.append(
		Vector4(
			_crowd.gate.position.x, _crowd.gate.position.y - 104., .96 * open * gate_power, 755.
		)
	)
	_beam = _car.headlight_power() if _car.visible else 0.
	if _beam > 0.:
		_sources.append(Vector4(_car.position.x + 23., _car.position.y - 56., .78 * _beam, 163.))
	for i in _crowd.actors.size():
		var actor = _crowd.actors[i]
		if not actor.visible:
			continue
		var light := _sample(actor.position)
		light.w = _crowd.outdoors(actor)
		_illumination[i] = light
		var fill := _materials[i]
		fill.set_shader_parameter("source", light)
		fill.set_shader_parameter("stance", actor.position)
	_crowd.shadow.queue_redraw()
	queue_redraw()


func _sample(at: Vector2) -> Vector4:
	var sum := 0.
	var side := 0.
	var bounce := 0.
	for lamp in _sources:
		var dx := lamp.x - at.x
		var d := V(dx, (lamp.y - at.y + 112.) * .54).length() / lamp.w
		var weight := lamp.z * (1. - smoothstep(.04, 1., d))
		sum += weight
		side += weight * clampf(dx / 102., -1., 1.)
		bounce += weight * clampf((lamp.y - at.y + 315.) / 260., .23, 1.22)
	return Vector4(smoothstep(.0, 1.13, sqrt(sum)), side / maxf(sum, .015), minf(1., bounce), 1.)


func _draw() -> void:
	for jar in _wharf.jars:
		if not jar.visible:
			continue
		var radius: float = jar.scale.x * 72.
		glow(jar.at + V(3., 1.), radius, Color(.04, .026, .12, .72), .19)
	# Reflections on the painted paving travel with the moving sedan.
	if _car.visible:
		var tire: Vector2 = _car.position
		var rear := .11 if _car.disabled else .27
		glow(tire + V(346., 4.), 95., Color(.97, .12, .07, rear), .24)
		glow(tire + V(350., 8.), 53., Color(1., .28, .11, rear), .07)
		if _beam > 0.:
			glow(tire - V(59., 0.), 165., Color(1., .64, .26, .32 * _beam), .24)
			glow(tire - V(21., 2.), 112., Color(1., .75, .38, .29 * _beam), .08)
	for i in _crowd.actors.size():
		var actor = _crowd.actors[i]
		if not actor.visible:
			continue
		var light := _illumination[i]
		var at: Vector2 = actor.position
		var facing := light.y
		var energy := light.x * light.w
		var heel := at + V(0., 3.)
		if energy > 0.:
			glow(at + V(34. * facing, -83.), 117., Color(1., .38, .085, .30 * energy), 1.21)
			glow(heel + V(13. * facing, -3.), 86., Color(1., .49, .17, .31 * energy), .21)
		glow(heel, 60., Color(.035, .018, .115, .88 * light.w), .17)


func draw_cast(canvas: Node2D) -> void:
	for i in _crowd.actors.size():
		var actor = _crowd.actors[i]
		if not actor.visible:
			continue
		var at: Vector2 = actor.position
		var light := _illumination[i]
		var scale_y: float = actor.scale.y * light.w
		if scale_y <= 0.:
			continue
		# Limit the projection to the front edge of the wharf.
		var edge := clampf((791. - .044 * at.x - at.y) / 212., .085, .36)
		var x := lerpf(.76, -light.y * 1.27, sqrt(light.x))
		var y := minf(edge, .25 + .10 * light.x)
		var right := V(actor.scale.x * actor.rig.scale.x, 0.)
		var projected := Transform2D(right, V(-x, -y) * scale_y, at)
		var opacity := (.58 + .18 * light.x) * light.w
		var ink := Color(1., light.x, clampf((at.y - 500.) / 300., 0., 1.)) * opacity
		ink.a = 1.
		actor.rig.draw_shadow(canvas, projected, ink)
	canvas.draw_set_transform(Vector2.ZERO)
