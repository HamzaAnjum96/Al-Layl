extends "res://src/batch/plane.gd"
## The far bank seen between the girder and the hotel. The linework stays
## in retained meshes. The river and chimney steam use the mission clock.
enum { SKY = 4, CLOUD, MOON, FLASH, WATER, BRIDGE, VAPOUR, VEIL, DISTRICT }
const Horizon := preload("res://missions/new_york/skyline_horizon.gd")
const Street := preload("res://missions/new_york/side_street.gd")
const SHORE_LIGHTS := 25
const Air := preload("res://missions/new_york/skyline_air.gdshader")
const Water := preload("res://missions/new_york/skyline_water.gdshader")
const STEEL := Vector2(110.5, 458)
const MAST := Vector2(249, 437)
const MOON_AT := Vector2(311., 298.)
# One entry per skyline layer. Each stack stores x, roof height,
# flue height and plume scale. A cold flue emits no steam.
const STACKS := [
	[],
	[Vector4(348, 474, 13, .86), Vector4(434, 501, 18, .65)],
	[Vector4(369, 555, 17, 1.06), Vector4(364, 555, 15, 0.)],
	[Vector4(237, 584, 14, 1.13)]
]
var kind := SKY
var blocks: Array = []
var bulbs: Array[Vector2] = []
var lamps: Array[Vector3] = []
var dark: Array[int] = []
# A four-kilobyte strip of river light in bridge coordinates. Only the
# bridge needs it. The water shader smears this strip along the waves.
var radiance: ImageTexture
var _bank: Image


func _ready() -> void:
	if kind == BRIDGE:
		_bank = Image.create(1024, 1, false, Image.FORMAT_RGBA8)
		radiance = ImageTexture.create_from_image(_bank)
	if kind in [SKY, WATER, VAPOUR, VEIL]:
		var light := ShaderMaterial.new()
		light.shader = Water if kind == WATER else Air
		if kind == VEIL:
			light.set_shader_parameter("veil", true)
		if kind == VAPOUR:
			light.set_shader_parameter("stack", true)
		material = light


func _paint_plane() -> void:
	match kind:
		SKY:
			# Leave room for the wedge of sky above the slanted cornice,
			# without evaluating cloud noise behind the whole building.
			box("ffffff", -352, -30, 927, 790)
			box("ffffff", 1300, -30, 646, 790)
			box("ffffff", 575, -30, 725, 152)
		CLOUD:
			_clouds()
		DISTRICT:
			Horizon.district(self)
		MOON:
			_crescent()
		FLASH:
			g("c5dbff00", "b7caffcd", [-430, -30, 2040, -30, 2040, 665, -430, 665])
			glow(V(234, 362), 390., "c8e7ff8f", .73)
			_lightning()
		WATER:
			box("ffffff", -352, 648, 946, 113)
			# The two lanes share the river shader. A narrow strip behind
			# the railings lets the steel mask the headlights as they pass.
			p("ffffff", [-352, 542, 545, 605, 545, 631, -352, 570])
		VEIL:
			box("ffffff", -352, 322, 892, 248)
		VAPOUR:
			box("ffffff", -67., -54., 83., 54.)
		BRIDGE:
			bulbs.clear()
			lamps.clear()
			_bank.fill(Color.BLACK)
			_shore()
			_bridge()
			radiance.update(_bank)
		_:
			_roofs()
			if kind == 0:
				Horizon.lantern_tower(self)
			if kind == 1:
				_steel()
				_spire()
			if kind == 3:
				g("6380d900", "857ad622", [-352, 531, 551, 531, 551, 648, -352, 648])
				glow(V(194., 555.), 242., "6c8cea20", .35)
				glow(V(404., 532.), 171., "867bd615", .63)


func crown_at(at: Vector2) -> bool:
	var pt := at - STEEL
	if pt.y < 0. and pt.y >= -71.:
		var extent := clampf(16. + minf(0., pt.y + 12.) * .39, 1., 16.)
		if absf(pt.x) <= extent:
			return true
	pt = at - MAST
	if pt.y >= 0. or pt.y < -75.:
		return false
	var width := 1.
	if pt.y >= -5.:
		width = 20.
	elif pt.y >= -16.:
		width = 16.
	elif pt.y >= -20.:
		width = 12.
	elif pt.y >= -25.:
		width = 9.
	elif pt.y >= -38.:
		width = 5.
	return absf(pt.x) <= width


func _lightning() -> void:
	# The long discharge disappears into cloud above the lamp and behind
	# the far terraces below. Only drawn during the existing storm cue.
	var forks := [
		[
			278,
			220,
			259,
			281,
			239,
			303,
			218,
			345,
			231,
			339,
			220,
			358,
			195,
			387,
			185,
			409,
			189,
			407,
			170,
			451,
			166,
			474,
			152,
			521
		],
		[195, 387, 209, 384, 204, 396, 177, 438, 211, 425, 194, 436, 184, 458],
		[218, 345, 196, 357, 184, 370, 172, 373, 162, 385, 146, 392],
		[239, 303, 241, 311, 254, 299, 254, 324, 276, 318, 261, 344, 263, 351],
	]
	for pass_index in 2:
		for branch in forks.size():
			var bolt: Array = forks[branch]
			var thickness := (6. if pass_index == 0 else 1.35) * (.45 if branch > 0 else 1.)
			var hue := Color("89cbff42" if pass_index == 0 else "f3fcff")
			for j in range(2, bolt.size(), 2):
				var u := float(j) / bolt.size()
				var alpha := hue.a * (1. - u * .68)
				if branch == 0:
					alpha *= (
						smoothstep(220., 328., float(bolt[j + 1]))
						* (1. - smoothstep(399., 535., float(bolt[j])))
					)
				var p0 := V(bolt[j - 2], bolt[j - 1])
				var end := V(bolt[j], bolt[j + 1])
				var last := p0
				for cut in 4:
					var v := .25 * (cut + 1.)
					var point := p0.lerp(end, v)
					if cut != 3:
						point += V(2.1 * sin(.47 * point.y), 1.8 * cos(.88 * point.x))
					var taper := smoothstep(220., 282., point.y) if branch == 0 else 1.
					l(
						Color(hue, alpha * taper),
						[last.x, last.y, point.x, point.y],
						thickness * (1. - .41 * u)
					)
					last = point
	glow(V(186., 401.), 131., "afe6ff8b", 1.13)


