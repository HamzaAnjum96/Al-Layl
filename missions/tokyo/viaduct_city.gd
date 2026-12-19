extends Node2D
## Layered bay haze. The clouds and steelwork drift in separate cuts.
const GRAIN = preload("res://missions/new_york/street_avenue.gd")
var _cloud := ColorRect.new()
var _bay := Distance.new()
var _towers := Blocks.new()
var _beacon := Beacon.new()


func _ready() -> void:
	_cloud.position = Vector2(-430., -560.)
	_cloud.size = Vector2(2440., 1310.)
	_cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cover := ShaderMaterial.new()
	cover.shader = preload("res://missions/tokyo/viaduct_sky.gdshader")
	cover.set_shader_parameter("weather", GRAIN.aggregate())
	_cloud.material = cover
	for layer in [_cloud, _bay, _beacon, _towers]:
		add_child(layer)


func present(t: float, drift: Vector2, reduced: bool) -> void:
	var time := t if not reduced else 0.
	_cloud.position = Vector2(-430., -560.) + drift * Vector2(22, 7)
	_cloud.material.set_shader_parameter("seconds", time)
	_bay.position = drift * Vector2(22, 7)
	_beacon.position = _bay.position
	_beacon.modulate.a = .63 if reduced else .26 + .74 * pow(.5 + .5 * cos(t * 3.4), 6.)
	_towers.position = drift * Vector2(11, 4)


class City:
	extends "res://src/batch/plane.gd"
	var rng := RandomNumberGenerator.new()

	# Static window runs use short strips of vertex-coloured glass. Each
	# district has its own vanishing height and apparent storey size.
	func slab(x: float, y: float, w: float, base: Color, detail: float) -> void:
		var rim := rng.randf_range(.16, .36) * w
		var e := x + w
		var face := base.lerp(Color("697ed7"), .42)
		var high := base.darkened(.2)
		var z := x + rim
		var q := rng.randi_range(0, 5)
		g(base, face, [x, y, e, y, e, 490, x, 490])
		g(high, base, [x, y, z, y, z, 490, x, 490])
		box("a2d6ff4a", e - .64, y, .64, 489 - y)
		var pitch := detail * rng.randf_range(4.2, 6.7)
		var rows := roundi(minf(171., 479. - y) / pitch)
		var cols := maxi(2, floori((w - rim - detail) / pitch))
		var step := (e - z - detail * 1.3) / cols
		var h := pitch * rng.randf_range(.28, .53)
		var cold := Color("b1dbff").lerp(Color("9e9cfa"), rng.randf())
		var warm := Color("ffe6b1").lerp(Color("ff8970"), rng.randf())
		var v := y + detail * 2.1
		for r in rows:
			var tint := warm if rng.randf() < .31 else cold
			var lum := rng.randf_range(.13, 1.05) * (1. - smoothstep(331., 455., v))
			if q == 2 or q == 5:
				box(Color(high, .73), z, v - .67, e - z, h + 1.)
			if q == 0 and r % 3 == 0:
				box(Color(cold, .17), x, v - 1., w, detail)
			if q == 1 and r % 3 == 1:
				box(Color(tint, lum * .68), z + .8, v, e - z - 2., .93)
			else:
				for c in cols:
					var u := z + detail + c * step
					if rng.randf() > (.77 if q == 5 else .44):
						continue
					var amount := lum * rng.randf_range(.42, 1.)
					var size := step * (.86 if q == 5 else .49)
					box(Color(tint, amount), u, v, size, h)
					if amount > .5 and h > 1.95:
						box(Color("fff4dd", amount), u, v + h - .69, size, .69)
			if rng.randf() > .65:
				box(Color(cold, lum * .48), x + rim * .45, v, 1.35 * detail, h)
			v += pitch
		if q == 4 and detail < 1.32 and (x < 251. or x > 520.):
			for f in 2:
				var u := x + w * f * .63
				var top := y - 12. * detail
				box(high, u, top, w * .34, y - top)
				box(base, u + w * .13, top - 3., w * .21, y - top + 4.)
				box(Color(cold, .36), u + w * .13, top, w * .21, .86)
				box(cold, u + w * .17, top, .81, 4.2)
				box(cold, u + w * .23, top, .81, 4.2)
				box("ff7c82", u + .3, top - .92, 1.6, 1.6)
		if q in [0, 3, 4]:
			for c in range(1, cols, 2):
				box(Color(high, .71), z + c * step - .34, y, .8 * detail, 476. - y)
		if q == 3:
			box(Color(cold, .36), z + .5, y, 1.53, 465. - y)
		if detail >= 1.1 and q % 2 == 0:
			var lit := warm if q == 0 else cold
			var floor_y := y + pitch * (1 + q)
			box(Color(lit, .4), z + .8, floor_y, e - z - 2., 1.72)
			for i in cols:
				box(Color(lit, .86), z + i * step + detail, floor_y - .46, step * .63, 1.94)
			glow(V(z + .39 * w, floor_y), w * .68, Color(lit, .32), .34)
		_roof(x, y, w, detail, base, q)

	func _roof(x: float, y: float, w: float, d: float, c: Color, kind: int) -> void:
		var depth := rng.randf_range(3., 9.) * d
		var a := x + w * rng.randf_range(.17, .39)
		var h := y - depth
		var ink := c.darkened(.14)
		box("5985d373", x, y, w, .85)
		if kind <= 3:
			box(c, a, h, w * .45, depth)
			box(ink, a, h, w * .13, depth)
			box(c, a + w * .32, h - 2.5, w * .08, 3.)
			if kind == 3:
				box("ffb47794", a + 2., h + 1., w * .34, .86)
		else:
			h = y
		if kind in [3, 5]:
			for i in 3:
				var n := x + 2. + i * w * .31
				box(c, n, y - 4.2, w * .22, 4.2)
				box(ink, n, y - 3., w * .13, 1.57)
		if rng.randf() < .54:
			return
		var mast := h - d * rng.randf_range(3., 18.)
		var px := a + w * .14
		box(c, px, mast, .88, h - mast)
		box(c, px + 3., lerpf(mast, h, .49), 1.12, (h - mast) * .51)
		if kind == 2:
			box(c, px - 2., mast + 3., 5.5, .8)
		if d > .87:
			glow(V(px, mast), 9., "ff345b93")
		box("ff7670", px - .5, mast - 1., 1.76, 1.62)


