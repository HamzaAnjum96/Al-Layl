extends "res://src/ink.gd"
## Water breaks free of the sill and catches the light of its own window.
## Rings are on the near side of the curb, below the two traffic lanes.

const Breeze = preload("res://src/air/breeze.gd")
const P := preload("res://missions/new_york/projection.gd")
const Avenue := preload("res://missions/new_york/street_avenue.gd")
var _drift := Vector2.ZERO
var _entry_x := P.p(450., 658.).x
var _clock := 0.
var _rooms: Array
var _light := 1.
# Window glass sits behind the elevated line, unlike the near rain.
# Keep the hit spray in a separate paint pass at the window depth.
var spray := preload("res://src/ink.gd").new()
var _shocks := PackedVector3Array()
const RELEASE := .86


func _init() -> void:
	spray.draw.connect(_drain)


func reset() -> void:
	_shocks.clear()
	spray.hide()


func jar_sill(index: int, local_x: float, t: float) -> void:
	_shocks.append(Vector3(index, clampf(local_x, 4., 104.), t))


func _drain() -> void:
	# At the apex some drops are a fraction of a pixel long. Their
	# topology is known, so submit the triangles together without
	# triangulating tiny polygons in hotel coordinates on every frame.
	var points := PackedVector2Array()
	var triangles := PackedInt32Array()
	var tints := PackedColorArray()
	for hit in _shocks:
		var room = _rooms[int(hit.x)]
		var frame: Transform2D = room.get_parent().transform
		var color := Color("91b2dc")
		if room.lit:
			color = color.lerp(room.interior.spill, .27).lerp(Color("ffedcb"), .25)
		# The jolt travels along the ledge. Full beads leave the lip
		# early. Fine spray follows more slowly and catches the wind.
		for i in 21:
			var phase := fposmod(i * .618 + hit.y * .031, 1.)
			var x := lerpf(3., 105., phase)
			var t := _clock - hit.z - .0014 * absf(x - hit.y) - .024 * (i % 4)
			if t < 0. or t > .62:
				continue
			var force := 1. - .54 * smoothstep(0., 82., absf(x - hit.y))
			var speed := force * (9. + 31. * sin(4.62 * i))
			var edge := frame * V(x, 91.5)
			var push := Breeze.flow(_clock - t, edge.x) * 54.
			var drift := (x - hit.y) * t * .24 + t * t * push
			var drop := edge + V(drift, 245. * t * t - speed * t)
			# Long cool tails with just a pin of reflected colour at the tip.
			var trail := V(t * push * .08, 13. * t - speed * .023)
			var tail := drop - trail
			var alpha := force * (1. - smoothstep(.24, .60, t))
			var side := trail.orthogonal().normalized() * (.14 + .09 * sin(i * 5.4))
			var base := points.size()
			points.append(drop + side)
			points.append(tail)
			points.append(drop - side)
			triangles.append(base)
			triangles.append(base + 1)
			triangles.append(base + 2)
			var lit := Color(color, .76 * alpha)
			tints.append(lit)
			tints.append(Color(color, 0.))
			tints.append(lit)
			if i % 3 == 1:
				spray.draw_circle(drop, .26, Color(color, alpha * .79), true, -1, true)
				spray.glass_glint(drop, 3.1, Color(color, alpha * .21))
	if not triangles.is_empty():
		RenderingServer.canvas_item_add_triangle_array(spray.get_canvas_item(), triangles, points, tints)


func present(t: float, rooms: Array, light: float, drift: Vector2) -> void:
	_drift = drift
	_clock = t
	_rooms = rooms
	_light = light
	while not _shocks.is_empty() and t - _shocks[0].z > RELEASE:
		_shocks.remove_at(0)
	spray.visible = not _shocks.is_empty()
	if spray.visible:
		spray.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var cool := Color("839ed6")
	var gold := Color("ffe2a3")
	for room in _rooms:
		var id: int = room.index
		var rate := .288 + .036 * (id % 8)
		var cycle := _clock * rate + id * .714
		var t := fposmod(cycle, 1.) / rate
		if t > .83:
			continue
		var edge: Vector2 = (
			room.get_parent().transform
			* V(2. + fposmod(float(id) * .456 + floorf(cycle) * .39, 1.) * 103., 91.5)
		)
		var color: Color = room.interior.spill.lerp(gold, .47) if room.lit else cool
		var u := smoothstep(.0, .44, t)
		var delta := maxf(0., t - .44)
		var push := Breeze.flow(_clock - t, edge.x) * delta * 27.
		var at := edge + V(push * delta, u * .42 + 125. * delta * delta)
		var power := .82 * u * (1. - smoothstep(.47, .82, t))
		var drop := Color(color, power)
		draw_line(at, at - V(push * .054, u * .92 + delta * 7.), drop, .39, true)
		draw_circle(at, .47, drop, true, -1., true)
		if room.lit:
			glass_glint(edge, 9., Color(color, power * .61))
	for i in 52:
		var phase := _clock * (.88 + i % 3 * .2) + i * .62
		var t := fposmod(phase, 1.)
		if t > .59:
			continue
		var x := (
			Avenue.WEST + fposmod(i * 63.43 + floorf(phase) * 165.22, Avenue.EAST - Avenue.WEST)
		)
		var y := 844. + fposmod(i * 37.46 + floorf(phase) * 18.54, 39.)
		var warmth := _light * (1. - smoothstep(.0, 198., absf(x - _entry_x)))
		var c := cool.lerp(gold, warmth)
		draw_set_transform(P.project(V(x, y), _drift), 0., V(1, .12))
		draw_arc(
			Vector2.ZERO,
			3. + t * 23.,
			i * .57,
			i * .57 + 4.,
			12,
			Color(c, .58 * (1. - smoothstep(.0, .59, t))),
			.88,
			true
		)
		if t < .22:
			draw_line(V(0, -17. + 68. * t), V(1, 1), Color(c, .64 - 2. * t), 1., true)
	draw_set_transform(Vector2.ZERO)
