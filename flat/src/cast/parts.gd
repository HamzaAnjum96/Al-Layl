extends RefCounted
## Where each control point of a figure lives, and the paper cut to join them.
## A figure is a fixed set of meshes. Only its points move.

const COLS := 6
# Columns round the near half of a ring, from the left edge to the right.
const SIN: Array[float] = [-1., -.788, -.276, .342, .829, 1.]
const COS: Array[float] = [0., .616, .961, .940, .559, 0.]

const NECK := 0
const SHOULDER := 6
const CHEST := 12
const WAIST := 18
const HIP := 24
const MID := 30
const HEM := 36
const LEG := 42             # two legs of eleven
const LEG_SIZE := 11
const ARM := 64             # two arms of thirty
const ARM_SIZE := 28
const SLEEVE := 6           # within an arm: three round the shoulder, then pairs down it
const FOLD_IN := 15         # where the sleeve's shaded side begins, at the elbow and cuff
const HAND := 19
const THROAT := 120
const HEAD := 124
const HEAD_SIZE := 16
const HAT := 140
const HAT_SIZE := 12
const CREASE := 152         # two folds in the hat
const TERM := 158           # where the light ends on the body: seven to the right, seven to the left
const FOOT := 172           # the hem's own corners inside that shade, two a side
const CAST := 176           # each arm's shadow across the body
const EXTRA := 184
const COUNT := 288

enum Layer { ARM_LEFT, ARM_RIGHT, CORE, TOP }


## Four paints: by moon and by lamp, on the lit side and off it.
class Ink:
	var moon: Color
	var moon_off: Color
	var lamp: Color
	var lamp_off: Color

	func _init(moon_: String, moon_off_: String, lamp_: String, lamp_off_: String) -> void:
		moon = Color(moon_)
		moon_off = Color(moon_off_)
		lamp = Color(lamp_)
		lamp_off = Color(lamp_off_)

	## The same cloth with its shaded paint on both sides.
	func off() -> Ink:
		var out := Ink.new("#000", "#000", "#000", "#000")
		out.moon = moon_off
		out.moon_off = moon_off
		out.lamp = lamp_off
		out.lamp_off = lamp_off
		return out


## One layer's growing mesh.
class Cut:
	var v := PackedVector2Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var k0 := PackedFloat32Array()
	var k1 := PackedFloat32Array()
	var ix := PackedInt32Array()
	var solids: Array = []       # what throws a shadow: outline, triangles, inner corners


static func pack(c: Color) -> float:
	return float(c.r8 * 65536 + c.g8 * 256 + c.b8)


## A polygon over control points, in outline order. `tris` overrides the fan.
## `spans` names two points for each corner. As they close up the piece fades,
## so a shadow with no width leaves no line behind.
static func cut(into: Cut, order: PackedInt32Array, ink: Ink, tris := PackedInt32Array(), solid := true, inner := PackedInt32Array(), spans := PackedInt32Array()) -> void:
	var n := order.size()
	var first := into.v.size()
	for side in 2:
		for i in n:
			into.v.append(Vector2.ZERO)
			into.c.append(Color(ink.moon, 1. if side == 0 else 0.))
			into.uv.append(Vector2(pack(ink.lamp), pack(ink.moon_off)))
			into.k0.append_array([order[i], order[(i + n - 1) % n], order[(i + 1) % n], -.5 if side == 0 else .5])
			into.k1.append_array([pack(ink.lamp_off), spans[i * 2] if spans.size() else 0, spans[i * 2 + 1] if spans.size() else 0, 0.])
	for i in inner:
		into.v.append(Vector2.ZERO)
		into.c.append(ink.moon)
		into.uv.append(Vector2(pack(ink.lamp), pack(ink.moon_off)))
		into.k0.append_array([i, i, i, 0.])
		into.k1.append_array([pack(ink.lamp_off), 0., 0., 0.])
	if tris.is_empty():
		for i in range(1, n - 1):
			into.ix.append_array([first, first + i, first + i + 1])
	else:
		for t in tris:
			into.ix.append(first + t)
	for i in n:
		var j := (i + 1) % n
		into.ix.append_array([first + i, first + j, first + n + i, first + j, first + n + j, first + n + i])
	if solid:
		into.solids.append([order, tris, inner])


## A strip between two runs of points that go the same way. A `thin` one may
## close completely.
static func strip(into: Cut, a: PackedInt32Array, b: PackedInt32Array, ink: Ink, solid := true, thin := false) -> void:
	var n := a.size()
	var order := a.duplicate()
	for i in range(n - 1, -1, -1):
		order.append(b[i])
	var tris := PackedInt32Array()
	for i in n - 1:
		var q := 2 * n - 1 - i
		tris.append_array([i, i + 1, q, i + 1, q - 1, q])
	var spans := PackedInt32Array()
	if thin:
		for i in 2 * n:
			var k := i if i < n else 2 * n - 1 - i
			spans.append_array([a[k], b[k]])
	cut(into, order, ink, tris, solid, PackedInt32Array(), spans)


