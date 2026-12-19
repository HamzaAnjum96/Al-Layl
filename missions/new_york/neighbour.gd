extends "res://src/batch/plane.gd"
## The independent drugstore across the service alley. This facade has
## its own wiring. The hotel breaker only kills light coming from the hotel.
const P := preload("res://missions/new_york/projection.gd")
const WALL := preload("res://missions/new_york/neighbour.gdshader")
const CLAY := preload("res://missions/new_york/clay.png")
const ORIGIN := Vector2(1490., 0.)
const CORNER := 635.
const CURTAIN := 2  # Material band behind the upper shutters.
const SETTLE := 2.85
const SIDE := -.005
const FRONT := 13. / 107. / 470.
const NEON := [
	12,
	129,
	21,
	118,
	24,
	113,
	33,
	112,
	36,
	105,
	41,
	112,
	51,
	113,
	60,
	127,
	60,
	347,
	50,
	362,
	42,
	363,
	36,
	371,
	30,
	363,
	19,
	361,
	12,
	347
]
const SHOPS := [
	Rect2(14, 594, 54, 125),
	Rect2(86, 594, 116, 125),
	Rect2(219, 594, 83, 150),
	Rect2(319, 594, 128, 125)
]
# Each illuminated bulb under the fascia belongs to the case beneath it.
const BULB := Vector2(13.25, 582.9)
const SPACING := 21.
const BULBS := 22
const TUBES := [
	[0, 0, 0, 29, 11, 29, 17, 23, 17, 6, 11, 0, 0, 0],
	[0, 29, 0, 0, 12, 0, 17, 5, 17, 11, 12, 16, 3, 16],
	[9, 16, 18, 29],
	[0, 0, 0, 24, 5, 29, 12, 29, 17, 24, 17, 0],
	[17, 6, 12, 0, 5, 0, 0, 5, 0, 24, 5, 29, 17, 29, 17, 16, 10, 16],
	[17, 3, 13, 0, 5, 0, 0, 5, 0, 10, 5, 14, 13, 15, 17, 19, 17, 24, 12, 29, 4, 29, 0, 26]
]
const INK := "090922"
const COPPER := "c18157"
const GILT := "ffca7d"
var sign_lit := true
var alley_lit := true
var _cut_shops := 0
var _startled_at := -INF
var _reaction := Vector2.ZERO
var _hits := PackedVector2Array()
var _finish := ShaderMaterial.new()
var _panes: Array[Rect2] = []


func _init() -> void:
	_finish.shader = WALL
	_finish.set_shader_parameter("clay", CLAY)
	material = _finish
	for r in SHOPS:
		_panes.append(r)
	# Four storeys of shuttered rooms above the shop.
	for row in 4:
		for col in 4:
			_panes.append(Rect2(96 + 97 * col, -3 + row * 143, 57, 86))
	present(0., Vector2.ZERO, 0., Rect2())


func reset() -> void:
	_startled_at = -INF
	_curtain(0.)
	sign_lit = true
	alley_lit = true
	_cut_shops = 0
	_hits.clear()
	_refresh()
	queue_redraw()


func shop_lit(id: int) -> bool:
	if id >= SHOPS.size():
		return id in [4, 7, 10, 13, 16, 17, 19]
	return (_cut_shops & (1 << id)) == 0


func _refresh() -> void:
	_finish.set_shader_parameter("neon", float(sign_lit))
	_finish.set_shader_parameter(
		"shop",
		Vector4(float(shop_lit(0)), float(shop_lit(1)), float(shop_lit(2)), float(shop_lit(3)))
	)


# The upstairs tenant switches on a lamp, peeks through the drapes,
# then lets go. Neither the lamp nor the cloth belongs to the shop circuit.
func startle(t: float) -> void:
	if t - _startled_at >= SETTLE:
		_startled_at = t


func _curtain(t: float) -> void:
	var age := t - _startled_at
	var pose := Vector2.ZERO
	if age > .16 and age < SETTLE:
		pose.x = smoothstep(.16, .58, age) * (1. - smoothstep(2.31, SETTLE, age))
		var pull := smoothstep(.48, .97, age) - smoothstep(1.53, 2.07, age)
		var rebound := smoothstep(2.07, 2.23, age) - smoothstep(2.23, 2.53, age)
		pose.y = pull * (1. - .1 * smoothstep(.97, 1.24, age)) + .13 * rebound
	if pose != _reaction:
		_reaction = pose
		_finish.set_shader_parameter("reaction", pose)


