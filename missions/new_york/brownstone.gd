extends "res://src/batch/plane.gd"
## Projected sandstone, recessed windows and brass uplights. The entrance
## uses the same drawing coordinates, with local transforms for its fittings.
const P = preload("res://missions/new_york/projection.gd")
const INK := "0a0922"
const BRASS := "e8af60"
const IVORY := "fff4cb"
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
	if _tri.is_empty():
		return
	var uv := _project_batch()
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


func _wall() -> void:
	for end in [0., 900.]:
		var w := 900. if end == 0 else 322.
		g("221633", "4b293f", [end, -21, end + w, -21, end + w, 670, end, 670])
		# Uneven flush courses of sandstone. Shadow running beneath
		# each floor ties all openings into a single facing.
		for i in range(-1, 44):
			var h := i * 10.
			var x: float = end
			var k := i
			while x < end + w:
				var width := minf(end + w - x, 20. + posmod(k * 7 + 11 * i, 18))
				var tone := Color("311b35").lerp(Color("693444"), .4 + .26 * sin(k * 17. + i * 3.))
				box(tone, x, h, maxf(.01, width - .74), 9.38)
				if width > 4. and posmod(i + k, 5) == 0:
					box("ec988818", x + 1, h + .2, width - 3, .68)
				x += width
				k += 1
		for i in 4:
			var b := 142. * i
			box("281930", end, b - 3, w, 11.)
			g("110d28a9", "110e2600", [end, b + 6, end + w, b + 6, end + w, b + 38, end, b + 38])
			box("694655", end, b, w, 5.)
			box("c58b81", end, b, w, 1.)
			box("473548", end, b + 4., w, 1.)
			box("b38679", end, b + 5., w, .78)
		box("130e22", end, -19, w, 20.)
		box("685770", end, -13, w, 3.)
		box("95829c", end, -13, w, 1.)
		box("4e3f61", end, -5, w, 2.)
	for i in 3:
		var b := 142. * i
		for col in P.COLUMNS:
			var pane := P.opening(i * P.COLUMNS + col)
			_opening(pane.x + P.APERTURE.x * .5, pane.y)
		for j in 5:
			_pier(170. + j * 140., b, 5 + i * 5 + j)
		for x in [21., 877.]:
			_quoin(x, b)
	# Rim and relief at the corner nearest the camera.
	box("b2837887", 897, -12, 3, 439)
	box("160e26", 900, -12, 7, 436)


static func side_glass(index: int) -> Rect2:
	var x := 983. + (index % 3) * 101.
	var row := index / 3
	var y := 86. + row * 142. if row < 3 else 549.
	var h := 42. if row < 3 else 52.
	return Rect2(x - 29., y - h, 58., h * 2.)


func _return_wall() -> void:
	# The colonnade recedes towards the river. These are sealed sash
	# windows, with cloth or blinds right behind the glass, never suites.
	g("21163731", "0909259c", [901, -12, 1222, -12, 1222, 668, 901, 668], 0)
	g("15133600", "13123084", [900, 471, 1222, 471, 1222, 670, 900, 670])
	for i in 32:
		var y := 6. + 20. * i
		var w := 21. if i % 2 == 0 else 12.
		box("503350", 901., y, w, 18.7)
		box("95617b", 901., y, w, .86)
		box("21152f", 901., y + 17., w, 1.75)
	for row in 4:
		for col in 3:
			_side_pane(3 * row + col)
		var y := row * 142.
		box("070a20b9", 903, y + 4, 314, 6.)
		box("83627e", 903, y + .5, 314, 1.5)
		box("47365b", 903, y + 2, 314, 2.9)
		l("9b7691", [903, y + 5, 1217, y + 5], .67)
	l("c9988b77", [900, 6, 900, 659], 1.2)
	# Cast-iron rainwater pipe. The iron clips stand out in the moonlight.
	g("0a0a20dd", "0a0a2000", [930, 4, 946, 4, 946, 666, 930, 666], 0)
	g("273050", "07091f", [925, 0, 936, 0, 936, 658, 925, 658], 0)
	box("655876", 926, 0, 1.62, 651)
	box("36446b", 929, 0, 1.33, 651)
	for y in [11, 151, 291, 431, 563, 644]:
		box("090a1e", 922, y, 17, 6)
		box("624465", 922, y, 16, 1.25)
		box("8d6f84", 925, y, 2.4, 4.)
		box("1e1b37", 931, y, 5, 4.)
	box("11132d", 923, 650, 17, 13)
	box("684568", 923, 651, 17, 1.3)


