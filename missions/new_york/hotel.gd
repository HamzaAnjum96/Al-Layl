extends "res://src/batch/plane.gd"
## Corner of the Marlowe, drawn on an unfolded stone facade. The same
## projection places the room sills, the carved trim and the shot shapes.
const P = preload("res://missions/new_york/projection.gd")
const Stone = preload("res://missions/new_york/hotel.gdshader")
const INK := "0a0922"
const BRASS := "e8af60"
const IVORY := "fff4cb"
const DIRS := [-1., 1.]
const LAMPS := [28., 294., 606., 859.]
const SIGN := [205, 452, 257, 435, 594, 435, 687, 453, 687, 481, 598, 501, 296, 501, 205, 480]
const SALONS := [102., 688., 795.]
const SIDE := [970., 1110.]
const Shutters = preload("res://missions/new_york/shutters.gd")
const FIRST_SHADE := 20
const FIRST_PANE := FIRST_SHADE + 1
var _shutters := Shutters.new()
var _wood: Array[PackedVector2Array] = []
var _splinters := PackedVector2Array()
var _steel := PackedVector2Array()
var _steel_colors := PackedColorArray()
var _steel_triangles := PackedInt32Array()
var _steel_uv := PackedVector2Array()
var spills := PackedColorArray()
var blade_power := 1.
var marquee_power := 1.
var _mains := true
var _dead := 0
var _fixtures: Array[PackedVector2Array] = []
var _scars := PackedVector2Array()
var _footprint := PackedVector2Array()
var _stone := ShaderMaterial.new()


func _project(a: Array) -> PackedVector2Array:
	var corners := pts(a)
	for j in corners.size():
		corners[j] = P.point(corners[j])
	return corners


func _init() -> void:
	_stone.shader = Stone
	material = _stone
	spills.resize(P.COUNT)
	spills.fill(Color.BLACK)
	_footprint = _project([0, -21, 900, -21, 1200, -21, 1200, 670, 900, 670, 0, 670])
	for x in LAMPS:
		_fixtures.append(_project([x - 12, 519, x + 12, 519, x + 12, 573, x - 12, 573]))
	_fixtures.append(_project(SIGN))
	for row in 3:
		for col in 5:
			var x := 170. + col * 140.
			var y := row * 142. + 115.
			_fixtures.append(
				_project([x - 10, y - 10, x + 10, y - 10, x + 10, y + 10, x - 10, y + 10])
			)
	# A visible brass lamp is always a separate shot from the glass behind it.
	for i in range(2, SALONS.size()):
		var x: float = SALONS[i]
		_fixtures.append(_project([x - 16, 539, x + 16, 539, x + 16, 563, x - 16, 563]))
	for x in SALONS:
		_fixtures.append(_project([x - 39, 497, x + 39, 497, x + 39, 601, x - 39, 601]))
	_scars.resize(_fixtures.size())
	for x in SIDE:
		for y in [40., 182., 324., 497.]:
			var b: float = y + (100. if y > 400. else 92.)
			_wood.append(_project([x - 40, y, x + 40, y, x + 40, b, x - 40, b]))
	# Carry the actual ironwork into picking, including sky through the rails.
	_escape()
	_steel_uv = _project_batch()
	_steel = _xy
	_steel_colors = _tints
	_steel_triangles = _tri
	_clear_batch()
	present(0., 0., -400., true)


