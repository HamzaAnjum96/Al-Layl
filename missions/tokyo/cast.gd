extends "res://src/ink.gd"
## Six pieces of blocking on two fixed walking planes. No pose, wind or
## lighting advances outside present(): a paused sight picture stays exact.
const Cel = preload("res://missions/tokyo/cast_ink.gd")
const Wet = preload("res://missions/tokyo/cast.gdshader")
const WAIT := 1.e6
const HANDOFF := 11.
const EXIT := 13.
const ORIGINS := [
	Vector2(730, 648),
	Vector2(892, 648),
	Vector2(506, 691),
	Vector2(1298, 696),
	Vector2(-231, 700),
	Vector2(2060, 705),
	Vector2(0, 648)
]
const SPEEDS := [0., 0., 63., -71., 51., -53.]
const HEIGHTS := [1., 1., .97, .88, .93, 1.015]
const ORDER := [Cel.COURIER, Cel.BUYER, Cel.VALISE, Cel.COMMUTER, Cel.STUDENT, Cel.FAN, Cel.CHEF]


class Actor:
	var art: Cel
	var solid := Node2D.new()
	var mirror := Node2D.new()
	var bones: Array[Transform2D] = []
	var posed := PackedVector2Array()
	var alarm := WAIT
	var struck := WAIT
	var blown := WAIT
	var detached := Transform2D.IDENTITY
	var soles := Vector2.ZERO
	var pace := 0.
	var wind := 0.
	var time := 0.
	var feet := Vector2.ZERO

	func _init(id: int) -> void:
		art = Cel.new(id)
		bones.resize(Cel.COUNT)
		bones.fill(Transform2D.IDENTITY)
		for layer in [mirror, solid]:
			var mat := ShaderMaterial.new()
			mat.shader = Wet
			mat.set_shader_parameter("mirror", layer == mirror)
			mat.set_shader_parameter("enamel", id == Cel.VALISE)
			mat.set_shader_parameter("pavement", ORIGINS[id].y)
			layer.material = mat
			layer.draw.connect(_render.bind(layer))

	func _render(layer: Node2D) -> void:
		if not posed.is_empty():
			RenderingServer.canvas_item_add_triangle_array(
				layer.get_canvas_item(), art.indices, posed, art.paint, art.finish
			)

	func _fold(slot: int, point: Vector2) -> Vector2:
		if slot == Cel.SILK:
			var u := clampf(-point.x / 81., 0., 1.)
			var wave := time * 5.1 - 8.7 * u
			point.y += u * (sin(wave) * (6.1 + wind) + sin(1.58 * wave) * 3.2 - wind * 8.)
			point.x -= u * u * (wind * 4. + 2.5 * sin(wave - 1.8))
		else:
			var u := smoothstep(3., 53., point.y) * smoothstep(16., -35., point.x)
			var roll := sin(point.x * .092 - point.y * .166 + time * 5.9)
			point.x -= u * (roll * 2.2 + wind * 5.3)
			point.y += u * (roll * 3.2 - wind * 6.2)
		return point

	func show_pose(t: float, power: Vector3) -> void:
		time = t
		var x := feet.x
		solid.visible = (x > -465. and x < 2065.) or (blown < WAIT and t - blown < 5.)
		mirror.visible = solid.visible
		posed.clear()
		if not solid.visible:
			return
		for slot in Cel.COUNT:
			var mesh := art.source[slot]
			if mesh.is_empty():
				continue
			if slot == Cel.SILK or slot == Cel.TAILS:
				for point in mesh:
					posed.append(bones[slot] * _fold(slot, point))
			else:
				posed.append_array(bones[slot] * mesh)
		for layer in [solid, mirror]:
			layer.material.set_shader_parameter("signs", power)
			layer.material.set_shader_parameter("clock", t)
			layer.queue_redraw()

	# Transparent rain shields must never make a silhouette behind them invulnerable.
	func pick(at: Vector2, prop: bool = false) -> bool:
		if posed.is_empty():
			return false
		var tris := art.indices
		var start := art.first_prop if prop else 0
		var stop := art.last_prop if prop else tris.size()
		for j in range(start, stop, 3):
			if not prop and j >= art.first_prop and j < art.last_prop:
				continue
			if Geometry2D.point_is_inside_triangle(
				at, posed[tris[j]], posed[tris[j + 1]], posed[tris[j + 2]]
			):
				return true
		return false

	func detach(t: float) -> void:
		if blown >= WAIT:
			detached = bones[Cel.PROP]
			blown = t


