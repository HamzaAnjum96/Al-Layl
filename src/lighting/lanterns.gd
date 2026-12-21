extends "res://src/ink.gd"
## A bounded lighting pass for the people and objects on the dock. Emitters
## follow the existing lamp bodies, so falling or striking a lamp moves its
## bounce, the rim of the lit clothing and the projected shadows together.
const GATE_REACH := 755.
const Bounce = preload("res://src/lighting/bounce.gdshader")
const Umbra = preload("res://src/lighting/umbra.gdshader")
const Field = preload("res://src/lighting/light_map.gd")
const Surface = preload("res://src/lighting/bounce_prop.gdshader")
var light_map := Field.new()
var _props: Array[ShaderMaterial] = []
var _crowd
var _wharf
var _pier
var _hoist
var _car
var _shadow: ShaderMaterial
var _materials: Array[ShaderMaterial] = []
# Per actor: energy, horizontal direction, floor bounce, fraction outdoors.
var _illumination: Array[Vector4] = []
# Per emitter: position, strength, reach in stage coordinates.
var _sources: Array[Vector4] = []
var _harbor
var _contacts: Node2D
var _wet: Node2D
var _spill := preload("res://src/lighting/spill.gd").new()
# Headlamp haze beyond the car's nose and the floor shadows of anyone
# standing in a beam.
var _beams: Node2D
# Per headlamp: lens position, output and the car's signed scale.
var _lenses: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO]


func setup(crowd, wharf, sedan, rain := false) -> void:
	_crowd = crowd
	_wharf = wharf
	_pier = wharf.get_node_or_null("PierLight")
	_hoist = wharf.get_node_or_null("GateHoist")
	_car = sedan
	_harbor = get_parent().get_node_or_null("Waterfront/Harbor")
	if rain:
		_wet = preload("res://src/lighting/wet_quay.gd").new()
		add_child(_wet)
		_wet.setup(crowd, wharf, sedan, light_map)
	add_child(_spill)
	_spill.setup(wharf, rain)
	# The headlamp haze hangs in the air above the paving. Paint the part
	# beyond the car's nose under the cast and the jars, so a figure in the
	# beam keeps a solid profile. The glare over the bumper stays on the car.
	# The figure is lit on the side facing the car and blocks the floor light.
	_beams = preload("res://src/ink.gd").new()
	_beams.name = "Headlamps"
	_beams.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_beams)
	_beams.draw.connect(_draw_beams)
	sedan.beams_elsewhere = true
	var effects = get_parent().get_node_or_null("Effects")
	if effects:
		effects.light_map = light_map
	for jar in wharf.jars:
		_receiver(jar, V(29., 94.))
	for load_item in wharf.loads:
		if load_item.spill:
			load_item.spill.wet = rain
			_receiver(load_item.spill, V(10., 10.))
		if load_item.kind != "lamp":
			_receiver(
				load_item.get_node("Body"),
				V(104., 67.) if load_item.kind == "cargo" else V(55., 35.)
			)
	if crowd.staff:
		_receiver(crowd.staff, V(7., 222.))
	for actor in crowd.actors:
		var fill := ShaderMaterial.new()
		fill.shader = Bounce
		fill.set_shader_parameter("light_field", light_map.texture)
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
	# The paving receives the broad light behind every prop. Contact ink
	# sits above it, immediately beneath the feet and their long shadows.
	_contacts = preload("res://src/ink.gd").new()
	_contacts.name = "Footfalls"
	crowd.add_child(_contacts)
	crowd.move_child(_contacts, 0)
	_contacts.draw.connect(_draw_contacts)
	set_notify_transform(true)
	_calibrate()


func _receiver(surface: CanvasItem, size: Vector2) -> void:
	var finish := ShaderMaterial.new()
	finish.shader = Surface
	finish.set_shader_parameter("size", size)
	finish.set_shader_parameter("light_field", light_map.texture)
	surface.material = finish
	_props.append(finish)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_instance_valid(_shadow):
		_calibrate()


func _calibrate() -> void:
	var origin := global_transform.origin
	var view := Vector3(origin.x, origin.y, 1. / global_transform.x.length())
	for fill in _materials:
		fill.set_shader_parameter("view", view)
	for finish in _props:
		finish.set_shader_parameter("view", view)
	_shadow.set_shader_parameter("view", view)


