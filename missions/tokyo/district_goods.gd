extends "res://src/batch/plane.gd"
## Small, breakable planes. Opening a single lamp circuit or fracturing
## the glazing must not rebuild the whole block in the middle of a shot.
const Breeze = preload("res://src/air/breeze.gd")
const FRACTURE := preload("res://missions/new_york/fracture.gd")
const GLAZE := preload("res://missions/tokyo/yatai_glaze.gdshader")
const INK := "0b0c23"
const SODA := [1378, 1444]
const CAN_SCALE := Vector2(.766, .728)
const BOTTLES := [988, 996, 1049, 1057, 1188, 1196, 1259, 1267]
const LAMPS := [965, 1330]
const DYE := ["033983", "d10e4c", "102245", "f5801b", "037abf", "f13634", "008770", "531f4a"]
var _clock := 0.
var _glazes: Array[ShaderMaterial] = []
var _release := PackedFloat64Array([INF, INF])
var _angles := PackedFloat64Array([0., 0.])
var _broken := {}
var _slots: Array[Vector2i] = []
var _cracks: Array[Node2D] = []
var _props: Array[Node2D] = []
var _spills: Array[Spill] = []


# A single, replayable discharge per machine. The mission clock freezes with pause.
class Spill:
	extends "res://src/ink.gd"
	const FLOOR_Y := 764.
	const CONTACT := .4
	const REST := 1.84
	var origin: Vector2
	var hole: Vector2
	var dye: Color
	var speed: float
	var started: float
	var age := 0.
	var puncture := INF

	func fire(t: float, at: Vector2, machine: int) -> void:
		started = t
		origin = V(SODA[machine] + 29, 741)
		hole = at
		speed = 167. if machine == 0 else 148.
		dye = Color("e13865" if machine == 0 else "19b3dc")
		age = 0.
		puncture = INF
		show()
		queue_redraw()

	func present(t: float) -> void:
		if not visible:
			return
		var end := maxf(REST, puncture + .65) if puncture < INF else REST
		var next := clampf(t - started, 0., end)
		if age != next:
			age = next
			queue_redraw()

	func can_at(t: float) -> Vector2:
		t = minf(t, REST)
		# Tangential speed carries across each contact. Vertical speed
		# reverses and loses energy until only rolling friction remains.
		var flight := minf(CONTACT, t)
		var h := (CONTACT - flight) * (57.5 + 430. * flight)
		var b := t - CONTACT
		if b >= 0.:
			h = 430. * (b * (.3 - b) if b < .3 else maxf(0., (b - .3) * (.44 - b)))
		var drag := maxf(b - .44, 0.)
		return V(origin.x - speed * (t - .5 * drag * drag), FLOOR_Y - h)

	func _spray(at: Vector2, t: float, crash: bool) -> void:
		if t < 0. or t > .65:
			return
		for i in 19:
			var v := t - .007 * (i % 9)
			if v <= 0.:
				continue
			var vx := -170. + float(i * 73 % 267)
			var vy := -42. - float(i * 29 % 117)
			var d := at + V(vx, vy + 422. * v) * v
			if d.y > FLOOR_Y + 4.:
				continue
			var tint := Color("ffe2a8" if crash and i % 3 == 0 else "9fefff")
			tint.a = .96 * (1. - smoothstep(.05, .51, v))
			draw_line(d, d + V(vx, vy + 844. * v) * .014, tint, 1. + float(i % 3) * .39, true)

	func _draw() -> void:
		var can := can_at(age)
		var gap := FLOOR_Y - can.y
		var wet := age - CONTACT
		var t := clampf(wet, 0., .65)
		if age < .31:
			glow(hole, 58., Color(.68, .93, 1., 1. - age / .31), .72)
		_spray(hole, age, true)
		if puncture < INF:
			_spray(can_at(puncture), age - puncture, false)
		_spray(can_at(CONTACT), wet, false)
		if wet > 0.:
			draw_set_transform(can_at(CONTACT) + V(0, 5), 0, V(1., .16))
			glow(Vector2.ZERO, 53. * smoothstep(0., .27, t), "3972bb94")
			for i in 2:
				var r := t - .12 * i
				if r > 0.:
					draw_arc(
						Vector2.ZERO,
						2. + r * 58.,
						-.7,
						5.6,
						40,
						Color(.54, .83, 1., .85 - .85 * t / .65),
						1.6,
						true
					)
		draw_set_transform(V(can.x, FLOOR_Y + 5.), 0., V(1., .18))
		glow(Vector2.ZERO, 22., Color(.019, .013, .097, .88 - .013 * gap))
		draw_set_transform(V(can.x, FLOOR_Y + 10. + gap), 0., V(1., .62))
		glow(Vector2.ZERO, 12., Color(dye, .55), .8)
		box(Color(dye, .31), -6, -2, 12, 2)
		box(Color(dye, .28), -4, 1, 10, 2)
		box("89e0ff5e", -5, 4, 7, 1)
		# Airborne tumble settles to a roll, with the label turning under a fixed highlight.
		var turn := (origin.x - can.x) * .145
		draw_set_transform(can, -minf(age / .7, 1.) * TAU + .12 * sin(turn))
		box("151031", -8, -5, 16, 10)
		g(dye.lightened(.23), dye.darkened(.55), [-6, -4, 6, -4, 6, 4, -6, 4])
		var stripe := 2. * sin(turn)
		p("ffefc6", [-5, stripe + 1, -1, stripe - 2, 4, stripe - 1, 0, stripe + 2])
		box("aad6ef", -8, -4, 2, 8)
		box("459fd8", 6, -4, 2, 8)
		box("f7ffff", -7, -3, 14, 1)
		if puncture < INF:
			dot("fcd4be", 0, 1, 2.05)
			dot("0c0a21", .6, .7, 1.86)


