extends "res://src/batch/plane.gd"
## A Queens-bound elevated local. All light and damage is evaluated on
## the same 456 × 107 silhouette that moves through the sight.
const P = preload("res://missions/new_york/projection.gd")
const TEXT = preload("res://art/Text.ttf")
const STEEL = preload("res://missions/new_york/train_steel.gdshader")
const ROOF := [7, 4, 23, 0, 431, 0, 448, 4, 452, 17, 451, 94, 7, 94, 3, 17]
const BOGIES := [34., 189., 324.]
const DOOR_GLASS := Rect2(5.5, 28., 12., 25.5)
const SEAT_GLASS := Rect2(0., 26., 25., 30.4)
const END_GLASS := Rect2(5., 27., 16.8, 27.8)
const HEAD := Vector2(11., 63.)
const TAIL := Vector2(447., 65.)
const DOORS := [42., 207., 372.]
const WINDSHIELDS := [
	[6, 25, 17, 25, 16, 51, 5, 49],
	[19, 25, 28, 25, 29, 27, 29, 52, 18, 51],
	[33, 27, 37, 27, 37, 53, 33, 52]
]
const WIPERS := [[8, 47, 14, 34], [11, 34, 15, 38], [24, 48, 27, 35], [24, 35, 28, 37]]
enum Finish { ENAMEL = 1, GLASS, GEAR, CHROME }
var car := 0
var holes: Array[Vector2] = []
var lens_on := true
var _coat := ShaderMaterial.new()
var _reflectors := PackedVector4Array()
var _surface := PackedVector2Array()


func _init() -> void:
	_coat.shader = STEEL
	material = _coat
	_reflectors.resize(6)


func reset() -> void:
	holes.clear()
	lens_on = true
	queue_redraw()


func puncture(local: Vector2) -> bool:
	var lens := car == 0 and local.distance_to(HEAD) <= 6.
	lens = lens or (car == 5 and local.distance_to(TAIL) <= 5.)
	var shattered := lens_on and lens
	if shattered:
		lens_on = false
	holes.append(local)
	queue_redraw()
	return shattered


func illuminate(
	t: float,
	drift: Vector2,
	flash: float,
	mains: float,
	canopy: float,
	river: bool,
	sweep: float,
	lamps: PackedColorArray,
	alley: bool,
	sign_lit: bool
) -> void:
	var entry := P.project(P.p(450., 466.), drift)
	for bay in 6:
		var center := P.project(P.p(100. + 140. * bay, 370.), drift)
		var color := lamps[12 + bay] if lamps.size() >= 18 else Color.BLACK
		_reflectors[bay] = Vector4(center.x, color.r, color.g, color.b)
	_coat.set_shader_parameter("rooms", _reflectors)
	_coat.set_shader_parameter("sign_light", float(sign_lit))
	_coat.set_shader_parameter("travel", Vector4(position.x, scale.x, t, sweep))
	_coat.set_shader_parameter("power", Vector4(mains, canopy, float(river), float(alley)))
	_coat.set_shader_parameter("lights", Vector4(entry.x, 202. - drift.x * 9., 1455., flash))


# Stamp the vertices in each run without adding another draw call.
func _tag(kind: int) -> void:
	var first := _surface.size()
	_surface.resize(_xy.size())
	for i in range(first, _xy.size()):
		_surface[i] = V(64., 128. * kind + 16.)


func _flush() -> void:
	if _tri.is_empty():
		return
	_tag(Finish.ENAMEL)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tri, _xy, _tints, _surface)
	_surface = PackedVector2Array()
	_xy = PackedVector2Array()
	_tints = PackedColorArray()
	_tri = PackedInt32Array()


func _index(title: String, at: Vector2, color: String, height: float) -> void:
	place(at, 0., Vector2.ONE * (height / 36.))
	draw_string(TEXT, V(-97, 0), title, HORIZONTAL_ALIGNMENT_CENTER, 194, 36, Color(color))
	place(Vector2.ZERO)


