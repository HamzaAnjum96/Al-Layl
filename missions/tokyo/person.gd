extends "res://src/ink.gd"
## One retained paper-cut puppet. Hit tests, the depth plate, wet reflections
## and drawing use the same triangles after articulation and cloth motion.
signal prop_contact(kind: String, at: Vector2)
const Breeze = preload("res://src/air/breeze.gd")
const Cel := preload("res://missions/tokyo/cast_ink.gd")
const Wet := preload("res://missions/tokyo/cast.gdshader")
const Route := preload("res://missions/tokyo/itinerary.gd")
const HEIGHT := [96., 97., 94., 96., 98., 93., 97., 89., 89., 89., 89., 116., 110., 117., 113.]
const HEEL_TIME := .23
const PINCH := Vector2(-1.7, -8.3)
const SHOW_SEAL := 1.09
var style := 0
var mirror := Node2D.new()
var posed := PackedVector2Array()
var indices := PackedInt32Array()
var case_at := Vector2.ZERO
var ground_steps := PackedVector4Array()
var hide_left := -9999.
var hide_right := 9999.
var hide_below := 9999.
var _cel: Cel
var _body_shadow := PackedInt32Array()
var _canopy_shadow := PackedInt32Array()
var _bones: Array[Transform2D] = []
var _heel_time := PackedFloat64Array([-INF, -INF])
var _cycle := Vector2i(-1, -1)
var interrupted_at := INF
var spill_age := -INF
var rung_age := INF
var _flinch_at := -INF
var _flinch := Vector2.ZERO
var _noodle := 0.
var _scarf_lift := 0.
var _utensil_broken := INF
var _lifted := false
var _mic_hit := false
var _mic_contact := INF
var _pour := 0.
var _hold: Array[Transform2D] = []
var _release := INF
var _momentum := 0.
var _speed := 0.
var _spin := 4.7
var _holes := PackedVector2Array()
# Store the local lever and the time of each dent. A second impulse
# rides the residual swing rather than resetting the wrist to rest.
var _knocks := PackedVector4Array()
var _tug := Vector4.ZERO
var _turn := -INF
var _visit := -INF
var _bow := 0.
var _check := 0.
var _settle := 0.
var _previous: Array[Transform2D] = []
var _facing := 0.
var _rest := 0.
var _released := Transform2D.IDENTITY
var _floor := 0.
var _sign := 1.
var weather_time := 0.
var calm := false
var _clock := 0.
var _feet := Vector2.ZERO
var _size := 1.
var _gesture := 0.
var _wind := 0.
var _bound := Rect2()
var _light := Color.WHITE
var _covered := 0.
# Only the bottom of a seated jacket is bound to the pelvis. Keep the
# shoulder and collar rigid, including the scarf fastening and sleeve roots.
var _lap_points := PackedInt32Array()
var _lap_weights := PackedFloat32Array()


func configure(id: int) -> void:
	style = id
	_cel = Cel.new(id)
	_lap_points.clear()
	_lap_weights.clear()
	if _seated():
		var coat := _cel.source[Cel.COAT]
		for i in coat.size():
			if coat[i].y > -23.:
				_lap_points.append(i)
				_lap_weights.append(smoothstep(-23., 12., coat[i].y))
	indices = _cel.indices
	if id >= Cel.LADY:
		_body_shadow = indices.slice(0, _cel.first_prop) + indices.slice(_cel.last_prop)
		_canopy_shadow = indices.slice(_cel.first_prop, _cel.last_prop)
	_size = HEIGHT[id] / (146. if not _seated() else 117.)
	_bones.resize(Cel.COUNT)
	_bones.fill(Transform2D.IDENTITY)
	for layer in [self, mirror]:
		var mat := ShaderMaterial.new()
		mat.shader = Wet
		mat.set_shader_parameter("mirror", layer == mirror)
		mat.set_shader_parameter("enamel", id == Cel.COURIER)
		layer.material = mat
	mirror.draw.connect(_render.bind(mirror))
	ground_steps.resize(2)
	reset()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(mirror) and not mirror.get_parent():
		mirror.free()


func reset() -> void:
	_release = INF
	_hold.clear()
	interrupted_at = INF
	spill_age = -INF
	rung_age = INF
	_flinch_at = -INF
	_flinch = Vector2.ZERO
	_noodle = 0.
	_utensil_broken = INF
	_lifted = false
	_mic_hit = false
	_mic_contact = INF
	_holes.clear()
	_spin = 4.7
	if style >= Cel.LADY or style == Cel.COURIER:
		for layer in [self, mirror]:
			layer.material.set_shader_parameter("punctures", 0)
	_knocks.clear()
	_tug = Vector4.ZERO
	_turn = -INF
	_visit = -INF
	_previous.clear()
	_facing = 0.
	_heel_time.fill(-INF)
	_cycle = Vector2i(-1, -1)
	ground_steps.fill(Vector4(0., 0., 1., 0.))


func center() -> Vector2:
	return _bones[Cel.COAT] * V(1, -17)


func lapel() -> Vector2:
	return _bones[Cel.COAT] * V(7, -23)


func umbrella() -> Transform2D:
	return _bones[Cel.PROP]


func _seated() -> bool:
	return style >= Cel.GUEST and style <= Cel.PILOT


func detach(t: float) -> void:
	if style == Cel.SINGER:
		drop_mic(t, false)
	if _release == INF and (style == Cel.COURIER or style >= Cel.LADY):
		_release = t
		_released = _bones[Cel.PROP]
		_hold = _bones.duplicate()
		for slot in Cel.COUNT:
			_hold[slot].origin -= _feet
		_lifted = style == Cel.COURIER
		_momentum = _speed
		_floor = _feet.y
		_sign = signf(_bones[Cel.COAT].x.x)


func drop_mic(t: float, direct: bool) -> void:
	if style != Cel.SINGER or _release < INF:
		return
	_release = t
	_mic_hit = direct
	_released = _bones[Cel.UTENSIL]
	_floor = _feet.y
	_sign = _facing
	# Solve the floor crossing once. Do not follow the singer into cover.
	var up := 64. if direct else 6.
	var height := maxf(.1, _floor - _released.origin.y - 3.5)
	_mic_contact = (up + sqrt(up * up + 1680. * height)) / 840.
	_lifted = true


func _microphone() -> void:
	if _release == INF:
		var grasp := _bones[Cel.BACK_SLEEVE] * V(0, 35)
		var mouth := _bones[Cel.PROFILE] * V(9, -5)
		# Point the grille at the singer. Roll it down at the end of a phrase.
		var tilt := (mouth - grasp).angle() + PI * .5
		var song := _song()
		var strength := song.y * (1. - _gesture) * (1. - _rest)
		var angle := lerp_angle(-.24 * _facing, tilt, .81 * strength)
		_bones[Cel.UTENSIL] = Transform2D(angle, grasp).scaled_local(V(_size, _size))
		return
	var age := maxf(0., _clock - _release)
	var air := minf(age, _mic_contact)
	var roll := smoothstep(_mic_contact, _mic_contact + .43, age)
	var bounce := clampf((age - _mic_contact) / .24, 0., 1.)
	var kick := 96. if _mic_hit else 37.
	var up := 64. if _mic_hit else 6.
	var p := _released.origin + V(_sign * (air * kick + roll * 10.), (420. * air - up) * air)
	p.y -= 6. * sin(PI * bounce)
	var target := _sign * (TAU + PI * .5) if _mic_hit else -_sign * PI * .5
	var spin := lerpf(_released.get_rotation(), target, air / _mic_contact)
	spin += .26 * _sign * sin(PI * bounce)
	p.y = minf(p.y, _floor - _size * (5. + 14. * absf(cos(spin))))
	_bones[Cel.UTENSIL] = Transform2D(spin, p).scaled_local(V(_size, _size))
	if _lifted and age >= _mic_contact:
		_lifted = false
		prop_contact.emit("metal", p)


# Breath, two sung notes, a sustained note and a rest. Lead with the
# sternum, then open the free hand on the sustained note.
func _song() -> Vector2:
	var beat := fposmod(_clock + .48, 5.4)
	var note := smoothstep(.21, .8, beat) - smoothstep(1.62, 2.11, beat)
	var high := smoothstep(1.91, 2.65, beat) - smoothstep(3.86, 4.91, beat)
	return V(high, maxf(note, high))


func puncture(at: Vector2, t: float) -> void:
	if style < Cel.LADY or _holes.size() >= 5:
		return
	var local := _bones[Cel.PROP].affine_inverse() * at
	_holes.append(local)
	# A second hit can tear another hole, but it never restarts the spin.
	if _release == INF:
		_spin = 4.2 + minf(absf(local.x) * .034, 1.6)
		detach(t)
	var cuts := _holes.duplicate()
	cuts.resize(5)
	for layer in [self, mirror]:
		layer.material.set_shader_parameter("tears", cuts)
		layer.material.set_shader_parameter("punctures", _holes.size())


func break_utensil() -> void:
	_utensil_broken = _clock


func dislodge_ladle(at: Vector2) -> void:
	if style != Cel.CHEF or is_finite(_release):
		return
	_release = _clock
	_released = _bones[Cel.UTENSIL]
	# Catching the bowl and catching the handle give opposite spins.
	var point := _released.affine_inverse() * at
	_spin = -10. if point.y > 11. else 8.
	_momentum = 52. if _released.origin.x < _feet.x else -55.
	_pour = 0.


func dent(at: Vector2, t: float) -> void:
	if style != Cel.COURIER or _holes.size() >= 5:
		return
	var local := _bones[Cel.PROP].affine_inverse() * at
	_holes.append(local)
	var lever := clampf(local.x / 21., -1., 1.)
	var strength := .4 + .6 * smoothstep(-18., 11., local.y)
	_knocks.append(Vector4(t, lever, strength, float(t - _release >= .53)))
	var dents := _holes.duplicate()
	dents.resize(5)
	for layer in [self, mirror]:
		layer.material.set_shader_parameter("tears", dents)
		layer.material.set_shader_parameter("punctures", _holes.size())
	queue_redraw()


