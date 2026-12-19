extends "res://src/ink.gd"
## The moving pane, half-closed Venetian blinds and reflected light sit in
## front of the tenant. Cracks stay attached to the sash when it moves.
const Fracture = preload("res://missions/new_york/fracture.gd")
const LIFT := 72.
const CORD_X := 91.
const CLEAT := 69.
var index := 0
var cord_cut := false
var blind_lift := 0.
var high_blinds := false
var illuminance := 1.
var flame := Vector2.ZERO
var marks: Array[Vector2] = []
var _damage: Array[Fracture] = []
var _released := 0.
var _sever_y := 0.
var _age := 0.
var _origin := Vector2.ZERO
var _rise := 0.
var _lit := false
var _glint := 0.
var _flare := 0.
var _rain := ShaderMaterial.new()


func _init() -> void:
	var pane := Polygon2D.new()
	pane.polygon = pts([2, 1, 106, 1, 106, 85, 2, 85])
	_rain.shader = preload("res://missions/new_york/window_rain.gdshader")
	pane.material = _rain
	pane.show_behind_parent = true
	add_child(pane)


func cut_cord(point: Vector2, now: float) -> bool:
	if cord_cut or index not in [2, 20]:
		return false
	if absf(point.x - CORD_X) > 5. or point.y < 5. or point.y > CLEAT:
		return false
	cord_cut = true
	_released = now
	_sever_y = point.y
	# Cord and cleat hang outside the glass, like the hanging trestle lamp.
	queue_redraw()
	return true


func paint_window(
	opening: float, lit: bool, sweep: float, flash: float, flare: float, now: float
) -> void:
	if cord_cut and _age < .92:
		_age = now - _released
		blind_lift = smoothstep(.03, .62, _age)
		queue_redraw()
	var sh := snappedf(maxf(sweep * .45, flash), .04)
	var rise := snappedf(opening * LIFT, .12)
	var value := snappedf(flare, .05)
	_rain.set_shader_parameter("clock", now)
	_rain.set_shader_parameter("lift", rise)
	_rain.set_shader_parameter("lamplight", illuminance if lit else 0.)
	_rain.set_shader_parameter("sweep", sh)
	_rain.set_shader_parameter("seed", float(index) * 17.41)
	if (
		rise != _rise
		or lit != _lit
		or sh != _glint
		or value != _flare
		or (value > 0. and _origin.distance_squared_to(flame) > .09)
	):
		_rise = rise
		_lit = lit
		_glint = sh
		_flare = value
		_origin = flame
		queue_redraw()


func crack(at: Vector2) -> void:
	if marks.size() < 7:
		var anchored := at + V(0, _rise)
		marks.append(anchored)
		_damage.append(Fracture.new(anchored, index))
	queue_redraw()


func reflect_street(mid: Vector2, train: Vector4, drift: Vector2, reduced: bool) -> void:
	var passage := Vector4.ZERO
	if train.y > train.x and mid.y > 206.:
		passage = Vector4(train.x, train.y, train.z, .48 if reduced else 1.)
	_rain.set_shader_parameter("block", Vector4(mid.x, mid.y, drift.x, drift.y))
	_rain.set_shader_parameter("passing", passage)


func _stops() -> void:
	# Shadows fall behind the outer stop. A fine reflected edge runs along
	# the wet wood, leaving the central line of sight clear for the player.
	g("050420aa", "100c2000", [0, 0, 108, 0, 108, 9., 0, 19.])
	g("09051993", "10091d00", [0, 0, 14, 0, 8, 88, 0, 88], 0)
	g("0a072200", "06031c86", [98, 0, 108, 0, 108, 88, 103, 88], 0)
	g("0c061d00", "070818b5", [0, 77, 108, 83, 108, 88, 0, 88])
	var rim := Color("ffb36699") if _lit and illuminance > .45 else Color("587bcf72")
	for x in [0., 106.]:
		box("0c081c", x, 0, 2., 88)
		box("513141" if _lit else "161735", x, 0, .82, 88)
		box(rim, x + 1.5, 6, .42, 76)
	box("0b081e", 0, 85.9, 108, 2.1)
	l(rim, [2, 85.8, 43, 85.8, 79, 85.4, 105, 85.8], .68)
	p("dbeaff66", [18, 86., 26, 85.56, 41, 85.91, 27, 86.29])


