extends "res://src/batch/plane.gd"
## A 108 by 88 hotel interior, in local opening coordinates. Only damage
## and handset changes refresh the triangulated art. The room shader traces the shell and lights
## it, while the cached illustration travels on a single mid-room plane.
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
# UV.y 0–1 belongs to glow sprites. Higher tags identify articulated ink.
enum Motion { REST, BIRD = 2, PRINT, STEM, TAIL, HANDSET, DIAL }
const Phone := preload("res://missions/new_york/desk_phone.gd")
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
const INK := Color("130b19")
const DARK := Color("090a15")
const BONE := Color("fff3be")
const KEY := Color("f5b657")
const PARALLAX := Vector2(4., 2.5)
const PLACE := Vector2(91, 32)
const BANK_SCALE := Vector2(.58, .53)
const DROP_RADIUS := 3.8
const ORB_RADIUS := 10.
const MIRROR_RADIUS := 4.5
var fixture := Vector2.ZERO
var poster := Vector2.INF
var cage := Vector2.INF
var spill := Color.WHITE
var offset: Vector2:
	get:
		return position
var _index := 0
var _motif := ""
var _set := STUDY
var _kind := BANK
var _housing: Array = []
var _diffuser: Array = []
var _shade := INK
var _halo := BONE
var _panel := INK
var _broken := false
var phone: Phone
var _off_hook := false
var _rattle := 0.
var _bell_light := 0.
var _nail := Vector2.INF
var _fallen := false
var _light := ShaderMaterial.new()
var _clue_ink := false
var _hinge := Motion.REST
var _old := Vector4(-1., 0., 0., 0.)
var _step := -1
var _damage_time := -1.
var _print_time := -1.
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
	_light.set_shader_parameter("dado", 58. if _set == SUITE else 62.)
	_light.set_shader_parameter("wallpaper", float(_index % 3))
	material = _light
	reset()


func reset() -> void:
	phone = null
	_bell_light = 0.
	_light.set_shader_parameter("ringing", Vector3.ZERO)
	if _motif not in ["lamp", "bird"] and _set in [SUITE, STUDY, FAN]:
		phone = Phone.new()
		phone.at = V(33., 73.) if _set == STUDY else V(77., 71. if _set == SUITE else 73.)
		_light.set_shader_parameter("handset_pose", Phone.packed(phone.handle))
		_light.set_shader_parameter("dial_pose", Phone.packed(phone.wheel))
	_off_hook = false
	_rattle = 0.
	_broken = false
	_nail = Vector2.INF
	_fallen = false
	_step = -1
	_damage_time = -1.
	_print_time = -1.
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
	_light.set_shader_parameter("night_light", cage if _motif == "bird" else fixture)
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
	# Use the same outline to paint and hit the lamp. A shot through
	# the pool of light around the shade should only crack the glass.
	_housing = []
	_diffuser = []
	match kind:
		BANK:
			_housing = [3, 62, 3, 55, 7, 51, 11, 50, 26, 50, 30, 51, 33, 55, 33, 62]
		STANDARD:
			_housing = [x - 9, y - 3, x - 3, y - 7, x + 1, y - 4, x + 10, y - 2, x - 2, y + 6]
			_diffuser = [x - 2, y + 5, x + 9, y - 2, x + 9, y + 1, x, y + 7]
		SHADE:
			_housing = [x - 8, y - 10, x + 8, y - 10, x + 14, y + 10, x - 14, y + 10]
		DROP:
			_housing = [x - 12, y + 1, x - 6, y - 5, x + 6, y - 5, x + 12, y + 1]
			_diffuser = [x - 13, y, x + 13, y, x + 8, y + 3, x - 7, y + 3]
		SCREEN:
			_housing = [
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
			]
		SCONCE:
			_housing = [x - 9, y - 13, x + 9, y - 13, x + 5, y + 10, x, y + 16, x - 5, y + 10]


func hits_lamp(point: Vector2) -> bool:
	var local := point - fixture
	match _kind:
		BANK:
			point = fixture + local / BANK_SCALE
		ORB:
			return local.length_squared() <= ORB_RADIUS * ORB_RADIUS
		DRESSING:
			return local.length_squared() <= MIRROR_RADIUS * MIRROR_RADIUS
		DROP:
			if local.distance_squared_to(V(0, 2)) <= DROP_RADIUS * DROP_RADIUS:
				return true
	if Geometry2D.is_point_in_polygon(point, pts(_housing)):
		return true
	return not _diffuser.is_empty() and Geometry2D.is_point_in_polygon(point, pts(_diffuser))