# Pass a shot through the gaps at the roof corners and between
# the bogies. Any portion of an actor visible there remains exposed.
func covers(point: Vector2) -> bool:
	if point.x < 0. or point.x >= 456. or point.y < 0. or point.y >= 107.:
		return false
	if point.y < 7.:
		return Geometry2D.is_point_in_polygon(point, pts(ROOF))
	if point.y < 102.:
		return true
	for x in BOGIES:
		var local: float = point.x - x
		if (
			point.y <= 104.
			and local >= (point.y - 86.) * 11. / 18.
			and local <= 72. - (point.y - 86.) * .5
		):
			return true
		if Vector2(local - 16., point.y - 96.).length_squared() < 100.:
			return true
		if Vector2(local - 59., point.y - 96.).length_squared() < 100.:
			return true
	return false


# Use the visible openings both for material selection and as the boundaries
# of the cracks. The blinds and seat backs sit *behind* the glass.
func pane_at(local: Vector2) -> Rect2:
	var pane := _sheet(local)
	if pane.is_empty():
		return Rect2()
	var bounds := Rect2(pane[0], Vector2.ZERO)
	for pt in pane:
		bounds = bounds.expand(pt)
	return bounds


func _windshield(at: Vector2) -> PackedVector2Array:
	for blade in WIPERS:
		var a := Vector2(blade[0], blade[1])
		var b := Vector2(blade[2], blade[3])
		if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < .5:
			return PackedVector2Array()
	for axle in [Vector2(8, 47), Vector2(24, 48)]:
		if axle.distance_to(at) < 1.23:
			return PackedVector2Array()
	for outline in WINDSHIELDS:
		var poly := pts(outline)
		if Geometry2D.is_point_in_polygon(at, poly):
			return poly
	return PackedVector2Array()


func _sheet(at: Vector2) -> PackedVector2Array:
	if at.y < 25. or at.y > 56.4:
		return PackedVector2Array()
	if at.x < 42. and car == 0:
		return _windshield(at)
	var outline: Array
	if at.x < 42. or at.x > 417.:
		var x := 9. if at.x < 42. else 418.
		outline = _window(x, END_GLASS, 1.88)
		return _split(at, outline, [35., 50.], 1.45)
	for door in DOORS:
		if at.x >= door and at.x <= door + 43.:
			var x: float = door + (20. if at.x > door + 21. else 0.)
			outline = _window(x, DOOR_GLASS, 2.4)
			return _split(at, outline, [34.], 1.6)
	for i in 8:
		var x := _window_x(i)
		if at.x >= x and at.x <= x + SEAT_GLASS.size.x:
			outline = _window(x, SEAT_GLASS, 1.8)
			return _split(at, outline, [32.5], 1.82, 31.)
	return PackedVector2Array()


# Clip a chamfered sheet to the horizontal cut above or below the hit.
func _split(
	at: Vector2, outline: Array, bars: Array, height: float, top := 0.
) -> PackedVector2Array:
	var bottom := 60.
	for y in bars:
		if at.y < y:
			bottom = y
			break
		top = y + height
	if at.y < top:
		return PackedVector2Array()
	var poly := pts(outline)
	if not Geometry2D.is_point_in_polygon(at, poly):
		return PackedVector2Array()
	var left := poly[0].x
	var right := poly[3].x
	for i in poly.size():
		if poly[i].y < top or poly[i].y > bottom:
			poly[i] = Vector2(left if i in [0, 1, 6, 7] else right, clampf(poly[i].y, top, bottom))
	return poly


func _window(x: float, inset: Rect2, bevel: float) -> Array:
	return _bevel(x + inset.position.x, inset.position.y, inset.size.x, inset.size.y, bevel)


func _window_x(i: int) -> float:
	return 92. + 29. * (i % 4) + 165. * floori(i / 4.)