func _crescent() -> void:
	# Both arcs share their tips. A cool outer halo and warm thin rim
	# keep the silhouette solid through the long end of the lens.
	glow(MOON_AT, 213., "3d74ff99")
	glow(MOON_AT, 113., "739eff95")
	glow(MOON_AT + V(-27., 3.), 83., "b2daff9a")
	glow(MOON_AT + V(-13., 27.), 48., "ffe1aca6")
	for i in 10:
		var angle := .75 + i * .394
		glow(MOON_AT + Vector2.from_angle(angle) * 38., 37., "abe3ff61")
	var radius := 41.5
	var alpha := -.63
	var sweep := acos(13. / radius)
	var outer := PackedVector2Array()
	var shades := PackedColorArray()
	for i in 129:
		var at := alpha + sweep + 2. * (PI - sweep) * i / 128.
		var point := MOON_AT + Vector2.from_angle(at) * radius
		var hue := Color("ddf6ff").lerp(Color("fffac5"), smoothstep(328., 360., point.y))
		outer.append(point)
		shades.append(hue)
	var inner := MOON_AT + Vector2.from_angle(alpha) * 26.
	for i in range(1, 96):
		var at := alpha - PI + sweep - 2. * sweep * i / 96.
		var point := inner + Vector2.from_angle(at) * radius
		outer.append(point)
		shades.append(Color("ffffff"))
	shade_shape(outer, shades)
	stroke(outer, Color("e3fbff96"), .54)
	# A pale line of cloud skims the lower tip.
	p("ffe3c278", [316, 357, 343, 350, 357, 351, 334, 355])
	p("fcf8dd62", [346, 348, 370, 344, 390, 338, 379, 343])


func _clouds() -> void:
	# Break the lower edge of each cloud with a few loose strokes. The
	# thinner pieces drift independently of the large masses in the sky.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4093
	for brush in [
		[43., 255., 249., .28, 24., "05154a79"],
		[115., 307., 387., .30, 19., "22459a86"],
		[247., 258., 299., .32, 19., "659aff51"],
		[335., 292., 226., .36, 14., "5f94ef41"],
		[71., 428., 211., .25, 13., "3458b255"],
		[203., 426., 288., .32, 23., "7cafff48"],
		[371., 356., 263., .37, 16., "6d9ff35d"]
	]:
		var x: float = brush[0]
		var y: float = brush[1]
		var w: float = brush[2]
		var h: float = brush[4]
		var tint := Color(brush[5])
		place(V(x, y), -atan(brush[3]))
		var crest := [0., 0.]
		for i in 12:
			var u := (i + 1.) / 13.
			var z := (1. - absf(2. * u - 1.)) * h
			crest.append_array([u * w, -z * rng.randf_range(.26, .87)])
		crest.append_array([w, 0.])
		for i in 14:
			var u := 1. - (i + 1.) / 15.
			var z := (1. - absf(2. * u - 1.)) * h
			crest.append_array([u * w, z * rng.randf_range(.0, .46)])
		g(tint, Color(tint, .132), crest)
		for i in 17:
			var t := rng.randf_range(-.18, .76)
			var length := rng.randf_range(.061, .38) * w
			var v := rng.randf_range(-1.1, .62) * h
			var k := rng.randf_range(.7, 3.85)
			var b := rng.randf_range(-.08, .09) * length
			p(
				Color(tint, rng.randf_range(.12, .68) * tint.a),
				[
					t * w,
					v,
					t * w + length * .45,
					v - k + b * .4,
					t * w + length,
					v + b,
					t * w + length * .36,
					v + b * .29
				]
			)
	place(Vector2.ZERO)


