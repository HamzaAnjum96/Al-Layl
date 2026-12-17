extends "res://src/batch/plane.gd"
## A 108 by 88 hotel interior, in local opening coordinates. Only damage
## changes the triangulated art. The room shader handles transient light.
const LIGHT = preload("res://missions/new_york/interior.gdshader")
# Tungsten, candle and occasional reflected blue from the street sign.
const COLORS := [
	"ff952e",
	"f6af4a",
	"588af5",
	"ffb044",
	"627fcf",
	"ff9a38",
	"8ba7db",
	"ffae41",
	"f18a32",
	"ff9f38",
	"324579",
	"ea9840",
	"f39a3b",
	"ffa344",
	"4d79c5",
	"eea544",
	"ff9440",
	"f37535",
	"405189",
	"385c97",
	"89b6f8",
	"ff9532",
	"eba459",
	"dc823e"
]
enum {
	STUDY,
	MIRROR,
	PHONO,
	PALMS,
	TV,
	VANITY,
	EASEL,
	OBSERVATORY,
	SUITE,
	FERNS,
	BAR,
	LUGGAGE,
	TYPE,
	GUITAR,
	PHOTOS,
	VINYL,
	LIBRARY,
	FAN,
	SALON,
	OFFICE,
	STAGE,
	RADIO,
	PARLOR,
	TAILOR
}
enum { BANK, STANDARD, SHADE, DROP, ORB, SCREEN, DRESSING, SCONCE }
const INK := Color("130b19")
const DARK := Color("090a15")
const BONE := Color("fff3be")
const KEY := Color("f5b657")
const PLACE := Vector2(91, 32)
var fixture := Vector2.ZERO
var poster := Vector2.INF
var cage := Vector2.INF
var spill := Color.WHITE
var _index := 0
var _motif := ""
var _set := STUDY
var _kind := BANK
var _shade := INK
var _halo := BONE
var _panel := INK
var _broken := false
var _off_hook := false
var _nail := Vector2.INF
var _fallen := false
var _light := ShaderMaterial.new()
var _wall_paint := false
var _old := Vector4(-1., 0., 0., 0.)
var _step := -1
var _damage_time := -1.
var _elapsed := 0.


static func light_color(index: int, motif: String) -> Color:
	if motif == "bird" and index == SUITE:
		return Color("558fa2")
	return Color(COLORS[posmod(index, COLORS.size())])


func configure(index: int, motif: String) -> void:
	_index = posmod(index, COLORS.size())
	_motif = motif
	spill = light_color(index, motif)
	_set = SUITE if motif == "suite" else _index
	# Preserve a cool base even in the brightest rooms.
	_shade = Color("180e21").lerp(spill, .135)
	_halo = spill.lerp(BONE, .58)
	_panel = INK.lerp(spill, .11)
	_light.shader = LIGHT
	_light.set_shader_parameter("tungsten", spill)
	material = _light
	reset()


func reset() -> void:
	_off_hook = false
	_broken = false
	_nail = Vector2.INF
	_fallen = false
	_step = -1
	_damage_time = -1.
	_old = Vector4(-1., 0., 0., 0.)
	cage = PLACE if _motif in ["suite", "bird"] else Vector2.INF
	poster = Vector2.INF
	if _motif == "lamp":
		_lamp(BANK, 18, 58)
		match _index:
			PHONO:
				poster = V(90, 23)
			FAN:
				poster = V(17, 26)
	elif _motif == "bird":
		match _index:
			VANITY:
				_lamp(DRESSING, 19, 27)
			SUITE:
				_lamp(SCONCE, 18, 28)
			GUITAR:
				_lamp(ORB, 23, 19)
			_:
				_lamp(SHADE, 16, 43)
	else:
		_choose_fixture()
	_light.set_shader_parameter("bulb", fixture)
	present(0., true, true, 0., 0., 0.)
	queue_redraw()


func _choose_fixture() -> void:
	match _set:
		SUITE:
			_lamp(BANK, 18, 58)
		STUDY, TYPE:
			_lamp(STANDARD, 17, 48)
			poster = V(87, 24)
		MIRROR, VANITY:
			_lamp(DRESSING, 89, 27)
		PHONO, VINYL:
			_lamp(DROP, 21, 21)
			poster = V(88, 23)
		TV, RADIO:
			_lamp(SCREEN, 87, 56)
			poster = V(19, 21)
		PALMS:
			_lamp(ORB, 88, 27)
		FERNS:
			_lamp(SHADE, 84, 44)
		EASEL, GUITAR:
			if _set == EASEL:
				_lamp(SHADE, 88, 39)
			else:
				_lamp(ORB, 90, 15)
			poster = V(18, 32)
		OBSERVATORY:
			_lamp(ORB, 21, 30)
		BAR:
			_lamp(DROP, 25, 18)
		LUGGAGE, OFFICE:
			_lamp(SCONCE, 89, 31)
		PHOTOS:
			_lamp(DROP, 83, 20)
		LIBRARY, TAILOR:
			_lamp(SHADE, 16, 39)
		FAN:
			_lamp(STANDARD, 88, 43)
		PARLOR:
			_lamp(ORB, 88, 28)
		SALON:
			_lamp(SCONCE, 16, 24)
			poster = V(89, 27)
		STAGE:
			_lamp(ORB, 26, 16)


func _lamp(kind: int, x: float, y: float) -> void:
	_kind = kind
	fixture = V(x, y)


func break_poster() -> void:
	if not poster.is_finite():
		return
	_nail = poster
	poster = Vector2.INF
	queue_redraw()


func break_cage() -> void:
	if not cage.is_finite():
		return
	_fallen = true
	_damage_time = _elapsed
	cage = Vector2.INF
	queue_redraw()


func reflect_flame(point: Vector2) -> void:
	_light.set_shader_parameter("flame", point)


func present(
	t: float, power: bool, lamp: bool, flash: float, sweep: float, flare: float, intensity := 1.
) -> void:
	_elapsed = t
	if _broken != (not lamp):
		_broken = not lamp
		queue_redraw()
	var level := float(power and lamp) * intensity
	var state := Vector4(level, flash, sweep, flare)
	if state != _old:
		_light.set_shader_parameter("state", state)
		_old = state
	var beat := floori(t * 14.)
	if beat != _step:
		_step = beat
		if _damage_time >= 0.:
			if t - _damage_time > .82:
				_damage_time = -1.
			queue_redraw()
		var flicker := .026 * sin(1.8 * t + float(_index))
		var roll := -1.
		if _kind == SCREEN:
			roll = 44. + fposmod(t * 22., 25.)
			flicker = .19 * sin(t * 12.3) + .097 * sin(34. * t)
		_light.set_shader_parameter("phase", V(flicker, roll))


