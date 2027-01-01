extends Node2D
## Pale gold on night blue. The few shapes and colours every screen is made of.
const GOLD := Color("#f3d8a4")
const CREAM := Color("#f8e6ca")
const AMBER := Color("#f0a35a")
const NIGHT := Color("#0b1030")
const WELL := Color("#18214a")
const RED := Color("#ea4a35")
const SERIF := preload("res://art/Serif.ttf")
const KUFI := preload("res://art/Kufi.ttf")

static var _spaced := {}


static func ease_out(u: float) -> float:
	return 1. - pow(1. - clampf(u, 0., 1.), 3.)


## Goes a little past the end and comes back.
static func spring(u: float) -> float:
	u = clampf(u, 0., 1.)
	return 1. + 2.4 * pow(u - 1., 3.) + 1.4 * pow(u - 1., 2.)


static func spaced(gap: int) -> FontVariation:
	if not _spaced.has(gap):
		var font := FontVariation.new()
		font.base_font = SERIF
		font.spacing_glyph = gap
		_spaced[gap] = font
	return _spaced[gap]


func fill(points: PackedVector2Array, tint: Color) -> void:
	draw_colored_polygon(points, tint)
	# Polygons have no soft edge of their own.
	outline(points, tint, 1.)


func outline(points: PackedVector2Array, tint: Color, width: float) -> void:
	var loop := points.duplicate()
	loop.append(points[0])
	loop.append(points[1])
	draw_polyline(loop, tint, width, true)


func ring(at: Vector2, radius: float, tint: Color, width: float, from := 0., to := TAU) -> void:
	draw_arc(at, radius, from, to, maxi(12, int(radius * 1.4)), tint, width, true)


func disc(at: Vector2, radius: float, tint: Color) -> void:
	draw_circle(at, radius, tint, true, -1., true)


static func octagon(r: Rect2, cut: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([
		Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)
	])


static func diamond(at: Vector2, r: float, turn := 0.) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 4:
		out.append(at + Vector2(0., -r).rotated(turn + i * PI * .5))
	return out


## Four long points and a narrow waist.
static func star(at: Vector2, r: float, waist: float, turn := 0.) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 8:
		out.append(at + Vector2(0., -(r if i % 2 == 0 else waist)).rotated(turn + i * PI * .25))
	return out


## The night's emblem: a small star held by four wires inside a diamond.
func emblem(at: Vector2, r: float, tint: Color, turn := 0., full := 1.) -> void:
	var wire := maxf(.7, r * .042)
	outline(diamond(at, r), tint, wire * 1.4)
	if full <= 0.:
		return
	for i in 4:
		var d := Vector2.UP.rotated(turn + i * PI * .5)
		draw_line(at, at + d * (r - wire) * full, Color(tint, tint.a * .85), wire, true)
	fill(star(at, r * .40 * full, r * .15 * full, turn), tint)


func write(text: String, at: Vector2, size: float, tint: Color, gap := 0, font: Font = null) -> void:
	draw_string(font if font else (spaced(gap) as Font), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1., int(size), tint)


static func wide(text: String, size: float, gap := 0) -> float:
	return spaced(gap).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1., int(size)).x
