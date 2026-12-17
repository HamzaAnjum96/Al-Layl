extends RefCounted
## Presentation only. Advancing the panel never steps a rule, delays a hit
## or spends another round. The clock belongs to the shell, including pause.
const DURATION := .36
const WASH_OUT := .23
var reduced := false
var point := Vector2.ZERO
var age := DURATION
var frames := 0
var active: bool:
	get:
		return age < DURATION
var ink: bool:
	get:
		return not reduced and active and frames < 3

var _cast: Array[ShaderMaterial] = []
var _painted := false


func bind(stage: Node) -> void:
	_cast.clear()
	_painted = false
	for rig in stage.find_children("Rig", "Node2D", true, false):
		if rig.material is ShaderMaterial:
			_cast.append(rig.material)


func strike(at: Vector2) -> void:
	point = at
	frames = 0
	age = 0.


func advance(dt: float) -> void:
	if active and dt > 0.:
		age = minf(DURATION, age + dt)
		frames += 1


func clear() -> void:
	age = DURATION
	frames = 0


func paint(film: ShaderMaterial, screen_point: Vector2) -> void:
	var flat := ink
	if _painted != flat:
		_painted = flat
		for material in _cast:
			material.set_shader_parameter("silhouette", flat)
	var weight := 1. - smoothstep(WASH_OUT, DURATION, age)
	if reduced:
		weight *= smoothstep(0., .09, age)
	film.set_shader_parameter(
		"strike", Vector4(screen_point.x, screen_point.y, weight, float(flat))
	)
