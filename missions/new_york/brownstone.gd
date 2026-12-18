extends "res://src/batch/plane.gd"
## Projected sandstone, recessed windows and brass uplights. The entrance
## uses the same drawing coordinates, with local transforms for its fittings.
const P = preload("res://missions/new_york/projection.gd")
const INK := "0a0922"
const BRASS := "e8af60"
const IVORY := "fff4cb"
# Material indices are also decoded in hotel.gdshader.
const BRICK := 1
const DRESSED := 10
const RUSTICATED := 11
const GLOWING_BAYS := 0b011101010101
const DIRS := [-1., 1.]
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


static func side_glass(index: int) -> Rect2:
	var x := 983. + (index % 3) * 101.
	var row := index / 3
	var y := 86. + row * 142. if row < 3 else 549.
	var h := 42. if row < 3 else 52.
	return Rect2(x - 29., y - h, 58., h * 2.)


func _return_wall() -> void:
	_flush()
	# The side is the shaded face of the corner. Its piers stay brick all
	# the way to the high granite base. Rain is trapped below the bands.
	for row in 4:
		var y := row * 142.
		g("0b0921b8", "0d0b2400", [900, y + 2, 1222, y + 2, 1222, y + 26, 900, y + 26])
	_flush()
	# All reveals lie strictly outside the glass. Submit the cut stone
	# and the twelve sealed lights as two batches in painter's order.
	for i in 12:
		_side_stone(i)
	_submit(DRESSED)
	for i in 12:
		_side_casement(side_glass(i), i, _bay_lit(i))
	_flush()
	_foundation()
	_bonded_corner()
	_submit(RUSTICATED)
	for row in 4:
		_string_course(row * 142., row)
	_submit(DRESSED)
	_downspout()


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
	# A rain-polished iron leader held off the brick by brass straps.
	g("0c081fe6", "0c081e00", [929, 4, 948, 4, 948, 666, 929, 666], 0)
	g("100b2300", "0d0921b7", [919, 0, 929, 0, 929, 666, 919, 666], 0)
	g("30406a", "09091e", [925, -5, 936, -5, 936, 658, 925, 658], 0)
	g("6d7091", "273256", [926, 0, 930, 0, 930, 651, 926, 651], 0)
	box("191728", 931, 0, 2.9, 651)
	box("696385", 934, 0, .67, 651)
	for i in 15:
		var y := 6. + 42. * i
		var size := 8. + 12. * (1. + sin(1.89 * i))
		p("bce3ff93", [926.5, y, 927.25, y + 3, 927.4, y + size, 926.2, y + size * .61])
	for y in [11, 153, 295, 437, 554, 641]:
		p("120c21b9", [921, y, 939, y, 947, y + 8, 939, y + 13, 923, y + 8])
		g("936865", "392038", [921, y - 1, 939, y - 1, 939, y + 5, 921, y + 5], 0)
		box("120c23", 922, y + 2, 17, 4.)
		g("b3836e", "38263a", [924, y, 937, y, 937, y + 5, 924, y + 5], 0)
		box("dda37c", 924, y, 13, .86)
		box("c99982", 927, y, 1.5, 4.5)
		box("0e091a", 934, y + 1, 2, 3)
		box("b2a5b4", 933.6, y + .8, 1.4, 1.4)
		box("4f506c", 925, y + 6, 11, 1.4)
	p("0e0b22", [924, 641, 937, 641, 937, 650, 931, 663, 916, 660, 924, 650])
	p("485575", [925, 644, 929, 644, 929, 651, 921, 659, 918, 659, 926, 649])
	l("857b8f", [927, 644, 927, 650, 920, 658], 1.1)
	l("755464", [916, 657, 931, 661], 2.2)


func _bay_lit(i: int) -> bool:
	return _mains and (GLOWING_BAYS & (1 << i)) != 0


func _side_stone(i: int) -> void:
	var r := side_glass(i)
	var lamp := _bay_lit(i)
	# The outer wall is closer than the glass. On this elevation we see the
	# opposite cheek to the one in the street-facing rooms. Shorten the run
	# at the far corner, where the outer jamb butts into the next wall.
	var depth := minf(12., P.WIDTH + P.RETURN - r.end.x - 3.)
	_side_reveal(r, depth, lamp)
	_side_hood(r, depth)
	_side_sill(r, depth, lamp)


func _side_lift(at: Vector2, run: float) -> float:
	# A line normal to the alley wall lies parallel to the camera.
	# Preserve its screen height even on a foreshortened side reveal.
	var back := P.point(at)
	var lip := P.p(at.x + run, at.y)
	var scale_y := P.p(at.x + run, at.y + 1.).y - lip.y
	return (lip.y - back.y) / scale_y