var case_at := Vector2.ZERO
var buyer_at := Vector2.ZERO
var courier_at := Vector2.ZERO
var _cast: Array[Actor] = []
var _clock := 0.
var _exit := EXIT
var _bag: Actor
var _power := Vector3.ONE
var _holes := PackedVector2Array()
var _impact := -WAIT
var _specular := 0.


func _init() -> void:
	for i in ORIGINS.size():
		_cast.append(Actor.new(i))
	_bag = _cast[Cel.VALISE]
	for i in ORDER:
		add_child(_cast[i].mirror)
	for i in ORDER:
		add_child(_cast[i].solid)
	_bag.solid.draw.connect(_damage)


func reset() -> void:
	_exit = EXIT
	_clock = 0.
	_impact = -WAIT
	_holes.clear()
	for actor in _cast:
		actor.alarm = WAIT
		actor.struck = WAIT
		actor.blown = WAIT


func scatter(t: float) -> void:
	for i in range(Cel.COMMUTER, Cel.VALISE):
		var actor := _cast[i]
		if actor.alarm >= WAIT and actor.struck >= WAIT:
			actor.alarm = t + .08 + fmod(i * .27, .19)


func abort(t: float, drop: bool) -> void:
	_exit = minf(t, _exit)
	if drop:
		_bag.detach(t)
	scatter(t)


func strike(at: Vector2) -> String:
	for j in range(ORDER.size() - 1, -1, -1):
		var i: int = ORDER[j]
		var actor := _cast[i]
		if i == Cel.VALISE:
			var handle := actor.bones[Cel.PROP] * V(0, -22)
			var held := actor.blown >= WAIT and handle.distance_to(at) < 5.
			if actor.pick(at, true) and not held:
				_holes.append(actor.bones[Cel.PROP].affine_inverse() * at)
				_impact = _clock
				return "metal"
		elif actor.pick(at):
			if actor.struck >= WAIT:
				actor.struck = _clock
				if i >= Cel.COMMUTER:
					actor.detach(_clock)
				elif i == _owner():
					_bag.detach(_clock)
				scatter(_clock)
			return "body"
	for j in range(Cel.CHEF, Cel.COMMUTER - 1, -1):
		var actor := _cast[j]
		if actor.pick(at, true):
			actor.detach(_clock)
			scatter(_clock)
			return "cloth"
	return ""


func _owner() -> int:
	return Cel.BUYER if minf(_clock, _exit) >= HANDOFF else Cel.COURIER


func _profile(i: int) -> Vector2:
	return _cast[i].bones[Cel.COAT] * V(1, -17)


func present(t: float, power: Vector3, drift: Vector2) -> void:
	_clock = t
	_power = power
	for i in range(Cel.VALISE):
		_pose(_cast[i], i)
		_cast[i].show_pose(t, power)
	_move_case()
	_bag.show_pose(t, power)
	buyer_at = _profile(Cel.BUYER)
	courier_at = _profile(Cel.COURIER)
	# The whole cast sits on the street plane. Aim drift is only for the
	# overhead reflection across the brass, never an offset to hit geometry.
	_specular = drift.x * .8 + drift.y * .3
	queue_redraw()


