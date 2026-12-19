extends RefCounted
## Retained silhouettes and details painted in their own skyline layers.


# A second silhouette behind the far offices breaks up the bright, empty
# strip of sky between the towers. At this distance only wet parapets,
# stepped shadows and the odd red obstruction light resolve in the haze.
static func district(plane: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	var x := -346.
	var i := 0
	while x < 445.:
		var width := rng.randf_range(11., 32.)
		var y := rng.randf_range(458., 493.) - 18. * sin(.041 * x)
		var front := Color("6367ac").lerp(Color("aa7fb2"), rng.randf_range(.08, .64))
		var back := front.lerp(Color("483f98"), .44)
		var base := Color("8091e0")
		var w := width
		var left := x
		for tier in 1 + i % 3:
			var rise := rng.randf_range(3., 11.)
			var corner := left + w * .64
			var bottom := 523. if tier == 0 else y
			y -= rise
			plane.g(
				front,
				base if tier == 0 else front,
				[left, y, corner, y - .85, corner, bottom, left, bottom]
			)
			plane.p(back, [corner, y - .85, left + w, y, left + w, bottom, corner, bottom])
			plane.box("ffac8677", left, y, w * .64, .5)
			left += w * .17
			w *= .66
		if i % 3 == 1:
			var tip := x + width * .47
			var mast := rng.randf_range(6., 24.)
			plane.box(back, tip, y - mast, .77, mast)
			plane.box(front, tip - 1., y - 5., 2.7, 5.)
			plane.glow(Vector2(tip, y - mast), 9., "ff5156a0")
			plane.box("ffb096", tip - .19, y - mast, 1.18, 1.26)
		x += width + rng.randf_range(.7, 4.5)
		i += 1
	plane.glow(Vector2(204., 476.), 206., "ff63614d", .21)
	plane.g("6d82dc00", "7087d9dc", [-345., 434., 464., 434., 464., 524., -345., 524.])


# The narrow copper lantern stands on an existing distant apartment
# block. Dark bells and fins hold their silhouette against the searchlight.
static func lantern_tower(plane: Node2D) -> void:
	plane.place(Vector2(169.5, 469.))
	var side := "494b95"
	var edge := "a092ca"
	plane.g("796fc0", "6176c2", [-14.5, 0., -14.5, -13., -9., -13., -9., -23., 3., -24., 3., 0.])
	plane.p(side, [3., -24., 10., -23., 10., -13., 14.5, -13., 14.5, 0., 3., 0.])
	for i in 6:
		var x := -8.8 + i * 3.2
		plane.box("4c5298", x, -20., 1.6, 16.7)
		plane.box("aaa2d674", x + 1.6, -21., .8, 17.4)
	for y in [-3., -13., -23.]:
		var w: float = 14.5 if y > -22. else 10.
		plane.box(side, -w, y, w * 2., 1.23)
		plane.box(edge, -w, y, w + 3., .54)
	# Service galleries pick up the same pale sky as the tops of
	# the windows below. Recesses are cooler on the eastern return.
	for i in 7:
		var x := -13.2 + 3.94 * i
		plane.box("b1a1be", x, -12., .5, 8.1)
		plane.box("7b719f", x + .53, -12., .51, 8.1)
	for y in [-2.3, -13.2, -22.9]:
		var w := 14. if y > -20. else 9.9
		plane.box("808ad1", -w, y, w + 3., 1.25)
		plane.box("514888", -w, y + 1.27, 2. * w, .41)
		for i in 6:
			plane.box(side, -w + i * (w + 3.) / 6., y, .47, 1.25)
	plane.box(side, -7., -33., 14., 9.5)
	for i in 5:
		var x := -6.8 + i * 2.8
		plane.g("df908c", "6556a0", [x, -33., x + 1.6, -33., x + 1.6, -24., x, -24.])
		plane.box("8978b1", x - .32, -34., .6, 10.)
	# Faceted copper roof, setback pinnacles and a single aerial.
	plane.p(side, [-8.7, -33., -.5, -49., 8.7, -33.])
	plane.p("7b85c4", [-8.7, -33., -.5, -49., 2.5, -33.])
	plane.p("c189a8", [-8.7, -33., -.5, -49., -5.6, -33.])
	plane.box("3f4a93", -.76, -59., .93, 13.)
	for i in 3:
		var y := -36. - 3.9 * i
		var r := 5.17 - 1.83 * i
		plane.box("2e38652d", -r, y, r * 2., .4)
		plane.box("d097a986", -r, y - .39, .92 * r, .39)
	plane.box("444886", -8.45, -33., 16.9, .75)
	plane.box("d9a5a2", -8.45, -33.5, 11.14, .51)
	for dir in [-1., 1.]:
		var x: float = dir * 9.
		plane.p(side, [x - 1.8, -23., x, -36., x + 1.6, -23.])
		plane.p(edge, [x - 1.8, -23., x, -36., x - .8, -23.])
	plane.glow(Vector2(-.29, -59.), 6., "fc594095")
	plane.box("ffb28e", -.79, -59.2, 1.13, 1.)
	plane.glow(Vector2(-1., -29.), 21., "ff897347", .63)
	plane.glow(Vector2(0., 2.), 42., "7c94eea4", .64)
	plane.g("4d63bc00", "7f92dfb8", [-14.5, -13., 14.5, -13., 14.5, 0., -14.5, 0.])
	plane.place(Vector2.ZERO)


static func boiler(plane: Node2D, x: float, y: float, high: float) -> void:
	# A narrow utility stack with moonlight catching the flared rim.
	var h := y - high
	plane.p("182958", [x - 2.5, y, x - 1.6, h, x + 1.6, h, x + 2.5, y])
	plane.g("7584bc", "25366c", [x - 2.3, y, x - 1.52, h, x, h, x, y], 0)
	plane.box("1b2350", x - 2.24, h, 4.48, 1.3)
	plane.box("a197b5", x - 2.2, h, 3.6, .5)
	plane.box("2a3c7a", x - 3.9, y - 4., 7.8, 4.)