func _side_reveal(r: Rect2, depth: float, lamp: bool) -> void:
	var x := r.position.x
	var y := r.position.y
	var b := r.end.y
	var back := r.end.x
	var lip := back + depth
	var rise := _side_lift(r.end - V(0, r.size.y), depth)
	var fall := _side_lift(r.end, depth)
	# Deep unlit pocket and shadow against the masonry under the hood.
	box("090820", x - 2.6, y - rise, lip - x + 4.2, r.size.y + rise)
	g("070624", "1d102900", [x - 8, y - rise, lip + 2, y - rise, lip + 2, y + 13, x - 6, y + 19])
	g("120d24", "321934", [x - 2, y - rise, lip, y - rise, back, y, x, y])
	g("28152c", "140e26", [back, y, lip, y - rise, lip, b - fall, back, b], 0)
	if lamp:
		g("9b3e3230", "e6783ba4", [back, y + 7, lip, y - rise + 19, lip, b - fall, back, b])
		g("f9884b98", "6a253900", [back, y + 12, lip, y - rise + 14, lip, b - fall, back, b], 0)
	else:
		g("5f74af5a", "1f183b4d", [back, y + 7, lip, y - rise + 13, lip, b - fall, back, b], 0)
	g("060621ee", "0e0e2a00", [back, y, lip, y - rise, lip, y - rise + 22, back, y + 14])
	# The joints turn into the opening. A few of their lower edges catch
	# reflected light, increasingly warm near the foot of a lit curtain.
	var count := 6 if r.size.y > 90. else 5
	for j in range(1, count):
		var z := y + j * r.size.y / count
		var height := _side_lift(V(back, z), depth)
		l("10091dba", [back, z, lip, z - height], 1.45)
		l("ffa9757a" if lamp else "919bd75e", [back, z + .85, lip, z - height + .85], .52)
	g(
		"4a3557",
		"795068" if lamp else "596193",
		[lip, y - rise, lip + 2, y - rise, lip + 2, b, lip, b]
	)
	box("b4b6de6e", lip, y - rise + 3., .65, r.size.y + rise - 5.)
	box("60476f", x - 3., y - rise + 1.7, 1.5, r.size.y + rise - 2.)
	g("0f0b23", "3a1e37", [x - 2, y - rise, x, y - rise, x, b, x - 2, b], 0)
	# Lacquered inner stop, entirely outside the shootable pane.
	box("080719", back, y - 1., 2., r.size.y + 1.)
	g("71495c", "faa05e" if lamp else "57618f", [back, y, back + .8, y, back + .8, b, back, b])


func _side_hood(r: Rect2, depth: float) -> void:
	var lift := _side_lift(r.position + V(r.size.x, 0), depth)
	var edge := r.position.y - lift
	var top := edge - 10.
	var x := r.position.x - 4.
	var end := r.end.x + depth + 2.6
	var k := (x + end) * .5
	var run := minf(6., depth)
	var dy := _side_lift(V(x, edge), run)
	# Shadowed soffit, left end face and two sloping sandstone wings.
	p("110b23", [x - run, edge + dy, end - run, edge + dy, end, edge, x, edge])
	g("422443", "8c586a", [x - run, top + dy, x, top, x, edge, x - run, edge + dy], 0)
	g("875b76", "3e233f", [x, top, end, top, end - 1, edge, x + 1, edge])
	g("8872929c", "5b374a00", [x, top, end, top, end, edge - 1, x, edge - 3], 0)
	box("cec7f0a8", x, top, end - x, 1.2)
	l("c7b5d2bc", [x - run, top + dy, x, top], 1.25)
	box("382039", x + 1., edge - 2., end - x - 2., 1.9)
	box("b8858e85", x + 2., edge - 3., end - x - 4., .8)
	for side in DIRS:
		var outer: float = k + side * 22.
		var inner: float = k + side * 11.
		p(
			"31152f",
			[inner, edge, inner + side * 4, top, outer + side * 3, top, outer - side * 2, edge]
		)
		g(
			"bc8392",
			"694256",
			[
				inner + side,
				edge - 1,
				inner + side * 5,
				top - 1,
				outer + side * 2,
				top - 1,
				outer - side * 2,
				edge - 1
			]
		)
		l("e4bbbe92", [inner + side * 5, top - 1, outer + side * 2, top - 1], .86)
	# Project the centre key one further step, picking out its worn ridge.
	p("180e28", [k - 9, edge + 4, k + 4, edge + 4, k + 7, edge + 1, k - 6, edge + 1])
	p("45283e", [k - 14, top - 1, k - 10, top - 5, k - 6, edge + 1, k - 9, edge + 4])
	g("bd8190", "70384d", [k - 10, top - 5, k + 11, top - 5, k + 7, edge + 1, k - 6, edge + 1])
	p("dbabadb3", [k - 10, top - 5, k - 7, top - 3, k - 5, edge, k - 6, edge + 1])
	p("5e334a", [k + 8, top - 3, k + 11, top - 5, k + 7, edge + 1, k + 5, edge])
	box("ffe4bf97", k - 10., top - 5., 21., 1.25)
	# A shallow sunburst cut into the key, echoing the entrance canopy.
	for groove in [-1., 0., 1.]:
		var start: float = k + groove * 5.
		var tip: float = k + groove * 1.8
		p("41162d99", [start - 1.55, top - 2, start + 1.4, top - 2, tip, edge - 1.3])
		l("f6b39d72", [start + 1.35, top - 2, tip, edge - 1.3], .69)


