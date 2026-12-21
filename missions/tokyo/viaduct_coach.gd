extends "res://src/batch/plane.gd"
## A commuter carriage, drawn in coach space around its centre. A trip
## shares the same moving transform for the enamel, the rain and the hits.
const MOTOR := 1
const ROOF := 411.
const SHOE := Vector2(202., -22.)
const HINGE := Vector2(226., -13.)
const FOOT := Vector2(182., -5.)
const INK := "080d25"
const WINDOWS := [39, 78, 152, 191, 267, 306]
const FRACTURE := preload("res://missions/new_york/fracture.gd")
const MASK := preload("res://src/batch/silhouette.gd")
const DOORS := [4, 117, 231, 345]
const FRONT := [377, 0, 414, 0, 431, 5, 438, 15, 444, 42, 446, 71, 438, 80, 377, 80]
const SCREENS := [
	[397, 19, 416, 19, 420, 46, 396, 46],
	[419, 19, 431, 19, 438, 46, 423, 46]
]
const WIPERS := [[413, 44, 404, 31], [412, 41, 407, 28], [428, 44, 430, 32], [429, 40, 430, 28]]
const BOARD := Rect2(396., 10., 33., 7.7)
const HEADS := [Vector2(407, 53), Vector2(429, 53)]
var riders := preload("res://missions/tokyo/viaduct_riders.gd").new()
var _cracks := {}
var serial := 0
var holes := PackedVector2Array()
var dark := 0
var extinguished := {}
var route_lit := true
var _outline := PackedVector2Array()


func _init() -> void:
	riders.position.x = -223.
	riders.use_parent_material = true
	add_child(riders)
	material = ShaderMaterial.new()
	material.shader = preload("res://missions/tokyo/viaduct_coach.gdshader")


func reset() -> void:
	riders.reset()
	dark = 0
	extinguished.clear()
	route_lit = true
	holes.clear()
	_cracks.clear()
	queue_redraw()


func move(center: float, direction: float, clock: float, ambient := Vector2.ONE) -> void:
	visible = center > -667. and center < 875.
	if visible:
		transform = Transform2D(Vector2(direction, 0), Vector2.DOWN, V(center, ROOF))
		material.set_shader_parameter("motion", Vector3(center, direction, clock))
		material.set_shader_parameter("spill", ambient)
		riders.present(clock, serial, extinguished)


# Whether a point in the parent's space lands on this carriage.
func covers(at: Vector2) -> bool:
	if not visible:
		return false
	var q := transform.affine_inverse() * at
	q.x += 223.
	return _covers(q)


# This carriage on the scope's depth plate, as triangles in its own space:
# body, bellows, truck and roof coolers and, on the motor car, each member
# of the collector, so the sky between its arms keeps the sky's depth.
func silhouette() -> PackedVector2Array:
	if not _outline.is_empty():
		return _outline
	var nose: Array = FRONT.slice(2, 14) + [421, 80] if serial == 0 else [441, 0, 446, 9, 446, 78, 421, 78]
	var body := pts([-8, 18, 0, 18, 0, 5, 8, 0] + nose + [421, 86, 9, 86, 9, 78, 0, 78, 0, 74, -8, 74])
	var shape := PackedVector2Array()
	MASK.shape(shape, body)
	for x in [72., 247.]:
		MASK.shape(shape, pts(_cooler(x)))
	if serial == MOTOR:
		MASK.box(shape, Rect2(174., -5.7, 58., 2.2))
		for x in [180., 226.]:
			MASK.box(shape, Rect2(x - 4., -5., 8., 6.))
		MASK.shape(shape, pts([175, -5, 178, -8.1, 184, -8.1, 190, -5]))
		MASK.bar(shape, FOOT, HINGE, 1.7)
		MASK.bar(shape, HINGE, SHOE + V(0., 2.), 1.21)
		MASK.bar(shape, V(210., -5.), V(225., -12.), .66)
		MASK.bar(shape, V(195., -20.), V(222., -13.), .51)
		MASK.bar(shape, V(183., -6.3), V(225., -13.8), .36)
		MASK.bar(shape, V(225., -13.95), SHOE + V(0., 1.2), .37)
		for joint in [FOOT, HINGE]:
			MASK.box(shape, Rect2(joint - V(1.4, 1.4), V(2.8, 2.8)))
		var x := SHOE.x
		var y := SHOE.y
		MASK.shape(shape, pts([x - 15, y + 4, x - 10, y, x + 10, y, x + 15, y + 4, x + 9, y + 2.1, x - 9, y + 2.1]))
		MASK.box(shape, Rect2(x - 3., y + 2., 6., .78))
	_outline = Transform2D(0., V(-223., 0.)) * shape
	return _outline


