extends "res://src/batch/plane.gd"
## Projected sandstone, recessed windows and brass uplights. The entrance
## uses the same drawing coordinates, with local transforms for its fittings.
const P = preload("res://missions/new_york/projection.gd")
const VENT_LIP := 3.5
const Escape = preload("res://missions/new_york/fire_escape.gd")
const INK := "0a0922"
const BRASS := "e8af60"
const IVORY := "fff4cb"
# Material indices are also decoded in hotel.gdshader.
const BRICK := 1
const DRESSED := 10
const RUSTICATED := 11
const PAINT := 12
const STAIN := 13
const DIRS := [-1., 1.]
# Cast-iron stars on the ends of the floor ties, level with the escape's
# anchor plates, between the first two brackets of each landing.
const ANCHORS := [Vector2(66., 163.), Vector2(66., 305.), Vector2(66., 447.)]
# Advance of the narrow and wide capitals of the painted sign, as a share
# of the cell the others fill.
const ADVANCE := {"I": .5, "M": 1.14, "W": 1.14}
var _layout := Transform2D.IDENTITY
var _mains := true
var _dead := 0


func _project(a: Array, layout := Transform2D.IDENTITY) -> PackedVector2Array:
	var corners := pts(a)
	for j in corners.size():
		corners[j] = P.point(layout * corners[j])
	return corners


func _active(i: int) -> bool:
	return _mains and not (_dead & (1 << i))


# Keep the original positions in UV so stone grain and rain light stay
# attached to the surface as the view passes the corner.
func _project_batch() -> PackedVector2Array:
	var uv := PackedVector2Array()
	uv.resize(_xy.size())
	for i in _xy.size():
		_xy[i] = _layout * _xy[i]
		uv[i] = _xy[i] + Vector2(160., 0.)
		_xy[i] = P.point(_xy[i])
	return uv


func _flush() -> void:
	_submit(0)


func _submit(band: int) -> void:
	if _tri.is_empty():
		return
	var uv := _project_batch()
	# One indexed batch per material or moving part. Band 1 carries the
	# mortar bed. Bands 2–5 carry the four wings of the revolving door.
	if band > 0:
		for i in uv.size():
			uv[i].y += band * 1024.
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tri, _xy, _tints, uv)
	_clear_batch()


func _clear_batch() -> void:
	_xy = PackedVector2Array()
	_tints = PackedColorArray()
	_tri = PackedInt32Array()


func glow(v: Vector2, r: float, c: Variant, ratio := 1.) -> void:
	super(P.point(_layout * v), r * _layout.x.x, c, ratio)


func l(c: Variant, a: Array, w := 1.5) -> void:
	for i in range(0, a.size() - 2, 2):
		var start := V(a[i], a[i + 1])
		var end := V(a[i + 2], a[i + 3])
		var d := (end - start).orthogonal().normalized() * w * .5
		_add_indices(PackedInt32Array([0, 1, 2, 2, 1, 3]))
		_xy.append_array(PackedVector2Array([start - d, start + d, end - d, end + d]))
		for j in 4:
			_tints.append(paint(c))


# The skyline profile is also the hit boundary. Two shallow setbacks
# expose the crown over the middle pair of rooms.
const PARAPET := [
	0,
	-21,
	36,
	-21,
	36,
	-25,
	162,
	-25,
	162,
	-21,
	290,
	-21,
	290,
	-28,
	351,
	-28,
	351,
	-33,
	408,
	-33,
	408,
	-39,
	492,
	-39,
	492,
	-33,
	549,
	-33,
	549,
	-28,
	610,
	-28,
	610,
	-21,
	738,
	-21,
	738,
	-25,
	864,
	-25,
	864,
	-21,
	900,
	-21
]


func _cornice() -> void:
	# Rain-darkened copper coping. The lip, stepped frieze and soffit
	# project successively further toward the viewer.
	var outline := PARAPET.duplicate()
	outline.append_array([900, -3, 0, -3])
	g("64516c", "17152f", outline)
	l("af98a8", PARAPET, 1.65)
	for z in [36., 738.]:
		box("39243d", z, -22., 126., 11.)
		for j in 8:
			var x: float = z + 7. + j * 15.
			g("795263", "38263e", [x, -21, x + 11, -21, x + 8, -14, x + 2, -14])
			box("907582", x, -21, 11., 1.)
	for i in 2:
		var d := -1. if i == 0 else 1.
		var end := 450. + d * 157.
		# Projecting wings of the centre block have deeper bed joints.
		p(
			"150e29",
			[
				450,
				-35,
				450 + d * 40,
				-35,
				450 + d * 40,
				-29,
				450 + d * 95,
				-29,
				450 + d * 95,
				-24,
				end,
				-24,
				end,
				-12,
				450,
				-12
			]
		)
		for j in 5:
			var a := 450. + d * (38. + j * 23.)
			var y := -25. if j < 2 else -21.
			g("836072", "362d4b", [a, y, a + 21 * d, y, a + 19 * d, -13, a + 2 * d, -13])
			box("b19489", minf(a, a + 21 * d), y, 21., .71)
	# A brass sunrise repeats the fans on the marquee, seen from below.
	for i in range(-4, 5):
		var angle := .282 * i
		var at := V(450., -13.)
		var outer := at + V(33. * sin(angle), -19. * cos(angle))
		var core := at + V(7. * sin(angle), -4. * cos(angle))
		p(
			"b5774f",
			[
				core.x - 1.,
				core.y,
				outer.x - 2.1,
				outer.y,
				outer.x + 2.1,
				outer.y,
				core.x + 1,
				core.y
			]
		)
		l("f5c488", [outer.x - 1.8, outer.y, core.x, core.y], .9)
	for a in [0., 290., 610.]:
		var w := 320. if a == 290. else 290.
		var y := -14. if a == 290. else -10.
		var c := "816272" if a == 290. else "644757"
		g(c, "2f2039", [a, y, a + w, y, a + w, -2, a, -2])
		box("9b878f", a, y, w, 1.23)
		box("191027", a, -3, w, 5.)
	# Deep dentils cut up the reflection in the underside of the eave.
	for i in 45:
		var u := i * 20. + 4.
		g("482e45", "1b112c", [u, -2, u + 12, -2, u + 10, 4, u + 2, 4])
		box("574357", u, -2, 12., 1.)
	_flush()