func _case_recoil() -> Vector4:
	var pull := Vector4.ZERO
	for strike in _knocks:
		var age := _clock - strike.x
		if age < 0. or age >= .94:
			continue
		var torque := strike.y * strike.z
		var weight := sin(PI * smoothstep(.0, .34, age))
		var check := sin(PI * smoothstep(.075, .49, age))
		# A corner rises first, then he pulls the handle to his chest.
		# The shoulder catches up after the elbow and rocks back.
		pull.x += (15. * torque - 4.) * weight
		pull.y -= (8. + 10. * strike.z) * weight - 3. * check
		pull.z -= (1.12 * torque + .11) * sin(17. * age) * exp(-4.9 * age) * (1. - smoothstep(.67, .94, age))
		pull.w += (.08 * torque - .139) * check
	return pull


func pick(at: Vector2) -> String:
	if at.x < hide_left or at.x > hide_right or at.y > hide_below or not _bound.has_point(at):
		return ""
	var prop := ""
	var canopy := Vector2.ZERO
	var through := false
	if style >= Cel.LADY:
		canopy = _bones[Cel.PROP].affine_inverse() * at
		# Local frayed cuts, shared with the shader even as the ribs tumble.
		for tear in _holes:
			var offset := canopy - tear
			var cut := absf(offset.x) * .68 + absf(offset.y + .35 * offset.x) * 1.28
			if cut < 6.:
				cut += .71 * sin(offset.x * 2.4 + offset.y * .94)
				cut += .56 * sin(offset.y * 2.3 - offset.x)
			if cut < 3.75:
				through = true
				break
	for j in range(indices.size() - 3, -1, -3):
		if Geometry2D.point_is_inside_triangle(
			at, posed[indices[j]], posed[indices[j + 1]], posed[indices[j + 2]]
		):
			if indices[j] >= _cel.table_vertex and indices[j] < _cel.table_end:
				if _utensil_broken < INF:
					continue
				if style in [Cel.GUEST, Cel.PILOT]:
					return "wood"
				return "ceramic" if style == Cel.CLERK else "metal"
			if j < _cel.first_prop or j >= _cel.last_prop:
				return "body"
			if style == Cel.COURIER:
				return "metal"
			if through:
				continue
			if style == Cel.LADY and canopy.y < -36.:
				return "canopy"
			prop = "cloth"
	return prop


func _render(layer: Node2D) -> void:
	if not posed.is_empty():
		if _noodle > .45:
			_draw_bite(layer)
		RenderingServer.canvas_item_add_triangle_array(
			layer.get_canvas_item(), indices, posed, _cel.paint, _cel.finish
		)


# Leave a short curled strand trailing the tips on the way up only. Draw it
# on the wet plate too. Keeping it behind the mesh lets the chin mask it.
func _draw_bite(layer: Node2D) -> void:
	var pinch := _bones[Cel.UTENSIL].origin
	var drift := sin(_clock * 7.7 + style) * .94
	var bounce := Color(_light, 1.).lerp(Color.WHITE, .13)
	for strand in 2:
		var curl := PackedVector2Array()
		var length := _noodle * (1. if strand == 0 else .74)
		for i in 12:
			var t := i / 11.
			var y := length * t
			var wave := sin(.74 * y + 2.1 * strand + .67 * drift)
			var x := .78 * wave + t * (drift * 1.9 + 2.1 * strand)
			curl.append(pinch + V(x, y))
		layer.draw_polyline(curl, Color("8e331d") * bounce, 1.45, true)
		layer.draw_polyline(curl, Color("fff1a7") * bounce, .76, true)


# Leave the steam upright as the cup rolls. The strongest curl trails
# the hand slightly, fading into the lamp above the service hatch.
func _tea_steam() -> void:
	var cup := _bones[Cel.UTENSIL]
	var top := cup * V(1., -10.)
	var fade := .34 * smoothstep(.18, 1.1, _light.r)
	var a := top
	for i in range(1, 12):
		var u := i / 11.
		var drift := sin(7.8 * u - 3.7 * _clock)
		# The vapour clears the profile as the cup comes up.
		var close := 1. - smoothstep(14., 28., top.distance_to(_bones[Cel.PROFILE].origin))
		drift += close * (1.2 + 2.6 * u) * _facing
		var b := top + V((1.4 + 2.5 * drift) * u, -20. * u)
		draw_line(a, b, Color(.99, .91, .74, fade * (1. - u)), 1.45 + .65 * u, true)
		a = b


func _fold(slot: int, point: Vector2) -> Vector2:
	if style == Cel.PILOT and slot == Cel.SILK:
		return point
	if style == Cel.GUEST and slot == Cel.SILK:
		# Two loose ends trail the moving shoulder. The knot stays on
		# the jacket, including when the head tucks under the sleeve.
		var loose := smoothstep(-17., -37., point.x)
		var wind := sin(3.1 * _clock + point.x * .18)
		# A travelling crease follows the collar jerk. Base its delay
		# on the cut of the cloth, so both ends settle independently.
		var trail := clampf((-point.x - 16.) / 44., 0., 1.)
		var lag := _clock - interrupted_at - trail * .17
		var wave := smoothstep(.13, .39, lag) - smoothstep(.39, .76, lag)
		var settle := smoothstep(.42, .81, lag) - smoothstep(.81, 1.21, lag)
		point.y += trail * (4.4 * settle - 9.1 * wave)
		point.x += trail * (5. * wave - 2. * settle)
		point.x -= loose * (2.6 * wind + 5.8 * _scarf_lift)
		point.y -= loose * (2.1 * wind + 12. * _scarf_lift)
		return point
	if slot == Cel.SILK:
		var u := clampf(-point.x / 77., 0., 1.)
		var wave := _clock * 4.5 - 8.5 * u
		# The trailing edge picks up the gust a fraction later than the
		# leading one. Keep both edges coincident at the knot.
		wave -= point.y * .034
		# A fold travels from the knot, with a longer delay at the tip.
		# Both ends flutter past the shoulder as the courier bows.
		if style == Cel.COURIER and _gesture > 0.:
			var age := _clock - _visit - .33 * u
			var pull := smoothstep(.2, .56, age) - smoothstep(.56, 1.15, age)
			var release := smoothstep(1., 1.38, age) - smoothstep(1.38, 1.97, age)
			point.y -= u * _gesture * (11. * pull + 14. * release)
			point.x -= u * _gesture * (6. * pull + 9. * release)
		point.y += u * (sin(wave) * (5.6 + _wind) + sin(1.64 * wave) * 1.94 - _wind * 4.)
		point.x -= u * u * (_wind * 4. + 2.5 * sin(wave - 1.8))
		point.y = lerpf(point.y, point.y * .25 + 9. * u, _rest)
		point.x *= 1. - .35 * _rest
	elif point.y > 3.:
		var u := smoothstep(3., 53., point.y) * smoothstep(16., -35., point.x)
		var roll := sin(point.x * .092 - point.y * .166 + _clock * 5.9)
		point.x -= u * (roll * 2.2 + _wind * 5.3)
		point.y += u * (roll * 3.2 - _wind * 6.2)
	return point


func _mesh() -> void:
	posed.clear()
	for slot in Cel.COUNT:
		var mesh := _cel.source[slot]
		if mesh.is_empty():
			continue
		if slot == Cel.SILK or slot == Cel.TAILS:
			for v in mesh:
				posed.append(_bones[slot] * _fold(slot, v))
		else:
			var start := posed.size()
			posed.append_array(_bones[slot] * mesh)
			if slot == Cel.COAT and not _lap_points.is_empty():
				# Bend the same vertices used by shots, wet echoes and shadows.
				var hip := _bones[Cel.TAILS]
				for i in _lap_points.size():
					var v := _lap_points[i]
					posed[start + v] = posed[start + v].lerp(hip * mesh[v], _lap_weights[i])
	_bound = Rect2(_feet - Vector2(98, 165), Vector2(202, 189))
	if style == Cel.SINGER and _release < INF:
		_bound = _bound.merge(Rect2(_bones[Cel.UTENSIL].origin - V(16, 16), V(32, 32)))
	elif _release < INF:
		_bound = _bound.merge(Rect2(_bones[Cel.PROP].origin - Vector2(100, 100), Vector2(200, 200)))
	var curb := minf(hide_below, _feet.y) if _rest > .1 else hide_below
	if _bound.position.x < hide_left or _bound.end.x > hide_right or _bound.end.y > curb:
		for i in posed.size():
			var v := posed[i]
			posed[i] = Vector2(clampf(v.x, hide_left, hide_right), minf(v.y, curb))
	for layer in [self, mirror]:
		if not is_instance_valid(layer) or not layer.is_inside_tree():
			continue
		# Mirror about each lane's actual foot line. Keeping this transform
		# on the node lets the renderer cull against the narrow wet strip.
		if layer == mirror:
			layer.transform = Transform2D(Vector2.RIGHT, Vector2.UP, V(0., 2. * _feet.y))
		layer.material.set_shader_parameter("lamps", _light)
		layer.material.set_shader_parameter("clock", _clock)
		layer.material.set_shader_parameter("pavement", _feet.y)
		if style <= Cel.PILOT:
			var elbow := _bones[Cel.SLEEVE].origin
			var wrist := _bones[Cel.GLOVE].origin
			layer.material.set_shader_parameter("sleeve", Vector4(elbow.x, elbow.y, wrist.x, wrist.y))
		if _seated():
			var neck := _bones[Cel.PROFILE] * V(0., -9.)
			var elbow := _bones[Cel.SLEEVE].origin
			layer.material.set_shader_parameter("huddle", Vector4(neck.x, neck.y, elbow.x, elbow.y))
			# Trace the silhouette of the hand or visor across the profile.
			if style in [Cel.PILOT, Cel.GUEST]:
				var cap := style == Cel.PILOT
				var guard := _bones[Cel.SILK if cap else Cel.SHIELD]
				var a := guard * V(-5., -13.) if cap else guard.origin
				var b := guard * (V(23., -14.) if cap else V(1., -12.))
				layer.material.set_shader_parameter("guard", Vector4(a.x, a.y, b.x, b.y))
		if style >= Cel.LADY:
			# Trace the canopy shade to the rim of the posed umbrella.
			var near := _bones[Cel.PROP] * V(-59, -43)
			var far := _bones[Cel.PROP] * V(59, -43)
			layer.material.set_shader_parameter("canopy", Vector4(near.x, near.y, far.x, far.y))
		layer.queue_redraw()


