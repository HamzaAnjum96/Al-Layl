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
	if index % 4 == 0:
		g("ff974514", "ff802400", [0, 4, 6, 4, 6, cut, 0, cut], 0)
		l("ffc07867", [2., 3, 2, cut], .9)
	if _flare > .0:
		glow(_origin, 53., Color(1., .41, .075, .29 * _flare))
	if _glint > 0.:
		p(Color(.67, .82, 1., _glint * .21), [0, 0, 108, 0, 108, 56, 0, 82])
		glass_glint(V(87, 11), 32., Color(.67, .84, 1., _glint * .4))
	var slats := 2 + posmod(index * 7, 4)
	if high_blinds:
		slats = 3
	elif index in [6, 11, 18, 22]:
		slats = 10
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
	box("09071bcc", 0, 86, 108, 2)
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