# Clip each stroke to the physical sash. The irregular break alternates
# between a dark crevice and a chipped edge that catches the river light.
func _trim(point: Vector2, pane: PackedVector2Array) -> Vector2:
	if Geometry2D.is_point_in_polygon(point, pane):
		return point
	var nearest := pane[0]
	var distance := INF
	for i in pane.size():
		if pane[i] == pane[i - 1]:
			continue
		var end := Geometry2D.get_closest_point_to_segment(point, pane[i - 1], pane[i])
		var d := end.distance_squared_to(point)
		if d < distance:
			nearest = end
			distance = d
	return nearest


func _facet(a: Vector2, b: Vector2, c: Vector2, color: String) -> void:
	var start := _xy.size()
	_tri.append_array(PackedInt32Array([start, start + 1, start + 2]))
	_xy.append_array(PackedVector2Array([a, b, c]))
	var tint := Color(color)
	_tints.append_array(PackedColorArray([tint, tint, tint]))


func _split_line(a: Vector2, b: Vector2, width: float, pane: PackedVector2Array) -> void:
	var normal := (b - a).normalized().orthogonal() * width
	_facet(a, _trim(a - normal, pane), b, "190e31cc")
	_facet(a, _trim(a + normal, pane), b, "f5fdffe0")


func _chip(at: Vector2, end: Vector2) -> Vector2:
	if covers(end):
		return end
	# Near an outer edge, shorten the flake along its own radius.
	var lo := at
	var hi := end
	for i in 4:
		var midpoint := lo.lerp(hi, .5)
		if covers(midpoint):
			lo = midpoint
		else:
			hi = midpoint
	return lo


func _impact(at: Vector2, pane: PackedVector2Array) -> void:
	var glass := not pane.is_empty()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(roundi(at.x * 10.), roundi(at.y * 10.), car))
	var inner := PackedVector2Array()
	var rim := PackedVector2Array()
	var ring := PackedVector2Array()
	const SPOKES := 9
	for i in SPOKES:
		var ray := Vector2.from_angle((i + rng.randf_range(-.28, .28)) * TAU / SPOKES)
		var bore := at + ray * rng.randf_range(1.25, 1.93)
		var lip := at + ray * rng.randf_range(2.1, 3.2)
		inner.append(_trim(bore, pane) if glass else _chip(at, bore))
		rim.append(_trim(lip, pane) if glass else _chip(at, lip))
		if glass:
			ring.append(_trim(at + ray * rng.randf_range(4.2, 7.7), pane))
	for i in SPOKES:
		var j := (i + 1) % SPOKES
		var highlight := inner[i].y > at.y
		_facet(at, inner[i], inner[j], "09081a")
		_facet(inner[i], rim[i], rim[j], "bda6a2" if highlight else "241831")
		_facet(inner[i], rim[j], inner[j], "ffecb9" if highlight else "745666")
		if not glass:
			continue
		_facet(rim[i], ring[i], rim[j], "a8dfff93" if i % 2 else "40226b72")
		_split_line(rim[i], ring[i], .63, pane)
		if rng.randf() < .65:
			_split_line(ring[i], ring[j], .34, pane)
		var ray := (ring[i] - at).normalized()
		var bend := _trim(ring[i] + ray.rotated(rng.randf_range(-.52, .52)) * 3.2, pane)
		var tip := _trim(bend + ray * rng.randf_range(2., 12.), pane)
		_split_line(ring[i], bend, .46, pane)
		_split_line(bend, tip, .37, pane)
		if rng.randf() < .56:
			_split_line(bend, _trim(bend + ray.rotated(.71) * 4.3, pane), .32, pane)
	_tag(Finish.GLASS if glass else Finish.CHROME)


# Chamfered corners, stamped hardware and jewel lamps. Keep small
# fasteners in the same triangle batch as the sheet they are bolted to.
func _panel(
	top: String, bottom: String, x: float, y: float, w: float, h: float, r: float, axis := 1
) -> void:
	g(top, bottom, _bevel(x, y, w, h, r), axis)


func _bevel(x: float, y: float, w: float, h: float, r: float) -> Array:
	return [
		x,
		y + r,
		x + r,
		y,
		x + w - r,
		y,
		x + w,
		y + r,
		x + w,
		y + h - r,
		x + w - r,
		y + h,
		x + r,
		y + h,
		x,
		y + h - r
	]