func _bend(a: Vector2, b: Vector2, side: float, length: float, softness := 12.) -> Vector2:
	var span := b - a
	# A soft extension keeps the joint from snapping dead straight.
	var flex := length * length - .25 * span.length_squared()
	var rise := sqrt(2. + .5 * (flex + sqrt(flex * flex + softness * softness)))
	return a.lerp(b, .5) + span.orthogonal().normalized() * rise * side


func _limb(slot: int, a: Vector2, b: Vector2, length: float, root: Transform2D) -> void:
	var axis := (b - a) / length
	_bones[slot] = root * Transform2D(axis.orthogonal().normalized(), axis, a)


func _plant(leg: int, cycle: int, ankle: Vector2, pace: float) -> void:
	var hit := ground_steps[leg]
	if cycle != _cycle[leg]:
		if _cycle[leg] >= 0 and pace > .09:
			_heel_time[leg] = _clock
			hit = Vector4(ankle.x, _feet.y, 0., pace)
		_cycle[leg] = cycle
	hit.z = clampf((_clock - _heel_time[leg]) / HEEL_TIME, 0., 1.)
	if hit.z >= 1.:
		hit.w = 0.
	ground_steps[leg] = hit


# Heel-strike location for a room exit. The local cycle length increases
# linearly from first to cruise, giving a quadratic contact distance.
func _step_anchor(cycle: float, first: float, cruise: float) -> float:
	if cycle < 0.:
		return (cycle + .25) * first
	if cycle >= 2.:
		return first + cruise * (cycle - .75)
	return first * (cycle + .25) + .25 * (cruise - first) * cycle * (cycle + .5)


func _incline() -> Vector2:
	return Route.incline(_feet) if style == Cel.COURIER else Vector2.RIGHT


# Three fixed seats. Draw in the direction of the bowl, mirroring the
# workman's whole rig. The footrail and pavement never follow the torso.
func _sit(root: Transform2D, bow: float, fall: float) -> void:
	var office := style == Cel.CLERK
	var worker := style == Cel.PILOT
	for leg in 2:
		var slot := 3 * leg
		var near := leg == 1
		# Foreshorten the thigh facing into the shop. Each outside
		# guest hooks a heel on the hoop and balances on the other foot.
		# The clerk leans right to drink, braced on his left shoe.
		var hip := V(-8. if near else 8., -54.)
		var knee: Vector2
		var shoe: Vector2
		if office:
			knee = V(-17., -48.) if near else V(20., -52.)
			shoe = V(-23., -5.) if near else V(9., -30.)
		elif worker:
			# Keep daylight between the outward boot and the folded leg.
			knee = V(7., -48.) if near else V(32., -53.)
			shoe = V(-10., -5.) if near else V(12., -30.)
		else:
			knee = V(9., -49.) if near else V(31., -53.)
			shoe = V(-12., -30.) if near else V(30., -5.)
		# A local response to a ringing footrest. Pull up, hesitate,
		# lower the heel back onto the hoop. The hip and planted leg
		# never leave their marks and the ongoing cover pose continues.
		var kick := 0.
		if shoe.y == -30. and rung_age < .56:
			kick = (smoothstep(.055, .19, rung_age) - smoothstep(.24, .56, rung_age)) * (1. - fall)
			shoe += V(-6., -7.) * kick
			knee += V(1., -2.) * kick
		knee += V(1.6 if near else -1.2, -.8) * bow
		_limb(slot, hip, knee, 36., root)
		_limb(slot + 1, knee, shoe, 32., root)
		var boot := root * Transform2D(.24 * kick, shoe)
		boot.x *= (-.74 if near else .67) if office else (.96 if worker else .89)
		_bones[slot + 2] = boot


# The elbow is posed in the plane of the bar. Preserve its side of the
# arm while the shoulder leans through the wrist arc. A straight two-bone
# solve can swap sides here, especially with the hand behind the head.
func _counter_arm(slot: int, root: Transform2D, shoulder: Vector2,
		elbow: Vector2, hand: Vector2) -> void:
	for i in 2:
		var anchor := shoulder if i == 0 else hand
		var span: Vector2 = elbow - anchor
		var length := span.length()
		var target := clampf(length, 19., 32.)
		elbow += span * (.82 * (target - length) / maxf(.1, length))
	_limb(slot, shoulder, elbow, 30., root)
	_limb(slot + 1, elbow, hand, 30., root)


# This is additive, never a new alarm. The side facing a nearby strike
# folds inward first. Never turn a direct hit into another flinch.
func brace_at(point: Vector2, when: float) -> void:
	if when - _flinch_at < .49 or when - interrupted_at < .53:
		return
	var delta := _feet - V(0., 60.) - point
	var strength := 1. - smoothstep(38., 252., delta.length())
	if strength <= 0.:
		return
	_flinch_at = when + .037 + .015 * (style - Cel.GUEST)
	_flinch = V(clampf(delta.x / 60., -1., 1.) * _facing, 1.) * strength