func _side_pane(i: int) -> void:
	var r := side_glass(i)
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var k := x + w * .5
	var bottom := y + h
	var lamp := _mains and i in [0, 2, 4, 6, 8, 9, 10]
	# The hood, outer step and inside face are all projected on the return.
	box("0b0b27bd", x - 10, y - 10, w + 22, h + 19)
	g("241733", "74516b", [x - 4, y - 6, x + w + 10, y - 6, x + w + 10, bottom, x - 4, bottom], 0)
	box("07061c", x - 3, y - 4, w + 10, h + 6)
	g("2b1838", "120f29", [x + w, y, x + w + 7, y - 3, x + w + 7, bottom + 1, x + w, bottom], 0)
	box("67516a", x + w + 7, y - 5, 1.2, h + 5)
	box("392445", x - 3, y - 1, 1., h)
	g("654263", "36223d", [x - 10, y - 15, x + w + 14, y - 15, x + w + 10, y - 6, x - 7, y - 6])
	box("986475", x - 10, y - 15, w + 24, 1.1)
	p("29162d", [x - 7, y - 6, x + w + 10, y - 6, x + w + 14, y - 3, x - 4, y - 3])
	p("865571", [k - 8, y - 18, k + 11, y - 18, k + 7, y - 6, k - 4, y - 6])
	l("a77380", [k - 8, y - 18, k + 11, y - 18, k + 7, y - 6], 1.)
	g("0b0e29", "213562", [x, y, x + w, y, x + w, bottom, x, bottom])
	# Full-height unbroken cloth. A strip of warm light can still escape
	# through the gathered fabric. Vary direction on neighbouring floors.
	if lamp:
		var shift := 4. if i % 2 == 0 else -5.
		g("5b2535", "ffad4d", [x, y, x + w, y, x + w, bottom, x, bottom])
		for j in 8:
			var u := x + w * j / 8.
			var a := 0.19 + 0.58 * absf((u - k + shift) / w) + .11 * cos(3.89 * j + i)
			var v := u + w / 8.
			g(
				Color("2e1024", a + .19),
				Color("782135", a * .43),
				[u, y, v, y, v, bottom, u, bottom],
				0
			)
		g(
			"ffae4c00",
			"ffd16996",
			[
				k + shift - 2,
				y + h * .34,
				k + shift + 2,
				y + h * .34,
				k + shift + 6,
				bottom,
				k + shift - 4,
				bottom
			]
		)
		g("1a0f29d9", "4f152500", [x, y, x + w, y, x + w, y + h * .47, x, y + h * .47])
		l("e18849", [x + w, y + h * .45, x + w, bottom], 1.7)
	else:
		for j in 16:
			var a := y + j * h / 16.
			box("080b2282", x, a, w, h / 30.)
			box("4f6392a0", x, a, w, .8)
		box("17142e", x + 7, y, 1., h)
	g("4778c440", "5162c100", [x, y + 9, x + 18, y + 2, x + w, bottom - 16, x + w - 11, bottom])
	box("120e21", x, y + h * .39, w, 3.6)
	box("784351" if lamp else "323760", x, y + h * .39 + 3., w, .8)
	box("130f26c0", x, y, 2., h)
	box("211530", x - 10, bottom, w + 23, 7.)
	box("c97d51" if lamp else "76628b", x - 9, bottom, w + 20, 1.6)
	box("67465b", x - 8, bottom + 1.6, w + 18, 2.7)
	if lamp:
		box("fcbb77", x + 5, bottom, w - 8, .9)