func contains(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(at, _footprint)


func reset() -> void:
	if _dead or not _mains or not _splinters.is_empty():
		_splinters.clear()
		_mains = true
		_dead = 0
		blade_power = 1.
		marquee_power = 1.
		queue_redraw()


func cut_power() -> void:
	if _mains:
		_mains = false
		blade_power = 0.
		marquee_power = 0.
		spills.fill(Color.BLACK)
		queue_redraw()


func dark_lamps() -> int:
	return _dead & 15 if _mains else 15


func present(t: float, flash: float, sweep: float, powered: bool) -> void:
	if not powered:
		cut_power()
	_stone.set_shader_parameter("mains", float(_mains))
	_stone.set_shader_parameter("lamps", spills)
	_stone.set_shader_parameter("clock", t)
	_stone.set_shader_parameter("hand", sweep)
	_stone.set_shader_parameter("lightning", flash)


func strike(at: Vector2) -> String:
	if at.x > 1420.:
		for panel in _wood:
			if Geometry2D.is_point_in_polygon(at, panel):
				_splinters.append(at)
				queue_redraw()
				return "wood"
	if at.x > 441. and at.x < 590. and at.y < 675.:
		for j in range(0, _steel_triangles.size(), 3):
			var a := _steel[_steel_triangles[j]]
			var b := _steel[_steel_triangles[j + 1]]
			var c := _steel[_steel_triangles[j + 2]]
			if Geometry2D.point_is_inside_triangle(at, a, b, c):
				return "metal"
	for i in _fixtures.size():
		if not Geometry2D.is_point_in_polygon(at, _fixtures[i]):
			continue
		if _dead & (1 << i):
			return "glass" if i >= FIRST_PANE else "metal"
		_dead |= 1 << i
		_scars[i] = at
		if i == 4:
			marquee_power = 0.
		elif i < 4 and _mains:
			blade_power -= .25
		queue_redraw()
		if i >= FIRST_PANE:
			return "glass"
		return "lamp" if i >= FIRST_SHADE else "neon"
	return ""


func _active(i: int) -> bool:
	return _mains and not (_dead & (1 << i))


# Keep the original positions in UV so stone grain and rain light stay
# attached to the surface as the view passes the corner.
func _project_batch() -> PackedVector2Array:
	var uv := PackedVector2Array()
	uv.resize(_xy.size())
	for i in _xy.size():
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
	super(P.point(v), r, c, ratio)


func l(c: Variant, a: Array, w := 1.5) -> void:
	for i in range(0, a.size() - 2, 2):
		var start := V(a[i], a[i + 1])
		var end := V(a[i + 2], a[i + 3])
		var d := (end - start).orthogonal().normalized() * w * .5
		_add_indices(PackedInt32Array([0, 1, 2, 2, 1, 3]))
		_xy.append_array(PackedVector2Array([start - d, start + d, end - d, end + d]))
		for j in 4:
			_tints.append(paint(c))


func _paint_plane() -> void:
	_wall()
	_lobby()
	_flush()
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(), _steel_triangles, _steel, _steel_colors, _steel_uv
	)
	for pos in _splinters:
		for i in 4:
			var v := Vector2.from_angle(.56 + i * 1.56) * (6. if i % 2 == 0 else 2.8)
			draw_line(pos, pos + v, Color("ae795c"), .97, true)
		draw_circle(pos, 2.1, Color("08091c"), true, -1, true)
	for i in _scars.size():
		if _dead & (1 << i):
			var pos := _scars[i]
			if i >= FIRST_SHADE:
				for k in 9:
					var v := Vector2.from_angle(k * .69 + i) * (.89 + .24 * sin(k * 8.))
					var elbow := pos + v * 8.
					draw_line(pos, elbow, Color("b1e2ffcf"), .57, true)
					draw_line(
						elbow,
						elbow + v.rotated(.55 * sin(2.6 * k)) * 7.,
						Color("d3e9ffd6"),
						.48,
						true
					)
			for k in 6:
				var v := Vector2.from_angle(k * 1.047 + i) * (.82 + .26 * sin(k))
				draw_line(pos, pos + v * 6., Color("130f1f"), 1.3, true)
				draw_line(pos + v * 4., pos + v * 7., Color("ffcc9a77"), .58, true)
			draw_circle(pos, 2.85, Color("090919"), true, -1, true)


func _wall() -> void:
	for end in [0., 900.]:
		var w := 900. if end == 0 else 300.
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
		for x in SIDE:
			_closed(x, b + 40., 92.)
		for j in 5:
			_pier(170. + j * 140., b, 5 + i * 5 + j)
		for x in [21., 877., 1040.]:
			_quoin(x, b)
	# Rim and relief at the corner nearest the camera.
	box("b2837887", 897, -12, 3, 439)
	box("160e26", 900, -12, 7, 436)


func _quoin(x: float, b: float) -> void:
	for j in 7:
		var y := b + j * 20. + 6.
		g("463149", "382138", [x - 19, y, x + 20, y, x + 20, y + 19, x - 19, y + 19], 0)
		box("815262", x - 19, y, 39, 1.)
		box("755264", x - 18, y + 2, 1.2, 15.)
		box("291432", x + 17, y, 3, 19.)
		box("150c21", x - 18, y + 18, 38, 1.)


func _closed(x: float, y: float, height: float) -> void:
	box("120d24", x - 46, y - 6, 92, height + 12)
	box("4d3549", x - 47, y - 11, 94, 5.)
	box("7e6172", x - 48, y - 11, 96, 1.5)
	box("301e32", x - 45, y - 4, 4, height + 4)
	box("793e48", x - 45, y - 4, .95, height + 4)
	_shutters.paint(self, x, y, height)
	box("120d24", x - 45, y + height, 92, 7.)
	box("50344c", x - 47, y + height, 97, 4.2)
	box("aa7373", x - 47, y + height, 97, 1.)


func _opening(x: float, y: float) -> void:
	# The window sits roughly a foot behind the brick. Looking up from the
	# street, we see the left return and the underside of the lintel. Use
	# the same receding direction as the side elevation at this height.
	var lip := x - 53.
	var back := x - 41.
	var right := x + 44.
	var bottom := y + 92.
	var rise := clampf((P.p(919., y) - P.p(900., y)).y * .84, 3., 13.)
	var top := y - rise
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
	_lintel(x - 4., top - 2., rise)
	_sill(x, bottom, rise)


