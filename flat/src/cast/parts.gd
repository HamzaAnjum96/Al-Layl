extends RefCounted
## Where each control point of a figure lives, and the paper cut to join them.
## A figure is a fixed set of meshes. Only its points move.

const COLS := 6
# Columns round the near half of a ring, from the left edge to the right.
const SIN: Array[float] = [-1., -.788, -.276, .342, .829, 1.]
const COS: Array[float] = [0., .616, .961, .940, .559, 0.]
# Which way each strip between two columns faces: across, and to the viewer.
const FACE: Array[Vector2] = [
	Vector2(-.946, .326), Vector2(-.559, .829), Vector2(.035, .999), Vector2(.616, .788), Vector2(.956, .292)
]

const NECK := 0
const SHOULDER := 6
const CHEST := 12
const WAIST := 18
const HIP := 24
const MID := 30
const HEM := 36
const LEG := 42             # two legs of eleven
const LEG_SIZE := 11
const ARM := 64             # two arms of twenty-one
const ARM_SIZE := 21
const SLEEVE := 6           # within an arm
const HAND := 12
const THROAT := 106
const HEAD := 110
const HEAD_SIZE := 14
const HAT := 124            # three rings
const EXTRA := 142
const COUNT := 256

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


## A polygon over control points, in outline order. `face` is the way it
## faces, `tris` overrides the fan.
static func cut(into: Cut, order: PackedInt32Array, ink: Ink, face := Vector2(0., 1.), tris := PackedInt32Array(), solid := true, inner := PackedInt32Array(), rims := PackedFloat32Array()) -> void:
	var n := order.size()
	var first := into.v.size()
	for side in 2:
		for i in n:
			into.v.append(Vector2.ZERO)
			into.c.append(Color(ink.moon, 1. if side == 0 else 0.))
			into.uv.append(Vector2(pack(ink.lamp), pack(ink.moon_off)))
			into.k0.append_array([order[i], order[(i + n - 1) % n], order[(i + 1) % n], -.5 if side == 0 else .5])
			into.k1.append_array([pack(ink.lamp_off), face.x, face.y, rims[i] if rims.size() else 0.])
	for i in inner:
		into.v.append(Vector2.ZERO)
		into.c.append(ink.moon)
		into.uv.append(Vector2(pack(ink.lamp), pack(ink.moon_off)))
		into.k0.append_array([i, i, i, 0.])
		into.k1.append_array([pack(ink.lamp_off), face.x, face.y, 0.])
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


## A strip between two runs of points that go the same way.
## `rim` leaves a sliver of the sheet below showing along the side away from
## the light, which is what parts a sleeve from the coat behind it.
static func strip(into: Cut, a: PackedInt32Array, b: PackedInt32Array, ink: Ink, face := Vector2(0., 1.), solid := true, rim := 0.) -> void:
	var n := a.size()
	var order := a.duplicate()
	for i in range(n - 1, -1, -1):
		order.append(b[i])
	var tris := PackedInt32Array()
	for i in n - 1:
		var q := 2 * n - 1 - i
		tris.append_array([i, i + 1, q, i + 1, q - 1, q])
	var rims := PackedFloat32Array()
	if rim > 0.:
		for i in 2 * n:
			rims.append(rim if i < n else -rim)
	cut(into, order, ink, face, tris, solid, PackedInt32Array(), rims)


## A sliver with its point first. The dark accents are all cut this way.
static func dart(into: Cut, at: int, ink: Ink, count := 3) -> void:
	cut(into, run(at, count), ink, Vector2(0., 1.), PackedInt32Array(), false)


static func run(from: int, count := COLS) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in count:
		out.append(from + i)
	return out


## Cloth hung between rings, top to bottom. The whole sheet goes down in the
## shaded paint first. Then one strip after another is laid from its own left
## edge right across to the far side, so no seam can open between two of them.
static func panel(into: Cut, rings: Array, ink: Ink) -> void:
	_sheet(into, rings, 0, ink.off(), Vector2(0., 1.), true)
	for i in COLS - 1:
		_sheet(into, rings, i, ink, FACE[i], false)


static func _sheet(into: Cut, rings: Array, from: int, ink: Ink, face: Vector2, solid: bool) -> void:
	var rows := rings.size()
	var last := COLS - 1
	var order := PackedInt32Array()
	for i in range(from, COLS):
		order.append(rings[0] + i)
	for r in range(1, rows - 1):
		order.append(rings[r] + last)
	for i in range(last, from - 1, -1):
		order.append(rings[rows - 1] + i)
	for r in range(rows - 2, 0, -1):
		order.append(rings[r] + from)
	# Corners in the middle of the sheet carry no edge.
	var place := {}
	for i in order.size():
		place[order[i]] = i
	var inner := PackedInt32Array()
	for r in range(1, rows - 1):
		for i in range(from + 1, last):
			place[rings[r] + i] = order.size() * 2 + inner.size()
			inner.append(rings[r] + i)
	var tris := PackedInt32Array()
	for r in rows - 1:
		for i in range(from, last):
			var a: int = place[rings[r] + i]
			var b: int = place[rings[r] + i + 1]
			var c: int = place[rings[r + 1] + i + 1]
			var d: int = place[rings[r + 1] + i]
			tris.append_array([a, b, d, b, c, d])
	cut(into, order, ink, face, tris, solid, inner)


## Every solid piece of a costume in one mesh, once for each of three lights.
## The shader throws each copy away from its light.
static func caster(cuts: Array) -> ArrayMesh:
	var all := Cut.new()
	for light in 3:
		for from in cuts:
			for piece in from.solids:
				var order: PackedInt32Array = piece[0]
				var tris: PackedInt32Array = piece[1]
				var inner: PackedInt32Array = piece[2]
				var n := order.size()
				var first := all.v.size()
				for side in 2:
					for i in n:
						_shade(all, order[i], order[(i + n - 1) % n], order[(i + 1) % n], -.5 if side == 0 else .5, light)
				for i in inner:
					_shade(all, i, i, i, 0., light)
				if tris.is_empty():
					for i in range(1, n - 1):
						all.ix.append_array([first, first + i, first + i + 1])
				else:
					for t in tris:
						all.ix.append(first + t)
				for i in n:
					var j := (i + 1) % n
					all.ix.append_array([first + i, first + j, first + n + i, first + j, first + n + j, first + n + i])
	return mesh(all)


static func _shade(into: Cut, i: int, before: int, after: int, side: float, light: int) -> void:
	into.v.append(Vector2.ZERO)
	into.c.append(Color(1., 1., 1., 0. if side > 0. else 1.))
	into.uv.append(Vector2.ZERO)
	into.k0.append_array([i, before, after, side])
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