func _wall() -> void:
	# Two continuous elevations. The shader lays their courses in local
	# units and filters the mortar as it recedes towards the water.
	for end in [0., 900.]:
		var w := 900. if end == 0 else 322.
		if end == 0.:
			g("4f2c42", "633040", [end, -21, end + w, -21, end + w, 434, end, 434])
		else:
			g("3e213f", "331b36", [end, -21, end + w, -21, end + w, 670, end, 670])
	_submit(BRICK)
	for row in P.FLOORS:
		for col in 5:
			_pier_stone(170. + col * 140., 142. * row)
	_submit(RUSTICATED)
	for end in [0., 900.]:
		var w := 900. if end == 0 else 322.
		for i in 4:
			var b := 142. * i
			box("281930", end, b - 3, w, 11.)
			g("110d28a9", "110e2600", [end, b + 6, end + w, b + 6, end + w, b + 38, end, b + 38])
			g("704753", "412b40", [end, b, end + w, b, end + w, b + 5., end, b + 5.])
			box("975f6466", end, b, w, 1.7)
		box("130e22", end, -19, w, 20.)
		box("685770", end, -13, w, 3.)
		box("95829c", end, -13, w, 1.)
		box("4e3f61", end, -5, w, 2.)
	_cornice()
	for i in 3:
		var b := 142. * i
		for col in P.COLUMNS:
			var pane := P.opening(i * P.COLUMNS + col)
			_opening(pane.x + P.APERTURE.x * .5, pane.y)
		for j in 5:
			_pilaster(170. + j * 140., b, 5 + i * 5 + j)
		_west_corner(21., b)
	_flush()
	# Give the projecting stone trim the same fine grain as the corner.
	for i in P.COUNT:
		var pane := P.opening(i)
		var x := pane.x + P.APERTURE.x * .5
		var rise := _rise_at(pane.y)
		_lintel(x - 3., pane.y - rise * .67 - 1., rise)
		_sill(x, pane.y + P.APERTURE.y, rise)
	_submit(DRESSED)


static func _rise_at(y: float) -> float:
	return clampf((P.p(919., y) - P.p(900., y)).y * .84, 3., 13.)


func _return_wall() -> void:
	_flush()
	# The side is the shaded face of the corner. Its piers stay brick all
	# the way to the high granite base. Rain is trapped below the bands.
	for row in 4:
		var y := row * 142.
		g("0b0921b8", "0d0b2400", [900, y + 2, 1222, y + 2, 1222, y + 26, 900, y + 26])
	_flush()
	# Paint and stains sit in the brick. The shader lets the courses and
	# the worn arrises through and flakes the old sign along the joints.
	_ghost_sign()
	_submit(PAINT)
	_weathering()
	_submit(STAIN)
	_foundation()
	_bonded_corner()
	_submit(RUSTICATED)
	for row in 4:
		_string_course(row * 142., row)
	_exit_lintel()
	_submit(DRESSED)
	for deck in Escape.DECKS:
		_fire_door(deck)
	_service_door()
	_vent_grille()
	for at in ANCHORS:
		_anchor(at)
	_flush()
	_downspout()


# Each vertex is a (u, y, n) triple off the return. Draw it where the
# camera sees it, in the hotel mesh's own unfolded coordinates.
func _w(a: Array) -> Array:
	var out := []
	for i in range(0, a.size(), 3):
		var at := P.lift(a[i], a[i + 1], a[i + 2])
		out.append(at.x)
		out.append(at.y)
	return out


func _face(c: Variant, d: Variant, a: Array, axis := 1) -> void:
	g(c, d, _w(a), axis)


# Draw a recessed face only where the opening in the brick shows it.
func _inset(c: Variant, d: Variant, a: Array, opening: PackedVector2Array, axis := 1) -> void:
	var seen := PackedVector2Array()
	for i in range(0, a.size(), 3):
		seen.append(P.wall(a[i], a[i + 1], a[i + 2]))
	for part in Geometry2D.intersect_polygons(seen, opening):
		var flat := []
		for at in part:
			var wall := P.behind(at)
			flat.append(wall.x)
			flat.append(wall.y)
		g(c, d, flat, axis)


func _foundation() -> void:
	# The plinth returns round the corner and disappears into the alley.
	g("16112885", "0c0b25a6", [900, 595, 1222, 595, 1222, 670, 900, 670])
	for i in 7:
		var x := 900. + 46. * i
		g("41334d", "1c162c", [x, 617, x + 45, 617, x + 45, 666, x, 666])
		p("110d24", [x, 617, x + 45, 617, x + 45, 664, x + 43, 662, x + 43, 621, x, 621])
		box("76576b", x, 621, 1.5, 39.)
	g("7e5060", "281b38", [900, 610, 1222, 610, 1222, 618, 900, 618])
	box("976c80", 900, 610, 322, 1.3)
	box("0f0b1f", 900, 618, 322, 3.8)
	box("100d25", 900, 660, 322, 9.)
	box("574568", 900, 660, 322, 1.6)


func _bonded_corner() -> void:
	# Paired front and side faces share a bed joint at the fold. Alternate
	# headers and stretchers so the two walls interlock even at long zoom.
	for floor_id in 4:
		var base := 142. * floor_id + 6.
		var count := 8 if floor_id == 3 else 7
		var step := 22. if floor_id == 3 else 136. / 7.
		for row in count:
			var k := row + floor_id * 7
			var y := base + row * step
			var b := y + step - 1.05
			var x := (863. if k % 2 == 0 else 873.) + 1.6 * sin(k * 4.65)
			if floor_id == 3:
				x = 883. if k % 2 == 0 else 886.
			var end := 915. if k % 2 == 0 else 923.
			var t := .5 + .5 * sin(3.799 * k + 2.63)
			var chip := .4 + 2.3 * pow(t, 4.)
			var side := Color("301c38").lerp(Color("4c3346"), t)
			var face := Color("503042").lerp(Color("704557"), t)
			# Dark bed and a shadow cast back on the flatter running bond.
			g("0c0b1e00", "0b061ad4", [x - 8, y + 4, x + 2, y, x + 2, b + 2, x - 8, b + 6], 0)
			box("160c21", x - .6, y - .3, 900.6 - x, step + .43)
			box("0e0921", 900, y - .3, end - 898, step + .48)
			g("10081dc7", "10091e00", [end, y, end + 8, y + 4, end + 8, b + 7, end, b + 2], 0)
			# Dressed margin around a rough, slightly proud central boss.
			g(face, "764c5b", [x, y, 900, y, 900, b, x, b], 0)
			p("825260", [x, y, x + 2, y + 2, x + 2, b - 2, x, b])
			p("925e69", [x, y, 898 - chip, y, 897, y + 1.5, x + 2, y + 1.8])
			g("472039", "35172f", [x, b - 2, x + 2, b - 3, 899, b - 2, 900, b, x, b])
			g(face.darkened(.23), face, [x + 2, y + 2, 896, y + 1.6, 896, b - 2, x + 2, b - 2.6], 0)
			p("a67072", [896, y + 1.6, 899, y, 900, y + chip, 900, b - 1, 897, b - 2])
			# Cut back the opposite face. Never interpolate across both
			# projection matrices in one triangle.
			g(side, "25132f", [900, y, end, y, end, b, 900, b], 0)
			p("755070", [900, y + chip, 903, y + 2, 903, b - 2, 900, b - 1])
			p("685671", [900, y, end - .9, y, end - 2, y + 1.35, 902, y + 1.8])
			p("190f27", [900, b - 1.6, end - 2, b - 2.5, end - 1, y + 1, end, y, end, b, 900, b])
			# Occasional spalls interrupt the glint at eye level.
			p("442234", [897 - chip, y, 900, y, 900, y + chip, 898, y + .66 * chip])
			if k % 3 != 0:
				p(
					"f0b29c99",
					[899, y + chip, 900, y + chip, 900, b - 3 - t * 5, 899.35, b - 6 - t * 6]
				)
			if k % 4 == 0:
				p(
					"32132582",
					[x + 2, y + 3, x + 9, y + 1.4, x + 5, y + 5, x + 4, y + 11, x + 2, y + 9]
				)
				l("dca89570", [x + 2, y + 9, x + 4, y + 11, x + 4.6, y + 7], .6)
			if k % 7 == 4:
				l("1b0e2592", [884, y + 1, 887, y + 4, 886, y + 7, 889, y + 8, 888, y + 13], .69)
				l("fbd29f46", [887.6, y + 4, 886.5, y + 6.8, 888, y + 7.36], .54)
			if k % 4 == 3:
				p("21142cba", [x + 4, b - 2.1, x + 7, b - 5.3, x + 10, b - 3.9, x + 13, b - 1.5])
				l("d3897b90", [x + 4, b - 1.7, x + 7, b - 4.8, x + 9, b - 3.2], .54)
	# The lowest corner stands on a heavier polished water table.
	g("805362", "39263f", [879, 608, 900, 608, 900, 664, 879, 664], 0)
	g("3d2749", "201835", [900, 608, 923, 608, 923, 664, 900, 664], 0)
	for y in [608., 615., 655., 661.]:
		box("150c21", 876, y, 24, 4.)
		box("ba775e", 876, y, 24, 1.65)
		box("120a24", 900, y, 26, 4.)
		box("855777", 900, y, 26, 1.65)


