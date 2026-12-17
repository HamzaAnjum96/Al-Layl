extends RefCounted
## The building is drawn on two elevations in architectural coordinates.
## Horizontals above the observer's eye converge, jambs stay nearly plumb.
const WIDTH := 900.
const COLUMNS := 8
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
	# half a pixel on the facade. On the return wall the jambs hide the ends.
	var mid := topleft + size * .5
	var h := Vector2(size.x * .5, 0.)
	var v := Vector2(0., size.y * .5)
	var u := (point(mid + h) - point(mid - h)) / local.x
	var w := (point(mid + v) - point(mid - v)) / local.y
	return Transform2D(u, w, point(mid) - (u * local.x + w * local.y) * .5)


static func opening(i: int) -> Vector2:
	var col := i % COLUMNS
	var x := 100 + 140 * col if col < 6 else 970 + 140 * (col - 6)
	return Vector2(x - 40, 40 + 142 * (i / COLUMNS))