func break_poster() -> void:
	if not poster.is_finite():
		return
	_nail = poster
	_print_time = _elapsed
	poster = Vector2.INF
	queue_redraw()


func break_cage() -> void:
	if not cage.is_finite():
		return
	_fallen = true
	_light.set_shader_parameter("night_light", fixture)
	_damage_time = _elapsed
	cage = Vector2.INF
	queue_redraw()


func reflect_flame(point: Vector2, profile: Vector4) -> void:
	_light.set_shader_parameter("flame", point)
	_light.set_shader_parameter("profile", profile)


func present(
	t: float, power: bool, lamp: bool, flash: float, sweep: float, flare: float, intensity := 1.
) -> void:
	_elapsed = t
	if phone:
		phone.present(t, _rattle, _off_hook, _light)
	if _broken != (not lamp):
		_broken = not lamp
		queue_redraw()
	var level := float(power and lamp) * intensity
	var state := Vector4(level, flash, sweep, flare)
	if state != _old:
		_light.set_shader_parameter("state", state)
		_old = state
	# While a prop is dropping, resample the fall at camera cadence. A
	# second hit can start a different animation but never rewinds this one.
	if _damage_time >= 0. or _print_time >= 0.:
		if t - _damage_time > .82:
			_damage_time = -1.
		if t - _print_time > .74:
			_print_time = -1.
		queue_redraw()
	var beat := floori(t * 14.)
	if beat != _step:
		_step = beat
		var flicker := .026 * sin(1.8 * t + float(_index))
		var roll := -1.
		if _kind == SCREEN:
			roll = 44. + fposmod(t * 22., 25.)
			flicker = .19 * sin(t * 12.3) + .097 * sin(34. * t)
		# Clocked secondary action. A short bird nod interrupts the
		# breeze every few seconds. Vertices stay in the cached batches.
		var breeze := sin(t * 1.92 + _index) * .74 + sin(t * 3.35 + _index * .3) * .26
		var beat_at := fposmod(t + .84 * _index, 3.72)
		var nod := smoothstep(.1, .39, beat_at) * (1. - smoothstep(.52, .79, beat_at))
		_light.set_shader_parameter(
			"phase", Vector4(flicker, roll, breeze, .32 * nod - .08 * breeze)
		)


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


func depth(view: Vector2, anchor: Vector2, prop: Vector4 = Vector4.ZERO) -> void:
	# Move the whole render item, including locally scaled/rotated pieces.
	# The shell quad overscans the opening, and its rays start on the glass.
	position = view * PARALLAX
	_light.set_shader_parameter("view", Vector4(view.x, view.y, anchor.x, anchor.y))
	_light.set_shader_parameter("accessory", prop)


func _flush() -> void:
	if (not _clue_ink and _hinge == Motion.REST) or _tri.is_empty():
		super()
		return
	# UV.x 0–1 is ordinary furniture or a halo, 2 is the virtual room and
	# 3 is reserved for clue shapes that must survive the wide view.
	var tag := PackedVector2Array()
	tag.resize(_xy.size())
	tag.fill(V(3. if _clue_ink else 0., _hinge))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tri, _xy, _tints, tag)
	_xy = PackedVector2Array()
	_tints = PackedColorArray()
	_tri = PackedInt32Array()


# Motion tags are packed with the geometry and interpreted in the
# vertex shader. No separate canvas item per leaf, print or bird.
func _hinge_at(tag: Motion) -> void:
	_flush()
	_hinge = tag


func _paint_plane() -> void:
	var tag := PackedVector2Array()
	tag.resize(4)
	tag.fill(V(2., 0.))
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(),
		PackedInt32Array([0, 1, 2, 0, 2, 3]),
		pts([-11, -9, 119, -9, 119, 97, -11, 97]),
		PackedColorArray([Color.WHITE]),
		tag
	)
	if poster.is_finite() and _set != EASEL:
		_print()
	elif _nail.is_finite():
		_scraps()
	_set_dressing()
	_flush()
	_clue_ink = _kind == BANK
	_fixture()
	_flush()
	_clue_ink = false
	if _kind == BANK:
		_ledger()
	if cage.is_finite() or _fallen:
		_flush()
		_clue_ink = true
		if _fallen:
			_fall()
		else:
			_bird()
		_flush()
		_clue_ink = false


