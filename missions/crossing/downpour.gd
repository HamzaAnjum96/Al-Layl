extends "res://src/sky/rain.gd"
## The roof receives the same moving light that the sentries cast on the
## courier. Reflections stay on a narrow material strip under the shadow.
const Grain := preload("res://missions/new_york/street_avenue.gd")
const Wet := preload("res://missions/crossing/art/slate.gdshader")
const Echo := preload("res://missions/crossing/art/echo.gdshader")
var paving := ShaderMaterial.new()
var _image := ShaderMaterial.new()
var _stone := Node2D.new()
var _mirror := Node2D.new()
var _last_foot := -1
var _hit := Vector3(0., 0., -99.)
var _prior := Vector3(0., 0., -99.)


func _ready() -> void:
	super()
	_ground.z_index = 0
	bank.z_index = 4
	bank.material.set_shader_parameter("rooftop", true)
	paving.shader = Wet
	_image.shader = Echo
	for shader in [paving, _image]:
		shader.set_shader_parameter("grit", Grain.aggregate())
	add_child(_stone)
	add_child(_mirror)
	move_child(_stone, 0)
	move_child(_mirror, 1)
	_stone.material = paving
	_mirror.material = _image
	_stone.draw.connect(_puddles)
	_mirror.draw.connect(_runner_image)
	set_notify_transform(true)
	_sync()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		_sync()


func _sync() -> void:
	var view := Vector3(global_position.x, global_position.y, 1. / global_transform.y.length())
	_image.set_shader_parameter("view", view)


func _puddles() -> void:
	_stone.draw_rect(Rect2(-352., 675., 2304., 67.), Color.WHITE)


func _runner_image() -> void:
	var runner = get_parent().runner
	if not runner.visible:
		return
	var pose := Transform2D(Vector2(runner.scale.x, 0.), Vector2(-.046, -.27), runner.position)
	runner.rig.draw_shadow(_mirror, pose, Color.WHITE)


func begin_round() -> void:
	super()
	_last_foot = -1
	_hit = Vector3(0., 0., -99.)
	_prior = _hit


func on_report(at: Vector2, kind: String) -> void:
	# The stage reports the miss before the route classifies it as stone.
	if kind not in ["stone", "air"] or at.y < 683. or at.y > 721.:
		return
	_prior = _hit
	var stage := get_parent()
	_hit = Vector3(at.x, at.y, stage.clock + stage.offset)


func _light_pools() -> void:
	var stage := get_parent()
	if not _light_map:
		_light_map = stage.light_map
		bank.material.set_shader_parameter("stage_glow", _light_map.texture)
	for i in 2:
		var lamp = stage.lamps[i]
		var axis: float = lamp.position.x + lamp.aim
		var power: float = 0. if lamp.off else lamp._pulse()
		_pools[i] = Vector4(axis, lamp.deck, 1./143., power)
		paving.set_shader_parameter(
			"west" if i == 0 else "east", Vector4(axis, lamp.aim, power, lamp._alert)
		)
	_pools[2] = Vector4(1456., 637., 1./179., .79)
	_pools[3] = Vector4(32., 612., 1./121., .46)
	bank.material.set_shader_parameter("pools", _pools)
	bank.material.set_shader_parameter("crescent", Vector2(695., 114.))


func _footfalls(clock: float) -> void:
	var runner = get_parent().runner
	while not _steps.is_empty() and clock - _steps[0].z >= .39:
		_steps.remove_at(0)
	if not runner.visible or runner.speed < 1. or runner.position.x > 1525.:
		_last_foot = -1
		return
	var foot := 1 - floori(runner.stride * 2.) % 2
	if _last_foot != foot:
		var at: Vector2 = runner.transform * runner.rig.sole(foot)
		_steps.append(Vector4(at.x, at.y, clock, 1.27))
		_last_foot = foot


func _impacts() -> void:
	super()
	for mark in [_prior, _hit]:
		var age: float = _clock - mark.z
		if age >= 0. and age < .39:
			_splash(Vector2(mark.x, mark.y), age, 1.94)


func render_world(clock: float, drift: Vector2) -> void:
	super(clock, drift)
	var stage := get_parent()
	var jars := Vector3.ZERO
	for i in 3:
		jars[i] = float(not stage.pots[i].broken)
	paving.set_shader_parameter("jars", jars)
	paving.set_shader_parameter("hit", _hit)
	paving.set_shader_parameter("prior", _prior)
	paving.set_shader_parameter("drift", Breeze.drift(clock))
	paving.set_shader_parameter("seconds", clock)
	_image.set_shader_parameter("seconds", clock)
	_image.set_shader_parameter("lip", stage.get_node("Arch").position.x + stage.right_jamb)
	_mirror.queue_redraw()