func render_world(clock: float, _drift: Vector2) -> void:
	_sources.clear()
	light_map.clear()
	for lamp in _wharf.loads:
		if lamp.kind != "lamp" or not lamp.visible or lamp.smashed:
			continue
		var energy := lerpf(1., lamp.intensity(), .51)
		# As the shade reaches the ground, the pool contracts around the
		# broken glass. It no longer washes over the entire wall.
		var reach := .45 + .55 * smoothstep(10., 141., lamp.floor_y - lamp.at.y)
		light_map.pool(lamp.at, V(343, 445) * reach, Field.HONEY, .58 * energy)
		light_map.pool(lamp.at, V(153, 175) * reach, Field.FLAME, .36 * energy)
		var landing := V(lamp.at.x, lamp.floor_y)
		light_map.pool(landing, V(247., 112.) * reach, Field.FLAME, .21 * energy)
		_sources.append(Vector4(lamp.at.x, lamp.at.y, energy, 383. * reach))
	# Bounce from both sides of the arch. Cargo closes the lower half of
	# this beam, though each surviving lantern still works independently.
	var open: float = 1. - .78 * _wharf.obstruction
	# A burnt-out wick contributes nothing now. The architectural
	# afterglow can fade separately without tinting a face for extra frames.
	var gate_power := 0.
	for fixture in [_wharf.market_lamp, _wharf.gate_lamp]:
		if not fixture or not fixture.visible or fixture.smashed:
			continue
		# Feed each jamb separately. Closing one side shifts the light
		# on a moving sleeve and changes the bearing of its shadow.
		var amount := .5 * smoothstep(0., 75., fixture.floor_y - fixture.at.y)
		gate_power += amount
		var jamb: Vector2 = _crowd.gate.position - V(0, 104)
		jamb.x += clampf((fixture.at.x - jamb.x) * .42, -102., 102.)
		light_map.pool(jamb, V(648, 325), Field.FLAME, .32 * amount * open)
		_sources.append(Vector4(jamb.x, jamb.y, .96 * open * amount, GATE_REACH))
	# The window shafts reach the near lane. Their highlights follow the
	# surviving panes and the floor projection, independent of the lamps.
	for pane in _wharf.panes:
		if pane.visible and not pane.broken:
			var spot: Vector2 = pane.position + pane.projection + V(-48., 25.)
			light_map.pool(pane.position + V(0, 57), V(67, 143), Field.HONEY, .39)
			light_map.pool(spot, V(99., 115.), Field.HONEY, .18)
			_sources.append(Vector4(spot.x, spot.y - 74., .235, 109.))
	if _pier:
		var lit: bool = _pier.visible and not _pier.smashed
		var power: float = _pier.intensity() if lit else 0.
		_car.reflect_lamp(_pier.at, power)
		if _harbor:
			# The channel is behind the lip of the quay. The reflection
			# vanishes below the sill even before the glass hits the ground.
			var visible_power := power * (1. - smoothstep(520., 599., _pier.at.y))
			_harbor.sky.set_shader_parameter("pier", Vector2(_pier.at.x, visible_power))
	for i in _lenses.size():
		_lenses[i] = _car.headlight_beam(i) if _car.visible else Vector4.ZERO
	if _car.visible:
		for i in _car.LIGHTS.size():
			if not _car.headlight_lit(i):
				continue
			var lamp: Vector2 = _car.headlight_at(i)
			light_map.pool(lamp - V(54, 0), V(243, 85), Field.LIME, .31)
			_sources.append(Vector4(lamp.x, lamp.y, .39, 163. * _car.scale.x))
	light_map.publish()
	# The paper picks up the same lamps as the hand. Keep a cool base
	# under moonlight so the red wax remains distinct at phone size.
	var post = _crowd.post
	if post.visible:
		var warm := _sample(post.position + V(0.,112.)).x
		var tint := Color(.80,.85,1.).lerp(Color(1.,.99,.85),warm)
		tint *= Color.WHITE.lerp(Color(.88,.89,.96),post.pitch)
		if post.paper_tint != tint:
			post.paper_tint = tint
			post.queue_redraw()
	for finish in _props:
		finish.set_shader_parameter("beam_a", _lenses[0])
		finish.set_shader_parameter("beam_b", _lenses[1])
	for i in _crowd.actors.size():
		var actor = _crowd.actors[i]
		if not actor.visible:
			continue
		var light := _sample(actor.position)
		light.w = _crowd.outdoors(actor)
		_illumination[i] = light
		var fill := _materials[i]
		fill.set_shader_parameter("source", light)
		fill.set_shader_parameter("arch", gate_power * open)
		fill.set_shader_parameter("stance", actor.position)
		fill.set_shader_parameter("sleeve", actor.rig.sleeve_span(actor.transform))
		fill.set_shader_parameter("tie", actor.rig.tie_span(actor.transform))
		fill.set_shader_parameter("cabin", 1. - light.w if _crowd.board > 0. else 0.)
		fill.set_shader_parameter("beam_a", _lenses[0])
		fill.set_shader_parameter("beam_b", _lenses[1])
	if _wet:
		_wet.reflect(clock, gate_power * open, _illumination)
		_wet.headlamps(_lenses[0], _lenses[1])
	_beams.queue_redraw()
	_spill.queue_redraw()
	_contacts.queue_redraw()
	_crowd.shadow.queue_redraw()
	queue_redraw()


