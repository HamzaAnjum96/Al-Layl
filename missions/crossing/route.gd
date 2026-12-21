extends "res://src/runtime/stage.gd"
## A single protected route. Stage facts describe the world; the contract
## decides which ways of changing that world are wins.
const Field = preload("res://src/lighting/light_map.gd")
const Surface = preload("res://src/lighting/bounce_prop.gdshader")
var light_map := Field.new()
var _receivers: Array[ShaderMaterial] = []
@export var lock_time := 1.32
@export var right_jamb := 77.
@export var run_delay := .98

@onready var runner = $Courier
@onready var left = $West
@onready var right = $East
@onready var lamps := [left, right]
@onready var cast = $Shadows/Cast
@onready var pots := $Pots.get_children()
@onready var fx = $Effects

@onready var _penumbra: ShaderMaterial = $Shadows.material
var _secondary := 0.
var _throw := Vector2.ZERO

var _exposure := 0.
var _caught := false
var _safe := false
var _wound := -1.
var _flinch := 0.
var _step := 0
var _shelter := 0.
var _pick_up := false
var _gaze := 0.
var _spring_at := -10.
var reduced := false


const Wireless := preload("res://src/props/wireless.gd")
var receiver := Wireless.new()
var valance := preload("res://missions/crossing/art/valance.gd").new()
var fanous := preload("res://missions/crossing/art/fanous.gd").new()
var cover := preload("res://missions/crossing/art/brass_cover.gd").new()
@onready var pennant := preload("res://src/actors/pennant.gd").new()
var lens := preload("res://src/runtime/shore_focus.gd").new()


func _ready() -> void:
	lens.rooftop = true
	add_child(lens)
	receiver.fit(Vector2(74, 649), Wireless.Finish.BLUE, 56.)
	add_child(receiver)
	move_child(receiver, $West.get_index())
	# Behind the operators. The courier and every jar stay in front,
	# including when the standard falls across the beam.
	add_child(valance)
	move_child(valance, receiver.get_index())
	add_child(fanous)
	move_child(fanous, $West.get_index())
	add_child(pennant)
	move_child(pennant, $West.get_index())
	# The pennant's vertices are in stage space. Use the painted hems
	# for detail and let the moving watch beams grade the whole silk.
	pennant.material = ShaderMaterial.new()
	pennant.material.shader = Surface
	pennant.material.set_shader_parameter("size", Vector2(1600., 900.))
	_receivers.append(pennant.material)
	valance.material = pennant.material
	yard = Vector2(245., 434.)
	fx.light_map = light_map
	_receivers.append(runner.rig.material)
	for pot in pots:
		pot.projected = true
		pot.material = ShaderMaterial.new()
		pot.material.shader = left.Reflect
		_receivers.append(pot.material)
	add_child(cover)
	move_child(cover, $Shadows.get_index())
	cover.material = ShaderMaterial.new()
	cover.material.shader = Surface
	cover.material.set_shader_parameter("size", Vector2(23.,17.))
	_receivers.append(cover.material)
	cover.seat($Pots/CourtyardJar)
	for receiver in _receivers:
		receiver.set_shader_parameter("light_field", light_map.texture)
	for lamp in lamps:
		_receivers.append(lamp.post_light)
	$Rain.reflect_props(pots, light_map.texture)
	cast.draw.connect(_shadow)
	set_notify_transform(true)
	super()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		_clip()


func _clip() -> void:
	var plane: float = to_global($Arch.position + Vector2(right_jamb, 0.)).x
	runner.rig.material.set_shader_parameter("jamb", plane)
	var magnification := global_transform.y.length()
	var view := Vector3(global_position.x, global_position.y, 1. / magnification)
	for receiver in _receivers:
		receiver.set_shader_parameter("view", view)
	_penumbra.set_shader_parameter("magnification", magnification)
	_penumbra.set_shader_parameter(
		"floor_line", Vector2(to_global(runner.position).y, 1. / magnification)
	)