class Pane:
	extends Node2D
	var cut: FRACTURE
	var warm: float

	func _draw() -> void:
		cut.paint(get_canvas_item(), warm, .23)


class Prop:
	extends "res://src/batch/plane.gd"
	var art: Callable

	func _paint_plane() -> void:
		art.call()


func _ready() -> void:
	# Each pair catches a different downlight on the lacquer.
	for i in 4 + (BOTTLES.size() >> 1):
		var part := Prop.new()
		part.art = _paint.bind(part, i)
		if i < 4:
			var mat := ShaderMaterial.new()
			mat.shader = GLAZE
			mat.set_shader_parameter("paper", i >= 2)
			mat.set_shader_parameter("column", LAMPS[i - 2] if i >= 2 else SODA[i])
			part.material = mat
			_glazes.append(mat)
		add_child(part)
		_props.append(part)
	for i in SODA.size():
		var can := Spill.new()
		add_child(can)
		can.hide()
		_spills.append(can)


func fixtures() -> Vector4:
	return Vector4(
		float(not _broken.has(2)),
		float(not _broken.has(3)),
		float(not _broken.has(0)),
		float(not _broken.has(1))
	)


func present(t: float, pan := Vector2.ZERO, reduced := false) -> void:
	_clock = t
	for mat in _glazes:
		mat.set_shader_parameter("pan", pan)
		mat.set_shader_parameter("clock", 0. if reduced else t)
	for can in _spills:
		can.present(t)
	for i in LAMPS.size():
		if _release[i] < INF:
			_fall(i, t - _release[i])
		else:
			var hook := V(LAMPS[i], 586)
			var sway := 0. if reduced else .104 * Breeze.pulse(t - .24, hook.x)
			_angles[i] = sway
			_props[i + 2].transform = Transform2D(sway, hook - hook.rotated(sway))


func _fall(i: int, age: float) -> void:
	# A released paper shade crumples against the far edge of the counter.
	var pivot := V(LAMPS[i], 633)
	var turn := 1. if i else -1.
	var dt := minf(age, .45)
	var base := minf(72., 32. + 490. * dt * dt)
	var fold := smoothstep(.28, .43, dt)
	var size := V(1. + fold * .05, 1. - fold * .61)
	# Preserve the cut pose so the cord does not snap back to vertical.
	var swing := V(0, 47).rotated(_angles[i]) - V(0, 47)
	var travel := V(turn * dt * 8., base - size.y * 32. - 4. * fold)
	var pose := Transform2D(_angles[i] + turn * dt * .77, size, 0., pivot + swing + travel)
	pose.origin -= pose.basis_xform(pivot)
	_props[i + 2].transform = pose


func reset() -> void:
	_clock = 0.
	_release.fill(INF)
	_angles.fill(0.)
	_slots.clear()
	for i in LAMPS.size():
		_props[i + 2].transform = Transform2D.IDENTITY
	for can in _spills:
		can.hide()
	for chip in _cracks:
		chip.queue_free()
	_cracks.clear()
	if not _broken.is_empty():
		_broken.clear()
		for mat in _glazes:
			mat.set_shader_parameter("lit", true)
		for part in _props:
			part.queue_redraw()


