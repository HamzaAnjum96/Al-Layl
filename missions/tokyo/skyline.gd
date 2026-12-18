extends "res://src/ink.gd"
## Three cut-paper silhouettes. Only these distant planes parallax.
var far_city := Node2D.new()
var skyline := Node2D.new()
var wire := Node2D.new()
var beacon := Node2D.new()
var lit := .8


func _ready() -> void:
	for layer in [far_city, skyline, wire, beacon]:
		add_child(layer)
	far_city.draw.connect(_distance)
	skyline.draw.connect(_roofs)
	wire.draw.connect(_wires)
	beacon.draw.connect(_pulse)


func present(t: float, drift: Vector2, reduced: bool) -> void:
	far_city.position = drift * Vector2(22, 6)
	beacon.position = far_city.position
	skyline.position = drift * Vector2(12, 4)
	wire.position = drift * Vector2(5, 2)
	lit = .65 if reduced else .35 + .65 * pow(.5 + .5 * cos(t * 3.87), 5.)
	beacon.queue_redraw()


func _draw() -> void:
	# Upper sky revealed above the rooftop rig on tablets and foldables.
	g("030718", "090e2f", [-380, -401, 1960, -401, 1960, -21, -380, -21])
	glow(V(1107, -94), 164., "4375cb68", .55)
	for x in [106, 747, 1302]:
		p(
			"2031679b",
			[x - 425, -36, x - 51, -93, x + 127, -103, x - 66, -73, x + 26, -77]
		)
		p("385f993d", [x - 322, -151, x + 375, -205, x - 70, -142, x + 34, -162])
	for h in [-184, -128, -101]:
		var line := PackedVector2Array()
		for j in 53:
			var f := j / 52.
			line.append(V(-347 + 2294 * f, h + f * 31. + (76. + h * .34) * sin(f * PI)))
		draw_polyline(line, Color("05091d"), 3.7 if h == -128 else 1.65, true)
	g("090e2f", "415aa0", [-380, -22, 1960, -22, 1960, 330, -380, 330])
	g("415aa0", "c25d87", [-380, 330, 1960, 330, 1960, 656, -380, 656])
	glow(V(1524, 254), 538., "4487f684", .84)
	glow(V(273, 178), 376., "85439c83", .65)
	for x in [-123, 545, 1582]:
		p(
			"658df329",
			[x - 549, 203, x + 161, 103, x + 91, 125, x + 344, 90, x - 32, 164, x + 45, 140]
		)
		p("779cf925", [x - 552, 225, x + 21, 139, x - 114, 168, x + 152, 124, x - 54, 171])
		p("090d3e78", [x - 568, 63, x + 64, -13, x - 87, 22, x + 489, -47, x - 124, 54, x - 77, 39])


func _distance() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 39125
	var x := -389
	while x < 1990:
		var w := rng.randi_range(27, 74)
		var y := rng.randi_range(121, 289)
		if x < 1527 and x + w > 1210:
			y += 99
		var c := Color("29336d").lerp(Color("4c5793"), rng.randf())
		_slab(far_city, x, y, w, c, rng, 1)
		x += w + 3
	_tower()
	far_city.draw_texture_rect(AURA, Rect2(868, 142, 1094, 424), false, Color("ff8db559"))


func _slab(
	layer: Node2D, x: int, y: int, w: int, c: Color, rng: RandomNumberGenerator, d: int
) -> void:
	var h := 654 - y
	layer.draw_rect(Rect2(x, y, w, h), c)
	layer.draw_rect(Rect2(x, y, w * .23, h), c.darkened(.12))
	layer.draw_rect(Rect2(x, y - 10, w * .6, 11), c)
	layer.draw_rect(Rect2(x + 5, y - 18, 2, 11), c)
	if rng.randf() > .54:
		layer.draw_rect(Rect2(x + w * .7, y - 36, 1., 36), c)
		layer.draw_circle(V(x + w * .7, y - 36), 1.4, Color("ff5569"))
		layer.draw_texture_rect(
			AURA, Rect2(x + w * .7 - 9, y - 45, 18, 18), false, Color("ff3358b7")
		)
	var hue := Color("97cafa").lerp(Color("fbc499"), rng.randf())
	var strip := rng.randf() > .63
	for j in range(y + 8, 587, 11 * d):
		for k in range(x + 4, x + w - 6, 8 * d if not strip else w):
			if rng.randf() < .52:
				continue
			var shade := c.lerp(hue, rng.randf_range(.19, .92))
			if j > 354:
				shade = shade.lerp(c, .48)
			layer.draw_rect(Rect2(k, j, w - 9 if strip else 3 * d, d * 3), shade)