func _lintel(x: float, y: float, rise: float) -> void:
	var d := rise * .36
	p("130b22", [x - 52, y, x + 47, y, x + 53, y + d, x - 46, y + d])
	p("4c2743", [x + 47, y - 11, x + 53, y - 11 + d, x + 53, y + d, x + 47, y])
	l("aa6873", [x + 47, y - 11, x + 53, y - 11 + d], .8)
	l("624159", [x - 52, y, x + 47, y], 1.)
	for side in DIRS:
		var a: float = x + 49. * side
		g("a16a72", "603949", [a, y, x + 5 * side, y, x + 13 * side, y - 11, x + 52 * side, y - 11])
		p("c886875a", [a, y - 4, x + 9 * side, y - 3, x + 13 * side, y - 10, x + 51 * side, y - 10])
		l("e3a6a1", [x + 12 * side, y - 11, x + 52 * side, y - 11], .94)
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
	g("b98385", "6b384b", [x - 11, y - 17, x + 11, y - 17, x + 7, y + 1, x - 7, y + 1])
	p("e0a296", [x - 11, y - 17, x - 8, y - 15, x - 6, y, x - 7, y + 1])
	p("2d173181", [x + 8, y - 15, x + 11, y - 17, x + 7, y + 1, x + 5, y])
	box("ffb899", x - 11, y - 17, 22, .97)


func _sill(x: float, b: float, rise: float) -> void:
	var lft := x - 55.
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
	box("af7880", x - 13, b + 8, 1., 131)
	box("915e70", x + 7, b + 7, 1., 132)
	box("3e2541", x - 5, b + 11, 10, 125)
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
		g("ff6c1400", "ff913c8e", [x - 16, b + 48, x + 16, b + 48, x + 9, b + 116, x - 10, b + 116])
		g("ffae2200", "fff3c8", [x - 2, b + 64, x + 2, b + 64, x + 5, b + 116, x - 4, b + 116])
		glow(V(x, b + 114), 31., "ff6731b1", 1.46)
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


const LETTERS := {
	"M":
	[[-9, 9, -9, -9, -6, -9, 0, 3, 6, -9, 9, -9, 9, 9, 6, 9, 6, -5, 0, 8, -1, 8, -7, -5, -7, 9]],
	"A": [[-9, 9, -1, -9, 1, -9, 9, 9, 5, 9, -.6, -5, -7, 9], [-5, 3, 5, 3, 5, 4.5, -5, 4.5]],
	"R":
	[
		[
			-7,
			9,
			-7,
			-9,
			2,
			-9,
			6,
			-8,
			8,
			-5,
			7,
			-1,
			4,
			1,
			-5,
			1,
			-5,
			-.4,
			2,
			-.4,
			4,
			-2,
			4,
			-6,
			2,
			-7.6,
			-4,
			-7.6,
			-4,
			9
		],
		[0, 0, 4, 0, 9, 9, 5, 9]
	],
	"L": [[-7, -9, -4, -9, -4, 7.5, 3, 7.5, 6, 4, 6, 9, -7, 9]],
	"O":
	[
		[
			-2,
			-9,
			3,
			-9,
			7,
			-7,
			9,
			-3,
			9,
			3,
			6,
			8,
			2,
			9,
			-2,
			9,
			-2,
			7.6,
			2,
			7.6,
			5,
			4,
			5,
			-4,
			2,
			-7.6,
			-2,
			-7.6
		],
		[-2, -9, -2, -7.6, -5, -4, -5, 4, -2, 7.6, -2, 9, -6, 8, -9, 3, -9, -3, -7, -7]
	],
	"W":
	[
		[-10, -9, -6.5, -9, -2, 4, 1, -4, 2, -3, -2, 9, -4, 9],
		[-2, -9, 1.5, -9, 6, 4, 10, -9, 12, -9, 6, 9, 4, 9]
	],
	"E":
	[
		[
			-7,
			-9,
			6,
			-9,
			6,
			-5,
			3,
			-7.7,
			-4,
			-7.7,
			-4,
			-1,
			1,
			-1,
			3,
			-3,
			3,
			2,
			1,
			.4,
			-4,
			.4,
			-4,
			7.5,
			3,
			7.5,
			7,
			4,
			7,
			9,
			-7,
			9
		]
	]
}
const FEET := {"M": [-8, 7], "A": [-8, 7], "R": [-6, 7], "L": [-6], "W": [], "O": [], "E": [-6]}
const HEADS := {"M": [-8, 7], "A": [], "R": [-6], "L": [-6], "W": [-9, -1, 10], "O": [], "E": [-6]}