func _string_course(y: float, row: int) -> void:
	# The course lines up with each front cornice. Seen from below, the
	# soffit casts a wide cool shadow onto the row behind it.
	var d := 3. + 5. * (1. - row / 3.)
	for end in [0., 1.]:
		var x := 851. if end == 0 else 900.
		var w := 49. if end == 0 else 322.
		g("0b081dbd", "10082000", [x, y + 4, x + w, y + 4, x + w, y + 10 + d, x, y + 10 + d])
		box("120a21", x, y + 3, w, 2.65 + d * .39)
		box("31243a", x, y - .8, w, 6.5)
		g(
			"896477" if end == 0 else "69536b",
			"372237",
			[x, y - 1, x + w, y - 1, x + w, y + 4, x, y + 4]
		)
		box("d18a78" if end == 0 else "8d779c", x, y - .95, w, 1.48)
		box("0c0a20", x, y + 4, w, 1.2)
		if row == 3:
			box("170d24", x, y + 6, w, 7.)
			box("81516a", x, y + 6, w, 2.)
			box("473956", x, y + 8, w, 2.7)
	for i in 8:
		var a := 923. + i * 39.
		var size := 9. + 11. * sin(1.4 * i + row)
		p("b5bcde9a", [a, y - 1.1, a + 16 + size, y - 1.15, a + 12 + size, y - .4, a + 5, y + .5])
	box("a66c74", 895, y - 2, 5, 7.)
	box("704563", 900, y - 2, 6, 7.6)
	box("efb391", 897, y - 2, 3, 1.4)


func _downspout() -> void:
	# A rain-polished iron leader at the far end, held off the brick by
	# straps. Its strips face the camera and the alley shade beside it.
	var u := 314.
	var axis := 6.5
	var r := 3.6
	var strips := 6
	for y in [12., 152., 294., 436., 556.]:
		_face("120c21a8", "120c2100", [u - 7, y, 0, u + 6, y, 0, u + 6, y + 13, 0, u - 7, y + 13, 0])
	_face("0c081fb0", "0c081e00", [u - 2, -4, 0, u + 7, -4, 0, u + 7, 666, 0, u - 2, 666, 0], 0)
	for j in strips:
		var a := lerpf(-1.75, 1.3, float(j) / strips)
		var b := lerpf(-1.75, 1.3, float(j + 1) / strips)
		var lit := clampf(1.1 - absf((a + b) * .5 + .55), 0., 1.)
		var top := Color("34466f").lerp(Color("8a94c4"), lit * lit)
		var low := Color("0b0b20").lerp(Color("3a3d64"), lit)
		_face(
			top,
			low,
			[
				u - cos(a) * r / .914,
				-6,
				axis + sin(a) * r,
				u - cos(b) * r / .914,
				-6,
				axis + sin(b) * r,
				u - cos(b) * r / .914,
				664,
				axis + sin(b) * r,
				u - cos(a) * r / .914,
				664,
				axis + sin(a) * r
			]
		)
	# Beads run down the lit flank and break at each joint.
	for i in 15:
		var y := 6. + 42. * i
		var size := 8. + 12. * (1. + sin(1.89 * i))
		var side := axis + r * .95
		_face(
			"bce3ff93",
			"bce3ff00",
			[u - 1.4, y, side, u - 1., y, side, u - 1., y + size, side, u - 1.5, y + size * .6, side]
		)
	for y in [16., 156., 298., 440., 560.]:
		# Strap, wall plate and the nut that clamps the band.
		_face("2a1830", "120a1c", [u - 6, y - 4, 0, u + 6, y - 4, 0, u + 6, y + 6, 0, u - 6, y + 6, 0])
		_face(
			"b3836e",
			"38263a",
			[u - 5, y, axis + r + .6, u + 4, y, axis + r + .6, u + 4, y + 4, axis + r + .6, u - 5, y + 4, axis + r + .6]
		)
		_face("dda37c", "dda37c", [u - 5, y, axis + r + .7, u + 4, y, axis + r + .7, u + 4, y + .8, axis + r + .7, u - 5, y + .8, axis + r + .7])
		_face("0e091a", "0e091a", [u - 6, y + 1, 0, u - 6, y + 1, 3, u - 6, y + 3, 3, u - 6, y + 3, 0])
	# Leader head under the coping.
	_face("4a5070", "141530", [u - 8, -12, 9, u + 6, -12, 9, u + 5, 4, 8, u - 7, 4, 8])
	_face("8d93bd", "8d93bd", [u - 8, -12, 9.2, u + 6, -12, 9.2, u + 6, -11, 9.2, u - 8, -11, 9.2])
	_face("070614", "1a1a34", [u - 7, 4, 8, u + 5, 4, 8, u + 5, 4, 0, u - 7, 4, 0])