func _tower() -> void:
	var a := far_city
	a.draw_texture_rect(AURA, Rect2(1229, -38, 366, 511), false, Color("f4466366"))
	a.draw_line(V(1412, 42), V(1412, 249), Color("ee7580"), 3.)
	for i in 10:
		a.draw_rect(Rect2(1410, 55 + i * 8, 4, 4), Color("ffc493"))
	for side in [-1, 1]:
		for i in 15:
			var y := 111 + i * 15
			var u := 4. + pow(i / 14., 2.5) * 52.
			var v := 4. + pow((i + 1) / 14., 2.5) * 52.
			var at := V(1412 + side * u, y)
			var to := V(1412 + side * v, y + 15)
			a.draw_line(at, to, Color("ff754e"), 2.8, true)
			a.draw_line(at, V(1412, y + 15), Color("fc684f"), 1.4, true)
			a.draw_line(to, V(1412, y), Color("ff9059"), 1.4, true)
			a.draw_line(to, V(1412, y + 15), Color("f5806c"), 1.3, true)
			a.draw_circle(at, 1.65, Color("fff0bc"))
	for v in [V(132, 11), V(218, 26)]:
		a.draw_rect(Rect2(1412 - v.y, v.x, 2 * v.y, 12), Color("9c325a"))
		a.draw_rect(Rect2(1412 - v.y, v.x + 2, 2 * v.y, 5), Color("ffb761"))
		a.draw_line(V(1411 - v.y, v.x), V(1413 + v.y, v.x), Color("fff8c5"), 2.)
		a.draw_texture_rect(AURA, Rect2(1322, v.x - 30, 180, 60), false, Color("ff63348c"))


func _pulse() -> void:
	for v in [V(1412, 42), V(1412, 101), V(1387, 216), V(1437, 216)]:
		beacon.draw_texture_rect(
			AURA, Rect2(v - V(23, 23), V(46, 46)), false, Color(1., .06, .13, lit)
		)
		beacon.draw_circle(v, 2., Color(1., .75, .42, lit))


func _roofs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 74143
	var x := -361
	while x < 2014:
		var w := rng.randi_range(44, 114)
		var y := rng.randi_range(54, 247)
		if x + w > 1186 and x < 1554:
			y = rng.randi_range(282, 356)
		if x + w > 842 and x < 1091:
			y = rng.randi_range(147, 218)
		var c := Color("101638").lerp(Color("23295b"), rng.randf())
		_slab(skyline, x, y, w, c, rng, 2)
		if x < 520 or x > 1536:
			skyline.draw_rect(Rect2(x + w - 19, y + 8, 13, 99), Color("2f2357"))
			skyline.draw_rect(Rect2(x + w - 8, y + 8, 1.8, 99), Color("cd5394"))
			for i in 6:
				skyline.draw_rect(Rect2(x + w - 16, y + 14 + i * 15, 5, 7), Color("ae578f"))
		x += w
	for i in [-190, 48, 419, 1054, 1261, 1420, 1580, 1860]:
		skyline.draw_texture_rect(AURA, Rect2(i - 246, 178, 492, 471), false, Color("579bfc7a"))
	# A gap below the trains is never a hole in the scenery.
	skyline.draw_rect(Rect2(1130, 595, 880, 55), Color("141c40"))


func _wires() -> void:
	for x in [92, 1236, 1716]:
		var h := 49. if x != 1236 else 132.
		wire.draw_rect(Rect2(x - 7, h, 13, 634 - h), Color("0a0b21"))
		wire.draw_rect(Rect2(x + 6, h, 1.6, 600 - h), Color("49598a"))
		for j in 3:
			var y := h + 10 + j * 38
			wire.draw_rect(Rect2(x - 41, y, 86, 6), Color("0a0b21"))
			for s in [-35, -18, 18, 35]:
				wire.draw_rect(Rect2(x + s, y - 12, 5, 13), Color("0c102c"))
				for k in 3:
					wire.draw_rect(Rect2(x + s - 2, y - 12 + k * 4, 9, 2), Color("323458"))
		for i in range(5):
			var path := PackedVector2Array()
			var span := 624. if x != 1236 else 480.
			var origin: int = x + (-32 if i % 2 else 17)
			var start := h + 18. * (i % 3) + 2. * i
			for j in 31:
				var f := j / 30.
				path.append(
					V(
						origin + span * f,
						start + (-283. if x != 1236 else -66.) * f + (79. + 9. * i) * f * (1. - f)
					)
				)
			wire.draw_polyline(path, Color("0a0b23b0"), 1.15 if i % 4 else 2.6, true)
	# Aerial feeder, with a sag between the last two insulators.
	for i in 5:
		var path := PackedVector2Array()
		for j in 36:
			var f := j / 35.
			path.append(V(1241 - 651 * f, 121 + i * 14 - 244 * f + (131. - 21. * i) * f * (1. - f)))
		wire.draw_polyline(path, Color("090c23"), 1.25 + i * .43, true)