func start() -> void:
	super()
	fx.reset()
	_exposure = 0.
	_caught = false
	_safe = false
	_wound = -1.
	_flinch = 0.
	_step = 0
	_pick_up = false
	_gaze = 0.
	_spring_at = -10.
	runner.rig.respond(0.,0.,0.)
	runner.reset()
	runner.pose("look", .71)
	for pot in pots:
		pot.reset()
	cover.seat($Pots/CourtyardJar)
	_clip()
	_relight()


func present(drift: Vector2) -> void:
	# One update per displayed frame, independent of simulation substeps.
	light_map.clear()
	light_map.pool(fanous.pose.origin, Vector2(204.,283.), Field.FLAME, fanous.energy)
	light_map.pool($Arch.position - Vector2(0, 86), Vector2(222., 287.), Field.FLAME, .48)
	for lamp in lamps:
		lamp.strikes.reduced = reduced
		if lamp.broken:
			continue
		var color: Color = lamp.emission()
		light_map.pool(lamp.position, Vector2(179., 143.), color, .69)
		# A released yoke leaves a shrinking patch on its own masonry.
		# The operator falling instantly releases the courier below.
		var end: Vector2 = lamp.position + Vector2(lamp.aim, lamp.beam_length())
		light_map.cone(lamp.position, end, lamp.beam_width(), color)
	light_map.publish()
	super(drift)


func exposure_fraction() -> float:
	return _exposure


func sight(at: Vector2) -> String:
	if at.x >= $Arch.position.x + right_jamb:
		return ""
	if runner.hit(at):
		return "body"
	for lamp in lamps:
		var target: String = lamp.inspect(at - lamp.position)
		if not target.is_empty():
			return target
	return ""


# The closest active guard investigates the actual source, including
# a loose cover that landed closer to the opposite tower.
func _divert(at: Vector2) -> void:
	var listener
	var range_left: float = left.HEARING
	for lamp in lamps:
		var distance := absf(at.x - lamp.position.x)
		if not lamp.off and distance <= range_left:
			listener = lamp
			range_left = distance
	if listener:
		listener.distract(at)
		publish("diversion")
	_observe()


func shoot(at: Vector2) -> String:
	if sight(at) == "body":
		_wound = 0.
		return report(at, "body")
	if cover.hit(at):
		cover.dislodge(at)
		_divert(cover.position)
		return report(at, "metal")
	for pot in pots:
		if pot.strike(at) != "":
			if pot == $Pots/CourtyardJar and not cover.loose:
				cover.dislodge(at)
			_divert(pot.at)
			return report(at, "pot")
	var kind := super(at)
	if kind in ["lamp", "operator"]:
		# The surviving watchman returns his partner's signal once.
		if left.off: right.witness()
		if right.off: left.witness()
		_relight()
	else:
		if kind == "air" and (at.y > 626. or at.x < 160. or at.x > 1390.):
			kind = "stone"
		if _flinch <= 0. and not (left.locked or right.locked or _caught or _safe):
			_flinch = .42
	_observe()
	return kind


func _observe() -> void:
	var west: bool = left.off or runner.position.x > left.position.x + 234.
	var east: bool = right.off or runner.position.x > right.position.x + 234.
	publish("west.out", left.off)
	publish("east.out", right.off)
	publish("west.clear", west)
	publish("clear", west and east)
	publish("in.beam", left.locked or right.locked)
	publish("detected", _caught)
	publish("sheltered", _safe)
	# Even with the last round spent, the runner can still clear the bridge.
	pending = false


