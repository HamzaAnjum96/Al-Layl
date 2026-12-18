extends RefCounted
## The building is drawn on two elevations in architectural coordinates.
## Horizontals above the observer's eye converge, jambs stay plumb.
const WIDTH := 900.
const COLUMNS := 6
const FLOORS := 3
const COUNT := COLUMNS * FLOORS
const APERTURE := Vector2(80, 92)
## Front and return are two pinhole views that share a plumb corner.
## A column of height h at x has apparent height h / (1 + g*x).
## Fit g from the relative sizes at the two ends, then solve X and Y
## for the two pinned cornice points. The return uses x relative to WIDTH.
const RETURN := 322.
const RIVER := Vector2(415., 78.)
const CORNER := Vector2(1228., -32.7)
const NEAR_SCALE := 1.1773
const END_SCALE := NEAR_SCALE - .00138 * RETURN
# The hotel ends inside the sixteen-nine gate. Its base steps up
# towards the back of the alley, where it meets the far pavement.
const END := Vector2(1385., 735. - 670. * END_SCALE)
const FRONT_X := (CORNER / NEAR_SCALE - RIVER) / WIDTH
const SIDE_X := (END / END_SCALE - CORNER / NEAR_SCALE) / RETURN
const FRONT := Basis(
	Vector3(FRONT_X.x, FRONT_X.y, (1. / NEAR_SCALE - 1.) / WIDTH),
	Vector3.UP,
	Vector3(RIVER.x, RIVER.y, 1.)
)
const SIDE := Basis(
	Vector3(SIDE_X.x, SIDE_X.y, (1. / END_SCALE - 1. / NEAR_SCALE) / RETURN),
	Vector3.UP,
	Vector3(CORNER.x / NEAR_SCALE, CORNER.y / NEAR_SCALE, 1. / NEAR_SCALE)
)
const LENS := Vector2(7., 2.)
const RECESS := .06
const BUILDING_LINE := 752.
const GROUND_STEP := 72.
# For a plumb plane, reciprocal camera distance 1/W is affine in
# projected x. Its derivative is -g / (a*d - g*c) for X=(a*x+c)/(g*x+d).
# Calibrate the two stage flats to .40 and .25 stops of lens travel.
const FRONT_Z := -FRONT.x.z / (FRONT.x.x * FRONT.z.z - FRONT.x.z * FRONT.z.x)
const SIDE_Z := -SIDE.x.z / (SIDE.x.x * SIDE.z.z - SIDE.x.z * SIDE.z.x)
const SLOPES := Vector2(-.4 * FRONT_Z / (NEAR_SCALE - 1.), .25 * SIDE_Z / (END_SCALE - NEAR_SCALE))
const PIVOT := -.2


static func bind(surface: ShaderMaterial) -> void:
	# The shader include uses these exact coefficients, including the two
	# slope changes at the corner and foot of the hotel.
	surface.set_shader_parameter("lens", LENS)
	surface.set_shader_parameter("elevation", Vector4(RIVER.x, CORNER.x, END.x, PIVOT))
	surface.set_shader_parameter(
		"gradient", Vector4(SLOPES.x, SLOPES.y, BUILDING_LINE, GROUND_STEP)
	)


static func depth(at: Vector2) -> float:
	var x := clampf(at.x, RIVER.x, END.x) - CORNER.x
	var z := PIVOT + x * (SLOPES.x if x < 0. else SLOPES.y)
	return z - maxf(at.y - BUILDING_LINE, 0.) / GROUND_STEP


static func project(world: Vector2, drift: Vector2) -> Vector2:
	return world + drift * LENS * depth(world)


static func unproject(at: Vector2, drift: Vector2) -> Vector2:
	# Undo the offset even when a shot straddles the fold or the kerb.
	# The largest derivative along the lens is below .038, so four
	# iterations resolve even the foreground to sub-pixel precision.
	var ray := drift * LENS
	var world := at
	for j in 4:
		world = at - ray * depth(world)
	return world


static func point(at: Vector2) -> Vector2:
	var side := at.x > WIDTH
	var p := Vector3(at.x - WIDTH if side else at.x, at.y, 1.)
	var h := (SIDE if side else FRONT) * p
	return Vector2(h.x, h.y) / h.z


static func p(x: float, y: float) -> Vector2:
	return point(Vector2(x, y))


static func pose(
	topleft: Vector2, size: Vector2, local: Vector2, drift := Vector2.ZERO
) -> Transform2D:
	# Fit across the centre of each edge. The residual at a reveal is under
	# half a pixel on the facade. Use the same axes for the room art and inverse picking.
	var mid := topleft + size * .5
	var h := Vector2(size.x * .5, 0.)
	var v := Vector2(0., size.y * .5)
	var u := (project(point(mid + h), drift) - project(point(mid - h), drift)) / local.x
	var w := (project(point(mid + v), drift) - project(point(mid - v), drift)) / local.y
	var center := project(point(mid), drift) + drift * LENS * RECESS
	return Transform2D(u, w, center - (u * local.x + w * local.y) * .5)


static func opening(i: int) -> Vector2:
	# Architectural coordinates at the rear of the stone reveal. Only the
	# glass area contributes a sight line to a room on the front elevation.
	return Vector2(60 + 140 * (i % COLUMNS), 40 + 142 * (i / COLUMNS))


static func dressing(i: int) -> int:
	# Preserve the existing sets, costumes and timing independent of the room addresses.
	return i + 2 * (i / COLUMNS)
