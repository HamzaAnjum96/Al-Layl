extends "res://src/ink.gd"
## Three independent figures between the door and the curb. The same
## joints drive the ink, reflected outline, muzzle hit and dropped prop.
signal landed(kind: String, at: Vector2)
const Breeze = preload("res://src/air/breeze.gd")
const Insert = preload("res://missions/new_york/newsprint.gd")
const P = preload("res://missions/new_york/projection.gd")
const Cuts = preload("res://missions/new_york/sidewalk_shapes.gd")
const Wet = preload("res://missions/new_york/sidewalk.gdshader")
const BASE := [Vector2(509, 776), Vector2(P.DOOR_X - 83., 765), Vector2(P.DOOR_X + 241., 773)]
const ORDER := [Cuts.PORTER, Cuts.READER, Cuts.LADY]
const HELD := [Vector2(0, -49), Vector2(0, 16), Vector2(-26, -10)]
const CASE_LAND := .54
const PAPER_LAND := 1.53
const RIPPLE_LIFE := .34
const NEXT := 1.e6


class Person:
	extends Node2D
	var art: Cuts
	var paper := Node2D.new()
	var glass := Node2D.new()
	var bones: Array[Transform2D] = []
	var mesh := PackedVector2Array()
	var time := 0.
	var phase := Vector2(-1., -1.)
	# One last contact per shoe. x on paving, time of plant, intensity.
	var prints := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	var ground: float
	var anchor := Vector2.ZERO
	var hit_at := NEXT
	var alarm := NEXT
	var released := NEXT
	var stopped := 0.
	var direction := 1.
	var drop_pose := Transform2D.IDENTITY
	var grip_angle := 0.
	# Sleeve and cuff vectors at release, relative to the two shoulders.
	var grip := PackedVector2Array()
	var gust := 0.
	var hem_drag := 0.
	var rustle := 0.
	var swing := 0.
	var silk_lift := 0.
	var key := Color(0., 0., 0., 0.)
	var hem := Color(0., 0., 0., 0.)
	var prop := Color(0., 0., 0., 0.)

	func _init(who: int) -> void:
		art = Cuts.new(who)
		ground = BASE[who].y
		bones.resize(Cuts.COUNT)
		for layer in [glass, paper]:
			var mat := ShaderMaterial.new()
			mat.shader = Wet
			mat.set_shader_parameter("reflection", layer == glass)
			mat.set_shader_parameter("floor_y", ground)
			layer.material = mat
			add_child(layer)
			layer.draw.connect(_ink.bind(layer))

	func _ink(layer: Node2D) -> void:
		if not mesh.is_empty():
			RenderingServer.canvas_item_add_triangle_array(
				layer.get_canvas_item(), art.index, mesh, art.tint, art.edges
			)

	# The ink, its reflection and the shot outline share the same cloth
	# deformation. The scarf knot, coat waist and newspaper spine stay put.
	func flexible(piece: int) -> bool:
		return (
			piece == Cuts.SCARF
			or piece == Cuts.HEM
			or (piece == Cuts.OBJECT and art.person == Cuts.READER)
		)

	func fold_point(piece: int, point: Vector2) -> Vector2:
		var x := point.x
		var y := point.y
		if piece == Cuts.SCARF:
			var u := clampf(-x / 82., 0., 1.)
			var lag := time * 5.7 - u * 7.8
			var crest := sin(lag) + .44 * sin(lag * 1.67 + 1.48)
			var wake := 4.2 * sin(lag + .6) if y < 0. else -1.7 * cos(lag * .74)
			# The free end catches the gust later than the collar.
			point.y -= u * u * silk_lift
			point.y += u * (crest * (4.2 + gust * 2.5) + wake + 4. - 12. * gust)
			point.x += u * u * (2.4 * crest - 8. * gust)
		elif piece == Cuts.HEM:
			var weight := smoothstep(-3., 23., y)
			var bell := smoothstep(2., 30., -x)
			var roll := sin(time * 5.7 + x * .108 - y * .115)
			var hem := weight * (.32 + .68 * bell)
			point.x -= hem * (4.4 * hem_drag + 1.69 * roll + swing)
			point.y += hem * (-4.8 * gust + 1.7 * roll - 1.25 * swing)
		elif piece == Cuts.OBJECT:
			var loose := 1. - smoothstep(.86, PAPER_LAND, time - released)
			var fold := loose * smoothstep(0., 20., -x - 21.)
			var lip := 1. - smoothstep(-25., -6., y)
			point.x += fold * rustle * (2.5 + lip * 2.6)
			point.y -= fold * (rustle * (1.8 + lip * 2.) + lip * .86 * sin(9. * time + x * .16))
		return point

	func show_pose(t: float, flash: float) -> void:
		time = t
		mesh.clear()
		for piece in Cuts.COUNT:
			var first := mesh.size()
			if flexible(piece):
				for point in art.vertices[piece]:
					mesh.append(bones[piece] * fold_point(piece, point))
			else:
				mesh.append_array(bones[piece] * art.vertices[piece])
			# Land on the paving before meeting the reflected outline.
			# Spread soft fabric into folds, leave the loose prop alone.
			if t > hit_at + .08 and piece != Cuts.OBJECT:
				var soft := piece == Cuts.HEM or piece == Cuts.SCARF
				for j in range(first, mesh.size()):
					var depth := mesh[j].y - ground
					if soft and depth > -6.:
						mesh[j].y = ground - 36. / (12. + depth)
					else:
						mesh[j].y = minf(mesh[j].y, ground)
		# The held canopy shades her head and shoulders. The shade lifts
		# away with it once the wind takes the umbrella.
		var covered := 0.
		var canopy := Vector4.ZERO
		if art.person == Cuts.LADY:
			covered = 1. - smoothstep(0., .18, t - released)
			var near: Vector2 = bones[Cuts.OBJECT] * RIBS[0]
			var far: Vector2 = bones[Cuts.OBJECT] * RIBS[2]
			canopy = Vector4(near.x, near.y, far.x, far.y)
		# Shade the coat with the real glove, elbow and collar. Reuse
		# the same coordinates in the street reflection.
		var head := bones[Cuts.HEAD] * Vector2(0., -2.)
		var elbow := bones[Cuts.CUFF].origin
		var arm := Vector4(elbow.x, elbow.y, bones[Cuts.HAND].origin.x, bones[Cuts.HAND].origin.y)
		# Two endpoints on the live masthead cast the edge of the paper
		# across his lapel. Keep the same penumbra in the wet pavement.
		var edge := Vector4.ZERO
		if art.person == Cuts.READER:
			var top := bones[Cuts.OBJECT] * Vector2(-7., -26.)
			var foot := bones[Cuts.OBJECT] * Vector2(0., 7.)
			edge = Vector4(top.x, top.y, foot.x, foot.y)
		for layer in [glass, paper]:
			if art.person == Cuts.READER:
				layer.material.set_shader_parameter("fold", edge)
			layer.material.set_shader_parameter("head", head)
			layer.material.set_shader_parameter("forearm", arm)
			layer.material.set_shader_parameter("covered", covered)
			layer.material.set_shader_parameter("canopy", canopy)
			layer.material.set_shader_parameter("clock", t)
			layer.material.set_shader_parameter("key", key)
			layer.material.set_shader_parameter("hem", hem)
			layer.material.set_shader_parameter("prop", prop)
			layer.material.set_shader_parameter("flash", flash)
			layer.queue_redraw()

	# Pick in reverse paint order. The page can cover his coat while
	# his gloved hand remains visible in front of the page. Use the
	# already warped triangles, including both tips of the wet scarf.
	func pick(at: Vector2) -> int:
		for i in range(art.index.size() - 3, -1, -3):
			var a := mesh[art.index[i]]
			var b := mesh[art.index[i + 1]]
			var c := mesh[art.index[i + 2]]
			if Geometry2D.point_is_inside_triangle(at, a, b, c):
				return int(i >= art.prop_first and i < art.prop_limit)
		return -1

	func detach(now: float) -> void:
		if released == NEXT:
			drop_pose = bones[Cuts.OBJECT]
			grip_angle = bones[Cuts.HAND].get_rotation()
			grip.clear()
			for arm in [Cuts.FAR_ARM, Cuts.ARM]:
				grip.append(bones[arm].y * 17.)
				grip.append(bones[arm + 1].y * 15.)
			released = now

	func drop(now: float) -> void:
		var elapsed := now - released
		if elapsed < 0.:
			return
		var point := drop_pose.origin
		var initial := drop_pose.get_rotation()
		match art.person:
			Cuts.LADY:
				# The canopy catches the crosswind. Loft it over the taxi
				# and carry on over the rail until the whole hook clears.
				var lift := smoothstep(.0, .72, elapsed)
				var dx := 252. * (elapsed - .24 * (1. - exp(-elapsed / .24)))
				# Integrate the extra carry from release. Sampling the current
				# wind as a velocity for the entire flight would pull it back.
				var phase := (point.x - 800.) * Breeze.TRAVEL
				var travel := Breeze.drift(released + phase) - Breeze.drift(now + phase)
				dx += 72. * (travel - .75 * elapsed) * lift
				var pressure := Breeze.pulse(now, point.x - dx)
				var ripple := sin(elapsed * 5.2)
				point.x -= dx
				point.y -= lift * (51. + 26. * pressure + 13. * ripple)
				var tilt := -1.96 + .39 * ripple + .14 * sin(elapsed * 8.4)
				# The hook clears her hat before the wind turns the canopy over.
				point.y -= 18. * sin(PI * smoothstep(0., .68, elapsed))
				var roll := smoothstep(.24, .89, elapsed)
				bones[Cuts.OBJECT] = Transform2D(lerpf(initial, tilt, roll), point)
			Cuts.PORTER:
				# Pivot over the lower right brass corner.
				var hinge := Vector2(14, 35)
				var angle := lerpf(initial, PI * .5, smoothstep(.02, CASE_LAND, elapsed))
				angle -= .14 * sin(PI * smoothstep(CASE_LAND, .83, elapsed))
				# If he was lifting the case, the right corner starts above
				# the pavement. Land that corner before pivoting onto its side.
				var corner := drop_pose * hinge
				corner.y = ground - 2. + 27. * minf(sin(angle), 0.)
				corner.y += smoothstep(0., .36, elapsed)
				bones[Cuts.OBJECT] = Transform2D(angle, corner - hinge.rotated(angle))
			Cuts.READER:
				var u := smoothstep(0., PAPER_LAND, elapsed)
				var reach := 80. + 44. * Breeze.pulse(released, point.x)
				point += Vector2(-reach * u + 15. * sin(u * TAU * 1.5), -16. * sin(u * PI))
				point.y = lerpf(point.y, ground - 1.45, u)
				var angle := lerpf(initial, .02, u) + sin(u * PI * 4.) * (1. - u)
				var scale_y := .16 + .84 * absf(cos(PI * u * 2.5))
				scale_y *= lerpf(drop_pose.y.length(), 1., smoothstep(0., .36, elapsed))
				bones[Cuts.OBJECT] = (
					Transform2D(angle, point)
					* Transform2D(Vector2.RIGHT, Vector2.DOWN * scale_y, Vector2.ZERO)
				)