# The general-purpose feather would spread a highlight across half a
# rotary dial here. Polygon ink keeps brass edges sharp at scope distance.
func dot(c: Variant, x: float, y: float, r: float) -> void:
	var shape := PackedVector2Array()
	var points := 16 if r < 2. else 32
	for i in points:
		shape.append(V(x, y) + Vector2.from_angle(i * TAU / points) * r)
	fill_shape(shape, paint(c))


func l(c: Variant, a: Array, w := 1.5) -> void:
	var tint := paint(c)
	var start := V(a[0], a[1])
	var axis := (V(a[2], a[3]) - start).normalized()
	var normal := axis.orthogonal() * w * .5
	for i in range(2, a.size(), 2):
		var end := V(a[i], a[i + 1])
		var next := axis
		if i + 2 < a.size():
			next = (V(a[i + 2], a[i + 3]) - end).normalized()
		var corner := (axis + next).orthogonal() * (w * .5 / maxf(.45, 1. + axis.dot(next)))
		fill_shape(
			PackedVector2Array([start - normal, end - corner, end + corner, start + normal]), tint
		)
		start = end
		normal = corner
		axis = next


func depth(drift: Vector2, anchor: Vector2) -> void:
	_light.set_shader_parameter("view", Vector4(drift.x, drift.y, anchor.x, anchor.y))


func _flush() -> void:
	if not _wall_paint or _tri.is_empty():
		super()
		return
	# Only the back plaster and wainscot have parallax. The foreground
	# furniture, silhouettes, clues and their collision polygons stay put.
	var tag := PackedVector2Array()
	tag.resize(_xy.size())
	tag.fill(V(2., 0.))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tri, _xy, _tints, tag)
	_xy = PackedVector2Array()
	_tints = PackedColorArray()
	_tri = PackedInt32Array()


func _paint_plane() -> void:
	_wall_paint = true
	_wall()
	_flush()
	_wall_paint = false
	# A single soft cast on the back wall. Keeping this behind the fixtures
	# avoids projecting the guest onto the lamp, the birdcage or the glass.
	var tag := PackedVector2Array()
	tag.resize(4)
	tag.fill(V(3., 0.))
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(),
		PackedInt32Array([0, 1, 2, 0, 2, 3]),
		pts([0, 0, 108, 0, 108, 88, 0, 88]),
		PackedColorArray([Color.WHITE]),
		tag
	)
	if poster.is_finite() and _set != EASEL:
		_print()
	elif _nail.is_finite():
		_scraps()
	_set_dressing()
	_fixture()
	if _kind == BANK:
		_ledger()
	if cage.is_finite():
		_bird()
	elif _fallen:
		_fall()
	# Cast from the two deep window reveals, in front of the room paint.
	g("080818c9", "08081800", [0, 0, 10, 0, 10, 88, 0, 88], 0)
	g("08081800", "080818cf", [98, 0, 108, 0, 108, 88, 98, 88], 0)
	g("080818e8", "08081800", [0, 0, 108, 0, 108, 19, 0, 14])
	g("06091a00", "06091af0", [0, 76, 108, 76, 108, 88, 0, 88])
	box(DARK, 0, 86.3, 108, 1.7)


func _wall() -> void:
	var x := fixture.x
	var y := fixture.y
	var left := x < 54.
	var cold := spill.b > spill.r
	var umber := _shade.lerp(spill, .32)
	var key := spill.lerp(BONE, .28 if cold else .19)
	g(_shade, umber, [0, 0, 108, 0, 108, 40, 0, 40])
	g(umber, _shade, [0, 40, 108, 40, 108, 88, 0, 88])
	# A recessed wall lamp provides the key behind the head. Hard-edged
	# interrupted beams sit under a much softer bounce in the plaster.
	if _kind == BANK:
		g(Color(spill, .23), Color(_halo, .51), [7, 0, 99, 0, 34, 56, 6, 55])
		g(Color(_halo, .66), Color(spill, .21), [7, 62, 30, 62, 71, 86, -11, 86])
		p(Color(INK, .34), [0, 0, 11, 0, 24, 53, 4, 56])
		p(Color(_halo, .17), [13, 55, 53, 0, 86, 0, 31, 54])
	elif _kind in [DROP, DRESSING, ORB, SCONCE]:
		g(
			Color(_halo, .68),
			Color(spill, .24),
			[x - 5, y - 1, x + 7, y - 1, x + 86, 86, x - 72, 86]
		)
		p(Color(_halo, .23), [x - 3, y - 1, x + 7, y - 1, x + 42, 84, x - 26, 84])
	elif _kind == SCREEN:
		g(Color(spill, .04), Color(_halo, .72), [0, 9, x, 53, x, 67, 0, 83], 0)
	else:
		g(Color(spill, .19), Color(_halo, .58), [x - 39, 0, x + 69, 0, x + 7, y - 4, x - 10, y - 3])
		g(Color(_halo, .91), Color(spill, .18), [x - 9, y, x + 8, y, x + 66, 84, x - 38, 84])
	# Narrow hot core and a broad penumbra keep both crossing directions clear.
	glow(V(53, 37), 74., Color(spill, 1.), .83)
	glow(V(54, 39), 47., Color(key, .97), 1.09)
	g(Color(INK, .48), Color(INK, .0), [0, 0, 34, 0, 34, 72, 0, 72], 0)
	g(Color(INK, .0), Color(INK, .51), [73, 0, 108, 0, 108, 72, 73, 72], 0)
	if _motif == "suite":
		# Cast image of the opposite block, high above the lamp.
		p(Color(_halo, .28), [8, 56, 102, 0, 108, 0, 108, 13, 23, 62])
		p(Color(KEY, .19), [25, 62, 108, 16, 108, 20, 33, 62])
		p(Color(_panel, .34), [29, 0, 44, 0, 0, 41, 0, 32])
		if cage.is_finite():
			p(Color(INK, .46), [94, 18, 108, 7, 108, 44, 98, 49])
	else:
		match _index % 3:
			0:
				var rise := 17. if left else -17.
				for i in 6:
					var h := -11. + i * 8.
					p(
						Color(_panel, .35 - i * .03),
						[0, h, 108, h + rise, 108, h + 4 + rise, 0, h + 4]
					)
			1:
				p(Color(_halo, .23), [0, 0, 38, 0, 76, 83, 52, 83])
				p(Color(_halo, .13), [43, 0, 52, 0, 89, 83, 79, 83])
			2:
				p(Color(_halo, .16), [42, 0, 68, 0, 28, 71, 14, 71])
				p(Color(INK, .18), [82, 0, 105, 0, 77, 71, 62, 71])
	_paneling()
	_corner()

	if _motif == "lamp" and _index == OBSERVATORY:
		# Individual constellations above the telescope.
		for i in 19:
			var x0 := 4. + fposmod(i * 37.2, 99.)
			var y0 := 6. + fposmod(i * 11.9, 33.)
			box(BONE, x0, y0, .94, .94)
			if i % 4 == 1:
				p(
					_halo,
					[
						x0 - 2,
						y0,
						x0 - .7,
						y0 - .7,
						x0,
						y0 - 3,
						x0 + .7,
						y0 - .7,
						x0 + 2,
						y0,
						x0 + .7,
						y0 + .7,
						x0,
						y0 + 3,
						x0 - .7,
						y0 + .7
					]
				)
	elif _motif == "bird" and _index in [TAILOR, VANITY]:
		# Faint scalloped gold paper behind the dressing tables.
		for j in 3:
			for i in 6:
				var x0 := i * 20. + (10. if j % 2 else 0.)
				var y0 := 7. + j * 18.
				l(Color(_halo, .34), [x0 - 10, y0, x0, y0 + 11, x0 + 10, y0], .62)
				p(Color(_halo, .24), [x0 - 3, y0, x0, y0 - 5, x0 + 3, y0, x0, y0 + 6])
	elif _index % 3 == 1:
		for i in 9:
			box(Color(_panel, .14), 4 + i * 13, 0, .9, 72)
	if _motif != "suite":
		if _index % 5 in [2, 3] or _set == STAGE:
			_drape(false)
		if _index % 5 in [0, 4] or _set == STAGE:
			_drape(true)
	box(_panel, 0, 82, 108, 6)