func _ghost_sign() -> void:
	# Painted when the hotel was new, then left to the weather. It sits
	# between the lowest landing and the feeds, where the camera sees past
	# the ironwork. Oxblood ground, cream gothic capitals and a ruled
	# border. Seen this far round the corner the wall shortens every
	# width, so the stems are cut heavy and the bars light.
	var a := 94.
	var b := 228.
	var top := 460.
	var bottom := 552.
	p("4a1222dc", [900 + a, top, 900 + b, top, 900 + b, bottom, 900 + a, bottom])
	var x0 := 900 + a + 5.
	var x1 := 900 + b - 5.
	var y0 := top + 4.
	var y1 := bottom - 4.
	var rule := "ead8aecc"
	p(rule, [x0, y0, x1, y0, x1, y0 + 1.3, x0, y0 + 1.3])
	p(rule, [x0, y1 - 1.3, x1, y1 - 1.3, x1, y1, x0, y1])
	p(rule, [x0, y0 + 1.3, x0 + 3., y0 + 1.3, x0 + 3., y1 - 1.3, x0, y1 - 1.3])
	p(rule, [x1 - 3., y0 + 1.3, x1, y0 + 1.3, x1, y1 - 1.3, x1 - 3., y1 - 1.3])
	var mid := (a + b) * .5
	_sign_line("HOTEL", mid, 470., Vector2(12., 12.), 4., Vector2(3.8, 1.5))
	_sign_line("MARLOWE", mid, 487., Vector2(14., 28.), 1.5, Vector2(4.6, 1.9))
	p(rule, [900 + a + 22, 520, 900 + b - 22, 520, 900 + b - 22, 521.3, 900 + a + 22, 521.3])
	_sign_line("FIREPROOF", mid, 527., Vector2(11., 13.), 1.5, Vector2(3.4, 1.4))


## One line of capitals centred on `mid`: cells of `size`, `gap` apart,
## with stems `pen.x` wide and bars `pen.y` high.
func _sign_line(text: String, mid: float, y: float, size: Vector2, gap: float, pen: Vector2) -> void:
	var width := -gap
	for ch in text:
		width += size.x * ADVANCE.get(ch, 1.) + gap
	# The drop shade first, then the cream over it.
	for pass_id in 2:
		var shift := Vector2(2., 1.1) if pass_id == 0 else Vector2.ZERO
		var tint := "12080cb0" if pass_id == 0 else "f3e3bfdc"
		var x := mid - width * .5
		for ch in text:
			var cell := Vector2(size.x * ADVANCE.get(ch, 1.), size.y)
			for shape in _glyph(ch, cell, pen):
				var points := []
				for k in range(0, shape.size(), 2):
					points.append(900. + x + shift.x + shape[k] * cell.x)
					points.append(y + shift.y + shape[k + 1] * cell.y)
				p(tint, points)
			x += cell.x + gap


## The pieces of one gothic capital in a unit cell. Stems are `pen.x`
## wide and bars `pen.y` high in a cell of `cell`. The pieces never
## overlap, so thin paint keeps an even tone.
static func _glyph(ch: String, cell: Vector2, pen: Vector2) -> Array:
	var s := pen.x / cell.x
	var b := pen.y / cell.y
	var c := s * .6
	match ch:
		"H":
			return [_cell(0., 0., s, 1.), _cell(1. - s, 0., 1., 1.), _cell(s, .47 - b * .5, 1. - s, .47 + b * .5)]
		"O":
			return [
				[0., b, c, 0., 1. - c, 0., 1., b],
				_cell(0., b, s, 1. - b),
				_cell(1. - s, b, 1., 1. - b),
				[0., 1. - b, 1., 1. - b, 1. - c, 1., c, 1.],
			]
		"T":
			return [_cell(0., 0., 1., b), _cell(.5 - s * .5, b, .5 + s * .5, 1.)]
		"E":
			return [
				_cell(0., 0., s, 1.),
				_cell(s, 0., 1., b),
				_cell(s, .47 - b * .5, .86, .47 + b * .5),
				_cell(s, 1. - b, 1., 1.),
			]
		"L":
			return [_cell(0., 0., s, 1.), _cell(s, 1. - b, 1., 1.)]
		"F":
			return [_cell(0., 0., s, 1.), _cell(s, 0., 1., b), _cell(s, .47 - b * .5, .84, .47 + b * .5)]
		"I":
			return [_cell(.5 - s * .5, 0., .5 + s * .5, 1.)]
		"P", "R":
			var m := .56 if ch == "P" else .54
			var bowl := [
				_cell(0., 0., s, 1.),
				[s, 0., 1. - c, 0., 1., b, s, b],
				_cell(1. - s, b, 1., m - b),
				[s, m - b, 1., m - b, 1. - c, m, s, m],
			]
			if ch == "R":
				bowl.append([.36, m, .36 + s, m, 1., 1., 1. - s, 1.])
			return bowl
		"A":
			# Two legs meet in a flat head; the bar spans the counter.
			var leg := s * .9
			var head := .17
			var inner := 1. - (.5 - leg) / (.5 - head)
			var bar := [.62, .62 + b]
			var edge := func(y: float) -> float: return leg + (.5 - head) * (1. - y)
			return [
				[0., 1., .5 - head, 0., .5, 0., .5, inner, leg, 1.],
				[1., 1., 1. - leg, 1., .5, inner, .5, 0., .5 + head, 0.],
				[
					edge.call(bar[0]), bar[0], 1. - edge.call(bar[0]), bar[0],
					1. - edge.call(bar[1]), bar[1], edge.call(bar[1]), bar[1],
				],
			]
		"M", "W":
			# Upright stems and a vee between them, open at the top for the
			# M and at the foot for the W.
			var v := (1. - 2. * s) * .4
			var vee := [s, 0., s + v, 0., .5, .4, 1. - s - v, 0., 1. - s, 0., 1. - s, .3, .5, .68, s, .3]
			if ch == "W":
				for k in range(1, vee.size(), 2):
					vee[k] = 1. - vee[k]
			return [_cell(0., 0., s, 1.), _cell(1. - s, 0., 1., 1.), vee]
	return []


static func _cell(x0: float, y0: float, x1: float, y1: float) -> Array:
	return [x0, y0, x1, y0, x1, y1, x0, y1]