func _sample(at: Vector2) -> Vector4:
	var sum := 0.
	var side := 0.
	var direct := 0.
	var bounce := 0.
	for lamp in _sources:
		var dx := lamp.x - at.x
		var d := V(dx, (lamp.y - at.y + 112.) * .54).length() / lamp.w
		var weight := lamp.z * (1. - smoothstep(.04, 1., d))
		if lamp.w == GATE_REACH and _hoist and _wharf.obstruction > 0.:
			# The suspended box shields a narrow part of the gate. The
			# guard on the raised lane still sees both sides of the arch.
			var occluded: float = 1. - smoothstep(59., 117., absf(at.x - _hoist.at.x))
			weight *= 1. - .54 * occluded * _wharf.obstruction * smoothstep(634., 676., at.y)
		sum += weight
		if lamp.w > 110.:
			side += weight * dx / sqrt(dx * dx + 106. * 106.)
			direct += weight
		bounce += weight * clampf((lamp.y - at.y + 315.) / 260., .23, 1.22)
	# Roll off overlapping lamps gradually. Hard saturation made a second
	# lamp impossible to see on a coat until the last wick went out.
	return Vector4(1. - exp(-1.61 * sum), side / maxf(direct, .015), 1. - exp(-1.48 * bounce), 1.)


func _draw() -> void:
	# Warm the stone directly behind the folded ivory paper. The dark
	# fingers stay readable on the shaded landing as the letter moves.
	if _crowd.post.visible:
		var paper = _crowd.post
		var amount: float = (.05 + .21 * paper.paper_tint.r) * (1. - paper.pitch)
		glow(_crowd.letter, 85., Color(1.,.47,.27,amount), .72)
	# Reflections on the painted paving travel with the moving sedan.
	if _car.visible:
		draw_set_transform_matrix(_car.transform)
		var rear := .095 if _car.disabled else .34
		glow(V(346., 4.), 114., Color(.97, .12, .07, rear), .24)
		glow(V(350., 8.), 77., Color(1., .28, .11, rear), .07)
		if _wet:
			g(
				Color(1., .12, .04, rear),
				Color(1., .04, .08, 0.),
				[342, 11, 448, 5, 463, 9, 351, 17],
				0
			)
		for i in _car.LIGHTS.size():
			if not _car.headlight_lit(i):
				continue
			var at: Vector2 = _car.transform.affine_inverse() * _car.headlight_at(i)
			draw_set_transform_matrix(_car.transform * Transform2D(0., at + V(0., 60.)))
			glow(V(-86., 0.), 166., Color(1., .64, .26, .25), .22)
			glow(V(-42., -2.), 110., Color(1., .75, .38, .21), .08)
			if _wet:
				var head := Color(1., .85, .47, .39)
				g(Color(head, 0.), head, [-205, 11, -47, 2, -16, 6, -111, 11], 0)
				g(Color(head, 0.), head, [-129, 18, -71, 9, -45, 9, -80, 14], 0)
		draw_set_transform(Vector2.ZERO)


func _draw_contacts() -> void:
	for i in _crowd.actors.size():
		var actor = _crowd.actors[i]
		if not actor.visible:
			continue
		var light := _illumination[i]
		var scale_xy: Vector2 = actor.scale
		var at: Vector2 = actor.position
		_contacts.glow(at, 54. * scale_xy.x, Color(.046, .031, .165, .48 * light.w), .205)
		for foot in 2:
			var sole: Vector2 = actor.rig.sole(foot) * scale_xy
			var up := maxf(0., -sole.y)
			var grounded := 1. - smoothstep(.1, 21., up)
			if grounded > .001:
				var point := at + V(sole.x, 1. + maxf(0., sole.y))
				var level := light.w
				var edge: float = _crowd.floor_limit(actor)
				if is_finite(edge):
					level = 1. - smoothstep(edge - 20., edge, point.x)
				var color := Color(.017, .009, .086, .96 * level * grounded)
				_contacts.glow(point, 25. * scale_xy.x, color, .19)