func _print(angle := 0., drop := Vector2.ZERO) -> void:
	place(poster if poster.is_finite() else _nail + drop, angle)
	box(Color(_shade, .66), -8, -11, 23, 31)
	box(_panel, -12, -15, 23, 30)
	box(_halo, -11, -14, 21, 28)
	var dusk := Color("9f3761") if _index % 2 else Color("3c436d")
	g(dusk, _shade, [-9, -12, 8, -12, 8, 12, -9, 12])
	# Silhouettes from the hotel's travel poster series.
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
	# The nail pulls out. The frame tips, tumbles down one side of the
	# wall, then bounces once at the skirting board.
	var t := 1. if _print_time < 0. else clampf((_elapsed - _print_time) / .72, 0., 1.)
	var side := 1. if _nail.x < 54. else -1.
	var fall := minf(1., t * t * 2.45)
	var bounce := 3.4 * maxf(0., sin((t - .64) * PI / .36)) if t > .64 else 0.
	var drop := V(side * 6. * t, (78. - _nail.y) * fall - bounce)
	_print(side * (1.35 * smoothstep(0., .74, t) + bounce * .068), drop)


func _fixture() -> void:
	var x := fixture.x
	var y := fixture.y
	if not _broken:
		glow(fixture, 32., Color(KEY if _kind == BANK else _halo, .8), 1.05)
	match _kind:
		BANK:
			_bank()
			place(Vector2.ZERO)
		STANDARD:
			var sign_x := 1. if x < 54. else -1.
			var base := x - 9. * sign_x
			l(INK, [base, 73, base - 4. * sign_x, y - 7, x - 4. * sign_x, y - 4], 2.5)
			dot(_panel, base - 4. * sign_x, y - 7, 2.6)
			dot(_panel, x - 3. * sign_x, y - 4, 3.)
			p(INK, [base - 6, 73, base - 2, 70, base + 3, 70, base + 7, 73])
			p(_panel, _housing)
			if not _broken:
				dot(BONE, x, y + 1, 3.)
				p(_halo, _diffuser)
		SHADE:
			box(_panel, x - 1.4, y, 2.8, 82. - y)
			box(KEY, x - .9, y, 1., 80. - y)
			box(_panel, x - 9, 81, 18, 2.)
			dot(_panel, x, y + 14., 3.)
			if not _broken:
				p(_panel, _housing)
				g(spill, _halo, [x - 7, y - 9, x + 7, y - 9, x + 12, y + 8, x - 12, y + 8])
				p(BONE, [x - 3, y - 8, x + 3, y - 8, x + 6, y + 8, x - 5, y + 8])
				# Silk pleating and tassels around the floor lamp.
				for i in range(-4, 5):
					l("8b302c5e", [x + 1.42 * i, y - 8.8, x + 2.59 * i, y + 8], .4)
					var bx := x + 2.53 * i
					p("be6037", [bx - 1., y + 9., bx + 1., y + 9., bx, y + 11.4])
					dot(_halo, bx, y + 11.55, .54)
				box(_panel, x - 10, y + 9, 20, 1)
				box("e7ab60", x - 8, y - 10, 16, .47)
				l(KEY, [x - 12, y + 8, x + 12, y + 8], .61)
				l(_panel, [x + 6, y + 9, x + 6, y + 18], .62)
				dot(KEY, x + 6, y + 18, 1.2)
		DROP:
			box(INK, x - .8, 0, 1.6, y - 4.)
			box(_panel, x - 3, y - 8., 6, 6)
			p(INK, _housing)
			if not _broken:
				dot(BONE, x, y + 2, DROP_RADIUS)
				p(_halo, _diffuser)
				l(KEY, [x - 11, y - 1, x + 11, y - 1], .84)
		ORB:
			box(_panel, x - .8, 0, 1.6, y - 5.)
			p(INK, [x - 6, y - 8, x, y - 13, x + 6, y - 8])
			if not _broken:
				dot(_shade, x, y, ORB_RADIUS)
				dot(_halo, x, y, 9.2)
				dot(BONE, x - 1., y + 1., 7.1)
				# Two brass bands on the opaline pendant.
				for d in [-1., 1.]:
					l(
						"ac5b35",
						[
							x + d * 3.,
							y - 8.,
							x + d * 5.,
							y - 3.,
							x + d * 5.,
							y + 3.,
							x + d * 2.,
							y + 8.
						],
						.56
					)
				box(INK, x - 9.83, y + 2., 19.66, 1.2)
				box("ce8243", x - 9.31, y + 2.15, 18.62, .47)
				dot("fff8e1", x - 3., y - 4., 1.55)
				box(INK, x - 4, y - 9, 8, 1.6)
				box(INK, x - 3, y + 8, 6, 1.6)
				dot(KEY, x, y + 10., 1.4)
		SCREEN:
			l(INK, [x - 12, y - 21, x, y - 10, x + 8, y - 25], 1.2)
			box(INK, x - 18, y - 12, 37, 26)
			box(_shade, x - 17, y - 11, 34, 22)
			box(DARK, x - 16, y - 10, 25, 20)
			if not _broken:
				g(_halo, spill, _housing, 0)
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
				dot(BONE, x, y, MIRROR_RADIUS)
		SCONCE:
			p(INK, _housing)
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
	# A brass pedestal holds the green shade over the open book.
	p(INK, [6, 78, 8, 75, 14, 74, 16, 72, 20, 72, 22, 74, 28, 75, 30, 78])
	box("b47331", 10, 75, 16, .9)
	box(KEY, 12, 75, 8, .36)
	box(INK, 16, 59, 4, 15)
	box("ab5720", 16.6, 60, 2, 13)
	box(_halo, 17, 60, .67, 13)
	dot(INK, 18, 71, 2.4)
	dot(KEY, 17.4, 70.4, .82)
	# Keep a jewel of green centred on the same interactive point.
	place(fixture * (Vector2.ONE - BANK_SCALE), 0., BANK_SCALE)
	l(INK, [5, 58, 5, 64, 11, 67, 18, 68, 25, 67, 31, 64, 31, 58], 1.7)
	l(KEY, [5.35, 59, 5.35, 63.7, 11, 66.6, 18, 67.6, 25, 66.6, 30.65, 63.7, 30.65, 59], .58)
	if _broken:
		p(Color("008558"), [6, 56, 13, 58, 9, 62, 5, 61])
		return
	glow(fixture, 22., "ffd66270", .69)
	# A blown-glass bevel, a broad reflection and two thin glints.
	p(INK, _housing)
	g("007044", "00fa7b", [4, 61, 4, 55, 8, 52, 11, 51, 26, 51, 29, 52, 32, 55, 32, 61])
	p("00a649", [4, 56, 8, 52, 13, 51, 27, 51, 31, 54, 19, 53, 9, 54])
	p("05eb64", [4, 57, 8, 53, 13, 52, 23, 52, 11, 54, 6, 58])
	p("84ffc4", [6, 55, 10, 52, 19, 52, 11, 53, 8, 55])
	p("007b4a", [28, 52, 32, 55, 32, 61, 30, 61, 31, 57])
	p("b9ffe2", [21, 54, 23, 53, 26, 53, 24, 54])
	p("d7f9cb", [7, 55, 10, 52, 17, 52, 11, 53, 9, 55])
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
	_hinge_at(Motion.BIRD)
	p(INK, [-10, 9, -6, 4, -5, 1, -2, 0, 1, -2.8, 4, -2.8, 5, -1, 8, 0, 5, .8, 4, 4, 1, 6, -4, 5])
	p("472025", [-10, 9, -5, 3, -3, 4])
	p("9f3a19", [-5, 4, -3, 1, 2, 1.65, 1, 3.7, -1, 4.5])
	p("f19636", [-5, 4, -3, 1, 1, 1.5, -2, 2])
	p("ac4717", [1, -2.8, 4, -2.8, 5, -1, 3, -2])
	dot("ffbe50", 3.1, -1.4, .39)
	p("f2b549", [5, -.94, 8, 0, 5, .42])
	_hinge_at(Motion.REST)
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
			_desk(74, 81, 34)
			_decanter(85., 81.)
		_:
			_desk(70, 76, 38)
			_pages(78., 73.)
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
			_palm(24, 80, 1.)
			_palm(83, 79, .62)
			_sofa()
		GUITAR:
			_piano()
			_bottles(78, 72)
			_decanter(86., 72.)
			_desk(71, 72, 37)
		RADIO:
			_desk(57, 79, 51)
			_bouquet(77., 79., 1.09)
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
			_screen()
			_desk(0, 78, 48)
			_books(32, 78, 3)
			_correspondence()
			_phone()
			_desk(69, 71, 39)
		STUDY:
			_desk(0, 73, 45)
			_phone()
			_files(76, 45)
			_pages(92, 42)
			_books(29, 84, 3)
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
				_bouquet(21., 83., .96)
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
			_pages(40., 81.)
		FAN:
			_fan(17)
			_desk(66, 73, 42)
			_phone()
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
	var spine := [Color("663042"), INK, Color("1f2342"), Color("3c1c28"), Color("493e48")]
	box(INK, 77, 7, 31, 77)
	for row in 4:
		var y := row * 19 + 9
		box(_shade, 79, y, 28, 16)
		for i in 7:
			var h := 9. + posmod(i * 9 + row * 3, 7)
			var x := 80. + i * 3.65
			var spine_color: Color = spine[(i + 3 * row) % 5]
			var lean := 1.2 if i == 1 and row % 2 == 0 else 0.
			p(
				spine_color,
				[x, y + 16, x + lean, y + 16 - h, x + 3. + lean, y + 16 - h, x + 3., y + 16]
			)
			box(spill if i % 3 else KEY, x + lean, y + 18 - h, 2.7, .56)
			box("b47547", x, y + 14., 2.7, .48)
			if i % 2 == 0:
				box("c08c4c", x + 1., y + 20. - h, .6, 1.6)
		box(spill, 77, y + 16, 31, .69)