func _weathering() -> void:
	# Rust bleeds from every anchor of the fire escape. The streaks are
	# drawn on the brick so the shader can stretch them down the courses.
	for deck in Escape.DECKS:
		for u in Escape.BRACKETS:
			var length := 34. + fposmod(u * 3.7 + deck * .61, 44.)
			if deck == Escape.DECKS[2]:
				# Short runs here leave the painted sign legible.
				length = 9. + fposmod(u * .37, 6.)
			g(
				"6a2a1aa0",
				"5c241700",
				[
					900 + u - 3.,
					deck + 36,
					900 + u + 3.,
					deck + 36,
					900 + u + 1.4,
					deck + 36 + length,
					900 + u - 1.8,
					deck + 36 + length
				]
			)
		for i in 15:
			var u := Escape.SPAN.x + 5. + i * 11. + 3. * sin(i * 2.3 + deck)
			var length := 9. + fposmod(i * 7.31 + deck * .37, 30.)
			var w := .8 + .7 * fposmod(i * .618, 1.)
			g(
				"5a221684",
				"4a1d1400",
				[
					900 + u - w,
					deck + 3,
					900 + u + w,
					deck + 3,
					900 + u + w * .4,
					deck + 3 + length,
					900 + u - w * .5,
					deck + 3 + length
				]
			)
		# Water off the door sill darkens the courses below each landing.
		var a: float = 900 + Escape.DOOR.x
		var b: float = 900 + Escape.DOOR.y
		g("0c081488", "0c081400", [a - 4, deck + 6, b + 4, deck + 6, b + 1, deck + 40, a - 1, deck + 40])
	# Grease and soot climb the brick above the kitchen vent in tongues
	# that fade as they rise, tallest over the middle of the grille.
	var vent: Vector4 = Escape.VENT
	for i in 9:
		var t := i / 8.
		var u := lerpf(vent.x - 4., vent.y + 4., t) + 3. * sin(i * 2.7)
		var half := 7. + 4. * fposmod(i * .618, 1.)
		var reach := 70. + 120. * (1. - absf(t - .45) * 1.7) + 25. * sin(i * 1.9)
		var foot := vent.z - 2.
		g(
			"08060c00",
			"08060c66",
			[
				900 + u - half,
				foot,
				900 + u - half * .55,
				foot - reach * .55,
				900 + u + half * .2,
				foot - reach,
				900 + u + half * .7,
				foot - reach * .5,
				900 + u + half,
				foot
			]
		)
	# Each tie star weeps rust down the courses below it.
	for at in ANCHORS:
		var length := 16. + fposmod(at.x * .37 + at.y * .11, 22.)
		g(
			"6a2a1a90",
			"5c241700",
			[
				900 + at.x - 2.6,
				at.y + 3,
				900 + at.x + 2.6,
				at.y + 3,
				900 + at.x + 1.2,
				at.y + 3 + length,
				900 + at.x - 1.6,
				at.y + 3 + length
			]
		)
	# Grease weeps from the bottom angle of the vent and runs down the
	# courses, darkest at the frame.
	for i in 6:
		var u := lerpf(vent.x + 2., vent.y - 2., i / 5.) + 2.5 * sin(i * 3.1)
		var length := 10. + fposmod(i * 11.3, 26.)
		var w := .9 + .6 * fposmod(i * .618, 1.)
		var foot := vent.w + 4.
		g(
			"2a160e90",
			"2a160e00",
			[
				900 + u - w,
				foot,
				900 + u + w,
				foot,
				900 + u + w * .5,
				foot + length,
				900 + u - w * .4,
				foot + length
			]
		)
	# Damp spreads up from the alley along the foot of the wall.
	for i in 9:
		var u := 8. + i * 36. + 9. * sin(i * 1.7)
		var rise := 20. + fposmod(i * 13.7, 28.)
		g("0a081300", "0a0813a8", [900 + u - 18, 600 - rise, 900 + u + 18, 600 - rise, 900 + u + 22, 612, 900 + u - 20, 612])


func _exit_lintel() -> void:
	# Dressed stone over the service door, a little proud of the brick.
	var a: float = Escape.EXIT.x - 7.
	var b: float = Escape.EXIT.y + 7.
	var top: float = Escape.EXIT_TOP - 13.
	var low: float = Escape.EXIT_TOP - 2.5
	_face("8a6474", "4a3048", [a, top, 1.6, b, top, 1.6, b, low, 1.6, a, low, 1.6])
	_face("1a0f22", "2a1a30", [a, low, 1.6, b, low, 1.6, b, low, 0, a, low, 0])
	_face("c49a8e", "c49a8e", [a, top, 1.7, b, top, 1.7, b, top + 1., 1.7, a, top + 1., 1.7])
	var k := (a + b) * .5
	_face("5e3a4c", "3a2236", [k - 4, top, 1.7, k + 4, top, 1.7, k + 3, low, 1.7, k - 3, low, 1.7])


func _fire_door(deck: float) -> void:
	_steel_door(Escape.DOOR.x, Escape.DOOR.y, deck - Escape.DOOR_HEIGHT, deck, 4., false)


func _service_door() -> void:
	_steel_door(Escape.EXIT.x, Escape.EXIT.y, Escape.EXIT_TOP, Escape.STEP_TOP, 5., true)