func _roofs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1980 + kind * 7733
	var stone := Color(["5d6dbb", "334586", "223168", "182653"][kind])
	for spec in blocks:
		if kind == 1 and spec[0] in [94, 229]:
			continue
		var w := float(spec[2])
		var cornice := w * rng.randf_range(.49, .89)
		var h := rng.randf_range(3., 11.)
		var x := float(spec[0]) + .5 * w
		var y := float(spec[1])
		var face := stone.lerp(Color("6571b0"), rng.randf_range(.03, .28))
		var side := stone.darkened(.35)
		var rim := stone.lerp(Color("9daee1"), .27)
		# A shallow return lets the side of each building catch a
		# different slice of the moon. The top edges recede into mist.
		var right := x + w * .5
		var corner := x + w * .16
		var lift := 1.4 + w * .056
		p(side, [corner, y - lift, right, y - .5, right, y + .32, corner, y + .32])
		g(
			stone,
			face,
			[x - w * .5, y - .82, corner, y - lift, corner, y + .31, x - w * .5, y + .31],
			0
		)
		l(Color(rim, .63), [x - w * .5, y - .82, corner, y - lift], .47)
		l(Color(rim, .41), [corner, y - lift, right, y - .5], .49)
		var depth := 2 if h > 6. and spec[0] % 3 != 1 else 1
		for j in depth:
			var dx := cornice * rng.randf_range(.1, .2)
			var lft := x - cornice * .5
			var s := cornice * .72
			var top := y - h
			g(stone, face, [lft, top, lft + s, top - .64, lft + s, y, lft, y], 0)
			p(side, [lft + s, top - .64, lft + cornice, top, lft + cornice, y, lft + s, y])
			l(Color(rim, .56), [lft, top, lft + s, top - .64], .38)
			box(rim, lft + s, top, .4, h)
			if h > 5. and spec[0] % 4 != 3:
				for i in range(1, int(s / 2.4)):
					box(side, lft + i * 2.4, top + 1., 1.1, h - 1.)
					if rng.randf() > .75:
						box("ffcd99ba", lft + i * 2.4, top + 2., 1.1, 1.26)
			cornice -= 2. * dx
			y = top
			h *= .61
		if spec[0] in [282, 425]:
			# Stepped crowns interrupt the flat roofline on the far bank.
			for i in 3 if spec[0] == 282 else 2:
				var w0 := cornice * (1. - .23 * i)
				var high := 1.8 + i
				box(face, x - w0 * .5, y - high, w0, high)
				box(side, x + w0 * .15, y - high, w0 * .35, high)
				box(rim, x - w0 * .5, y - high, w0, .48)
				y -= high
		if rng.randf() < .59:
			var height := rng.randf_range(4., 18.)
			var top := y - height
			box(side, x - .57, top, 1.14, height)
			box(face, x - 1.3, y - height * .52, 2.6, height * .52)
			box(rim, x - .51, top, .43, height)
			if height > 11.:
				glow(V(x, top), 7., "ec6969a4")
				box("ffbd9e", x - .49, top - .46, 1.1, 1.)
		elif kind > 1 and w > 50.:
			# Wooden water tank and its shadow on a roof.
			var left := x - 8.
			box(side, left, y - 7., 6.5, 6.)
			box(face, left, y - 7., 4., 6.)
			box(side, left + .1, y - 4.4, 6.33, .6)
			p(side, [left - 1., y - 7., left + 3., y - 9.5, left + 8., y - 7.])
			box(side, left + .6, y - 2., 1., 2.)
			box(side, left + 5., y - 2., 1., 2.)
	Street.district(self, kind, stone)
	for stove in STACKS[kind]:
		Horizon.boiler(self, stove.x, stove.y, stove.z)
	# Pool the mist close to the wharves, below the highest landmarks.
	match kind:
		0:
			g("7286f50b", "788edb8d", [-352, 436, 542, 436, 542, 599, -352, 599])
			glow(V(237, 508), 211., "90a3ff89", .55)
			glow(V(355, 516), 179., "ffb39358", .96)
		1:
			g("697ef200", "6b87e667", [-352, 476, 543, 476, 543, 640, -352, 640])
			glow(V(238, 569), 162., "81a4ff81", .47)
			glow(V(361, 593), 201., "ffad7f47", .68)
		2:
			g("697ef200", "9f74dc51", [-352, 545, 543, 545, 543, 654, -352, 654])
			glow(V(284, 610), 118., "c881a541", .48)
		3:
			g("6786f500", "756de53a", [-352, 584, 543, 584, 543, 654, -352, 654])


# Behind the western suspension tower, cool stainless shell courses
# curve up into a narrow needle. Keep its value well below the gold
# observation deck across the river.
func _steel() -> void:
	place(STEEL)
	var ink := "273777"
	var moon := "a0b1df"
	g("566dbc", ink, [-16., -11., 5., -11., 5., 0., -16., 0.], 0)
	g("374583", "24316a", [5., -11., 16., -11., 16., 0., 5., 0.], 0)
	for i in 7:
		var x := -14.7 + i * 3.03
		box("273573", x, -10.5, 2., 10.5)
		box("7a88c4", x + 2., -10.5, .65, 10.5)
		if i % 3:
			box("eed9b2ba", x + .52, -9.7, 1.15, 3.55)
	for i in 3:
		box("626db3", 6. + 3.5 * i, -10., .82, 10.)
	for h in [-11.5, -5.7]:
		box("172964", -16.4, h, 32.8, 1.48)
		box(moon, -16.3, h, 21.3, .6)
		box("687bbe", 5., h, 11., .46)
	# Staggered sunburst arches in stainless cladding. The triangular
	# vents follow each arch, growing narrower towards the needle.
	g("8697cc", "263671", [-15., -11.5, -3., -43., 3., -43., 15., -11.5], 0)
	for tier in range(5, -1, -1):
		var base := -11.5 - tier * 5.15
		var half := 15.45 - tier * 2.27
		var high := 10.6 - .47 * tier
		var units := 7 - tier
		var edge := V(-half, base)
		for j in 16:
			var theta := PI * ((j + 1.) / 16. - .5)
			var flank := V(half * sin(theta), base - high * cos(theta))
			var tint := Color("7486bf").lerp(Color("293d7c"), smoothstep(-.67, .3, theta))
			var cap := V(-half * .12, base)
			p(tint, [cap.x, cap.y, edge.x, edge.y, flank.x, flank.y])
			edge = flank
		for j in units:
			var theta := 2.65 * ((j + .5) / units - .5)
			var tip := V(half * sin(theta), base - high * cos(theta))
			var axis := (tip - V(0., base)).normalized()
			var side := axis.orthogonal() * (1.43 - .08 * tier)
			var a := tip - axis * .87
			var b := tip - axis * 3.9 + side
			var c := tip - axis * 3.9 - side
			p(ink, [a.x, a.y, b.x, b.y, c.x, c.y])
			var pivot := (a + b + c) / 3.
			a = a.lerp(pivot, .23)
			b = b.lerp(pivot, .23)
			c = c.lerp(pivot, .23)
			g("fff7da" if j < 3 else "a0baff", "91a7d3", [a.x, a.y, b.x, b.y, c.x, c.y])
		edge = V(-half, base)
		for j in 16:
			var theta := PI * ((j + 1.) / 16. - .5)
			var flank := V(half * sin(theta), base - high * cos(theta))
			var color := "acbfe5" if j < 8 else "708cca"
			l(color, [edge.x, edge.y, flank.x, flank.y], .51)
			edge = flank
	p("b7ccf4", [-2., -44., -.37, -71., 1.34, -44.])
	p("4f66ae", [0., -59., 1.34, -44., .31, -44.])
	for j in 3:
		var x := 2.22 - j * .6
		box("c6d8f6", -x, -46. - j * 5., x * 2., .53)
	glow(V(-3, -23), 28., "95c3fe55")
	glow(V(-.37, -71.), 7., "f7988789")
	box("ffafa3", -.82, -71., 1., .8)
	place(Vector2.ZERO)