func _stud(x: float, y: float, r := .64) -> void:
	p(
		"090921",
		[
			x - r,
			y - .3 * r,
			x - .43 * r,
			y - r,
			x + .7 * r,
			y - r,
			x + r,
			y + .43 * r,
			x + .36 * r,
			y + r,
			x - .58 * r,
			y + r
		]
	)
	box("c3bdd0", x - .76 * r, y - .74 * r, r * .98, r * .79)


func _wheel(x: float) -> void:
	# Two complete wheel rims behind the journal box.
	for delta in [16., 59.]:
		var a: float = x + delta
		dot("090616", a, 96, 10.)
		dot("81717a", a, 96, 8.5)
		dot("232543", a, 96, 7.6)
		dot("090b23", a, 96, 5.)
		dot("5b4d5a", a, 96, 3.7)
	p("0b0a19", [x, 86, x + 72, 86, x + 63, 104, x + 11, 104])
	p(
		"352d47",
		[
			x + 2,
			87,
			x + 71,
			87,
			x + 62,
			100,
			x + 48,
			100,
			x + 44,
			102,
			x + 26,
			102,
			x + 23,
			100,
			x + 11,
			100
		]
	)
	for delta in [16., 59.]:
		var a: float = x + delta
		_panel("0d0c23", "201b34", a - 6, 92, 12, 11, 2.)
		_panel("68617c", "0e0c20", a - 4., 93., 8., 8., 1.2)
		_stud(a, 97, 1.6)
	for j in 3:
		var sx := x + 25. + 8. * j
		box("0a081c", sx, 92., 7.4, 9.6)
		for k in 3:
			box("5c566c", sx + 1., 94.5 + 2.3 * k, 5., .9)
	box("57435b", x + 21., 101., 29., 1.)


func _body() -> void:
	box("09091b", 0, 7, 456, 95)
	for x in BOGIES:
		_wheel(x)
	for x in [0., 5., 449., 453.]:
		box("292945", x, 15, 1.3, 81)
	box("110f24", 15, 91, 428, 3)
	for x in [119., 151., 267., 300.]:
		_panel("453b54", "0d0c21", x, 92., 30., 9., 1.4)
		box("140f22", x + 3., 94., 24., 4.5)
		for j in 6:
			box("675475", x + 5. + j * 3.6, 94.8, .9, 3.)
	_tag(Finish.GEAR)
	# Vaulted roof with a rounded front, deep overhanging rain gutter
	# and a cooler high reflection along the opposite shoulder.
	p("101025", ROOF)
	g("8092aa", "1b2446", [7, 5, 23, 0, 431, 0, 447, 4, 451, 14, 4, 14])
	g("405575", "141733", [9, 5, 444, 5, 451, 15, 446, 19, 8, 19, 4, 15])
	for i in 10:
		var x := 34. + 43. * i
		p("171939aa", [x, 1, x + 1.5, 1, x + 4., 13, x + 2.3, 13])
		p("939aca92", [x + 2., 1, x + 2.9, 1, x + 5, 13, x + 4.4, 13])
	# Dark blue-green enamel with warm side seats reflected at the waist.
	g("0c0a20", "364261", [6, 16, 450, 16, 450, 64, 6, 64])
	for x in [5., 39., 86., 204., 248., 370., 414., 447.]:
		box("070719", x, 17, 2, 71)
		box("696587", x + 1.8, 23, .55, 63)
		for y in range(29, 86, 12):
			_stud(x + 1., y)
	g("333a5a", "0e0e24", [7, 62, 450, 62, 450, 90, 7, 90])
	box("422439", 7, 60, 443, 10)
	box("802c32", 7, 62, 443, 6.25)
	box("07091e", 7, 88, 442, 4)
	_tag(Finish.ENAMEL)
	p("c7e3fe", [15, 2, 23, .25, 420, .25, 437, 1.2, 429, 1.5, 61, 1.3])
	g("99bddd", "25324c", [6, 12, 451, 12, 451, 16, 6, 16])
	box("07091c", 4, 15.6, 448, 1.8)
	p("d6dff4", [8, 12.55, 23, 11.7, 105, 12.1, 121, 12.75, 33, 13.45])
	g("ffdb87", "905335", [6, 60.1, 450, 60.1, 450, 61.9, 6, 61.9])
	box("b37a4a", 7, 68.4, 443, 1.1)
	for y in [72., 76., 80., 84.]:
		g("636689", "303553", [7, y, 448, y, 448, y + 1.9, 7, y + 1.9])
		box("0d1021", 7, y + 1.8, 442, .97)
		box("b7a1a5", 7, y, 442, .45)
	g("826d73", "242440", [7, 87, 450, 87, 450, 89.2, 7, 89.2])
	_tag(Finish.CHROME)


