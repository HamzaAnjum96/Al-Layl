extends "res://src/batch/plane.gd"
## Drawn only after two rounds perforate one sheet. Surviving slivers grip
## the top channel. The rest fall and stay on that window's own sill.
var birth := 0.
var age := 0.
var _width := 0.
var _height := 0.
var _chip: Array[Vector4] = []
var _spill := Color.WHITE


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
		_chip.append(Vector4(x, y, side * rng.randf_range(3., 34.), rng.randf_range(.6, 2.7)))


func present(t: float) -> void:
	if age >= 1.03:
		return
	age = maxf(0., t - birth)
	queue_redraw()


func _paint_plane() -> void:
	var moon := Color("a7d2ff")
	for i in _chip.size():
		var shard := _chip[i]
		var a := maxf(0., age - .014 * float(i % 8))
		var size := shard.w
		var pos := clampf(shard.x + shard.z * minf(a, .59), 4., _width - 4.)
		var lift := a * size * 12.
		var down := shard.y + 324. * a * a - lift
		var face := moon.lerp(_spill, float(i % 3) / 3.)
		var tip := sin(a * shard.z + i)
		if down < _height - 2.:
			var edge := 2.4 * size * tip
			p(
				Color(face, .3),
				[pos - size, down - 5., pos + edge, down + 3., pos + size, down - 1.]
			)
			l(
				Color(face, .4 + .56 * tip * tip),
				[pos - size, down - 5., pos + edge, down + 3.],
				.58
			)
		else:
			var y := _height - (i % 3) * .6
			p(Color(face, .46), [pos - 3., y, pos + size, y - size * 1.5, pos + 3., y + .5])
			l(Color(face, .72), [pos - 3., y, pos + size, y - size * 1.5], .37)
		if i % 3 == 0:
			var x := shard.x
			p(Color(face, .23), [x - 3., 1., x + 2., size * 4., x + 3., 1.])
			l(Color(face, .59), [x - 3., 1., x + 2., size * 4.], .39)