func _sheds() -> void:
	# A row of gabled ferry sheds along the shore. Their light falls
	# across the open apron before the brighter individual pier lamps.
	for cad in [[76., 637., 2], [227., 638., 3], [312., 635., 2], [398., 636., 2]]:
		var left: float = cad[0]
		var sill: float = cad[1]
		var count: int = cad[2]
		for j in count:
			var x := left + 16. * j
			g(
				"192753",
				"393679",
				[x, sill, x + 8., sill - 8., x + 16., sill, x + 16., 645., x, 645.]
			)
			p("39457d", [x + 8., sill - 8., x + 11., sill - 8., x + 18., sill, x + 16., sill])
			l("7c6d9a", [x, sill, x + 8., sill - 8.], .48)
			l("484a7d", [x + 8., sill - 8., x + 16., sill], .44)
			box("ab83a0", x + .74, sill + .21, 14.5, .48)
			box("203368", x + 2.2, sill + 1.1, 11.9, 644. - sill)
			if roundi(x) % 3 != 2:
				for i in 4:
					_reflection(x + 3.77 + i * 2.89, 1.73, 2)
					box("dd987ab9", x + 2.9 + i * 2.89, sill + 1.51, 1.74, 643.8 - sill)
				box("293469", x + 1.9, sill + 3.18, 12., .47)
				g(
					"f4ab6a3c",
					"e09b6600",
					[x + 2., 644., x + 14., 644., x + 17., 646., x - 1., 646.]
				)
			for i in range(-2, 3):
				var h := 3.5 - 1.15 * absf(i)
				box("f8a47a73", x + 7.4 + i * 1.68, sill - h - 1.22, 1.1, h)
		glow(V(left + count * 8., 644.), 18. * count, "fe7b535a", .37)


