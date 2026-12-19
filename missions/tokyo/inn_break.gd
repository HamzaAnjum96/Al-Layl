extends "res://src/batch/plane.gd"
## Drawn only after two rounds perforate one sheet. Surviving slivers grip
## the top channel. The rest fall and stay on that window's own sill.
var birth := 0.
var age := 0.
var _width := 0.
var _height := 0.
var _chip: Array[Vector4] = []
var _spill := Color.WHITE
var _release := PackedFloat32Array()
var _land := PackedFloat32Array()
var _exposure := PackedFloat32Array()


func set_up(pane: Rect2, hit: Vector2, t: float, ink: Color) -> void:
	position = pane.position
	birth = t
	_width = pane.size.x
	_height = pane.size.y - 4.
	_spill = ink
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(hit)
	for i in clampi(ceili(_width * .29), 16, 52):
		var x := rng.randf_range(3., _width - 3.)
		var y := rng.randf_range(1., _height - 6.)
		var side := signf(x - hit.x + position.x)
		var size := rng.randf_range(.6, 2.7)
		_chip.append(Vector4(x, y, side * rng.randf_range(3., 34.), size))
		# Fracture spreads outwards from the hit. Solve the contact
		# time once so the bounce stays repeatable through a pause.
		_release.append(minf(.096, (position + V(x,y)).distance_to(hit) * .00052))
		var lift := size * 12.
		_land.append((lift + sqrt(lift * lift + 1296. * (_height - 2. - y))) / 648.)
		_exposure.append(1.)


# Both the first fracture and the fragments left after the second shot
# sample the local lamps. A late power cut can still darken a settled shard.
static func exposure(x: float, lamps: Array, power: PackedFloat32Array, row: int) -> float:
	var strength := 0.
	for j in range(row * 3, row * 3 + 3):
		var dx := absf(x - lamps[j].get_center().x)
		# The office blind cuts off the laundry strip.
		if row == 2 and (x > 1350.) != (j == 8):
			continue
		strength += power[j] * (1. - smoothstep(28., 166., dx))
	return minf(1., strength)


func relight(lamps: Array, power: PackedFloat32Array, row: int, offset: float) -> void:
	for i in _chip.size():
		_exposure[i] = exposure(position.x + _chip[i].x - offset, lamps, power, row)
	queue_redraw()


func present(t: float) -> void:
	if age >= 1.03:
		return
	age = maxf(0., t - birth)
	queue_redraw()


func _paint_plane() -> void:
	var moon := Color("a7d2ff")
	for i in _chip.size():
		var shard := _chip[i]
		var a := maxf(0., age - _release[i])
		var size := shard.w
		var pos := clampf(shard.x + shard.z * minf(a, _land[i]+.13), 4., _width - 4.)
		var key := _exposure[i]
		var face := moon.lerp(_spill, key * float(i % 3) / 2.)
		face = face.lerp(Color("58709e"), .56 * (1.-key))
		var after := a - _land[i]
		if after < .13:
			var down := shard.y + 324. * a * a - a * size * 12.
			if after > 0.:
				down = _height - 2. - 980. * after * (.13 - after)
			var turn := a * shard.z + i
			var axis := Vector2.from_angle(turn * .54) * size
			var normal := axis.orthogonal() * cos(turn)
			var centre := V(pos,clampf(down, 3., _height - 2.))
			var first := centre - axis * 2.
			var second := centre + axis + normal * 1.45
			var third := centre + axis - normal * .86
			var glint := pow(absf(cos(turn + .39)), 16.)
			var rim := face.lerp(Color.WHITE, (.34 + .56 * key) * glint)
			if absf(cos(turn)) > .06:
				shade_shape(
					PackedVector2Array([first, second, third]),
					PackedColorArray([Color(rim, .63), Color(face, .11), Color(face, .31)])
				)
			l(Color(rim, .41 + .57 * glint), [first.x, first.y, second.x, second.y], .59)
		else:
			var y := _height - (i % 3) * .6
			p(Color(face, .46), [pos - 3., y, pos + size, y - size * 1.5, pos + 3., y + .5])
			l(Color(face, .72), [pos - 3., y, pos + size, y - size * 1.5], .37)
		if i % 3 == 0:
			var x := shard.x
			p(Color(face, .23), [x - 3., 1., x + 2., size * 4., x + 3., 1.])
			l(Color(face, .59), [x - 3., 1., x + 2., size * 4.], .39)