func headlight_power() -> float:
	return .5 * (float((dark & 1) == 0) + float((dark & 2) == 0))


func _covers(q: Vector2) -> bool:
	if q.y < 0.:
		if serial == MOTOR and _on_collector(q):
			return true
		for x in [72., 247.]:
			if Geometry2D.is_point_in_polygon(q, pts(_cooler(x))):
				return true
		return false
	if Rect2(-8., 18., 19., 56.).has_point(q) or Rect2(9., 73., 412., 13.).has_point(q):
		return true
	if serial == 0 and q.x >= 377.:
		return Geometry2D.is_point_in_polygon(q, pts(FRONT))
	return q.x >= 0. and q.x < 446. and q.y < 78. and q.y >= maxf(0., 5. - q.x * .625)


func _cooler(x: float) -> Array:
	return [x, -1, x + 7, -6, x + 82, -6, x + 89, 0, x + 89, 3, x, 3]


func _rect(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array(
		[r.position, V(r.end.x, r.position.y), r.end, V(r.position.x, r.end.y)]
	)


func _cab_glass(q: Vector2) -> PackedVector2Array:
	if BOARD.has_point(q) and route_lit:
		return _rect(BOARD)
	for j in HEADS.size():
		var center: Vector2 = HEADS[j]
		if (dark & (1 << j)) == 0 and center.distance_to(q) <= 4.2:
			var lens := PackedVector2Array()
			for k in 16:
				lens.append(center + Vector2.from_angle(TAU * k / 16.) * 4.2)
			if Geometry2D.is_point_in_polygon(q, lens):
				return lens
	var slot := Rect2(379., 16., 10., 30.)
	if slot.has_point(q):
		return _rect(slot)
	for blade in WIPERS:
		var ends := pts(blade)
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, ends[0], ends[1])) <= .5:
			return PackedVector2Array()
	for screen in SCREENS:
		var shape := pts(screen)
		if Geometry2D.is_point_in_polygon(q, shape):
			return shape
	return PackedVector2Array()


# Each light strip sits behind a separate pair of panes. Stop cracks
# at the center mullion, the bevels and the steel around the door.
func _pane_at(q: Vector2) -> PackedVector2Array:
	if q.y < 10. or q.y > 58.:
		return PackedVector2Array()
	if serial == 0 and q.x >= 377.:
		return _cab_glass(q)
	for door in DOORS:
		for j in 2:
			var opening := Rect2(door + 3. + j * 15., 19., 10., 27.)
			if opening.has_point(q):
				return _rect(opening)
	var x := _window_at(q.x)
	if x >= 0:
		var shape := PackedVector2Array()
		if q.x < x + 16.:
			shape = pts([x, 20, x + 3, 17, x + 16, 17, x + 16, 49, x, 49])
		elif q.x >= x + 17.56:
			shape = pts([x + 17.56, 17, x + 33, 17, x + 36, 20, x + 36, 49, x + 17.56, 49])
		if not shape.is_empty() and Geometry2D.is_point_in_polygon(q, shape):
			return shape
	return PackedVector2Array()


func _window_at(u: float) -> int:
	for x in WINDOWS:
		if u >= x and u < x + 36:
			return x
	if serial > 0 and u >= 381. and u < 417.:
		return 381
	return -1