func _spire() -> void:
	# Lit piers on the east face reach farther down the tower than the crown.
	# Each setback has its own balustrade, recessed bays and shadowed return.
	place(MAST)
	glow(V(0, -13), 87., "ff908843")
	var bronze := "ad6080"
	var dusk := "42427c"
	var night := "282969"
	var cream := "ffe6a1"
	for tier in [[20., 0., 5., 9], [16., -5., 11., 7], [12., -16., 4., 5], [9., -20., 5., 4]]:
		var half: float = tier[0]
		var low: float = tier[1]
		var high: float = tier[2]
		var n: int = tier[3]
		var top := low - high
		var dx := half * 1.57 / n
		var end := -half + dx * n
		g("ffbb75", "713c67", [-half, top, end, top, end, low, -half, low])
		g(bronze, night, [end, top, half, top, half, low, end, low], 0)
		for j in n:
			var left := -half + j * dx
			box(night, left + .42, top + .65, dx - .93, high - .58)
			box(cream if j % 3 else "ff9b54", left + 1.12, top + .72, dx - 2., high * .56)
			box(cream, left, top, .47, high)
			box(bronze, left + .63, top, .52, high)
			if high > 6.:
				g(
					"ffb855",
					"ff6c3a00",
					[left, top + 1., left + 1.3, top + 1., left + 1.25, low + 7., left, low + 7.]
				)
			if high > 3.:
				# Cut narrow shadow notches below the brass pilasters.
				var base := left + dx * .5
				var y := low - .28
				p(
					"402755",
					[
						base - .84,
						y - 1.31,
						base - .71,
						y - 1.96,
						base + .86,
						y - .77,
						base + .92,
						y,
						base - .76,
						y
					]
				)
				p(
					"e9ad6e",
					[
						base - 1.14,
						y - 1.82,
						base - .16,
						y - 2.64,
						base + .78,
						y - 1.51,
						base - .22,
						y - 2.1
					]
				)
				l("e59369", [left + .48, y - 1.2, left + .74, top + 1.7], .3)
			if high > 6.:
				p("de806c", [left + 1., low - 4., left + 1.23, top + .62, left + 2.2, top + .82])
				l("934853", [left + .5, top + 3.76, left + dx - .16, top + 3.76], .42)
				l("934853", [left + .5, top + 6.1, left + dx - .16, top + 6.1], .34)
		for j in 3:
			var x := end + (j + .4) * (half - end) / 3.
			box(bronze, x, top + .7, .81, high - .8)
			box(cream, x, top + .7, .57, high * .51)
		box(night, -half - .18, top - .9, 2. * half + .5, .91)
		box(cream, -half - .27, top - .9, 2. * half + .56, .46)
		box("ff9944", -half + .29, top + .28, 2. * half - .55, .65)
		for j in 4:
			var x := -half + (j + .37) * half * .52
			box(night, x - .51, top - 1.6, 1.03, 1.51)
			box(cream, x - .51, top - 1.7, .46, 1.64)
		if low == 0.:
			for j in [-19., -12., 4., 12., 19.]:
				g("ffe998bb", "ff833800", [j, top, j + 1., top, j + 1., low + 58., j, low + 58.])
	# Mooring mast. Leave the sky visible through the lantern cage.
	g("fff2c4", dusk, [-7, -25, -5, -29, 4, -29, 7, -25], 0)
	for j in 5:
		var x := -4.6 + 2.2 * j
		g(cream, bronze, [x, -29, x * .85, -38, x * .85 + 1., -38, x + 1., -29], 0)
	for ring in [-37., -33., -29.]:
		box(night, -5., ring, 10., .78)
		box(cream, -5., ring - .69, 10., .69)
	g("fffbe2", "e59b79", [-4.5, -38, -2., -41, 2., -41, 4.5, -38], 0)
	box("ffc678", -1.37, -45., 2.74, 4.8)
	box(cream, -3., -42., 6., .78)
	p("fff2c3", [-1.05, -45, 0, -75, 1.05, -45])
	l("ffe1bbcc", [0, -44, 0, -75], .53)
	box("fff1ca", -.51, -75, 1., 1.23)
	# Relays, lattice and catwalks break up the mast at scope scale.
	for i in 6:
		var y := -45. - 3.1 * i
		var width := 2.03 - .27 * i
		l("dda875", [0., y - 3.4, width, y, .0, y + 2.], .43)
		l("fcd692", [0., y - 3.4, -width, y, .0, y + 2.], .4)
		box("562d5a", -width, y, width * 2., .44)
		box(cream, -width, y - .46, width * 2., .33)
	for side in [-1., 1.]:
		l(dusk, [side * 4., -29., side * 4.6, -36.], .41)
		l("dd9556", [side * 3., -29., side * 4.1, -36.], .42)
		l(cream, [side * 11., -15., side * 11., -24.], .5)
		l("ff9b54", [side * 8., -15., side * 11., -22.], .53)
		l("ffac63", [side * 9., -18., side * 11., -18.], .52)
		box("ffdb85", side * 13., -18., .82, 3.)
	# The illuminated crown sits over two lower projecting shoulders.
	# Thin stone ribs stay between the actual addressable window bays.
	for i in 11:
		var x := -20. + 4. * i
		var end := 15. if i in [0, 10] else 34. + 10. * sin(2. * i)
		g("ee9a646a", "dd543500", [x - .38, 0., x + .38, 0., x + .48, end, x - .48, end])
	for dir in [-1., 1.]:
		var x: float = dir * 20.
		p(
			"333569",
			[
				x,
				8.,
				x + dir * 4.,
				8.,
				x + dir * 4.,
				43.,
				x + dir * 7.,
				43.,
				x + dir * 7.,
				61.,
				x,
				61.
			]
		)
		box("ffe69d", x, 8., dir * 4., .71)
		box("b67d9a", x, 43., dir * 7., .75)
		g("ffa24cbb", "ef734400", [x, 9., x + dir * 3., 9., x + dir * 3., 32., x, 32.])
		box("5a5090", x + dir * 2.13, 8., dir * .72, 32.)
		box("8269a3", x + dir * 3.38, 9., dir * .44, 33.)
		for j in 8:
			box("2f2e645e", x + dir * .18, 11. + 3.89 * j, dir * 3.8, .59)
		g("ffc78266", "fc654200", [x, 44., x + dir * 6., 44., x + dir * 6., 58., x, 58.])
	glow(V(0, -17), 35., "ff9b5361")
	glow(V(0, -34), 20., "fdcd8377")
	glow(V(0, -74), 7., "ffabb36b")
	place(Vector2.ZERO)


func _shore() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1701
	box("273271", -352., 639, 900, 9)
	for i in range(70):
		var x := (i if i < 43 else 42 - i) * 13.
		var y := rng.randf_range(625., 641.)
		var w := rng.randf_range(10., 27.)
		g("1e265e", "363c82", [x, y, x + w, y, x + w, 642, x, 642])
		box("6a5e92", x, y, w, .46)
		if i % 3 == 2:
			box("2b306f", x + w * .25, y - 5., 3., 5.)
			box("e4967c", x + w * .25, y - 5., .87, 5.)
		for j in 4:
			if rng.randf() > .41:
				box("ac9fca" if i % 3 == 0 else "ed9a77", x + j * 3.2, y + 3.6, 1.76, 1.59)
	_sheds()
	box("9f69a1", -352, 645., 900, .9)
	glow(V(249., 640.), 318., "bc78c749", .16)
	glow(V(379., 643.), 169., "eda88b6c", .17)
	for slot in SHORE_LIGHTS:
		var i := slot if slot < 15 else 14 - slot
		var x := 17. + 36. * i
		var r := 1.06 + .36 * sin(i * 1.63)
		box("2b2e73", x - .58, 642., 1.16, 6.)
		box("eca47a", x - .58, 642., .58, 4.)
		_bulb(V(x, 646.), r)
		box("e0a4aa", x + 8., 645., 2., 1.1)