func _straps(x: float, y: float) -> void:
	l("493039", [x, y, x + .46, y + 5.8], 1.)
	p(
		"492434",
		[
			x + .6,
			y + 4.9,
			x + 3.6,
			y + 9.9,
			x + 3.,
			y + 11.,
			x - 2.,
			y + 11.,
			x - 2.8,
			y + 9.9,
			x - .24,
			y + 4.9
		]
	)
	p("ffd79b", [x + .15, y + 6.32, x + 2.35, y + 9.8, x - 1.4, y + 9.8])


func _pane(i: int) -> void:
	var x := _window_x(i)
	var id := i + 8 * car
	var cool := id % 11 == 9
	_panel("53445c", "4f4055", x - 2., 23.5, 29., 36., 3.)
	_panel("0b081d", "110b1e", x - 1.2, 24.3, 27.4, 34.5, 2.4)
	_tag(Finish.ENAMEL)
	# A cross aisle, painted rails and strap handles beyond the glass.
	# Empty cars stay legible without introducing an untargetable crowd.
	var lower := "80586e" if cool else "b33c22"
	g("b17d62" if cool else "d26a28", "ffcc7d", _window(x, SEAT_GLASS, 1.8))
	g("ffedbc" if not cool else "a6bada", lower, [x, 30, x + 25, 30, x + 25, 55., x, 55.])
	p("ffdf9d", [x + 1., 29.8, x + 23., 29.8, x + 24., 33., x + 1., 33.])
	p("fff3b7", [x + 4., 30.6, x + 20., 30.6, x + 18.5, 32.2, x + 5.6, 32.2])
	box("88492a", x, 33.6, 25., 1.)
	if id % 4 != 2:
		var k := x + 2. + (i % 2) * 4.
		g("99442ca5", "d35a3394", [k, 35, k + 17, 35, k + 17, 47, k, 47])
		box("ffcf79", k + 1., 36., 14.5, 1.)
		box("ffb35aa6", k + 1., 37, 14.5, 9.)
		box("88392b", k + 11., 36., .8, 10.)
	# Seat backs moving in and out of the rhythm of the window frames.
	if id % 3 == 1:
		p("542838", [x, 49, x + 13, 49, x + 15, 51, x + 15, 56, x + 1, 56, x, 55])
		box("ff965d", x + 1., 49, 11.7, 1.)
		p("6a3343", [x + 19, 53, x + 21, 50, x + 25, 50, x + 25, 55, x + 24, 56, x + 19, 56])
	else:
		_panel("8c4141", "421f36", x + .35, 49.8, 24.3, 6.4, 1.5)
		box("e9834d", x + 3., 50., 18., .82)
		for k in 4:
			box("461932", x + 3.9 + 5.86 * k, 51, .63, 5.)
	var rail := x + 6. if i % 2 == 1 else x + 20.
	box("4b2632", rail, 33, 1.25, 23.1)
	box("f3ba5d", rail, 33, .47, 22.)
	_straps(x + 15. if i % 2 == 1 else x + 8., 34.)
	if id % 8 in [3, 5] or cool:
		var bottom := 47. if cool else 40.
		g("32223a", "94503d", [x, 28, x + 25, 28, x + 25, bottom, x, bottom])
		box("241529", x, bottom, 25, 1.2)
		box("e48843", x + 7, bottom + .7, 10, 1.)
	p("ffd88b47", [x, 32, x + 9, 26, x + 22, 26, x, 50])
	_tag(Finish.GLASS)
	# Rolled cap and sill, a narrow ventilator, and the shadow below it.
	g("281c29", "0f0c20", [x - 1, 26, x + 26, 26, x + 26, 31, x - 1, 31])
	box("0d0d20", x, 32.5, 25, 1.16)
	box("a26542", x, 33.67, 25, .65)
	box("fcb571", x, 57., 25, .8)
	for k in range(3):
		box("966157", x + 2., 19. + 1.53 * k, 21., .58)
		box("090c25", x + 2., 19.55 + 1.53 * k, 21., .69)
	_tag(Finish.CHROME)