# One live bead per rib, plus a separate spray on release. The wind moves
# free droplets in street coordinates even after the umbrella leaves view.
const RIBS := [Vector2(-51, -34), Vector2(0, -33), Vector2(51, -34)]
const DRIPS := [1.39, 1.51, 1.63]
var _drips := PackedVector3Array()
var _shed := false

var people: Array[Person] = []
var inserts: Array[Insert] = [Insert.new(0), Insert.new(1)]
var _clock := 0.
var incident := preload("res://missions/new_york/avenue_light.gd").new()


func _init() -> void:
	for i in 3:
		people.append(Person.new(i))
	for i in ORDER:
		if i == Cuts.READER:
			for leaf in inserts:
				add_child(leaf)
		add_child(people[i])
	reset()


func reset() -> void:
	_drips.resize(2 * RIBS.size())
	_drips.fill(Vector3(0., 0., -1.))
	_shed = false
	for leaf in inserts:
		leaf.reset()
	for p in people:
		p.phase = Vector2(-1., -1.)
		p.prints.fill(Vector3.ZERO)
		p.hit_at = NEXT
		p.released = NEXT
		p.alarm = NEXT
		p.stopped = 0.
		p.direction = 1.
	present(0., true, 0.)


func chest(i: int) -> Vector2:
	return people[i].bones[Cuts.TORSO] * V(0., -18.)