# The same splinter mesh as the Marlowe, in carriage space. Shorten
# each ray at the first edge of its convex pane once, when hit.
func _fracture(q: Vector2, pane: PackedVector2Array) -> RefCounted:
	var crack := FRACTURE.new(q, serial)
	for i in crack._vertices.size():
		var ray: Vector2 = (crack._vertices[i] - q) * .73 / FRACTURE.ASPECT
		var length := 1.
		for j in pane.size():
			var edge := pane[j] - pane[j - 1]
			var rate := edge.cross(ray)
			if rate < 0.:
				var distance := maxf(0., edge.cross(q - pane[j - 1]))
				length = minf(length, distance / -rate)
		crack._vertices[i] = q + ray * length
	return crack


func strike(at: Vector2) -> String:
	if not visible:
		return ""
	var q := transform.affine_inverse() * at
	q.x += 223.
	if not _covers(q):
		return ""
	var pane := _pane_at(q)
	if not pane.is_empty():
		_cracks[holes.size()] = _fracture(q, pane)
		var x := _window_at(q.x)
		if x >= 0:
			riders.cracks[_cracks[holes.size()]] = x
			riders.queue_redraw()
		if x >= 0 and q.y >= 17. and q.y <= 24.:
			extinguished[x] = true
		if serial == 0 and BOARD.has_point(q):
			route_lit = false
		for j in HEADS.size():
			if serial == 0 and q.distance_to(HEADS[j]) <= 4.2:
				dark |= 1 << j
	holes.append(q)
	queue_redraw()
	if not pane.is_empty() and riders.strike(q):
		return "body"
	return "metal" if pane.is_empty() else "glass"


func _damage() -> void:
	for i in holes.size():
		var q := holes[i]
		if _cracks.has(i):
			_flush()
			var x := _window_at(q.x)
			if x >= 0:
				continue # The rider layer draws these on the near glass.
			var warm := q.x < 377.
			_cracks[i].paint(get_canvas_item(), float(warm and not extinguished.has(x)), .19)
			continue
		var u := q.x
		var v := q.y
		dot("141631ce", u, v, 2.76)
		p("a0b5df", [u - 3., v, u - 1., v - 2.6, u + 1., v - 2., u, v - 1.5])
		p("f4d195", [u, v + 2.4, u + 1.52, v + 1.3, u + 3., v - .7, u + 1.9, v + 2.1])
		dot("070923", u, v, 1.51)
	# Keep the blades in front of the fractured windscreen.
	if serial == 0:
		for i in WIPERS.size():
			l("151931" if i % 2 == 0 else "0d182e", WIPERS[i], 1. if i % 2 == 0 else .82)


func _on_collector(q: Vector2) -> bool:
	if Rect2(174., -5.7, 58., 2.2).has_point(q):
		return true
	if q.y > -3.5 and minf(absf(q.x - 180.), absf(q.x - 226.)) <= 4.:
		return true
	if Rect2(SHOE - V(11., 0.), V(22., 2.8)).has_point(q):
		return true
	for end in [FOOT, V(210., -5.), SHOE + V(0., 2.), SHOE + V(-7., 2.)]:
		if Geometry2D.get_closest_point_to_segment(q, end, HINGE).distance_to(q) <= 1.65:
			return true
	return false