func _doors(x: float) -> void:
	_panel("0d0c1d", "10071a", x, 18, 43., 73., 2.)
	box("676681", x + 1., 23., 1., 65.)
	for side in 2:
		var a := x + side * 20. + 2.2
		g("483645", "171d32", [a, 21, a + 18.5, 21, a + 18.5, 87, a, 87], 0)
		box("bf8152", a, 59, 18., 1.)
		box("792533", a, 60., 18., 8.)
		box("98673f", a, 68., 18., .88)
		_panel("1d182c", "91836d", a + 2., 70.5, 14.3, 14.6, 1.3)
		_panel("3a3045", "1b1a34", a + 2.5, 71., 13.3, 13.4, .98)
		_panel("140a19", "8b6253", a + 2., 26.5, 14.5, 29., 3.)
		_panel("5e3d44", "0a081e", a + 2.44, 27., 13.6, 28., 2.86)
		_tag(Finish.ENAMEL)
		g("ffc368", "a74125", _window(x + side * 20., DOOR_GLASS, 2.4))
		p("ffe593", [a + 4, 32, a + 14.5, 32, a + 14.5, 34, a + 4, 35])
		p("692531", [a + 3.4, 40, a + 14.9, 40, a + 14.9, 53, a + 4.5, 53, a + 3.4, 51])
		box("f09348", a + 4, 41., 10, 7.)
		p("f6d7a681", [a + 3.6, 37., a + 14.7, 29.2, a + 14.9, 38.6, a + 3.5, 46.])
		_tag(Finish.GLASS)
		box("191020", a + 1, 34., 16.5, 1.26)
		box("c48654", a + 1, 35., 16.5, .6)
		var bar := a + 3.2 if side == 1 else a + 14.
		box("342033", bar - .72, 61., 3.1, 5.)
		box("ffd177", bar, 61., 1.2, 4.1)
	_tag(Finish.ENAMEL)
	box("090819", x + 20.8, 19., 1.8, 69.)
	box("886c60", x + 1., 19., 41., 1.)
	box("181325", x + 3, 88, 36, 3)
	box("afa2a0", x + 1, 88, 41, 1.1)
	box("776372", x + 2, 91, 38, .87)
	p("f2c688", [x + 3., 88, x + 10, 87.62, x + 32, 88, x + 22, 88.81, x + 7, 89.7])
	_tag(Finish.CHROME)