func handset(lifted: bool, elapsed: float, powered: bool) -> void:
	if _off_hook != lifted:
		_off_hook = lifted
		queue_redraw()
	# Two alternating bells rock the receiver in its cradle. Let the last
	# vibration settle before the guest picks it up. Use the room clock.
	var t := elapsed - .125
	var pulse := 0.
	if not lifted and t >= 0. and t < 1.58:
		pulse = smoothstep(0., .12, t) * (1. - smoothstep(1.28, 1.58, t))
	_rattle = pulse * sin(t * TAU * 7.8125)
	# The line relay stays on through the walk to the telephone. A hot
	# filament averages the rapid clapper strokes into two soft swells,
	# then holds a smaller pool on the desk until the handset comes up.
	# Calls that never connect time out even if the guest takes cover.
	var heat := 0.
	if powered and not lifted and t >= 0. and t < 4.36:
		var pilot := smoothstep(0., .18, t) * (1. - smoothstep(3.65, 4.36, t))
		var swell := .5 - .5 * cos(t * TAU / .74)
		heat = pilot * (.42 + pulse * (.26 + .32 * swell))
	if phone and heat != _bell_light:
		_bell_light = heat
		_light.set_shader_parameter("ringing", Vector3(phone.at.x, phone.at.y, heat))