func _counter(root: Transform2D, alarm: float, fall: float, recoil: float) -> void:
	var office := style == Cel.CLERK
	var worker := style == Cel.PILOT
	var scarf := style == Cel.GUEST
	var phase := _clock * (1.84 + .19 * (style % 3)) + style * 2.6
	var breath := sin(phase) * (1. - fall)
	var cover := smoothstep(.02, .91, alarm)
	var brace := smoothstep(.09, .72, alarm)
	var bow := lerpf(cover, 1., fall)
	var startle := sin(PI * smoothstep(0., .46, alarm)) * (1. - fall)
	# Slow to a halt before the individual reaction delay expires.
	var age := maxf(0., _clock - interrupted_at)
	var motion := minf(age, .09)
	var table_time := _clock - age + motion * (1. - motion / .18)
	# At street scale a bite and a sip both read as "hand to mouth".
	# Give each prop a separate beat. During the sip the scarf is
	# stirring and the capped worker is resting his sticks on the rim.
	var offset := 0. if office else (4.92 if worker else 2.54)
	var beat := fposmod(table_time - offset, 8.2)
	var eat := smoothstep(.54, 1.46, beat) - smoothstep(2., 3.03, beat)
	var sip := smoothstep(.78, 1.82, beat) - smoothstep(2.62, 3.74, beat)
	var meal := sip * (1. - smoothstep(.01, .43, alarm)) if office else eat * (1. - brace)
	meal *= 1. - fall
	# One small breath to cool the noodles. She delays the last
	# part of the lift, he bows to meet it. Freeze on an interruption.
	var cool := smoothstep(.84, 1.17, beat) - smoothstep(1.17, 1.54, beat)
	cool *= (1. - brace) * (1. - fall) if not office else 0.
	var tilt := smoothstep(1.7, 2.15, beat) - smoothstep(2.42, 2.85, beat)
	var glance := smoothstep(3.68, 4.25, beat) - smoothstep(4.68, 5.31, beat)
	glance *= (1. - cover) * (1. - fall)
	# Give each empty hand something to do in the gap between bites.
	# Sample the held meal clock even on the way into cover. Rewinding
	# the gesture on an alarm would snap fingers away from the collar.
	var idle_hand := smoothstep(4.55, 5.23, beat) - smoothstep(5.84, 6.64, beat)
	idle_hand *= 1. - fall
	var ease := idle_hand * (1. - cover)
	var scratch := sin((beat - 5.3) * 17.) * (smoothstep(5.23, 5.37, beat)
			- smoothstep(5.76, 5.88, beat))
	var swallow := smoothstep(1.98, 2.32, beat) - smoothstep(2.32, 2.81, beat)
	swallow *= (1. - cover) * (1. - fall)
	# The worker looks under his cap, the clerk leans away, the scarf
	# peeks past her raised wrist. Stay crouched on the original alarm.
	var delay := 1.65 if worker else (2.71 if office else 2.12)
	var listen := fposmod(maxf(0., age - delay), 5.78 + .23 * style)
	var peek := smoothstep(0., .65, listen) - smoothstep(1.1, 2.05, listen)
	peek *= cover * (1. - fall)
	# The recoil stays in the shoulders. Let the seated weight and the
	# tea service run on their original clocks. A smaller after-motion
	# releases the hunch before the next breath.
	var response := _clock - _flinch_at
	var cringe := smoothstep(0., .116, response) - smoothstep(.116, .39, response)
	cringe *= cover * (1. - fall) * (.6 if calm else 1.)
	var recoil_lean := _flinch.x * cringe
	var hunch := _flinch.y * cringe
	# The unoccupied hand follows the raised noodles. Keep its
	# timing independent of the working arm on the way back down.
	var catch := smoothstep(.78, 1.41, beat) - smoothstep(1.96, 2.62, beat)
	catch *= (1. - fall) if scarf else 0.
	_sit(root, bow, fall)

	# The scarf leans across the bar. The clerk sits tall. The workman's
	# heavy shoulders rotate around the far elbow when he ducks.
	var shift := 2. if office else 6.
	shift += (4.5 if office else (-4. if worker else -2.4)) * ease
	shift -= 2.3 * swallow
	shift += (2. if worker else -2.7) * cool
	shift += .86 * breath + (3.7 if office else 5.) * meal - 5. * glance
	shift += (-13.5 if office else (9. if worker else -10.)) * cover + 19. * fall
	shift += (7. if office else (3. if worker else 6.)) * peek
	shift += (6. if office else 5.) * recoil_lean
	# A small weight transfer over the working elbow, then settle.
	shift += (3. if worker else -2.) * sin(PI * cover) * (1. - fall)
	# She recoils away from the bowl. The near hand catches the seat
	# while the other arm comes up between her head and the counter.
	var lean := smoothstep(.30, 1., alarm) * (1. - fall) * (1. - .78 * peek) if scarf else 0.
	shift -= 4. * lean
	var height := (54. if office else (48. if worker else 51.))
	height -= (17.75 if office else (11. if worker else 9.)) * bow
	height -= 3. * lean
	# After the elbows land, the shoulders absorb the remaining
	# weight and lift a little. The original alarm owns this motion.
	var sink := smoothstep(.53, .94, alarm) * (1. - smoothstep(.56, 1.08, age)) * (1. - fall)
	height -= (1.6 if scarf else (2.8 if worker else 2.1)) * sink
	height += (7. if office else (4.5 if worker else 2.4)) * peek
	height += (2.2 if worker else -1.4) * ease
	height -= (4. if worker else 5.) * hunch
	height += 3.7 * startle + 5. * recoil - .8 * breath - fall * 5.
	# The raised shoulder leads the sip, then relaxes before the
	# wrist drops. The shoulder line pivots around a seated pelvis.
	var roll := .003 * shift + .025 * sin(phase*.7) * (1.-bow) - .14 * fall
	roll -= (.13 if office else .072) * meal
	roll += (.09 if office else -.1) * brace * (1. - fall)
	roll -= .087 * recoil_lean
	roll += (.155 if office else (.07 if worker else .11)) * ease
	if not scarf:
		roll += (.081 if office else -.073) * sink
	# Rotate the yoke with the spine. The coat gathers at the belt
	# instead of collapsing into a horizontal strip during a deep bow.
	var fold := smoothstep(.10, .84, alarm) * (1. - fall)
	roll += (-.12 if scarf else (.20 if worker else -.30)) * fold
	var down := V(-shift, height) / 49.
	var axis := Transform2D(V(.93 if office else .96, roll), down, V(0., -51.) - 15. * down)
	_bones[Cel.COAT] = root * axis
	# The seat resists the turn. The buckle follows the ribs less than
	# the yoke does and settles a beat after the lead hand.
	var counterturn := (.063 * meal - .057 * roll - .053 * sink) * (1. - fall)
	var hip := Transform2D(counterturn, V(-1.6 * sin(PI * bow), -51.))
	hip.y *= .9
	hip.origin -= hip.y * 15.
	_bones[Cel.TAILS] = root * hip
	if style == Cel.GUEST:
		# The knot moves with the collar but the free ends keep falling
		# behind the shoulder instead of inheriting the jacket shear.
		var knot := V(-15., -31.)
		var silk := Transform2D(.11 * fold, Vector2.ZERO)
		silk.origin = axis * knot - silk * knot
		_bones[Cel.SILK] = root * silk
		_scarf_lift = sin(PI * smoothstep(.12, 1., alarm)) + .48 * hunch + .47 * lean - .33 * sink
	var tuck := smoothstep(.03, .78, alarm)
	# Let the head lead the curl. Leave the nape visible above the
	# collar even when the hands arrive at the stool and the cap.
	var tuck_drop := 5.4 if office else (4.6 if worker else 5.5)
	var neck := axis * V(1., -34.) + V(1., 2. * meal + tuck_drop * tuck + 3. * fall)
	neck.x += (-2.5 if scarf else (3. if worker else -2.)) * tuck
	neck.x += -2. * tuck + 1.3 * meal if office else 3.6 - 1.3 * tuck
	var nod := .048 * sin(phase * .79) + .48 * fall - .16 * glance
	nod += (.03 - .22 * tilt if office else .16) * meal
	nod += (-.71 if office else (.49 if worker else .34)) * tuck
	nod += .05 * lean + (.14 if worker else -.09) * cool
	nod += (.19 if office else (-.11 if worker else -.17)) * ease
	nod += (.067 if office else -.116) * swallow
	nod += (.57 if office else -.26) * peek + .15 * recoil_lean
	neck.y += hunch * 1.25
	_bones[Cel.PROFILE] = root * Transform2D(nod, neck)
	if worker:
		# The cap pivots under the heel of the glove. Pitch the bill
		# down after the catch and ease it back up as he looks out.
		var hinge := V(-14., -10.)
		var bill := (.088 * cover + .061 * sink + .052 * hunch - .18 * peek) * (1. - fall)
		var cap := Transform2D(bill, Vector2.ZERO)
		cap.origin = hinge - cap * hinge
		_bones[Cel.SILK] = _bones[Cel.PROFILE] * cap

	var elbow := V(30. + meal * 5., -70. - 11. * meal).lerp(V(31., -76.), brace)
	var grip: Vector2
	if office:
		var cup := V(36., -86.).lerp(V(31., -108.), meal)
		cup += V(5., -3.) * sin(meal * PI)
		# The leading rim should meet the profile, not bury the cup
		# in the silhouette. Let the sip follow the chin through a nod.
		var angle := -.48 * tilt * meal
		var lip := _bones[Cel.PROFILE] * V(11., -7.)
		var contact := root.affine_inverse() * lip - V(-7., -9.).rotated(angle)
		cup = cup.lerp(contact, smoothstep(.5, 1., meal))
		var tea := Transform2D(angle, cup)
		_bones[Cel.UTENSIL] = root * tea
		# Keep the far hand on the moving cup until its foot touches
		# the bar. The free hand is already shielding the other ear.
		var guard := smoothstep(.43, 1., alarm)
		if _utensil_broken < INF:
			_bones[Cel.UTENSIL] = Transform2D(Vector2.ZERO, Vector2.ZERO, _feet)
			guard = maxf(guard, smoothstep(.0, .34, _clock - _utensil_broken))
		elif meal > .18:
			_lifted = true
		elif _lifted and meal < .004:
			# The cup has returned to the lacquer, even when an alarm
			# cuts a sip short. Repainting the same frame stays silent.
			_lifted = false
			prop_contact.emit("prop_tea", root * cup)
		var arc := sin(PI * guard)
		# Fold across the nape after planting the cup. Lead the peek
		# with the elbow and peel the palm back from the temple.
		var temple := neck + V(8., -15.) + V(5., 4.) * peek
		grip = (tea * V(6., 1.)).lerp(temple, guard)
		grip += V(3., -9.) * arc
		# Lead the wrist outwards. Leave a notch of warm wall between
		# the pale sleeve and the dark cup foot as the rim tilts.
		elbow += V(6., 1.) * meal + V(-4.8, -3.2) * tilt * meal
		elbow = elbow.lerp(V(15., -73.) + V(9., 2.) * peek, guard) + V(4., -4.) * arc
	else:
		# Both pairs are independent rigid props. The pinch travels in an
		# arc as the sticks turn from the ramen to the edge of the chin.
		var bowl := V(28. if worker else 35., -72.) / _size
		var tip := bowl.lerp(neck + V(13., -7.), meal)
		tip += V(4., -5.) * sin(PI * meal)
		tip += V(3., 4.) * cool
		# Roll the sticks flat onto the lip when startled. The arm
		# withdraws below the cheek instead of saluting with the sticks.
		var release := maxf(fall, smoothstep(.06, .65, alarm))
		# Let each pair settle across its own bowl. Even a raised fist
		# holding still competed with the cup at phone resolution.
		# Land the sticks, then let go. On the way back, close the
		# fingers before either tip moves. During an interruption both
		# phases sample the same held meal clock as the head and sleeve.
		var lift_at := 6.58 if worker else 7.82
		var stir_at := 7.46 if worker else 8.19
		var rest := smoothstep(3., 3.58, beat) - smoothstep(lift_at, stir_at, beat)
		var free := smoothstep(3.58, 3.97, beat) - smoothstep(lift_at - .38, lift_at, beat)
		# Draw an ellipse through the broth, rolling the long end
		# between thumb and finger. Finish the loop at each bite.
		var circle := TAU * (beat * (4. if worker else 5.) / 8.2 + .07)
		var stir := sin(circle) * (1. - meal)
		tip += V(stir * 3.7, 1.7 * cos(circle) * (1. - meal))
		var slant := lerpf(lerpf(.67 + .23 * stir, 1.35, meal), 1.49, maxf(release, rest))
		tip = tip.lerp(bowl + V(-8., 0.), rest)
		tip = tip.lerp(bowl + V(-8., 0.), release)
		# Once the rim is gone the sticks roll a little farther and
		# come to rest on the lacquer. They may already be lying flat
		# when a second shot breaks the china underneath them.
		var drop := clampf(spill_age / .16, 0., 1.)
		drop = drop * drop * maxf(release, rest)
		tip += V(-2.2, 10.) * (drop / _size)
		slant = lerpf(slant, PI * .5, drop)
		var stick := Transform2D(slant, tip)
		_bones[Cel.UTENSIL] = root * stick if _utensil_broken == INF else Transform2D(
			Vector2.ZERO, Vector2.ZERO, _feet
		)
		var height_above_broth := maxf(0., (bowl.y - tip.y) * _size)
		_noodle = minf(height_above_broth, 12. + 2. * sin(beat * 4.))
		_noodle *= (1. - smoothstep(1.33, 1.93, beat)) * (1. - release)
		if spill_age >= 0. or _utensil_broken < INF:
			_noodle = 0.
		grip = stick * V(0., -17.)
		# When the sticks lie flat, support the wrist on the bar.
		# The capped diner's old idle fist hung at chin height for
		# three seconds and competed with the clerk's drinking hand.
		grip = grip.lerp(V(41. if worker else 33., -82.), free)
		elbow = V(bowl.x + 12. - 6. * meal, -75. - 8. * meal)
		elbow += V(2.2, -2.) * cool + V(2.7, -2.) * stir
		elbow = elbow.lerp(V(22. if worker else 26., -68.), free)
		if worker:
			elbow = elbow.lerp(V(23., -62.), smoothstep(.01, .87, maxf(fall, alarm)))
			grip = grip.lerp(V(41., -82.), release)
		else:
			# Leave the sticks on the rim. The elbow catches on the
			# lacquer and the wrist pivots up as the head drops behind it.
			var shield := smoothstep(.12, .91, alarm) * (1. - fall)
			var hinge := smoothstep(.05, .76, alarm) * (1. - fall)
			var palm := neck + V(24. + 4. * peek, -13. + 6. * peek)
			grip = grip.lerp(palm, shield)
			grip += V(1.5, -6.) * sin(PI * shield)
			elbow = elbow.lerp(V(30., -78.), hinge)
			grip = grip.lerp(V(46., -83.), fall)
			# Unfurl from the knuckles, then slope away to let her see.
			var flare := smoothstep(.21, .84, shield)
			var fan := Transform2D(.14 + .46 * peek - .13 * hunch, grip)
			_bones[Cel.SHIELD] = root * fan.scaled_local(V(.15 + .85 * flare, .09 + .91 * flare))
		elbow += V(3., -2.) * hunch
	elbow = elbow.lerp(V(39., -79.), fall)
	if office:
		grip = grip.lerp(V(24., -82.), fall)
	# Turn the far shoulder under the chin as the spine curls.
	var far_socket := 18. - 7. * fold if office else 14.
	_counter_arm(Cel.BACK_ARM, root, axis * V(far_socket, -26.), elbow, grip)

	# The guest braces on the stool, the clerk cups the near ear,
	# and the worker catches his cap by the crown.
	var reach := smoothstep(.0, .97 if office else 1., alarm)
	var lift := sin(PI * reach)
	var shoulder := axis * V(-18. if office else -9., -26.)
	if office:
		# The clerk rests his left wrist over his knee while he drinks.
		# Keep that elbow low. The wrist leaves first on the way to his ear.
		# Once the cup is down, rub the nape twice. The elbow opens
		# out before the fingers reach the back of the collar.
		var rub := neck + V(-12., -2. + 1.45 * scratch)
		var arc := sin(PI * idle_hand)
		var low := V(-27., -68. + .5 * breath).lerp(V(-34., -88.), idle_hand)
		elbow = (low + V(-7., 0.) * arc).lerp(V(-46., -78.), reach)
		elbow += V(9., -1.) * peek + V(-1., 2.) * hunch
		var palm := V(-18., -47.).lerp(rub, idle_hand) + V(-1., -3.) * arc
		grip = palm.lerp(neck + V(-13., -14. + 5. * peek), reach)
		grip += V(-1., -3.) * lift
	elif worker:
		# Rest the glove on the outside knee, then draw it back
		# across the thigh before taking up the chopsticks again.
		elbow = V(-22. + 6. * idle_hand, -64. - 3. * idle_hand).lerp(V(-23., -80.), reach)
		elbow += V(-1., -8.) * lift + V(2., 2.) * peek
		# Attach the palm to the cap in head space. It travels with
		# the crown as the worker peeks out from under the brim.
		var crown := neck + V(-14., -10.).rotated(nod)
		grip = V(3. + 10. * idle_hand, -51. + 2. * idle_hand).lerp(crown, reach)
		grip += V(-10., -5.) * lift
	else:
		# The fingers fan over the near seam as the wrist finds the seat.
		# Carry the elbow forward with the shoulders, leaving the palm
		# planted when the guest lifts her head or the footrest rings.
		var plant := smoothstep(.0, .91, alarm)
		var knot := axis * V(-9., -23.)
		var lap := V(5., -54. + .48 * breath)
		var gather := lap.lerp(knot + V(-2., 4.), idle_hand)
		gather.x -= 3. * sin(PI * idle_hand)
		# Bring a palm under the chopsticks before the first drop can
		# reach the scarf. Carry the original arc into the stool brace.
		gather = gather.lerp(neck + V(4., 8.), catch)
		gather += V(7., -2.) * sin(PI * catch)
		var low := V(-17. - 14. * idle_hand, -65. - 7. * idle_hand)
		elbow = low.lerp(V(-5., -73.), catch).lerp(V(-36., -69.), plant)
		elbow.x -= 2. * lean
		grip = gather.lerp(V(-16., -53.), plant)
		grip += V(1., -3.) * sin(PI * plant)
	elbow += V(-4., -6.) * lift
	elbow = elbow.lerp(V(-6., -61.), fall)
	grip.x -= sin(fall * PI) * 21.
	grip = grip.lerp(V(-16., -34.), fall)
	_counter_arm(Cel.ARM, root, shoulder, elbow, grip)
	# Turn the knuckles as the fingers close. For the low brace the
	# glove curls straight over the piping, independent of body lean.
	var forearm := (grip - elbow).angle() + PI * .5
	var knuckles: float
	if scarf:
		var flat := lerpf(2.04 - 1.41 * idle_hand, 1.32, catch)
		var wrap := lerp_angle(flat, PI - .16, smoothstep(0., .91, alarm))
		knuckles = lerp_angle(wrap, forearm, fall)
	elif office:
		# Prescribe a single rotation through a horizontal palm. Following
		# the shortest arc here can spin the hand when the elbow passes it.
		var curl := lerpf(2.83, .97, idle_hand)
		knuckles = lerp_angle(lerpf(curl, .96 - .52 * peek, reach), forearm, fall)
	else:
		var resting := 2.04 - .53 * idle_hand
		knuckles = lerp_angle(resting, forearm, maxf(reach, fall))
		knuckles = lerp_angle(knuckles, nod + .51, reach * (1. - fall))
	_bones[Cel.GLOVE] = root * Transform2D(knuckles, grip)
	# Open the fingers on approach and lay them along the crown.
	# Keep their geometry on the same live mesh as the sleeve.
	var spread := (.37 + .63 * maxf(catch, smoothstep(.09, .65, reach))) * (1. - .35 * fall)
	_bones[Cel.FINGERS] = _bones[Cel.GLOVE].translated_local(V(0., -4.)).scaled_local(
			V(.84 + .17 * lift, spread) * (1. + .17 * reach if worker else 1.))