func advance(dt: float) -> void:
	super(dt)
	var t := clock + offset
	runner.begin_step(dt, t)
	for lamp in lamps:
		lamp.tick(dt, t, runner.position - Vector2(0, 102), _exposure)
	# The courier sights a live searchlight just ahead. After a release
	# the shoulders stay low a beat longer than the head.
	var attention := 0.
	for lamp in lamps:
		if not lamp.off:
			var distance: float = lamp.position.x - runner.position.x
			attention = maxf(attention, smoothstep(-24.,62.,distance) * (1. - smoothstep(86.,186.,distance)))
	_gaze = lerpf(_gaze,attention,1. - exp(-dt * 12.))
	var pinned: bool = left.locked or right.locked
	if runner.action == "duck" and not pinned and not _caught and _wound < 0.:
		_spring_at = clock
	var release := clock - _spring_at
	var spring := smoothstep(0.,.22,release) * (1. - smoothstep(.22,.72,release))
	var start_phase := clock / maxf(.001, run_delay)
	runner.rig.respond(_gaze,smoothstep(.65,1.,start_phase),spring,start_phase)
	if _wound >= 0.:
		_wound += dt
		runner.pose("down", _wound * 1.74)
	elif _safe:
		if runner.visible:
			_run_through_arch()
	elif _caught:
		runner.pose("duck", 1.)
	elif left.locked or right.locked:
		# Taking cover supersedes the startle. Don't replay it on release.
		_flinch = 0.
		_exposure = minf(1., _exposure + dt / maxf(.1, lock_time))
		_caught = _exposure >= 1.
		runner.speed = 0.
		runner.pose("duck", minf(1., _exposure * 2.5))
		$Rain.track_palm(runner, t)
	else:
		_exposure = move_toward(_exposure, 0., dt * 2.7)
		if _flinch > 0.:
			_flinch -= dt
			runner.speed = 0.
			runner.pose("startle", 1. - _flinch / .42)
		elif clock < run_delay:
			runner.pose("look", .74 + .16 * sin(4. * t))
		else:
			_run_through_arch()
	_relight()
	_observe()
	fx.update_scene(dt, t)


func _run_through_arch() -> void:
	var clear: bool = right.off and (left.off or runner.position.x > left.position.x + 235.)
	var pace: float = runner.sprint * (1.32 if clear else 1.)
	if not _pick_up:
		_pick_up = true
		cue.emit("cloth", runner.position)
	# Reach the refuge at full stride. Braking at the threshold and
	# restarting behind it made the courier hitch while still in view.
	var end := Vector2($Arch.position.x + right_jamb + 197. * runner.scale.x, runner.spawn.y)
	var beyond: bool = runner.advance(end, pace, "run")
	# Record the heel on the simulation tick. A slow display can skip
	# the whole contact interval or present a paused pose repeatedly.
	$Rain.track_footfall(runner, clock + offset)
	if not _safe and runner.position.x >= $Arch.position.x:
		_safe = true
		cue.emit("cloth", runner.position)
	var step := floori(runner.stride * 2.)
	if step != _step and runner.position.x < $Arch.position.x + right_jamb:
		_step = step
		cue.emit("step", runner.position)
	if beyond:
		# Keep walking behind the clipped edge until the scarf clears too.
		runner.hide()


func idle(dt: float, t: float) -> void:
	for lamp in lamps:
		lamp.idle(t)
	runner.begin_step(dt, t)
	runner.pose("look", .74 + .16 * sin(4. * t))
	_relight()
	fx.update_scene(dt, t)


func aftermath(dt: float, t: float) -> void:
	cover.simulate(dt, t)
	fanous.simulate(dt, t)
	fx.update_scene(dt, t)
	for lamp in lamps:
		if lamp.off:
			lamp.tick(dt, t, runner.position, _exposure)
		elif not lamp.locked:
			lamp.idle(t)
	_relight()


func _glaze() -> void:
	for pot in pots:
		var center: Vector2 = pot.position - Vector2(0., 34.)
		# Select the closest axis even before the leading edge reaches
		# the clay. Sampling only at the centre would pop a bright rim.
		var lamp = left if left.axis_gap(center) < right.axis_gap(center) else right
		var origin: Vector2 = pot.transform.affine_inverse() * lamp.position
		var axis: float = pot.transform.x.length() * (-1. if pot.transform.x.x < 0. else 1.)
		lamp.illuminate(pot, origin, axis)


# Compress the towers' vertical separation into the depth of the roof.
# Keep the horizontal run continuous directly under a hinge. At grazing
# angles it approaches the span of the lit stone instead of growing forever.
static func _roof_throw(foot: Vector2, hinge: Vector2) -> Vector2:
	var ray := foot - hinge
	var rake := Vector2(ray.x, ray.y * .087).normalized()
	return Vector2(2.24 * rake.x, .152)


