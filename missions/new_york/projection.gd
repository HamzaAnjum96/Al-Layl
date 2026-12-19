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
# The wall ends in a shallow strip of flags behind the walkers. Keep the
# feet and the cab on rigid surfaces, with a short ramp between the two.
const WALK_BACK := 765.
const WALK_EDGE := 777.
const TYRE_LINE := 813.
const WALK_DEPTH := -.22
const ROAD_DEPTH := -.74
const TRACK_DEPTH := -.48
const SHOP_DEPTH := .03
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
		"gradient", Vector4(SLOPES.x, SLOPES.y, BUILDING_LINE, WALK_BACK)
	)
	surface.set_shader_parameter(
		"pavement", Vector4(WALK_EDGE, TYRE_LINE, WALK_DEPTH, ROAD_DEPTH)
	)


static func depth(at: Vector2) -> float:
	var x := clampf(at.x, RIVER.x, END.x) - CORNER.x
	var z := PIVOT + x * (SLOPES.x if x < 0. else SLOPES.y)
	if at.y <= BUILDING_LINE:
		return z
	if at.y < WALK_BACK:
		# Clip the receding alley to a diagonal across the back flags.
		# By the first row of feet no trace of the alley slope remains.
		var t := (at.y - BUILDING_LINE) / (WALK_BACK - BUILDING_LINE)
		var rise := (END.x - CORNER.x) * SLOPES.y
		return minf(z - PIVOT, rise * (1. - t)) + lerpf(PIVOT, WALK_DEPTH, t)
	var lane := clampf((at.y - WALK_EDGE) / (TYRE_LINE - WALK_EDGE), 0., 1.)
	return lerpf(WALK_DEPTH, ROAD_DEPTH, lane)


static func project(world: Vector2, drift: Vector2) -> Vector2:
	return world + drift * LENS * depth(world)


static func unproject(at: Vector2, drift: Vector2) -> Vector2:
	# Undo the offset even when a shot straddles the fold or the kerb.
	# The largest derivative along the lens is below .064, so four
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


## A point off the return. u runs along the alley wall from the corner, y
## is the architectural height and n is the distance out from the brick
## in the units of y, so the same camera sees fittings and ironwork.
static func wall(u: float, y: float, n := 0.) -> Vector2:
	var h := SIDE * Vector3(u, y, 1.)
	return Vector2(h.x + n, h.y) / h.z


## The point on the brick that the camera sees behind wall(u, y, n), in
## unfolded architectural coordinates. A recess drawn with these keeps
## its true perspective inside the hotel mesh.
static func lift(u: float, y: float, n: float) -> Vector2:
	return behind(wall(u, y, n))


## The point of the return's plane under a screen position, unfolded.
static func behind(at: Vector2) -> Vector2:
	var q := SIDE.inverse() * Vector3(at.x, at.y, 1.)
	return Vector2(WIDTH + q.x / q.z, q.y / q.z)


## Parallax of anything standing on or off the return at distance u.
static func return_depth(u: float) -> float:
	return depth(Vector2(wall(u, 0.).x, 0.))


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