func _letter(ch: String, x: float, y: float, on: bool) -> void:
	var hi := "fff3bc" if on else "98704e"
	var lo := "e0a25f" if on else "533329"
	for shape in LETTERS[ch]:
		var a: Array = []
		for i in range(0, shape.size(), 2):
			a.append(x + shape[i])
			a.append(y + shape[i + 1])
		g(hi, lo, a)
	for k in FEET[ch]:
		box(lo, x + k - 3., y + 8., 6., 1.16)
	for k in HEADS[ch]:
		box(hi, x + k - 3., y - 9.1, 6., 1.14)


func _lobby() -> void:
	for c in 2:
		var x := 900. * c
		var w := 900. if c == 0 else 300.
		g("291730", "72404e", [x, 434, x + w, 434, x + w, 670, x, 670])
		g("060825c4", "07091c02", [x, 434, x + w, 434, x + w, 491, x, 491])
		for j in 11:
			var y := 440. + j * 20.
			box("190c2297", x, y, w, 1.7)
			box("ba71634e", x, y + 1.7, w, .75)
			for i in 18 if c == 0 else 5:
				box("260e264a", x + i * 49.5 + j % 2 * 21, y + 1, 1., 19.)
		box("271831", x, 614, w, 56)
		box("60384c", x, 616, w, 3)
		box("b47274", x, 618, w, 1)
		box("191429", x, 662, w, 8)
		box("653b49", x, 661, w, 2)
		for i in 12 if c == 0 else 4:
			var b := x + i * w / (12. if c == 0 else 4.)
			box("0f0922", b + 1., 619, 1., 42)
			box("57374b", b + 2., 620, .8, 41)
	for x in SALONS:
		_salon(x)
	for x in SIDE:
		_closed(x, 497., 100.)
	# Heavy stone piers and glazed tiles frame the recessed porte cochere.
	for x in [28., 178., 294., 606., 742., 859.]:
		g("261331", "694057", [x - 25, 435, x + 24, 435, x + 24, 661, x - 25, 661], 0)
		box("1a112c", x + 18, 435, 6, 230)
		box("905f63", x - 22, 435, 2, 230)
		g("2b1d33", "57314a", [x - 17, 445, x + 16, 445, x + 16, 620, x - 17, 620], 0)
		box("183148", x - 25, 444, 49, 15)
		box("709097", x - 25, 444, 49, 1.5)
		box("c68f68", x - 26, 457, 52, 2)
		box("281428", x - 22, 611, 44, 52)
		box("4b3549", x - 20, 614, 39, 45)
		box("674152", x - 24, 660, 48, 5)
		for h in [465., 600., 614., 660.]:
			box("c28667", x - 22, h, 44, 1.)
	# Edge sconces are set into the masonry outside the canopy.
	for i in [0, 3]:
		_lantern(LAMPS[i], i)
	# Deep shadow behind the portico. The fan lights pick out the
	# revolving brass door and the marble wall inside.
	g("140c23", "87454a", [201, 466, 655, 466, 655, 662, 201, 662])
	g("5b304600", "ff9b4289", [220, 481, 660, 481, 638, 630, 266, 614])
	g("15102aab", "37263813", [201, 472, 279, 488, 241, 661, 201, 661], 0)
	for x in [216., 311., 578., 637.]:
		box("301b2c", x, 494, 2., 166)
		box("c885665f", x + 2., 500, 1.5, 157)
		box("281627", x + 12., 500, 1.3, 154)
		for y in [504., 580., 608., 653.]:
			box("492336", x + 2., y, 10., 2.)
			box("b87355", x + 3., y + 2, 9., .8)
	for i in 4:
		box("ffd58d35", 252. + i * 2.2, 500., 1., 110.)
		box("ffab5c33", 623. + i * 2.2, 495., .75, 72.)
	_foyer()
	for d in DIRS:
		var x: float = 450. + d * 156
		_lantern(x, 1 if d < 0 else 2)
		_palm(450. + d * 176., 665.)
	_marquee()