func _collector() -> void:
	# Porcelain feet, steel hinge and balance rods. Keep the daylight
	# between the folded arms visible against the high-rise windows.
	for x in [180., 226.]:
		box(INK, x - 2., -5., 4., 6.)
		for j in 2:
			box("182040", x - 4., -3. + j * 2., 8., 1.46)
			box("8390ab", x - 3.8, -3. + j * 2., 4.8, .56)
	box(INK, 174., -5.7, 58., 2.2)
	box("6474a4", 178., -5.7, 49., .58)
	l("141d39", [210, -5, 225, -12], .66)
	l("101737", [195, -20, 222, -13], .51)
	l(INK, [FOOT.x, FOOT.y, HINGE.x, HINGE.y], 1.7)
	l(INK, [HINGE.x, HINGE.y, SHOE.x, SHOE.y + 2.], 1.21)
	l("7889ab", [183, -6.3, 225., -13.8], .36)
	l("7184a6", [225., -13.95, SHOE.x, SHOE.y + 1.2], .37)
	p("131b3c", [175,-5, 178,-8, 184,-8, 190,-5])
	box("6d7da8", 178., -8.1, 6., .55)
	for joint in [FOOT, HINGE]:
		dot(INK, joint.x, joint.y, 1.37)
		box("a59599", joint.x - .68, joint.y - .65, 1.26, .83)
	# The horns turn away at the ends of the copper-backed carbon strip.
	var x := SHOE.x
	var y := SHOE.y
	p(INK, [x - 15, y + 4, x - 10, y, x + 10, y, x + 15, y + 4, x + 9, y + 2.1, x - 9, y + 2.1])
	box("bf8e66", x - 9., y + .51, 18., .58)
	box("7385b3", x - 3., y + 2., 6., .78)


func _paint_plane() -> void:
	place(V(-223, 0))
	# Bellows, truck and steel roof.
	box(INK, -8, 18, 19, 56)
	for i in 4:
		box("344974", -8 + i * 3, 19, 1.3, 47)
	box(INK, 9, 73, 412, 13)
	for x in [72, 247]:
		g("455782", "182046", _cooler(x))
		for j in 16:
			box("131c41", x + 13 + 4 * j, -4, 2., 4.)
		box("7389c3", x + 6, -6, 73, .86)
	if serial == MOTOR:
		_collector()
	var length := 395. if serial == 0 else 446.
	g("6e7695", "182344", [0, 5, 8, 0, length - 5, 0, length, 9, length, 17, 0, 17])
	box("8994af", 7, .55, length - 14, .67)
	box("7082ac", 1, 10, length - 1, 1.)
	box("373b5d", 3, 5.4, length - 5, .8)
	box("9db0cb", 3, 6.3, length - 5, .48)
	for x in range(11, int(length - 8.), 16):
		box("191e41", x, 8.1, 4.3, .68)
		box("859bba", x + 1., 8.92, 3.3, .4)
	box("101631", 0, 12, length, 49)
	g("36385d", "111439", [0, 53, length, 53, length, 78, 0, 78])
	g("309165", "125661", [0, 57, length, 57, length, 64.5, 0, 64.5])
	box("98ca76", 0, 57, length, 1.25)
	box("194055", 0, 64.75, length, 2.)
	box("57688f", 0, 68, length, .95)
	box("3e537b", 0, 76, length, 1.4)
	box("344068", 0, 69.3, length, 2.8)
	for x in [43, 154, 269]:
		box("222944", x, 59., 12., 4.7)
		for i in 3:
			box("afbbbe", x + 1 + 3 * i, 60., 1.83, 2.6)
		for i in 3:
			box("262b46", x + 37 + 3.4 * i, 69.4, 2.6, 1.9)
		for i in 4:
			box("7d8ba2", x + i * 21.4, 72., 1.3, .88)
		box("172547", x + 33, 51., .88, 26.)
		box("637096", x + 34, 52., .69, 24.)
	for x in WINDOWS:
		_pane(x)
	for j in DOORS:
		_door(j)
	if serial == 0:
		_cab()
	else:
		_pane(381)
		box("7283b3", 427, 9, 3, 52)
		box("22335a", 430, 12, 12, 46)
		box("122041", 433, 17, 5, 31)
	_damage()


