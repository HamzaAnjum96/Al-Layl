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

	func slab(x: float, y: float, w: float, base: Color, detail: float) -> void:
		var rim := rng.randf_range(.165, .34) * w
		var e := x + w
		var face := base.lerp(Color("588cdd"), .34)
		g(base, face, [x, y, e, y, e, 495, x, 495])
		g(base.darkened(.25), face.darkened(.12), [x, y, x + rim, y, x + rim, 495, x, 495])
		box("84a9fe68", e - .8, y, .8, 493 - y)
		box(base, x + rim * .6, y - rim * .44, w * .39, rim * .45)
		box(base, x + rim, y - rim, .9, rim)
		if rng.randf() > .47:
			box(base, x + w * .70, y - 7 * detail, detail * 1.1, 7 * detail)
			box("ff7681", x + w * .70, y - 7 * detail, 1.2, 1.25)
		var pitch := detail * 5.6
		var h := rng.randf_range(1.5, 3.) * detail
		var palette := [Color("95c8fc"), Color("ffbf93"), Color("adbeff"), Color("82b1ea")]
		var strips := rng.randf() < .19
		var v := y + 3 * detail
		while v < 479.:
			var u := x + rim + detail * 1.75
			var hue: Color = palette[rng.randi_range(0, 3)]
			var shade := rng.randf_range(.19, .91) * (1. - smoothstep(371., 492., v))
			if strips:
				box(base.lerp(hue, shade * .75), u, v, e - u - detail, h * .65)
			else:
				while u < e - 3.2 * detail:
					if rng.randf() > .58:
						box(base.lerp(hue, shade), u, v, 2.25 * detail, h)
					u += pitch
			if rim > detail * 3. and rng.randf() > .79:
				box(base.lerp(hue, shade * .52), x + rim * .45, v, 1.47 * detail, h)
			v += pitch * 1.23


class Distance:
	extends City

	func _paint_plane() -> void:
		# Use a cutout crescent. The unlit portion stays sky.
		glow(V(425, 166), 82., "fff0b969")
		var crescent := PackedVector2Array()
		for j in 37:
			crescent.append(V(428, 165) + Vector2.from_angle(-1.72 - 3.89 * j / 36.) * 25.25)
		for j in range(1, 27):
			var u := j / 27.
			var a := crescent[36]
			var b := crescent[0]
			var control := V(414., 199.)
			crescent.append(a.lerp(control, u).lerp(control.lerp(b, u), u))
		fill_shape(crescent, Color("fff6cb"))
		glow(V(426, 169), 37., "ffe3a88c")
		rng.seed = 38062
		for i in 113:
			var x := rng.randf_range(-399, 920)
			var y := rng.randf_range(-242, 208)
			box(Color(.68, .81, 1., rng.randf_range(.15, .65)), x, y, 1.4, 1.)
		var x: float = -384.
		while x < 882.:
			var width := rng.randf_range(16, 35)
			var y := rng.randf_range(234., 298.)
			slab(x, y, width, Color("375ba0").lerp(Color("5884d5"), rng.randf()), .77)
			x += width + rng.randf_range(0., 4.)
		glow(V(308, 290), 210., "609bffac", .45)
		_tower()

	func _tower() -> void:
		place(V(309, 0))
		glow(V(0, 249), 88, "fa355ba9", 1.22)
		glow(V(0, 235), 42, "fd6247c1", 1.71)
		box("e8474f", -1.4, 166, 2.8, 50)
		l("ffbb85", [.6, 165, .6, 209], .95)
		for i in 5:
			box("ffe9b6", -2., 173 + 7 * i, 4., 2.4)
		box("e7655a", -3.2, 189, 6.4, 11)
		box("ffb556", -3.3, 189, 6.6, 1.4)
		for i in 12:
			var y := 201. + i * 9.
			var a := 2.55 + pow(i / 11., 2.6) * 24.
			var b := 2.55 + pow((i + 1) / 11., 2.6) * 24.
			for side in [-1., 1.]:
				var outer: float = a * side
				var lower: float = b * side
				l("fa5241", [outer, y, lower, y + 9], 1.75)
				l("ffb174", [outer * .81, y, lower * .81, y + 9], .72)
				l("ff8951", [outer, y, 0, y + 9], .74)
				l("ef514a", [lower, y + 9, 0, y], .82)
				box("ffefa1", outer - .51, y - .54, 1.1, 1.18)
			l("e4564c", [-b, y + 9, b, y + 9], 1.05)
		for deck in [V(8.4, 211.), V(17., 247.)]:
			var w: float = deck.x
			var y: float = deck.y
			g("ad324a", "f26041", [-w, y, w, y, w - 1, y + 8, -w + 1, y + 8])
			box("ffec8e", -w, y, w * 2., 1.5)
			box("ff9648", -w + 1, y + 2, w * 2. - 2, 3.2)
			box("ff7539", -w + 1, y + 7, w * 2. - 2, 1.2)
			for j in 7:
				box("ffeab7", -w + 1.7 + w * .26 * j, y + 2, 1.64, 3.)
			glow(V(0, y + 2), 60., "ff6e23bb", .41)
		glow(V(0, 201), 33., "f9374c92", 1.42)


class Beacon:
	extends "res://src/batch/plane.gd"

	func _paint_plane() -> void:
		for pos in [V(309, 166), V(309, 200), V(292, 247), V(326, 247)]:
			glow(pos, 19., "ff3a31ed")
			dot("ffe994", pos.x, pos.y, 1.22)


class Blocks:
	extends City

	func _paint_plane() -> void:
		rng.seed = 24895
		var x := -385.
		while x < 710.:
			var w := rng.randf_range(34., 61.)
			var y := (
				rng.randf_range(250., 310.) if x > -45 and x < 467 else rng.randf_range(178., 278.)
			)
			if x < 343 and x + w >= 274:
				y += 38.
			slab(x, y, w, Color("192960").lerp(Color("304e96"), rng.randf()), 1.31)
			x += w + rng.randf_range(-4., 5.)
		for i in [-185, 159, 331, 490]:
			glow(V(i, 325), 205., "548afe93", .75)
		for district in [V(228, 266), V(320, 291), V(290, 296), V(256, 293), V(343, 277)]:
			slab(district.x, district.y, 36., Color("30529c"), .92)
		for b in [V(100, 231), V(405, 239), V(-213, 201)]:
			var a: float = b.x
			var v: float = b.y
			slab(a, v, 42., Color("1c366e"), 1.13)
			box("253b79", a + 6, v - 7, 30, 7)
			box("ff698b", a + 6, v - 7, 1.8, 1.6)
			glow(V(a + 7, v - 6), 11., "ff385986")
		g("4672bc06", "759bebb1", [-406, 260, 715, 260, 715, 455, -406, 455])
		x = -388.
		while x < 640.:
			var w := rng.randf_range(38., 75.)
			var y := rng.randf_range(309., 367.)
			slab(x, y, w, Color("122253").lerp(Color("283a74"), rng.randf()), 1.74)
			x += w - 1.
		glow(V(330, 400), 255., "5288f393", .72)
		for i in [9, 218, 277, 482]:
			glow(V(i, 373), 58., "6fc9f75c", 1.77)
		g("486ab300", "4d66a9b5", [-408, 331, 655, 331, 655, 479, -408, 479])