func present(t: float, drift: Vector2, flash: float, train: Rect2, headlamp := true) -> void:
	_curtain(t)
	position = ORIGIN + drift * P.LENS * P.SHOP_DEPTH
	_finish.set_shader_parameter("clock", t)
	_finish.set_shader_parameter("flash", flash)
	_finish.set_shader_parameter("alley", float(alley_lit))
	_finish.set_shader_parameter(
		"carriage", Vector3(train.position.x - position.x, train.end.x - position.x, float(headlamp))
	)
	_refresh()


# Shallow pinhole projection on the avenue, steep on the service side.
# Both projections share the near plumb line and a common eye height.
static func _projected(at: Vector2) -> Vector2:
	var back := at.x < 0.
	var w := 1. + at.x * (SIDE if back else FRONT)
	var scale_x := 1.2 if back else 120. / 107.
	return Vector2(scale_x * at.x / w, CORNER + (at.y - CORNER) / w)


static func _address(local: Vector2) -> Vector2:
	var back := local.x < 0.
	var slope := SIDE if back else FRONT
	var scale_x := 1.2 if back else 120. / 107.
	var x := local.x / (scale_x - local.x * slope)
	return Vector2(x, CORNER + (local.y - CORNER) * (1. + slope * x))


static func _circuit(bulb: int) -> int:
	if bulb < 4:
		return 0
	if bulb < 10:
		return 1
	return 2 if bulb < 15 else 3


func strike(point: Vector2) -> String:
	# Clip before inversion. A ray beyond the side's vanishing point
	# otherwise wraps around the back of the plane onto the shop glass.
	var local := point - position
	if local.x < -40. or local.x > 470.:
		return ""
	var at := _address(local)
	if not Rect2(-40, -155, 510, 910).has_point(at):
		return ""
	_hits.append(at)
	queue_redraw()
	return _contact(at)


func _contact(at: Vector2) -> String:
	if Geometry2D.is_point_in_polygon(at, pts(NEON)):
		if sign_lit:
			sign_lit = false
			_refresh()
			return "neon"
		return "metal"
	# The pane is in front of the display lights. Only a shot at
	# the actual fitting under the iron lip can break its circuit.
	for pane in _panes:
		if pane.has_point(at):
			return "glass"
	var bulb := roundi((at.x - BULB.x) / SPACING)
	if bulb >= 0 and bulb < BULBS:
		var d := at - BULB - Vector2.RIGHT * SPACING * bulb
		if absf(d.x) <= 4.5 and absf(d.y) <= 2.8:
			var bay := _circuit(bulb)
			if not shop_lit(bay):
				return "metal"
			_cut_shops |= 1 << bay
			_refresh()
			return "lamp"
	var metal := (
		(at.y > 522. and at.y < 591.)
		or Rect2(-37, 567, 28, 182).has_point(at)
		or Rect2(60, 131, 5, 214).has_point(at)
	)
	return "metal" if metal else "stone"


func _flush() -> void:
	_submit(0)


func _submit(kind: int) -> void:
	if _tri.is_empty():
		return
	var coords := PackedVector2Array()
	coords.resize(_xy.size())
	for i in _xy.size():
		coords[i] = _xy[i] + V(100., 160. + 1024. * kind)
		_xy[i] = _projected(_xy[i])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tri, _xy, _tints, coords)
	_xy = PackedVector2Array()
	_tri = PackedInt32Array()
	_tints = PackedColorArray()


func _paint_plane() -> void:
	g("32233d", "38243f", [0, -155, 470, -155, 470, 755, 0, 755])
	g("0c0d2b", "211831", [-40, -155, 0, -155, 0, 755, -40, 755], 0)
	_submit(1)
	_service_wall()
	_brick_bands()
	for i in range(4, _panes.size()):
		_upper(i)
	_storefront()
	_sign()
	for at in _hits:
		for pane in _panes:
			if pane.has_point(at):
				_fracture(at, pane)
				break
		dot("98715b", at.x, at.y + .78, 2.2)
		dot("060519", at.x, at.y, 1.8)