# Carry the last pose around the planted foot. The gaze leads the ribcage,
# then the hands and case catch up. Blend joint positions in foot space so
# crossing the centre line never reduces a silhouette to zero width.
func _pivot() -> void:
	var age := _clock - _turn
	if age >= .24 or _previous.is_empty():
		return
	var follow := smoothstep(.025, .24, age)
	var body := smoothstep(.0, .18, age)
	var look := smoothstep(.0, .13, age)
	for i in Cel.COUNT:
		if i == Cel.PROP and _release < INF:
			continue
		var u := body
		if i == Cel.PROFILE:
			u = look
		elif i in [Cel.ARM, Cel.SLEEVE, Cel.GLOVE, Cel.BACK_ARM, Cel.BACK_SLEEVE, Cel.PROP]:
			u = follow
		var a := _previous[i]
		var b := _bones[i]
		b.origin -= _feet
		# A mirror exchanges the two sides of a cel. Turn through its
		# short axis, switching painted sides at the narrowest point.
		var reflected := a.determinant() * b.determinant() < 0.
		if reflected:
			b.x *= -1.
		var tx := a.interpolate_with(b, u)
		tx.origin += _feet
		if reflected:
			if u > .5:
				tx.x *= -1.
			if i in [Cel.BACK_BOOT, Cel.BOOT]:
				# The turning toe passes under the ankle. Pick up each
				# shoe in turn instead of dragging them through each other.
				var cross := sin(PI * u)
				tx.x *= 1. - .76 * cross
				tx.origin.x -= tx.x.x * 4. * cross
				var start := .0 if i == Cel.BACK_BOOT else .42
				tx.origin.y -= 5. * _size * sin(PI * smoothstep(start, start + .58, u))
			elif i == Cel.PROP:
				tx.x *= 1. - .42 * sin(PI * u)
		_bones[i] = tx
	# Reconnect the ends after interpolation, including where the
	# shoulder and wrist turn at different rates.
	for slot in [Cel.BACK_LEG, Cel.LEG, Cel.BACK_CALF, Cel.CALF, Cel.ARM, Cel.BACK_ARM, Cel.SLEEVE]:
		var end: int = Cel.GLOVE if slot == Cel.SLEEVE else slot + 1
		var length := 36. if slot in [Cel.BACK_LEG, Cel.LEG] else (32. if slot < Cel.BACK_ARM else 30.)
		var bone := _bones[slot]
		var span := _bones[end].origin - bone.origin
		if span.length_squared() > 1.:
			var side := signf(bone.determinant())
			bone.y = span / length
			bone.x = span.orthogonal().normalized() * side * _size
			_bones[slot] = bone
	if style == Cel.COURIER:
		if _release == INF:
			var satchel := _bones[Cel.PROP]
			satchel.origin = _bones[Cel.GLOVE].origin + satchel.y * 22.
			_bones[Cel.PROP] = satchel
		case_at = _bones[Cel.PROP].origin