func _corner() -> void:
	# See across the inside of the left wall, then along the back wall.
	# The picture rail, dado and ceiling turn the same corner, behind props.
	var end := 23. + 3. * (_index % 3)
	var rail := 58. if _motif == "suite" else 62.
	var ceiling := 16. - 3. * (_index / 8)
	var c := _panel.lerp(spill, .25)
	g(Color(_shade, .94), Color(c, .61), [0, 0, end, ceiling, end, rail, 0, rail - 13], 0)
	g(
		Color(_shade, .35),
		Color(_shade, .0),
		[end, ceiling, end + 15, ceiling, end + 12, rail, end, rail],
		0
	)
	g(Color(INK, .8), Color(_shade, .47), [0, 0, 108, 0, 108, ceiling, end, ceiling])
	p(Color(_panel, .77), [0, rail - 13, end, rail, end, 88, 0, 88])
	for h in [ceiling, rail]:
		l(Color(INK, .84), [0, h - 13, end, h, 108, h], 2.4)
		l(Color(_halo, .53), [0, h - 12, end, h + 1, 108, h + 1], .76)
		l(Color(_panel, .57), [0, h - 11, end, h + 2, 108, h + 2], .52)
	l(Color(_halo, .29), [end, ceiling, end, rail], .72)
	p(Color(INK, .26), [0, ceiling - 12, end, ceiling + 1, end, ceiling + 4, 0, ceiling - 4])
	l(
		Color(_panel, .68),
		[7, ceiling - 4, end - 4, ceiling + 4, end - 4, rail - 7, 7, rail - 16, 7, ceiling - 4],
		.91
	)
	l(Color(_halo, .36), [8, ceiling - 3, end - 4, ceiling + 5], .52)


func _paneling() -> void:
	# Continuous cornice, recessed picture panels and waxed walnut dado.
	box(Color(_panel, .63), 0, 6, 108, 3)
	box(Color(_halo, .35), 0, 8, 108, .7)
	var base := 58. if _motif == "suite" else 62.
	if _motif == "suite" or _index % 2 == 0:
		for start in [4., 35., 76.]:
			var w := 37. if start == 35. else 27.
			var rim := Color(_shade, .27)
			box(rim, start, 11, w, .65)
			box(rim, start, 11, .8, base - 16)
			box(rim, start + w, 11, .8, base - 16)
			box(rim, start, base - 5, w, .6)
			box(Color(_halo, .23), start + 1., 12, .38, base - 18)
			box(Color(_halo, .18), start + w - 1., 12, .36, base - 18)
			p(Color(_panel, .24), [start, 11, start + 6, 11, start, 17])
	g(Color(_shade, .59), Color(INK, .82), [0, base, 108, base, 108, 85, 0, 85])
	box(Color(_panel, .78), 0, base, 108, 2.7)
	box(Color(_halo, .55), 0, base, 108, .69)
	box(Color(INK, .48), 0, base + 3, 108, .9)
	for i in 5:
		var x := i * 23.
		box(Color(DARK, .47), x + 1, base + 6, 1, 14)
		box(Color(_halo, .26), x + 2, base + 6, .5, 14)
		box(Color(_halo, .26), x + 2, base + 6, 19, .45)
		box(Color(INK, .62), x + 21, base + 6, 1, 14)


func _drape(right: bool) -> void:
	var x := 108. if right else 0.
	var d := -1. if right else 1.
	p(_panel, [x, 0, x + 23 * d, 0, x + 17 * d, 25, x + 7 * d, 48, x + 15 * d, 85, x, 85])
	g(_shade, INK, [x + 5 * d, 0, x + 21 * d, 0, x + 14 * d, 24, x + 7 * d, 46])
	p(Color(spill, .28), [x + 21 * d, 0, x + 24 * d, 0, x + 9 * d, 42])
	p(_shade, [x + 7 * d, 46, x + 13 * d, 84, x + 4 * d, 84])
	box(spill, minf(x, x + 9 * d), 45, 9, 1.7)


func _print() -> void:
	var x := poster.x
	var y := poster.y
	box(Color(_shade, .66), x - 8, y - 11, 23, 31)
	box(_panel, x - 12, y - 15, 23, 30)
	box(_halo, x - 11, y - 14, 21, 28)
	var dusk := Color("9f3761") if _index % 2 else Color("3c436d")
	g(dusk, _shade, [x - 9, y - 12, x + 8, y - 12, x + 8, y + 12, x - 9, y + 12])
	# Silhouettes from the hotel's travel poster series.
	place(poster)
	match _set:
		VINYL, GUITAR:
			p(_halo, [-9, -10, 8, -3, 8, 4, -9, 10])
			dot(INK, 0, 0, 6.6)
			dot(spill, 0, 0, 2.3)
			dot(_panel, 0, 0, .85)
			l(BONE, [-6, -10, 3, -10], .68)
		EASEL, STUDY, RADIO:
			dot(KEY, 2, -6, 3.8)
			p(spill, [-9, 4, 8, -1, 8, 8, -9, 8])
			p(INK, [-9, 7, -7, 2, -5, 2, -5, -2, -3, -2, -2, -9, 0, -2, 2, -2, 2, 4, 5, 4, 8, 7])
		PHONO, TV, SUITE:
			dot(KEY, -3, -4, 4.5)
			p(spill, [-9, 2, 8, 2, 8, 8, -9, 8])
			p(INK, [-7, 3, 7, 3, 4, 6, -4, 6])
			p(INK, [1, -10, 1, 2, -7, 2])
			p(INK, [2, -7, 7, 2, 2, 2])
		_:
			dot(KEY, 2, -6, 3.8)
			p(spill, [-9, 4, 8, -1, 8, 8, -9, 8])
			p(INK, [-8, 6, -2, -5, 2, 1, 4, -2, 8, 6])
			p(_halo, [-4, -1, -2, -5, 0, -2, -2, -3])
	box(INK, -6, 9, 12, 1.3)
	place(Vector2.ZERO)