class Distance:
	extends City

	func _paint_plane() -> void:
		var moon := V(427., 170.)
		glow(moon, 59., "ffe3b05b")
		# The difference of two intersecting arcs keeps a truly open crescent.
		var crescent := PackedVector2Array()
		var shift := V(12., -9.)
		var a := shift.angle() + PI
		var arc := acos(shift.length() / (2. * 28.6))
		for j in 49:
			var theta := a + (PI - arc) * (1. - j / 24.)
			crescent.append(moon + Vector2.from_angle(theta) * 28.6)
		for j in range(1, 36):
			var theta := a - arc * (1. - j / 18.)
			crescent.append(moon + shift + Vector2.from_angle(theta) * 28.6)
		fill_shape(crescent, Color("fff3c2"))
		glow(moon + V(-9., 10.), 37., "ffe3a84a")
		rng.seed = 38062
		for i in 113:
			var u := rng.randf_range(-399., 920.)
			var v := rng.randf_range(-242., 208.)
			box(Color(.68, .81, 1., rng.randf_range(.15, .47)), u, v, 1.4, 1.)
		var x := -384.
		while x < 812.:
			var width := rng.randf_range(17., 35.)
			var y := rng.randf_range(235., 303.)
			slab(x, y, width, Color("354c95").lerp(Color("5472be"), rng.randf()), .78)
			x += width - rng.randf_range(0., 2.)
		glow(V(308, 312), 234., "678bf65d", .54)
		_tower()

	func _tower() -> void:
		place(V(311., 0.))
		glow(V(0, 267), 94., "e8466260", 1.04)
		glow(V(0, 254), 45., "fd485558", 2.14)
		# Lightning mast, transmission collars and the orange spine.
		box("c63849", -1.46, 151, 2.92, 63)
		box("fff394", -.61, 151, 1.23, 63)
		for i in 7:
			var y := 171. + i * 5.75
			var w := 1.85 + i * .27
			box("ea744f", -w, y, w * 2., 4.7)
			box("ffcc68", -w + .7, y, w, 4.3)
			box("fff69c", -w, y, w * 2., 1.1)
		# The four legs recede towards a second, narrower frame. Open
		# negative space between trusses lets the district show through.
		for i in 15:
			var y := 211. + i * 9.8
			var a := 3.17 + pow(i / 14., 2.45) * 36.
			var b := 3.17 + pow((i + 1) / 14., 2.45) * 36.
			for side in [-1., 1.]:
				var u: float = a * side
				var v: float = b * side
				l("a72f51", [u * .68, y, v * .68, y + 9.8], 1.82)
				l("dc4450", [u, y, v, y + 9.8], 2.29)
				l("ffb95e", [u, y, v, y + 9.8], .86)
				l("ff9754", [u * .68, y, v * .68, y + 9.8], .56)
				l("ea5645", [u, y, v * .68, y + 9.8], .48)
				l("ff9d58", [v, y + 9.8, u * .68, y], .53)
				if i < 12:
					l("ff7651", [u * .68, y, 0., y + 9.8], .69)
					l("ffac5c", [v * .68, y + 9.8, 0., y], .62)
				box("ffeb98", u - .71, y - .7, 1.4, 1.48)
			if i < 12:
				l("cf4353", [-b, y + 9.8, b, y + 9.8], .98)
				l("ff9252", [-b, y + 9.4, b, y + 9.4], .51)
		for j in 12:
			var x := 3. * (j - 6)
			var y := 331. + x * x * .029
			var z := 331. + (x + 3.) * (x + 3.) * .029
			l("ff7249", [x, 329., x, y], .64)
			l("ff9256", [x, y, x + 3., z], 1.36)
		for i in 4:
			var v := 221. + i * 9.82
			box("ffd393", -3., v, 6., 1.33)
			box("ff7a47", -.82, v, 1.64, 9.82)
		for deck in [V(9.4, 207.), V(20., 263.)]:
			var w: float = deck.x
			var y: float = deck.y
			g("b82746", "e35947", [-w, y, w, y, w - 2, y + 9, -w + 2, y + 9])
			box("ffcf65", -w, y, w * 2., 1.67)
			box("ff9454", -w + 1, y + 2, w * 2. - 2, 4.2)
			box("ffd56b", -w + 1, y + 7, w * 2. - 2, 1.2)
			for j in 10:
				box("fff4a8", -w + 1.7 + w * .18 * j, y + 2, w * .103, 3.8)
			glow(V(0, y + 2), 44., "ff6c3474", .39)
		glow(V(0, 196), 28., "f9604092", 1.77)