func _side_sill(r: Rect2, depth: float, lamp: bool) -> void:
	var y := r.end.y
	var x := r.position.x - 4.
	var end := r.end.x + depth + 2.9
	var run := minf(5.85, depth)
	var dy := _side_lift(V(x, y), run)
	var shine := "ffb16b" if lamp else "8a90b9"
	var gold := "ffe4ab" if lamp else "c4dafe"
	# Undercut drip edge and a tapered shadow below the projecting slab.
	p("090821aa", [x - run - 2, y + 1, end - 4, y + 1, end - 9, y + 11, x - run - 2, y + 11])
	p("0a0920", [x, y + 5, end, y + 5, end - run, y + 6 + dy, x - run, y + 6 + dy])
	g("402644", "815061", [x - run, y + dy, x, y, x, y + 6, x - run, y + 6 + dy], 0)
	g("96576b" if lamp else "5e587e", "342139", [x, y, end, y, end - 1, y + 6, x + 1, y + 6])
	box("22142d", x + 1., y + 3.7, end - x - 2., 1.)
	box("9382a880", x + 2., y + 4.7, end - x - 4., .59)
	box(shine, x, y, end - x, 1.45)
	l(shine, [x - run, y + dy, x, y], 1.5)
	p(gold, [x + 6, y, x + 35, y, x + 39, y + .64, x + 12, y + 1.1])
	box(gold, end - 16., y, 7., .77)


func _side_casement(r: Rect2, i: int, lamp: bool) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var k := r.get_center().x
	var b := r.end.y
	var end := r.end.x
	var rail := y + .39 * h
	# The cloth stays gathered and fully closed when power is cut.
	if (GLOWING_BAYS & (1 << i)) != 0:
		_side_drape(r, i, lamp)
	else:
		_side_blind(r)
	# A large trapezoid of the river sky and a thin broken reflection.
	# Keep these between the rebate and the exterior sash rail.
	var shift := fposmod(i * 13.94, 11.) + 4.
	g("6295f875", "878ded00", [x + shift, y, x + shift + 20, y, end, b - 22, end - 13, b])
	g(
		"b1baff52",
		"a1a7ed00",
		[x + shift + 24, y, x + shift + 26, y, end, y + h * .48, end, y + h * .58]
	)
	g("12112ce2", "13081a00", [x, y, end, y, end, y + 23, x, y + 16])
	g("0f0a2297", "0e0c2000", [x, y, x + 10, y, x + 6, b, x, b], 0)
	g("170a2300", "0c091ec7", [end - 6, y, end, y, end, b, end - 10, b], 0)
	g("170a2300", "10091fd6", [x, b - 6, end, b - 11, end, b, x, b])
	box("10112ab9", x, y, 1.9, h)
	box("0e081dcf", end - 2.7, y, 2.7, h)
	box("ffb570" if lamp else "55598b", end - 2.9, y + h * .46, .8, h * .5)
	box("1b0a20aa", x, rail + 2., w, 4.)
	g("3d2440", "0b0b1f", [x, rail, end, rail, end, rail + 3.7, x, rail + 3.7])
	box("ffbe74a8" if lamp else "8892ba9b", x, rail, w, .86)
	box("090719", x, rail + 3., w, 1.8)
	box("cb7557" if lamp else "39365f", x + 2., rail + 4.8, w - 5., .62)
	# A handful of stationary beads on the exterior of the sealed sash.
	for n in 5:
		var px := x + 4. + fposmod(11.719 * n + 8.419 * i, w - 8.)
		var py := y + 10. + fposmod(37.297 * n + 21.316 * i, h - 15.)
		var wide := .58 + .36 * sin(n * 1.9 + i)
		var high := .7 + .29 * cos(n * 4. + i)
		p("120f2a78", [px - wide, py, px, py - high * 2., px + wide, py, px, py + high])
		l("ffeed48c" if lamp else "aacfff9b", [px - wide, py, px, py + high, px + wide, py], .34)
	# Bronze crescent catch on the meeting rail.
	box("141127", k - 6., rail - .3, 12., 1.8)
	p("0c0b1f", [k - 4, rail, k - 2, rail - 3, k + 2, rail - 3, k + 4, rail, k + 2, rail + 1])
	l("f6b57c" if lamp else "7476a4", [k - 4, rail - .6, k - 2, rail - 3, k + 4, rail - 3], .71)