func _fissure(a: Vector2, b: Vector2, width := .68) -> void:
	# A cool edge and its dark return read against both bright drapes
	# and unlit blinds. Use projected strips to follow the glass.
	if a.distance_squared_to(b) < .03:
		return
	var normal := (b - a).normalized().orthogonal() * width
	fill_shape(PackedVector2Array([a, a - normal, b - normal * .53, b]), Color("140a2fd9"))
	fill_shape(PackedVector2Array([a, a + normal * .88, b + normal * .38, b]), Color("e6f7ffde"))


func _fracture(at: Vector2, pane: Rect2) -> void:
	# Seed each fork from the point of impact. Redraws for later shots
	# leave all earlier cracks in place. Stop the tips at the frame.
	for i in 7:
		var turn := sin(at.y + i * 4.9)
		var ray := Vector2.from_angle(at.x + i * TAU / 7. + .27 * turn)
		var bend := at + ray * (4.7 + 1.4 * turn)
		_fissure(at, bend.clamp(pane.position, pane.end))
		if not pane.has_point(bend):
			continue
		var knee := bend + ray.rotated(.52 * turn) * (4.5 + 1.8 * sin(at.x + i * 2.5))
		_fissure(bend, knee.clamp(pane.position, pane.end), .53)
		if i % 2:
			var fork := bend + ray.rotated(-.94 * turn) * 6.
			_fissure(bend, fork.clamp(pane.position, pane.end), .35)
		if pane.has_point(knee):
			var tip := knee + ray.rotated(-.18 * turn) * (7. + 5. * sin(at.x + i * 2.5))
			_fissure(knee, tip.clamp(pane.position, pane.end), .4)


func _brick_bands() -> void:
	for row in 4:
		var y := row * 143. - 21.
		g("080720c4", "100d2400", [0, y, 470, y, 470, y + 29, 0, y + 29])
		box("0b0a1d", 0, y - 8, 470, 12)
		g("654157", "251936", [0, y - 7, 470, y - 7, 470, y, 0, y])
		box("8a6175", 0, y - 7, 470, 1.2)
		box("372441", 0, y - 2, 470, 2)
		for x in [75., 173., 270., 367., 464.]:
			g("0d0c2289", "0f0e2900", [x - 5, y + 2, x + 11, y + 2, x + 15, y + 113, x, y + 99])
			g("62425a", "281a38", [x - 6, y, x + 4, y, x + 4, y + 130, x - 6, y + 130], 0)
			box("100b25", x + 3, y, 2.2, 130)
			box("6c4b64", x - 6, y + 2, 1., 127)
			p("103141", [x - 8, y + 3, x + 7, y + 3, x + 5, y + 21, x + 1, y + 24, x - 6, y + 18])
			l("7890a6", [x - 7, y + 5, x + 5, y + 5], 1.2)
			l("496576", [x - 5, y + 7, x - 4, y + 17], 1.1)
			box("20182f", x - 8, y + 125, 16, 7.)
			box("967061", x - 8, y + 125, 16, 1.4)
	# Alternating headers and long stretchers turn the corner.
	for i in range(-1, 27):
		var y := i * 20.
		var w := 10.8 if i % 2 == 0 else 16.
		g("694860", "39253e", [0, y, w, y, w, y + 18.6, 0, y + 18.6], 0)
		box("8a6c80", 0, y, w, 1.)
		box("150e23", 0, y + 17., w, 2.)
		g("2b1d3e", "100f2c", [-7, y, 0, y, 0, y + 18.6, -7, y + 18.6], 0)
		box("4f3b5a", -7, y, 7, 1.)
		box("cc8a795d", 0, y + 1, 1.4, 13)


