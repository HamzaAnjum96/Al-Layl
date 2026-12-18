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
const EXIT_DOOR := Rect2(947., 501., 63., 146.)
const EXIT_BULB := Vector2(978.5, 477.)
const VENT := Vector2(1046., 536.)
const EXIT_CAGE := [-9, -18, 8, -18, 12, -12, 12, 9, 7, 15, -8, 15, -12, 9, -12, -12]
const LOUVRE := Rect2(-25., -21., 51., 42.)
const DIRS := [-1., 1.]
var _layout := Transform2D.IDENTITY
var _mains := true
var _dead := 0
var _exit_broken := false
var exit_marks := PackedVector2Array()


func exit_lit() -> bool:
	return _mains and not _exit_broken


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
	_foundation()
	_bonded_corner()
	_submit(RUSTICATED)
	for row in 4:
		_string_course(row * 142., row)
	_submit(DRESSED)
	_downspout()
	_service_entry()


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


func _service_entry() -> void:
	# All faces lie on the same receding plane as the hit polygons.
	# The lintel and jamb return into a narrow, permanently closed door.
	var a := EXIT_DOOR.position
	var b := EXIT_DOOR.end
	g("16112d45", "050615cf", [941, 493, 1017, 493, 1017, 653, 941, 653])
	box("0a0818", a.x - 3, a.y - 5, EXIT_DOOR.size.x + 6, EXIT_DOOR.size.y + 6)
	g("5a5065", "241832", [940, 494, 1017, 494, 1017, 500, 940, 500])
	box("a38778", 941, 493, 76, 1.3)
	g("21152b", "523a43", [944, 500, a.x, 505, a.x, b.y, 944, b.y])
	box("483750", b.x, a.y, 2.5, EXIT_DOOR.size.y)
	# Pressed blued steel with a burnished brass kick plate and handle.
	g("4c5166", "151531", [a.x, a.y, b.x, a.y, b.x, b.y, a.x, b.y])
	box("161029", a.x, a.y, EXIT_DOOR.size.x, 4.)
	p("100e229c", [a.x, a.y, b.x, a.y, b.x, 510, 949, 539])
	box("736987", a.x, 505, 1.5, 141.)
	for pair in [Vector2(514, 565), Vector2(586, 622)]:
		var y: float = pair.x
		var end: float = pair.y
		box("100e26", 955, y, 47, end - y)
		g("25223d", "454360", [957, y + 2, 1000, y + 2, 1000, end - 2, 957, end - 2])
		p("211d36", [955, y, 1002, y, 997, y + 5, 959, y + 5, 955, end])
		box("655a70", 955, end, 47, 1.2)
	for y in [514., 570., 622.]:
		box("0a091b", 1005, y, 6., 12.)
		box("836059", 1007, y, 2., 10.)
		box("cca578", 1007, y, 2., 1.)
	box("211329", 951, 567, 9, 18)
	g("937050", "392139", [952, 567, 959, 567, 959, 583, 952, 583], 0)
	box("18112a", 954, 573, 14, 3.7)
	box("da9257", 953, 571, 14, 2.7)
	box("ffdda2", 953, 571, 13, .84)
	box("110e21", 953, 578, 3., 2.6)
	g("695555", "242039", [949, 629, 1008, 629, 1008, 642, 949, 642])
	box("887067", 949, 629, 59, .92)
	for x in [951., 1005.]:
		box("322133", x, 631, 1.4, 1.4)
		box("322133", x, 639, 1.4, 1.4)
	# The worn stone tread catches the narrow light reflected off the door.
	g("76616b", "3f324f", [943, 647, 1014, 647, 1022, 654, 951, 654])
	g("362745", "181229", [951, 654, 1022, 654, 1022, 666, 951, 666])
	p("1c1428", [943, 647, 951, 654, 951, 666, 943, 658])
	box("97828e", 951, 654, 71, 1.4)
	box("0d0a1b", 950, 666, 75, 3)
	for mark in exit_marks:
		dot("b68c72", mark.x, mark.y + .55, 2.41)
		dot("060613", mark.x, mark.y, 2.28)
		l("95817d", [mark.x, mark.y + 2, mark.x - 2, mark.y + 5], .65)
	_flush()
	_cage()
	_kitchen()


func _cage() -> void:
	# A porcelain socket under a rolled metal hood. The cage survives
	# a hit and the exposed filament goes dark with the hotel's circuit.
	var on := exit_lit()
	_layout = Transform2D(0., EXIT_BULB)
	box("0e0b20", -4., -27, 7., 21)
	box("79617a", -3., -27, 1.6, 20)
	g("452944", "130f22", EXIT_CAGE)
	g("877169", "262033", [-13, -7, -7, -13, 7, -13, 13, -7])
	box("e9ad6e" if on else "746070", -13, -7, 26, 1.4)
	p("ff9637" if on else "261b30", [-9, -6, 9, -6, 9, 6, 5, 11, -5, 11, -9, 6])
	if on:
		g("ffd784", "ff963c", [-7, -6, 7, -6, 7, 6, 4, 9, -4, 9, -7, 6])
		dot("fff7c6", 0., 1., 5.45)
		box("fff7d9", -2.6, -6, 5.2, 7.)
	elif _exit_broken:
		p("ad9284", [-7, -6, 5, -6, 1, -2, -3, -4, -6, -1])
	for sign_x in DIRS:
		l("291525", [sign_x * 5., -6, sign_x * 5., 6, sign_x * 2., 11], 1.6)
	box("382032", -10, 5, 20, 1.55)
	box("1c1228", -6, 10.2, 12, 1.7)
	_flush()
	_layout = Transform2D.IDENTITY


func _kitchen() -> void:
	# A deep louvred vent. Keep the flue dark behind its wet blades.
	_layout = Transform2D(0., VENT)
	box("0a081bf2", LOUVRE.position.x, LOUVRE.position.y, LOUVRE.size.x, LOUVRE.size.y)
	box("55465e", -24, -21, 48, 1.95)
	box("67576a", 22, -20, 2, 39)
	for i in 5:
		var y := -18. + 7.35 * i
		g("383246", "6f606e", [-22, y, 21, y, 18, y + 4, -22, y + 4])
		box("947984", -22, y + 4, 40, .82)
	box("1c132e", -24, 18, 49, 3)
	box("766880", -24, 18, 47, 1.4)
	_flush()
	_layout = Transform2D.IDENTITY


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