# The far footing hides a quay light. The near arch leaves one visible.
func screened(index: int) -> bool:
	return index == 12


func _bulb(at: Vector2, size: float, world := Vector2.INF) -> void:
	var point := at if world == Vector2.INF else world
	bulbs.append(point)
	if dark.has(bulbs.size() - 1) or screened(bulbs.size() - 1):
		return
	lamps.append(Vector3(point.x, point.y, size))


# Deck lamps, suspension lights and the warehouse windows have distinct
# angles of incidence. Add each to a different channel on redraw. Broken
# lamps skip the strip at the same time their halos go dark.
func _reflection(x: float, width: float, band: int) -> void:
	var centre := x + 352.
	var begin := maxi(0, floori(centre - 3. * width))
	var end := mini(_bank.get_width(), ceili(centre + 3. * width))
	for u in range(begin, end):
		var d := (u + .5 - centre) / width
		var value := _bank.get_pixel(u, 0)
		value[band] = maxf(value[band], 1. / (1. + d * d) - .1)
		_bank.set_pixel(u, 0, value)


func _illuminate() -> void:
	# Finish the steelwork before laying the light on it. Batch every
	# diffuse lobe with the same texture, then draw the small glass cores.
	for lamp in lamps:
		var at := V(lamp.x, lamp.y)
		var r := lamp.z
		if at.x < 545. and at.y < 642.:
			_reflection(at.x, 1.35 * r, 0 if at.y > _deck(at.x) - 11. else 1)
		glow(at, 23. * r, "ff725257")
		glow(at, 9.5 * r, "ff98419b")
		glow(at, 4.3 * r, "ffcd7cdb")
	for lamp in lamps:
		var at := V(lamp.x, lamp.y)
		var r := lamp.z
		if r > 1.03:
			glass_glint(at, 8.9 * r, Color("ffa69382"))
	for lamp in lamps:
		var x := lamp.x
		var y := lamp.y
		var r := lamp.z * .78
		p(
			"ffeab8",
			[
				x - r,
				y - .48 * r,
				x,
				y - 1.5 * r,
				x + r,
				y - .48 * r,
				x + r * .73,
				y + r,
				x,
				y + r * 1.42,
				x - .72 * r,
				y + r
			]
		)
		box("fffeeb", x - r * .55, y - r * .81, r * 1.08, r * 1.54)


func _deck(x: float) -> float:
	return 591. + x * .068


func _span(left: Vector2, right: Vector2, sag: float, width: float, count: int) -> void:
	var last := left
	var last_back := left + V(-8., 3.)
	for i in range(1, count + 1):
		var u := float(i) / count
		var end := left.lerp(right, u) + V(0., 4. * sag * u * (1. - u))
		var rear := end + V(-8. + u * 3., 3. + u)
		var r := width * (1. - .24 * u)
		if i < count:
			var length := _deck(end.x) - end.y
			# Flat straps on either side of a fine round hanger. Keep the
			# heel of each strap clear of the illuminated lane below it.
			if length > 4.:
				box("283273b7", rear.x - .3, rear.y, .46 * r, length - 4.)
				box("11205fba", end.x - .33, end.y, .44 * r, length)
				box("213065", end.x - .75 * r, end.y + .4, 1.5 * r, r)
				box("151d4b", end.x - .82 * r, end.y + length - 1.7, 1.64 * r, 1.8)
				box("dba58a99", end.x - .17, end.y + length - 7., .27, 5.1)
		l("222f68ac", [last_back.x, last_back.y, rear.x, rear.y], r * .61)
		l("15245b", [last.x, last.y, end.x, end.y], r)
		l("98a4fb88", [last.x, last.y - r * .59, end.x, end.y - r * .59], r * .38)
		l("1b2251aa", [last.x, last.y - 3.1, end.x, end.y - 3.1], r * .26)
		if i % 2 == 1 and i < count:
			box("172355", end.x - r, end.y - 1.74, 2. * r, 3.47)
			box("6573a7", end.x - 1.21 * r, end.y - 1.9, 2.42 * r, .6)
			_bulb(end, r * .76)
		last = end
		last_back = rear


# Fanned diagonal stays share the saddles with the main suspension wire.
# Their angle and interval close up as the road recedes over the river.
func _stays(centre: Vector2, k: float) -> void:
	for side in [-1., 1.]:
		var start := centre + V(10.4 * side, 4.3) * k
		for i in 6:
			var end: float = start.x + side * (17. + 9.2 * i) * k
			var y := _deck(end)
			l("1a215daf", [start.x, start.y, end, y], .42 * k)
			l("ffb58035", [lerpf(start.x, end, .81), lerpf(start.y, y, .81), end, y], .34 * k)
			box("162456", end - 1.2 * k, y - 1.8 * k, 2.4 * k, 1.9 * k)