# The shared grip eases to a fixed meeting point over a half-step.
func _grip(t: float, i: int, breath: float) -> Vector2:
	var forward := smoothstep(8.37, 10.52, t)
	var pull := smoothstep(11.21, 12.57, t)
	if i == Cel.COURIER:
		var lift := smoothstep(3.82, 4.6, t) * (1. - smoothstep(5.46, 6.24, t))
		var wrist := V(38. + lift * 6. + breath, -82. - lift * 6. + 1.6 * breath)
		return wrist.lerp(V(62, -94), forward).lerp(V(19, -64), pull)
	var check := smoothstep(1.96, 2.51, t) * (1. - smoothstep(3.42, 4., t))
	var hand := V(17. + check * 11., -83. - check * 32. + 1.4 * breath)
	return hand.lerp(V(62, -94), smoothstep(9.15, 10.87, t)).lerp(V(37, -79), pull)


func _move_case() -> void:
	var grip := _cast[_owner()].bones[Cel.GLOVE].origin
	var swing := .063 * sin(_clock * 2.65) * (1. - smoothstep(9.5, 10.2, _clock))
	var age := maxf(0., _clock - _exit)
	swing += .31 * sin(age * 10.35) * smoothstep(.19, .71, age) * _cast[_owner()].pace
	var shake := maxf(0., _clock - _impact)
	swing += sin(35. * shake) * .21 * exp(-shake * 7.)
	case_at = grip + V(0, 22).rotated(swing)
	if _bag.blown < WAIT:
		var u := maxf(0., _clock - _bag.blown)
		var start := _bag.detached.origin
		var land := maxf(.12, sqrt(maxf(0., 632. - start.y) / 724.))
		var bounce := maxf(0., u - land)
		var decay := exp(-11. * bounce)
		case_at = V(start.x + 8. * (1. - exp(-4. * u)), minf(632., start.y + 724. * u * u))
		case_at.y -= absf(sin(bounce * 20.)) * 17. * decay
		swing = (_bag.detached.get_rotation() + .27 * sin(13. * u)) * decay
	_bag.feet = V(case_at.x, 648)
	_bag.bones[Cel.PROP] = Transform2D(swing, case_at)


func _bend(a: Vector2, b: Vector2, side: float, length: float) -> Vector2:
	var span := b - a
	var rise := sqrt(maxf(.5, length * length - .25 * span.length_squared()))
	return a.lerp(b, .5) + span.orthogonal().normalized() * rise * side


func _limb(
	actor: Actor, slot: int, a: Vector2, b: Vector2, length: float, root: Transform2D
) -> void:
	var axis := (b - a) / length
	actor.bones[slot] = root * Transform2D(axis.orthogonal().normalized(), axis, a)


# Integral of a trapezoidal velocity curve. The buyer brakes at the
# saloon's rear door before signalling the driver to look at the crossing.
func _door_distance(age: float) -> float:
	var u := clampf(age - .145, 0., .755)
	var ramp := .14
	var brake := maxf(0., u - .755 + ramp)
	var start := minf(u, ramp)
	var d := (start * start - brake * brake) * .5 / ramp + maxf(0., u - ramp)
	return 222. * d / (.755 - ramp)