func _drum_end(x: float) -> void:
	# A recessed end door and accordion joint when two cars meet.
	box("100d22", x, 19., 27., 66.)
	g("536385", "191833", [x + 1, 20, x + 24, 20, x + 24, 37, x + 1, 52])
	_panel("303553", "121228", x + 2., 22., 23., 60., 2.5)
	_panel("080820", "05071d", x + 4., 26., 19., 30., 2.5)
	_tag(Finish.ENAMEL)
	g("e89558", "8d4e63", _window(x, END_GLASS, 1.88))
	p("302344", [x + 5, 42, x + 21.5, 42, x + 21.5, 54, x + 7, 54, x + 5, 53])
	p("685570", [x + 6, 43, x + 20, 43, x + 20, 51, x + 6, 51])
	p("ffbc764b", [x + 5., 37, x + 19, 27, x + 21, 29, x + 21, 33, x + 5, 45])
	_tag(Finish.GLASS)
	for y in [35., 50.]:
		box("171126", x + 3., y, 21., 1.45)
	for y in range(63, 79, 3):
		box("201f35", x + 4., y, 18, 2.)
		box("665870", x + 4., y, 17.5, .6)
	p("857380", [x + 26, 19, x + 27, 19, x + 27, 85, x + 26, 84])
	_tag(Finish.ENAMEL)


func _cab() -> void:
	# The front bulkhead is seen in three-quarter profile. The reveal,
	# chrome wrap and projecting running board each turn the corner.
	g(
		"111128",
		"424c72",
		[1, 25, 5, 10, 12, 5, 26, 4, 38, 10, 42, 17, 42, 88, 35, 95, 5, 90, 1, 82],
		0
	)
	g("8191ac", "191b35", [4, 21, 9, 11, 16, 8, 30, 9, 39, 16, 41, 23])
	g("412438", "862734", [2, 54, 30, 58, 36, 60, 40, 60, 40, 69, 32, 70, 2, 65], 0)
	p("bd8154", [2, 54, 30, 58, 36, 60, 41, 60, 41, 61.9, 36, 61.9, 28, 60, 2, 55.7])
	# Rounded edges in cool nickel and an indigo gasket around the windshield.
	g("101129", "596488", [4, 22, 30, 22, 37, 25, 37, 56, 30, 57, 3, 52], 0)
	p("04071b", [5, 23, 29, 23, 31, 25, 31, 55, 4, 51])
	p("0b0e20", [31, 24, 38, 25, 39, 56, 32, 54])
	_tag(Finish.ENAMEL)
	g("678ebd", "2b345e", WINDSHIELDS[0])
	g("b4cfe7", "3f4973", WINDSHIELDS[1])
	g("ffd896", "c7794d", WINDSHIELDS[2])
	p("dae3ed66", [5.5, 34, 17, 25, 17, 32, 5, 45])
	p("c4dafa82", [19, 38, 29, 29, 29, 33, 19, 42])
	p("282037", [5, 44, 11, 41, 15.5, 41, 16, 51, 5, 49])
	p("191933", [18, 45, 23, 43, 29, 43, 29, 52, 18, 51])
	p("362138", [33, 47, 37, 43, 37, 53, 33, 52])
	_tag(Finish.GLASS)
	g("2f2a43", "100f27", [3, 66, 33, 70, 39, 70, 39, 87, 30, 91, 5, 87])
	for j in 4:
		var y := 68. + 4.5 * j
		p("100e24", [2, y, 29, y + 4, 41, y + 4, 41, y + 7, 29, y + 7, 2, y + 3])
		g(
			"d0a685",
			"645171",
			[2, y, 29, y + 4, 41, y + 4, 41, y + 5.7, 29, y + 5.7, 2, y + 1.36],
			0
		)
	g("161323", "453754", [1, 86, 30, 90, 42, 88, 42, 92, 30, 96, 1, 92], 0)
	box("0d0c22", 2, 92, 11, 8)
	box("645674", 2, 92, 11, 1.5)
	p("96644e", [29, 90, 41, 88, 41, 89, 29, 92, 1, 88, 1, 86])
	# Destination roller, marker hoods and headlamp.
	_panel("775459", "130e20", 6, 11, 26, 10, 2.)
	_panel("0a091a", "170c20", 7, 12, 24, 8, 1.6)
	_tag(Finish.CHROME)
	for x in [4., 35.]:
		dot("0e091c", x, 18., 3.5)
		dot("0f6a71", x, 18., 2.05)
		dot("bffff6", x - .39, 17.68, 1.19)
	dot("0b0920", 11, 64, 8.)
	dot("eaaa63", 11, 63, 6.8)
	dot("634253", 11, 63, 6.)
	dot("0b0c22", 11, 63, 5.3)
	if lens_on:
		dot("ffaf40", 11, 63, 5.)
		dot("fffbd4", 10.9, 62.9, 3.9)
	# Hand grab, shield and bolted brass escutcheon.
	p("150f24", [22, 59, 28, 60, 28, 65, 25, 68, 22, 65])
	p("d7a165", [23, 60, 27, 60.7, 27, 64.5, 25, 66.2, 23, 64.1])
	l("f0cca3", [32, 58, 32, 67], 1.)
	_stud(32., 67., 1.2)
	_stud(32., 58., 1.2)
	_tag(Finish.ENAMEL)