func _side_blind(r: Rect2) -> void:
	var x := r.position.x
	var y := r.position.y
	var end := r.end.x
	var w := r.size.x
	var n := 19 if r.size.y > 90. else 16
	var step := r.size.y / n
	g("090922", "1e2347", [x, y, end, y, end, r.end.y, x, r.end.y])
	for j in n:
		var a := y + j * step
		var tip := a + step * .73
		g("505285", "161a39", [x, a, end, a, end, tip, x, tip])
		box("9dabda95", x + 1., a, w - 2., .65)
		if j % 3 == 0:
			box("5e72aaab", x + w * .39, a, w * .46, 1.1)
	for col in [x + 10., end - 10.]:
		box("05061fb0", col, y, 1.8, r.size.y)
		box("656596a0", col, y, .66, r.size.y)


func _side_drape(r: Rect2, i: int, lamp: bool) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var b := r.end.y
	var end := r.end.x
	var shift := 7. * sin(4.47 * i + .52)
	var seam := r.get_center().x + shift
	var red := "5b1c37" if lamp else "121129"
	var amber := "ffba55" if lamp else "444974"
	g(red, amber, [x, y, end, y, end, b, x, b])
	# Fold crests curve as they descend. Skew the centre seam to keep
	# adjacent rooms from becoming copies of the same lit rectangle.
	for j in 9:
		var u := x + j * w / 9.
		var a := .18 + .35 * absf((u - seam) / w) + .095 * sin(i + j * 4.87)
		var v := u + w / 9.
		var bend := 1.78 * sin(i + j * 1.14)
		var fold := (u + v) * .5 + bend
		var shade := Color("340e23" if lamp else "08091c", a + .24)
		var rim := Color("ffbf5b" if lamp else "7b80a6", a + .16)
		g(shade, Color(shade, 0.), [u, y, fold, y, fold - .4, b, u, b], 0)
		g(rim, Color(rim, 0.), [fold, y, v, y, v, b, fold - .4, b], 0)
	# A woven border runs through the folds of the lower drape.
	if i in [0, 4, 8, 10]:
		var border := y + h * .77
		for col in 8:
			var cx := x + (col + .5) * w / 8.
			var cy := border + sin(col * 3.8 + i) * .89
			p(
				"3f112845" if lamp else "11152d63",
				[cx - 2.4, cy, cx, cy - 3.54, cx + 2.4, cy, cx, cy + 3.54]
			)
			p(
				"ffcd7772" if lamp else "8190b844",
				[cx - 1.26, cy, cx, cy - 1.91, cx + 1.26, cy, cx, cy + 1.91]
			)
		for d in [-5., 5.]:
			box("3e122946", x, border + d, w, .89)
	# Heavier velvet pelmet above the sill-height glow.
	g("0f0c23a1", "28133400", [x, y, end, y, end, y + h * .46, x, y + h * .54])
	for side in DIRS:
		var top: float = seam + side * (4. + 3. * (i % 3))
		var outer := x if side < 0 else end
		var pleat: float = outer - side * (6. + 3. * (i % 2))
		g("180a258c", "41203741", [outer, y, top, y, pleat, y + h * .47, outer, y + h * .73], 0)
		l("bb6b5984" if lamp else "6863839e", [top, y, pleat, y + h * .47, outer, y + h * .73], 1.3)
	if lamp:
		g("ff9c4400", "fff1abac", [seam - 1, y + 15, seam + 1, y + 15, seam + 3, b, seam - 4, b])
		g(
			"ff994500",
			"ffe28791",
			[seam - 6, y + h * .48, seam + 5, y + h * .48, end - 4, b, x + 4, b]
		)
		var hotspot := seam - 7. if i % 2 == 0 else seam + 12.
		var low := y + h * (.74 if i % 3 else .56)
		g(
			"ffcb7100",
			"ffc664ac",
			[hotspot - 1, low, hotspot + 1, low, hotspot + 11, b, hotspot - 14, b]
		)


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
