extends RefCounted
## A small mesh in the window's own coordinates. Construct it once at impact.
## Movement of the sash translates it, a change of light only recolours it.
enum { CENTRE, BACK, CREVICE, REFLECTION, EDGE, FLASH, COOL, WARM, CLEAR }
const MOON := [
	Color("030419fc"),
	Color("0b1331cc"),
	Color("06061d95"),
	Color("6087cdc0"),
	Color("b9e7ffc9"),
	Color("e7faffea"),
	Color("83bcff4c"),
	Color("a2d3ff37"),
	Color.TRANSPARENT
]
const LAMP := [
	Color("090517ff"),
	Color("2a172bc9"),
	Color("321330b4"),
	Color("91b6e3ca"),
	Color("e8f2ffe3"),
	Color("fffbdfef"),
	Color("5d63aa47"),
	Color("ffe6a866"),
	Color.TRANSPARENT
]
# The room has an anamorphic local basis. Size chips in image space.
const ASPECT := Vector2(1.22, .81)
var _indices := PackedInt32Array()
var _vertices := PackedVector2Array()
var _swatches := PackedByteArray()
var _colors := PackedColorArray()
var _light := -1.
var _shine := -1.


func _init(centre: Vector2, room: int) -> void:
	var noise := RandomNumberGenerator.new()
	noise.seed = hash(Vector3i(roundi(centre.x * 19.), roundi(centre.y * 19.), room))
	var count := noise.randi_range(8, 11)
	var turn := noise.randf_range(0., TAU)
	var force := Vector2.from_angle(noise.randf_range(0., TAU))
	var inner := PackedVector2Array()
	var lip := PackedVector2Array()
	var bend := PackedVector2Array()
	for i in count:
		var axis := Vector2.from_angle(turn + TAU * (i + noise.randf_range(-.29, .29)) / count)
		inner.append(centre + axis * noise.randf_range(1.12, 1.94))
		lip.append(centre + axis * noise.randf_range(2.10, 3.15))
		bend.append(
			centre + axis.rotated(noise.randf_range(-.16, .16)) * noise.randf_range(4.1, 7.8)
		)
	for i in count:
		var j := (i + 1) % count
		var ray := (bend[i] - centre).normalized()
		# Flakes around the crater turn towards different sides of the street.
		_triangle(centre, inner[i], inner[j], CENTRE, CENTRE, CENTRE)
		_triangle(inner[i], inner[j], lip[i], BACK, CREVICE, REFLECTION)
		var facet := FLASH if ray.y < -.22 else REFLECTION
		_triangle(lip[i], inner[j], lip[j], EDGE, facet, WARM)
		if noise.randf() < .72:
			_triangle(lip[i], lip[j], bend[i], COOL, WARM, CLEAR)
			# An occasional narrow bevel catches the sky along a splinter.
			var chip := bend[i].lerp(bend[j], .15)
			if ray.x < -.25 or ray.y > .65:
				_triangle(lip[i], chip, bend[i], facet, COOL, EDGE)
			var notch := bend[i].lerp(bend[j], noise.randf_range(.26, .78))
			notch += ray * noise.randf_range(-1.25, 1.2)
			_cut(bend[i], notch, .22, .13)
			if noise.randf() < .53:
				_cut(notch, bend[j], .13, .19)
		_cut(lip[i], bend[i], .39, .25)
		# Some cracks die against the first ring. Others split or travel
		# much farther on one side of the impact than the other.
		if noise.randf() < .19:
			continue
		var length := noise.randf_range(6.8, 16.) * (.96 + .42 * force.dot(ray))
		var kink := noise.randf_range(-.55, .55)
		var hinge := bend[i] + ray.rotated(kink) * length * .32
		var corner := hinge + ray.rotated(kink * -.26) * length * .29
		var tip := corner + ray.rotated(noise.randf_range(-.59, .59)) * length * .39
		_cut(bend[i], hinge, .27, .21)
		_cut(hinge, corner, .21, .16)
		_cut(corner, tip, .16, .018)
		if noise.randf() < .60:
			var spur := hinge + ray.rotated(-.61 * signf(kink)) * length * .31
			_cut(hinge, spur, .16, .094)
			_cut(spur, spur + ray * length * .21, .094, .01)
	# The lower rail conceals any branch that would cross the free edge.
	# The room's reveal shader clips the remaining edges as the sash moves.
	for i in _vertices.size():
		var pt := centre + (_vertices[i] - centre) * ASPECT
		pt.y = minf(pt.y, 87.98)
		_vertices[i] = pt
	_colors.resize(_vertices.size())


func _triangle(a: Vector2, b: Vector2, c: Vector2, first: int, second: int, third: int) -> void:
	var base := _vertices.size()
	_vertices.append(a)
	_vertices.append(b)
	_vertices.append(c)
	_indices.append(base)
	_indices.append(base + 1)
	_indices.append(base + 2)
	_swatches.append(first)
	_swatches.append(second)
	_swatches.append(third)


func _cut(a: Vector2, b: Vector2, start: float, end: float) -> void:
	# The bright lip and the occluded side taper together. Both remain
	# legible over either the night sky or a bright lamp behind the glass.
	var normal := (b - a).normalized().orthogonal()
	if normal.y > 0.:
		normal = -normal
	var shade := a - normal * start * 1.48
	var gleam := a + normal * start * .92
	var dim := b - normal * end * 1.48
	var lit := b + normal * end * .92
	_triangle(a, shade, b, CREVICE, CREVICE, CREVICE)
	_triangle(shade, dim, b, CREVICE, CREVICE, CREVICE)
	_triangle(a, gleam, b, EDGE, EDGE, REFLECTION)
	_triangle(gleam, lit, b, EDGE, EDGE, REFLECTION)
	# Taper the outside edge into the reflected light and overlap
	# neighbouring segments at their bend to avoid square line caps.
	var fade := normal * .18
	_triangle(gleam, gleam + fade, lit, EDGE, CLEAR, REFLECTION)
	_triangle(gleam + fade, lit + fade, lit, CLEAR, CLEAR, REFLECTION)
	_triangle(shade, shade - fade, dim, CREVICE, CLEAR, CREVICE)
	_triangle(shade - fade, dim - fade, dim, CLEAR, CLEAR, CREVICE)
	var heel := a - (b - a).normalized() * start
	_triangle(shade, heel, gleam, CREVICE, BACK, EDGE)


func paint(item: RID, light: float, shine: float) -> void:
	if light != _light or shine != _shine:
		_light = light
		_shine = shine
		var colors := PackedColorArray()
		for i in MOON.size():
			var tone: Color = MOON[i].lerp(LAMP[i], light)
			if i in [REFLECTION, EDGE, FLASH, COOL]:
				tone = tone.lerp(Color("ecf7ff"), shine)
			colors.append(tone)
		for i in _colors.size():
			_colors[i] = colors[_swatches[i]]
	RenderingServer.canvas_item_add_triangle_array(item, _indices, _vertices, _colors)
