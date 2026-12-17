extends "res://src/ink.gd"
## Three independent figures between the door and the curb. The same
## joints drive the ink, reflected outline, muzzle hit and dropped prop.
const Cuts = preload("res://missions/new_york/sidewalk_shapes.gd")
const Wet = preload("res://missions/new_york/sidewalk.gdshader")
const BASE := [Vector2(610, 776), Vector2(852, 765), Vector2(1209, 773)]
const ORDER := [Cuts.PORTER, Cuts.READER, Cuts.LADY]
const HELD := [Vector2(0, -49), Vector2(0, 16), Vector2(-26, -10)]
const NEXT := 1.e6


class Person:
	extends Node2D
	var art: Cuts
	var paper := Node2D.new()
	var glass := Node2D.new()
	var bones: Array[Transform2D] = []
	var mesh := PackedVector2Array()
	var ground: float
	var anchor := Vector2.ZERO
	var hit_at := NEXT
	var alarm := NEXT
	var released := NEXT
	var stopped := 0.
	var direction := 1.
	var drop_pose := Transform2D.IDENTITY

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
				layer.get_canvas_item(), art.index, mesh, art.tint
			)

	func show_pose(t: float, power: bool, flash: float) -> void:
		mesh.clear()
		for piece in Cuts.COUNT:
			mesh.append_array(bones[piece] * art.vertices[piece])
		for layer in [glass, paper]:
			layer.material.set_shader_parameter("clock", t)
			layer.material.set_shader_parameter("power", float(power))
			layer.material.set_shader_parameter("flash", flash)
			layer.queue_redraw()

	func covers(at: Vector2, object: bool) -> bool:
		for i in Cuts.COUNT:
			if object != (i == Cuts.OBJECT) or art.polygons[i].is_empty():
				continue
			var p := bones[i].affine_inverse() * at
			for outline in art.polygons[i]:
				if Geometry2D.is_point_in_polygon(p, outline):
					return true
		return false

	func detach(now: float) -> void:
		if released == NEXT:
			drop_pose = bones[Cuts.OBJECT]
			released = now

	func drop(now: float) -> void:
		var elapsed := now - released
		if elapsed < 0.:
			return
		var point := drop_pose.origin
		var initial := drop_pose.get_rotation()
		match art.person:
			Cuts.LADY:
				# Wind gets under the parasol and carries it to the left.
				var u := smoothstep(0., 1.18, elapsed)
				point += Vector2(-304. * u, -39. * sin(PI * u))
				point.y = lerpf(point.y, ground - 53., u * u)
				bones[Cuts.OBJECT] = Transform2D(lerpf(initial, -1.72, u), point)
			Cuts.PORTER:
				# Pivot over the lower right brass corner.
				var hinge := Vector2(14, 35)
				var angle := 1.57 * smoothstep(.02, .54, elapsed)
				angle -= .14 * sin(PI * smoothstep(.54, .83, elapsed))
				bones[Cuts.OBJECT] = Transform2D(angle, point + hinge - hinge.rotated(angle))
			Cuts.READER:
				var u := clampf(elapsed / 1.53, 0., 1.)
				point += Vector2(-102. * u + 15. * sin(u * TAU * 1.5), -16. * sin(u * PI))
				point.y = lerpf(point.y, ground - 1.8, u)
				var angle := lerpf(initial, .02, u) + sin(u * PI * 4.) * (1. - u)
				var scale_y := .21 + .79 * absf(cos(PI * u * 2.5))
				bones[Cuts.OBJECT] = (
					Transform2D(angle, point)
					* Transform2D(Vector2.RIGHT, Vector2.DOWN * scale_y, Vector2.ZERO)
				)


var people: Array[Person] = []
var _clock := 0.
var _lights := true


func _init() -> void:
	for i in 3:
		people.append(Person.new(i))
	for i in ORDER:
		add_child(people[i])
	reset()


func reset() -> void:
	for p in people:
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


func visible_at(at: Vector2) -> int:
	if at.y < 550. or at.y > 800.:
		return -1
	for i in range(ORDER.size() - 1, -1, -1):
		var id: int = ORDER[i]
		if people[id].covers(at, false):
			return id
	return -1


func strike(at: Vector2) -> String:
	if at.y < 550. or at.y > 800.:
		return ""
	var id := visible_at(at)
	if id >= 0:
		var p := people[id]
		p.hit_at = _clock
		p.stopped = p.anchor.x
		p.detach(_clock)
		scare(at)
		return "body"
	for j in range(ORDER.size() - 1, -1, -1):
		var i: int = ORDER[j]
		if people[i].covers(at, true):
			people[i].detach(_clock)
			scare(at)
			return "metal" if i == Cuts.LADY else "wood"
	return ""


