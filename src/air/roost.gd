extends Node2D
## One cut-paper flock on its parent's depth plane. The illustration is a
## single indexed batch, retained between animation frames.
const SPACING := 13.5
const INK := Color("090b21")
const SLATE := Color("282944")
const INDIGO := Color("14172e")
const RIM := Color("acb6df")
const AMBER := Color("d59268")

# Plumage for this flock. Defaults are the harbour and avenue pigeons.
var ink := INK
var slate := SLATE
var indigo := INDIGO
var rim := RIM
var sheen := Color("818ab5")
var horn := AMBER
var beak := 1.

var launched := INF
var departed := false
var _perch := Vector2.ZERO
var _count := 0
var _size := 1.
var _direction := 1.
var _age := 0.
var _perched := 0.
var _finish := 0.
var _crosswind := 1.
var _pose := Transform2D.IDENTITY
var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _triangles := PackedInt32Array()
var _dirty := true
var _bounds := Rect2()


func setup(perch: Vector2, count: int, size: float, direction: float) -> void:
	_perch = perch
	_count = count
	_size = size
	_direction = -1. if direction < 0. else 1.
	# On a ledge close to the edge of the plate, bank upwards before
	# running out of sky. Preserve the spread between flight paths.
	var limit := clampf(.82 + perch.y * .0017 + .32, .92, 2.60)
	var sky := perch.x if _direction < 0. else 1600. - perch.x
	var margin := (.5 * (count - 1) * SPACING + 14.) * size
	_crosswind = clampf((sky - margin) / (283. * limit + 13.), 0., 1.)
	_finish = limit + .15 + .074
	reset()


func reset() -> void:
	launched = INF
	departed = false
	_age = 0.
	_perched = 0.
	show()
	_invalidate()


func startle(time: float) -> void:
	if launched == INF:
		launched = time


func present(time: float) -> void:
	if departed:
		return
	if launched == INF:
		# A few short glances while perched. Retain the geometry between
		# animation frames and freeze the poses at the first report.
		var frame := floorf(time * 12.) / 12.
		if frame != _perched:
			_perched = frame
			_invalidate()
		return
	var age := maxf(0., time - launched)
	if age == _age:
		return
	_age = age
	if age >= _finish:
		departed = true
		hide()
	else:
		_invalidate()


func _invalidate() -> void:
	_dirty = true
	queue_redraw()


# Focus is sampled before Godot runs _draw. Build the current pose once,
# whichever of the colour and depth passes gets there first.
func _prepare() -> void:
	if not _dirty:
		return
	_dirty = false
	_bounds = Rect2()
	_points.clear()
	_colors.clear()
	_triangles.clear()
	for i in _count:
		_bird(i)


# [indices, points] in local coordinates, empty once the last bird leaves.
func silhouette() -> Array:
	if departed or not visible:
		return []
	_prepare()
	return [] if _points.is_empty() else [_triangles, _points]


# Only scan vertices if the lens needs bounds for this pose.
func bounds() -> Rect2:
	if departed or not visible:
		return Rect2()
	_prepare()
	if not _bounds.has_area() and not _points.is_empty():
		_bounds = Rect2(_points[0], Vector2.ZERO)
		for v in _points:
			_bounds = _bounds.expand(v)
	return _bounds


func _draw() -> void:
	_prepare()
	if not _points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(), _triangles, _points, _colors
		)


func _bird(i: int) -> void:
	# A ripple of takeoffs, then a fan of independent arcs. Solve from
	# absolute time so a pause or a second report cannot reset a wing.
	var seed := fposmod(i * .618034 + _perch.x * .037, 1.)
	var slot := i - .5 * (_count - 1) + .23 * sin(i * 1.82 + .46)
	var delay := .15 * seed
	var t := maxf(0., _age - delay)
	var launch := maxf(0., t - .074)
	var duration := clampf(.82 + _perch.y * .0017 + .32 * seed, .92, 2.60)
	if launch >= duration:
		return
	var u := launch / duration
	var lift := (_perch.y + 82. + 18. * _size) * (u + .085 * sin(PI * u))
	var fan := slot / maxf(_count * .5, 1.)
	var arc := _direction * (154. + 42. * seed) + 87. * fan
	var x := arc * launch * (.48 + .52 * smoothstep(0., .57, launch))
	x += 13. * sin(4. * u + seed * TAU) * sin(PI * u)
	var feet := _perch + Vector2(slot * SPACING * _size + x * _crosswind, -lift)
	var open := smoothstep(.036, .151, t)
	var kick := smoothstep(.075, .22, t)
	var crouch := sin(PI * minf(t / .106, 1.))
	var cycle := (3.7 + .77 * seed) * launch + .54 * (1. - exp(-4.2 * launch))
	var phase := TAU * cycle
	var drive := (
		1. - .79 * smoothstep(.3, .96, sin(7. * launch + seed * 4.)) * smoothstep(.5, .85, launch)
	)
	var pitch := kick * (-.32 + .15 * u + .07 * cos(phase) * drive)
	var center := (
		feet
		+ (
			Vector2(_direction * .52 * crouch, -3.23 + .71 * crouch + .45 * sin(phase) * drive)
			* _size
		)
	)
	_pose = Transform2D(pitch * _direction, Vector2(_direction, 1.) * _size, 0., center)

	if open > 0.:
		_wing(1., phase, drive, open)
	_body(kick, crouch, seed)
	if open < 1.:
		_strip(
			[
				Vector2(-4.6 + 3.5 * open, 1.1 - open),
				Vector2(-2.4 + 1.8 * open, -.5),
				Vector2(-2. + 1.7 * open, 1. - open),
				Vector2(.4, -1.),
				Vector2(.7, .35),
				Vector2(1., -.45)
			],
			rim,
			slate
		)
	if open > 0.:
		_wing(-1., phase, drive, open)


