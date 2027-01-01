extends RefCounted
## Cut paper. A sheet collects flat polygons and builds one mesh from them.
## Each polygon carries two paints, by moonlight and by lamplight, and its
## edge feathers over exactly one screen pixel at any magnification.

const CAFE := Vector4(1., 0., 0., 0.)
const LANTERN := Vector4(0., 1., 0., 0.)
const HALL := Vector4(0., 0., 1., 0.)
const GATE := Vector4(0., 0., 0., 1.)
const DARK := Vector4.ZERO


## A paint. `give` says which lamps bring out the warm tone and how much,
## `moon` how far a moving moon shadow darkens the cool one.
class Tone:
	var cool: Color
	var warm: Color
	var give: Vector4
	var moon: float

	func _init(cool_: Color, warm_: Color, give_: Vector4, moon_: float) -> void:
		cool = cool_
		warm = warm_
		give = give_
		moon = moon_

	func to(other: Tone, t: float) -> Tone:
		return Tone.new(
			cool.lerp(other.cool, t), warm.lerp(other.warm, t), give.lerp(other.give, t), lerpf(moon, other.moon, t)
		)

	func dim(k: float) -> Tone:
		return Tone.new(
			Color(cool.r * k, cool.g * k, cool.b * k, cool.a), Color(warm.r * k, warm.g * k, warm.b * k), give, moon
		)

	func lit(share: Vector4) -> Tone:
		return Tone.new(cool, warm, share, moon)


## A straight gradient between two tones. It is linear, so every triangulation
## of a shape shows the same ramp. Keep the ends outside the shape.
class Ramp:
	var a: Tone
	var b: Tone
	var from: Vector2
	var along: Vector2

	func _init(a_: Tone, b_: Tone, from_: Vector2, to_: Vector2) -> void:
		a = a_
		b = b_
		from = from_
		along = (to_ - from_) / (to_ - from_).length_squared()

	func at(p: Vector2) -> Tone:
		return a.to(b, clampf((p - from).dot(along), 0., 1.))


static func ramp(a: Tone, b: Tone, x0: float, y0: float, x1: float, y1: float) -> Ramp:
	return Ramp.new(a, b, Vector2(x0, y0), Vector2(x1, y1))


static func tone(cool, warm = null, give := DARK, moon := 0.) -> Tone:
	var a := Color(cool) if cool is String else cool as Color
	var b := a if warm == null else (Color(warm) if warm is String else warm as Color)
	return Tone.new(a, b, give, moon)


## A surface seen only by one lamp. Without it the room falls to indigo.
static func room(warm, lamp: Vector4, night := .13) -> Tone:
	var b := Color(warm) if warm is String else warm as Color
	return Tone.new(
		Color(.052 + b.r * night, .058 + b.g * night * .9, .19 + b.b * night * 1.3), b, lamp, 0.
	)


static func pack_paint(c: Color) -> float:
	return float(c.r8 * 65536 + c.g8 * 256 + c.b8)


static func pack_give(w: Vector4) -> float:
	return float(
		roundi(clampf(w.x, 0., 1.) * 63.) + roundi(clampf(w.y, 0., 1.) * 63.) * 64
		+ roundi(clampf(w.z, 0., 1.) * 63.) * 4096 + roundi(clampf(w.w, 0., 1.) * 63.) * 262144
	)