func _archway(ink: Color, blue: Color) -> void:
	# The flood arch is open through both faces. The far river bank and
	# its lights remain visible in the gap as the camera drifts past.
	g(
		"121a46",
		"101949",
		[-1., 90., 7., 94., 8., 100., 7., 122., 2.8, 122., 2.8, 100., 1.6, 97., -3.1, 93.],
		0
	)
	p("1d2d60", [-7., 122., -7., 95., -2., 91., -.6, 95., -4.6, 98., -5.5, 104., -5.5, 122.])
	for side in [-1., 1.]:
		g(
			ink,
			blue,
			[
				0.,
				82.,
				16. * side,
				82.,
				18.5 * side,
				122.,
				6.3 * side,
				122.,
				6.3 * side,
				101.,
				5.4 * side,
				97.,
				3. * side,
				94.,
				0.,
				92.
			],
			0
		)
		p(
			"111d4a",
			[
				0.,
				90.,
				4. * side,
				93.,
				6.7 * side,
				96.6,
				7.7 * side,
				101.,
				7.7 * side,
				122.,
				6.1 * side,
				122.,
				6.1 * side,
				101.,
				5. * side,
				97.,
				2.9 * side,
				94.,
				0.,
				92.
			]
		)
		for j in 6:
			var edge := 16. + .39 * j
			var y := 89. + 5.2 * j
			var x := 1. if j == 0 else 7.7
			box("10174372", side * x, y, side * (edge - x), .55)
			box("0f123530", side * (10. + j % 2 * 3.2), y, .51, 5.)
		box(ink, 5.8 * side, 99., 11.2 * side, 1.88)
		box("536099", 5.8 * side, 99., 11.2 * side, .46)
		box("121c52", 6.1 * side, 118., 12.5 * side, 1.82)
	g("3a4e8a", "223971", [-18.5, 122, -16, 82, -12., 82, -13., 122], 0)
	l("4a5997", [-7.8, 98., -5.2, 93.4, -.5, 90.], .55)
	p(ink, [-1.8, 88., 1.7, 88., 1., 93., -1., 93.])
	box("46588d", -1.9, 88., 3.8, .6)
	l("57629a", [12., 88., 12., 113.], .52)
	for j in 7:
		var y := 88. + 3.9 * j
		l("525e8a", [10., y, 12., y], .42)
	box("495982", 9.5, 88., .58, 25.)
	# Slivers of amber bounce from the opposite quay in the vaulted
	# opening. A broken lamp leaves this masonry in indigo shadow.
	if not dark.has(4):
		g("fb895300", "c0756483", [-7., 97., -5.6, 101., -5.6, 121., -7., 121.])
		g("de7a6200", "fa9a72d7", [2.8, 100., 3.7, 99., 3.7, 121., 2.8, 121.])
	for j in 9:
		var x := 7.2 * cos(PI * j / 8.)
		var y := -9.3 * sin(PI * j / 8.)
		l("111940", [x * .92, 101. + y * .92, x * 1.36, 101. + y * 1.36], .43)
		l("586aa199", [x * 1.17, 101. + y * 1.17, x * 1.34, 101. + y * 1.34], .52)
	g("161b5182", "17235200", [-16., 86., 16., 86., 17., 96., -16., 97.])


func _pier(pos: Vector2, k: float) -> void:
	place(pos, 0., Vector2.ONE * k)
	var ink := Color("1a2554").lerp(Color("464c92"), (1. - k) * .57)
	var blue := Color("213571").lerp(Color("4b5494"), (1. - k) * .48)
	var pale := "5564a2"
	var copper := "ae7081"
	# Stone plinth tapering into the Atlantic light. A reflected blue
	# edge and a row of joints separate the massive blocks from the steel.
	if k > .8:
		_archway(ink, blue)
	else:
		p(ink, [-18, 126, -16, 81, 16, 81, 19, 126])
		g("344788", blue, [-18, 126, -16, 81, -10, 81, -11, 126], 0)
		g("172451", blue, [-11, 126, -10, 81, 15, 81, 18, 126], 0)
		for j in 6:
			box(ink, -15. + 5.1 * j, 113., 1.9, 5.8)
			box(pale, -15. + 5.1 * j, 113., .4, 5.8)
	box(ink, -20., 121., 40., 8.)
	box(blue, -20., 121., 8., 8.)
	box(pale, -20., 121., 40., .65)
	# A pointed portal carries the cross-braces. The back tower peeks
	# through the opening several yards behind the near pair of posts.
	p("172152", [-13., 2., -4., 7., -4.1, 70., -13., 70.])
	g("344d84", "242e67", [-8., 7., -4., 7., -4.1, 70., -8., 70.], 0)
	p(ink, [-10., 6., 10., 6., 10., 31., 5., 23., 0., 18., -5., 23., -10., 31.])
	p(blue, [-8., 23., 0., 16., 8., 23., 8., 26., 0., 18., -8., 26.])
	l("9485a8", [-6., 21.6, 0., 16.3], .55)
	for side in [-1., 1.]:
		l("0d1436", [side * 6., 19.4, 0., 14.5], .63)
		l("0d1436", [side * 2., 16.1, side * 3., 19.4], .43)
	p("131e50", [-1.2, 13.8, 1.2, 13.8, .64, 18.7, -.64, 18.7])
	for j in 2:
		var y := 35. + 15. * j
		p("223068", [-7., y, -5.4, y, 7., y + 14., 5.4, y + 14.])
		p("151d48", [5.27, y, 7., y, -5.27, y + 14., -7., y + 14.])
		l("576492", [5.7, y, -6.5, y + 13.2], .33)
		box("243671", -7., y + 13., 14., 1.46)
		box("455694", -7., y + 13., 14., .4)
	for dx in [-10., 10.]:
		p(ink, [dx - 4., 0., dx + 4., 0., dx + 4.8, 84., dx - 4.8, 84.])
		g("465594", "273b71", [dx - 3.97, 0., dx - 1.4, 0., dx - 1.4, 68., dx - 4.6, 68.], 0)
		box("868ab7", dx - 3.98, 0., .47, 62.)
		box("101846", dx + .35, 3., 2.49, 65.)
		box("425492", dx + 2.71, 3., .45, 65.)
		g("37224900", "c26059ab", [dx - 1.4, 27., dx + 4., 35., dx + 4., 67., dx - 1.4, 67.])
		# Alternating blocks and stepped drip edges come out at 4×.
		for j in 16:
			var y := 5. + 4. * j
			box("0e1c408a", dx - 3.9, y, 8., .42)
			box("0d153c74", dx - .27 + 1.58 * (j % 2), y - 3.57, .36, 3.57)
			box("8693be7a", dx - 3.8, y + .42, 2.45, .39)
		for j in 7:
			box(ink, dx - 4.4, 4. + 8.3 * j, 8.8, .72)
			box(pale, dx - 4.3, 4. + 8.3 * j, 2.7, .57)
		box(ink, dx - 5., -1., 10., 4.)
		box(blue, dx - 5.2, -1., 10.5, 1.)
		box(copper, dx - 5.1, -1., 4., .82)
		box(blue, dx - 3.4, -4., 6.5, 3.)
		box(ink, dx - .8, -9., 1.6, 6.)
		box(copper, dx - 1.8, -7.2, 3.6, .68)
		_bulb(V(dx, -8.), maxf(.95, 1.12 * k), pos + V(dx, -8.) * k)
		if not dark.has(bulbs.size() - 1):
			box("ffd595", dx - 5.1, -.88, 9.5, .58)
			g("ffab638d", "ff815200", [dx - 1.49, 3., dx + 1.5, 3., dx + 3., 23., dx - 1.49, 26.])
	for y in [5., 8., 32., 67.]:
		box(ink, -6.44, y, 13., 2.)
		box(blue, -6.4, y, 13., .66)
	for j in 7:
		box("0c1543", -5.54 + 1.66 * j, 10., 1.05, 3.6)
		box("6775ac", -4.59 + 1.66 * j, 10., .44, 3.6)
	box(ink, -17., 81., 34., 4.)
	box(blue, -17., 81., 34., 1.3)
	box(ink, -18., 84., 36., 1.2)
	place(Vector2.ZERO)