func strike_phone(point: Vector2) -> bool:
	if not phone:
		return false
	var whole := not is_finite(phone.chipped)
	if not phone.hit(self, point, _off_hook, _elapsed):
		return false
	if whole and is_finite(phone.chipped):
		queue_redraw()
	return true


# A lacquered folding screen with the Marlowe's stepped skyline and rays.
# Mounted behind the desk. Its warm inlay picks up Grey's match in the dark.
func _screen() -> void:
	place(V(18., 21.))
	var brass := Color("c88149")
	var gilt := Color("ffe49c")
	p(Color(INK, .51), [-12, -3, 9, 1, 13, -2, 20, 1, 20, 49, -10, 54])
	for i in 3:
		var x := -13. + i * 10.
		var y := -6. if i == 1 else -3.
		box(INK, x, y, 10., 56.)
		box(brass, x + .65, y + .77, 8.75, 55.)
		box("311b2a", x + 1., y + 1.3, 8.1, 53.)
		box("896043", x + 1., y + 1.3, 6.7, .75)
		box("b47645", x + 2., y + 2.4, 2., .5)
		box("331126", x + 1.5, y + 29., 7., 1.1)
		for j in 2:
			box(KEY, x + 9.54, y + 10. + j * 15, 1., 1.82)
	# Outward light rays share one vanishing point.
	for i in 7:
		var x := -11. + i * 4.3
		var y := -4. if i == 3 else -.6
		p("815343", [2., 23., x, y, x + 1.6, y])
	dot(brass, 2., 19., 6.8)
	dot(gilt, 2., 19., 5.7)
	for j in 4:
		box("b67231", -3., 19. + 1.5 * j, 10, .64)
	p(
		"19132b",
		[
			-12,
			23,
			-8,
			23,
			-8,
			21,
			-6,
			21,
			-6,
			17,
			-4,
			17,
			-4,
			19,
			-2,
			19,
			-2,
			15,
			0,
			15,
			0,
			13,
			1,
			13,
			2,
			7,
			3,
			13,
			4,
			13,
			4,
			15,
			5,
			15,
			5,
			21,
			7,
			21,
			7,
			17,
			9,
			17,
			9,
			19,
			11,
			19,
			11,
			14,
			12,
			14,
			12,
			21,
			15,
			21,
			15,
			18,
			16,
			18,
			16,
			26,
			-12,
			26
		]
	)
	l(brass, [-.8, 15, .5, 15, .5, 13, 1.1, 13, 2, 7], .54)
	for j in 5:
		var h := 15.45 + j * 1.89
		box("e3a55a", 1.2, h, .53, 1.04)
		if j != 2:
			box("c07745", 2.68, h, .53, 1.04)
		if j > 1:
			box("c07745", -5.46, h, 1., .68)
			box("c07745", 7.61, h - .31, 1., .68)
	dot("fee88a", 2., 7., .57)
	for x in [-3., 6.9]:
		box("1d1229", x, -.9, .6, 28.)
		box(brass, x + .58, -.9, .41, 28.)
	box(brass, -12, 25, 28., .62)
	place(Vector2.ZERO)


