extends RefCounted
## Local origin is the centre of the desk telephone's foot. The
## handset uses the same cutouts in a guest's hand and in the cradle.
const Ink := preload("res://src/ink.gd")
const HANDLE := [-11, 5, -10, 1, -5, -1, 5, -1, 10, 1, 11, 5, 6, 5, 5, 2, -5, 2, -6, 5]
const SPEAKER := [5.86, .67, 10., .73, 11.48, 4.91, 11., 5.8, 5.66, 5.8, 5.1, 4.91]
const FOOT := [-10, 0, -9, -4, -6, -7, -5, -10, 4, -10, 7, -6, 10, 0]
const REST := Vector2(0., -13.)
const DIAL := Vector2(0., -5.)
const BOUNCE := .52
const SLIP := .42
var at := Vector2.ZERO
var handle := Transform2D(0., REST)
var wheel := Transform2D(0., DIAL)
var released := -INF
var chipped := -INF
var _side := 1.
var _strength := 1.


static func on_handle(ink: Ink, point: Vector2) -> bool:
	if absf(point.x) > 11.5 or point.y < -1. or point.y > 5.8:
		return false
	point.x = absf(point.x)
	return Geometry2D.is_point_in_polygon(point, ink.pts(HANDLE)) or Geometry2D.is_point_in_polygon(
		point, ink.pts(SPEAKER)
	)


func hit(ink: Ink, point: Vector2, off_hook: bool, t: float) -> bool:
	var local := point - at
	var bell := handle.affine_inverse() * local
	var struck := not off_hook and on_handle(ink, bell)
	var base := local.distance_squared_to(wheel.origin) <= 3.5 * 3.5
	if not struck and not base and not Geometry2D.is_point_in_polygon(local, ink.pts(FOOT)):
		return false
	if not struck and not is_finite(chipped):
		chipped = t
	if not off_hook and t >= released + BOUNCE:
		_side = -1. if (bell.x if struck else local.x) < 0. else 1.
		_strength = 1. if struck else .48
		released = t
	return true


# Draw and resolve hits from one transform. A struck bell lifts first.
# The retaining cord checks its travel and the hook catches the second hop.
func present(t: float, rattle: float, lifted: bool, material: ShaderMaterial) -> void:
	var dt := t - released
	if lifted:
		released = -INF
		dt = INF
	var height := 0.
	# Each clapper tips the opposite bell about the cradle. The brass
	# hoop checks the lift, even at the strongest part of the ring.
	var angle := -.135 * rattle
	var dx := .58 * rattle
	if dt >= 0. and dt < BOUNCE:
		var hop := dt / .36 if dt < .36 else (dt - .36) / (BOUNCE - .36)
		var spring := 4. * hop * (1. - hop) * _strength
		height = spring * (12. if dt < .36 else 2.25)
		angle += _side * spring * (-.48 if dt < .36 else .10)
		dx += _side * sin(dt * TAU / BOUNCE) * 2. * _strength
	var pose := Transform2D(angle, REST + Vector2(dx, -height - 1.28 * absf(rattle)))
	if pose != handle:
		handle = pose
		material.set_shader_parameter("handset_pose", packed(pose))
	if not is_finite(chipped):
		return
	var u := clampf((t - chipped) / SLIP, 0., 1.)
	var slide := smoothstep(0., 1., u)
	var loose := Transform2D(2.7 * slide, DIAL + Vector2(11. * slide, 1.6 * slide - 4. * sin(u * PI)))
	if loose != wheel:
		wheel = loose
		material.set_shader_parameter("dial_pose", packed(loose))


static func packed(pose: Transform2D) -> Vector4:
	return Vector4(pose.x.x, pose.x.y, pose.origin.x, pose.origin.y)


# A fluted Bakelite grip, ivory collars and a pair of cupped brass bells.
# Draw identical silhouettes on the moving arm and on the cached desk.
# All reflection cuts are polygons so the desk shader can turn them with
# the receiver without sending another draw command for each edge.
static func paint(ink: Ink, metal: Color, shine: Color) -> void:
	var shade := Color("100c20")
	ink.p(shade, HANDLE)
	ink.p(metal.darkened(.18), [-10, 1, -5, -1, 5, -1, 10, 1, 5, .55, -5, .55])
	ink.p(shine, [-7, .1, -5, -1, 5, -1, 7, .2, 4, -.08, -4, -.08])
	for side in [-1., 1.]:
		var points := ink.pts(SPEAKER)
		for i in points.size():
			points[i].x *= side
		ink.fill_shape(points, shade)
		var x: float = side
		ink.p(metal, [5.9*x, .71, 9.92*x, .76, 11.33*x, 4.74, 5.23*x, 4.7])
		ink.p(shade, [6.12*x, 1.22, 9.41*x, 1.47, 10.18*x, 3.9, 6.17*x, 3.61])
		ink.p(
			metal.darkened(.44), [6.18*x, 1.36, 7.74*x, 1.51, 7.62*x, 3.67, 6.18*x, 3.56]
		)
		ink.p(shine, [5.84*x, .88, 9.98*x, .77, 10.36*x, 1.67, 6.43*x, 1.81])
		ink.p(shine, [5.33*x, 3.82, 10.93*x, 3.67, 11.25*x, 4.5, 5.17*x, 4.82])
		ink.p(
			metal.darkened(.47), [5.45*x, 5.24, 11.18*x, 5.02, 11.*x, 5.74, 5.7*x, 5.74]
		)