func _draw_beams() -> void:
	if not _car.visible:
		return
	_car.draw_beams(_beams)
	# A planted foot near the bumper blocks part of each beam. The shin's
	# shadow lies on the lit paving away from that lamp's floor point. It
	# widens and fades toward the knee, where the beam's upper edge ends.
	var ground: float = _car.position.y
	for actor in _crowd.actors:
		if not actor.visible:
			continue
		var scale_xy: Vector2 = actor.scale
		for foot in 2:
			var sole: Vector2 = actor.rig.sole(foot) * scale_xy
			var grounded := 1. - smoothstep(.1, 14., maxf(0., -sole.y))
			var point: Vector2 = actor.position + V(sole.x, maxf(0., sole.y))
			var depth := point.y - ground
			var band := smoothstep(-46., -32., depth) * (1. - smoothstep(22., 38., depth))
			if grounded * band <= .001:
				continue
			for lens in _lenses:
				if lens.z <= 0.:
					continue
				var size := absf(lens.w)
				var along := (point.x - lens.x) * signf(lens.w) / size
				var reach := 1. - clampf(along / 285., 0., 1.)
				var light := lens.z * smoothstep(-2., 10., along) * reach * sqrt(reach)
				var strength := light * grounded * band
				if strength <= .01:
					continue
				# The lamp's height over its floor point, and how much of the
				# leg stands below the beam's upper edge.
				var height := ground - lens.y
				var top := lens.y + size * (-6. + .234 * along)
				var lit := clampf(point.y - top, 0., minf(46. * scale_xy.y, .8 * height))
				# Foreshorten the bearing across the paving. A foot just
				# behind the lane still throws its shadow mostly sideways.
				var away := point - V(lens.x, ground)
				away.y *= .35
				var spread := height / (height - lit)
				var length := clampf(away.length() * (spread - 1.), 16., 130.)
				_umbra(point, away.normalized(), length, 3.6 * scale_xy.x, 3.6 * scale_xy.x * spread, .58 * strength)


# Soft-sided wedge of shadow from a foot. It is darkest at the sole and
# fades along its length; both long sides are feathered.
func _umbra(start: Vector2, toward: Vector2, length: float, near: float, far: float, opacity: float) -> void:
	var side := toward.orthogonal()
	var ink := Color(.03, .012, .095)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for step in 5:
		var t := step / 4.
		var centre := start + toward * length * t
		var half := lerpf(near, minf(far, 17.), t)
		var shade := Color(ink, opacity * pow(1. - t, 1.6))
		points.append_array([centre - side * half, centre, centre + side * half])
		colors.append_array([Color(ink, 0.), shade, Color(ink, 0.)])
		if step > 0:
			var a := (step - 1) * 3
			var b := step * 3
			for lane in 2:
				indices.append_array([a + lane, a + lane + 1, b + lane + 1, a + lane, b + lane + 1, b + lane])
	RenderingServer.canvas_item_add_triangle_array(_beams.get_canvas_item(), indices, points, colors)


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
		# Moonlight comes from the left. A warm source takes over as
		# the actor walks into its pool, preserving a continuous bearing.
		var key := smoothstep(.04, .91, light.x)
		var x := lerpf(.98, -light.y * 1.44, key)
		var y := minf(edge, .27 + .11 * light.x)
		var right := V(actor.scale.x * actor.rig.scale.x, 0.)
		var projected := Transform2D(right, V(-x, -y) * scale_y, at)
		var opacity := (.48 + .48 * light.x) * light.w
		var ink := Color(1., light.x, clampf((at.y - 500.) / 300., 0., 1.)) * opacity
		ink.a = 1.
		if actor == _crowd._watch and _crowd.staff.visible:
			# Keep the base registered to its own lane. When the pole
			# falls, project its full length along the paving.
			var staff = _crowd.staff
			var floor_at := V(0.,staff.floor_y)
			var plane := Transform2D(Vector2.RIGHT, V(-x,-y), floor_at)
			var tilt := Transform2D(staff.rotation,staff.position-floor_at)
			var shaft := plane*tilt
			canvas.draw_set_transform(Vector2.ZERO)
			canvas.draw_line(shaft.origin,shaft*V(0.,-194.),ink,3.5,true)
			canvas.draw_colored_polygon(PackedVector2Array([
				shaft*V(-7.,-196.),shaft*V(0.,-222.),
				shaft*V(7.,-196.),shaft*V(0.,-186.)
			]),ink)
		actor.rig.draw_shadow(canvas, projected, ink)
	canvas.draw_set_transform(Vector2.ZERO)