func _scraps() -> void:
	place(_nail)
	box(Color(_shade, .56), -12, -15, 23, 30)
	dot(_panel, 0, -14, 1.3)
	p(_halo, [-5, -15, 4, -15, -2, -13, -3, -5])
	place(Vector2.ZERO)
	var x := _nail.x
	l(_panel, [x - 10, 72, x + 9, 76, x + 7, 87], 2.)


func _fixture() -> void:
	var x := fixture.x
	var y := fixture.y
	if not _broken:
		glow(fixture, 32., Color(_halo, .8), 1.05)
	match _kind:
		BANK:
			_bank()
		STANDARD:
			var sign_x := 1. if x < 54. else -1.
			var base := x - 9. * sign_x
			l(INK, [base, 73, base - 4. * sign_x, y - 7, x - 4. * sign_x, y - 4], 2.5)
			dot(_panel, base - 4. * sign_x, y - 7, 2.6)
			dot(_panel, x - 3. * sign_x, y - 4, 3.)
			p(INK, [base - 6, 73, base - 2, 70, base + 3, 70, base + 7, 73])
			p(_panel, [x - 9, y - 3, x - 3, y - 7, x + 1, y - 4, x + 10, y - 2, x - 2, y + 6])
			if not _broken:
				dot(BONE, x, y + 1, 3.)
				p(_halo, [x - 2, y + 5, x + 9, y - 2, x + 9, y + 1, x, y + 7])
		SHADE:
			box(_panel, x - 1.4, y, 2.8, 82. - y)
			box(KEY, x - .9, y, 1., 80. - y)
			box(_panel, x - 9, 81, 18, 2.)
			dot(_panel, x, y + 14., 3.)
			if not _broken:
				p(_panel, [x - 8, y - 10, x + 8, y - 10, x + 14, y + 10, x - 14, y + 10])
				g(spill, _halo, [x - 7, y - 9, x + 7, y - 9, x + 12, y + 8, x - 12, y + 8])
				p(BONE, [x - 3, y - 8, x + 3, y - 8, x + 6, y + 8, x - 5, y + 8])
				box(_panel, x - 10, y + 9, 20, 1)
				l(_panel, [x + 6, y + 9, x + 6, y + 18], .62)
				dot(KEY, x + 6, y + 18, 1.2)
		DROP:
			box(INK, x - .8, 0, 1.6, y - 4.)
			box(_panel, x - 3, y - 8., 6, 6)
			p(INK, [x - 12, y + 1, x - 6, y - 5, x + 6, y - 5, x + 12, y + 1])
			if not _broken:
				dot(BONE, x, y + 2, 3.8)
				p(_halo, [x - 13, y, x + 13, y, x + 8, y + 3, x - 7, y + 3])
				l(KEY, [x - 11, y - 1, x + 11, y - 1], .84)
		ORB:
			box(_panel, x - .8, 0, 1.6, y - 5.)
			p(INK, [x - 6, y - 8, x, y - 13, x + 6, y - 8])
			if not _broken:
				dot(_shade, x, y, 10.)
				dot(_halo, x, y, 9.2)
				dot(BONE, x - 1., y + 1., 7.1)
				box(INK, x - 4, y - 9, 8, 1.6)
				box(INK, x - 3, y + 8, 6, 1.6)
				dot(KEY, x, y + 10., 1.4)
		SCREEN:
			l(INK, [x - 12, y - 21, x, y - 10, x + 8, y - 25], 1.2)
			box(INK, x - 18, y - 12, 37, 26)
			box(_shade, x - 17, y - 11, 34, 22)
			box(DARK, x - 16, y - 10, 25, 20)
			if not _broken:
				g(
					_halo,
					spill,
					[
						x - 12,
						y - 9,
						x + 5,
						y - 9,
						x + 8,
						y - 6,
						x + 8,
						y + 6,
						x + 5,
						y + 9,
						x - 12,
						y + 9,
						x - 15,
						y + 6,
						x - 15,
						y - 6
					],
					0
				)
				p(Color(BONE, .48), [x - 14, y + 3, x - 8, y - 8, x - 4, y - 8, x - 12, y + 8])
				for i in 5:
					box(Color(INK, .18), x - 14, y - 7 + i * 3, 21, .54)
			for i in 2:
				dot(INK, x + 13, y - 6. + 6. * i, 2.9)
				l(KEY, [x + 11, y - 5. + 6. * i, x + 14, y - 7. + 6. * i], .63)
			for i in 3:
				box(_panel, x + 11, y + 4 + i * 2, 4, 1)
		DRESSING:
			# Main bulb of the wall mirror.
			box(INK, x - 8, y - 4, 16, 3)
			if not _broken:
				dot(BONE, x, y, 4.5)
		SCONCE:
			p(INK, [x - 9, y - 13, x + 9, y - 13, x + 5, y + 10, x, y + 16, x - 5, y + 10])
			if not _broken:
				g(BONE, spill, [x - 8, y - 12, x + 8, y - 12, x + 4, y + 8, x - 4, y + 8])
				p(BONE, [x - 2, y - 12, x + 2, y - 12, x + 1, y + 9, x - 1, y + 9])
				box(INK, x - 6, y + 3, 12, 1)
	if _broken:
		p(
			_panel,
			[
				x - 7,
				y - 4,
				x + 5,
				y - 6,
				x + 2,
				y - 2,
				x + 5,
				y + 1,
				x,
				y,
				x - 2,
				y + 5,
				x - 3,
				y + 1,
				x - 6,
				y + 2
			]
		)
		l(INK, [x - 5, y + 2, x - 7, y + 8, x - 13, y + 11], .7)