func _steel_door(a: float, b: float, top: float, bottom: float, depth: float, kitchen: bool) -> void:
	# The leaf sits back in the brick. From the pavement the camera sees
	# the far cheek of the opening and the head, never the near cheek.
	var back := -depth
	var hole := PackedVector2Array(
		[P.wall(a, top), P.wall(b, top), P.wall(b, bottom), P.wall(a, bottom)]
	)
	_face("0a07144a", "0a071400", [a - 6, top - 6, 0, b + 6, top - 6, 0, b + 6, bottom, 0, a - 6, bottom, 0])
	_inset("3a394e", "232231", [a, top, back, b, top, back, b, bottom, back, a, bottom, back], hole)
	# Two pressed panels on the hotel doors. The kitchen door is plate
	# with rivets along its seams, a kick plate and a heavy pull.
	var fields := [Vector2(top + 9., top + 33.), Vector2(top + 42., bottom - 14.)]
	if kitchen:
		fields = [Vector2(top + 7., bottom - 16.)]
	for field in fields:
		var x0 := a + 4.5
		var x1 := b - 4.5
		var y0: float = field.x
		var y1: float = field.y
		var e := 1.2
		_inset("2b2a3a", "1d1c2a", [x0 + e, y0 + e, back, x1 - e, y0 + e, back, x1 - e, y1 - e, back, x0 + e, y1 - e, back], hole)
		_inset("5a5a78", "5a5a78", [x0, y0, back, x1, y0, back, x1 - e, y0 + e, back, x0 + e, y0 + e, back], hole)
		_inset("121120", "121120", [x0 + e, y1 - e, back, x1 - e, y1 - e, back, x1, y1, back, x0, y1, back], hole)
		_inset("6b5a70", "4a4058", [x0, y0, back, x0 + e, y0 + e, back, x0 + e, y1 - e, back, x0, y1, back], hole)
		_inset("15131f", "15131f", [x1 - e, y0 + e, back, x1, y0, back, x1, y1, back, x1 - e, y1 - e, back], hole)
	if kitchen:
		var rivets := []
		for y in [top + 3.5, bottom - 11.5]:
			for i in 7:
				rivets.append(Vector2(a + 3. + i * (b - a - 6.) / 6., y))
		for i in 9:
			var y := top + 3.5 + i * (bottom - top - 15.) / 8.
			rivets.append(Vector2(a + 2.4, y))
			rivets.append(Vector2(b - 2.4, y))
		for r in rivets:
			_inset("8f86a0", "3a3850", [r.x - .7, r.y - .7, back, r.x + .7, r.y - .7, back, r.x + .7, r.y + .7, back, r.x - .7, r.y + .7, back], hole)
	# Kick plate, worn bright along its upper edge.
	_inset("4a4a5e", "2e2d3c", [a + 1.5, bottom - 9, back, b - 1.5, bottom - 9, back, b - 1.5, bottom - 1, back, a + 1.5, bottom - 1, back], hole)
	_inset("9a96b4", "9a96b4", [a + 1.5, bottom - 9, back, b - 1.5, bottom - 9, back, b - 1.5, bottom - 8.3, back, a + 1.5, bottom - 8.3, back], hole)
	# Hinges on the near side, a closer at the head and the handle.
	for y in [top + 8., (top + bottom) * .5, bottom - 14.]:
		_inset("0b0a16", "0b0a16", [a - .2, y, back + .4, a + 1.4, y, back + .4, a + 1.4, y + 7, back + .4, a - .2, y + 7, back + .4], hole)
		_inset("8a7f92", "8a7f92", [a + .3, y, back + .5, a + .8, y, back + .5, a + .8, y + 7, back + .5, a + .3, y + 7, back + .5], hole)
	if not kitchen:
		_inset("4c4a62", "1e1d2c", [a + 2, top + 1.5, back + 3, a + 15, top + 1.5, back + 3, a + 15, top + 6, back + 3, a + 2, top + 6, back + 3], hole)
		_inset("0c0b18", "0c0b18", [a + 2, top + 6, back + 3, a + 15, top + 6, back + 3, a + 15, top + 6, back, a + 2, top + 6, back], hole)
		_inset("9a96b4", "9a96b4", [a + 15, top + 2.5, back + 2.5, b - 2, top + 1, back + 2.5, b - 2, top + 1.8, back + 2.5, a + 15, top + 3.3, back + 2.5], hole)
	var grip := top + (bottom - top) * .52
	_inset("0d0c1a", "0d0c1a", [b - 7, grip - 2.5, back, b - 3.5, grip - 2.5, back, b - 3.5, grip + 2.5, back, b - 7, grip + 2.5, back], hole)
	if kitchen:
		_inset("b4a8b8", "4a4458", [b - 6.2, grip - 9, back + 2.4, b - 4.6, grip - 9, back + 2.4, b - 4.6, grip + 9, back + 2.4, b - 6.2, grip + 9, back + 2.4], hole, 0)
		_inset("15131f", "15131f", [b - 6.2, grip + 9, back + 2.4, b - 4.6, grip + 9, back + 2.4, b - 4.6, grip + 9, back, b - 6.2, grip + 9, back], hole)
	else:
		_inset("c9b9b8", "5a5068", [b - 5.8, grip - .9, back + 1.6, b - 15, grip - .2, back + 1.6, b - 15, grip + 1.2, back + 1.6, b - 5.8, grip + .9, back + 1.6], hole)
	# Far cheek of the opening, the head soffit, then the steel frame.
	_inset("3c2438", "1a1024", [b, top, back, b, top, 0, b, bottom, 0, b, bottom, back], hole)
	_inset("09060f", "1a0f1f", [a, top, back, b, top, back, b, top, 0, a, top, 0], hole)
	var f := 2.6
	_face("4a4660", "26243a", [a - f, top - f, 1.2, a, top - f, 1.2, a, bottom, 1.2, a - f, bottom, 1.2])
	_face("4a4660", "26243a", [b, top - f, 1.2, b + f, top - f, 1.2, b + f, bottom, 1.2, b, bottom, 1.2])
	_face("5a5672", "3a364e", [a, top - f, 1.2, b, top - f, 1.2, b, top, 1.2, a, top, 1.2])
	_face("0c0a18", "0c0a18", [a, top, 1.2, b, top, 1.2, b, top, 0, a, top, 0])
	_face("8a87ad", "8a87ad", [a - f, top - f, 1.3, b + f, top - f, 1.3, b + f, top - f + .7, 1.3, a - f, top - f + .7, 1.3])
	_face("9692b8", "4a4864", [a - f, top - f, 0, a - f, top - f, 1.2, a - f, bottom, 1.2, a - f, bottom, 0])
	if kitchen:
		return
	# Rusted steel angle bridging the opening.
	_face("6a3a36", "3a2030", [a - 8, top - 9, 2, b + 8, top - 9, 2, b + 8, top - 4, 2, a - 8, top - 4, 2])
	_face("120a1a", "1e1222", [a - 8, top - 4, 2, b + 8, top - 4, 2, b + 8, top - 4, 0, a - 8, top - 4, 0])
	_face("c08a70", "c08a70", [a - 8, top - 9, 2.1, b + 8, top - 9, 2.1, b + 8, top - 8.3, 2.1, a - 8, top - 8.3, 2.1])


func _vent_grille() -> void:
	# The kitchen exhaust: a sooty duct behind galvanised blades that
	# slope down and out, in a bolted angle frame a little proud of the
	# brick. Only the dull warmth of the fan shows low between the blades.
	var a: float = Escape.VENT.x
	var b: float = Escape.VENT.y
	var top: float = Escape.VENT.z
	var bottom: float = Escape.VENT.w
	var hole := PackedVector2Array(
		[P.wall(a, top), P.wall(b, top), P.wall(b, bottom), P.wall(a, bottom)]
	)
	_face("09060fa0", "09060f00", [a - 6, top - 4, 0, b + 6, top - 4, 0, b + 6, bottom + 8, 0, a - 6, bottom + 8, 0])
	# The duct, its far side and the soffit over it. A power cut turns
	# the warmth cold.
	_inset("100a10", "3a1a12", [a, top, -9, b, top, -9, b, bottom, -9, a, bottom, -9], hole)
	_inset("1a1020", "0a0610", [b, top, -9, b, top, 0, b, bottom, 0, b, bottom, -9], hole)
	_inset("07050b", "07050b", [a, top, 0, b, top, 0, b, top, -9, a, top, -9], hole)
	var blades := 6
	var pitch := (bottom - top) / blades
	for i in blades:
		var y := top + i * pitch
		# Each blade is dark where it meets the duct and catches the
		# light along its lip. Grease dulls the middle of the run.
		var grime := "26232f" if i % 2 == 0 else "2e2a36"
		_inset(grime, "5c5a6e", [a, y, -5, b, y, -5, b, y + pitch - .6, 0, a, y + pitch - .6, 0], hole)
		_inset("a8a6c0", "a8a6c0", [a, y + pitch - 1.1, -.4, b, y + pitch - 1.1, -.4, b, y + pitch - .6, 0, a, y + pitch - .6, 0], hole)
	var f := VENT_LIP
	_face("5a576e", "2a283c", [a - f, top - f, 1, b + f, top - f, 1, b + f, top, 1, a - f, top, 1])
	_face("3e3c52", "222034", [a - f, bottom, 1, b + f, bottom, 1, b + f, bottom + f, 1, a - f, bottom + f, 1])
	_face("4a475e", "2a283c", [a - f, top, 1, a, top, 1, a, bottom, 1, a - f, bottom, 1])
	_face("4a475e", "2a283c", [b, top, 1, b + f, top, 1, b + f, bottom, 1, b, bottom, 1])
	_face("0c0a16", "0c0a16", [a, top, 1, b, top, 1, b, top, 0, a, top, 0])
	# The bottom angle sheds the rain: a lit nose over its shadow.
	_face("9692b8", "9692b8", [a - f, bottom + f - .7, 1.1, b + f, bottom + f - .7, 1.1, b + f, bottom + f, 1.1, a - f, bottom + f, 1.1])
	_face("0a0812", "0a081200", [a - f, bottom + f, 1, b + f, bottom + f, 1, b + f, bottom + f + 2.5, 0, a - f, bottom + f + 2.5, 0])
	# Bolts at the corners and the middle of the long sides.
	for at in [
		Vector2(a - f * .5, top - f * .5), Vector2(b + f * .5, top - f * .5),
		Vector2(a - f * .5, bottom + f * .5), Vector2(b + f * .5, bottom + f * .5),
		Vector2((a + b) * .5, top - f * .5), Vector2((a + b) * .5, bottom + f * .5),
	]:
		_face("a4a0bc", "2c2a3c", [at.x - .9, at.y - .45, 1.4, at.x + .9, at.y - .45, 1.4, at.x + .9, at.y + .45, 1.4, at.x - .9, at.y + .45, 1.4])