func _bridge() -> void:
	var west := V(164, 529)
	var east := V(357, 589)
	var bank := V(443, 604)
	_span(V(-361, 463), V(-92, 572), 19., 1.76, 26)
	_span(V(-92, 572), west - V(10.6, -3.), 26., 1.53, 30)
	_span(west + V(10.6, 3.), east - V(4.9, -1.4), 24., 1.49, 25)
	_span(east + V(4.9, 1.4), bank - V(3.6, -1.), 6., 1.12, 12)
	_span(bank + V(3.6, 1.), V(579, 614), 5.8, .91, 14)
	_stays(west, 1.063)
	_stays(east, .49)
	_pier(west, 1.063)
	_pier(east, .49)
	_pier(bank, .36)
	var ink := "101c50"
	# The space between beams and streetlights narrows towards the far end.
	# Small gaps in the lower truss let the opposite shore show through.
	p(
		"1c285fcc",
		[-350, _deck(-350), 545, _deck(545), 545, _deck(545) + 6., -350, _deck(-350) + 17.]
	)
	p(ink, [-350, _deck(-350), 545, _deck(545), 545, _deck(545) + 2., -350, _deck(-350) + 4.])
	var x := -347.
	var i := 0
	while x < 545.:
		var u := clampf((x + 10.) / 555., 0., 1.)
		var w := lerpf(17., 5., u)
		var h := lerpf(16., 4., u)
		var y := _deck(x)
		var y1 := _deck(x + w)
		var beam := lerpf(1.55, .51, u)
		var a := y + h * .81
		var b := y1 + h * .81
		box(ink, x, y, beam, h * .81)
		l("121e50", [x, a, x + w, b], beam)
		l("16215a", [x, y + h * .29, x + w * .46, a], beam * .73)
		l("112057", [x + w * .46, a, x + w, y1 + h * .29], beam * .73)
		l("45579c", [x, y + h * .26, x + w, y1 + h * .26], beam * .72)
		l("394264", [x, y - h * .14, x + w, y1 - h * .14], beam * .39)
		l("dfa491", [x, y, x + w, y1], beam * .52)
		if i % 2 == 0:
			var ty := y - .53 * h
			box(ink, x - .46, ty, .92, h * .61)
			box("394981", x - .78, y - 2., 1.56, 2.)
			box(ink, x - 1.51, ty - 2., 3., 2.7)
			box(ink, x - 2., ty - 2., 4., .63)
			p(ink, [x - 2., ty - 2., x, ty - 3., x + 2., ty - 2.])
			_bulb(V(x, ty), 1.79 - .85 * u)
			if not dark.has(bulbs.size() - 1):
				# Warm sheen directly below each working lantern.
				var d := .5 * w
				glow(V(x, y + .97), d * 1.72, "ff7d575b", .64)
				l("ffe6ab", [x - d * .58, y, x + d * .58, y1 - w * .068], .62)
				box("ffe597", x - .53, ty + .92, .54, y - ty - 1.)
		if i % 4 == 0:
			box("f5a76e", x + w * .29, y - 1.4, w * .36, .66)
		x += w
		i += 1
	# Waterline, fenders and the dark pool directly beneath the stone.
	p("132453", [137, 657, 156, 655, 188, 658, 189, 667, 137, 667])
	p("30497d", [137, 657, 148, 658, 149, 667, 137, 665])
	p("112453", [134, 665, 192, 665, 195, 669, 134, 669])
	box("6271ad", 138, 659, 10, .73)
	for j in 6:
		box("111e51", 138 + 9. * j, 663., 2., 5.)
	l("465a97", [134, 668, 195, 669], .83)
	glow(V(165, 669), 65., "162260ba", .18)
	Street.avenue(self)
	_illuminate()