func _chip(at: Vector2, lit: bool) -> void:
	var pane := Pane.new()
	pane.position = at
	pane.warm = float(lit)
	pane.cut = FRACTURE.new(Vector2.ZERO, hash(at))
	add_child(pane)
	_cracks.append(pane)


func _hit(id: int, part: int) -> void:
	if not _broken.has(id):
		_broken[id] = true
		if id < 4:
			_glazes[id].set_shader_parameter("lit", false)
		_props[part].queue_redraw()


func _vending(at: Vector2) -> String:
	for can in _spills:
		if can.visible and at.distance_squared_to(can.can_at(can.age)) < 90.:
			if can.puncture == INF:
				can.puncture = _clock - can.started
			return "metal"
	for i in SODA.size():
		if Rect2(SODA[i], 630, 65, 134).has_point(at):
			if not _broken.has(i):
				_spills[i].fire(_clock, at, i)
				_hit(i, i)
			var glazed := at.y < 706
			if glazed:
				_chip(at, false)
				var point := (at - V(SODA[i], 630)) / CAN_SCALE
				var slot := Vector2i(
					floori((point.x - 8.) / 8.) + 8 * i, floori((point.y - 10.) / 30.)
				)
				if (
					slot.x >= 8 * i
					and slot.x < 8 * (i + 1)
					and slot.y >= 0
					and slot.y <= 2
					and not slot in _slots
				):
					_slots.append(slot)
					_props[i].queue_redraw()
			return "glass" if glazed else "metal"
	return ""


func counter_light(counter: Vector3) -> void:
	var circuit := Vector4(counter.x, counter.x, counter.z, counter.z)
	var paper := fixtures()
	for i in 4:
		var bounce := counter.y if i == 1 or i == 2 else paper[i >> 1]
		var power := .78 * circuit[i] + .22 * bounce
		_props[4 + i].modulate = Color("413e77").lerp(Color.WHITE, power)


func strike(at: Vector2) -> String:
	var material_hit := _vending(at)
	if not material_hit.is_empty():
		return material_hit
	for i in LAMPS.size():
		var local := _props[i + 2].transform.affine_inverse() * at
		if _release[i] == INF and Rect2(LAMPS[i] - 4, 586, 8, 16).has_point(local):
			_release[i] = _clock
			_hit(i + 2, i + 2)
			return "rope"
		if Rect2(LAMPS[i] - 16, 602, 32, 61).has_point(local):
			_hit(i + 2, i + 2)
			return "paper"
	for i in BOTTLES.size():
		if Rect2(BOTTLES[i], 684, 7, 20).has_point(at):
			if _broken.has(10 + i):
				return "wood"
			_hit(10 + i, 4 + (i >> 1))
			return "glass"
	return ""


func _paint(part: Prop, id: int) -> void:
	if id < 2:
		part.place(V(SODA[id], 630), 0., CAN_SCALE)
		_machine(part, id)
	elif id < 4:
		_lantern(part, LAMPS[id - 2], _broken.has(id))
	else:
		part.place(V(0, 704), 0., V(.72, .72))
		var first := (id - 4) * 2
		for i in [first, first + 1]:
			_bottle(part, BOTTLES[i] / .72, i)


func _bottle(a: Prop, x: float, i: int) -> void:
	var y := -29 + i % 3 * 3
	var tint := ["1a1929", "6f211f", "41332a", "431528", "5e2024"][i % 5] as String
	if _broken.has(10 + i):
		a.p(tint, [x, -7, x + 2, -5, x + 4, -2, x + 9, -9, x + 9, 0, x, 0])
		a.l("ffe494", [x + 4, -3, x + 9, -9], .7)
		a.p("dc8b38", [x + 3, -1, x + 5, -3, x + 6, -1])
		return
	a.p("9b382757", [x, 0, x + 4, -6, x + 9, 0, x + 19, 0, x + 22, 1, x + 1, 1])
	a.g(
		tint,
		"201329",
		[x + 2, y, x + 6, y, x + 6, y + 7, x + 9, y + 10, x + 9, 0, x, 0, x, y + 10, x + 2, y + 7],
		0
	)
	a.box("602234", x + 1, y, 6, 2)
	a.box("ffe784", x + 1, y, 5, .6)
	a.box("ffb34d", x + 2, y + 3, 1, 4)
	a.box("ffdc8e" if i % 3 else "dd4328", x, y + 12, 8, 7)
	a.box("ffdc88", x, y + 9, .7, 6)
	a.box(tint, x + 4, y + 13, 1.5, 5)
	a.box("ffa841", x + 2, -2, 4, .5)