func _anchor(at: Vector2) -> void:
	# A five-point star cast round the nut of a floor tie, rusted like the
	# escape and proud of the brick. Its foot shows as a dark flank on the
	# near side, and the alley shade throws its shadow away from the lamp.
	var lamp: Vector3 = Escape.LAMP
	var cast := (at - Vector2(lamp.x, lamp.y)) * (1.2 / (lamp.z - 1.2))
	var face := []
	var foot := []
	var shade := []
	for i in 10:
		var turn := -PI * .5 + i * PI / 5.
		var r := 7. if i % 2 == 0 else 2.9
		var u := at.x + cos(turn) * r / .914
		var y := at.y + sin(turn) * r
		face.append_array([u, y, 1.2])
		foot.append_array([u, y, 0.])
		shade.append_array([u + cast.x - .4, y + cast.y + 1.2, 0.])
	_face("0a061470", "0a061440", shade)
	_face("2a1610", "120a0a", foot)
	_face("7a4632", "321a14", face)
	# The nut, a bright arris along its top and the tie's square end.
	_face("9a6a4c", "3a2218", [at.x - 1.8, at.y - 1.8, 2.2, at.x + 1.8, at.y - 1.8, 2.2, at.x + 1.8, at.y + 1.8, 2.2, at.x - 1.8, at.y + 1.8, 2.2])
	_face("e0a07a", "e0a07a", [at.x - 1.8, at.y - 1.8, 2.3, at.x + 1.8, at.y - 1.8, 2.3, at.x + 1.8, at.y - 1.2, 2.3, at.x - 1.8, at.y - 1.2, 2.3])
	_face("b07a58", "4a2a1c", [at.x - .8, at.y - .8, 3., at.x + .8, at.y - .8, 3., at.x + .8, at.y + .8, 3., at.x - .8, at.y + .8, 3.])


func _west_corner(x: float, b: float) -> void:
	for j in 7:
		var y := b + j * 20. + 6.
		g("463149", "382138", [x - 19, y, x + 20, y, x + 20, y + 19, x - 19, y + 19], 0)
		box("78546466", x - 19, y, 39, 1.7)
		box("291432", x + 17, y, 3, 19.)
		box("150c21", x - 18, y + 18, 38, 1.)


func _opening(x: float, y: float) -> void:
	# The window sits roughly a foot behind the brick. Looking up from the
	# street, we see the left return and the underside of the lintel. Use
	# the same receding direction as the side elevation at this height.
	var lip := x - 49.
	var back := x - 41.
	var right := x + 46.
	var bottom := y + 92.
	var rise := _rise_at(y)
	var top := y - rise * .67
	# Contact of projecting units with the face of the building.
	p(
		"110920a0",
		[
			lip - 2,
			top - 6,
			right + 3,
			top - 9,
			right + 10,
			top - 2,
			right + 10,
			bottom,
			lip + 3,
			bottom
		]
	)
	box("0b091b", lip - 1., top - 1., right - lip + 3., bottom - top + 2.)
	g("634154", "311b38", [lip - 2., top, lip + 1., top, lip + 1., bottom, lip - 2., bottom])
	# Broad angled masonry. Mortar joints run into the opening and become
	# less steep near the street. The room's light tints its inner edge.
	g("694554", "180d25", [lip, top, back, y, back, bottom, lip, bottom - 1.], 0)
	l("855568", [lip, top, lip, bottom - 1.], 1.39)
	g("171024e6", "17092200", [lip, top, back, y, back, y + 31, lip, y + 14])
	for i in range(1, 5):
		var z: float = y - 1. + (bottom - y) * .2 * i
		var dy := rise * (670. - z) / (670. - y)
		l("0e091a", [lip, z - dy, back, z], 1.27)
		l("8a536b", [lip + .3, z - dy + 1.2, back - 1., z + .3], .71)
	# Overhead stone, iron retaining strip and the lacquered inner stop.
	g("0c081c", "211127", [lip, top, right, top, right, y, back, y])
	p("130a22", [back - 2.5, y - 3., right, y - 3., right, bottom, back - 2.5, bottom])
	l("26142a", [back - 2.5, bottom, back - 2.5, y - 3., right, y - 3.], 1.05)
	box("17102a", back - 1.67, y - 1.5, 1.78, bottom - y + 1.5)
	box("28162d", x + 41.75, y - 2., 1.28, bottom - y + 2.)
	g("251127", "5b3446", [x + 43, y, right, top, right, bottom, x + 43, bottom], 0)
	l("28142d", [right, top, right, bottom], 1.76)
	box("0d081d", back + .3, y - .86, 82., 1.13)


func _lintel(x: float, y: float, rise: float) -> void:
	var d := rise * .29
	p("130b22", [x - 52, y, x + 47, y, x + 53, y + d, x - 46, y + d])
	p("4c2743", [x + 47, y - 11, x + 53, y - 11 + d, x + 53, y + d, x + 47, y])
	for side in DIRS:
		var a: float = x + 49. * side
		g("814453", "4e2c43", [a, y, x + 5 * side, y, x + 13 * side, y - 11, x + 52 * side, y - 11])
		p("be787959", [a, y - 4, x + 9 * side, y - 3, x + 13 * side, y - 10, x + 51 * side, y - 10])
		p(
			"2c172f",
			[x + 7 * side, y + 1, x + 14 * side, y, x + 28 * side, y - 14, x + 16 * side, y - 12]
		)
		p(
			"945b69",
			[x + 7 * side, y, x + 14 * side, y - 1, x + 23 * side, y - 13, x + 14 * side, y - 13]
		)
		l("d99a9160", [x + 8 * side, y, x + 22 * side, y - 13], 1.3)
	p("371832", [x - 8, y + 1, x + 8, y + 1, x + 11, y + d + 1, x - 4, y + d + 1])
	g("995c66", "612736", [x - 11, y - 17, x + 11, y - 17, x + 7, y + 1, x - 7, y + 1])
	p("e0a296", [x - 11, y - 17, x - 8, y - 15, x - 6, y, x - 7, y + 1])
	p("2d173181", [x + 8, y - 15, x + 11, y - 17, x + 7, y + 1, x + 5, y])
	box("d28f80", x - 11, y - 17, 22, .97)
	for side in DIRS:
		# The joint between voussoirs follows the pitch of the fan.
		p(
			"27162d",
			[x + 29 * side, y, x + 31 * side, y, x + 36 * side, y - 11, x + 34 * side, y - 11]
		)
		l("a77170", [x + 30 * side, y - .8, x + 35 * side, y - 11], .8)
		l("935e65", [x + 24 * side, y - 10, x + 50 * side, y - 10], 1.37)
	g("35172c", "643045", [x - 8, y - 14, x + 8, y - 14, x + 5, y - 1, x - 5, y - 1])
	p("a7665c", [x - 5, y - 11, x, y - 14, x + 5, y - 11, x, y - 2])
	p("dea488", [x - 5, y - 11, x, y - 14, x, y - 3])
	l("c69983", [x - 10, y - 16, x - 7, y], 1.1)


