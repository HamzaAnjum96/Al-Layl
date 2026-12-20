extends "res://src/batch/plane.gd"
## One plane of rain contact. A splash is drawn as a handful of soft
## strokes and beads in a single triangle list, with no texture, so the
## whole plane costs one draw call however many drops are landing.
const RING := [
	Vector2(1., 0.), Vector2(.5, .866), Vector2(-.5, .866),
	Vector2(-1., 0.), Vector2(-.5, -.866), Vector2(.5, -.866),
]
var painter: Callable


func _paint_plane() -> void:
	if painter.is_valid():
		painter.call(self)


# The part of this plane that reaches the screen, in local coordinates.
func view(margin: float) -> Rect2:
	var to_screen := get_global_transform_with_canvas()
	return (to_screen.affine_inverse() * get_viewport_rect()).grow(margin)


# How many screen pixels one stage pixel covers decides how much of each
# crown is worth drawing: 0 shows the kiss only, 2 the full crown.
func detail() -> int:
	var zoom := get_global_transform_with_canvas().get_scale().x
	return 0 if zoom < 1.6 else (1 if zoom < 3. else 2)


# A soft stroke: full strength along its spine, fading to nothing at both
# edges, so it stays smooth through the scope.
func seg(a: Vector2, b: Vector2, width: float, tint: Color) -> void:
	if tint.a <= .002:
		return
	var d := b - a
	var n := Vector2(-d.y, d.x)
	var length := n.length()
	n = Vector2(0., 1.) if length < .0001 else n / length
	n *= width * .5 + .55
	var clear := Color(tint, 0.)
	# Written in place: a splash adds dozens of these a frame.
	var base := _xy.size()
	_xy.resize(base + 6)
	_xy[base] = a + n
	_xy[base + 1] = a
	_xy[base + 2] = a - n
	_xy[base + 3] = b + n
	_xy[base + 4] = b
	_xy[base + 5] = b - n
	_tints.resize(base + 6)
	_tints[base] = clear
	_tints[base + 1] = tint
	_tints[base + 2] = clear
	_tints[base + 3] = clear
	_tints[base + 4] = tint
	_tints[base + 5] = clear
	var at := _tri.size()
	_tri.resize(at + 12)
	_tri[at] = base
	_tri[at + 1] = base + 1
	_tri[at + 2] = base + 3
	_tri[at + 3] = base + 1
	_tri[at + 4] = base + 4
	_tri[at + 5] = base + 3
	_tri[at + 6] = base + 1
	_tri[at + 7] = base + 2
	_tri[at + 8] = base + 4
	_tri[at + 9] = base + 2
	_tri[at + 10] = base + 5
	_tri[at + 11] = base + 4


# A bead: a bright centre that falls off to a clear rim.
func bead(at: Vector2, r: float, tint: Color) -> void:
	if tint.a <= .002:
		return
	patch(at, Vector2.ONE * (r + .5), tint)


# Stretch the same soft hexagon along the metal where a drop flattens.
func patch(at: Vector2, reach: Vector2, tint: Color) -> void:
	var base := _xy.size()
	var clear := Color(tint, 0.)
	_xy.resize(base + 7)
	_tints.resize(base + 7)
	_xy[base] = at
	_tints[base] = tint
	var index := _tri.size()
	_tri.resize(index + 18)
	for i in 6:
		_xy[base + 1 + i] = at + RING[i] * reach
		_tints[base + 1 + i] = clear
		_tri[index + 3 * i] = base
		_tri[index + 3 * i + 1] = base + 1 + i
		_tri[index + 3 * i + 2] = base + 1 + (i + 1) % 6