func _body(kick: float, crouch: float, seed: float) -> void:
	if kick < .9:
		var toe := 3.23 - .71 * crouch - 1.6 * kick
		for x in [-.87, .4]:
			_strip(
				[
					Vector2(x, 1.),
					Vector2(x + .36, 1.),
					Vector2(x - .13, toe),
					Vector2(x + .22, toe - .21),
					Vector2(x + 1., toe)
				],
				ink,
				horn
			)
	# Fan the tail to steer on takeoff. Folded flights overlap it on the ledge.
	var spread := .52 + .51 * kick
	_strip(
		[
			Vector2(-5.8, 1. - spread),
			Vector2(-5.6, 1. + spread),
			Vector2(-1.25, -.87),
			Vector2(-1., 1.32)
		],
		slate,
		ink
	)
	_strip(
		[
			Vector2(-3.7, .12),
			Vector2(-1.85, -1.),
			Vector2(-1.53, 1.24),
			Vector2(.44, -1.6),
			Vector2(.47, 1.71),
			Vector2(2.56, -1.82),
			Vector2(2.48, 1.),
			Vector2(3.23, -.3)
		],
		ink,
		indigo
	)
	var glance := sin(_perched * 2.1 + seed * TAU) + .36 * sin(_perched * 4.7 + 19. * seed)
	var rest := smoothstep(.34, .92, .59 * seed + .52 * glance) * (1. - kick)
	var turn := (1. if seed < .29 else 0.) * (1. - smoothstep(0., 1., crouch + 5. * kick))
	var neck := Vector2(
		1.98 + 1.45 * kick + .54 * crouch + .9 * rest - 1.1 * turn,
		-3.18 + .64 * seed + 2.1 * kick + .49 * crouch + 1.96 * rest
	)
	_strip(
		[
			Vector2(.15, -.85),
			Vector2(2.54, 1.),
			neck + Vector2(-.99, -.27),
			neck + Vector2(1.12, .49),
			neck + Vector2(-.55, -1.05),
			neck + Vector2(1.02, -.71),
			neck + Vector2(.37, -1.22)
		],
		slate,
		ink
	)
	var bill := 1. - 2. * turn
	_strip(
		[
			neck + Vector2(.81 * bill, -.55),
			neck + Vector2(.88 * bill, .25),
			neck + Vector2((.88 + 1.35 * beak) * bill, .13 + .5 * rest)
		],
		ink,
		horn
	)
	_strip(
		[
			neck + Vector2(-1., -.32),
			neck + Vector2(-.55, -1.05),
			neck + Vector2(.64, -.85),
			neck + Vector2(.37, -1.22),
			neck + Vector2(1.1, -.57)
		],
		rim,
		slate
	)
	_strip(
		[Vector2(.41, 1.73), Vector2(2.53, 1.), Vector2(2.2, .69), Vector2(3.22, -.32)],
		slate,
		horn
	)


func _wing(side: float, phase: float, drive: float, open: float) -> void:
	# Wrist leads the long primaries. The last joint trails by a further
	# quarter beat and curls inward as the bird recovers for the next stroke.
	var stroke := sin(phase - 2.03) * drive
	var reach := (10.5 - .67 * absf(stroke) - .87 * cos(phase - 1.) * drive) * open
	var wrist := (4.03 * sin(phase - 1.38) * drive - 1.78) * open
	var tip := (7.11 * stroke - 1.88) * open
	var root := Vector2(.39, -.58)
	var elbow := Vector2(side * reach * .26, wrist * .48 - .63)
	var joint := Vector2(side * reach * .51, wrist * .75 + tip * .13)
	var outer := Vector2(side * reach * .78, lerpf(wrist, tip, .69))
	var curl := Vector2(side * reach, tip + 1.54 * cos(phase - 1.77) * open)
	var width := (2.17 + .50 * sin(phase - 1.28) * drive) * open
	var elbow_back := (root - joint).orthogonal().normalized() * side * width
	var back := (elbow - outer).orthogonal().normalized() * side * width
	var fan := (joint - curl).orthogonal().normalized() * side * width
	var shade := ink if side > 0. else indigo
	var edge := sheen if side > 0. else rim
	var shoulder := Vector2(-1.38, .3)
	var quill := outer + fan * .49
	_strip(
		[root, shoulder, elbow, elbow + elbow_back, joint, joint + back * 1.12, outer, quill, curl],
		shade,
		ink
	)
	_strip(
		[
			joint + back * .63,
			joint + back * 1.12,
			quill,
			outer + fan * .87,
			outer.lerp(curl, .66) + fan * .41
		],
		shade,
		ink
	)
	_strip(
		[
			root,
			elbow,
			elbow + elbow_back * .21,
			joint,
			joint + back * .25,
			outer,
			outer + fan * .19,
			curl
		],
		edge,
		slate
	)


func _strip(vertices: PackedVector2Array, upper: Color, lower: Color) -> void:
	# Alternating leading/trailing vertices, no per-frame triangulation.
	var base := _points.size()
	_points.append_array(_pose * vertices)
	for j in vertices.size():
		_colors.append(upper if j % 2 == 0 else lower)
		if j >= 2:
			_triangles.append(base + j - 2)
			_triangles.append(base + j - 1)
			_triangles.append(base + j)