static func pts(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out


## A smooth run through points. Passes through every one of them.
static func curve(flat, steps := 6, closed := false) -> PackedVector2Array:
	var p: PackedVector2Array = pts(flat) if flat is Array else flat
	var out := PackedVector2Array()
	var n := p.size()
	var last := n if closed else n - 1
	for i in last:
		var a := p[(i - 1 + n) % n] if closed or i > 0 else p[0] * 2. - p[1]
		var b := p[i]
		var c := p[(i + 1) % n]
		var d := p[(i + 2) % n] if closed or i < n - 2 else p[n - 1] * 2. - p[n - 2]
		for k in steps:
			out.append(b.cubic_interpolate(c, a, d, float(k) / steps))
	if not closed:
		out.append(p[n - 1])
	return out


## Joins runs of points into one outline, dropping doubled corners.
static func join(runs: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for run in runs:
		for p in (pts(run) if run is Array else run):
			if out.is_empty() or out[-1].distance_squared_to(p) > .01:
				out.append(p)
	if out.size() > 1 and out[0].distance_squared_to(out[-1]) < .01:
		out.remove_at(out.size() - 1)
	return out


static func flip(run: PackedVector2Array) -> PackedVector2Array:
	var out := run.duplicate()
	out.reverse()
	return out


## Traced coordinates keep the numbers they were read at. This places them.
var place := Transform2D.IDENTITY
## When set, only what falls inside this outline is painted. Broken things are
## cut from the same drawing as the whole one.
var mask := PackedVector2Array()
static var stencil := PackedVector2Array()     # the mask new sheets start with

var _v := PackedVector2Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _k := PackedFloat32Array()
var _ix := PackedInt32Array()


func _init() -> void:
	mask = stencil


func empty() -> bool:
	return _ix.is_empty()


func middle() -> Vector2:
	var out := Vector2.ZERO
	for p in _v:
		out += p
	return out / maxf(1., _v.size())


func shift(x: float, y := 0.) -> void:
	place = Transform2D(0., Vector2(x, y))


## A polygon. One tone, or one per corner.
func shape(outline, paint, soft := 0.) -> void:
	var poly: PackedVector2Array = pts(outline) if outline is Array else outline
	if not mask.is_empty():
		for piece in Geometry2D.intersect_polygons(poly, place.affine_inverse() * mask):
			var cut := Geometry2D.triangulate_polygon(piece)
			if piece.size() > 2 and not cut.is_empty():
				_emit(piece, cut, paint[0] if paint is Array else paint, soft)
		return
	var tris := Geometry2D.triangulate_polygon(poly)
	if tris.is_empty():
		push_error("A shape doesn't triangulate: %s" % [poly])
		return
	_emit(poly, tris, paint, soft)


## Two edges with matching points, for bands that bend. `a` and `b` run the
## same way. Tones run along the band, one per rung, or one for all.
func band(a, b, paint, soft := 0.) -> void:
	var up: PackedVector2Array = pts(a) if a is Array else a
	var low: PackedVector2Array = pts(b) if b is Array else b
	var n := up.size()
	var poly := up.duplicate()
	for i in range(n - 1, -1, -1):
		poly.append(low[i])
	var tris := PackedInt32Array()
	for i in n - 1:
		var p := i
		var q := 2 * n - 1 - i
		tris.append_array([p, p + 1, q, p + 1, q - 1, q])
	var inks = paint
	if paint is Array:
		inks = paint.duplicate()
		for i in range(n - 1, -1, -1):
			inks.append(paint[i])
	_emit(poly, tris, inks, soft)


## A stroke with mitred corners. Width may taper to `tip`.
func line(path, width: float, paint, tip := -1.) -> void:
	var run: PackedVector2Array = pts(path) if path is Array else path
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	var n := run.size()
	for i in n:
		var before := (run[i] - run[maxi(0, i - 1)]).normalized()
		var after := (run[mini(n - 1, i + 1)] - run[i]).normalized()
		if i == 0:
			before = after
		if i == n - 1:
			after = before
		var across := (before + after).orthogonal()
		across /= maxf(.4, across.length_squared() * .5)
		var w := width if tip < 0. else lerpf(width, tip, float(i) / (n - 1))
		a.append(run[i] + across * w * .5)
		b.append(run[i] - across * w * .5)
	band(a, b, paint)


func box(x: float, y: float, w: float, h: float, paint, soft := 0.) -> void:
	shape(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]), paint, soft)


func disc(at: Vector2, radius: float, paint, ratio := 1., sides := 0, turn := 0.) -> void:
	var n := sides if sides else clampi(int(radius * 1.3) + 10, 12, 48)
	var ring := PackedVector2Array()
	for i in n:
		ring.append(at + Vector2(radius, 0.).rotated(turn + TAU * i / n) * Vector2(1., ratio))
	shape(ring, paint)


func diamond(at: Vector2, w: float, h: float, paint) -> void:
	shape(PackedVector2Array([at - Vector2(0., h), at + Vector2(w, 0.), at + Vector2(0., h), at - Vector2(w, 0.)]), paint)


## A large smooth ground colour. Corners run clockwise from the top left.
func wash(area: Rect2, corners: Array, nx := 8, ny := 6) -> void:
	var first := _v.size()
	for j in ny + 1:
		for i in nx + 1:
			var u := float(i) / nx
			var v := float(j) / ny
			var top: Tone = corners[0].to(corners[1], u)
			_corner(area.position + area.size * Vector2(u, v), top.to(corners[3].to(corners[2], u), v), Vector2.ZERO, 0., 1.)
	for j in ny:
		for i in nx:
			var p := first + j * (nx + 1) + i
			_ix.append_array([p, p + 1, p + nx + 1, p + 1, p + nx + 2, p + nx + 1])