func _service_wall() -> void:
	# A shutter at the end of the loading passage and screened ventilation
	# openings, with the railing, downpipe and clips seen almost end-on.
	for row in 4:
		var y := row * 143.
		box("090a21", -38, y, 22, 81)
		# In the narrow view the corner room is seen through its alley grille.
		if row == 1:
			_flush()
		box("1c1c39", -35, y + 5, 15, 72)
		if row == 1:
			_submit(CURTAIN)
		for i in 11:
			box("0f1024", -35, y + 7 + i * 6, 15, 3.9)
			box("535476", -35, y + 7 + i * 6, 15, .82)
		box("302239", -40, y - 12, 39, 8)
		box("73627c", -40, y - 12, 39, 1.)
		box("151027", -39, y + 81, 26, 5)
		box("48324b", -39, y + 81, 26, 1.7)
		p("0a0a219c", [-37, y + 88, -9, y + 88, -19, y + 129, -39, y + 123])
		box("0b091f", -39, y + 86, 37, 6.)
		box("383658", -39, y + 86, 37, 1.3)
		for x in [-37, -29, -20, -12, -5]:
			box(INK, x, y + 49, 1.9, 40.)
			box("604e695f", x, y + 48, .7, 37.)
		box("07091d", -39, y + 47, 37, 3.)
		box("987467", -39, y + 47, 37, .76)
	# Service door with a rolled shutter, louvers and padlock.
	box("0b0b20", -37, 567, 28, 182)
	g("171027", "473344", [-34, 573, -12, 573, -12, 744, -34, 744])
	for i in 18:
		var y := 581. + 8.9 * i
		box("0b091fcc", -34, y, 22, 2.1)
		box("a06d5a9c", -33, y + 2.1, 20, .92)
	box("150e25", -36, 651, 18, 6.)
	box("af7747", -27, 654, 5, 7)
	box(INK, -13, 526, 3.2, 205.)
	box("4e3346", -10, 526, 1.3, 205.)
	for i in 9:
		var y := 32. + i * 59.
		box("15102a", -14, y - 5, 4, 59)
		box("564769", -14, y - 5, 1., 56.)
		box(INK, -16, y, 8, 4.)
		box("584f77", -15, y, 7, 1.)
	box(INK, -39, 744, 39, 11)
	box("765367", -39, 744, 39, 1.4)


func _upper(i: int) -> void:
	var r := _panes[i]
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var bottom := r.end.y
	var live := shop_lit(i)
	# Lintel ledges, recessed brass stops and cast shadow.
	p("09071eab", [x - 11, y - 9, x + w + 11, y - 9, x + w + 14, bottom + 12, x - 5, bottom + 10])
	g("67384e", "211532", [x - 4, y - 6, x + w + 9, y - 6, x + w + 9, bottom, x - 4, bottom], 0)
	box("080717", x - 2, y - 4, w + 7, 90)
	g(
		"392038",
		"5e3844" if live else "241a34",
		[x + w, y, x + w + 5, y - 4, x + w + 5, bottom + 1, x + w, bottom]
	)
	g("654359", "301932", [x - 8, y - 14, x + w + 10, y - 14, x + w + 8, y - 6, x - 6, y - 6])
	l("7c5669", [x - 8, y - 14, x + w + 10, y - 14], 1.4)
	p("76465b", [x + 22, y - 18, x + 37, y - 18, x + 34, y - 5, x + 24, y - 5])
	p("947076", [x + 22, y - 18, x + 29, y - 15, x + 24, y - 6])
	l("392443", [x + 29, y - 15, x + 29, y - 8], 1.2)
	if live:
		g("682545", "f09745", [x, y, x + w, y, x + w, bottom, x, bottom])
		for col in 7:
			var a := x + w * col / 7.
			var b := x + w * (col + 1) / 7.
			g("48132ab5", "ffd58d13", [a, y, b, y, b, bottom, a, bottom], 0)
		g("ffc47100", "ffdb7689", [x + 14, y + 36, x + 32, y + 34, x + 48, bottom, x + 7, bottom])
		box("ee9d56", x + 24, y, 1.6, 86)
	else:
		# The same room faces the avenue. Keep the cords, sash, blind and
		# fractures in the foreground, exactly where a shot would hit them.
		if i == 8:
			_flush()
		g("0b112c", "313560", [x, y, x + w, y, x + w, bottom, x, bottom])
		if i == 8:
			_submit(CURTAIN)
		for j in 13:
			box("0a10289d", x, y + 6.5 * j, w, 3.55)
			box("6272a363", x, y + 6.5 * j, w, .91)
		box("181532", x + 6, y, 1.51, 86)
		box("141331", x + 51, y, 1.51, 86)
	g("0b0a25eb", "10113200", [x, y, x + w, y, x + w, y + 26, x, y + 18])
	g("8bc4ff36", "554c8104", [x + 5, y, x + 24, y, x + w, y + 69, x + 43, bottom])
	box("120e24", x, y + 36, w, 5.)
	box("814855" if live else "465284", x, y + 40, w, .93)
	box("181025", x + 25, y + 34, 8., 3.)
	l("bf966d" if live else "7285a5", [x + 26, y + 35, x + 29, y + 33], 1.12)
	box("0a071d", x - 6, bottom, w + 14, 9)
	g(
		"74475a",
		"362237",
		[x - 9, bottom, x + w + 8, bottom, x + w + 8, bottom + 5, x - 9, bottom + 5]
	)
	box("fbaf65" if live else "91829d", x - 8, bottom, w + 14, 1.3)
	p("ecd3bf89", [x, bottom - .2, x + 18, bottom, x + 39, bottom + .7, x + 12, bottom + 1.5])