func _pose(actor: Actor, i: int) -> void:
	var t := minf(_clock, actor.struck)
	var death := _clock - actor.struck
	var fall := smoothstep(.07, .81, death)
	var recoil := sin(PI * smoothstep(0., .23, death))
	var knees := smoothstep(.02, .69, fall)
	var rest := smoothstep(.37, 1., fall)
	var bystander := i >= Cel.COMMUTER
	var alarm := actor.alarm if bystander else _exit
	var age := t - alarm
	var progress := maxf(0., age - (.0 if bystander else .18))
	var run := smoothstep(.05, .55, age)
	var flinch := sin(PI * smoothstep(0., .53, age))
	var sprint := (206. + 8. * i) * (progress - .24 * (1. - exp(-progress / .24)))
	var signal_driver := 0.
	if i == Cel.BUYER and _exit == EXIT:
		var leave := maxf(0., age - 1.57)
		sprint = _door_distance(age) + 254. * (leave - .145 * (1. - exp(-leave / .145)))
		run = (
			smoothstep(.04, .33, age) * (1. - smoothstep(.715, .92, age))
			+ smoothstep(0., .26, leave)
		)
		signal_driver = smoothstep(.75, 1.05, age) * (1. - smoothstep(1.47, 1.79, age))
	var pace := 1. if bystander else run
	# Blend the existing walk velocity into the sprint rather than stopping
	# the walkers on the first report. Plant each heel at constant world x.
	var coast := .24 * (1. - exp(-progress / .24))
	var distance := absf(SPEEDS[i]) * (minf(t, alarm) + coast) + sprint
	var stride := 97. if bystander else 105.
	if i == Cel.BUYER and _exit == EXIT:
		stride = 125.
	var step: float = distance / (stride * HEIGHTS[i]) + .31 * i
	var advance := smoothstep(8.37, 10.03, minf(t, alarm))
	var turn := smoothstep(.035, .395, age) if not bystander else 0.
	var yaw := lerpf(1., -1., turn)
	var side := 1. if i == Cel.COURIER or SPEEDS[i] > 0. else -1.
	var scale_factor: float = HEIGHTS[i]
	var x: float = ORIGINS[i].x
	if bystander:
		x += side * distance
	else:
		x += side * (19. * advance - sprint)
	var feet := V(x, ORIGINS[i].y)
	# Play the turn as a held cel with counter-turning limbs. Never squash
	# the character, even on the frame where the profile reverses.
	var facing := -1. if yaw < 0. else 1.
	var root := Transform2D(V(side * facing, 0), Vector2.DOWN, feet)
	root.x *= scale_factor
	root.y *= scale_factor
	actor.feet = feet
	actor.pace = pace * (.5 + run * .5) * (1. - fall)
	actor.wind = (run + .62 * sin(t * 2.4) + .34 * sin(t * 3.9 + 1.5)) * (1. - fall)
	var phi := t * 1.94 + i * 1.55
	var breath := sin(phi)
	var bob := (2.6 + 2.3 * run) * cos(step * 2. * TAU) * pace
	var hip := V(
		1.35 * breath * absf(yaw) - 4. * recoil, -74 + bob + breath * .54 + run * 4. + flinch * 5.
	)
	hip = hip.lerp(V(8, -12), knees)
	var gait := cos(step * TAU)
	for leg in 2:
		var base := 3 * leg
		var edge := 1. if leg == 0 else -1.
		var joint := hip + V(3. * edge, 0)
		var phase := fposmod(step + .5 * leg, 1.)
		var stance := .51 - .125 * run
		var swing := maxf(phase - stance, 0.) / (1. - stance)
		var kick := sin(PI * swing) * pace
		var stride_x := stride * (stance * .5 - phase + smoothstep(0., 1., swing))
		actor.soles[leg] = clampf(phase / (.14 + .17 * run), 0., 1.)
		var spread := 13. if i == Cel.COURIER else 15.
		var shoe := V(lerpf(edge * spread, stride_x, pace), -5. - kick * (9. + 17. * run))
		if not bystander:
			var foot_step := (
				smoothstep(0., .52, advance) if leg == 0 else smoothstep(.48, 1., advance)
			)
			shoe.x += 19. * (foot_step - advance) * (1. - pace)
			shoe.y -= 6. * sin(foot_step * PI) * (1. - pace)
		shoe = shoe.lerp(V(-38. + edge * 9., -6. - leg * 3.), knees)
		var knee := _bend(joint, shoe, 1., 34.3 + 1.25 * pace)
		knee = knee.lerp(V(-10. + edge * 4., -7. - leg * 3.), rest)
		_limb(actor, base, joint, knee, 36., root)
		_limb(actor, base + 1, knee, shoe, 32., root)
		var angle := kick * (.42 + .59 * cos(PI * swing)) + rest * .19
		actor.bones[base + 2] = root * Transform2D(angle, shoe)
	var lean := .04 + .025 * breath + .33 * run + .15 * flinch - .19 * recoil
	if not bystander:
		lean += .096 * advance * (1. - run)
	lean = lerpf(lean * absf(yaw), 1.45, rest)
	var axis := Transform2D(lean, hip + V(0, -13).rotated(lean))
	actor.bones[Cel.COAT] = root * axis
	actor.bones[Cel.TAILS] = (
		actor.bones[Cel.COAT] * Transform2D(-lean * .6 + .05 * gait * pace, Vector2.ZERO)
	)
	var nod := smoothstep(.35, .92, sin(phi * .91)) * .16 - .058 - .33 * signal_driver
	actor.bones[Cel.PROFILE] = root * axis * Transform2D(nod - .23 * run - .18 * recoil, V(0, -34))
	actor.bones[Cel.SILK] = root * axis * Transform2D(-.22 * run, V(-6, -33))
	actor.bones[Cel.SILK].x *= maxf(.13, absf(yaw))
	for arm in 2:
		var near := arm == 1
		var base := Cel.ARM if near else Cel.BACK_ARM
		var joint := axis * V(-7 if near else 8, -26)
		var carry := near and i == _owner() and _bag.blown >= WAIT
		var grip := _grip(minf(t, alarm), i, breath) if near else V(14, -67)
		if bystander:
			grip = V(24 + 2. * gait, -95 + bob) if near else V(7. - gait * 24., -58. + bob)
		var swing := gait * (1. if near else -1.)
		var dash := V(20. + 32. * swing, -83. - 18. * swing + bob)
		if carry:
			dash = V(39. + 8. * swing, -78. - 5. * swing + bob)
		elif near and bystander and actor.blown >= WAIT:
			dash = V(33. + 6. * swing, -98. + bob)
		grip = grip.lerp(dash, run)
		if not near:
			grip = grip.lerp(V(51., -133. + 6. * sin(16. * age)), signal_driver)
		if not bystander:
			grip.x *= absf(yaw)
			grip.y += 5. * (1. - absf(yaw))
		grip = grip.lerp(V(41. + 17. * arm, -6. - 3. * arm), knees)
		var elbow := _bend(joint, grip, -1., 29.7)
		if not bystander and not near:
			elbow = V(-7., -88.).lerp(elbow, maxf(run, signal_driver))
		elbow = elbow.lerp(V(16. + 10. * arm, -7. - 4. * arm), rest)
		_limb(actor, base, joint, elbow, 30., root)
		_limb(actor, base + 1, elbow, grip, 30., root)
		if near:
			actor.bones[Cel.GLOVE] = root * Transform2D(0., grip)
			if bystander:
				var angle := -.20 + .056 * sin(phi * 1.17) + .07 * run
				actor.bones[Cel.PROP] = root * Transform2D(angle, grip)
	if bystander and actor.blown < WAIT:
		var u := maxf(0., _clock - actor.blown)
		var umbrella := actor.detached.rotated_local(-side * 4.7 * u)
		umbrella.origin += V(-148. * u - 117. * u * u, -185. * u + 91. * u * u)
		actor.bones[Cel.PROP] = umbrella