func _fareboards() -> void:
	_panel("110b1e", "b78a58", 173., 7., 106., 16., 3.)
	_panel("0d0c1b", "201426", 174., 8., 104., 13., 2.)
	box("aa7552", 228, 10, 1., 8.8)
	for x in [105., 292.]:
		_panel("1a0d1e", "a58367", x, 72., 52., 13., 2.)
		box("191326", x + 1., 73., 50., 10.)
		_stud(x + 4., 78., .9)
		_stud(x + 48., 78., .9)
	# Route bullet, polished ring and streamline side pinstripes.
	for x in [151., 318.]:
		p("de9954", [x - 34., 63, x + 30., 63, x + 26., 64, x - 24., 64])
		p("ffdc80", [x - 18., 65, x + 21., 65, x + 12., 66, x - 12., 66])
		dot("160d1a", x, 65., 5.6)
		dot("d6a458", x, 65., 4.4)
		p("573445", [x - 2.6, 65, x, 61.9, x + 2.6, 65, x, 68.1])
	_tag(Finish.CHROME)
	dot("261224", 250, 16, 10.5)
	dot("f1c074", 250, 16, 9.1)
	dot("9b3029", 250, 16, 8.26)
	_index("7", V(250, 20.3), "fff9dc", 12.)
	_index("QUEENS", V(201., 18.4), "ffe3a6", 9.8)
	_index("LOCAL", V(131., 81.), "ebc98c", 8.4)
	_index(str(1102 + car), V(318., 81.), "f1d79d", 8.4)
	if car == 0:
		_index("7", V(19, 19.15), "ffdfa0", 8.)


func _paint_plane() -> void:
	_body()
	for i in 8:
		_pane(i)
	for x in DOORS:
		_doors(x)
	if car == 0:
		_cab()
	else:
		_drum_end(9.)
	_drum_end(418.)
	_fareboards()
	if car == 0 and lens_on:
		glow(HEAD, 134., "ff963cf7", .48)
		glass_glint(HEAD, 184., "ffcc67f2")
		dot("fffad8", HEAD.x, HEAD.y, 3.6)
	elif car == 5:
		dot("0a081c", TAIL.x, TAIL.y, 6.6)
		dot("8c4a50", TAIL.x, TAIL.y, 5.)
		dot("130c22", TAIL.x, TAIL.y, 4.)
		if lens_on:
			glow(TAIL, 106., "ff4328db", .53)
			glass_glint(TAIL, 102., "f9504fca")
			dot("ff593a", TAIL.x, TAIL.y, 3.8)
			dot("ffc073", TAIL.x - .52, TAIL.y - .6, 2.6)
	_tag(Finish.ENAMEL)
	var steel := PackedVector2Array()
	for at in holes:
		var pane := _sheet(at)
		if pane.is_empty():
			steel.append(at)
		else:
			_impact(at, pane)
	if car == 0:
		# Blades sit in front of both the windscreen and its fractures.
		l("110c1b", WIPERS[0], .88)
		l("16132a", WIPERS[1], .96)
		l("171525", WIPERS[2], .95)
		l("282034", WIPERS[3], .95)
		_stud(8., 47., 1.23)
		_stud(24., 48., 1.23)
	_tag(Finish.ENAMEL)
	for at in steel:
		_impact(at, PackedVector2Array())