func prop(i: int) -> Vector2:
	return people[i].bones[Cuts.OBJECT] * HELD[i]


func down(i: int) -> bool:
	return people[i].hit_at < NEXT


func _pick(at: Vector2) -> Vector2i:
	if at.y >= 550. and at.y <= 800.:
		for j in range(ORDER.size() - 1, -1, -1):
			var id: int = ORDER[j]
			var hit := people[id].pick(at)
			if hit >= 0:
				return Vector2i(id, hit)
			if id == Cuts.READER:
				for leaf in inserts:
					if leaf.hit(at):
						return Vector2i(id, 1)
	return Vector2i(-1, -1)


func visible_at(at: Vector2) -> int:
	var contact := _pick(at)
	return contact.x if contact.y == 0 else -1


func strike(at: Vector2) -> String:
	var contact := _pick(at)
	var id := contact.x
	if id < 0:
		return ""
	var p := people[id]
	if contact.y == 0 and not down(id):
		p.hit_at = _clock
		p.stopped = p.anchor.x
	p.detach(_clock)
	scare(at)
	if contact.y == 1:
		if id == Cuts.READER and inserts[0].born < 0.:
			for leaf in inserts:
				leaf.start = at
				leaf.born = _clock
		return ["metal", "wood", "paper"][id]
	return "body"


func scare(at: Vector2) -> void:
	if at.y < 458.:
		return
	for i in 3:
		var p := people[i]
		if down(i) or p.alarm < NEXT or abs(p.anchor.x - at.x) > 610.:
			continue
		p.alarm = _clock + .09 + .12 * i + p.anchor.distance_to(at) * .00045
		p.direction = 1. if p.anchor.x > at.x else -1.


func present(t: float, _powered: bool, flash: float) -> void:
	var previous := _clock
	var canopy := people[Cuts.LADY].bones[Cuts.OBJECT]
	_clock = t
	for i in 3:
		var p := people[i]
		if t >= p.alarm and p.released == NEXT:
			# Sample the grip at the actual release instant, even on a
			# dropped frame. A second shot cannot restart the throw.
			_pose(p, i, p.alarm)
			p.detach(p.alarm)
		_pose(p, i, t)
		# Keep the prop on its own trajectory after release. A hat, coat
		# and hem take different amounts of light from the low cab beam.
		p.key = incident.sample(chest(i))
		p.hem = incident.sample(p.anchor)
		p.prop = incident.sample(prop(i))
		p.show_pose(t, flash)
		if i == Cuts.READER:
			for leaf in inserts:
				leaf.present(t, p.ground, incident, flash)
		if i == Cuts.LADY:
			_catch_rain(p, canopy, previous)
		if i != Cuts.LADY and p.released < NEXT:
			var land := p.released + (CASE_LAND if i == Cuts.PORTER else PAPER_LAND)
			if previous < land and land <= t:
				landed.emit("prop_case" if i == Cuts.PORTER else "prop_news", position + prop(i))
	queue_redraw()


