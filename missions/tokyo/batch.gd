@tool
extends "res://src/batch/plane.gd"
## A plane whose lines and glows join its batch, instead of each costing a
## draw of its own (a smoothed polyline costs about three), which matters
## for anything painted once and shown every frame, such as the towers and
## a sign's tubes. A run of shapes, lines and glows still goes out in paint
## order, closed as before by a texture or a change of pose.
##
## A line is a solid strip, mitred at each bend so a translucent one never
## doubles where it turns, and feathered all round like the plane's own
## segments: by the plane's feather, narrowed for a line finer than a unit.
## A glow is the shared aura as rings of fading colour round its middle,
## each ring as bright as the aura is at that share of its radius: fewer
## rings and steps round for a small glow, with the rings placed where they
## follow the aura's fall-off most closely. A plane that already paints its
## glows in one run of the texture can keep them so and batch only its
## lines.

## The longest a mitre may stretch at a sharp bend, as a share of the
## half width: past it the corner is drawn in short.
const MITRE := 2.8
## The aura's light in its middle, then each ring: its share of the
## radius and the light left there, read off the texture. Four rings for a
## glow under four units across its radius, five under sixteen and six for
## the rest, within four, two and one hundredths of the aura's light.
const MIDDLE := .996
const RINGS := [
	[Vector2(.08, .852), Vector2(.24, .418), Vector2(.48, .133), Vector2(.97, 0.)],
	[Vector2(.04, .957), Vector2(.2, .5), Vector2(.34, .265), Vector2(.54, .097), Vector2(.97, 0.)],
	[Vector2(.04, .957), Vector2(.19, .524), Vector2(.29, .334), Vector2(.43, .17), Vector2(.62, .064), Vector2(.97, 0.)],
]
## Round each ring, by how wide the glow is.
static var _rounds := {}


## Whether this plane's glows join its batch as rings; a plane whose glows
## already go out in one run of the texture keeps them so.
func rings() -> bool:
	return true


func stroke(points: PackedVector2Array, tint: Color, width: float) -> void:
	var n := points.size()
	if n < 2 or width <= 0.:
		return
	var along := PackedVector2Array()
	along.resize(n - 1)
	for i in n - 1:
		along[i] = (points[i + 1] - points[i]).normalized()
	var half := width * .5
	var border := FEATHER * minf(1., width)
	var clear := Color(tint, 0.)
	var base := _xy.size()
	# Four points across the line at each of its points: the feather's
	# outer edge, the strip's two edges and the far feather.
	for i in n:
		var side: Vector2 = along[mini(i, n - 2)].orthogonal()
		var stretch := 1.
		if i > 0 and i < n - 1:
			var before := along[i - 1].orthogonal()
			var bend := before + side
			if bend.length_squared() > .0001:
				side = bend.normalized()
				stretch = minf(1. / maxf(side.dot(before), .01), MITRE)
		var edge := side * half * stretch
		var soft := side * border * stretch
		var at := points[i]
		_xy.append(at + edge + soft)
		_xy.append(at + edge)
		_xy.append(at - edge)
		_xy.append(at - edge - soft)
		_tints.append(clear)
		_tints.append(tint)
		_tints.append(tint)
		_tints.append(clear)
	for i in n - 1:
		var a := base + i * 4
		var b := a + 4
		for j in 3:
			_tri.append_array(PackedInt32Array([a + j, a + j + 1, b + j + 1, a + j, b + j + 1, b + j]))
	_cap(base, -along[0] * border)
	_cap(base + (n - 1) * 4, along[n - 2] * border)


# The feather past one end of a line, from the four points across it: a
# fade straight out from the strip and a fan round each corner.
func _cap(first: int, out: Vector2) -> void:
	var clear := Color(_tints[first + 1], 0.)
	var tip := _xy.size()
	for j in 4:
		_xy.append(_xy[first + j] + out)
		_tints.append(clear)
	_tri.append_array(PackedInt32Array([
		first + 1, first + 2, tip + 2, first + 1, tip + 2, tip + 1,
		first + 1, first, tip, first + 1, tip, tip + 1,
		first + 2, first + 3, tip + 3, first + 2, tip + 3, tip + 2,
	]))


func glow(v: Vector2, r: float, c: Variant, ratio := 1.) -> void:
	if not rings():
		super(v, r, c, ratio)
		return
	var tint := paint(c)
	if tint.a <= 0. or r <= 0.:
		return
	var reach := Vector2(r, r * ratio)
	var size := maxf(r, r * ratio)
	var sides := 10 if size < 4. else (12 if size < 16. else (20 if size < 60. else 32))
	var set: Array = RINGS[0 if size < 4. else (1 if size < 16. else 2)]
	var round: PackedVector2Array = _round(sides)
	var base := _xy.size()
	_xy.append(v)
	_tints.append(Color(tint, tint.a * MIDDLE))
	for ring: Vector2 in set:
		var faded := Color(tint, tint.a * ring.y)
		var out := reach * ring.x
		for each in round:
			_xy.append(v + each * out)
			_tints.append(faded)
	for i in sides:
		_tri.append_array(PackedInt32Array([base, base + 1 + i, base + 1 + (i + 1) % sides]))
	for k in set.size() - 1:
		var inner := base + 1 + k * sides
		var outer := inner + sides
		for i in sides:
			var j := (i + 1) % sides
			_tri.append_array(PackedInt32Array([inner + i, outer + i, outer + j, inner + i, outer + j, inner + j]))


# The unit circle in so many steps, worked out once.
static func _round(sides: int) -> PackedVector2Array:
	if not _rounds.has(sides):
		var made := PackedVector2Array()
		for i in sides:
			made.append(Vector2.from_angle(TAU * i / sides))
		_rounds[sides] = made
	return _rounds[sides]
