extends "res://src/sky/rain.gd"
## The roof receives the same moving light that the sentries cast on the
## courier. Reflections stay on a narrow material strip under the shadow.
const Grain := preload("res://missions/new_york/street_avenue.gd")
const Citadel := preload("res://missions/crossing/art/citadel.gd")
const Wet := preload("res://missions/crossing/art/slate.gdshader")
const Echo := preload("res://missions/crossing/art/echo.gdshader")
var paving := ShaderMaterial.new()
var _image := ShaderMaterial.new()
var _stone := Node2D.new()
var _mirror := Node2D.new()
var _cover_echo: ShaderMaterial
var _lantern_echo: ShaderMaterial
var _glaze: Array[Node2D] = []
var _pot_shadows := Node2D.new()
var _profiles: Array[PackedVector2Array] = []
var _braced := false
var _palm := Vector3(0., 0., -99.)
var _last_foot := -1
var _heel := Vector3(0., 0., -99.)
var _toe := Vector3(0., 0., -99.)
var _hit := Vector3(0., 0., -99.)
var _skip := Vector3(0., 0., -99.)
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
	add_child(_pot_shadows)
	add_child(_mirror)
	move_child(_stone, 0)
	move_child(_pot_shadows, 1)
	move_child(_mirror, 2)
	_pot_shadows.draw.connect(_jar_shadows)
	_stone.material = paving
	_mirror.material = _image
	_stone.draw.connect(_puddles)
	_mirror.draw.connect(_runner_image)
	set_notify_transform(true)
	_sync()


# Reuse the actual painted profiles. They draw once on construction and
# share the same wet texture and light lookup as the courier.
func reflect_props(pots: Array, light: Texture2D) -> void:
	_image.set_shader_parameter("light_field", light)
	var stage := get_parent()
	_image.set_shader_parameter("lip", stage.get_node("Arch").position.x + stage.right_jamb)
	for pot in pots:
		var echo = pot.get_script().new()
		_glaze.append(echo)
		_profiles.append(pot.contour())
		echo.glaze = pot.glaze
		echo.projected = true
		echo.urn = pot.urn
		echo.material = _image.duplicate()
		echo.material.set_shader_parameter("floor_y", pot.position.y)
		echo.material.set_shader_parameter("compression", .32)
		var lean: float = (800. - pot.position.x) * .00013
		echo.material.set_shader_parameter("lean", lean)
		echo.transform = Transform2D(
			Vector2.RIGHT * pot.scale.x, Vector2(lean, -.32) * pot.scale.y, pot.position
		)
		_stone.add_child(echo)
	var metal = stage.cover._echo
	_cover_echo = _image.duplicate()
	metal.material = _cover_echo
	metal.material.set_shader_parameter("floor_y", stage.cover.deck)
	metal.material.set_shader_parameter("compression", .32)
	metal.material.set_shader_parameter("lean", -.05)
	_stone.add_child(metal)
	_lantern_echo = _image.duplicate()
	_lantern_echo.set_shader_parameter("floor_y",stage.fanous.DECK)
	_lantern_echo.set_shader_parameter("compression",.28)
	_lantern_echo.set_shader_parameter("lean",-.05)
	stage.fanous.echo.material = _lantern_echo
	_stone.add_child(stage.fanous.echo)
	_sync()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		_sync()


func _sync() -> void:
	var view := Vector3(global_position.x, global_position.y, 1. / global_transform.y.length())
	_image.set_shader_parameter("view", view)
	if _cover_echo:
		_lantern_echo.set_shader_parameter("view", view)
		_cover_echo.set_shader_parameter("view", view)
	for echo in _glaze:
		echo.material.set_shader_parameter("view", view)


func _puddles() -> void:
	_stone.draw_rect(Rect2(-352., 675., 2304., 67.), Color.WHITE)