func scare(at: Vector2) -> void:
	if at.y < 458.:
		return
	for i in 3:
		var p := people[i]
		if down(i) or p.alarm < NEXT or abs(p.anchor.x - at.x) > 610.:
			continue
		p.alarm = _clock + .09 + .12 * i + p.anchor.distance_to(at) * .00045
		p.direction = 1. if p.anchor.x > at.x else -1.


func present(t: float, powered: bool, flash: float) -> void:
	_clock = t
	_lights = powered
	for i in 3:
		var p := people[i]
		_pose(p, i, t)
		p.show_pose(t, powered, flash)
	queue_redraw()


func _draw() -> void:
	for p in people:
		var x := p.anchor.x
		var y := p.anchor.y
		var offset := clampf((x - 963.) * .19, -66., 76.)
		var fall := smoothstep(.08, .76, _clock - p.hit_at)
		var space := clampf(781. + x * .004 - y, 2., 21.)
		var reach := (offset if _lights else 14.) * (1. - fall) * space / 21.
		if fall > 0.:
			glow(V(x, y), 71., Color("030417ee") * Color(1., 1., 1., fall), .157)
		p_shadow(V(x, y), reach, space)
		if p.art.person == Cuts.PORTER:
			var base := p.bones[Cuts.OBJECT] * V(0., 25.)
			glow(V(base.x, y), 34., Color("030417e3"), .145)