func _draw() -> void:
	for p in people:
		var x := p.anchor.x
		var y := p.anchor.y
		var shadow := lerpf(p.key.a, p.hem.a, .56)
		var offset := 12. * (1. - p.key.r) - 71. * shadow
		var fall := smoothstep(.08, .76, _clock - p.hit_at)
		var space := clampf(781. + x * .004 - y, 2., 21.)
		var reach := offset * (1. - fall) * space / 21.
		if fall > 0.:
			glow(V(x, y), 71., Color("030417ee") * Color(1., 1., 1., fall), .157)
		p_shadow(V(x, y), reach, space, p.hem.r)
		for n in 2:
			var boot := p.bones[Cuts.FAR_SHOE + n * 3] * V(2., 3.)
			var contact := 1. - smoothstep(.0, 8., absf(boot.y - y))
			glow(V(boot.x, y), 19., Color("04051b", .85 * contact), .145)
			var stamp := p.prints[n]
			var age := (_clock - stamp.y) / RIPPLE_LIFE
			if stamp.z > 0. and age >= 0. and age < 1.:
				var spot := V(stamp.x, y)
				_splash(spot, age, stamp.z, incident.sample(spot))
		if p.art.person == Cuts.PORTER:
			var base := p.bones[Cuts.OBJECT] * V(0., 17.)
			glow(V(base.x, y), 36., Color("030417e3"), .164)
			var corner := p.bones[Cuts.OBJECT] * V(-11., 35.)
			glow(V(corner.x, y), 16., Color("030417d3"), .23)
		elif p.art.person == Cuts.LADY:
			_runoff(p)
		elif p.art.person == Cuts.READER:
			if _clock >= p.released:
				var fold := prop(Cuts.READER)
				var contact := 1. - smoothstep(.0, 43., y - fold.y)
				var spot := V(fold.x, y)
				glow(spot, 35., Color("030417", .94 * contact), .15)
				_splash(spot, (_clock - p.released - PAPER_LAND) / RIPPLE_LIFE, .5, p.prop)
			for leaf in inserts:
				if not leaf.visible:
					continue
				var point := V(leaf.center.x, y)
				var contact := 1. - smoothstep(0., 43., y - leaf.center.y)
				glow(point, 26., Color("030417", .86 * contact), .17)
				var age: float = _clock - leaf.born - Insert.LAND[leaf.sheet]
				if age >= 0. and age < RIPPLE_LIFE:
					_splash(point, age / RIPPLE_LIFE, .32, incident.sample(point))


func _splash(sole: Vector2, u: float, speed: float, key: Color) -> void:
	if speed < .06 or u < 0. or u >= 1.:
		return
	var y := sole.y
	var x := sole.x
	var light := Color("97b3fc").lerp(key.lightened(.24), key.r)
	light.a = (.38 + .39 * speed) * (1. - u)
	var w := 3. + (8. + 3. * speed) * u
	# The short splash falls back while the two longer wave fronts expand.
	var spray := minf(1., 1.86 * u)
	l(light, [x - w, y, x - w * .7, y + u, x, y + 1.72 * u], .72)
	l(light, [x + w, y, x + w * .6, y - u, x - .8, y - 1.65 * u], .72)
	if spray >= 1.:
		return
	for i in 4:
		var hop := sin(spray * PI) * (2. + speed * float(i + 2))
		var side := -1. if i % 2 == 0 else 1.
		var tip := V(x + (2. + u * float(i + 4)) * side, y - hop)
		dot(light, tip.x, tip.y, .56)


func _catch_rain(person: Person, prev: Transform2D, previous: float) -> void:
	var t := minf(person.released, _clock)
	if _shed or t < previous:
		return
	_shed = person.released <= _clock
	var now := person.drop_pose if _shed else person.bones[Cuts.OBJECT]
	for i in RIBS.size():
		var end: Vector2 = now * RIBS[i]
		var rate: float = DRIPS[i]
		var phase := fposmod(t * rate + i * .61, 1.)
		var launch := t - phase / rate
		# A replay can start partway through the shift. Never interpolate
		# from the previous street position across a skip.
		if launch > previous and t - previous <= .2:
			# Interpolate only the instant the bead breaks free. A turn
			# or flinch on a later frame cannot drag an airborne drop.
			var start: Vector2 = prev * RIBS[i]
			var at := start.lerp(end, (launch - previous) / (t - previous))
			_drips[i] = Vector3(at.x, at.y, launch)
		if _shed:
			_drips[i + RIBS.size()] = Vector3(end.x, end.y, t)


func _runoff(person: Person) -> void:
	if not _shed:
		var tint := Color("adc7fd").lerp(person.prop.lightened(.34), person.prop.r)
		for i in RIBS.size():
			var u := fposmod(_clock * DRIPS[i] + i * .61, 1.)
			var at: Vector2 = person.bones[Cuts.OBJECT] * RIBS[i]
			var bead := smoothstep(.34, 1., u)
			if bead > .0:
				dot(Color(tint, .91 * bead), at.x, at.y + bead, .86 * bead)
	for k in _drips.size():
		var cast := _drips[k]
		var age := _clock - cast.z
		if age < .0 or age > .60:
			continue
		var launch := V(cast.x, cast.y)
		var speed := V(8., 12.)
		if k >= RIBS.size():
			speed = V(-73. + 21. * (k - RIBS.size()), -23. - 13. * (k % 3))
		var height := maxf(0., person.ground - launch.y)
		var hit := (sqrt(speed.y * speed.y + 3600. * height) - speed.y) / 1800.
		var flight := minf(hit, age)
		var at := launch + speed * flight
		at.x += 61. * Breeze.displacement(cast.z + flight, flight, launch.x)
		at.y += 900. * flight * flight
		if age > hit + .16:
			continue
		var light := incident.sample(at)
		if age < hit:
			var tint := Color("98baff").lerp(light.lightened(.27), light.r)
			var tail := (speed + V(61. * Breeze.flow(_clock, launch.x), 1800. * age)) * .009
			l(Color(tint, .59), [at.x - tail.x, at.y - tail.y, at.x, at.y], .72)
			dot(Color(tint, .88), at.x, at.y, .63)
		else:
			_splash(at, (age - hit) / .16, .14, light)


