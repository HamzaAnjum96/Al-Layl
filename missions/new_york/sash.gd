extends "res://src/ink.gd"
## The moving pane, half-closed Venetian blinds and reflected light sit in
## front of the tenant. Cracks stay attached to the sash when it moves.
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
var _released := 0.
var _sever_y := 0.
var _age := 0.
var _origin := Vector2.ZERO
var _rise := 0.
var _lit := false
var _glint := 0.
var _flare := 0.
var _ring := 10.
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
	opening: float, lit: bool, sweep: float, flash: float, flare: float, bell: float, now: float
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
		or (minf(bell, _ring) < 2.12 and _ring != bell)
	):
		_rise = rise
		_lit = lit
		_glint = sh
		_flare = value
		_origin = flame
		queue_redraw()
	_ring = bell


func crack(at: Vector2) -> void:
	if marks.size() < 7:
		marks.append(at + V(0, _rise))
	queue_redraw()


func _reflections(cut: float) -> void:
	# The glass moves with its beads of water. Far-bank glints only appear
	# on the strip of glass that still covers the opening.
	var fade := lerpf(1., .34, illuminance) if _lit else 1.
	var cold := Color("9edbff")
	var y := 35. + fposmod(index * 23.5, 24.)
	for i in 6:
		var x := 3. + 18. * i
		var roof := y + 9. * sin(index * 27. + i * 1.9)
		if cut < roof + 3.:
			continue
		var strength := fade * (.072 + _glint * .09)
		var base := minf(cut - 1., roof + 26.)
		g(
			Color(cold, strength),
			Color(cold, 0.),
			[x, roof, x + 16, roof - .6, x + 15, base, x, base]
		)
		if x < 27. or x > 70.:
			for j in 3:
				var h := roof + 3. + j * 4.
				if h < base - 1.:
					var px := x + 2. + fposmod((i + j + index) * 4.999, 11.)
					box(Color(cold, .24 * fade), px, h, 1.12, 1.3)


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
	_reflections(cut)
	if index % 4 == 0:
		g("ff974514", "ff802400", [0, 4, 6, 4, 6, cut, 0, cut], 0)
		l("ffc07867", [2., 3, 2, cut], .9)
	if _flare > .0:
		glow(_origin, 53., Color(1., .41, .075, .29 * _flare))
	if _glint > 0.:
		p(Color(.67, .82, 1., _glint * .21), [0, 0, 108, 0, 108, 56, 0, 82])
		glass_glint(V(87, 11), 32., Color(.67, .84, 1., _glint * .4))
	_blinds(cold)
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
	if cut < 87.9:
		box("0a091c", 0, cut - 3, 108, 3.2)
		box("45619e", 0, cut - 3, 108, .65)
		box("ca9c67", 48, cut - 5, 12, 1.5)
	for hole in marks:
		var pt := hole - V(0, _rise)
		var seed := hole.dot(Vector2(.173, .331))
		var last := Vector2.ZERO
		for i in 9:
			var ray := Vector2.from_angle(i * TAU / 9. + sin(seed + i * 8.) * .20)
			var b := pt + ray * (6. + 3. * cos(seed + 4.3 * i))
			var end := b + ray.rotated(sin(i + seed) * .65) * (5. + i * .64)
			if last != Vector2.ZERO and sin(i + seed) > -.3:
				draw_line(last, b, Color("c7eaff91"), .3, true)
			last = b
			draw_polyline(
				PackedVector2Array([pt, b, end]),
				Color("d0ebffd9"),
				.42,
				true
			)
		draw_circle(pt, 2.3, Color("080620"), true, -1., true)
		draw_arc(pt, 3.1, .28, 4.11, 17, Color("fffce6"), .6, true)
	_stops()
	if _ring >= 0. and _ring < 2.1:
		var k := fposmod(_ring * 2.4, 1.)
		var pt := V(77, 64)
		glow(pt, 40., Color(.23, 1., .95, .69 * (1. - k)))
		for i in [-1., 1.]:
			draw_arc(
				pt,
				14. + k * 9.,
				i * 1.58 - .78,
				i * 1.58 + .78,
				18,
				Color(.51, 1., .97, 1. - k),
				2.,
				true
			)