func p_shadow(pos: Vector2, reach: float, space: float) -> void:
	glow(pos, 59., Color("030417d4"), .129)
	var x := pos.x
	var y := pos.y
	g(
		"030316cb",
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
	return (
		a.lerp(b, .51)
		+ side * d.orthogonal().normalized() * sqrt(maxf(.6, r * r - d.length_squared() * .25))
	)


func _pose(p: Person, i: int, now: float) -> void:
	var t := minf(now, p.hit_at)
	var fall := smoothstep(.08, .76, now - p.hit_at)
	var recoil := sin(PI * smoothstep(0., .235, now - p.hit_at))
	var alert := t - p.alarm
	var run := smoothstep(.08, .54, alert)
	var fear := sin(PI * smoothstep(0., .58, alert))
	var progress := maxf(0., alert - .20)
	var dash := 176. * (progress - .24 * (1. - exp(-progress / .24)))
	var phi := t * 1.39 + i * 1.93
	var pace := 0.
	var step := 0.
	var x: float = BASE[i].x
	if i == Cuts.LADY:
		var cycle := fposmod(minf(t, p.alarm) + 4., 55.)
		var d := 0.
		if cycle < 8.:
			d = 26. * (cycle - 4.) - pow(maxf(0., cycle - 7.), 2) * 13.
			pace = 1. - smoothstep(6.7, 8., cycle)
		elif cycle < 21.:
			d = 91.
		elif cycle < 46.:
			var u := cycle - 21.
			d = 91. + 43. * (u - .46 * (1. - exp(-u / .46)))
			pace = smoothstep(0., .67, u)
		else:
			d = -104. + 26. * (cycle - 55.) - 7. * pow(cycle - 55., 2)
			pace = 1.
		x += d
		step = d * TAU / 67. + .55
	if alert >= 0.:
		if p.released >= NEXT:
			p.detach(now)
		x += dash * p.direction
		pace = lerpf(pace, 1., run)
		step += dash * TAU / 85.
	if down(i):
		x = p.stopped
	var facing := p.direction if alert >= .15 else 1.
	var right := V(facing, 0.)
	var mirror := Transform2D(right, Vector2.DOWN, Vector2.ZERO)
	var at := V(x, BASE[i].y)
	p.anchor = at
	var walk := sin(step) * pace
	var knees := smoothstep(.0, .65, fall)
	var settle := smoothstep(.30, 1., fall)
	var waver := sin(phi * 1.3)
	var offset_y := sin(phi * 2.) * .38 + 1.65 * pace * absf(cos(step)) + run * 3. + fear * 5.
	var waist := at + V(facing * (2. * walk - 3. * recoil + 7. * settle), -52. + offset_y)
	waist.y = lerpf(waist.y, at.y - 12., knees)
	for n in 2:
		var side := -1. if n == 0 else 1.
		var base := 0 if n == 0 else 3
		var hip := waist + V(side * facing * 3., 0.)
		var spread := 8. if i != Cuts.LADY else 5.
		var stride := (18. + run * 4.) * walk
		var lift_max := maxf(.0, cos(step) * side)
		var lift := (7. + run * 10.) * pace * lift_max
		var foot := at + V(facing * side * (spread * (1. - pace) + stride), -3. - lift)
		foot = foot.lerp(at + V(-facing * (29. + side * 7.), -3. - n * 3.), knees)
		var knee := _bend(hip, foot, facing, 25.1)
		knee = knee.lerp(at + V(facing * (-11. + side * 3.), -5. - n * 4.), settle)
		_limb(p, base, hip, knee, 26.)
		_limb(p, base + 1, knee, foot, 23.)
		var angle := .6 * lift_max * pace + fall * .31
		p.bones[base + 2] = Transform2D(0., foot) * mirror * Transform2D(angle, Vector2.ZERO)
	var lean := .045 + .028 * sin(phi)
	if i == Cuts.PORTER:
		lean = .36 + .20 * (.5 + .5 * sin(phi * .86))
	elif i == Cuts.READER:
		lean = -.054 + .028 * sin(phi)
	lean = lerpf(lean, .31, run) - .17 * fear - .25 * recoil
	lean = lerpf(lean, 1.585, settle)
	var body := Transform2D(0., waist) * mirror * Transform2D(lean, Vector2.ZERO)
	p.bones[Cuts.TORSO] = body
	var sway := .06 * sin(phi * 2.1) + walk * .11 + run * .26
	sway = lerpf(sway, -.07, settle)
	# Fold the coat under the body as it settles against the wet paving.
	var fold := Transform2D(V(1. - .54 * settle, 0.), Vector2.DOWN, Vector2.ZERO)
	p.bones[Cuts.HEM] = body * fold * Transform2D(sway, V(0., -9.)) * Transform2D(0., V(0., 9.))
	var nod := .037 * waver - .12 * fear
	if i == Cuts.PORTER:
		nod += .19 + .13 * sin(phi * .86)
	if i == Cuts.READER:
		nod -= .20 + .19 * sin(phi * .72)
	nod = lerpf(nod, .2 if i != Cuts.READER else -.17, settle)
	p.bones[Cuts.HEAD] = body * Transform2D(nod, V(0., -37.))
	if i == Cuts.READER and alert >= .15:
		p.bones[Cuts.HEAD] *= Transform2D.FLIP_X
	p.bones[Cuts.SCARF] = (
		body * Transform2D(-lean + .153 * sin(phi * 2.3) - .24 * run, V(-4., -32.))
	)
	var front := body * V(14., -21.)
	var rear := body * V(6., -6.)
	var prop_pose := Transform2D.IDENTITY
	if i == Cuts.LADY:
		prop_pose = Transform2D(-.228 + .043 * waver, front)
		rear = body * V(-11. - 7. * walk, -6.)
	elif i == Cuts.PORTER:
		prop_pose = Transform2D(.0, at + V(38., -37.))
		front = prop_pose * V(1., -7. - 2. * waver)
		rear = body * V(0., -3.)
	else:
		front = body * V(5., -14. + sin(phi) * 2.6)
		prop_pose = Transform2D(.08 + .06 * sin(phi * 1.4), front)
		rear = prop_pose * V(-33., -8.)
	if p.released >= NEXT:
		p.bones[Cuts.OBJECT] = prop_pose
	else:
		p.drop(now)
		var away := smoothstep(0., .23, t - p.released)
		front = front.lerp(body * V(1. - 21. * walk, -8. - 8. * pace), away)
		rear = rear.lerp(body * V(3. + 20. * walk, -10. - 9. * pace), away)
	for n in 2:
		var far := n == 0
		var start := Cuts.FAR_ARM if far else Cuts.ARM
		var arm := -6. if i != Cuts.READER else 8.
		var shoulder := body * V(-arm if far else arm, -28.)
		var wrist := rear if far else front
		wrist = wrist.lerp(at + V((31. + n * 16.) * facing, -4. - n * 4.), settle)
		var bend := -facing if i != Cuts.READER else facing
		var elbow := _bend(shoulder, wrist, bend, 16.7)
		elbow = elbow.lerp(at + V((20. + n * 8.) * facing, -4. - n * 4.), settle)
		_limb(p, start, shoulder, elbow, 17.)
		_limb(p, start + 1, elbow, wrist, 15.)
		if not far:
			p.bones[Cuts.HAND] = Transform2D(.0, wrist)
