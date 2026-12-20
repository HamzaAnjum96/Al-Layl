extends RefCounted
## Plain triangle lists for a scope's depth plate. The plate is 672 texels
## across the view, so a member thinner than MIN stage pixels is widened
## until it keeps two texels at 2×. Its own colour then never mixes with
## the depth of the sky beside it.
const MIN := 2.4


static func box(into: PackedVector2Array, r: Rect2) -> void:
	var grow := Vector2(maxf(.3, MIN - r.size.x), maxf(.3, MIN - r.size.y)) * .5
	r = r.grow_individual(grow.x, grow.y, grow.x, grow.y)
	var a := r.position
	var b := r.end
	into.append_array(PackedVector2Array([a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)]))


static func bar(into: PackedVector2Array, a: Vector2, b: Vector2, width: float) -> void:
	var along := (b - a).normalized()
	var side := along.orthogonal() * maxf(width + .3, MIN) * .5
	a -= along * .15
	b += along * .15
	into.append_array(PackedVector2Array([a - side, b - side, b + side, a - side, b + side, a + side]))


static func line(into: PackedVector2Array, path: PackedVector2Array, width: float) -> void:
	for i in range(1, path.size()):
		bar(into, path[i - 1], path[i], width)


static func shape(into: PackedVector2Array, polygon: PackedVector2Array, pad := .15) -> void:
	for grown in Geometry2D.offset_polygon(polygon, pad, Geometry2D.JOIN_MITER):
		for i in Geometry2D.triangulate_polygon(grown):
			into.append(grown[i])