## A smooth ground colour from a function of place, for falloffs that no
## straight gradient can follow.
func field(area: Rect2, nx: int, ny: int, paint: Callable, top := Callable(), foot := Callable()) -> void:
	var first := _v.size()
	for j in ny + 1:
		for i in nx + 1:
			var p := area.position + area.size * Vector2(float(i) / nx, float(j) / ny)
			if top.is_valid() or foot.is_valid():
				# The upper and lower edges may follow lines of their own.
				var from: float = top.call(p.x) if top.is_valid() else area.position.y
				var to: float = foot.call(p.x) if foot.is_valid() else area.end.y
				p.y = lerpf(from, to, float(j) / ny)
			_corner(p, paint.call(p), Vector2.ZERO, 0., 1.)
	for j in ny:
		for i in nx:
			var q := first + j * (nx + 1) + i
			_ix.append_array([q, q + 1, q + nx + 1, q + 1, q + nx + 2, q + nx + 1])


## Any outline, filled from a function of place: what a brush does inside a cut
## edge. `grain` is how finely the colour is followed.
func spread(outline, grain: float, paint: Callable) -> void:
	var poly: PackedVector2Array = pts(outline) if outline is Array else outline
	var box_ := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		box_ = box_.expand(q)
	var nx := maxi(1, ceili(box_.size.x / grain))
	var ny := maxi(1, ceili(box_.size.y / grain))
	var step := box_.size / Vector2(nx, ny)
	var out := _miters(poly)
	for j in ny:
		for i in nx:
			var a := box_.position + step * Vector2(i, j)
			var tile := PackedVector2Array([a, a + Vector2(step.x, 0.), a + step, a + Vector2(0., step.y)])
			for piece in Geometry2D.intersect_polygons(tile, poly):
				var tris := Geometry2D.triangulate_polygon(piece)
				if tris.is_empty():
					continue
				var first := _v.size()
				for q in piece:
					_corner(q, paint.call(q), _outward(poly, out, q) * -.5, 0., 1.)
				for t in tris:
					_ix.append(first + t)
	# The cut edge is feathered like any other.
	var run := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var n := maxi(1, ceili(a.distance_to(b) / grain))
		for k in n:
			run.append(a.lerp(b, float(k) / n))
	var miters := _miters(run)
	var at := _v.size()
	var n := run.size()
	for i in n:
		_corner(run[i], paint.call(run[i]), miters[i] * -.5, 0., 1.)
	for i in n:
		_corner(run[i], paint.call(run[i]), miters[i] * .5, 0., 0.)
	for i in n:
		var j := (i + 1) % n
		_ix.append_array([at + i, at + j, at + n + i, at + j, at + n + j, at + n + i])


## The way out from a place on an outline, or nothing for one that's inside it.
static func _outward(poly: PackedVector2Array, out: PackedVector2Array, at: Vector2) -> Vector2:
	var n := poly.size()
	for i in n:
		if at.distance_squared_to(poly[i]) < .0004:
			return out[i]
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var run := b - a
		var t := (at - a).dot(run) / maxf(.000001, run.length_squared())
		if t > 0. and t < 1. and at.distance_squared_to(a + run * t) < .0004:
			var side := Vector2(run.y, -run.x).normalized()
			return side if side.dot(out[i]) > 0. else -side
	return Vector2.ZERO


## A soft pool of light or dark. It is full in the middle and gone at the rim.
func glow(at: Vector2, radius: float, paint: Tone, ratio := 1., strength := 1., turn := 0.) -> void:
	if not mask.is_empty():
		return
	var sides := 32
	var rings := 7
	var first := _v.size()
	for r in rings + 1:
		var t := float(r) / rings
		var a := (1. - t * t)
		a = a * a * strength
		for i in sides:
			var p := Vector2(radius * t, 0.).rotated(TAU * i / sides) * Vector2(1., ratio)
			_corner(at + p.rotated(turn), paint, Vector2.ZERO, 0., a)
	for r in rings:
		for i in sides:
			var j := (i + 1) % sides
			var p := first + r * sides + i
			var q := first + r * sides + j
			_ix.append_array([p, q, p + sides, q, q + sides, p + sides])


