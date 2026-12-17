@tool
extends "res://src/ink.gd"
## Static, independently moving planes. Keep the vector paths at full quality
## through the scope, but send adjacent colored faces as one indexed command.
## Build once on redraw. A change of local transform, texture or stroke style
## closes the current run, so translucent shapes still composite in paint order.
##
## For a new layer, implement _paint_plane(), use place() for local poses,
## and call _flush() before any raw CanvasItem draw commands.
const FEATHER := 1.25
const SEGMENTS := 64
var _xy := PackedVector2Array()
var _tints := PackedColorArray()
var _tri := PackedInt32Array()


func _draw() -> void:
	_paint_plane()
	_flush()


func _paint_plane() -> void:
	pass


func _flush() -> void:
	if _tri.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tri, _xy, _tints)
	_xy = PackedVector2Array()
	_tints = PackedColorArray()
	_tri = PackedInt32Array()


func place(at: Vector2, angle := 0., stretch := Vector2.ONE) -> void:
	_flush()
	draw_set_transform(at, angle, stretch)


func place_matrix(pose: Transform2D) -> void:
	_flush()
	draw_set_transform_matrix(pose)


func glow(v: Vector2, r: float, c: Variant, ratio := 1.) -> void:
	_flush()
	super(v, r, c, ratio)


func _add_indices(local: PackedInt32Array) -> void:
	var base := _xy.size()
	for index in local:
		_tri.append(base + index)


func fill_shape(poly: PackedVector2Array, tint: Color) -> void:
	var triangles := Geometry2D.triangulate_polygon(poly)
	if triangles.is_empty():
		_flush()
		super(poly, tint)
		return
	_add_indices(triangles)
	_xy.append_array(poly)
	for i in poly.size():
		_tints.append(tint)


func shade_shape(poly: PackedVector2Array, colors: PackedColorArray) -> void:
	var triangles := Geometry2D.triangulate_polygon(poly)
	if triangles.is_empty():
		_flush()
		super(poly, colors)
		return
	_add_indices(triangles)
	_xy.append_array(poly)
	_tints.append_array(colors)


func box(c: Variant, x: float, y: float, w: float, h: float) -> void:
	var tint := paint(c)
	_add_indices(PackedInt32Array([0, 1, 2, 2, 1, 3]))
	_xy.append_array(PackedVector2Array([V(x, y), V(x + w, y), V(x, y + h), V(x + w, y + h)]))
	for i in 4:
		_tints.append(tint)


func stroke(points: PackedVector2Array, tint: Color, width: float) -> void:
	_flush()
	draw_polyline(points, tint, width, true)


func l(c: Variant, a: Array, w := 1.5) -> void:
	if a.size() != 4 or w <= 0.:
		stroke(pts(a), paint(c), w)
		return
	# A solid strip surrounded by a feathered border. Each corner's
	# diagonal runs from the solid strip to the outermost vertex.
	var x := V(a[0], a[1])
	var y := V(a[2], a[3])
	var line := (y - x).normalized()
	var offset := line.orthogonal() * w * .5
	var tint := paint(c)
	var cap := line * FEATHER * minf(1., w)
	var side := cap.orthogonal()
	_add_indices(PackedInt32Array([0, 1, 2, 2, 3, 0]))
	_xy.append_array(PackedVector2Array([x - offset, x + offset, y + offset, y - offset]))
	for i in 4:
		_tints.append(tint)
	_rim(_xy.size() - 4, PackedVector2Array([-cap, side, cap, -side]))


# Fill the four side strips and the four outside corners with alpha falloff.
func _rim(inner: int, edges: PackedVector2Array) -> void:
	var tint := Color(_tints[inner], 0.)
	var base := _xy.size()
	for j in 4:
		var a := inner + j
		var b := inner + (j + 1) % 4
		var p0 := base + j * 3
		var q := base + ((j + 1) % 4) * 3
		var start := _xy[a] + edges[j]
		_xy.append_array(PackedVector2Array([start + edges[(j + 3) % 4], start, _xy[b] + edges[j]]))
		for k in 3:
			_tints.append(tint)
		_tri.append_array(
			PackedInt32Array([a, p0, p0 + 1, a, p0 + 1, b, b, p0 + 1, p0 + 2, b, p0 + 2, q])
		)


func dot(c: Variant, x: float, y: float, r: float) -> void:
	# Triangles for the core and the transparent outer ring share a rim.
	var center := _xy.size()
	var tint := paint(c)
	var origin := V(x, y)
	_xy.append(origin)
	_tints.append(tint)
	var border := FEATHER * (r if r < .5 else 1.)
	for i in SEGMENTS:
		var spoke := Vector2.from_angle(TAU * i / SEGMENTS)
		var j := center + 1 + i * 2
		var k := center + 1 + ((i + 1) % SEGMENTS) * 2
		_xy.append(origin + spoke * r)
		_xy.append(origin + spoke * (r + border))
		_tints.append(tint)
		_tints.append(Color(tint, 0.))
		_tri.append_array(PackedInt32Array([center, j, k, j, j + 1, k, k, j + 1, k + 1]))