func _damage() -> void:
	var tx := _bag.bones[Cel.PROP]
	if _bag.blown >= WAIT:
		# Four gloved fingers curl in front of the handle; the thumb
		# and palm are on the far side, under the brass casting.
		var glove := PackedVector2Array(
			[V(-5, -25), V(-3, -26), V(4, -26), V(5, -24), V(4, -20), V(1, -19), V(-4, -20)]
		)
		_bag.solid.draw_colored_polygon(tx * glove, Color("150c24"))
		_bag.solid.draw_line(tx * V(-4, -25), tx * V(3, -25), Color("ab6283"), .82, true)
		for x in [-3., -.6, 1.8]:
			_bag.solid.draw_line(tx * V(x, -23), tx * V(x + .5, -20), Color("63365a"), .55, true)
	var glint := smoothstep(.88, 1., sin(_clock * 2.42 + _specular))
	if glint > 0.:
		var at := tx * V(11, -12)
		var half_width := 8. * glint
		var c := Color(1., .93, .69, .85 * glint)
		_bag.solid.draw_line(at - V(half_width, 0), at + V(half_width, 0), c, .86, true)
		_bag.solid.draw_line(at - V(0, half_width * .72), at + V(0, half_width * .72), c, .62, true)
	for spot in _holes:
		var at := tx * spot
		_bag.solid.draw_circle(at, 2.75, Color("f79953"))
		_bag.solid.draw_circle(at - V(.38, .48), 2.2, Color("1d0c1a"))