func _salon(x: float) -> void:
	_opening(x, 495.)
	box("140c21", x - 41, 495, 83, 112)
	g("8b3d2e", "e17d42", [x - 39, 497, x + 39, 497, x + 39, 605, x - 39, 605])
	g("fb9c44", "ffd588", [x - 26, 512, x + 23, 508, x + 24, 599, x - 23, 599])
	p("ffca65", [x - 37, 501, x - 9, 507, x - 30, 552, x - 38, 588])
	for d in DIRS:
		p(
			"873628",
			[x + 38 * d, 498, x + d * 18, 498, x + d * 28, 557, x + d * 7, 604, x + d * 39, 604]
		)
		p(
			"4b2130",
			[
				x + 37 * d,
				498,
				x + d * 28,
				498,
				x + d * 32,
				548,
				x + d * 17,
				594,
				x + d * 24,
				604,
				x + d * 39,
				604
			]
		)
		p("271531", [x + d * 37, 498, x + d * 37, 605, x + d * 32, 605, x + d * 34, 548])
		l("ffac62", [x + d * 18, 498, x + d * 29, 556, x + d * 8, 604], .83)
		box("382035", x - 40, 555, 11, 3)
	box("542536", x - 40, 592, 80, 11)
	box("ffbd5f", x - 40, 592, 80, 1.)
	if x > 760.:
		box("4e2831", x - 2, 552, 4, 40)
		box("7a4538", x - 10, 590, 20, 3)
		var lit := _active(FIRST_SHADE)
		p("ffde7e" if lit else "654246", [x - 8, 540, x + 9, 540, x + 17, 561, x - 16, 561])
		p("ffffc9" if lit else "462339", [x - 4, 540, x + 3, 540, x + 9, 561, x - 7, 561])
		if lit:
			glow(V(x, 552), 43., "ffb53767")
		else:
			box("11113994", x - 39, 498, 78, 106)
	else:
		p(
			"341a2c",
			[
				x - 23,
				593,
				x - 30,
				583,
				x - 29,
				579,
				x - 24,
				580,
				x - 23,
				569,
				x - 14,
				566,
				x + 5,
				566,
				x + 8,
				570,
				x + 10,
				584,
				x + 16,
				580,
				x + 18,
				586,
				x + 13,
				593
			]
		)
		p("71313a", [x - 22, 573, x - 13, 567, x + 4, 567, x + 6, 571, x + 5, 582, x - 17, 586])
	# The river side catches wet blue sky in the blinds and the
	# upper pane. The two salons open to different depths.
	if x == 688.:
		for i in 13:
			var tip := V(x - 10. + 22. * sin(i * 17.), 542. + 18. * sin(i * 73.))
			var a := V(x - 22., 579.)
			var stalk := tip - a
			var mid := a + .67 * stalk - V(0., 9.)
			var normal := stalk.orthogonal().normalized() * 2.6
			for j in 3:
				var high := a.lerp(mid, j * .33)
				var low := a.lerp(mid, (j + 1) * .33)
				fill_shape(PackedVector2Array([high, low, low + normal]), Color("3a1830"))
			fill_shape(PackedVector2Array([mid + normal, mid - normal, tip]), Color("24172d"))
		box("2a1226", x - 32, 574, 22, 18)
		box("bf6331", x - 30, 575, 1., 16)
	box("241227", x - 42, 521, 84, 4)
	box("673131", x - 42, 525, 84, 1.3)
	box("20102a", x - 42, 601, 84, 8)
	box("ad6962", x - 44, 605, 88, 2)
	p("fff9b824", [x + 30, 511, x + 36, 501, x + 37, 542, x + 7, 600, x - 14, 600])


func _lantern(x: float, i: int) -> void:
	var on := _active(i)
	var y := 547.
	var k := 1. if i in [1, 2] else .68
	if on:
		g("ff8d338a", "ffc46500", [x - 6, 548, x + 6, 548, x + 27, 654, x - 25, 654])
		g("ffc36702", "ff8b5498", [x - 15, 474, x + 16, 474, x + 6, 547, x - 6, 547])
		glow(V(x, y), 77. * k, "ff773b78", 1.4)
		glow(V(x - 4, y - 3), 56. * k, "ff9e2863", 1.4)
	g("120c21", "452333", [x - 6, 523, x + 7, 523, x + 5, 568, x - 6, 568])
	p(
		INK,
		[
			x - 16 * k,
			y - 12 * k,
			x,
			y - 24 * k,
			x + 16 * k,
			y - 12 * k,
			x + 12 * k,
			y - 10 * k,
			x + 6 * k,
			y + 14 * k,
			x,
			y + 26 * k,
			x - 6 * k,
			y + 14 * k,
			x - 12 * k,
			y - 10 * k
		]
	)
	p("9e573b", [x - 14 * k, y - 12 * k, x, y - 23 * k, x + 13 * k, y - 12 * k])
	p("3a1520", [x, y - 21 * k, x + 13 * k, y - 12 * k, x - 5 * k, y - 12 * k])
	g(
		"ffa42f" if on else "623141",
		"ffe27a" if on else "291434",
		[
			x - 10 * k,
			y - 10 * k,
			x + 10 * k,
			y - 10 * k,
			x + 4.5 * k,
			y + 11 * k,
			x - 4.5 * k,
			y + 11 * k
		]
	)
	if on:
		p(
			"fffdd8",
			[
				x - 4 * k,
				y - 10 * k,
				x + 6 * k,
				y - 10 * k,
				x + 1 * k,
				y + 11 * k,
				x - 2 * k,
				y + 11 * k
			]
		)
		glow(V(x, y), 29. * k, "ff9b31a9")
		glow(V(x, y), 14. * k, "fff8a6a7")
	l("9d4843", [x - 6 * k, y - 11 * k, x - 3 * k, y + 12 * k], 1.3 * k)
	l("9d4843", [x + 7 * k, y - 11 * k, x + 4 * k, y + 12 * k], 1.1 * k)
	for yy in [-12., 11.]:
		var span := 15. if yy < 0. else 7.
		box("2c1429", x - span * k, y + yy * k, 2 * span * k, 2.7)
		box("c47743", x - span * k, y + yy * k, 2 * span * k, .9)
	box("25102a", x - 1.6, y - 29. * k, 3.2, 10 * k)
	box("d38c47", x - 1., y - 29 * k, 1., 5.)