func _storefront() -> void:
	# Cast-iron shopfront. The case windows, recessed double doors and
	# lamps each have a dedicated glass address and independent reflection.
	g("181327", "40232d", [0, 527, 470, 527, 470, 755, 0, 755])
	box("2e182c", 0, 737, 470, 13.)
	box("09091d", 0, 749, 470, 6.)
	box("ab776253", 0, 741, 470, 1.4)
	g("100f29", "291429", [-40, 527, 0, 527, 0, 565, -40, 565])
	box("776279", -40, 532, 40, 2.)
	box("140f22", -40, 558, 40, 5.)
	for i in SHOPS.size():
		_shop_window(i)
	for x in [1., 72., 205., 305., 453.]:
		box("070820", x, 566, 12, 180)
		g("28525c", "101329", [x + 1, 566, x + 11, 566, x + 11, 740, x + 1, 740], 0)
		box("699092", x + 2, 581, 1.2, 149)
		box("0b0c21", x + 5, 579, 2.6, 150)
		box("273547", x - 1, 575, 15, 23)
		box("c49159", x - 1, 596, 15, 2.)
		box("111027", x - 1, 721, 15, 26)
		box("65434b", x - 1, 721, 15, 1.8)
		box("402337", x + 1, 724, 11, 20)
		box("a26d51", x, 744, 13, 1.6)
	# A deep cast shadow separates the upper floor from the pharmacy.
	g("07071fd3", "18102400", [0, 581, 470, 581, 470, 625, 0, 618])
	box("080922", 0, 526, 470, 60)
	box("374f60", 0, 529, 470, 7)
	box("8685a1", 0, 529, 470, 1.65)
	g("345568", "152238", [0, 539, 470, 539, 470, 574, 0, 574])
	box("b18767", 2, 539, 468, 1.2)
	box("987962", 2, 571, 468, 1.6)
	box("345763", 0, 576, 470, 5)
	box("6c898a", 0, 577, 470, 1.15)
	box("100c25", 0, 581, 470, 9)
	for i in BULBS:
		var x := BULB.x - 3.25 + SPACING * i
		var lit := shop_lit(_circuit(i))
		box("6e4b42" if lit else "252036", x, BULB.y - .9, 7., 3.)
		box("f9c369" if lit else "434364", x + 1, BULB.y - .9, 4.5, 1.8)
	# Fan-shaped gilt ornaments and stamped Deco chevrons.
	for x in [40., 147., 257., 378., 442.]:
		for n in [-1., 1.]:
			for k in 3:
				var a: float = (k + 1) * 6. * n
				p("12132f", [x, 564, x + a + 2, 547, x + a + 6, 547, x + 3, 564])
				p("ad7145", [x, 564, x + a, 546, x + a + n * 3, 546, x + n * 2, 564])
				l("efbf77", [x + n, 563, x + a, 546], .87)
		p("b98357", [x - 2.5, 545, x + 2.5, 545, x + 1, 564, x - 1, 564])
		box("f5c279", x - 3, 564, 6, 1.5)
		for n in [-1., 1.]:
			if x == 40. and n < 0. or x == 442. and n > 0.:
				continue
			box("172840", x + n * 28. - 2., 555., 4., 4.)
			p("bd9061", [x + n * 25., 556, x + n * 28., 553, x + n * 31., 556, x + n * 28., 559])