func _bank() -> void:
	# Emerald glass swings on a cast brass yoke.
	p(INK, [6, 78, 8, 75, 14, 74, 16, 72, 20, 72, 22, 74, 28, 75, 30, 78])
	box("b47331", 10, 75, 16, .9)
	box(KEY, 12, 75, 8, .36)
	box(INK, 16, 59, 4, 15)
	box("ab5720", 16.6, 60, 2, 13)
	box(_halo, 17, 60, .67, 13)
	dot(INK, 18, 71, 2.4)
	dot(KEY, 17.4, 70.4, .82)
	l(INK, [5, 58, 5, 64, 11, 67, 18, 68, 25, 67, 31, 64, 31, 58], 1.7)
	l(KEY, [5.35, 59, 5.35, 63.7, 11, 66.6, 18, 67.6, 25, 66.6, 30.65, 63.7, 30.65, 59], .58)
	if _broken:
		p(Color("008558"), [6, 56, 13, 58, 9, 62, 5, 61])
		return
	glow(fixture, 22., "40ff768d", .69)
	# A blown-glass bevel, a broad reflection and two thin glints.
	p(INK, [3, 62, 3, 55, 7, 51, 11, 50, 26, 50, 30, 51, 33, 55, 33, 62])
	g("007044", "00fa7b", [4, 61, 4, 55, 8, 52, 11, 51, 26, 51, 29, 52, 32, 55, 32, 61])
	p("00a649", [4, 56, 8, 52, 13, 51, 27, 51, 31, 54, 19, 53, 9, 54])
	p("05eb64", [4, 57, 8, 53, 13, 52, 23, 52, 11, 54, 6, 58])
	p("84ffc4", [6, 55, 10, 52, 19, 52, 11, 53, 8, 55])
	p("007b4a", [28, 52, 32, 55, 32, 61, 30, 61, 31, 57])
	p("72ffb8", [21, 54, 23, 53, 26, 53, 24, 54])
	box("00583f", 4, 60, 28, 1.)
	box("ffffc1", 4, 61, 28, 1.42)
	g("ffd167a1", "ffae1d00", [5, 62, 31, 62, 38, 78, 0, 78])
	l(INK, [27, 63, 27, 71], .48)
	for j in 6:
		dot(KEY, 27, 63.45 + j * 1.18, .34)
	dot(INK, 27, 71, 1.22)
	dot(KEY, 26.8, 70.9, .83)
	for lock in [4., 32.]:
		dot(INK, lock, 58, 1.95)
		dot(KEY, lock, 58, 1.24)
		dot(_panel, lock, 58, .71)
		dot(BONE, lock - .25, 57.55, .36)


func _ledger() -> void:
	# Open, gilt-edged leather ledger. The strip of ribbon catches the rim.
	p(DARK, [3, 79, 7, 73, 18, 74, 30, 73, 37, 79, 22, 80, 19, 81, 15, 80])
	p("903920", [4, 79, 8, 74, 18, 75, 30, 74, 35, 79, 20, 80, 18, 80, 14, 79])
	p("b86623", [5, 78, 8, 73, 18, 74, 28, 73, 34, 78, 20, 79, 18, 79.6, 15, 79])
	g("ffe69b", "ffc259", [5.5, 77.6, 8, 72.8, 14, 72.7, 18, 74.6, 18, 79, 14, 77.7])
	g("fff5ba", "efa944", [18, 74.6, 24, 72.5, 29, 72.8, 33, 77.7, 23, 77.8, 18, 79], 0)
	p("9a5a28", [16, 73.8, 18, 74.6, 21, 73.4, 18.5, 76.4, 18, 79])
	p("9c1e1a", [18, 78, 19, 77.9, 21, 82, 19.9, 81, 19, 82])
	for i in 3:
		l("a76228", [8. - i * .38, 74 + i, 13, 74 + i, 15.3, 74.6 + i], .23)
		l("ac6331", [22, 74 + i, 25, 73.7 + i, 28 + i * .61, 73.9 + i], .23)


func _bird() -> void:
	# A lit opening with brass bars and a small, dark singing bird.
	var x := PLACE.x
	var y := PLACE.y
	box(INK, x - .8, 0, 1.6, 18.)
	box(KEY, x - .55, 8, .39, 9)
	dot(INK, x, y - 14, 2.2)
	dot(KEY, x, y - 14, 1.21)
	dot(INK, x, y - 14, .81)
	glow(PLACE, 18., Color(BONE, .51), 1.18)
	place(PLACE, .0, V(.86, .86))
	g("f99b2979", "fff3ad74", [-12, 12, -12, -5, -9, -11, 0, -15, 9, -11, 12, -5, 12, 12])
	for w in [12., 6.6]:
		var rail := [-w, 12, -w, -5, -w * .68, -11, 0, -15, w * .68, -11, w, -5, w, 12]
		l(INK, rail, 1.86 if w > 10. else .82)
		if w > 10.:
			l(KEY, [-11.25, 11, -11.25, -5, -7.55, -10.6, -1, -13.45], .44)
			l("a95016", [8.78, -11, 12.52, -5, 12.52, 11], .46)
		else:
			l("ffc962", [6.1, -5, 6.1, 10], .36)
	box(_panel, -12, -5, 24, 1.35)
	box(KEY, -11, -4.9, 22, .39)
	for stud in [-12., 12.]:
		dot(INK, stud, -4.35, 1.36)
		dot(KEY, stud, -4.4, .6)
	l(INK, [-9, 7.6, 8, 7.6], 1.12)
	p(INK, [-10, 9, -6, 4, -5, 1, -2, 0, 1, -2.8, 4, -2.8, 5, -1, 8, 0, 5, .8, 4, 4, 1, 6, -4, 5])
	p("472025", [-10, 9, -5, 3, -3, 4])
	p("9f3a19", [-5, 4, -3, 1, 2, 1.65, 1, 3.7, -1, 4.5])
	p("f19636", [-5, 4, -3, 1, 1, 1.5, -2, 2])
	p("ac4717", [1, -2.8, 4, -2.8, 5, -1, 3, -2])
	l(INK, [1, 5.6, 0, 7.6], .8)
	l(INK, [-1, 5, -2, 7.6], .8)
	box(INK, -14, 11, 28, 4.)
	box(KEY, -13, 11.7, 26, .77)
	box("853e26", -10, 14, 20, .44)
	p(_panel, [-10, 15, 10, 15, 6, 18, -6, 18])
	p("905727", [-9, 15, 9, 15, 8, 15.8, -8, 15.8])
	dot(INK, 0, 19, 1.72)
	dot(KEY, -.3, 18.45, .56)
	place(Vector2.ZERO)