func _foyer() -> void:
	g("bc4c2e", "ffe988", [334, 506, 566, 506, 566, 661, 334, 661])
	for i in 9:
		var x := 338. + 25. * i
		g("8b402d", "feac58", [x, 507, x + 23, 507, x + 23, 641, x, 641], 0)
		box("ffd68a", x, 508, 2, 120)
		box("ac5137", x + 3, 557, 19, 3)
		p("733137", [x, 508, x + 22, 508, x + 22, 516, x, 547])
		p("e883394e", [x + 3, 592, x + 19, 567, x + 19, 639, x + 3, 639])
	p("ffcf78", [345, 628, 545, 628, 560, 665, 343, 665])
	for i in 8:
		var x := 350. + 26 * i
		l("a9684294", [x, 627, x - 14, 664], 1.45)
	# Interior reception desk, turned reading lamp and a wall of
	# key pigeonholes, only just visible through the revolving glass.
	g("995337", "e99850", [366, 521, 436, 515, 436, 600, 366, 600], 0)
	for i in 6:
		box("834027bb", 367. + i * 11., 537, 1.6, 46)
		for j in 5:
			var a := 370. + i * 11.
			var b := 538. + j * 9.
			box("a24a2d", a, b, 8., 6.)
			if (i + j * 7) % 5 == 0:
				box("efb863", a + 1, b, 2., 5.)
	p("873321", [349, 583, 441, 580, 441, 632, 349, 637])
	box("cf6928", 353, 592, 81, 31)
	box("ffd874", 349, 583, 92, 2.)
	box("462033", 391, 567, 2., 15)
	p("ffed99", [386, 557, 397, 557, 404, 569, 380, 569])
	p("ffe788", [461, 517, 505, 518, 523, 577, 518, 630, 450, 630])
	p("ed9038", [510, 516, 527, 521, 519, 629, 504, 629])
	g("fff6a0", "ffe277", [461, 523, 496, 523, 497, 598, 469, 619], 0)
	p("ff8f395e", [449, 535, 479, 522, 470, 602, 451, 621])
	p("d5672e94", [486, 518, 492, 518, 493, 633, 486, 633])
	p("ffbc69", [464, 588, 493, 589, 493, 633, 464, 630])
	box("eb963e", 464, 590, 29, 2.)
	box("e588394d", 464, 597, 2., 34)
	l("fff7b6", [466, 630, 480, 631], 1.2)
	p("da76275d", [459, 638, 483, 638, 501, 641, 472, 642])
	for i in 7:
		var a := 423. + i * 14.
		p("ad623034", [a, 631, a + 11, 631, a + 2, 643, a - 11, 643])
	if _mains:
		glow(V(393, 568), 23., "ffeb9299")
		glow(V(481, 604), 57., "ffd05589")
	# A short faceted curve carries reflections around the bent glass.
	for i in 16:
		var x := 336. + i * 14.25
		var curve := 1. - pow((x - 450.) / 114., 2.)
		var curve_b := 1. - pow((x + 14.25 - 450.) / 114., 2.)
		var a := 514. - curve * 13.
		var b := 514. - curve_b * 13.
		var c: Color = Color("54283a").lerp(Color("ffb058"), .84 * pow(sin(i * 1.3), 4.))
		p(c, [x, a, x + 14.3, b, x + 14.3, b + 15, x, a + 15])
		l("ef9960", [x, a, x + 14.3, b], 1.45)
		l("2b1a2e", [x, a + 15, x + 14.3, b + 15], 3.7)
	for d in DIRS:
		for i in 4:
			var dx: float = d * (48. + 21. * i)
			var x: float = 450. + dx
			var h := 517. + .0009 * dx * dx
			var bottom := 661. - absf(dx) * .06
			box("251122", x - 3, h, 6, bottom - h)
			box("a35133", x - 1., h, 1.8, bottom - h)
			box("ffbc6c", x - 2.5, h + 5, 1., bottom - h - 8)
			if i < 3:
				p("ffd7633c", [x, h + 2, x + 19 * d, h + 4, x + 19 * d, h + 25, x, bottom - 28])
				l("a54a2e", [x, bottom - 12, x + 19 * d, bottom - 14], 4.)
		# Adjacent wings meet the central post at different angles.
		var leaf := 419. if d < 0. else 492.
		var h := 518. if d < 0. else 524.
		var foot := 640. if d < 0. else 660.
		p("8e393c70" if d < 0. else "f6893636", [450, 516, leaf, h, leaf, foot, 450, 650])
		p("ffdc7353", [450, 533, leaf, h + 33, leaf, h + 58, 450, 548])
		l("281223", [450, 515, leaf, h, leaf, foot, 450, 650], 4.5)
		l("ffc168", [450, 517, leaf - d * 2, h + 2, leaf - d * 2, foot], 1.2)
		p(
			"fff7d430",
			[leaf - d * 19, 537, leaf - d * 12, 538, leaf - d * 28, 566, leaf - d * 31, 560]
		)
		for j in [581., 604.]:
			l("59332b", [leaf, j, leaf - d * 7, j], 2.5)
			l("fcc879", [leaf, j + .68, leaf - d * 7, j + .68], .68)
		l("48232b", [leaf - d * 7, 581, leaf - d * 7, 604], 3.4)
		l("ffe78f", [leaf - d * 7 + 1., 581, leaf - d * 7 + 1., 604], 1.2)
		for i in 3:
			var mullion: float = 450. + d * (51. + i * 21.)
			p(
				"fff0aa42",
				[mullion, 579, mullion + 16 * d, 548, mullion + 16 * d, 555, mullion, 593]
			)
			box("ffe48f", mullion - 1.5, 586. + 14 * sin(i), 1, 8.)
	box("34172a", 446, 515, 8, 138)
	box("dd863f", 447, 516, 2, 137)
	box("ffc36f", 451, 515, 1.3, 136)
	for i in 3:
		var j := 7. * i
		box("60303b", 333 - j, 658 + i * 4, 234 + 2 * j, 4)
		box("ffb760", 333 - j, 658 + i * 4, 234 + 2 * j, 1.8)
		box("ffe8af", 413 - j, 658 + i * 4, 72 + 2 * j, .9)
	if _mains:
		glow(V(466, 638), 112., "ffad2b75", .81)
		glow(V(476, 655), 111., "ffee8257", .26)