func _shop_window(i: int) -> void:
	var r: Rect2 = SHOPS[i]
	var x := r.position.x
	var w := r.size.x
	var k := r.get_center().x
	var end := r.end.x
	var y := r.position.y
	var b := r.end.y
	var lit := shop_lit(i)
	box("0a071b", x - 2, 590, w + 4, b - 587)
	if lit:
		g("602137", "ffab4f", [x, y, end, y, end, b, x, b])
		g("ff882b00", "ffdb786e", [x + 3, 610, end, 628, end, b, x, b])
	else:
		g("121029", "152459", [x, y, end, y, end, b, x, b])
	# Stained transom and brass seams.
	var cells := roundi(w / 13.)
	for j in cells:
		var a := x + w * j / cells
		var z := x + w * (j + 1) / cells
		box("211126", a, y, .94, 23)
		p(
			"f6bd65" if lit else "435278",
			[a, y + 9, (a + z) * .5, y + 1, z, y + 9, (a + z) * .5, y + 20]
		)
		p(
			"a4442b" if lit else "141832",
			[
				(a + z) * .5 - 2,
				y + 9,
				(a + z) * .5,
				y + 5,
				(a + z) * .5 + 2,
				y + 9,
				(a + z) * .5,
				y + 13
			]
		)
	box("110c24", x, y + 20, w, 5)
	box("c78349" if lit else "324258", x, y + 23, w, 1.)
	if i == 2:
		for j in 2:
			var a := x + w * j * .5
			box("17101e", a + 1, 620, 6., 123.)
			box("ae693b" if lit else "2e3447", a + 5, 620, 1.46, 120.)
			box("230e21", a, 695, w * .5, 48.)
			box("4e2130", a + 7, 701, w * .5 - 10., 34.)
			box("945134" if lit else "323457", a + 8, 702, w * .5 - 13., 1.4)
		for n in [-1., 1.]:
			box("271024", k + n * 7, 665, 3., 23.)
			box("e8ac5d" if lit else "36465c", k + n * 7, 665, .94, 21.)
	else:
		# Stoppered bottles alternate between the display and the rear shelf.
		for j in 3:
			# Clear the bottom shelf in the first bay for the radio.
			if i == 0 and j == 2:
				box("1a0b22", x, 714., w, 4.)
				box("cf7b49" if lit else "35345c", x, 714., w, .9)
				continue
			var row := 654. + j * 30.
			for m in floori(w / 10.):
				var a := x + 5. + m * 10.
				var h := 8. + fposmod(11.67 * m + 3.92 * j + 5.13 * i, 12.)
				var neck := row - h
				var col: Color = (
					Color("64302b").lerp(Color("200d20"), .5 + .5 * cos(m * 7.3 + j))
					if lit
					else Color("0c0f2b")
				)
				p(
					col,
					[
						a - 3,
						row,
						a - 3,
						neck + 4,
						a - 1.6,
						neck + 2,
						a - 1.6,
						neck,
						a + 1.6,
						neck,
						a + 1.6,
						neck + 2,
						a + 3,
						neck + 4,
						a + 3,
						row
					]
				)
				box("e19b5b" if lit else "334064", a - 2, neck, 4, .86)
				box("d28e52" if lit else "343765", a - 2, row - 5, 4., 3.)
				box("fad78b69" if lit else "50638165", a - 2, neck + 4, .73, h - 5.)
			box("251126", x, row, w, 3.5)
			box("f5be67" if lit else "515374", x, row, w, .98)
		for j in 3:
			var a := x + j * w * .5
			var sill := 656. if i == 0 and j == 1 else b
			box("251228", a - 1.5, y + 25, 3, sill - y - 25)
			box("a86d48" if lit else "454460", a - 1.41, y + 25, .9, sill - y - 25)
		g("07081e", "4a2c37", [x - 1, b, x + w + 1, b, x + w + 1, b + 20, x - 1, b + 20])
		box("92654b" if lit else "37405c", x - 1, b, w + 2, 1.4)
	g("829bc34a", "8ea2ca00", [x, y + 25, x + w * .45, y + 25, end, b - 29, end, b])
	g(
		"fe9a3d00" if lit else "152a4800",
		"ffae544c" if lit else "39456742",
		[x, y + 25, end, y + 25, end, b, x, b]
	)