func _lantern(a: Prop, x: int, dark: bool) -> void:
	a.box(INK, x - 1, 586, 2, 19)
	a.box("94363a", x - 1, 592, .8, 10)
	a.glow(V(x, 634), 89, "58142a70" if dark else "ff341775", 1.48)
	var hot := Color("ff6527" if not dark else "4e192e")
	var rim := Color("a4080a" if not dark else "200e26")
	# Printed red paper over closely spaced bamboo hoops, with flame showing
	# through the centre. The ribs follow the curve of the shade.
	for j in 17:
		var y := 605. + j * 3.2
		var a0 := (j - 8.5) / 8.5
		var a1 := (j - 7.5) / 8.5
		var r0 := 17. - 9. * pow(a0, 6.)
		var r1 := 17. - 9. * pow(a1, 6.)
		a.g(rim, hot, [x - r0, y, x - 1, y, x - 1, y + 3.3, x - r1, y + 3.3], 0)
		a.g(hot, rim, [x - 1, y, x + r0, y, x + r1, y + 3.3, x - 1, y + 3.3], 0)
		var dy := 2. * a0
		a.p("59082062", [x - r0, y, x, y + dy, x + r0, y, x, y + dy + .78])
		a.box("780d2472", x - r0, y, 2, .88)
	if not dark:
		a.glow(V(x, 633), 24, "ffbb4d66", 1.76)
		a.glow(V(x, 634), 47, "f7271959", 1.38)
		a.glow(V(x, 639), 57, "ff632937", 1.35)
	for j in 16:
		var y := 607. + j * 3.25
		var t := (j - 8.) / 8.
		var r := 17. - 6. * pow(t, 6.)
		a.l("840c1b78", [x - r, y, x, y + t * 2.08, x + r, y], .55)
	if not dark:
		a.g("bd071266", "be001000", [x - 13, 608, x + 14, 608, x + 17, 620, x - 17, 620])
		a.g("d2090d00", "8d011682", [x - 17, 646, x + 17, 646, x + 11, 658, x - 11, 658])
		a.box("ff87577c", x - 10, 618, 1.15, 26)
		a.p("73102984", [x - 9, 607, x + 10, 607, x + 12, 611, x - 13, 610])
		a.l("ffbe5d", [x - 12, 613, x - 10, 610, x + 4, 609], .53)
		a.l("ffd974", [x - 5, 657, x + 7, 657], .5)
		a.l("a5191e", [x + 14, 616, x + 15, 621, x + 15, 640, x + 14, 649], .63)
	a.box(INK, x - 9, 602, 18, 4)
	a.box("a43835", x - 8, 603, 12, .7)
	a.box(INK, x - 9, 658, 18, 5)
	a.box("460a22", x - 9, 659, 14, 1.)
	a.box("ff4728" if not dark else "8f322f", x - 8, 658, 16, .8)
	a.l("d13323", [x, 663, x, 668], 1.8)
	a.p("ae2021", [x - 1, 668, x + 1, 668, x + .5, 674, x - 3, 673])
	if dark:
		a.p(
			INK,
			[x - 8, 630, x - 3, 634, x + 2, 623, x + 1, 635, x + 7, 638, x - 4, 642, x - 6, 638]
		)
		a.l("b55d38", [x - 7, 637, x - 4, 642, x + 7, 638], .62)