func pose(
	t: float,
	at: Vector2,
	face: float,
	stride: float,
	step_rate: float,
	gesture: float,
	struck: float,
	light: Color,
	turn_age := 0.
) -> void:
	if _facing != face and _facing != 0.:
		_previous = _bones.duplicate()
		for slot in Cel.COUNT:
			_previous[slot].origin -= _feet
	_clock = t
	_feet = at
	_speed = step_rate
	_light = light
	if struck >= 0.:
		detach(t - struck)
	var fall := smoothstep(.07, .81, struck)
	var recoil := sin(PI * smoothstep(0., .23, struck))
	var knees := smoothstep(.02, .69, fall)
	var rest := smoothstep(.37, 1., fall)
	_rest = rest
	if _facing != face:
		_turn = t - turn_age if _facing != 0. else -INF
		_facing = face
	var duck := clampf(-gesture, 0., 1.) * (1. - fall)
	_gesture = maxf(0., gesture) * (1. - fall)
	var courier := style == Cel.COURIER
	var root := Transform2D(V(face, 0), Vector2.DOWN, at).scaled_local(Vector2.ONE * _size)
	# A single greeting has three beats. Both glance at the seal, then
	# the courier acknowledges it and his contact answers a beat later.
	# Use the scheduled arrival so even a slow draw enters mid-gesture.
	# On alarm keep the cue through the release of the hands.
	if style <= Cel.FAN:
		if turn_age > 0.:
			_visit = t - turn_age
		elif _gesture == 0.:
			_visit = -INF
		var age := t - _visit
		_check = _gesture * (smoothstep(.15, .58, age) - smoothstep(.64, 1.07, age))
		var beat := age - (.92 if courier else 1.46 + .026 * style)
		_bow = _gesture * (smoothstep(0., .29, beat) - smoothstep(.39, .83, beat))
		_settle = _gesture * (smoothstep(.42, .71, age) - smoothstep(.76, 1.18, age))
	if _seated():
		_counter(root, clampf(-gesture, 0., 1.), fall, recoil)
		_mesh()
		return
	var pace := smoothstep(0., 38., step_rate) * (1. - fall)
	var run := smoothstep(132., 225., step_rate) * pace
	var plant := smoothstep(0., 82. if courier else 32., step_rate) * (1. - fall)
	var incline := _incline()
	incline.y *= face
	var step_length := 104. + 3. * (style % 3)
	if style == Cel.LADY:
		step_length = 92.
	elif style == Cel.HOSTESS:
		step_length = 86.
	var distance := stride / _size
	var step := distance / step_length + .5 + .33 * style
	var spread := 6. if style == Cel.HOSTESS else (8. if style in [Cel.SINGER, Cel.LADY] else 11.)
	var departing := style >= Cel.BUYER and style <= Cel.FAN
	var first := 4. * spread
	if departing:
		# The first two cycles build from two feet at rest into a
		# full stride. Invert their integrated length to place the
		# feet by distance, including a stop under a steam vent.
		step = 2. + (distance - first - step_length) / step_length
		if distance < first + step_length:
			step = 2. * distance / (first + sqrt(first * first + (step_length - first) * distance))
	var gait := cos((step - .055) * TAU)
	var phi := 1.94 * t + style * 1.51
	var breath := sin(phi)
	var bob := (1.8 + 2.15 * run) * cos((step - .063) * 2. * TAU) * pace
	var gust := .5 if calm else Breeze.pulse(weather_time, at.x)
	_wind = (run + 1.63 * gust - .45) * (1. - fall)
	# Root and planted foot remain in the street plane. The trailing hip rolls
	# by one or two pixels while the shoulder on the other side comes forward.
	var hip := V(breath * .73 - 4. * recoil - .64 * gait * pace,
		-74. + bob + breath * .48 + run * 4. + duck * 33.)
	if style == Cel.CHEF:
		# Follow the hands below the service lip. The cook is masked by
		# the actual bar, independent of the seated customers.
		hip.y += 45. * smoothstep(.12, 1., duck)
	# Bend over the loaded knee with both soles planted. The free
	# shoulder counterbalances the weight of the case.
	if style <= Cel.FAN:
		hip += V(2.4, 1.6) * _gesture + V(-2.3, 3.6) * _bow
		hip.y += 1.8 * _settle
	hip = hip.lerp(V(8, -12), knees)
	# Absorb the change in height on the stair flights in the hips.
	# Load the higher foot earlier to avoid reaching down a whole step
	# at full leg extension. The torso and both legs retain their scale.
	var grade := absf(incline.y)
	hip.y += (1.6 + grade * 13.) * pace * (1. - knees)
	var stance := .55 - .136 * run
	var heeled := style in [Cel.LADY, Cel.SINGER, Cel.HOSTESS]
	var heel := V(-4. if heeled else -5., 5.)
	var tip := V(10. if heeled else 15., 5.)
	for leg in 2:
		var base := 3 * leg
		var edge := 1. if leg == 0 else -1.
		var joint := hip + V(edge * 3., 0)
		var phase := fposmod(step + .5 * leg, 1.)
		var swing := maxf(phase - stance, 0.) / (1. - stance)
		# Pivot around the loaded end of the shoe. Keep the strike
		# point tied to distance even while stance time shortens.
		var contact := phase / stance
		var roll := (.41 + .22 * run) * smoothstep(.61, 1., contact)
		roll *= (1. - smoothstep(.21, .80, swing)) * plant
		var land := -.14 * plant * (1. - smoothstep(.0, .255, contact) + smoothstep(.61, .92, swing))
		var toe := roll + land
		var arc := sin(PI * swing)
		var lift := arc * arc * (11. + 20. * run + grade * 16.) * (1.4 - .8 * swing)
		var reach := step_length * (.253 - phase + smoothstep(0., 1., swing)) - 11. * incline.y
		var shoe := V(edge * spread, -5.)
		if departing:
			var a := _step_anchor(step - phase, first, step_length)
			var b := _step_anchor(step - phase + 1., first, step_length)
			shoe.x = lerpf(a, b, smoothstep(0., 1., swing)) - distance
			shoe.y -= lift * plant
		else:
			shoe = shoe.lerp(incline * reach + V(0, -5. - lift), plant)
		shoe += heel - heel.rotated(land) + tip - tip.rotated(roll)
		shoe = shoe.lerp(V(-38. + edge * 9., -6. - 3. * leg), knees)
		# Ease through the last few degrees of knee extension at heel strike.
		var knee := _bend(joint, shoe, 1., 34.3 + 1.25 * pace, 64.)
		knee = knee.lerp(V(-10. + edge * 4., -7. - leg * 3.), rest)
		_limb(base, joint, knee, 36., root)
		_limb(base + 1, knee, shoe, 32., root)
		var boot := root * Transform2D(toe + rest * .06, shoe)
		_bones[base + 2] = boot
		_plant(leg, floori(step + .5 * leg), boot.origin, (.6 + run * .4) * pace)
	var lean := .031 + .018 * breath + .29 * run - .19 * recoil + .46 * duck - .17 * incline.y
	lean -= .022 * gait * pace
	if style == Cel.CHEF:
		var beat := fposmod(t, 5.8)
		var serve := smoothstep(1.22, 2.87, beat) - smoothstep(3.75, 5.21, beat)
		lean += (-.21 + .28 * serve) * (1. - duck)
	if style == Cel.SINGER:
		var song := _song()
		var solo := (1. - pace) * (1. - _gesture) * (1. - duck) * (1. - fall)
		lean += (.076 * song.y - .19 * song.x + .029 * sin(phi)) * solo
	if style >= Cel.BUYER and style <= Cel.FAN:
		# Turn the shoulder toward the courier before showing the seal.
		lean += .185 * _gesture + .052 * sin(PI * _gesture)
	if courier:
		_tug = _case_recoil() if _release == INF and not _knocks.is_empty() else Vector4.ZERO
		lean += _tug.w
		# His weight goes over the front foot before his hand opens.
		lean += .207 * smoothstep(.0, .79, _gesture) + .044 * pace
		lean += .023 * sin(step * TAU - .52) * pace
	lean += .198 * _bow - .044 * _settle
	lean = lerpf(lean, 1.46, rest)
	var axis := Transform2D(lean, hip + V(0, -13).rotated(lean))
	_bones[Cel.COAT] = root * axis
	_bones[Cel.TAILS] = _bones[Cel.COAT] * Transform2D(-lean * .6 + .05 * gait * pace, Vector2.ZERO)
	_bones[Cel.TAILS].y *= (1. - .48 * duck) * (1. - .6 * rest)
	var nod := smoothstep(.35, .92, sin(phi * .91)) * .16 - .058
	nod += .047 * pace * sin(step * TAU * 2.) + .21 * duck
	if courier:
		nod += _gesture * (.034 + .051 * sin(phi * 1.62))
		nod += .121 * sin(_gesture * PI) - .06 * pace
	elif style >= Cel.BUYER and style <= Cel.FAN:
		nod += .155 * sin(PI * _gesture) - .085 * _gesture
		if style == Cel.SINGER:
			nod += (.19 - .32 * _song().y) * (1. - pace) * (1. - _gesture) * (1. - duck)
	elif style == Cel.CHEF:
		nod += .12 + .13 * sin(t * 2. + style)
	nod += .174 * _check + .093 * _bow
	_bones[Cel.PROFILE] = root * axis * Transform2D(nod - .23 * run - .18 * recoil, V(0, -34))
	var cloth := root * axis * Transform2D(-.22 * run, V(-6, -33))
	# The silk gathers as the courier turns, then unrolls downwind.
	var lag := smoothstep(.02, .36, t - _turn)
	cloth.x *= face * (.79 + .16 * pace + .18 * gust - .31 * sin(PI * lag))
	cloth.x.y -= sin(PI * lag) * .42
	cloth.x.y -= .14 * _gesture
	if rest > 0.:
		# Keep the same handedness as the billowing silk as it lands.
		var flat := root * Transform2D(0., axis * V(-5, -32))
		flat.x *= face
		cloth = cloth.interpolate_with(flat, rest)
	_bones[Cel.SILK] = cloth
	if style == Cel.STUDENT:
		_bones[Cel.SILK] = (
			_bones[Cel.PROFILE] * Transform2D(.17 * sin(step * TAU - .76), V(-5, -17))
		)
	if style == Cel.CHEF:
		_serve(root, axis, duck, fall)
	else:
		_arms(root, axis, bob, gait, pace, run, knees, rest, duck)
	if style >= Cel.LADY:
		# The canopy covers the head and shoulders until the wind takes it.
		_covered = 1. - smoothstep(.0, .18, t - _release)
		for layer in [self, mirror]:
			layer.material.set_shader_parameter("covered", _covered)
			layer.material.set_shader_parameter("vinyl", style != Cel.LADY)
	_pivot()
	if style == Cel.SINGER:
		_microphone()
	elif _release < INF:
		_let_go()
	if style >= Cel.BUYER and style <= Cel.FAN:
		# The seal turns out of the palm. Attach it after pivoting so
		# picking, lighting and the figure's shadow use one wrist pose.
		var reveal := smoothstep(.15, .83, _gesture)
		var palm := _bones[Cel.GLOVE] * PINCH.lerp(V(0, -2), 1. - reveal)
		var turn := .45 * (1. - reveal) + .08 * sin(_clock * 2.3)
		_bones[Cel.FINGERS] = Transform2D(turn, palm).scaled_local(
			V(.035 + .965 * reveal * reveal, .035 + .965 * reveal)
		)
	if courier or style >= Cel.LADY:
		var age := t - _release
		var open := smoothstep(0., .087, age) * (1. - .56 * smoothstep(.19, .47, age))
		_bones[Cel.FINGERS] = _bones[Cel.GLOVE].scaled_local(V(.54 + .46 * open, .1 + .9 * open))
	_mesh()