## One dry stroke of the brush. It's fullest a third of the way along and gone
## at both ends and both sides.
func stroke(a: Vector2, b: Vector2, wide: float, paint: Tone, much := .5) -> void:
	if not mask.is_empty():
		return
	var side := (b - a).normalized().orthogonal() * wide * .5
	var first := _v.size()
	for t in [0., .14, .34, .7, 1.]:
		var full: float = [0., .7, 1., .75, 0.][[0., .14, .34, .7, 1.].find(t)]
		var at := a.lerp(b, t)
		_corner(at + side * (.4 + .6 * full), paint, Vector2.ZERO, 0., 0.)
		_corner(at, paint, Vector2.ZERO, 0., full * much)
		_corner(at - side * (.4 + .6 * full), paint, Vector2.ZERO, 0., 0.)
	for i in 4:
		var q := first + i * 3
		_ix.append_array([q, q + 3, q + 1, q + 3, q + 4, q + 1, q + 1, q + 4, q + 2, q + 4, q + 5, q + 2])


## Dry strokes all over a shape, paler and darker than the paint they lie on. They
## lean the way the arm swings and never cross the shape's edge.
func brush(outline, paint: Callable, count: int, seed_: int, turn: float, wide := 22., much := .5, by := .09) -> void:
	var poly: PackedVector2Array = pts(outline) if outline is Array else outline
	var area := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		area = area.expand(q)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var left := count
	for n in count * 6:
		if left == 0:
			break
		var mid := area.position + area.size * Vector2(rng.randf(), rng.randf())
		var w := wide * rng.randf_range(.45, 1.2)
		var run := Vector2.from_angle(turn + rng.randf_range(-.16, .16)) * w * rng.randf_range(1.6, 3.6)
		var side := run.normalized().orthogonal() * w * .5
		var inside := true
		for q in [mid - run, mid + run, mid - run * .5 + side, mid - run * .5 - side, mid + run * .4 + side, mid + run * .4 - side]:
			inside = inside and Geometry2D.is_point_in_polygon(q, poly)
		if not inside:
			continue
		left -= 1
		var ink: Tone = paint.call(mid)
		stroke(mid - run, mid + run, w, ink.dim(1. + by * (1. if rng.randf() < .58 else -1.) * rng.randf_range(.6, 1.3)), much * rng.randf_range(.5, 1.))


## The run of the wood: strokes paler and darker than the paint they lie on.
## They go from the quad's left side to its right one.
func grain(quad, paint, count: int, seed_: int, much := .42, wide := 2.4) -> void:
	var q: PackedVector2Array = pts(quad) if quad is Array else quad
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in count:
		var v := (i + rng.randf_range(.2, .8)) / count
		var from := maxf(.01, rng.randf_range(-.12, .68))
		var to := minf(.99, from + rng.randf_range(.22, .6))
		var a := q[0].lerp(q[1], from).lerp(q[3].lerp(q[2], from), v)
		var b := q[0].lerp(q[1], to).lerp(q[3].lerp(q[2], to), v + rng.randf_range(-.03, .03))
		var ink: Tone = paint.at((a + b) * .5) if paint is Ramp else paint
		stroke(a, b, wide * rng.randf_range(.6, 1.35), ink.dim(1.34 if rng.randf() < .55 else .66), much * rng.randf_range(.45, 1.))


## A panel with an opening in the middle of each cell, for screens. `hole`
## runs round the opening, starting at its top.
func cell(area: Rect2, hole: PackedVector2Array, paint) -> void:
	var n := hole.size()
	var inks := _inks(paint, 1)
	var ring := PackedVector2Array()
	for p in hole:
		# Out from the opening to the edge of the cell along the same ray.
		var mid := area.get_center()
		var d := p - mid
		var reach := minf(
			area.size.x * .5 / maxf(.0001, absf(d.x)), area.size.y * .5 / maxf(.0001, absf(d.y))
		)
		ring.append(mid + d * reach)
	var corners := PackedVector2Array([
		area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)
	])
	# Walk the border, adding the cell's corners between the rays they fall in.
	var first := _v.size()
	for i in n:
		_corner(hole[i], inks[0], Vector2.ZERO, 0., 1.)
	for i in n:
		_corner(ring[i], inks[0], Vector2.ZERO, 0., 1.)
	for i in n:
		var j := (i + 1) % n
		_ix.append_array([first + i, first + n + i, first + n + j, first + i, first + n + j, first + j])
		for corner in corners:
			if _between(area.get_center(), ring[i], ring[j], corner):
				var k := _v.size()
				_corner(corner, inks[0], Vector2.ZERO, 0., 1.)
				_ix.append_array([first + n + i, k, first + n + j])
	# Feather into the opening.
	var miters := _miters(hole)
	for i in n:
		_corner(hole[i], inks[0], -miters[i] * .5, 0., 0.)
	var fringe := _v.size() - n
	for i in n:
		var j := (i + 1) % n
		_ix.append_array([first + i, first + j, fringe + i, first + j, fringe + j, fringe + i])