func _palm(x: float, b: float) -> void:
	p("0d0c21a0", [x - 20, b - 2, x + 15, b - 3, x + 48, b + 4, x - 23, b + 4])
	for i in 19:
		var y := b - 50.
		var angle := sin(i * 1.61 + x) * 1.42
		var h := 24. + 18. * absf(cos(i * .89 - x))
		var w := h * sin(angle)
		var a := h * cos(angle)
		var root := V(x, y)
		var mid := root + V(w * .46, -a * .72)
		var end := root + V(w, -a + absf(w) * .22)
		var tip := end + V(w * .15, h * .17)
		var tint: Color = Color("08132b").lerp(Color("294157"), .83 * absf(sin(i)))
		var across := (root - end).orthogonal().normalized() * 3.1
		fill_shape(PackedVector2Array([root, mid + across, end, mid - across]), tint)
		fill_shape(PackedVector2Array([end, end + V(-signf(w) * 3.2, 1.), tip]), tint)
		for j in range(1, 5):
			var vein := mid.lerp(end, j * .18)
			var length := absf(w) * .17 + 3. - j
			fill_shape(
				PackedVector2Array(
					[vein, vein + V(signf(w) * 2.5, 1.), vein + V(signf(w) * 4., length)]
				),
				tint
			)
		l("111528", [x, y, mid.x, mid.y, end.x, end.y], 1.4)
		if i % 3 == 0:
			l("ec965f", [mid.x, mid.y - 1, end.x, end.y], .88)
	p(
		"0e0b1f",
		[
			x - 23,
			b - 51,
			x + 23,
			b - 51,
			x + 21,
			b - 44,
			x + 13,
			b - 10,
			x + 16,
			b,
			x - 16,
			b,
			x - 13,
			b - 10,
			x - 21,
			b - 44
		]
	)
	g("282238", "13213a", [x - 18, b - 44, x + 17, b - 44, x + 10, b - 8, x - 11, b - 8], 0)
	p("ae5942", [x - 19, b - 43, x - 16, b - 44, x - 11, b - 11, x - 13, b - 8])
	p("ffe07a", [x + 20, b - 45, x + 17, b - 44, x + 12, b - 17, x + 14, b - 24])
	box("ac663c", x - 22, b - 51, 44, 2)
	box("f1ae6d", x - 23, b - 52, 46, 1.)
	box("914734", x - 14, b - 8, 28, 1.6)