func _fall() -> void:
	var t := 1. if _damage_time < 0. else clampf((_elapsed - _damage_time) * 1.25, 0., 1.)
	l(INK, [91, 0, 91 + 1.2 * sin(t * 20.), 13], 1.)
	var body := V(91 - 15 * t, 32 + 44 * minf(1., t * t * 9.))
	place(body, t * 1.7, V(.86, .86))
	l(INK, [-12, 11, -12, -5, -6, -12, 0, -14, 6, -12, 12, -5, 12, 11], 1.6)
	for x in [-6, 0, 6]:
		l(INK, [x, -10, x, 12], .9)
	box(_panel, -14, 10, 28, 5)
	place(Vector2.ZERO)
	if t < 1.:
		var rise := t * 57.
		var wing := sin(t * 34.) * 8.
		place(V(91 - 68 * t, 32 - rise))
		p(INK, [-7, 0, -3, -2, 1, -1, 8, 2, 1, 3, -3, 2])
		p(INK, [-3, 1, 3, wing * .63, 9, wing, 2, 3])
		place(Vector2.ZERO)


func _green_desk() -> void:
	_desk(0, 78, 36)
	match _index:
		PHONO:
			_radio()
			_desk(72, 72, 36)
			for i in 3:
				dot(INK, 8 + i * 10, 33, 4.7)
				dot(KEY, 8 + i * 10, 33, 1.2)
		OBSERVATORY:
			_scope()
		FAN:
			_fan(89)
			_books(69, 83, 4)
		TYPE:
			_armchair(73.)
			_books(29, 78, 3)
		_:
			_desk(70, 76, 38)
			_typewriter(90, 76)
			_photos()


func _aviary() -> void:
	match _index:
		VANITY:
			place(V(108, 0), 0., V(-1, 1))
			_mirror()
			place(Vector2.ZERO)
			_bottles(5, 67)
			_desk(0, 67, 39)
			_bags()
		SUITE:
			_palm(18, 74, .66)
			_palm(92, 80, .59)
			_sofa()
		GUITAR:
			_piano()
			_bottles(78, 72)
			_desk(71, 72, 37)
		RADIO:
			_desk(52, 79, 56)
			_palm(76, 70, 1.08)
			_books(19, 82, 4)
		_:
			_sewing_machine()
			_desk(70, 77, 38)
			_books(29, 83, 6)


func _radio() -> void:
	# Cathedral radio. Walnut case, a gold grille and two tuning dials.
	p(_panel, [75, 72, 75, 55, 79, 49, 89, 44, 99, 49, 103, 55, 103, 72])
	p(INK, [77, 70, 77, 56, 81, 51, 89, 47, 97, 51, 101, 56, 101, 70])
	dot(spill, 89, 57, 7.)
	for i in 5:
		box(_panel, 82.6 + i * 2.8, 49, 1.2, 15)
	for x in [81., 97.]:
		dot(KEY, x, 67, 1.5)
	box(_halo, 85, 66, 8, 2)
	box(INK, 73, 70, 32, 2)


func _piano() -> void:
	# Raised music stand, a folded score and a run of black keys.
	box(_panel, 0, 43, 37, 40)
	box(INK, 0, 41, 39, 3)
	box(_shade, 2, 46, 33, 13)
	p(_halo, [7, 52, 8, 38, 17, 39, 18, 52])
	p(BONE, [18, 52, 17, 39, 27, 37, 28, 51])
	for i in 3:
		box(_shade, 10, 42 + i * 2.6, 5, .6)
		box(_shade, 20, 41 + i * 2.6, 5, .6)
	box(INK, 4, 52, 28, 1.5)
	box(INK, 0, 60, 39, 4)
	box(_halo, 1, 57, 35, 4)
	for i in 13:
		if i % 7 not in [2, 6]:
			box(INK, 2 + i * 2.65, 57, 1.5, 2.6)
	box(INK, 3, 67, 30, 16)
	box(spill, 17, 79, 2, 5)


func _sewing_machine() -> void:
	box(INK, 73, 74, 31, 3)
	p(INK, [77, 67, 77, 59, 81, 57, 95, 57, 98, 59, 98, 74, 89, 74, 92, 65, 90, 62, 84, 62, 82, 67])
	box(_panel, 79, 67, 1, 6)
	box(KEY, 83, 54, 2, 3)
	box(spill, 82, 53, 4, 3)
	dot(_panel, 98, 63, 4.1)
	dot(KEY, 98, 63, 2.1)
	dot(INK, 98, 63, 1.2)
	p(spill, [73, 73, 83, 73, 78, 82, 70, 84])


func _set_dressing() -> void:
	if _motif == "lamp":
		_green_desk()
		return
	if _motif == "bird":
		_aviary()
		return
	match _set:
		SUITE:
			_desk(0, 78, 48)
			_books(32, 78, 3)
			_phone(77, 71)
			_desk(69, 71, 39)
		STUDY:
			_desk(0, 73, 45)
			_phone(33, 73)
			_files(76, 45)
		TYPE:
			_desk(0, 73, 59)
			_typewriter(35, 73)
			_books(89, 83, 9)
		MIRROR, VANITY:
			_mirror()
			_desk(70, 67, 38)
			_bottles(74, 67)
			if _set == VANITY:
				_stand()
			else:
				l(_panel, [4, 32, 28, 32], 1.5)
				p(_shade, [6, 32, 22, 32, 26, 58, 7, 59])
				p(_halo, [8, 32, 20, 32, 22, 56, 11, 56])
				l(spill, [11, 53, 22, 53], 1.1)
		PHONO, VINYL:
			_gramophone()
			_desk(73, 72, 35)
			_speaker()
			if _set == VINYL:
				for i in 3:
					var x := 8. + i * 9.
					dot(INK, x, 37, 5.)
					dot(KEY, x, 37, 1.4)
		TV, RADIO:
			_desk(65, 70, 43)
			if _set == TV:
				_cat(22, 75)
				_desk(0, 75, 34)
			else:
				_fan(15)
		PALMS, FERNS:
			if _set == FERNS:
				_desk(72, 81, 34)
				_armchair(44.)
			else:
				_palm(13, 71, 1.)
				_sofa()
		EASEL:
			l(INK, [2, 82, 18, 7, 37, 85], 2.5)
			l(_panel, [3, 52, 33, 52], 3.)
			box(_panel, 14, 12, 8, 3)
			if poster.is_finite():
				_print()
			_desk(78, 66, 30)
			_bottles(82, 66)
		OBSERVATORY:
			_scope()
			_books(14, 76, 6)
			_desk(0, 76, 36)
		BAR:
			_bottles(6, 42)
			box(_panel, 0, 42, 39, 2)
			_bottles(81, 30)
			box(_panel, 77, 30, 32, 2)
			_bottles(81, 56)
			box(_panel, 77, 56, 32, 2)
			_desk(0, 75, 108)
			_bottles(14, 75)
		LUGGAGE:
			_clock()
			_bags()
		GUITAR:
			_guitar()
			_speaker()
		PHOTOS:
			_photos()
			_desk(0, 75, 35)
			_bottles(4, 75)
		LIBRARY:
			_shelves()
			_armchair(47.)
			_books(3, 80, 3)
		FAN:
			_fan(17)
			_desk(66, 73, 42)
			_phone(77, 73)
		SALON:
			_sofa()
			_palm(14, 73, .68)
		OFFICE:
			_files(0, 17)
			_desk(64, 73, 44)
			_typewriter(85, 73)
		STAGE:
			_guitar(true)
			_desk(68, 70, 41)
			_bottles(80, 70)
		PARLOR:
			_clock()
			_sofa()
		TAILOR:
			place(V(106, 0), 0., V(-1, 1))
			_stand()
			place(Vector2.ZERO)
			_bags()