class Beacon:
	extends "res://src/batch/plane.gd"

	func _paint_plane() -> void:
		for pos in [V(311, 151), V(311, 201), V(291, 263), V(331, 263)]:
			glow(pos, 15., "ff402fde")
			dot("ffe994", pos.x, pos.y, 1.05)


class Blocks:
	extends City

	func _paint_plane() -> void:
		rng.seed = 24908
		var x := -385.
		while x < 710.:
			var w := rng.randf_range(31., 58.)
			var y := rng.randf_range(269., 327.)
			if x < 340 and x + w >= 276:
				y += 77.
			slab(x, y, w, Color("162458").lerp(Color("304991"), rng.randf()), 1.11)
			x += w - rng.randf_range(0., 4.)
		glow(V(319, 338), 195., "608cf747", .69)
		_crane(V(453, 252))
		for b in [V(95, 228), V(209, 250), V(358, 279), V(439, 240), V(-209, 209)]:
			slab(b.x, b.y, 42., Color("1a316a"), 1.12)
		g("656cbc06", "767adca1", [-406, 260, 715, 260, 715, 455, -406, 455])
		x = -388.
		while x < 640.:
			var w := rng.randf_range(37., 68.)
			var y := rng.randf_range(296., 365.)
			if x < 353. and x + w > 273.:
				y = maxf(y, 337.)
			slab(x, y, w, Color("111945").lerp(Color("1e3574"), rng.randf()), 1.34)
			x += w - 4.
		glow(V(221, 333), 126., "597ae467", .36)
		glow(V(151, 368), 157., "9a8df77a", .46)
		glow(V(330, 358), 265., "608afb8e", .47)
		glow(V(410, 341), 124., "ffa38339", .43)
		for i in [9, 218, 277, 482]:
			glow(V(i, 391), 57., "87acf350", 1.33)
		g("5361a400", "4d66a9b5", [-408, 331, 655, 331, 655, 479, -408, 479])

	func _crane(anchor: Vector2) -> void:
		place(anchor)
		box("2d427e", 0, -37, 3.9, 75)
		box("2d427e", -66, -26, 95, 1.1)
		box("2d427e", -66, -22.8, 95, 1.1)
		for i in 15:
			var u := -66. + 6.3 * i
			l("2a407e", [u, -25., u + 3.1, -22., u + 6.3, -25.], .61)
		box("435a92", 2, -27, 21, 2.6)
		box("263969", -6, -22, 7, 6)
		l("324179", [-64, -25, 2, -36, 28, -26], 1.)
		box("172762", -28, -23, .69, 17.1)
		box("263969", -29, -7, 3, 3)
		for u in [-64, 2, 27]:
			var y := -37 if u == 2 else -26
			glow(V(u, y), 6., "fd32507f")
			box("ff7f61", u - .72, y - 1., 1.42, 1.38)
		place(Vector2.ZERO)