func _correspondence() -> void:
	# A black enamel pen sits in the inkstand with a bent brass nib.
	place(V(38, 67))
	box(INK, -4, -4, 8, 4)
	p("544552", [-3, -3, -.5, -4, 2, -4, 1, -1, -3, -1])
	box("cc8c4c", -4, -4, 8, .87)
	l(INK, [0, -4, -3, -16], 1.47)
	l("c89d67", [.1, -5, -2.3, -14], .4)
	l(BONE, [-3.63, -15.8, -2.52, -15.95], .7)
	place(V(92, 66))
	# A clutch of telegrams in the rack beside the rotary set.
	p("8a4828", [-4, 6, -3, -7, 10, -7, 12, 5])
	p("dea355", [-3, 2, -2, -11, 9, -10, 8, 3])
	p("f5ce89", [-5, -7, 7, -10, 8, 1, -4, 3])
	p("bc6e43", [-5, -7, 7, -10, 2, -3])
	p("ffebb8", [-5, -7, 7, -10, 2, -4])
	p("522431", [-6, 4, -5, -3, 12, -5, 14, 5])
	l(KEY, [-5, -2, 11, -4], .61)
	place(Vector2.ZERO)


# A vase of lilies. The foliage responds to the draught at the window.
func _bouquet(x: float, y: float, size: float) -> void:
	place(V(x, y), 0., V(size, size))
	g(
		"633135",
		"201431",
		[-5, 0, -9, -9, -6, -14, -3, -16, -5, -20, 5, -20, 3, -16, 6, -14, 9, -9, 5, 0]
	)
	p("df7f3e", [-4, -19, 4, -19, 3, -18, -4, -18])
	l(KEY, [-6, -12, -3, -15, 2, -15], .72)
	p("af5751", [-6, -10, -3, -12, -3, -5, -5, -4])
	box(KEY, -6, -3, 12, .75)
	_hinge_at(Motion.STEM)
	for tip: Vector2 in [V(-14, -31), V(-6, -40), V(-2, -29), V(5, -36), V(16, -29)]:
		var a := tip.x
		var b := tip.y
		l(INK, [0, -20, a * .56, b + 4., a, b], .92)
		p(INK, [0, -19, a, b + 8., a + 4, b + 10.])
		p(
			"8b2244",
			[
				a,
				b + 3.,
				a - 4,
				b - 2.,
				a - 2,
				b + .1,
				a - 1,
				b - 5.,
				a + 1,
				b - 2.,
				a + 5,
				b - 4.,
				a + 4,
				b - .5
			]
		)
		p("fa7150", [a, b + 3., a - 4, b - 2., a + 1, b + .1, a + 5, b - 4., a + 4, b - .5])
		p("ffcb79", [a - 4, b - 2., a + 1, b + .1, a + 5, b - 4., a + 1, b + 1.])
	_hinge_at(Motion.REST)
	place(Vector2.ZERO)