func _desk(x: float, y: float, w: float) -> void:
	var timber := Color("623123").lerp(_panel, .37)
	box(_panel, x + 3, y + 1, w - 6, 88. - y)
	g(timber, INK, [x, y, x + w, y, x + w, y + 3, x, y + 3])
	box(Color(_halo, .8), x, y, w, .66)
	box(DARK, x + 1, y + 2.75, w - 2, .83)
	box(_shade, x + 4, y + 4, w - 8, 4)
	box(Color(timber, .85), x + 5, y + 4.75, w - 10, 2.75)
	box(Color(_halo, .43), x + 5, y + 4, w - 10, .47)
	box(DARK, x + w * .5 - 4, y + 5, 8, 2)
	box(KEY, x + w * .5 - 3.5, y + 5, 7, .72)


func _files(x: float, y: float) -> void:
	box(_panel, x, y, 30, 85. - y)
	var layers := floori((84. - y) / 11.)
	for i in layers:
		var top := y + i * 11
		box(_shade, x + 1, top + 1, 26, 9)
		box(INK, x + 10, top + 4, 7, 3)
		box(spill, x + 10, top + 4, 7, .65)
		box(_panel, x + 1, top + 8, 26, 1)


func _books(x: float, y: float, count: int) -> void:
	for i in count:
		var b := x + 1.6 * sin(8.2 * i)
		var h := y - (i + 1) * 3.5
		var w := 12. + (i * 11) % 4
		box(_panel if i % 2 else INK, b, h, w, 3.5)
		box(spill if i % 2 else _shade, b + 1.4, h + .7, w - 1.4, 1.5)
		box(_halo, b, h, w, .46)


func _armchair(x: float) -> void:
	# Swept mahogany and dark silk, visible when the guest gets up.
	place(V(x, 88.))
	p(INK, [-12, 1, -25, -32, -19, -34, -9, -31, 7, -6, 18, -6, 21, 1])
	p(KEY, [-24, -32, -19, -34, -9, -31, -18, -32])
	g("762436", "250f29", [-22, -31, -15, -32, -10, -29, -1, -5, -9, -5])
	l("a34535", [-21, -29, -13, -8, -10, -7], .76)
	p(INK, [-12, -3, -17, -11, -13, -14, -7, -15, 13, -12, 17, -9, 15, -6, -6, -7, -5, 0])
	g("7d3143", "2b162c", [-15, -12, -8, -14, 14, -11, 16, -9, 7, -9, -11, -10])
	l(KEY, [-15, -12, -9, -14, 11, -12], .53)
	place(Vector2.ZERO)


func _shelves() -> void:
	box(INK, 77, 7, 31, 77)
	for row in 4:
		var y := row * 19 + 9
		box(_shade, 79, y, 28, 16)
		for i in 7:
			var h := 9. + posmod(i * 9 + row * 3, 7)
			var x := 80. + i * 3.65
			box(INK if i % 3 else _panel, x, y + 16 - h, 3., h)
			box(spill if i % 3 else KEY, x, y + 18 - h, 2.7, .82)
		box(spill, 77, y + 16, 31, .69)


func off_hook(value: bool) -> void:
	if _off_hook != value:
		_off_hook = value
		queue_redraw()


func _phone(x: float, y: float) -> void:
	place(V(x, y))
	p(INK, [-10, 0, -9, -4, -6, -7, -5, -10, 4, -10, 7, -6, 10, 0])
	p(_shade, [-9, -1, -8, -4, -5, -8, -3, -8, -5, -4, -6, -1])
	box(DARK, -10, -1, 20, 1)
	box(KEY, -5, -10, 9, .72)
	if not _off_hook:
		p(
			INK,
			[-11, -8, -10, -12, -5, -14, 5, -14, 10, -12, 11, -8, 6, -8, 5, -11, -5, -11, -6, -8]
		)
		p("9f5729", [-10, -11, -5, -14, 5, -14, 8, -12.5, 3, -13, -4, -13])
		l(_halo, [-5, -14, 4, -14], .48)
		box("b76e3b", -11, -8.6, 5, .5)
		box("b76e3b", 6, -8.6, 5, .5)
	dot(_shade, 0, -5, 4.)
	dot("d29040", 0, -5, 3.5)
	dot(INK, 0, -5, 1.84)
	dot(BONE, 0, -5, 1.2)
	for i in 10:
		var v := Vector2.from_angle(i * .54 + .92) * 2.68
		dot(DARK, v.x, v.y - 5, .51)
	l(INK, [9, -9, 12, -7, 12, -1, 15, -1], .85)
	place(Vector2.ZERO)


func _typewriter(x: float, y: float) -> void:
	place(V(x, y))
	box(_panel, -14, -14, 28, 4)
	box(INK, -10, -11, 20, 8)
	box(_halo, -8, -22, 15, 10)
	for i in 3:
		box(_shade, -6, -20 + i * 2, 7 + i, .72)
	p(INK, [-14, 0, -13, -6, -9, -10, 9, -10, 13, -6, 14, 0])
	for j in 2:
		for i in 7:
			box(_shade, -9 + 2.8 * i - j, -6 + j * 2.5, 2, 1.3)
	l(spill, [-6, -1, 5, -1], .8)
	place(Vector2.ZERO)


func _mirror() -> void:
	box(_panel, 74, 20, 33, 46)
	g(_halo, _shade, [77, 24, 104, 24, 104, 61, 77, 61], 0)
	p(Color(BONE, .51), [77, 42, 96, 24, 102, 24, 77, 53])
	p(Color(BONE, .26), [79, 56, 104, 31, 104, 36, 79, 62])
	for x in [75., 105.]:
		for i in 5:
			dot(spill, x, 25 + i * 8., 1.9)
			dot(BONE, x, 25 + i * 8., 1.3)
	for x in [81., 98.]:
		dot(BONE, x, 22., 1.3)