## A sliver with its point first. The dark accents are all cut this way.
static func dart(into: Cut, at: int, ink: Ink, count := 3) -> void:
	var spans := PackedInt32Array()
	for i in count:
		spans.append_array([at + 1, at + count - 1])
	cut(into, run(at, count), ink, PackedInt32Array(), false, PackedInt32Array(), spans)


static func run(from: int, count := COLS) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in count:
		out.append(from + i)
	return out


## Cloth hung between rings, top to bottom: one flat sheet, then the side the
## light misses. That side has one straight-cut edge, and it slides round the
## body as the light moves.
static func garment(into: Cut, rings: Array, ink: Ink) -> void:
	panel(into, rings, ink)
	var dark := ink.off()
	for side in 2:
		var edge := PackedInt32Array()
		var term := PackedInt32Array()
		for r in rings:
			edge.append(int(r) + (COLS - 1 if side == 0 else 0))
			term.append(TERM + side * 7 + int(r) / COLS)
		if rings[-1] == HEM:
			# Down to the hem's own corners, so none of the lit paint shows below.
			edge.append(FOOT + side * 2 + 1)
			term.append(FOOT + side * 2)
		if side == 0:
			strip(into, edge, term, dark, false, true)
		else:
			strip(into, term, edge, dark, false, true)


static func panel(into: Cut, rings: Array, ink: Ink) -> void:
	_sheet(into, rings, ink)


static func _sheet(into: Cut, rings: Array, ink: Ink) -> void:
	var rows := rings.size()
	var last := COLS - 1
	var order := PackedInt32Array()
	for i in COLS:
		order.append(rings[0] + i)
	for r in range(1, rows - 1):
		order.append(rings[r] + last)
	for i in range(last, -1, -1):
		order.append(rings[rows - 1] + i)
	for r in range(rows - 2, 0, -1):
		order.append(rings[r])
	# Corners in the middle of the sheet carry no edge.
	var place := {}
	for i in order.size():
		place[order[i]] = i
	var inner := PackedInt32Array()
	for r in range(1, rows - 1):
		for i in range(1, last):
			place[rings[r] + i] = order.size() * 2 + inner.size()
			inner.append(rings[r] + i)
	var tris := PackedInt32Array()
	for r in rows - 1:
		for i in last:
			var a: int = place[rings[r] + i]
			var b: int = place[rings[r] + i + 1]
			var c: int = place[rings[r + 1] + i + 1]
			var d: int = place[rings[r + 1] + i]
			tris.append_array([a, b, d, b, c, d])
	cut(into, order, ink, tris, true, inner)


## Every solid piece of a costume in one mesh, once for each of three lights.
## The shader throws each copy away from its light. A thrown piece can come out
## turned over or drawn into a sliver, so its edges carry a soft ridge that
## works from either side.
static func caster(cuts: Array, lights: int) -> ArrayMesh:
	var all := Cut.new()
	for light in lights:
		for from in cuts:
			for piece in from.solids:
				var order: PackedInt32Array = piece[0]
				var tris: PackedInt32Array = piece[1]
				var inner: PackedInt32Array = piece[2]
				var n := order.size()
				var first := all.v.size()
				for i in n:
					shade_corner(all, order[i], order[i], order[i], 0., light)
				if tris.is_empty():
					for i in range(1, n - 1):
						all.ix.append_array([first, first + i, first + i + 1])
				else:
					# Middle corners were numbered after two rounds of the outline.
					for t in tris:
						all.ix.append(first + (t if t < n else t - n))
				for i in inner:
					shade_corner(all, i, i, i, 0., light)
				for i in n:
					shade_edge(all, order[i], order[(i + 1) % n], light)
	return mesh(all)


## One soft ridge along an edge. Every edge has its own, so a sharp tip can't
## pull the softness out of its neighbours.
static func shade_edge(into: Cut, a: int, b: int, light: int) -> void:
	var at := into.v.size()
	for side in [-1., 0., 1.]:
		shade_corner(into, a, a, b, side, light)
		shade_corner(into, b, a, b, side, light)
	into.ix.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2, at + 2, at + 3, at + 4, at + 3, at + 5, at + 4])


static func shade_corner(into: Cut, i: int, a: int, b: int, side: float, light: int) -> void:
	into.v.append(Vector2.ZERO)
	into.c.append(Color(1., 1., 1., 0. if side != 0. else 1.))
	into.uv.append(Vector2.ZERO)
	into.k0.append_array([i, a, b, side])
	into.k1.append_array([light, 0., 0., 0.])


static func mesh(from: Cut) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = from.v
	arrays[Mesh.ARRAY_COLOR] = from.c
	arrays[Mesh.ARRAY_TEX_UV] = from.uv
	arrays[Mesh.ARRAY_CUSTOM0] = from.k0
	arrays[Mesh.ARRAY_CUSTOM1] = from.k1
	arrays[Mesh.ARRAY_INDEX] = from.ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		| Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	)
	return out