# The prop departs on impact. The fingers retain their last contact for
# one beat before the wrist follows the elbow back into the moving pose.
# Work in foot space, so a pedestrian can keep running during the release.
func _let_go() -> void:
	var age := _clock - _release
	var courier := style == Cel.COURIER
	var span := .25 if courier else .32
	if age < 0. or age >= span or _hold.is_empty():
		return
	var unwind := smoothstep(.018, span, age)
	var pull := smoothstep(.0, span * .88, age)
	for arm in (2 if courier else 1):
		var slot := Cel.ARM if arm == 0 else Cel.BACK_ARM
		var hand := _bones[slot + 1]
		var elbow := (_hold[slot + 1].origin + _feet).lerp(hand.origin, pull)
		var palm := V(0, 30.)
		var wrist := (_hold[slot + 1] * palm + _feet).lerp(hand * palm, unwind)
		if not courier:
			# The wind tugs at the palm before the runner draws it down.
			var lift := sin(PI * unwind)
			wrist += V(9. * _sign, -7.) * (lift * _size)
			elbow += V(3. * _sign, -6.) * (lift * _size)
		if arm == 0:
			var glove := _bones[Cel.GLOVE]
			var old := _hold[Cel.GLOVE]
			if old.determinant() * glove.determinant() < 0.:
				old.x *= -1.
			glove = old.interpolate_with(glove, unwind)
			glove.origin = wrist
			_bones[Cel.GLOVE] = glove
		# Rebuild both segments around their shared hinge, preserving
		# sleeve width when the palm passes in front of the chest.
		for i in 2:
			var segment := _bones[slot + i]
			if i == 1:
				segment.origin = elbow
			var axis := (wrist if i else elbow) - segment.origin
			if axis.length_squared() > .01:
				segment.x = axis.orthogonal().normalized() * _size * signf(segment.determinant())
				segment.y = axis / 30.
			_bones[slot + i] = segment


# A five-second service cycle. The far hand steadies the bowl while the
# near arm follows the ladle from the stockpot to the service ledge.
func _serve(root: Transform2D, axis: Transform2D, duck: float, fall: float) -> void:
	var beat := fposmod(_clock, 5.8)
	var pass_broth := smoothstep(1.52, 2.83, beat) - smoothstep(3.97, 5.48, beat)
	var high := smoothstep(1.13, 1.95, beat) - smoothstep(2.56, 3.22, beat)
	high += .78 * (smoothstep(3.83, 4.45, beat) - smoothstep(4.97, 5.68, beat))
	var stir := 1. - smoothstep(1.1, 1.86, beat) + smoothstep(4.96, 5.8, beat)
	var circle := beat * TAU * 5. / 5.8
	var tip := V(-41. + 7. * stir * sin(circle), -94. + 2. * stir * cos(circle))
	tip = tip.lerp(V(22., -93.), pass_broth) + V(0., -9. * high)
	var pour := smoothstep(2.84, 3.31, beat) - smoothstep(3.59, 4.02, beat)
	var fold := maxf(smoothstep(.0, .83, duck), fall)
	# Foreshorten the shaft as it swings toward the bar. The wrist
	# stays below chin height even when the ladle clears the stockpot.
	var hand := V(-26. + 42. * pass_broth - 15. * pour, -112. - 4. * high + 5. * pour)
	hand.x += stir * 3. * cos(circle)
	var stem := (tip - hand).lerp(V(5., 24.), fold)
	hand = hand.lerp(V(5., -32.), fold)
	var angle := stem.angle() - PI * .5
	_bones[Cel.UTENSIL] = root * Transform2D(stem.orthogonal().normalized(), stem / 33., hand)
	_pour = pour * (1. - fold)
	if is_finite(_release):
		# Rotate about the captured balance point, keeping the exact
		# foreshortening of the picked blade. The front of the bar masks
		# the fall, including the matching hit triangles.
		var age := clampf(_clock - _release, 0., .6)
		var pivot := V(0., 16.)
		var delta := V(_momentum * age, 410. * age * age - 57. * age)
		var loose := Transform2D(_spin * age, Vector2.ZERO) * _released
		loose.origin = _released * pivot + delta - loose.basis_xform(pivot)
		_bones[Cel.UTENSIL] = loose
		_pour = 0.
		hand += V(-11., -7.) * sin(PI * smoothstep(.0, .24, age))
	var elbow := V(-34. + pass_broth * 26., -89. - high * 8. + pour * 2.)
	elbow = elbow.lerp(V(-19., -18.), fold)
	var back := V(40. + 3. * sin(circle * .4), -83. - pour * 4.).lerp(V(20., -30.), fold)
	var far_elbow := V(26., -91. + pass_broth * 3.).lerp(V(36., -20.), fold)
	_limb(Cel.BACK_ARM, axis * V(8., -26.), far_elbow, 30., root)
	_limb(Cel.BACK_SLEEVE, far_elbow, back, 30., root)
	_limb(Cel.ARM, axis * V(-8., -26.), elbow, 30., root)
	_limb(Cel.SLEEVE, elbow, hand, 30., root)
	_bones[Cel.GLOVE] = root * Transform2D(angle, hand)


func _arms(
	root: Transform2D,
	axis: Transform2D,
	bob: float,
	gait: float,
	pace: float,
	run: float,
	knees: float,
	rest: float,
	duck: float
) -> void:
	for arm in 2:
		var near := arm == 1
		var base := Cel.ARM if near else Cel.BACK_ARM
		var edge := -1. if near else 1.
		var shoulder := edge * 8.
		shoulder -= edge * 2.4 * gait * pace
		if near and style >= Cel.BUYER and style <= Cel.FAN:
			shoulder += 8. * _gesture
		var joint := axis * V(shoulder, -26 + .95 * edge * gait * pace)
		var swing := -edge * gait
		var grip := V(edge * 9. + 6. + 19. * swing * pace, -62. + bob - 6. * pace * pow(swing, 2.))
		grip = grip.lerp(V(20. + 32. * swing, -83. - 18. * swing + bob), run)
		var bind := _release == INF
		if near and bind and style == Cel.COURIER:
			# The case is carried low. It sweeps forward in an arc, then
			# settles before the free hand finishes the exchange.
			var carry := V(-8. + 12. * gait * pace, -60. + .69 * bob - 7. * run)
			var offer := V(33. + .7 * sin(_clock * 2.), -86. + 1.25 * sin(_clock * 2.4))
			offer += V(-3.8, 3.8) * _bow + V(2., 2.6) * _settle
			var lift := smoothstep(.0, .86, _gesture)
			grip = carry.lerp(offer, lift) + V(6., 7.) * sin(PI * lift)
		elif near and bind and style >= Cel.LADY:
			grip = V(21. + 2. * gait * pace + 8. * run, -110. + bob)
		elif style == Cel.COURIER and not near:
			# His index reaches the brass edge. The finger ends 42 units
			# down the sleeve cel, 12 past the wrist.
			var reach := _gesture * (.72 + .28 * _gesture)
			var tip := V(Route.SEAL_X - 3.4, _seal_height()) / _size
			var palm := V(37., -95.).lerp(tip, 30. / 42.)
			grip += V(3., -4.) * pace
			grip = grip.lerp(palm, reach) + V(5., 4.) * sin(PI * reach)
		elif style >= Cel.BUYER and style <= Cel.FAN:
			grip = grip.lerp(_greeting(near), 1. - pace)
		var guard := V(23. + 13. * arm, -64.)
		grip = grip.lerp(guard, duck)
		if near and bind and style == Cel.COURIER:
			grip += V(_tug.x, _tug.y)
		grip = grip.lerp(V(41. + 17. * arm, -6. - 3. * arm), knees)
		var elbow := _bend(joint, grip, -1., 28.9)
		if near and bind and style == Cel.COURIER:
			# Keep the forearm behind the handle, avoiding a silhouette
			# tangent between the briefcase, free hand and cuff at full reach.
			elbow = elbow.lerp(V(6., -87.), smoothstep(.08, .94, _gesture))
		elif style == Cel.COURIER and bind:
			elbow = elbow.lerp(V(37., -95.), _gesture)
		elif near and style >= Cel.BUYER and style <= Cel.FAN:
			elbow = elbow.lerp(V(31., -94.), _gesture)
		elbow = elbow.lerp(V(16. + 10. * arm, -7. - 4. * arm), rest)
		_limb(base, joint, elbow, 30., root)
		_limb(base + 1, elbow, grip, 30., root)
		if near:
			var fingers := (grip - elbow).angle() + PI * .5
			if style == Cel.COURIER or style >= Cel.LADY:
				fingers = -.028 if bind else fingers
			elif style >= Cel.BUYER and style <= Cel.FAN:
				fingers = lerp_angle(fingers, SHOW_SEAL, _gesture)
			_bones[Cel.GLOVE] = root * Transform2D(fingers, grip)
			if style >= Cel.BUYER and style <= Cel.FAN:
				_bones[Cel.GLOVE].y *= .69 + .31 * _gesture
			_prop(root, grip, bob, gait, pace, run)


func _seal_height() -> float:
	# Both hands settle and dip together below the hanging lamps.
	return -72. + 1.36 * sin(_clock * 2.4) + 3.25 * _settle