func _quoin(x: float, b: float) -> void:
	for j in 7:
		var y := b + j * 20. + 6.
		g("463149", "382138", [x - 19, y, x + 20, y, x + 20, y + 19, x - 19, y + 19], 0)
		box("815262", x - 19, y, 39, 1.)
		box("755264", x - 18, y + 2, 1.2, 15.)
		box("291432", x + 17, y, 3, 19.)
		box("150c21", x - 18, y + 18, 38, 1.)


func _opening(x: float, y: float) -> void:
	# The window sits roughly a foot behind the brick. Looking up from the
	# street, we see the left return and the underside of the lintel. Use
	# the same receding direction as the side elevation at this height.
	var lip := x - 50.
	var back := x - 41.
	var right := x + 43.
	var bottom := y + 92.
	var rise := clampf((P.p(919., y) - P.p(900., y)).y * .84, 3., 13.)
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
	g("814e55", "2a162a", [lip, top, back, y, back, bottom, lip, bottom - 1.], 0)
	g("171024e6", "17092200", [lip, top, back, y, back, y + 31, lip, y + 14])
	for i in range(1, 5):
		var z: float = y - 1. + (bottom - y) * .2 * i
		var dy := rise * (670. - z) / (670. - y)
		l("28152d", [lip, z - dy, back, z], 1.27)
		l("c4857257", [lip, z - dy + 1., back, z + 1.], .65)
	g("aa7160", "ed926e", [lip, top + 8, lip + 1.14, top + 9, lip + 1.14, bottom, lip, bottom])
	l("f8d2bb84", [lip, top + 17, lip, bottom - 23], .55)
	# Overhead stone, iron retaining strip and the lacquered inner stop.
	g("0c081c", "381b32", [lip, top, right, top, right, y, back, y])
	l("ce83664e", [lip + .7, top + 1., back, y + .9], .82)
	p("130a22", [back - 2.5, y - 3., right, y - 3., right, bottom, back - 2.5, bottom])
	l("584056", [back - 2.5, bottom, back - 2.5, y - 3., right, y - 3.], 1.05)
	box("31203a", back - 1.67, y - 1.5, 1.78, bottom - y + 1.5)
	box("ae6557", back - .75, y - .5, .75, bottom - y + .5)
	box("795164", x + 41.75, y - 2., 1.28, bottom - y + 2.)
	box("201027", x + 43., top, 2.6, bottom - top)
	box("ae6a5d", x + 45.6, top, 1., bottom - top)
	box("0d081d", back + .3, y - .86, 82., 1.13)
	# The eye sees the end of each projecting stone. The lintel above an
	# upstairs room shows more of its underside than the one over the lobby.
	_lintel(x - 3., top - 1., rise)
	_sill(x, bottom, rise)