func _relight() -> void:
	_glaze()
	var at: Vector2 = runner.position
	var center := at - Vector2(0, 102)
	_shelter = smoothstep($Arch.position.x - 140., $Arch.position.x + 53., at.x)
	# Light comes from each fixed hinge, not from the travelling spot.
	# A skirt or raised knee can cross the edge before the shoulder does.
	var beam := 0.
	var side := 0.
	_secondary = 0.
	_throw = Vector2.ZERO
	for lamp in lamps:
		var direct: float = lamp.reach(center)
		var spread: float = .44 * direct + .56 * lamp.reach(at - Vector2(0., 28.))
		var offset_x: float = lamp.position.x - at.x
		if spread > _secondary:
			_secondary = spread
			_throw = _roof_throw(at, lamp.position)
		if direct > beam:
			beam = direct
			side = clampf(offset_x * .012, -1., 1.)
	# At the doorway the low raking light throws the shadow back along
	# the stone. The courier disappears behind the same jamb as the art.
	var threshold: float = at.x - $Arch.position.x
	var door := smoothstep(-265., -61., threshold) * (1. - smoothstep(-41., right_jamb, threshold))
	if door > 0.:
		_throw = _throw.lerp(Vector2(-1.28, .094), door / (door + _secondary))
		_secondary = maxf(door, _secondary)
	_penumbra.set_shader_parameter("spill", _secondary)
	_penumbra.set_shader_parameter("moon", 1. - smoothstep(-205., -61., threshold))
	var arm: Vector4 = runner.rig.sleeve_span(runner.transform)
	runner.rig.material.set_shader_parameter("forearm", arm)
	$Rain._image.set_shader_parameter("forearm", arm)
	var bag: Transform2D = runner.transform * runner.rig.dispatch.case
	var middle := bag * Vector2(-10.,16.)
	var shade := Vector4(middle.x, middle.y, bag.x.x, bag.x.y)
	runner.rig.material.set_shader_parameter("satchel", shade)
	$Rain._image.set_shader_parameter("satchel", shade)
	runner.rig.material.set_shader_parameter("sole", at.y)
	runner.rig.material.set_shader_parameter("incidence", beam)
	runner.rig.material.set_shader_parameter("beam_side", side)
	# Exposure is a gameplay timer and can outlast a broken lamp.
	var alert: float = maxf(
		left._alert * left.reach(center), right._alert * right.reach(center)
	)
	runner.rig.material.set_shader_parameter("alert", alert)
	runner.rig.material.set_shader_parameter("arch", _shelter)
	cast.queue_redraw()


func _shadow() -> void:
	if not runner.visible:
		return
	var point: Vector2 = runner.position
	var height: float = runner.scale.y
	# Both projections share the feet. The primaries cannot swivel into
	# one another or reverse direction as the beam passes over a runner.
	var lunar_angle := clampf((point.x - 695.) * .002, -1.13, 1.13)
	var projection := Transform2D(
		Vector2.RIGHT * runner.scale.x, Vector2(-lunar_angle, -.145) * height, point
	)
	runner.rig.draw_shadow(cast, projection, Color.RED)
	if _secondary > .001:
		projection.y = -_throw * height
		runner.rig.draw_shadow(cast, projection, Color.GREEN)
	for i in 2:
		var foot: Vector2 = runner.rig.sole(i)
		var contact := (1. - smoothstep(0., 22., -foot.y)) * (1. - _shelter)
		if contact <= .001:
			continue
		cast.draw_set_transform(
			point + Vector2(foot.x * height, 0.), 0., Vector2(height, height * .13)
		)
		cast.draw_circle(Vector2.ZERO, 15., Color(0., 0., contact, 1.), true, -1., true)
	cast.draw_set_transform(Vector2.ZERO)


func burst(at: Vector2, kind: String) -> void:
	if kind in ["metal", "lamp"]:
		for lamp in lamps:
			if lamp.scatter(at - lamp.position, kind):
				return
	fx.burst(at, kind)