func _pane(x: int) -> void:
	var lit := not extinguished.has(x)
	box("080e26", x - 1., 15, 38., 36.)
	var top := "953e24" if lit else "142448"
	var base := "ffa849" if lit else "354773"
	g(top, base, [x, 20, x + 3, 17, x + 33, 17, x + 36, 20, x + 36, 49, x, 49])
	# Opposite window, valance, notice, handles and cushions all darken
	# together when their own ceiling strip is struck.
	box("201336ad", x + 3., 29., 29., 13.)
	box("ad5350" if lit else "362342ae", x + 4., 30., 27., 11.)
	box("ffbe704c" if lit else "e8a8661d", x + 5., 30., 19., 8.)
	box("29243f", x + 26., 30., .84, 12.)
	box("302041", x + 3., 17., 31., 4.)
	# Passing points of light are visible through the opposite windows.
	if lit:
		for i in 5:
			var u := x + 5 + i * 5
			var v := 32. + fposmod(x + i * 1.67, 6.)
			box("fba95aa9" if i % 3 else "8fbbfb9d", u, v, 1.71, 1.27)
			box("ffd77e43", u + .3, v + 1.3, .56, 2.2)
	if lit:
		g("ffc963", "e2723e", [x + 1, 21, x + 35, 21, x + 35, 25, x + 1, 25])
		box("ffe882", x + 3, 18, 30, 2.1)
		box("ffefbf", x + 3, 18, 30, .78)
		box("ffda6b", x + 2, 22, 31, .48)
	box("3b233a", x + 1, 25, 34, 1.)
	for j in [8, 24]:
		var a: int = x + j
		box("421c34", a, 24, .74, 4)
		l("38132b", [a + .4, 28, a - 1.6, 31, a + 2.4, 31, a + .4, 28], .55)
	var notice := x + 25. if (x + serial) % 3 else x + 3.
	var hue := "905442" if lit else "343453"
	box(hue, notice, 33., 8., 6.)
	box("fff5ba90", notice + 1, 34., 6., .75)
	box("fdb56d70", notice + 1, 36., 3.6, 1.41)
	g("914342" if lit else "2e2a50", "492639", [x + 1, 42, x + 35, 42, x + 35, 49, x + 1, 49])
	box("fbbb738d", x + 2, 42., 32., .7)
	for j in 4:
		box("3c203c", x + 5 + j * 8, 43, .8, 6)
	p("ffe7ab29", [x + 19, 19, x + 28, 19, x + 13, 49, x + 4, 49])
	box("3c2840", x + 16, 17, 1.56, 32)
	box("f6d38291", x + 17.5, 18, .69, 31)
	box("646b8c", x + 2, 49, 32, .79)
	g("2b214a00", "16133682", [x, 37, x + 36, 37, x + 36, 49, x, 49])
	if lit:
		box("ef9256", x + 1, 48, 33, .53)
		box("eaa967", x - .64, 22, .6, 17)
	if lit:
		glow(V(x + 18, 22), 34., "ff972467", .7)


func _door(x: int) -> void:
	g("3f486d", "192140", [x, 13, x + 31, 13, x + 31, 76, x, 76])
	box(INK, x + 14, 13, 2, 63)
	for i in 2:
		var a := x + 2 + i * 15
		box("1c2143", a, 18, 12, 29)
		g("ae5056", "ffba69", [a + 1, 19, a + 11, 19, a + 11, 46, a + 1, 46])
		box("ffeaa1", a + 1, 20, 10, 2)
		box("ffcd6a", a + 1, 23, 10, 3.1)
		box("69394b", a + 1, 27, 10, .86)
		box("72394478", a + 1, 30, 10, 8)
		box("ae6854", a + 6, 19, .94, 27)
		box("795359", a + 2, 40, 8, 6)
		g("399e62", "166162", [a - 1, 57, a + 12, 57, a + 12, 64.5, a - 1, 64.5])
		box("ffc989", a + 4, 35, 6, 3)
		box("818faa", a + 1, 52, 4, 1.25)
		box("172038", a - 2, 14, 1.2, 61)
		box("969bae", a - 1, 15, .61, 59)
		box("111930", a, 47, 11, .65)
		box("7f7384", a + 1, 68, 10, .75)
	glow(V(x + 16., 28.), 29., "fe8c416e", .72)
	box("141832", x + 8., 6., 15., 3.)
	box("f19c71", x + 13., 6., 5., 1.4)