func _greeting(near: bool) -> Vector2:
	var wave := sin(2.1 * _clock + style)
	if not near:
		if style == Cel.SINGER:
			var song := _song()
			var voice := V(21., -94.).lerp(V(33. - 7. * song.x, -117. + 2. * wave), song.y)
			if _release < INF:
				var age := _clock - _release
				voice = voice.lerp(V(8., -89.), smoothstep(.03, .31, age))
				voice += V(-8., -9.) * sin(PI * smoothstep(0., .24, age))
			return voice.lerp(V(22., -76.), _gesture)
		if style == Cel.HOSTESS:
			return V(11., -86. + wave * 1.3)
		if style == Cel.BUYER:
			return V(8., -79. + wave * 1.3)
		return V(5. + 4. * wave, -76.)
	var habits := [V(8, -71), V(13, -84), V(15, -87), V(-10, -85), V(8, -79), V(18, -77), V(11, -65)]
	var hand: Vector2 = habits[style]
	# Moments of independent business: straighten a tie, brush a stray
	# lock of hair, tip the fedora, reach up to an earpiece.
	var target := [
		V(0, 0), V(9, -108), V(10, -122), V(10, -79), V(18, -136), V(1, -96), V(-4, -130)
	]
	var reach := smoothstep(.32, .92, sin(.84 * _clock + style * 2.3))
	hand = hand.lerp(target[style], reach)
	if style == Cel.SINGER:
		var high := _song().x
		hand = V(9., -83.).lerp(V(26., -103.), high) + V(7., 5.) * sin(PI * high)
	hand += V(1.2 * wave, 2. * wave)
	var offer := V(Route.MEETING_GAP - Route.SEAL_X, _seal_height()) / _size - PINCH.rotated(SHOW_SEAL)
	return hand.lerp(offer, _gesture) + V(-4., -13.) * sin(PI * _gesture)


func _prop(
	root: Transform2D, grip: Vector2, bob: float, gait: float, pace: float, run: float
) -> void:
	if style != Cel.COURIER and style < Cel.LADY:
		return
	var u := maxf(0., _clock - _release)
	if style == Cel.COURIER:
		var swing := -.112 * gait * pace + .029 * sin(_clock * 2.3)
		# The hand brakes first. The case swings through the stop, checks
		# back once on its handle and settles under the palm.
		swing += .173 * sin(PI * _gesture) - .173 * _settle + .048 * _bow
		swing += _tug.z
		var tx := root * Transform2D(swing, grip + V(0, 19.36).rotated(swing))
		tx = tx.scaled_local(Vector2(.88, .88))
		if _release < INF:
			tx = _dropped_case(u)
		_bones[Cel.PROP] = tx
		case_at = tx.origin
	else:
		var tilt := -.07 - .19 * (.5 if calm else Breeze.pulse(weather_time - .17, _feet.x))
		var angle := _facing * tilt + .042 * sin(_clock * 1.9) + .058 * run + .012 * bob
		var umbrella := root * Transform2D(angle, grip)
		if _release < INF:
			# Wind catches the crown. The handle trails the tumbling canopy.
			var crown := V(0, -60)
			umbrella = _released.rotated_local(-_sign * _spin * u)
			umbrella.origin += _released.basis_xform(crown) - umbrella.basis_xform(crown)
			var drift := Breeze.drift(weather_time) - Breeze.drift(weather_time - u)
			umbrella.origin += V(-98. * u + 67. * drift - 117. * u * u, -185. * u - 16. * u * u)
		_bones[Cel.PROP] = umbrella


func _dropped_case(u: float) -> Transform2D:
	# A corner touches first, the opposite edge settles after a short slide.
	# Integrate from the original release pose so a pause or a second shot
	# cannot restart the bounce.
	# Foreshortening at a change of direction only affects the width.
	# Restore it in flight and use the actual bevels for floor contact.
	var size := _released.y.length()
	var width := lerpf(_released.x.length(), size, smoothstep(0., .17, u))
	var fall := maxf(0., _floor - size * 16. - _released.origin.y)
	var hit := maxf(.001, sqrt(fall / 690.))
	var bounce := maxf(0., u - hit)
	var decay := exp(-8.8 * bounce)
	var initial := atan2(_released.x.y, absf(_released.x.x))
	var tilt := (initial + .49 * smoothstep(0., hit, u)) * cos(24. * bounce) * decay
	# A later corner strike rocks the grounded case on its opposite
	# foot. Keep the original flight and one-shot landing cue intact.
	var skid := 0.
	for strike in _knocks:
		var age := u + _release - strike.x
		if strike.w == 0. or age < 0.:
			continue
		tilt -= strike.y * .39 * sin(20. * age) * exp(-7. * age)
		skid += strike.y * 7. * smoothstep(.0, .23, age)
	var down := size * cos(tilt)
	var side := width * sin(tilt)
	var corner := maxf(16. * down + maxf(22. * side, -23. * side),
		13. * down + maxf(26. * side, -25. * side))
	var drop := minf(_floor - corner, _released.origin.y + 690. * u * u)
	drop -= absf(sin(22. * bounce)) * 13. * decay
	var speed := 21. + minf(_momentum, 152.) * .38
	var slide := _sign * speed * (minf(hit, u) + .15 * (1. - exp(-6.6 * bounce)))
	var tx := _released
	tx.x = tx.x.normalized() * size
	tx = tx.rotated_local(tilt - initial)
	tx.x *= width / size
	tx.origin = V(_released.origin.x + slide + _sign * skid, drop)
	if _lifted and (drop + corner >= _floor - .001 or u >= hit):
		_lifted = false
		prop_contact.emit("prop_case", V(tx.origin.x, _floor))
	return tx


# Project the current pose down the wet plane. The stairs and the narrow
# bridge deck have very little depth. Keep the projection on their treads.
# Room shadows are drawn inside the inn, behind the glass.
func cast_onto(ground: Node2D) -> void:
	if posed.is_empty() or _feet.x < hide_left or _feet.x >= hide_right:
		return
	if style == Cel.COURIER and _feet.x >= 944. and _feet.y < 572.:
		return
	var street := smoothstep(739., 758., _feet.y)
	var slope := _incline()
	var tilt := slope.y / slope.x * (1. - street)
	var height := lerpf(.056, .151, street)
	var shear := (_light.a - .5) * lerpf(.41, 1.26, street)
	# Preserve the line y = tilt*x at every tread, then skew away from
	# the live key. The light coming out of a shop casts towards the kerb.
	var along := Vector2(1., tilt)
	var vertical := Vector2(shear, shear * tilt - height)
	var plane := Transform2D(along - vertical * tilt, vertical, Vector2.ZERO)
	plane.origin = _feet - plane * _feet
	var energy := maxf(_light.r, _light.g)
	var density := .035 + .116 * smoothstep(.22, 1., energy)
	var points := plane * posed
	var airborne := style >= Cel.LADY and _release < INF
	var tint := Color(.016, .022, .079, density)
	RenderingServer.canvas_item_add_triangle_array(
		ground.get_canvas_item(), _body_shadow if airborne else indices,
		points, PackedColorArray([tint])
	)
	if airborne and _clock - _release < .49:
		# The loose canopy leaves the shallow pool of light before the
		# wind carries it off screen. Never project it onto a shop wall.
		tint.a *= 1. - smoothstep(.0, .49, _clock - _release)
		RenderingServer.canvas_item_add_triangle_array(
			ground.get_canvas_item(), _canopy_shadow, points, PackedColorArray([tint])
		)


func _draw() -> void:
	if posed.is_empty():
		return
	if _feet.x >= hide_left and _feet.x <= hide_right and _feet.y <= hide_below:
		var axis := _incline()
		draw_set_transform(_feet, axis.angle())
		glow(Vector2.ZERO, 44., "030318db", .115)
		for leg in 2:
			var ankle := _bones[Cel.BACK_BOOT + leg * 3].origin - _feet
			if axis.cross(ankle) > -6.:
				glow(V(ankle.dot(axis), 0.), 17., "020311c1", .14)
		draw_set_transform(Vector2.ZERO)
	if style == Cel.COURIER and _release < INF and case_at.x >= hide_left and case_at.x < hide_right:
		var shade := 1. - smoothstep(10., 58., _floor - case_at.y)
		glow(V(case_at.x, _floor), 30., Color(.014, .01, .06, .76 * shade), .14)
	if style == Cel.CLERK and _utensil_broken == INF:
		_tea_steam()
		var foot := _bones[Cel.UTENSIL] * V(0., 5.)
		var contact := smoothstep(696., 703., foot.y)
		if contact > .01:
			glow(V(foot.x, 703.4), 9., Color(.13, .04, .12, contact * .91), .16)
	_render(self)
	if style == Cel.CHEF and _pour > .05:
		# The stream leaves the lower rim, then falls behind the bowl.
		var lip := _bones[Cel.UTENSIL] * V(-8., 31.)
		var radius := smoothstep(.05, .68, _pour)
		var sauce := lip + V(-.34, 695. - lip.y)
		if lip.y < 694.:
			var start := lip.lerp(sauce, 1. - radius) if fposmod(_clock, 5.8) > 3.5 else lip
			var end := sauce if start != lip else lip.lerp(sauce, radius)
			var shine := Color("ffd282") * Color(_light, 1.)
			draw_line(start, end, Color("af4522", radius), 1.6, true)
			draw_line(start, end, Color(shine, radius), .78, true)
	if style == Cel.COURIER and case_at.x >= hide_left and case_at.x <= hide_right:
		var glint := smoothstep(.76, 1., sin(_clock * 2.42))
		var exposure := maxf(_light.r, _light.g)
		glow(case_at, 32., Color("ff3423", .21 * exposure), .72)
		var shine := Color(_light.lerp(Color("ffe888"), .44), exposure * (.15 + glint * .39))
		glass_glint(_bones[Cel.PROP] * V(15, -12), 20., shine)
	if (
		style in [Cel.BUYER, Cel.HOSTESS, Cel.SINGER, Cel.TRADER, Cel.WORKER, Cel.FAN]
		and _gesture > .1
	):
		var point := _bones[Cel.FINGERS].origin
		if point.x < hide_left or point.x > hide_right:
			return
		# One glint travels across the chased edge as the wrist rolls.
		var light := maxf(_light.r, _light.g)
		var flash := smoothstep(.79, .96, _gesture) * (1. - smoothstep(.96, 1., _gesture))
		var rim := point + V(-2.2, -2.4)
		glass_glint(rim, 12., Color(1., .84, .43, light * (.2 * _gesture + .53 * flash)))