func _marquee() -> void:
	var on := _active(4)
	p("070922", SIGN)
	p("15182d", [205, 452, 257, 435, 257, 469, 205, 480])
	g("14263c", "0e1028", [257, 435, 594, 435, 594, 469, 257, 469])
	p("0e1025", [594, 435, 687, 453, 687, 481, 594, 469])
	for i in 7:
		var x := 604. + 11 * i
		l("1a2341", [x, 438. + 2 * i, x, 467. + 1.65 * i], 2.2)
	for a in [[205, 452, 257, 435, 594, 435, 687, 453], [205, 480, 257, 469, 594, 469, 687, 481]]:
		l("425369", a, 5.)
		l("c28a59", a, 1.33)
	l("ffe899", [243, 439, 265, 435, 350, 435], 1.)
	for i in 7:
		_letter("MARLOWE"[i], 425. + (i - 3) * 32., 452., on)
	for x in [289., 563.]:
		for i in range(-2, 3):
			var spread := 7. * i
			p(
				"f4b657" if on else "564047",
				[
					x + i * 2 - 1,
					464,
					x + spread - 2,
					444 + abs(i) * 2,
					x + spread + 2,
					444 + abs(i) * 2,
					x + i * 2 + 1,
					464
				]
			)
		box("92694c", x - 9, 464, 18, 1.)
	if on:
		glow(V(431, 453), 185., "ff972426", .22)
		glow(V(450, 512), 256., "ff86396a", .45)
	p("402033", [210, 480, 257, 469, 594, 469, 682, 481, 595, 501, 294, 501])
	for i in 12:
		var a := i / 12.
		var z := (i + 1) / 12.
		var x := 216. + a * 462.
		var e := 216. + z * 462.
		var y := 472. + .18 * maxf(0., absf(x - 438.) - 165.)
		var t := 472. + .18 * maxf(0., absf(e - 438.) - 165.)
		var light := 1. - absf(2. * a - 1.)
		var c1 := Color("bf5422").lerp(Color("ffbe51"), light) if on else Color("32283b")
		var c2 := Color("ff8123").lerp(Color("fff9b3"), light) if on else Color("393249")
		g(c1, c2, [x + 2, y, e - 2, t, 295. + 296. * z - 2, 498, 295. + 296. * a + 2, 498])
	if on:
		glow(V(445, 497), 199., "ffb53f80", .33)
		glow(V(444, 501), 134., "ffde7481", .087)
		for j in 12:
			var x := 321. + j * 22.
			box("ffefbf", x, 494., 3.2, 1.8)
			box("ffde9d", x - 2., 496., 8., .6)


func _escape() -> void:
	# Wrought iron catches orange at the windows and a cold rim at the river.
	for row in 3:
		var y := 133. + 142. * row
		if row < 2:
			for dx in [-15., 16.]:
				l("04081d", [-30. + dx, y + 142., 43. + dx, y], 6.)
				l("585580", [-33. + dx, y + 142., 40. + dx, y], 1.)
				l("050a18", [-30. + dx, y + 117., 43. + dx, y - 25], 2.1)
			for j in 15:
				var x := 43. - j * 73. / 15.
				var z := y + 142. * j / 15.
				box("09061a", x - 16, z, 32, 4.6)
				box("805361", x - 15, z, 29, 1.1)
				if j % 3 == 0:
					for d in DIRS:
						box("060a20", x + d * 15, z - 24, 2., 25)
		else:
			# The last flight telescopes down beside the utility alley.
			for dx in [-23., -4.]:
				box("06091e", dx, y, 3.4, 178.)
				box("676181", dx, y, 1., 175.)
				box("94533c", dx + 3., y + 123., 1., 46.)
			for i in 16:
				box("06091e", -23, y + i * 11, 22, 2.)
				box("474265", -23, y + i * 11, 22, .55)
			l("08061d", [-50, y + 4, 4, y + 52], 4.)
		p("04061c", [-69, y, -29, y - 4, 60, y, 48, y + 8, -47, y + 10, -69, y + 5])
		l("685474", [-69, y, -44, y + 3, 54, y - 1], 1.6)
		l("b17861", [20, y, 52, y - 1], 1.)
		l("07051b", [-69, y, -69, y - 32, -46, y - 36, 57, y - 35, 57, y], 3.)
		l("07051b", [-69, y - 32, -44, y - 27, 56, y - 32], 2.8)
		l("7d6987", [-69, y - 33, -44, y - 28, 56, y - 33], 1.)
		for i in 16:
			var x := -68. + 8. * i
			var q := (-44. - x) / 24. if i < 3 else (x + 44.) / 100.
			var top := y - 27. - 5. * q
			box("03061b", x, top, 2., y + 3. - top)
			box("754345" if x > 25. else "354776", x, top + 1., .62, 22.)
		l("0a0617", [-39, y + 10, 3, y + 26, 35, y + 7], 4.)