func _drink(a: Prop, row: int, slot: int, x: int, y: int) -> void:
	var machine := floori(slot / 8.)
	var index := (slot * (row + 3) + 3 * machine + 7 * row + floori(slot * .34)) % DYE.size()
	var tint := Color(DYE[index])
	if Vector2i(slot, row) in _slots:
		a.p("12335e", [x, y + 14, x + 2, y + 10, x + 4, y + 13, x + 6, y + 9, x + 6, y + 14])
		a.l("7bafe3", [x + 3, y + 13, x + 6, y + 9], .58)
		return
	var tin := row == 2 or slot % 5 == 0 or machine == 1 and row == 1
	var top := y + (4 if tin else slot % 2)
	var cap := Color("f44026" if machine == 0 and row == 0 else "16336f")
	if tin:
		a.g(
			tint.lightened(.15),
			tint.darkened(.34),
			[x, top + .6, x + 6, top + .6, x + 6, y + 13, x + 5, y + 14, x + 1, y + 14, x, y + 13],
			0
		)
		a.box("dbedff", x, top, 6, .7)
		a.box("9fd2f6", x + .44, y + 13.25, 5, .55)
	else:
		a.g(
			tint.lightened(.19),
			tint.darkened(.42),
			[
				x + 1.56,
				top + 1,
				x + 4.38,
				top + 1,
				x + 4.38,
				top + 3,
				x + 6,
				top + 5,
				x + 6,
				y + 13,
				x + 5,
				y + 14,
				x + 1,
				y + 14,
				x,
				y + 13,
				x,
				top + 5,
				x + 1.56,
				top + 3
			],
			0
		)
		a.box(cap, x + 1.3, top, 3.5, 1.46)
		a.box("c5e6ff", x + 1.82, top + 1.49, 2.4, .59)
		a.box("9af6ff73", x + .1, y + 11.71, 5.7, .72)
		a.l("fcf9ff", [x + .5, top + 5, x + 1.5, top + 3.28], .49)
	if index % 3 == 0:
		a.p(
			"fbf9ec",
			[
				x + .42,
				y + 9,
				x + 4.61,
				y + 6,
				x + 2.72,
				y + 8,
				x + 5.74,
				y + 8,
				x + 1.41,
				y + 11,
				x + 3.40,
				y + 9
			]
		)
	elif index % 3 == 1:
		a.box("fff1be", x, y + 6, 6, 4.15)
		a.p(tint, [x + 1, y + 9, x + 3, y + 6.57, x + 5, y + 9])
		a.box("a94432", x + 1.89, y + 9.3, 2.87, .48)
	else:
		a.box("b7fcf9", x, y + 6.47, 6, .48)
		a.box("ffffdd", x + 1.45, y + 7, 2.94, 2.7)
		a.box("baddff", x, y + 10, 6, .55)
	a.box("0c193555", x + 4.8, y + 5, .98, 7.8)
	a.box("d8f8ffae", x + .82, y + 5, .54, 7.)
	a.box("e1ffff", x + 1.39, y + 5.2, .63, 1.21)


func _decal(a: Prop, i: int, bad: bool) -> void:
	var far := Color("0399bb" if i == 0 else "f04823")
	var near := Color("143578" if i == 0 else "75223d")
	var sun := Color("e72a47" if i == 0 else "ffae3d")
	a.dot(sun, 36 if i == 0 else 18, 115, 4.63)
	if i == 0:
		a.p(far, [7, 124, 16, 120, 25, 111, 38, 122, 49, 120, 49, 126, 7, 126])
		a.p("e7fbff", [19, 117, 25, 111, 32, 117, 27, 116, 25, 118, 23, 115])
		a.p(near, [7, 121, 15, 124, 32, 121, 39, 123, 49, 118, 49, 126, 7, 126])
		a.box("ffeee1", 8, 124, 20, .71)
	else:
		a.box(far, 7, 120, 42, 6)
		for j in 11:
			var h: float = 2. + (j * 71) % 6
			a.box(near, 8 + j * 3.74, 125 - h, 3.47, h + 1)
		a.p(near, [24, 125, 30, 109, 35, 125])
		a.p("ffdfaa", [27, 125, 30, 119, 32, 125])
		a.l("fff4b1", [26, 117, 33, 117], .63)
	if bad:
		a.box("091533b5", 7, 109, 42, 17)


