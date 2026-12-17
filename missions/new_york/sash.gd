extends "res://src/ink.gd"
## The moving pane, half-closed Venetian blinds and reflected light sit in
## front of the tenant. Cracks stay attached to the sash when it moves.
const LIFT := 72.
var index := 0
var high_blinds := false
var flame := Vector2.ZERO
var _origin := Vector2.ZERO
var _rise := 0.
var _lit := false
var _glint := 0.
var _flare := 0.
var _ring := 10.
var marks: Array[Vector2] = []


func paint_window(
	opening: float, lit: bool, sweep: float, flash: float, flare: float, bell: float
) -> void:
	var sh := snappedf(maxf(sweep * .45, flash), .04)
	var rise := snappedf(opening * LIFT, .12)
	var value := snappedf(flare, .05)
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
	var fade := .68 if _lit else 1.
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
	for i in 9:
		var x := 4. + fposmod(i * 42.87 + index * 26.19, 100.)
		if x > 29. and x < 82.:
			continue
		var h := 5. + fposmod(i * 17.36 + index * 7.56, 77.) - _rise
		if h < 1.:
			continue
		var size := .39 + .52 * fposmod(i * .471 + index * .372, 1.)
		draw_arc(V(x, h), size, -2.7, -.6, 7, Color("0914378a"), .41, true)
		draw_arc(V(x, h), size, .86, 2.55, 7, Color(cold, .39 + _glint * .23), .42, true)
		l(Color(cold, .2), [x - .25, h - size, x - .55, h - size * (2. + i * .68)], .23)


func _stops() -> void:
	# Shadows fall behind the outer stop. A fine reflected edge runs along
	# the wet wood, leaving the central line of sight clear for the player.
	g("050420aa", "100c2000", [0, 0, 108, 0, 108, 9., 0, 19.])
	g("09051993", "10091d00", [0, 0, 14, 0, 8, 88, 0, 88], 0)
	g("0a072200", "06031c86", [98, 0, 108, 0, 108, 88, 103, 88], 0)
	g("0c061d00", "070818b5", [0, 77, 108, 83, 108, 88, 0, 88])
	var rim := Color("ffb36699") if _lit else Color("587bcf72")
	for x in [0., 106.]:
		box("0c081c", x, 0, 2., 88)
		box("513141" if _lit else "161735", x, 0, .82, 88)
		box(rim, x + 1.5, 6, .42, 76)
	box("0b081e", 0, 85.9, 108, 2.1)
	l(rim, [2, 85.8, 43, 85.8, 79, 85.4, 105, 85.8], .68)
	p("dbeaff66", [18, 86., 26, 85.56, 41, 85.91, 27, 86.29])


func _draw() -> void:
	var blue := Color("7fc4ff")
	var glass := Color(blue, .045 + .055 * _glint)
	var cut := 88. - _rise
	var cold := Color(blue, .41 + _glint * .44)
	box("06051b28", 0, 0, 4, 88)
	p(glass, [0, 0, 108, 0, 108, cut, 0, cut])
	var shift := posmod(index * 38, 105) - 35
	p(
		Color(blue, .086 + _glint * .31),
		[shift, 0, shift + 12, 0, shift + 12 - cut * .56, cut, shift - cut * .56, cut]
	)
	p(
		Color(blue, .05 + _glint * .19),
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
	var slats := 1 + posmod(index * 7, 3)
	if high_blinds:
		slats = 3
	elif index in [2, 20, 23]:
		slats = 11
	for i in slats:
		var y := 2. + i * 4.4 - _rise * .68
		if y < 0.:
			continue
		var k := 1.5 if _lit else 2.2
		p("090a22de", [0, y, 108, y - .6, 108, y + k, 0, y + k + .6])
		l(Color(cold, .19), [2, y + k + .8, 107, y + k + .1], .55)
	if index % 3 == 1:
		l("160b28a1", [102, 1, 102, 48], .85)
		dot("120d2c", 102, 48, 1.6)
	if cut < 87.9:
		box("0a091c", 0, cut - 3, 108, 3.2)
		box("45619e", 0, cut - 3, 108, .65)
		box("ca9c67", 48, cut - 5, 12, 1.5)
	for hole in marks:
		var pt := hole - V(0, _rise)
		for i in 8:
			var ray := Vector2.from_angle(i * TAU / 8. + sin(i * 8.) * .24)
			var b := pt + ray * (7. + 4. * cos(4.3 * i))
			draw_polyline(
				PackedVector2Array([pt, b, b + ray.rotated(sin(i) * .83) * (6. + i * .56)]),
				Color("cbe4ffbd"),
				.64,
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