func _drips(actor: Actor) -> void:
	var vinyl := actor.bones[Cel.PROP]
	# Water beads at seams, then falls almost vertically past the moving rim.
	for edge in [-59., -4., 31., 59.]:
		var at := vinyl * V(edge, -36. - 7. * pow(edge / 59., 2.))
		var t := fposmod(_clock * 1.79 + edge * .041 + actor.art.id * .19, 1.)
		var release := maxf(0., t - .48)
		at += V(-18., 168.) * release * release
		var sheen := Color("dce4ff")
		sheen.a = smoothstep(.0, .34, t) * (1. - smoothstep(.56, .90, t))
		dot(sheen, at.x, at.y, .88)
		if release > 0.:
			l(sheen, [at.x, at.y, at.x + release, at.y - release * 11.], .7)


func _draw() -> void:
	for i in range(Cel.VALISE):
		var actor := _cast[i]
		if not actor.solid.visible:
			continue
		var at := actor.feet
		var x := at.x
		var y := at.y
		var push := 0.
		for k in 3:
			var d := x - Vector3(330., 820., 1120.)[k]
			push += _power[k] * d / (1. + d * d * .00013)
		glow(at, 70., "030318df", .124)
		g(
			"09051e97",
			"28163300",
			[x - 15, y, x + 16, y, x + push + 24, y + 34, x + push - 23, y + 34]
		)
		if i >= Cel.COMMUTER and actor.blown >= WAIT:
			_drips(actor)
		for leg in 2:
			var ankle := actor.bones[Cel.BACK_BOOT + leg * 3].origin
			if ankle.y > at.y - 6.:
				glow(V(ankle.x, y), 22., "020311c9", .165)
			var u := actor.soles[leg]
			if u > .99 or actor.pace < .02:
				continue
			var c := Color("9bccff")
			c.a = (1. - u) * actor.pace
			for j in 4:
				var tip := V(
					ankle.x + (3. + u * (5. + j * 2.)) * (-1. if j % 2 else 1.),
					y - sin(u * PI) * (2. + j * 2.)
				)
				dot(c, tip.x, tip.y, .78)
			var w := 2. + u * 10.
			l(
				c,
				[
					ankle.x - w,
					y,
					ankle.x - w * .71,
					y + u,
					ankle.x,
					y + 2. * u,
					ankle.x + w * .7,
					y + u,
					ankle.x + w,
					y
				],
				.72
			)
	glow(case_at, 49., "ff342344", .74)
	glow(V(case_at.x, 1296. - case_at.y), 56., "fc273440", .33)
	if case_at.y > 613.:
		glow(V(case_at.x, 648), 40., "0b0419d0", .19)
	var gleam := smoothstep(.72, 1., sin(_clock * 2.42 + _specular))
	glass_glint(case_at + V(13, -14), 40., Color(1., .83, .28, .26 + gleam * .54))