func _sill(x: float, b: float, rise: float) -> void:
	var lft := x - 52.
	var rgt := x + 45.
	var drop := rise * .36
	# Black underside, copper drip channel, then the wet face and one
	# broken reflection. A cast shadow attaches the slab to the facade.
	p("0c081fbc", [lft + 2, b + 2, rgt + 4, b + 1, rgt + 11, b + 10, lft + 12, b + 10])
	p("180e27", [lft, b + 5, rgt, b + 5, rgt + 6, b + 5 + drop, lft + 6, b + 5 + drop])
	p("533046", [rgt, b, rgt + 6, b + drop, rgt + 6, b + 5 + drop, rgt, b + 5])
	l("c9877b", [rgt, b, rgt + 6, b + drop], 1.)
	g("9a5c5e", "49233f", [lft, b, rgt, b, rgt, b + 5, lft, b + 5])
	box("dd8e80", lft, b, 100, 1.21)
	p("edc1ae", [x - 38, b, x + 21, b, x + 25, b + .71, x - 8, b + 1.17, x - 31, b + .81])
	box("fff0c8", x - 28, b + .18, 17, .59)


func _pier_stone(x: float, b: float) -> void:
	# Fluted piers stand in front of the infill. Shadows fall across the
	# brick on the lee side, never across the playable glass.
	var low := b + 140.
	var top := b + 5.
	var proud := absf(x - 450.) == 140.
	var w := 18. if proud else 14.
	p("0a071da6", [x - w, top, x + w, top, x + 27, top + 21, x + 27, low, x - w, low])
	g("0e091d00", "0b071cc5", [x - w - 7, top, x - w, top, x - w, low, x - w - 7, low], 0)
	g("522c44", "835469", [x - w, top, x + w, top, x + w, low, x - w, low], 0)
	p("26152d", [x + w - 3, top, x + w, top, x + w + 3, top + 7, x + w + 3, low, x + w - 3, low])
	l("8d625e", [x - w, top + 6, x - w, low], 1.14)


func _pilaster(x: float, b: float, idx: int) -> void:
	var proud := absf(x - 450.) == 140.
	var w := 18. if proud else 14.
	var rim := "915a54" if proud else "684659"
	for d in DIRS:
		var a: float = x + d * (w - 5.)
		g("130d27", "502736", [a - 2, b + 29, a + 2, b + 29, a + 2, b + 113, a - 2, b + 113], 0)
		l(rim, [a - 1., b + 32, a - 1., b + 105], .7)
		# Block joints line up on the face and die into the fluting.
		for j in 4:
			var y := b + 39. + j * 19.4
			l("25152c", [x + d * 4, y, x + d * (w - 2), y], 1.25)
			l("9d6861", [x + d * 5, y + 1.1, x + d * (w - 2), y + 1.1], .55)
	for k in 2:
		var y := b + 8. + k * 4.
		var r := w - 2. * k + 2.
		box("130c21", x - r, y, 2. * r, 5.)
		g("624153", "433044", [x - r, y, x + r, y, x + r - 2, y + 3, x - r + 2, y + 3])
		l(rim, [x - r, y, x + r, y], 1.)
	# The plated back of each lamp is slightly proud of the stone.
	g("110e23", "522539", [x - 6, b + 73, x + 6, b + 73, x + 9, b + 117, x - 9, b + 117])
	_pier(x, b, idx)
	# Bevels on the carved brackets pick up the neighbouring flame.
	var hot := _active(idx)
	for i in 3:
		var a := x - 8. - i * 4.
		var y := b + 116. + i * 9.
		p("382038", [a - 2, y, a, y + 1, a, y + 5, a - 2, y + 7])
		l("d98855" if hot else "715469", [a, y + 1, x + 6. + 4 * i, y + 1], 1.2)
		g(
			"492438",
			"1f1429",
			[x + 5 + 4 * i, y + 1, x + 10 + 4 * i, y, x + 10 + 4 * i, y + 7, x + 5 + 4 * i, y + 6]
		)
	if proud:
		# Paired ribbed bronze finials frame the centre bays.
		for d in DIRS:
			var a: float = x + 7. * d
			g(
				"a48464",
				"443044",
				[a - 2, b + 14, a + 2, b + 14, a + 1, b + 31, a, b + 36, a - 1, b + 31]
			)
			l("f7bf906b", [a - 1, b + 15, a, b + 30], .68)
	p("243049", [x - 5, b + 42, x + 5, b + 42, x, b + 50])
	l("deb47b", [x - 4, b + 41, x, b + 45, x + 4, b + 41], 1.02)
	l("825444", [x - 2, b + 66, x - 2, b + 87], .69)


func _pier(x: float, b: float, index: int) -> void:
	box("4f2438", x - 5, b + 11, 10, 125)
	var y := b + 7.
	p(
		"0c0e29",
		[
			x - 14,
			y,
			x + 13,
			y,
			x + 8,
			y + 34,
			x + 2,
			y + 37,
			x + 1,
			y + 82,
			x - 4,
			y + 81,
			x - 7,
			y + 33,
			x - 12,
			y + 31
		]
	)
	g("416379", "0c1c36", [x - 10, y, x + 11, y, x + 7, y + 31, x - 8, y + 31])
	box("4f7b9382", x - 2, y + 6, 2.1, 23)
	box("111a36", x + 5, y + 6, 1., 20)
	g("314565", "1d253c", [x - 3, y + 30, x + 2, y + 30, x + 2, y + 93, x - 3, y + 93], 0)
	box("726454", x - 6, y + 30, 12, 3.)
	box("b47a52", x - 5, y + 30, 9., 1.65)
	box("182039", x - 14, b + 2, 28, 10)
	box("627c8a", x - 14, b + 3, 28, 2)
	for d in DIRS:
		box("52869a", x + d * 7, b + 6, 1.25, 10.)
	var on := _active(index)
	for j in 3:
		var w := 10. + j * 4.
		y = b + 115. + j * 9.
		box("2a1733", x - w, y, 2. * w, 10)
		g("784254", "553348", [x - w + 1, y, x + w - 3, y, x + w - 3, y + 7, x - w + 1, y + 7])
		if on and j < 2:
			p("f791493d", [x - 6, y, x + 3, y, x - 1, y + 3, x - 9, y + 5])
	# Shallow brass cup under the moving flame. A broken fixture retains
	# the cup and plinth but loses both layers of light in the rain.
	y = b + 115.
	if on:
		glow(V(x, y - 5), 27., "ff6b1737", 1.46)
		glow(V(x, y - 4), 11., "ffd48752")
	p("20112a", [x - 8, y, x + 8, y, x + 4, y + 4, x - 4, y + 4])
	p("713440" if on else "42263c", [x - 7, y, x + 3, y, x - 1, y + 3, x - 4, y + 3])
	box("ffae53" if on else "674052", x - 8, y - .5, 16, 1.35)