# Bent glass tubes, traced once in sign space. Each line has a ceramic
# bed carrying the unlit silhouette, a gas halo and an incandescent core.


func _sign() -> void:
	# The enamel case projects from two cast brackets. A black ribbon
	# on its right edge catches the reflected red line along the return.
	for y in [136., 327.]:
		p("09091faa", [11, y, 77, y + 23, 77, y + 44, 12, y + 20])
		box("0d0c21", 25, y, 47, 7)
		box("82615f", 25, y, 47, 1.5)
		l("100d22", [44, y + 2, 70, y + 20], 5.)
		l("805660", [43, y, 71, y + 19], .9)
		box("110d26", 68, y - 7, 5, 33)
		box("94685c", 69, y - 5, 1.5, 30)
	p("06051bc9", [44, 118, 72, 146, 72, 374, 44, 386])
	p("130c23", [16, 129, 25, 110, 58, 120, 65, 131, 65, 344, 57, 360, 19, 362])
	box("583247", 60, 134, 3., 206.)
	box("bd6961", 61, 135, 1.2, 200)
	p("09091c", NEON)
	g(
		"507578",
		"11303d",
		[13, 130, 24, 114, 48, 114, 59, 129, 59, 346, 49, 359, 24, 359, 13, 346],
		0
	)
	p("2b1023", [16, 131, 24, 117, 48, 117, 56, 131, 56, 345, 48, 356, 24, 356, 16, 345])
	g("121022", "4e1729", [20, 132, 25, 121, 47, 121, 53, 132, 53, 344, 46, 352, 25, 352, 20, 344])
	box("0b0c21", 22, 140, 28, 194)
	for edge in [14., 56.]:
		box(COPPER, edge, 130, 1.4, 214)
		box("dba574", edge, 132, .55, 206)
	for y in [141., 180., 219., 258., 297., 336.]:
		for x in [18., 53.]:
			box("07071e", x, y, 1.6, 2.)
			box("e4c490", x - .4, y, .9, .78)
	# A brass fan above and below the word.
	for n in [-1., 1.]:
		for a in [-9., -4., 0., 4., 9.]:
			var y := 130. if n > 0 else 344.
			p(
				COPPER,
				[
					36 + a * .26,
					y + n * 6.,
					36 + a - 1.,
					y - n * (9. - absf(a) * .53),
					36 + a + 1.,
					y - n * (9. - absf(a) * .53)
				]
			)
			l(GILT, [36 + a * .26, y + n * 6., 36 + a, y - n * (9. - absf(a) * .53)], .69)
	for i in TUBES.size():
		_path(27., 144. + 39. * (i if i < 2 else i - 1), TUBES[i], "060720", 7.5)
	_submit(0)
	for edge in [14.8, 57.]:
		l("f74941", [edge, 132, edge, 344], 1.66)
		l("ffd48a", [edge, 132, edge, 344], .84)
	for i in TUBES.size():
		var y: float = 144. + 39. * (i if i < 2 else i - 1)
		_path(27., y, TUBES[i], "ff394444", 12.)
		_path(27., y, TUBES[i], "ff443981", 7.5)
		_path(27., y, TUBES[i], "ff6854", 4.4)
		_path(27., y, TUBES[i], "fff3cd", 2.07)
	_submit(4)


func _path(x: float, y: float, line: Array, color: String, width: float) -> void:
	for i in range(0, line.size() - 2, 2):
		var a := V(x + line[i], y + line[i + 1])
		var b := V(x + line[i + 2], y + line[i + 3])
		var extension := (b - a).normalized() * width * .22
		l(
			color,
			[a.x - extension.x, a.y - extension.y, b.x + extension.x, b.y + extension.y],
			width
		)