func _bottles(x: float, y: float) -> void:
	for i in 4:
		var b := x + i * 5.8
		var h := 10. + i * 9 % 7
		var c := _panel if i % 2 else INK
		box(c, b + 1.2, y - h, 2.4, 6)
		p(c, [b, y, b, y - h + 6, b + 2, y - h + 3, b + 4.6, y - h + 6, b + 4.6, y])
		box(spill, b + .5, y - h + 7, 3.4, 2.1)
		box(_halo, b + 1, y - h, 2.8, .8)


func _gramophone() -> void:
	p(
		INK,
		[
			102,
			66,
			99,
			63,
			94,
			62,
			88,
			60,
			81,
			59,
			74,
			60,
			78,
			49,
			85,
			42,
			87,
			50,
			91,
			56,
			96,
			60,
			102,
			61
		]
	)
	p(_shade, [74, 60, 74, 52, 80, 44, 85, 42, 85, 49, 81, 56])
	l(_halo, [74, 60, 74, 52, 80, 44, 85, 42], .95)
	l(INK, [100, 63, 103, 68, 97, 70, 92, 67], 2.)
	box(INK, 79, 68, 22, 4)
	box(spill, 80, 67, 17, .81)


func _speaker() -> void:
	box(INK, 2, 50, 26, 33)
	box(_panel, 4, 51, 21, 30)
	for y in [58., 73.]:
		dot(DARK, 14.5, y, 6.)
		dot(_shade, 14.5, y, 3.3)
		dot(INK, 14.5, y, 1.7)


func _stand() -> void:
	l(INK, [11, 81, 16, 76, 16, 16], 2.)
	l(INK, [16, 76, 23, 81], 2.)
	p(
		_panel,
		[
			4,
			34,
			8,
			23,
			13,
			22,
			14,
			17,
			19,
			17,
			20,
			22,
			26,
			25,
			29,
			34,
			23,
			34,
			21,
			46,
			27,
			61,
			7,
			61,
			12,
			46,
			10,
			34
		]
	)
	p(INK, [8, 35, 13, 26, 17, 33, 20, 26, 25, 35, 21, 46, 27, 58, 7, 58, 12, 46])
	box(spill, 11, 43, 11, 2)


func _palm(x: float, y: float, s: float) -> void:
	place(V(x, y), 0., V(s, s))
	p(INK, [-9, -10, 10, -10, 6, 6, -5, 6])
	box(_shade, -10, -12, 21, 4)
	for i in 7:
		place(V(x, y - 10. * s), lerpf(-1.04, 1.04, i / 6.), V(s, s))
		var h := 24. + sin(i * 4.31) * 7.
		p(INK, [0, 2, -2, -5, -4, -h * .55, -1, -h * .91, 4, -h, 2, -h * .76, 2, -h * .42])
		p(_shade, [-2, -h * .55, -1, -h * .91, 4, -h, -1, -h * .62])
	place(Vector2.ZERO)


func _sofa() -> void:
	p(_panel, [40, 87, 40, 75, 44, 70, 77, 71, 79, 65, 87, 62, 102, 62, 103, 83])
	p(INK, [42, 87, 46, 78, 75, 78, 83, 71, 94, 71, 96, 87])
	l(_shade, [53, 76, 77, 76, 84, 69], .7)


func _cat(x: float, y: float) -> void:
	place(V(x, y))
	p(
		INK,
		[
			-8,
			0,
			-9,
			-7,
			-5,
			-13,
			-3,
			-17,
			-5,
			-20,
			-6,
			-27,
			-1,
			-24,
			4,
			-24,
			8,
			-27,
			8,
			-20,
			5,
			-17,
			4,
			-11,
			6,
			0
		]
	)
	l(INK, [-5, -3, -11, -3, -15, -6, -15, -11, -11, -12], 2.)
	place(Vector2.ZERO)


func _scope() -> void:
	l(INK, [74, 82, 89, 49, 102, 82], 2.)
	l(INK, [89, 49, 89, 79], 1.5)
	p(INK, [74, 54, 79, 54, 78, 51, 85, 49, 86, 50, 105, 43, 101, 32, 81, 43, 82, 45, 73, 50])
	l(_halo, [101, 33, 105, 42], 1.2)
	l(spill, [97, 36, 100, 44], .82)
	dot(_shade, 89, 49, 2.4)


func _clock() -> void:
	box(INK, 4, 18, 25, 62)
	p(_panel, [1, 18, 16, 7, 32, 18])
	dot(_shade, 16, 31, 10.)
	dot(_halo, 16, 31, 8.4)
	l(INK, [11, 26, 16, 31, 16, 23], 1.4)
	box(_shade, 8, 44, 16, 31)
	box(INK, 15, 44, 2, 23)
	dot(KEY, 16, 65, 4.4)


func _bags() -> void:
	box(_panel, 69, 69, 34, 14)
	box(INK, 73, 56, 27, 13)
	l(INK, [81, 57, 81, 52, 91, 52, 91, 57], 1.8)
	for x in [76., 95.]:
		box(_shade, x, 56, 2, 12)
		box(INK, x - 3, 69, 2, 14)
		box(KEY, x, 64, 2, 1.7)


func _guitar(left: bool = false) -> void:
	place(V(17 if left else 83, 73), .22)
	dot(INK, -.5, 1., 9.)
	dot(INK, 0., -10., 6.5)
	box(INK, -2, -40, 4, 30)
	box(_panel, -3, -43, 6, 7)
	dot(_shade, 0., -5., 4.5)
	dot(DARK, 0., -5., 3.)
	box(spill, -3, 2, 6, 1.2)
	place(Vector2.ZERO)


func _photos() -> void:
	l(INK, [0, 12, 35, 16, 76, 13], .84)
	for i in 4:
		place(V(9 + 15 * i, 14 + 2. * sin(i * .8)), .18 * sin(i * 2.3))
		box(_halo, -6, 0, 12, 15)
		box(_panel, -5, 1, 10, 11)
		p(_shade, [-5, 11, -1, 6, 1, 8, 3, 3, 5, 11])
		box(INK, -1, -2, 2, 4)
	place(Vector2.ZERO)


func _fan(x: float) -> void:
	var y := 49.
	box(INK, x - 1., y, 3, 28)
	box(_panel, x - 12, 77, 25, 4)
	dot(INK, x, y, 14.)
	dot(spill, x, y, 12.8)
	for i in 5:
		place(V(x, y), i * TAU / 5.)
		p(_panel, [0, 0, -3, -7, 0, -11, 4, -11, 3, -5])
		l(INK, [0, 0, 0, -13], .58)
	place(Vector2.ZERO)
	dot(INK, x, y, 3.)