func p_shadow(pos: Vector2, reach: float, space: float, strength: float) -> void:
	glow(pos, 59., Color("030417d4"), .129)
	var x := pos.x
	var y := pos.y
	g(
		Color("030316", .30 + .62 * strength),
		"0b0b2000",
		[x - 14, y, x + 14, y, x + reach + 18, y + space, x + reach - 19, y + space]
	)


# Two rigid bones meet at the bend; cuffs and boots never scale separately
# from the visible outer sleeve. Aim follows the same transform array.
func _limb(p: Person, index: int, a: Vector2, b: Vector2, unit: float) -> void:
	var axis := (b - a) / unit
	p.bones[index] = Transform2D(axis.orthogonal().normalized(), axis, a)


func _bend(a: Vector2, b: Vector2, side: float, r: float) -> Vector2:
	var d := b - a
	# Ease through full extension rather than popping the knee at lockout.
	var flex := r * r - d.length_squared() * .25
	var bend := sqrt(.55 + .5 * (flex + sqrt(flex * flex + 144.)))
	return a.lerp(b, .51) + side * d.orthogonal().normalized() * bend


# Return ankle displacement and shoe angle. The ground stroke is exactly
# linear in distance. The airborne foot rolls off the toe and the heel
# settles with zero vertical speed. Keep both ends position-continuous.
func _stride(phase: float, length: float, sprint: bool) -> Vector3:
	var stance := .415 if sprint else .5
	var u := maxf(phase - stance, 0.) / (1. - stance)
	var arc := sin(PI * u)
	var lift := arc * arc * (1. + .38 * cos(PI * u))
	var x := length * (stance * .5 - phase + smoothstep(0., 1., u))
	var angle := (.29 + .58 * cos(PI * u)) * lift
	return Vector3(x, -lift * (16. if sprint else 4.8), angle)


# The sole stays planted throughout the ground stroke. Interpolate the
# time it arrived so a late frame doesn't delay the first crest.
func _plant(p: Person, leg: int, phase: float, running: bool, now: float) -> void:
	var last := p.phase[leg]
	p.phase[leg] = phase
	if phase < 0. or last - phase < .5 or now <= p.time or now - p.time > .2:
		return
	var when := now - (now - p.time) * phase / (1. + phase - last)
	var sole := p.bones[Cuts.FAR_SHOE + leg * 3] * V(2., 3.)
	p.prints[leg] = Vector3(sole.x, when, 1. if running else .42)


