extends RefCounted
## The mark a round leaves, by what it went into.
const Paper := preload("res://src/paint/paper.gd")


static func of(what: String, seed: int) -> Paper:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var p := Paper.new()
	match what:
		"stone":
			# Plaster comes away round the hole, with a crack or two.
			p.shape(_ring(rng, 5.6, 8, .35), Paper.tone("#aab2f2"))
			p.shape(_ring(rng, 3.7, 7, .3), Paper.tone("#5863c4"))
			_cracks(p, rng, 3, 4., 13., Paper.tone("#2a368f"))
			p.shape(_ring(rng, 1.9, 6, .2), Paper.tone("#141b58"))
		"wood":
			# Splinters stand up along the grain.
			for side: float in [-1., 1.]:
				var l := rng.randf_range(6., 10.) * side
				p.shape([.0, -1.5, l, rng.randf_range(-1.6, -.4), l * .5, .4], Paper.tone("#a06a9c"))
				p.shape([.0, .4, l * .8, rng.randf_range(.8, 1.8), l * .4, 1.8], Paper.tone("#7b4a83"))
			p.shape(_ring(rng, 2.3, 6, .25), Paper.tone("#150c30"))
		"cloth":
			# Four flaps, and the light behind.
			p.shape([-1.4, -4.6, 1., -1.2, 5.2, .4, 1.4, 1.6, .4, 5.6, -1.4, 1.4, -5., -.2, -1.6, -1.4], Paper.tone("#8a58c8", "#ffb35c", Paper.CAFE))
			p.shape([-.9, -1.1, 1., -.8, .9, 1., -1., .9], Paper.tone("#140e3c", "#ffe0a4", Paper.CAFE))
	return p


static func _ring(rng: RandomNumberGenerator, r: float, n: int, rough: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(Vector2(r * rng.randf_range(1. - rough, 1. + rough), 0.).rotated(TAU * (i + rng.randf_range(-.25, .25)) / n))
	return out


static func _cracks(p: Paper, rng: RandomNumberGenerator, n: int, from: float, to: float, ink: Paper.Tone) -> void:
	var turn := rng.randf() * TAU
	for i in n:
		var a := turn + TAU * (i + rng.randf_range(-.2, .2)) / n
		var l := rng.randf_range(from + 3., to)
		var bend := rng.randf_range(-.25, .25)
		p.line(PackedVector2Array([Vector2(from * .8, 0.).rotated(a), Vector2(l * .6, 0.).rotated(a + bend), Vector2(l, 0.).rotated(a + bend * .4)]), 1.3, ink, .3)