func _lintel(x: float, y: float, rise: float) -> void:
	var d := rise * .29
	p("130b22", [x - 52, y, x + 47, y, x + 53, y + d, x - 46, y + d])
	p("4c2743", [x + 47, y - 11, x + 53, y - 11 + d, x + 53, y + d, x + 47, y])
	l("aa6873", [x + 47, y - 11, x + 53, y - 11 + d], .8)
	l("624159", [x - 52, y, x + 47, y], 1.)
	for side in DIRS:
		var a: float = x + 49. * side
		g("814453", "4e2c43", [a, y, x + 5 * side, y, x + 13 * side, y - 11, x + 52 * side, y - 11])
		p("be787959", [a, y - 4, x + 9 * side, y - 3, x + 13 * side, y - 10, x + 51 * side, y - 10])
		l("b98687", [x + 12 * side, y - 11, x + 52 * side, y - 11], .94)
		p(
			"2c172f",
			[x + 7 * side, y + 1, x + 14 * side, y, x + 28 * side, y - 14, x + 16 * side, y - 12]
		)
		p(
			"945b69",
			[x + 7 * side, y, x + 14 * side, y - 1, x + 23 * side, y - 13, x + 14 * side, y - 13]
		)
		l("d99a91", [x + 8 * side, y, x + 22 * side, y - 13], .9)
	p("371832", [x - 8, y + 1, x + 8, y + 1, x + 11, y + d + 1, x - 4, y + d + 1])
	g("995c66", "612736", [x - 11, y - 17, x + 11, y - 17, x + 7, y + 1, x - 7, y + 1])
	p("e0a296", [x - 11, y - 17, x - 8, y - 15, x - 6, y, x - 7, y + 1])
	p("2d173181", [x + 8, y - 15, x + 11, y - 17, x + 7, y + 1, x + 5, y])
	box("ffb899", x - 11, y - 17, 22, .97)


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
	box("271734", lft, b + 4., 100, .91)
	box("dd8e80", lft, b, 100, 1.21)
	p("edc1ae", [x - 38, b, x + 21, b, x + 25, b + .71, x - 8, b + 1.17, x - 31, b + .81])
	box("fff0c8", x - 28, b + .18, 17, .59)
	l("433249", [lft, b + 5., lft + 6, b + 5. + drop], .94)


func _pier(x: float, b: float, index: int) -> void:
	p("170e24af", [x - 18, b + 6, x + 18, b + 6, x + 18, b + 141, x - 26, b + 141])
	g("583049", "815266", [x - 13, b + 6, x + 12, b + 6, x + 12, b + 139, x - 13, b + 139], 0)
	box("46263c", x + 10, b + 7, 4, 130)
	box("81435a", x - 13, b + 8, 1., 131)
	box("915e70", x + 7, b + 7, 1., 132)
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
	box("70818a", x - 9, y + 5, 1., 23)
	box("4f7b93", x - 2, y + 6, 1.7, 23)
	box("111a36", x + 5, y + 6, 1., 20)
	g("314565", "1d253c", [x - 3, y + 30, x + 2, y + 30, x + 2, y + 93, x - 3, y + 93], 0)
	box("726454", x - 6, y + 30, 12, 3.)
	box("e4a965", x - 5, y + 30, 9., 1.)
	box("182039", x - 14, b + 2, 28, 10)
	box("627c8a", x - 14, b + 3, 28, 2)
	box("b6a394", x - 15, b + 2, 29, 1)
	for d in DIRS:
		box("52869a", x + d * 7, b + 6, 1.25, 10.)
	var on := _active(index)
	if on:
		g("ff6c1400", "ff93266e", [x - 16, b + 48, x + 16, b + 48, x + 9, b + 116, x - 10, b + 116])
		g("ffaf2300", "fff3c8", [x - 2, b + 64, x + 2, b + 64, x + 5, b + 116, x - 4, b + 116])
		glow(V(x, b + 114), 38., "ff741d78", 1.46)
		glow(V(x, b + 113), 13., "ffce7ccb")
	for j in 3:
		var w := 10. + j * 4.
		y = b + 115. + j * 9.
		box("2a1733", x - w, y, 2. * w, 10)
		g("784254", "553348", [x - w + 1, y, x + w - 3, y, x + w - 3, y + 7, x - w + 1, y + 7])
		box("bf7a69", x - w, y, w * 2., 1.)
		if on:
			box("ffd589", x - w + 1, y, w * 2. - 3., .9)
			box("ff8c57", x - w + 1, y, 1., 8.)
			p("ffdb8973", [x - 6, y, x + 3, y, x - 1, y + 3, x - 9, y + 5])
	if on:
		box("fff4bd", x - 6, b + 114, 12, 1.75)