func _pose(p: Person, i: int, now: float) -> void:
	var t := minf(now, p.hit_at)
	var fall := smoothstep(.08, .76, now - p.hit_at)
	var recoil := sin(PI * smoothstep(0., .235, now - p.hit_at))
	var alert := t - p.alarm
	var run := smoothstep(.08, .54, alert)
	var fear := sin(PI * smoothstep(0., .58, alert))
	# Three silhouettes before the sprint. The guest ducks her chin
	# under the departing canopy, the porter springs back from the
	# case and the reader shields his hat. This is the original alarm
	# clock, so a second shot cannot interrupt the recovery.
	var flinch := smoothstep(.10, .33, alert) * (1. - smoothstep(.33, .66, alert))
	var shield := smoothstep(.25, .45, alert) * (1. - smoothstep(.45, .79, alert))
	var retreat := smoothstep(.23, .49, alert) * (1. - smoothstep(.49, .89, alert))
	var progress := maxf(0., alert - .20)
	var dash := 176. * (progress - .24 * (1. - exp(-progress / .24)))
	var phi := t * 1.39 + i * 1.93
	var pace := 0.
	var step := 0.
	var x: float = BASE[i].x
	if i == Cuts.LADY:
		var cycle := fposmod(minf(t, p.alarm) + 3., 66.)
		var d := 0.
		if cycle < 9.:
			d = 21. * cycle - 92. - pow(maxf(0., cycle - 8.), 2) * 10.5
			pace = 1. - smoothstep(8., 9., cycle)
		elif cycle < 17.:
			d = 86.5
		elif cycle < 48.:
			var u := cycle - 17.
			# Clear both extended edges, including the trailing scarf,
			# before the loop returns to the river end of the sidewalk.
			d = 86.5 + 48. * (u - .46 * (1. - exp(-u / .46)))
			pace = smoothstep(0., .67, u)
		else:
			# Match the eastbound pace on re-entry. Ease to 21 units/s
			# over the final two seconds before the first frame repeats.
			var lead := 66. - cycle
			d = -92. - 48. * lead + 27. * (1. - pow(maxf(0., 1. - lead * .5), 2))
			pace = 1.
		x += d
		# At the pause both feet are already in their resting positions.
		step = (d - 86.5) * TAU / 40. + PI * .5
	x += dash * p.direction
	if down(i):
		x = p.stopped
	# Eyes lead the turn, then the shoulders, then the hips. Retain volume
	# through the pivot. The spine never scales through zero.
	var facing := -1. if i == Cuts.READER else 1.
	var look := lerpf(facing, p.direction, smoothstep(.0, .206, alert))
	var turn := smoothstep(.048, .324, alert)
	var yaw := lerpf(facing, p.direction, turn)
	var hips := lerpf(facing, p.direction, smoothstep(.11, .38, alert))
	var travel := smoothstep(.15, .39, alert)
	var at := V(x, BASE[i].y)
	p.anchor = at
	var walk := sin(step) * pace
	var sprint := dash * TAU / 85. + (.36 if p.direction > 0. else -.14) * TAU
	var pump := sin(sprint - .24)
	var shift := lerpf(walk, p.direction * sin(sprint), travel)
	var knees := smoothstep(.0, .65, fall)
	var settle := smoothstep(.30, 1., fall)
	var waver := sin(phi * 1.3)
	var idle := 1. - maxf(fall, smoothstep(0., .27, alert))
	var gust := Breeze.pulse(now, x)
	p.gust = gust * (1. - fall)
	p.hem_drag = p.gust
	p.swing = (1. - fall) * (1.4 * pace * idle + 3.65 * run * yaw)
	# The last step in the wind loads the umbrella-side shoulder,
	# then the scarf snaps past her back as she lets go.
	var brace := smoothstep(.43, .94, t) * (1. - smoothstep(1., 1.63, t)) * idle
	p.silk_lift = (10. * retreat + 4. * brace) * (1. - fall)
	# The porter dips before he pulls and again as the case lands.
	var port := fposmod(t + 1.1, 6.45)
	var heave := smoothstep(1.6, 2.28, port) * (1. - smoothstep(3.2, 3.77, port)) * idle
	# The handle sticks. He draws back once, the case catches on
	# its brass shoe, then he gives it one shorter tug.
	var catch := smoothstep(2.12, 2.40, port) * (1. - smoothstep(2.40, 2.79, port)) * idle
	var pull := smoothstep(2.41, 2.88, port) * (1. - smoothstep(2.95, 3.42, port)) * idle
	heave += .31 * pull - .30 * catch
	var dip := smoothstep(1., 1.59, port) * (1. - smoothstep(1.59, 2.18, port))
	dip += .68 * smoothstep(3.46, 3.83, port) * (1. - smoothstep(3.83, 4.46, port))
	dip *= idle
	# A passing glance over the masthead, followed by a quick shake
	# of the damp fold. His eyeline leads the movement of the paper.
	var read := fposmod(t + .65, 7.2)
	var glance := smoothstep(2.41, 2.94, read) * (1. - smoothstep(4.68, 5.25, read)) * idle
	var lower := smoothstep(2.57, 3.15, read) * (1. - smoothstep(4.45, 5.05, read)) * idle
	# A small preparatory fold precedes the full page shake.
	var pinch := smoothstep(.88, 1.22, read) * (1. - smoothstep(1.33, 1.85, read)) * idle
	# A quick time check between looking down the street and snapping
	# the damp pages straight. The eyes arrive before the wrist.
	var watch := smoothstep(3.08, 3.53, read) * (1. - smoothstep(3.78, 4.34, read)) * idle
	var chin := smoothstep(2.96, 3.42, read) * (1. - smoothstep(3.87, 4.39, read)) * idle
	var flick := smoothstep(4.89, 5.25, read) * (1. - smoothstep(5.25, 5.72, read)) * idle
	p.rustle = .91 * pinch + 1.32 * flick + .44 * gust + .13 * sin(5. * t)

	# Load weight on the support leg before pushing off. The shoulder
	# swing and coat tail trail the contact by different amounts.
	var bounce := lerpf(1.65 * walk * walk, 1.9 * cos(2. * (sprint + .23)), travel)
	var offset_y := sin(phi * 2.) * .38 + bounce + run * 3. + fear * 5.
	var waist := at + V(1.35 * shift + p.direction * (-3. * recoil + 7. * settle), -52. + offset_y)
	if i == Cuts.LADY:
		waist += V(-1.5 * brace, 1.4 * brace + 4. * flinch)
	elif i == Cuts.PORTER:
		# Squat over the handhold so his weight takes the load.
		waist += V(3. * idle - 1.6 * heave + 2.2 * dip, 3.5 * idle + 3.75 * dip - .7 * heave)
		waist += V(-2.3 * pull + 1.46 * catch - 2. * flinch, 2.24 * catch - 1.67 * pull - 3.2 * flinch)
	elif i == Cuts.READER:
		waist += V(-1.18 * pinch, 1.6 * retreat)
		waist += V(2.5 * lower - 1.7 * flick, .57 * sin(phi)) * idle
	waist.y = lerpf(waist.y, at.y - 12., knees)
	for n in 2:
		var side := -1. if n == 0 else 1.
		var base := 0 if n == 0 else 3
		var hip := waist + V(side * 3., 0.)
		var spread := 10. if i == Cuts.LADY else 8.
		var phase := fposmod(step / TAU + .25 + n * .5, 1.)
		var stride := _stride(phase, 40., false)
		stride = Vector3(side * spread, 0., 0.).lerp(stride, pace)
		var push := fposmod(sprint / TAU + .25 + n * .5, 1.)
		var bolt := _stride(push, 85., true)
		bolt.x *= p.direction
		bolt.z *= p.direction
		stride = stride.lerp(bolt, travel)
		var foot := at + V(stride.x, -3. + stride.y)
		foot = foot.lerp(at + V(-p.direction * (29. + side * 7.), -3. - n * 3.), knees)
		var heel_roll := 0.
		if i == Cuts.PORTER and n == 0:
			# Roll the back heel around its planted toe before solving the
			# knee. Once the shoe lifts, only the running stride rotates it.
			heel_roll = (.19 * dip + .25 * catch) * (1. - knees) * (1. - travel)
			var tip := V(10., 3.)
			foot += tip - tip.rotated(heel_roll)
		var knee := _bend(hip, foot, hips, 25.1)
		knee = knee.lerp(at + V(p.direction * (-11. + side * 3.), -6. - n * 4.), settle)
		# The forward knee catches the fall before the coat settles.
		knee.y = minf(knee.y, at.y - 6.)
		_limb(p, base, hip, knee, 26.)
		_limb(p, base + 1, knee, foot, 23.)
		var angle := stride.z + p.direction * fall * .31 + heel_roll
		var toe := lerpf(facing, p.direction, smoothstep(.09 + n * .07, .33 + n * .07, alert))
		var ankle := Transform2D(angle, foot)
		p.bones[Cuts.FAR_HEEL + n] = ankle
		p.bones[base + 2] = ankle * Transform2D(Vector2.RIGHT * toe, Vector2.DOWN, Vector2.ZERO)
		# No heel strike during a pivot, at rest or when a hit freezes gait.
		var beat := -1.
		if not down(i):
			if travel >= 1.:
				beat = push
			elif alert < 0. and pace >= 1.:
				beat = phase
		_plant(p, n, beat, travel >= 1., now)
	var lean := .045 + .028 * sin(phi)
	if i == Cuts.PORTER:
		lean = .53 + .042 * sin(phi) + .092 * dip - .16 * heave
	elif i == Cuts.READER:
		lean = -.04 + .022 * sin(phi) + .085 * lower - .09 * flick - .145 * chin
	else:
		lean += .094 * brace
	lean = lerpf(lean, .31 * p.direction, run)
	if i == Cuts.PORTER:
		lean -= .28 * flinch
	elif i == Cuts.LADY:
		lean += .22 * flinch
	lean += -.14 * fear * facing - .25 * recoil * p.direction - .038 * shift
	lean = lerpf(lean, 1.585 * p.direction, settle)
	var breadth := 1. + .15 * (1. - yaw * yaw)
	var shoulders := Transform2D(Vector2.RIGHT * breadth, Vector2.DOWN, Vector2.ZERO)
	var body := Transform2D(lean, waist) * shoulders
	p.bones[Cuts.TORSO] = body
	var sway := .06 * sin(phi * 2.1) + shift * .11 + run * p.direction * .23
	sway = lerpf(sway, -.07 * p.direction, settle)
	# Fold the coat under the body as it settles against the wet paving.
	var fold := Transform2D(V(1. - .54 * settle, 0.), Vector2.DOWN, Vector2.ZERO)
	p.bones[Cuts.HEM] = body * fold * Transform2D(sway, V(0., -9.)) * Transform2D(0., V(0., 9.))
	var nod := .037 * waver - .12 * fear
	if i == Cuts.LADY:
		nod += -.33 * brace + .29 * flinch - .15 * retreat
	elif i == Cuts.READER:
		nod += -.13 * pinch + .24 * flinch
	if i == Cuts.PORTER:
		nod += (.082 + .084 * sin(phi) - .41 * heave + .12 * dip) * idle
	if i == Cuts.READER:
		nod += (-.23 - .054 * sin(phi * 1.95) + .38 * glance - .087 * flick - .66 * chin) * idle
	nod += .11 * (look - yaw) - run * (.17 * look - .044 * pump)
	nod = lerpf(nod, .2 * p.direction, settle)
	var head := body * Transform2D(nod, V(1.8 * (look - yaw), -37.))
	p.bones[Cuts.HEAD] = head
	p.bones[Cuts.PROFILE] = head * Transform2D(Vector2.RIGHT * look, Vector2.DOWN, Vector2.ZERO)
	var hat_shift := -.95 if i == Cuts.LADY else .68
	p.bones[Cuts.CROWN] = (
		head * Transform2D(.085 * (facing - look), V(hat_shift * (look - facing), 0.))
	)
	if i == Cuts.PORTER:
		p.bones[Cuts.BRIM] = head * Transform2D(Vector2.RIGHT * look, Vector2.DOWN, Vector2.ZERO)
	elif i == Cuts.LADY:
		p.bones[Cuts.CHIGNON] = head * Transform2D(0., V(10. * (1. - look), 1.3 * fear))
		# The silk first slackens, then trails behind as she outruns
		# the crosswind. It passes behind the coat on the way down.
		var trail := smoothstep(.16, .81, alert) if p.direction < 0. else 0.
		var length := 1. - .24 * trail - .46 * sin(PI * trail)
		var pitch := .045 * sin(phi * 2.3) + .16 * run - .14 * fall - 2.98 * trail
		p.bones[Cuts.SCARF] = (
			Transform2D(pitch, body * V(-4. * yaw, -32.))
			* Transform2D(V(length, 0.), Vector2.DOWN, Vector2.ZERO)
		)
	var front := body * V(14., -21.)
	var rear := body * V(6., -6.)
	var prop_pose := Transform2D.IDENTITY
	var wrist_turn := 0.
	if i == Cuts.LADY:
		# Pull the crook to the lapel. The ribs and cast shade follow.
		front += V(-2.27 * gust - 4.6 * brace, -3.42 * gust - 1.4 * brace)
		prop_pose = Transform2D(-.187 + .044 * waver - .111 * gust + .24 * brace, front)
		rear = body * V(-11. - 7. * walk, -6.)
	elif i == Cuts.PORTER:
		var foot := V(-13., 35.)
		var angle := -.235 * heave
		prop_pose = Transform2D(angle, at + V(38., -37.) + foot - foot.rotated(angle))
		front = prop_pose * V(1., -7.)
		rear = body * V(-9., -7.)
	else:
		front = body * V(-2.8 - 2.3 * lower, -13. + sin(phi) * 1.17 + 8.4 * lower - 3.54 * flick)
		prop_pose = Transform2D(.027 + .049 * sin(phi * 1.4) - .27 * lower + .154 * flick + .11 * pinch, front)
		# The far hand takes the full weight. Roll the paper about that
		# pinch point, keeping the wrist and the printed face registered.
		var hold := V(-30. + 8. * lower, -6.)
		var sling := smoothstep(3., 3.53, read) * (1. - smoothstep(3.97, 4.45, read)) * idle
		rear = (prop_pose * hold).lerp(body * V(-15., 1.8), sling)
		hold = hold.lerp(V(-6., -4.), sling)
		var original := prop_pose.get_rotation()
		var tilt := original - sling * 1.09
		var narrow := 1. - .37 * sling
		prop_pose = Transform2D(tilt, rear) * Transform2D(
			Vector2.RIGHT, Vector2.DOWN * narrow, V(-hold.x, -hold.y * narrow)
		)
		var roll := sin(PI * watch)
		front = front.lerp(body * V(-19., -24. + .75 * sin(read * 10.)), watch)
		front += body.basis_xform(V(3.4 * roll, -1.7 * roll))
		wrist_turn = lerpf(original, .42, watch) + .21 * roll
	if p.released >= NEXT:
		p.bones[Cuts.OBJECT] = prop_pose
	else:
		p.drop(now)
	var away := smoothstep(0., .27, now - p.released)
	var uncurl := smoothstep(.032, .30, now - p.released)
	for n in 2:
		var far := n == 0
		var start := Cuts.FAR_ARM if far else Cuts.ARM
		var arm := -6. if i != Cuts.READER else 8.
		if i == Cuts.PORTER:
			arm = lerpf(5., arm, away)
		var shoulder := body * V(-arm if far else arm, -28.)
		var wrist := rear if far else front
		var elbow := _bend(shoulder, wrist, -facing, 16.7)
		# Let go, draw the hands in to brace, then drive the elbows
		# opposite the knees. Keep both segments rigid while sprinting.
		var beat := pump if far else -pump
		var back := .36 - .98 * beat * run
		var fore := lerpf(.58, 1.58 - back, run)
		# The porter throws his weight backwards with both hands out.
		# The reader raises the near forearm almost to his brim. Bend
		# links at the joints so the sleeve never scales to do this.
		if i == Cuts.PORTER:
			back -= .53 * shield
			fore += (.66 if far else .88) * shield
		elif i == Cuts.READER and not far and shield > 0.:
			# The cuff doubles back once the hand reaches the hat.
			# Use the turned head to find the brim from either side.
			var target := head * V(13. * p.direction, -9.)
			var joint := _bend(shoulder, target, -p.direction, 16.2)
			var upper := (joint - shoulder).angle() - PI * .5
			var lower_link := (target - joint).angle() - PI * .5
			back = lerp_angle(back, upper * p.direction, shield)
			fore = lerp_angle(fore, -lower_link * p.direction, shield)
		elif i == Cuts.LADY and not far:
			back += .43 * shield
			fore += 1.29 * shield
		var spread := (1. - yaw * yaw) * (-.70 if far else .70)
		var swing := shoulder + Vector2.DOWN.rotated(back * yaw) * 16.7
		var glove := swing + Vector2.DOWN.rotated(-fore * yaw - spread) * 15.6
		if away >= 1. and uncurl >= 1.:
			elbow = swing
			wrist = glove
		elif p.released < NEXT:
			# Blending joint positions pinches sleeves shut. Rotate the
			# two links from the actual grip, with the wrist trailing.
			elbow = shoulder + p.grip[2 * n].slerp(swing - shoulder, away)
			wrist = elbow + p.grip[2 * n + 1].slerp(glove - swing, uncurl)
		wrist = wrist.lerp(at + V((31. + n * 16.) * p.direction, -4. - n * 4.), settle)
		elbow = elbow.lerp(at + V((20. + n * 8.) * p.direction, -4. - n * 4.), settle)
		_limb(p, start, shoulder, elbow, 17.)
		_limb(p, start + 1, elbow, wrist, 15.)
		if not far:
			var grip := prop_pose.get_rotation()
			if i == Cuts.READER:
				grip = wrist_turn
			if p.released < NEXT:
				grip = lerpf(p.grip_angle, .0, uncurl)
			p.bones[Cuts.HAND] = Transform2D(grip, wrist)
			# The last fingertips brush the departing object, then fold
			# inward as the arm tightens into a sprint.
			var open := sin(PI * smoothstep(0., .32, now - p.released))
			var release_angle := -.29 if i == Cuts.LADY else .57
			if i == Cuts.READER:
				release_angle = 1.13
			p.bones[Cuts.FINGERS] = (
				p.bones[Cuts.HAND] * Transform2D(release_angle, Vector2.ZERO)
				* Transform2D(Vector2.RIGHT, Vector2.DOWN * open, Vector2.ZERO)
			)