func _jar_shadows() -> void:
	var stage := get_parent()
	for i in _profiles.size():
		var pot = stage.pots[i]
		if pot.broken:
			continue
		var base: Vector2 = pot.position
		var key: float = 0.
		var angle := 0.
		for lamp in stage.lamps:
			var lit: float = lamp.reach(base - Vector2(0., 39.)) * lamp._pulse()
			if lit > key:
				key = lit
				angle = clampf((base.x - lamp.position.x) * .0038, -1., 1.)
		var threshold := smoothstep(1218., 1410., base.x)
		angle = lerpf(angle, -1.17, threshold)
		key = maxf(key, threshold)
		var sky := clampf((base.x - 695.) * .002, -1.03, 1.03)
		var stretch: float = absf(pot.scale.y)
		# The slab receives the silhouette of the lid and shoulders, with
		# separate directions for direct light and the overhead crescent.
		_pot_shadows.draw_set_transform_matrix(
			Transform2D(Vector2.RIGHT * stretch, Vector2(-sky, -.19) * stretch, base)
		)
		var moon := Color(.045, .04, .17, .47 * (1. - .72 * key))
		_pot_shadows.draw_colored_polygon(_profiles[i], moon)
		if key > .001:
			_pot_shadows.draw_set_transform_matrix(
				Transform2D(Vector2.RIGHT * stretch, Vector2(-angle, -.14) * stretch, base)
			)
			_pot_shadows.draw_colored_polygon(_profiles[i], Color(.05, .03, .12, .70 * key))
	var lid = stage.cover
	var tilt := clampf((lid.position.x - 695.) * .002, -1.03, 1.03)
	var anchor := Vector2(lid.position.x, lid.deck if lid.loose else lid.deck - 5.)
	var cast := Transform2D(Vector2.RIGHT, Vector2(-tilt,-.19), anchor)
	_pot_shadows.draw_set_transform_matrix(cast * Transform2D(
		lid.transform.x, lid.transform.y, lid.position - anchor))
	_pot_shadows.draw_colored_polygon(lid.shape, Color(.045,.04,.17,.49))
	_pot_shadows.draw_set_transform(Vector2.ZERO)


func _spray_color(at: Vector2) -> Color:
	# Beads kicked up from the wet deck catch the alarm colour even when
	# they are below the last row of texels in the watch light field.
	var stage := get_parent()
	var color := tint
	for i in 2:
		var pool := _pools[i]
		var power := pool.w * (1. - smoothstep(32., 128., absf(at.x - pool.x)))
		var hot := Color("ffdb7e").lerp(Color("ff4620"), stage.lamps[i]._alert)
		color = color.lerp(hot, power)
	return color.lerp(Color("ffb357"), .9 * (1. - smoothstep(49., 198., absf(at.x-1465.))))


func _runner_image() -> void:
	var runner = get_parent().runner
	if not runner.visible:
		return
	var pose := Transform2D(
		Vector2(runner.scale.x, 0.), Vector2(-.046, -.27) * runner.scale.y, runner.position
	)
	runner.rig.draw_costume(_mirror, pose)


func begin_round() -> void:
	super()
	_last_foot = -1
	_hit = Vector3(0., 0., -99.)
	_prior = _hit
	_skip = _hit
	_heel = _hit
	_toe = _hit
	_palm = _hit
	_braced = false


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
		var power: float = lamp.floor_power()
		_pools[i] = Vector4(axis, lamp.deck, 1./143., power)
		paving.set_shader_parameter(
			"west" if i == 0 else "east", Vector4(axis, lamp.aim, power, lamp._alert)
		)
	_pools[2] = Vector4(1456., 637., 1./179., .79)
	_pools[3] = Vector4(32., 612., 1./121., .46)
	bank.material.set_shader_parameter("pools", _pools)
	bank.material.set_shader_parameter("crescent", Vector2(695., 114.))


func _footfalls(clock: float) -> void:
	while not _steps.is_empty() and clock - _steps[0].z >= .39:
		_steps.remove_at(0)


# A catch on wet stone displaces water only once. Hold the contact
# during a second report. The next sprint can take a new impact.
func track_palm(runner, clock: float) -> void:
	if _braced:
		return
	var palm: Vector2 = runner.transform * runner.rig.palm_at()
	if palm.y < runner.position.y - 1.25:
		return
	_braced = true
	_palm = Vector3(palm.x, runner.position.y, clock)


func track_footfall(runner, clock: float) -> void:
	_braced = false
	# A flinch pauses the stride. The planted shoe stays planted on
	# recovery, even when the run starts blending back in mid-cycle.
	if not runner.visible or runner.action != "run" or runner.speed < 1. or runner.position.x > 1525.:
		return
	var foot := 1 - floori(runner.stride * 2.) % 2
	if _last_foot != foot:
		var at: Vector2 = runner.transform * runner.rig.sole(foot)
		if absf(at.y - runner.position.y) > .25:
			return
		at.y = runner.position.y
		_steps.append(Vector4(at.x, at.y, clock, 1.27))
		_last_foot = foot
		_toe = _heel
		_heel = Vector3(at.x, at.y, clock)