func _cab() -> void:
	g("7885a2", "2c3050", FRONT)
	# Recess the side door behind a rolled lip. Carry the shoulder
	# highlight continuously around the curve of the stainless nose.
	g("6e7695", "17213f", [377, 0, 414, 0, 431, 5, 438, 15, 426, 12, 377, 12])
	l("8994af", [377, 1, 414, 1, 431, 6], .77)
	l("333459", [377, 5.4, 414, 5.4, 428, 8.4], .85)
	l("8794ac", [377, 6.3, 414, 6.3, 427, 9], .56)
	l("7885af", [377, 10.6, 393, 10.6], .9)
	l("919abc", [431, 6, 438, 15, 444, 42], .72)
	box("171d39", 377, 12, 14, 66)
	box("0c1833", 379, 16, 10, 30)
	box("7e98b9", 379, 47, 10, 1)
	p("456b86a4", [379, 30, 386, 16, 388, 16, 379, 40])
	box("3a4664", 379, 17, .68, 27)
	box("0a1027", 377, 12, 1.24, 65)
	box("7481a3", 390, 12, .63, 60)
	box("796566", 380, 51, 3, 1.1)
	box("472739", 380, 70, 7, 2.)
	box("f4933d", 381, 70.2, 5, .56)
	p("131737", [393, 9, 428, 10, 435, 16, 442, 43, 441, 59, 393, 59])
	g("152046", "4f668c", SCREENS[0])
	g("24315b", "496590", SCREENS[1])
	p("f0cb923e", [397, 36, 404, 19, 409, 19, 399, 46, 397, 46])
	p("a0dcff4f", [428, 19, 431, 19, 432, 23, 425, 46, 423, 46, 422, 41])
	for k in 3:
		box("a5d1ffc9", 398, 27 + 5 * k, 2.5, 1.)
		box("ea9c5cb3", 431 + k, 30 + 3 * k, 1.36, .86)
	l("0a132e", [397, 19, 431, 19, 437, 44], .86)
	l("9ac5ee", [397, 19, 397, 42], .72)
	l("869cc7", [419, 19, 423, 42], .62)
	# Brushed steel nose and amber route board.
	l("8f9cad", [397, 47, 436, 47], .71)
	l("515577", [393, 59, 440, 59], .93)
	box("080e24", 396, 10, 33., 7.7)
	if route_lit:
		glow(V(413, 14), 31., "ff754e80", .38)
		box("db5126", 397, 11, 12, 5.4)
		for k in 3:
			box("ffdd93", 398 + k * 3, 12, 1.94, 3.3)
		for k in 5:
			box("ffdc80", 412 + k * 3, 11.8, 1.93, 3.75)
			box("a93224", 412 + k * 3, 12.7 + k % 2, 1.4, .81)
	box("277853", 378, 57, 12, 7.5)
	box("22524f", 392, 59, 51, 6)
	box("5bbc75", 392, 59, 51, 1.2)
	p("19223b", [393, 67, 445, 67, 441, 79, 391, 79])
	box("667093", 397, 71, 39, 1.22)
	box("f2c082", 395, 72, 3.2, 1.)
	box("915257", 431, 71, 6, 3)
	for j in 4:
		box("7b8195", 411, 68. + j * 1.23, 13, .63)
	box("0e142a", 414, 74., 8, 3.5)
	box("5d687e", 415, 74., 6, .88)
	for j in 2:
		var x: float = HEADS[j].x
		dot(INK, x, 53, 5.4)
		dot("734c49", x, 53, 4.2)
		if dark & (1 << j):
			continue
		glow(V(x, 53), 50, "ff862eba", .84)
		glow(V(x, 53), 14, "ffc451ef")
		dot("ffefb0", x, 53, 3.7)
		dot("fffbe4", x, 53, 2.4)
		l("ffefa675", [x - 14, 53, x + 33, 53], .81)
	var power := headlight_power()
	if power > 0.:
		var beam := Color("ffce78", .31 * power)
		var core := Color("ffe697", .25 * power)
		g(beam, "ffdf9400", [440, 48, 563, 37, 563, 82, 440, 58], 0)
		g(core, "ffbf5800", [438, 51, 525, 53, 525, 62, 438, 55], 0)
		glow(V(464, 60), 63., Color("ffc36c", .27 * power), .25)