func _blinds(cold: Color) -> void:
	var slats := 1 if high_blinds else posmod(index * 7, 3)
	var full := index in [2, 20]
	var snap := 0.
	var rail := 0.
	if full:
		slats = 16 if index == 2 else 14
		# The spring lifts the bottom rail. Slats meet it in succession,
		# compressing at the top. The rail rebounds once on the stop.
		snap = sin((_age - .59) * 16.) * smoothstep(.53, .61, _age)
		snap *= 1. - smoothstep(.64, .92, _age)
		rail = lerpf(4.4 * slats + 2., 13., blind_lift) + 2.1 * snap
		for x in [19., 82.]:
			box("121226ba", x, 0, 1., rail)
			box("87b6ef52", x + 1., 0, .6, rail)
	for i in slats:
		var y := 2. + i * 4.4 - _rise * .68
		if full:
			y = minf(y, rail - (slats - i) * .7)
		if y < 0.:
			continue
		var k := 2.2 if _lit else 2.6
		p("090a22de", [0, y, 108, y - .6, 108, y + k, 0, y + k + .6])
		l(Color(cold, .19), [2, y + k + .8, 107, y + k + .1], .55)
	if not full:
		return
	box("0a0a23", 1., rail, 106., 2.2)
	l("5872a9", [1., rail, 106., rail], .52)
	var end := CLEAT
	if cord_cut:
		end = lerpf(_sever_y, 7., smoothstep(.0, .34, _age))
	var sway := 5. * sin(_age * 23.) * (1. - smoothstep(.0, .7, _age))
	var rope := [CORD_X, 0., CORD_X + .35 * sway, end * .68, CORD_X + sway, end]
	l("09091b", rope, 2.2)
	l("ecad64", rope, .97)
	box("0b091e", CORD_X - 3., CLEAT - 1., 6., 2.5)
	if not cord_cut:
		var x := CORD_X
		p("120a22", [x - 3, 59, x, 53, x + 3, 59, x, 66])
		p("ffa652", [x - 2, 59, x, 54, x + 2, 59, x, 64])
		p("ffefbd", [x - 2, 59, x, 54, x, 61])


const PULLS := [45., 67.]


func blocks_rail(point: Vector2) -> bool:
	var y := point.y + _rise - 88.
	if _rise <= .1:
		return false
	if not high_blinds:
		return y >= -3. and y <= .2
	if y >= -1. and y <= .2:
		return true
	for x in PULLS:
		if absf(point.x - x) < 3.5 and y >= -2.8 and y <= .3:
			return true
	return minf(point.x, 108. - point.x) <= 10. and y >= -3. and y <= .2


func _suite_rail(cut: float) -> void:
	# Shallow brass channel on the suite pane. Keep its weight at the
	# jambs so the rail can pass a profile without masking the gesture.
	box("12132b", 0., cut - 1., 108., 1.2)
	box("a9c3ec9e", 0., cut - 1.15, 108., .36)
	for side in 2:
		var x := 0. if side == 0 else 98.
		box("0c091d", x, cut - 3., 10., 3.)
		box("45619e", x, cut - 3., 10., .62)
		box("83654c", x + 2., cut - 2.2, 6., 1.4)
	var trim := Color("f8c177") if _lit else Color("889cdb")
	for x in PULLS:
		box("151229", x - 3.5, cut - 2.8, 7., 3.1)
		box(trim.darkened(.51), x - 3., cut - 2.75, 6., 1.41)
		box(trim, x - 3., cut - 2.75, 6., .6)


func _draw() -> void:
	var blue := Color("7fc4ff")
	var glass := Color(blue, .014 + .05 * _glint)
	var cut := 88. - _rise
	var cold := Color(blue, .41 + _glint * .44)
	box("06051b28", 0, 0, 4, 88)
	p(glass, [0, 0, 108, 0, 108, cut, 0, cut])
	var shift := posmod(index * 38, 105) - 35
	p(
		Color(blue, .054 + _glint * .26),
		[shift, 0, shift + 12, 0, shift + 12 - cut * .56, cut, shift - cut * .56, cut]
	)
	p(
		Color(blue, .036 + _glint * .17),
		[shift + 17, 0, shift + 20, 0, shift + 20 - cut * .56, cut, shift + 17 - cut * .56, cut]
	)
	if index % 4 == 0:
		g("ff974514", "ff802400", [0, 4, 6, 4, 6, cut, 0, cut], 0)
		l("ffc07867", [2., 3, 2, cut], .9)
	if _flare > .0:
		glow(_origin, 53., Color(1., .41, .075, .29 * _flare))
	if _glint > 0.:
		p(Color(.67, .82, 1., _glint * .21), [0, 0, 108, 0, 108, minf(56., cut), 0, minf(82., cut)])
		glass_glint(V(87, minf(11., cut - 7.2)), 32., Color(.67, .84, 1., _glint * .4))
	_blinds(cold)
	if not marks.is_empty():
		draw_set_transform(V(0., -_rise))
		for i in marks.size():
			var light := illuminance if _lit else 0.
			var lamp := marks[i] - V(0., _rise) - _origin
			light += _flare * (1. - smoothstep(0., 46., lamp.length()))
			_damage[i].paint(get_canvas_item(), minf(1., light), _glint)
		draw_set_transform(Vector2.ZERO)
	if index in [1, 5, 8, 11, 12, 17, 18, 20, 21]:
		# The top sash, like the glass, is raised by the occupant.
		var h := 28. - _rise
		if h > .0:
			box("170a20a3", 0., h + 1.1, 108., 3.2)
			box("0c091d", 0., h - 1., 108., 3.1)
			box("846282b0", 0., h - 1.4, 108., .53)
			g("070618", "543446", [47, h, 48, h - 3., 59, h - 3., 61, h])
	if index % 3 == 1 and index not in [2, 20]:
		l("160b28a1", [102, 1, 102, 48], .85)
		dot("120d2c", 102, 48, 1.6)
	if high_blinds and cut < 87.9:
		_suite_rail(cut)
	elif cut < 87.9:
		box("0a091c", 0, cut - 3, 108, 3.2)
		box("45619e", 0, cut - 3, 108, .65)
		box("ca9c67", 48, cut - 5, 12, 1.5)
	_stops()
