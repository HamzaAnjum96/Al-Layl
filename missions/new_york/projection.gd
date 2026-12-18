extends RefCounted
## The building is drawn on two elevations in architectural coordinates.
## The front is parallel to the film plane. Only the alley recedes.
const WIDTH := 900.
const COLUMNS := 6
const FLOORS := 3
const COUNT := COLUMNS * FLOORS
const APERTURE := Vector2(80, 92)
## All six windows on a floor are at the same distance. Anchor the
## front directly to the river corner and keep every sill level. The
## return shares the corner and converges into the service alley.
const RETURN := 322.
const RIVER := Vector2(415., 45.)
const CORNER := Vector2(1279., 45.)
const NEAR_SCALE := 1.05
const END_SCALE := .64
const END := Vector2(1385., 735. - 670. * END_SCALE)
const FRONT := Basis(
	Vector3((CORNER.x - RIVER.x) / WIDTH, 0., 0.),
	Vector3(0., NEAR_SCALE, 0.),
	Vector3(RIVER.x, RIVER.y, 1.)
)
const SIDE_X := (END / END_SCALE - CORNER / NEAR_SCALE) / RETURN
const SIDE := Basis(
	Vector3(SIDE_X.x, SIDE_X.y, (1. / END_SCALE - 1. / NEAR_SCALE) / RETURN),
	Vector3.UP,
	Vector3(CORNER.x / NEAR_SCALE, CORNER.y / NEAR_SCALE, 1. / NEAR_SCALE)
)
const LENS := Vector2(7., 2.)
const RECESS := .06
const BUILDING_LINE := 752.
const GROUND_STEP := 72.
# Parallax is constant along the front. On the return it follows
# reciprocal distance, which is linear in projected x.
const SLOPES := Vector2(0., .25 / (END.x - CORNER.x))
const PIVOT := -.2
const DOOR_X := (RIVER.x + CORNER.x) * .5


static func bind(surface: ShaderMaterial) -> void:
	# The shader include uses these exact coefficients, including the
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
