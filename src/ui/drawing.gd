extends "res://src/ui/heraldry.gd"
## Shared drawing primitives for the scope, briefing and contracts book.
const HEAD = preload("res://art/Head.ttf")
const FONT = preload("res://art/Text.ttf")
const GOLD := Color("ffe2a2")
const PALE := Color("ffedc6")
const BLUE := Color("100e29f5")
const RED := Color("ff5141")
const ACCENT := Color("ffbd5c")
const SKY := Color("b9cae8")
const COPPER := Color("b77945")
const EDGE := Color("82705e")
const DARK := Color("060923")


func label(
	msg: String, at: Vector2, size: int, c: Color = PALE, font: Font = HEAD, shadow := false
) -> void:
	var where := at - V(font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * .5, 0)
	if shadow:
		draw_string_outline(
			font, where, msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color("140e26ad")
		)
	draw_string(font, where, msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


func panel(bounds: Rect2, cut: float, fill: Color, stroke: Color, w := 2.) -> void:
	var a := bounds.position.x
	var b := bounds.position.y
	var x := bounds.end.x
	var y := bounds.end.y
	var line := pts(
		[
			a + cut,
			b,
			x - cut,
			b,
			x,
			b + cut,
			x,
			y - cut,
			x - cut,
			y,
			a + cut,
			y,
			a,
			y - cut,
			a,
			b + cut
		]
	)
	draw_colored_polygon(line, fill)
	line.append(line[0])
	draw_polyline(line, stroke, w, true)


func circle(at: Vector2, r: float, c: Color, w: float = 2.) -> void:
	draw_arc(at, r, 0., TAU, 160, c, w, true)


func diamond(at: Vector2, s: float, c: Color) -> void:
	var a := at.x
	var b := at.y
	l(c, [a - s, b, a, b - s, a + s, b, a, b + s, a - s, b], 1.8)
	star(c, a, b, s * .56)


func left(
	msg: String, x: float, y: float, size: int, color: Color = PALE, font: Font = HEAD, width := -1.
) -> void:
	draw_string(font, V(x, y), msg, HORIZONTAL_ALIGNMENT_LEFT, width, size, color)


func shade(top: bool, strength: float, screen: Rect2) -> void:
	var x := screen.position.x
	var end := screen.end.x
	var y := screen.position.y if top else screen.end.y
	var edge := 206. if top else 590.
	var middle := 70. if top else 750.
	var solid := Color("060922")
	var a := Color(solid, strength)
	var b := Color(solid, strength * .84)
	var c := Color(solid, 0.)
	if top:
		g(a, b, [x, y, end, y, end, middle, x, middle])
	else:
		g(b, a, [x, middle, end, middle, end, y, x, y])
	if top:
		g(b, c, [x, middle, end, middle, end, edge, x, edge])
	else:
		g(c, b, [x, edge, end, edge, end, middle, x, middle])


func chevron(at: Vector2, s: float, color: Color) -> void:
	draw_polyline(
		PackedVector2Array([at + V(-6 * s, -12), at + V(6 * s, 0), at + V(-6 * s, 12)]),
		color,
		3.,
		true
	)


func _fitted(msg: String, x: float, y: float, size: int, c: Color, font: Font, w: float) -> void:
	var pixels := font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	left(msg, x, y, mini(size, floori(w * size / maxf(1., pixels))), c, font, w)


# A single clipped plate with a raised edge facing the sky.
func plate(rect: Rect2, cut: float, edge: Color, fill := Color("090e29ef"), bevel := true) -> void:
	var a := rect.position
	var b := rect.end
	panel(rect, cut, fill, edge)
	if bevel:
		l(Color(PALE, .63), [a.x, a.y + cut, a.x + cut, a.y, b.x - cut, a.y], 1.5)
		l(Color("fcc3854d"), [a.x + cut, b.y - 5, b.x - cut, b.y - 5], 1.)
		g(
			"6784bb20",
			"6581b500",
			[
				a.x + cut,
				a.y + 3,
				b.x - cut,
				a.y + 3,
				b.x - 3,
				a.y + cut,
				b.x - 3,
				a.y + rect.size.y * .54,
				a.x + 3,
				a.y + rect.size.y * .54,
				a.x + 3,
				a.y + cut
			]
		)


func socket(at: Vector2, r: float, edge: Color, held := false) -> void:
	dot("030517b0", at.x, at.y + 4, r + 3)
	dot("212547" if held else "0a0d29f5", at.x, at.y, r)
	circle(at, r, edge, 2.3)
	draw_arc(at, r - 1., 3.7, 5.15, 28, Color("ffefcda6"), 1.9, true)
	draw_arc(at, r - 5., .56, 2.95, 40, Color(edge, .26), 1.7, true)
	if held:
		glow(at, r * 1.16, "ff995555")


func crest(at: Vector2, size: float) -> void:
	_pose(at, 0., Vector2.ONE * size)
	glow(Vector2.ZERO, 97., "326bf338")
	for j in 8:
		var p0 := Vector2.UP.rotated(j * PI * .25)
		var n := p0.orthogonal()
		draw_colored_polygon(
			PackedVector2Array([p0 * 47., p0 * 33. + n * 9., p0 * 26., p0 * 33. - n * 9.]),
			Color("ba7840")
		)
		draw_polyline(
			PackedVector2Array([p0 * 33. + n * 9., p0 * 47., p0 * 33. - n * 9.]), GOLD, 2., true
		)
	dot("121533", 0, 0, 35)
	_ring(36., GOLD, 2.)
	_ring(31.5, Color("d3a4699a"), 1.3)
	var moon := PackedVector2Array()
	for i in 43:
		moon.append(Vector2.from_angle(lerpf(-1.89, -TAU + .34, i / 42.)) * 24.)
	for i in range(1, 33):
		moon.append(V(9, -9) + Vector2.from_angle(lerpf(.86, 3.84, i / 33.)) * 21.6)
	draw_colored_polygon(moon, GOLD)
	star(CREAM, 10, -10, 8.)
	glow(V(10, -10), 21., "ffe2a482")
	_pose(Vector2.ZERO)


func filigree(x: float, y: float, length: float, tint := BRASS) -> void:
	var end := x + length
	var s := signf(length)
	var fade := Color(tint, 0.)
	g(
		tint if s > 0 else fade,
		fade if s > 0 else tint,
		[minf(x, end), y - 1, maxf(x, end), y - 1, maxf(x, end), y + 1, minf(x, end), y + 1],
		0
	)
	diamond(V(x, y), 6., tint)
	l(tint, [x + 10. * s, y - 5, x + 18. * s, y, x + 10. * s, y + 5], 1.5)


func cartridge(x: float, y: float, full: bool) -> void:
	_pose(V(x, y))
	if full:
		g("a15b29", "ffefae", [-6, -9, -5, -19, 0, -29, 5, -19, 6, -9], 0)
		p("fff6cb", [-3, -10, -2, -20, 0, -27, 1, -20, 1, -10])
		g("b86832", "ffe8a6", [-6, -8, 6, -8, 8, -4, 8, 22, -8, 22, -8, -4], 0)
		box("fff7c9", -4, -5, 3, 25)
		box("ce8536", 5, -5, 2, 26)
		box(GOLD, -8, 24, 16, 4)
		l("fff2c2", [-6, -7, 5, -7], 1.)
	else:
		l(
			"766076",
			[-7, 26, -7, -4, -5, -10, -5, -18, 0, -28, 5, -18, 5, -10, 7, -4, 7, 26, -7, 26],
			1.7
		)
		l("766076", [-7, 21, 7, 21], 1.7)
	_pose(Vector2.ZERO)