## A pierced screen between four corners (clockwise from the top left), with
## a diamond cut from every cell. The holes are real: what's behind shows.
func lattice(quad: PackedVector2Array, cols: int, rows: int, paint, open_w := .76, open_h := .86) -> void:
	for j in rows:
		for i in cols:
			var c := []
			for k in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var u := float(i + k[0]) / cols
				var v := float(j + k[1]) / rows
				c.append(quad[0].lerp(quad[1], u).lerp(quad[3].lerp(quad[2], u), v))
			var mid: Vector2 = (c[0] + c[1] + c[2] + c[3]) * .25
			var hole := PackedVector2Array([
				mid.lerp((c[0] + c[1]) * .5, open_h), mid.lerp((c[1] + c[2]) * .5, open_w),
				mid.lerp((c[2] + c[3]) * .5, open_h), mid.lerp((c[3] + c[0]) * .5, open_w)
			])
			var first := _v.size()
			var ink: Tone = paint.at(mid) if paint is Ramp else paint
			for q in c:
				_corner(q, ink, Vector2.ZERO, 0., 1.)
			var miters := _miters(hole)
			for k in 4:
				_corner(hole[k], ink, miters[k] * .5, 0., 1.)
			for k in 4:
				_corner(hole[k], ink, miters[k] * -.5, 0., 0.)
			for k in 4:
				var n := (k + 1) % 4
				# Corner k sits before side k, which holds the hole's point k.
				_ix.append_array([first + k, first + n, first + 4 + k])
				_ix.append_array([first + n, first + 4 + n, first + 4 + k])
				_ix.append_array([first + 4 + k, first + 4 + n, first + 8 + k, first + 4 + n, first + 8 + n, first + 8 + k])


## How far past a sharp corner its soft edge may reach.
const SHARP := 3.


static func _between(mid: Vector2, a: Vector2, b: Vector2, p: Vector2) -> bool:
	var u := (a - mid).cross(p - mid)
	var v := (p - mid).cross(b - mid)
	var w := (a - mid).cross(b - mid)
	return (u * w > 0. and v * w > 0.) and (p - mid).dot(a + b - 2. * mid) > 0.


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_CUSTOM0] = _k
	arrays[Mesh.ARRAY_INDEX] = _ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	)
	return out


func _inks(paint, n: int) -> Array:
	if paint is Array:
		if paint.size() != n:
			push_error("A shape has %d corners and %d tones" % [n, paint.size()])
		return paint
	var out := []
	out.resize(n)
	out.fill(paint)
	return out


func _laid(paint, poly: PackedVector2Array) -> Array:
	if paint is Ramp:
		var out := []
		for p in poly:
			out.append(paint.at(p))
		return out
	return _inks(paint, poly.size())


static func _miters(poly: PackedVector2Array) -> PackedVector2Array:
	var n := poly.size()
	var area := 0.
	for i in n:
		area += poly[i].cross(poly[(i + 1) % n])
	var turn := 1. if area > 0. else -1.
	var out := PackedVector2Array()
	for i in n:
		var a := (poly[i] - poly[(i + n - 1) % n]).normalized()
		var b := (poly[(i + 1) % n] - poly[i]).normalized()
		var m := Vector2(a.y + b.y, -a.x - b.x) * turn
		out.append(m.normalized() * minf(SHARP, 2. / maxf(.0001, m.length())))
	return out


func _corner(p: Vector2, ink: Tone, out: Vector2, soft: float, alpha: float) -> void:
	_v.append(place * p)
	_c.append(Color(ink.cool, ink.cool.a * alpha))
	_uv.append(Vector2(pack_paint(ink.warm), pack_give(ink.give)))
	_k.append(out.x)
	_k.append(out.y)
	_k.append(soft)
	_k.append(ink.moon)


func _emit(poly: PackedVector2Array, tris: PackedInt32Array, paint, soft: float) -> void:
	var n := poly.size()
	var inks := _laid(paint, poly)
	var miters := _miters(poly)
	if place.determinant() < 0.:
		# A mirrored placement turns the outline over.
		for i in n:
			miters[i] = Vector2(-miters[i].x, miters[i].y)
	var first := _v.size()
	for i in n:
		_corner(poly[i], inks[i], miters[i] * -.5, soft, 1.)
	for i in n:
		_corner(poly[i], inks[i], miters[i] * .5, soft, 0.)
	for i in tris:
		_ix.append(first + i)
	for i in n:
		var j := (i + 1) % n
		_ix.append_array([first + i, first + j, first + n + i, first + j, first + n + j, first + n + i])
