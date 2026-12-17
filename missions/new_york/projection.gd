extends RefCounted
## The building is drawn on two elevations in architectural coordinates.
## Horizontals above the observer's eye converge, jambs stay nearly plumb.
const WIDTH := 900.
const COLUMNS := 6
const FLOORS := 3
const COUNT := COLUMNS * FLOORS
const APERTURE := Vector2(80, 92)


static func point(at: Vector2) -> Vector2:
	var x := at.x
	var y := at.y
	if x > WIDTH:
		var d := x - WIDTH
		return Vector2(1420. + .018 * y + .575 * d, -32.7 + 1.1773 * y + (670. - y) * d * .00138)
	return Vector2(
		520. + x + .0001 * x * (x - WIDTH) + .018 * y, 78. + y + x * (-.123 + .000197 * y)
	)


static func p(x: float, y: float) -> Vector2:
	return point(Vector2(x, y))


static func pose(topleft: Vector2, size: Vector2, local: Vector2) -> Transform2D:
	# Fit across the centre of each edge. The residual at a reveal is under
	# half a pixel on the facade. Use the same axes for the room art and inverse picking.
	var mid := topleft + size * .5
	var h := Vector2(size.x * .5, 0.)
	var v := Vector2(0., size.y * .5)
	var u := (point(mid + h) - point(mid - h)) / local.x
	var w := (point(mid + v) - point(mid - v)) / local.y
	return Transform2D(u, w, point(mid) - (u * local.x + w * local.y) * .5)


static func opening(i: int) -> Vector2:
	# Architectural coordinates at the rear of the stone reveal. Only the
	# glass area contributes a sight line to a room on the front elevation.
	return Vector2(60 + 140 * (i % COLUMNS), 40 + 142 * (i / COLUMNS))


static func dressing(i: int) -> int:
	# Preserve the existing sets, costumes and timing independent of the room addresses.
	return i + 2 * (i / COLUMNS)