# A wet seam darkens down the bevel, then sheds two drops. Integrate
# gravity and wind from release. The colour comes from the current pool,
# so switching a lamp off also cuts the glint on moving beads.
func _ledge() -> void:
	for i in Citadel.FRONT_COURSE.size():
		var lip := Citadel.front_corner(Citadel.FRONT_COURSE[i])
		var age := fposmod(_clock + i*.732, 1.24 + .27*sin(i*3.24))
		var ink := _spray_color(lip).lerp(Color.WHITE,.18)
		var catch := smoothstep(.03,.38,age)*(1.-smoothstep(.47,.83,age))
		_ground.draw_line(lip+V(1.,1.), lip+V(1.,21.), Color(.026,.03,.12,.47), 2.4)
		_ground.draw_line(lip+V(-9.,-2.), lip+V(6.,-2.), Color(ink,.14+.51*catch), 1.1)
		_ground.draw_line(lip+V(2.,3.), lip+V(2.,17.), Color(ink,.07+.32*catch), .95)
		lip.y += 19.
		var bead := smoothstep(0.,.45,age)*(1.-smoothstep(.46,.50,age))
		_ground.draw_circle(lip, 1.54*bead, Color(ink,bead*.88), true, -1., true)
		for j in 2:
			var fall := age-.46-.069*j
			if fall < 0. or fall > .49:
				continue
			var acceleration := V(wind*229.,808.)
			var head := lip+acceleration*fall*fall
			var tail := head-(2.*fall*acceleration)*(.028-.015*j)
			var alpha := (.72-.28*j)*(1.-smoothstep(.10,.46,fall))
			_ground.draw_line(tail,head,Color(ink,alpha*.65),1.47-.39*j,true)
			_ground.draw_circle(head,1.45-.37*j,Color(ink,alpha),true,-1.,true)


func cover_skip(at: Vector2) -> void:
	var stage := get_parent()
	_skip = Vector3(at.x, at.y, stage.clock + stage.offset)


func _impacts() -> void:
	super()
	if intensity > .001:
		_ledge()
		var age := _clock - _palm.z
		if age >= 0. and age < .39:
			# The leading edge of the open glove pushes a fan ahead,
			# while a shallow ring travels back under the supporting arm.
			var touch := V(_palm.x, _palm.y)
			_splash(touch, age, 1.48)
			for i in 8:
				var life := .17 + .19 * fposmod(i * .618,1.)
				if age >= life:
					continue
				var speed := V(37. + 13. * i, 548. * (2. * age - life))
				var bead := touch + V(speed.x,548. * (age - life)) * age
				var tint := _spray_color(bead).lerp(Color.WHITE,.37)
				_ground.draw_line(bead - speed*.017,bead,Color(tint,.88),1.3,true)
	# A skipping disc lifts a short fan from its trailing edge. Sample
	# the current lamp for each bead, so a broken lens cuts the highlights.
	var elapsed := _clock - _skip.z
	if elapsed >= 0. and elapsed < .33:
		var edge := V(_skip.x, _skip.y)
		for i in 11:
			var life := .18 + .05 * (i % 4)
			if elapsed >= life:
				continue
			var speed := V((i - 5.) * 34., 485. * (2. * elapsed - life))
			var bead := edge + V(speed.x, 485. * (elapsed - life)) * elapsed
			var light := _spray_color(bead).lerp(Color.WHITE, .32)
			_ground.draw_line(bead - speed * .014, bead, Color(light,.89), 1.25, true)
	for mark in [_prior, _hit, _skip]:
		var age: float = _clock - mark.z
		if age >= 0. and age < .39:
			_splash(Vector2(mark.x, mark.y), age, 1.94)


func render_world(clock: float, drift: Vector2) -> void:
	super(clock, drift)
	var stage := get_parent()
	for i in _glaze.size():
		var echo := _glaze[i]
		# When a jar shatters the mirrored shell gives way to shards.
		# They use the same painted shape and catch the redirected beam.
		if echo.broken != stage.pots[i].broken:
			echo.broken = stage.pots[i].broken
			echo.queue_redraw()
		echo.material.set_shader_parameter("seconds", clock)
	_cover_echo.set_shader_parameter("seconds", clock)
	_lantern_echo.set_shader_parameter("seconds",clock)
	var lamp = stage.fanous
	paving.set_shader_parameter("lantern", Vector3(lamp.pose.origin.x, lamp.pose.origin.y, lamp.energy))
	_pot_shadows.queue_redraw()
	paving.set_shader_parameter("palm", _palm)
	paving.set_shader_parameter("heel", _heel)
	paving.set_shader_parameter("toe", _toe)
	paving.set_shader_parameter("hit", _hit)
	paving.set_shader_parameter("prior", _prior)
	paving.set_shader_parameter("drift", Breeze.drift(clock))
	paving.set_shader_parameter("seconds", clock)
	_image.set_shader_parameter("seconds", clock)
	_image.set_shader_parameter("lip", stage.get_node("Arch").position.x + stage.right_jamb)
	_mirror.queue_redraw()