func _machine(a: Prop, i: int) -> void:
	var bad := _broken.has(i)
	var strip := "395878" if bad else "deffff"
	var body := "174782" if i == 0 else "6d9ac0"
	var frame := "84d9f4" if i == 0 else "b8f5ff"
	a.g("152143", "080e2a", [0, 0, 74, 0, 84, 5, 84, 180, 74, 183, 0, 183], 0)
	a.g(body, "0b1644", [2, 0, 77, 0, 80, 4, 80, 177, 0, 177, 0, 5])
	a.box(frame, 3, 0, 73, 1)
	a.box("aceffc8e", 1, 3, 1, 109)
	a.box("406cb1", 77, 4, 1, 152)
	a.box("0c1a44", 4, 6, 72, 98)
	a.g("315073" if bad else "92cef0", "14345e", [6, 8, 75, 8, 75, 102, 6, 102])
	for j in 3:
		var y := 15 + j * 30
		a.g("031735a1", "14265300", [6, y - 5, 75, y - 5, 75, y + 7, 6, y + 7])
		a.box(strip, 6, y - 5, 69, 1.2)
		if not bad:
			# Pool the light behind each row, with a dark contact under every bottle.
			a.g("64efff66", "3398fc00", [6, y - 4, 75, y - 4, 75, y + 9, 6, y + 9])
			a.g("07104700", "080d337e", [6, y + 10, 75, y + 10, 75, y + 14, 6, y + 14])
		a.box("173468", 6, y + 14, 69, 3)
		a.box("061634", 6, y + 17, 69, 5)
		if not bad:
			a.box("66e4f2", 6, y + 14, 69, 1)
			a.box("6cb0e4", 6, y + 22, 69, 1)
		for k in 8:
			var b := 9 + k * 8
			_drink(a, j, k + 8 * i, b, y)
			a.box("4493ba" if not bad else "22304d", b, y + 18, 6, 3)
			var key := strip
			if not bad and (13 * k + 3 * j + i) % 11 == 0:
				key = "ff713e"
			a.box(key, b + 1, y + 18, 3, .8)
	if bad:
		a.box("080d34a8", 5, 7, 71, 97)
	a.g("05163293", "0d1b3600", [6, 8, 14, 8, 14, 102, 6, 102], 0)
	a.p("baedff20", [6, 9, 63, 9, 6, 63])
	a.p("95d8ff1a", [6, 71, 73, 9, 75, 9, 75, 18, 6, 82])
	# The alley side catches a broken reflection of the counter lantern.
	var rim := "fa907584" if not bad else "aa667757"
	a.g(rim, "7b354900", [1, 16, 4, 18, 4, 139, 1, 139])
	for n in 7:
		var x := 7 + (19 * n + 5 * i) % 66
		var y := 9 + (13 * n + 17 * i) % 77
		a.box("75b7de73", x, y, .63, 5.7)
		a.dot("fffaf8aa", x, y + 5.7, .49)
	a.box(INK, 5, 107, 70, 29)
	a.box(strip, 7, 109, 42, 17)
	_decal(a, i, bad)
	a.box("183567", 53, 109, 20, 24)
	a.box("fa4442" if not bad else "3c2353", 55, 111, 11, 3)
	a.dot(INK, 61, 121, 4)
	a.box("ace8f6", 58, 119, 6, 1)
	a.box("5d7fab", 55, 128, 9, 3)
	a.box("142740", 55, 129, 8, 1.2)
	a.box("95b5be", 66, 117, 4, 11)
	a.box("0f223e", 67, 118, 1.7, 8)
	a.box("b5e1ff", 62, 121, 1.3, 3.63)
	a.l("fbc6ac" if not bad else "302349", [67, 118, 68, 120], .89)
	for k in 3:
		var hue := "ffae7e" if not bad else "344576"
		a.box(hue, 56 + k * 3, 111.21, 1.37, 2.55)
		a.box("58304e", 56 + k * 3, 112.14, .72, .81)
	a.box("031430", 7, 129, 38, 3.24)
	for k in 6:
		a.box("4384ba", 9 + k * 6, 130, 4, 1.)
	a.box(INK, 7, 145, 62, 20)
	a.box("366993", 9, 147, 58, 16)
	a.box("0b1234", 9, 149, 58, 14)
	a.box("1e3861", 11, 157, 53, 4)
	a.box("eab3f9", 10, 149, 42, .65)
	a.g("7caaff55", "03316711", [9, 149, 67, 149, 65, 158, 12, 158])
	a.box("7aa6c9", 12, 158, 53, .7)
	a.box("152138", 2, 138, 75, 2)
	a.box("596c9b", 3, 139, 74, .62)
	a.box("cccb9d", 6, 142, 9, 1.)
	a.box("838eb2", 66, 142, 6, .88)
	for j in 13:
		a.box(INK, 6 + j * 5, 169, 3, 5)
	a.box(INK, 1, 176, 77, 7)
	if not bad:
		a.glow(V(41, 49), 127, "119fff2f", 1.38)
		a.glow(V(41, 28), 56, "73fcff1d", 1.38)
		a.glow(V(31, 116), 42, "049cff78", .66)
		a.glow(V(41, 176), 61, "2199ff4a", .26)
		a.box("4bbcff", 8, 176, 61, .8)
	else:
		a.box(INK, 10, 149, 55, 12)
		a.p("1c3154", [11, 149, 65, 149, 62, 152, 16, 157])