func _decanter(x: float, y: float) -> void:
	place(V(x, y))
	# Cut glass facets pick up amber from the base of the lamp.
	g("a45c37", "331d31", [-7, 0, -8, -12, -4, -16, -3, -21, 3, -21, 4, -16, 8, -12, 7, 0])
	p("eca355", [-7, -11, 6, -11., 4, -2, -6, -2])
	p("9b4135", [-5, -10, 5, -10, 4, -3, -4, -3])
	p(KEY, [-4, -25, -2, -26, 2, -26, 4, -25, 2, -21, -2, -21])
	p("fff0cc", [-4, -25, 2, -26, -1, -24, -2, -21])
	l(BONE, [-6, -6, -6, -12, -3, -15, -2, -20], .9)
	l(KEY, [-7, -1, 6, -1, 7, -2], .48)
	for j in 3:
		var s := -4. + j * 3.8
		l("f8ae6266", [s, -10, s - 1.8, -7, s, -4, s + 1.8, -7, s, -10], .46)
	place(Vector2.ZERO)


func _pages(x: float, y: float) -> void:
	# A torn review and a folded matinee programme.
	place(V(x, y), -.035)
	g("d4a263", "654035", [-15, -2, 5, -4, 12, -1, 8, 3, 4, 5, -17, 5])
	p("2e1b29", [-10, -1, 9, -2, 3, 1, -12, 3])
	p("ffe3a9", [-8, -1, 4, -2, 1, .2, -10, 1])
	place(Vector2.ZERO)


func _phone() -> void:
	place(phone.at)
	# The phone must keep its silhouette when incidental dressing recedes
	# at 1x. Use the same material tag in all rooms, including the study.
	_clue_ink = true
	# The foot and the two cradle prongs stay behind the movable pieces.
	p(INK, Phone.FOOT)
	p(_shade, [-9, -1, -8, -4, -5, -8, -3, -8, -5, -4, -6, -1])
	box(DARK, -10, -1, 20, 1)
	for side in [-1., 1.]:
		box(INK, side * 4.6 - .76, -12, 1.52, 3.)
		box(KEY, side * 4.6 - .76, -12, 1.52, .68)
	box(KEY, -5, -10, 9, .72)
	if is_finite(phone.chipped):
		dot(DARK, 0., -5., 3.94)
		p("b57846", [-3, -2, -1, -6, 0, -6, 3, -9, 1, -5, -.67, -4])
		p(_halo, [-.41, -6, 2, -7, .55, -5, .8, -3])
		for x in [-3., 1., 4.]:
			p(KEY, [x, -.65, x + 1., -1.76, x + 1.2, -.72])
	if not _off_hook:
		_hinge_at(Motion.HANDSET)
		Phone.paint(self, Color("d19545"), Color("ffecae"))
		_hinge_at(Motion.REST)
	_hinge_at(Motion.DIAL)
	dot(_shade, 0, 0, 4.)
	dot("d29040", 0, 0, 3.5)
	dot(INK, 0, 0, 1.84)
	dot(BONE, 0, 0, 1.2)
	for i in 10:
		var v := Vector2.from_angle(i * .54 + .92) * 2.68
		dot(DARK, v.x, v.y, .51)
	_hinge_at(Motion.REST)
	# A recessed amber jewel in the foot, separate from the removable dial.
	box(DARK, -7.97, -4.85, 3.8, 3.4)
	box("bd6e3f", -7.56, -4.42, 2.96, 2.5)
	box("673031", -7.1, -4.05, 2.05, 1.84)
	l(INK, [9, -9, 12, -7, 12, -1, 15, -1], .85)
	place(Vector2.ZERO)
	_clue_ink = false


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
	p("513440", [-5, -20, -6, -27, -1, -24, -4, -24])
	p("3e2544", [2, -15, 5, -20, 5, -17, 4, -11, 6, 0, 3, 0])
	_hinge_at(Motion.TAIL)
	l(INK, [-5, -3, -11, -3, -15, -6, -15, -11, -11, -12], 2.)
	_hinge_at(Motion.REST)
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
	_hinge_at(Motion.PRINT)
	for i in 4:
		place(V(9 + 15 * i, 14 + 2. * sin(i * .8)), .18 * sin(i * 2.3))
		box(_halo, -6, 0, 12, 15)
		box(_panel, -5, 1, 10, 11)
		p(_shade, [-5, 11, -1, 6, 1, 8, 3, 3, 5, 11])
		box(INK, -1, -2, 2, 4)
	_hinge_at(Motion.REST)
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
