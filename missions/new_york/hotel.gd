extends "res://src/batch/plane.gd"
## The Marlowe. A brownstone hotel with a painted copper cornice and a
## cedar tank on a separate iron frame. Every paired opening is one suite.
const Stone = preload("res://missions/new_york/hotel.gdshader")
const INK := "070919"
const BURNISH := "a37850"
const BRASS := "e4ae65"
const IVORY := "fff4cf"
const LAMPS := [573., 661., 939., 1027.]
const CANOPY := Rect2(680, 665, 240, 35)
const HEIGHT := 52.8
const DIRS := [-1., 1.]
const STACKS := [Vector2(590, 63), Vector2(766, 76), Vector2(977, 51), Vector2(1000, 57)]
var spills := PackedColorArray()
var blade_power := 1.
var marquee_power := 1.
var _dead := 0
var _mains := true
var _scars := PackedVector2Array()
var _stone := ShaderMaterial.new()
var _roof_ink := PackedColorArray()
var _roof_shapes: Array[PackedVector2Array] = []


func _init() -> void:
	_stone.shader = Stone
	material = _stone
	spills.resize(24)
	spills.fill(Color.BLACK)
	_scars.resize(5)
	_structure()
	present(0., 0., -400., true)


func _power() -> void:
	_stone.set_shader_parameter("mains", float(_mains))
	_stone.set_shader_parameter("marquee", marquee_power)
	_stone.set_shader_parameter("lamps", spills)


func reset() -> void:
	if _dead or not _mains:
		_mains = true
		_dead = 0
		blade_power = 1.
		marquee_power = 1.
		_power()
		queue_redraw()


## The switch kills the circuit but does not puncture the glass.
func cut_power() -> void:
	if not _mains:
		return
	_mains = false
	blade_power = 0.
	marquee_power = 0.
	spills.fill(Color.BLACK)
	_power()
	queue_redraw()


func dark_lamps() -> int:
	return _dead & 15 if _mains else 15


func present(t: float, flash: float, sweep: float, powered: bool) -> void:
	if not powered:
		cut_power()
	if _mains:
		_stone.set_shader_parameter("lamps", spills)
	_stone.set_shader_parameter("hand", sweep)
	_stone.set_shader_parameter("lightning", flash)
	_stone.set_shader_parameter("clock", t)


func strike(at: Vector2) -> String:
	var index := 4 if CANOPY.has_point(at) else -1
	for i in LAMPS.size():
		if Rect2(LAMPS[i] - 10., 677., 20., 37.).has_point(at):
			index = i
			break
	if index < 0 or _dead & (1 << index):
		return ""
	_dead |= 1 << index
	_scars[index] = at
	if index == 4:
		marquee_power = 0.
		_stone.set_shader_parameter("marquee", 0.)
	elif _mains:
		blade_power -= .25
	queue_redraw()
	return "neon"


func _paint_plane() -> void:
	_roof()
	_wall()
	_cornice()
	_lobby()
	for i in _scars.size():
		if _dead & (1 << i):
			_impact(_scars[i], i)


func _impact(at: Vector2, index: int) -> void:
	# Enamel flakes and broken glass show where the sign was punctured.
	for i in 5:
		var dir := Vector2.from_angle(i * TAU * .2 + .45 * sin(index * 3. + i))
		var tip := at + dir * (5. + 4. * sin(at.x + 2. * i))
		var joint := at.lerp(tip, .65) + dir.orthogonal() * .95
		l("392135", [at.x, at.y, joint.x, joint.y, tip.x, tip.y], 1.35)
		l("e5bad6a0", [joint.x, joint.y, tip.x, tip.y], .64)
	p("0b0815", [at.x - 2.4, at.y, at.x, at.y - 2., at.x + 2.4, at.y - .5, at.x + 1., at.y + 2.4, at.x - 2., at.y + 2.])
	l("ad7e78", [at.x + 1., at.y + 2.4, at.x - 2., at.y + 2.], .62)


## The outer cuts are built once, so the holes in the ironwork stay
## shootable even before a first draw, on a headless run, or at high zoom.
func roof_at(at: Vector2) -> bool:
	if not Rect2(548, 4, 505, 134).has_point(at):
		return false
	for poly in _roof_shapes:
		if Geometry2D.is_point_in_polygon(at, poly):
			return true
	return false


func _mass(hue: String, path: Array) -> void:
	_roof_shapes.append(pts(path))
	_roof_ink.append(Color(hue))


func _slab(hue: String, x: float, y: float, w: float, h: float) -> void:
	_mass(hue, [x, y, x + w, y, x + w, y + h, x, y + h])


func _structure() -> void:
	# From skylight to flues to a raw timber gravity tank. Gaps between
	# its supports and the rungs of the ladder are open to the sky.
	_slab("131624", 548, 101, 504, 9)
	_mass("08101e", [548, 110, 1052, 110, 1045, 119, 1045, 138, 555, 138, 555, 119])
	_slab("191c32", 557, 96, 485, 9)
	_slab("161126", 802, 68, 131, 35)
	_mass("080a18", [796, 68, 796, 64, 932, 59, 938, 66, 938, 69])
	_slab("171128", 887, 36, 2.5, 27)
	_slab("0a0a18", 874, 40, 30, 1.5)
	_slab("101126", 877, 46, 20, 1.)
	for v in STACKS:
		var x: float = v.x
		var y: float = v.y
		_slab("1a1222", x - 10, y, 20, 103 - y)
		_slab("151024", x - 12, y - 1, 24, 5)
		_slab("141020", x - 6, y - 10, 12, 10)
		_slab("121226", x - 7, y - 12, 14, 3)
	for x in [646., 706.]:
		_mass("090b19", [x, 77, x + 6, 77, x + 8, 102, x - 3, 102])
		_mass("0a0b15", [x, 79, x + 5, 79, 1358. - x, 101, 1353. - x, 101])
	_slab("070b17", 622, 78, 115, 5)
	_mass("101323", [631, 25, 727, 25, 725, 77, 715, 79, 643, 79, 632, 77])
	_mass("0d101e", [626, 25, 676, 7, 682, 7, 732, 25, 732, 27, 707, 30, 653, 30, 626, 27])
	_slab("121524", 675, 4, 8, 5)
	for x in [724., 735.]:
		_slab("110e1c", x, 23, 1.8, 78)
	for y in range(27, 100, 6):
		_slab("111423", 724., y, 11, 1.4)


func _roof() -> void:
	for i in _roof_shapes.size():
		fill_shape(_roof_shapes[i], _roof_ink[i])
	# Stair enclosure with pitched tarpaper and a sliver of ice blue sky.
	l("697693", [797, 64, 931, 59], 1.1)
	p("313650", [912, 69, 933, 68, 933, 97, 911, 97])
	p("241929", [804, 73, 911, 71, 911, 97, 804, 97])
	p("0c0d1e", [804, 70, 908, 70, 887, 77, 804, 88])
	for i in 4:
		box("121020", 817 + i * 22, 78, 17, 19)
		for j in 3:
			box("414258", 818 + i * 22, 80 + j * 4, 15, 1.)
	l("947e86", [910, 69, 910, 96], 1.4)
	for v in STACKS:
		var x: float = v.x
		var y: float = v.y
		g("20121c", "5c3541", [x - 9, y + 4, x + 9, y + 4, x + 9, 97, x - 9, 97], 0)
		p("130e20", [x - 10, y + 4, x + 10, y + 4, x + 10, y + 6, x - 10, y + 15])
		box("613b38", x + 1, y - 10, 5, 9)
		box("745357", x - 11, y, 22, 1.2)
		box("958895", x - 7, y - 12, 14, .95)
		for i in floori((95 - y) / 5.):
			var b := y + 5. + i * 5.
			box("1a101e", x - 10, b, 19, .75)
			box("1c121d", x - 3 + i % 2 * 8, b, .8, 5)
		box("46506d", x + 9, y + 6, 1, 90 - y)
	# Curved cedar staves wrap around a faceted cylinder. Five iron hoops
	# and the conical roof have blue wet edges on the moonward side.
	g("261b28", "090d1b", [631, 25, 727, 25, 725, 76, 632, 76], 0)
	g("181326", "584549", [680, 28, 726, 26, 725, 76, 682, 78], 0)
	p("53617e", [711, 27, 725, 25, 724, 75, 716, 76])
	for i in range(-11, 12):
		var x := 679. + 46. * sin(.13 * i)
		var y := 78. - i * i * .026
		var h: float = fposmod(i * 1.101, 4.)
		box("090c1bba", x, 26, .66, y - 26)
		p("a8948240", [x + .75, 28, x + 1.66, 29, x + 1.4, 38 + 7 * h, x + .75, 54 + 3 * h])
	for y in [32, 39, 52, 65, 74]:
		l("080a17", [631, y - 1, 655, y + 2, 697, y + 2, 725, y - 1], 1.85)
		l("8294ad", [697, y + 1, 725, y - 2], .65)
	p("040916", [632, 28, 724, 28, 723, 31, 696, 34, 633, 43])
	p("1d2841", [628, 25, 674, 9, 659, 27])
	p("273752", [679, 7, 655, 26, 692, 26])
	p("2b3550", [682, 7, 710, 26, 731, 25])
	p("6b7994", [682, 7, 730, 25, 722, 25])
	l("b3c1cd", [683, 8, 731, 25], .83)
	l("525772", [627, 26, 656, 29, 705, 29, 731, 26], .86)
	box("69768c", 675, 4, 8, 1.1)
	for x in [646., 706.]:
		l("485473", [x + 6, 83, x + 8, 99], 1.)
	box("4e5770", 622, 78, 115, 1.)
	for x in [724., 735.]:
		box("0b0d19", x, 26, 1.8, 53)
		box("64738a", x + 1.3, 27, .6, 55)
	for y in range(27, 80, 6):
		box("0b0c17", 724, y, 12, 1.5)
		box("576183", 724, y, 11, .52)


# A compact carved rosette. Four split petals occupy the dark relief.
func _rosette(x: float, y: float, w: float, metal: bool) -> void:
	var shade := Color("17272e" if metal else "3c2028")
	var tip := Color("7e9786" if metal else "c7805c")
	var mid := Color("446056" if metal else "925043")
	var at := V(x, y)
	var points := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.
		points.append(at + Vector2.from_angle(a) * w)
	fill_shape(points, shade)
	for i in 4:
		var axis := Vector2.from_angle(i * PI * .5) * w * .83
		var side := axis.orthogonal() * .39
		var a := at + axis * .52 + side
		var b := at + axis * .52 - side
		fill_shape(PackedVector2Array([at, a, at + axis, b]), mid)
		fill_shape(PackedVector2Array([at, a, at + axis]), tip)
	box(tip, x - w * .17, y - w * .17, w * .34, w * .34)


func _cornice() -> void:
	# Verdigris pressed metal, slate shadow, egg-and-dart teeth and
	# bracket pairs. The deep projection casts into the upper course.
	p("070512be", [555, 127, 1044, 127, 1044, 141, 1027, 147, 556, 152])
	g("211b28", "492b30", [556, 97, 1042, 97, 1042, 102, 556, 102], 0)
	box("465377", 558, 96, 483, 1)
	g("46716d", "102634", [548, 101, 1052, 101, 1052, 109, 548, 109])
	box("91aaa8", 548, 101, 504, 1.7)
	box("19202b", 549, 106, 502, 1.4)
	box("485754", 549, 108, 502, 1.)
	p("090d17", [548, 109, 1052, 109, 1047, 114, 554, 114])
	box("3a5254", 553, 113, 494, 1.4)
	box("16232b", 556, 115, 488, 17)
	for i in 60:
		var x := 559. + 8 * i
		box("0b0f1a", x, 114, 6, 5)
		box("626a5e", x + .6, 114, 5., 2.4)
		box("273737", x + .6, 116.4, 4, 1.)
	for i in 17:
		var x := 568. + 29 * i
		var wide := i % 4 == 0
		var w := 7.8 if wide else 4.8
		p("050611", [x - w, 115, x + w + 4, 115, x + w, 131, x - w - 3, 132, x - w - 7, 123])
		p("253334", [x - w, 111, x + w, 111, x + w, 117, x + w - 2, 121, x + 2, 131, x - 2, 131, x - w, 119])
		p("466260", [x, 112, x + w, 112, x + w - 2, 117, x + 2, 126, x - 1, 119])
		g("929080", "274343", [x - w, 110, x + w, 110, x + w, 114, x - w, 114])
		box("6e8876", x - w + 1, 117, w * 2 - 2, 1.25)
		if wide:
			_rosette(x, 121.3, 3.85, true)
			box("446960", x - 3, 127, 6, .93)
			box("759185", x - 3, 128.1, 6, .67)
		else:
			box("406053", x - 2., 120., 4., 2.9)
			box("6a8572", x - 1.5, 120., 3., .77)
			box("2d4341", x - 1.6, 124., 3.2, 2.8)
		if i < 16:
			p("0b1823", [x + 8, 119, x + 21, 119, x + 19, 128, x + 10, 128])
			p("374f4c", [x + 11, 125, x + 14, 120, x + 18, 125, x + 14, 126])
			l("55726b", [x + 9, 121, x + 14.5, 124, x + 20, 121], .52)
			box("647474", x + 14, 124, 1.4, 2.2)
	g("3c5f60", "122432", [554, 130, 1046, 130, 1046, 136, 554, 136])
	box("6e8679", 554, 130, 492, 1.1)
	box("94816c", 555, 135, 490, 1.)
	for i in 12:
		var x := 552. + 41. * i
		p("bac7c756", [x, 102, x + 24, 101, x + 37, 102, x + 14, 102.8])
		p("101a295c", [x + 25, 103, x + 29, 103, x + 21, 109, x + 12, 109])


func _wall() -> void:
	g("3d2230", "5a3134", [556, 136, 1044, 136, 1044, 657, 556, 657], 0)
	# Horizontal beds of sandstone continue through the wider corner
	# blocks. Only the exposed strips at the window sides need courses.
	for col in 5:
		var x := 567.5 + 116 * col
		var corner := col == 0 or col == 4
		var w := 11.5 if corner else 7.5
		for i in 60:
			var y := 137. + 8.5 * i
			var n := posmod(7 * i + 3 * col, 11)
			var tone := Color("784335" if corner else "603535").lerp(Color("302331"), n * .051)
			box(tone, x - w, y, 2 * w, 8.)
			box("1b1020", x - w, y + 7.5, 2 * w, 1.15)
			box("a66c5475", x - w + .5, y + .25, 2 * w - 1, .73)
			p("1a101e8c", [x - w, y, x - w + 2, y + .3, x - w + 1.4, y + 7.5, x - w, y + 7.5])
			if n < 4:
				p("29172a6d", [x + w, y + 3, x + w - 2, y + 4, x + w - 4, y + 6.5, x + w - n * 2 - 1, y + 7.6, x + w, y + 7.6])
				box("bd8b694b", x - 3 + n, y + 2., 1.42, .83)
			if n > 7:
				p("ad665758", [x - w + 2, y + 5, x + 3, y + 4, x + 2, y + 5.3, x - 2, y + 5.8])
			if corner:
				box("aa76615e", x + w - 2, y + .5, 1.5, 6.4)
		var a := x + 8.5 if col == 0 else x - 9. if col == 4 else x
		if corner:
			box("221320", a, 137, 1.3, 504)
	for r in 6:
		var y := 155. + 85 * r
		for c in 4:
			var x := 575. + 116 * c
			_opening(x, y, c, r)
	for x in [562., 1038.]:
		_downpipe(x)


func _downpipe(x: float) -> void:
	# Lengths of green copper, still dark in the collars.
	box("150d1b97", x - 4.1, 137, 5., 507)
	g("112027", "485652", [x - 2, 137, x + 2, 137, x + 2, 646, x - 2, 646], 0)
	box("0b1520", x + 1.5, 139, .58, 507)
	for i in 8:
		var y := 143. + 66. * i
		box("6b7e74", x + .5, y, .49, 23.)
		box("111424", x - 2.9, y, 5.8, 4)
		box("394c4e", x - 2.9, y, 5.8, 2)
		box("839288", x - 2.9, y, 5.8, .67)


func _opening(x: float, y: float, c: int, r: int) -> void:
	var b := y + HEIGHT
	# Sunken amber oak frames share one rusticated surround.
	box("251423", x - 3.8, y - 7, 108.6, 61.)
	p("0c0a18", [x - 4, y - 6, x + 105, y - 6, x + 103, y + 4, x - 3, y + 19])
	p("18131d", [x - 2, y - 1, x + 103, y - 1, x + 102, b, x - 2, b])
	for k in 2:
		var a := x if k == 0 else x + 70.
		var end := x + 64.8 if k == 0 else x + 101.
		p("442630", [a - 2.4, y - 1., a, y, a, b, a - 2.4, b + 2.])
		box("684335", a - 1.33, y, .52, HEIGHT)
		box("140d18", end, y, 2., HEIGHT)
		box("795346", end + .36, y, .61, HEIGHT)
	# Center stile and inset trim carry spill from the same apartment.
	box("21151d", x + 65.7, y - 3., 3.5, 56)
	box("573128", x + 66.1, y, 1.14, HEIGHT)
	box("996947", x + 66.2, y, .41, HEIGHT)
	for d in DIRS:
		var a: float = x + 50.5 + 53.65 * d
		box("1b101d" if d < 0 else "885047", a - .4, y + 1, .75, HEIGHT - 2.)
		for i in 3:
			var h := y + 9. + i * 16.
			p("130f1b84", [a - 1, h, a + 1.3, h - .5, a + 2, h + 5, a, h + 2])
	_lintel(x + 50.5, y, c, r)
	_sill(x, b, c, r)


func _lintel(x: float, y: float, c: int, r: int) -> void:
	# Flattened segmental arches in alternating rows. Separate voussoirs
	# meet at the carved keystone. Mid-storey openings use square headers.
	var arch := r in [0, 2, 4, 5]
	var rise := 6. if arch else 1.
	g("492931", "2a1624", [x - 53, y - 18, x + 53, y - 18, x + 53, y, x - 53, y])
	p("190f20", [x - 55, y - 16, x + 54, y - 16, x + 47, y - 11, x - 55, y - 5])
	box("100e17", x - 52, y - 5, 104, 7)
	p("341c22", [x - 52, y - 8, x + 52, y - 8, x + 48, y - 1, x - 50, y - 1])
	for i in 11:
		var u := i / 11.
		var v := (i + 1) / 11.
		var a := 54. * (u * 2. - 1.)
		var z := 54. * (v * 2. - 1.)
		var top := y - 8. - rise * 4. * u * (1. - u)
		var end := y - 8. - rise * 4. * v * (1. - v)
		var c1 := top + 4.8
		var c2 := end + 4.8
		var face := ["774039", "874c41", "653537", "9a5c48"][posmod(i + 2 * c + r, 4)] as String
		p(face, [x + a, top, x + z - .35, end, x + z * .95 - .6, c2, x + a * .95, c1])
		p("b57e5d", [x + a, top, x + z, end, x + z - .25, end + .75, x + a, top + .84])
		p("321b23", [x + a * .95, c1 - 1, x + z * .95, c2 - .77, x + z * .95, c2, x + a * .95, c1])
		if i % 2 == 1:
			p("ce8b616c", [x + a * .96, top + 2, x + z, end + .5, x + z * .95, c2 - 2])
	for d in DIRS:
		var a: float = x + d * 51.
		p("1b111e", [a - 3, y - 6, a + 4, y - 6, a + 3, y + 3, a - 2, y + 8])
		box("774638", a - 3, y - 5, 6, 5)
		box("9d674c", a - 4, y - 5, 8, 1.35)
		box("442529", a - 2, y, 4, 1.5)
		p("87504a", [a - 3, y + 1, a + 3, y + 1, a + 1, y + 4.8, a - 1, y + 4.8])
	# Dark glazed transom under a brownstone arch.
	if arch:
		p("070f1d", [x - 48, y - 2, x - 33, y - 5, x - 13, y - 7, x + 13, y - 7, x + 33, y - 5, x + 48, y - 2])
		for j in 6:
			var a: float = x + (j - 3) * 13.
			var h: float = 2. + 2. * sin(j * .58)
			p("47333a", [a, y - 1.6, a + 1., y - h - 1.5, a + 11., y - h - 1.5, a + 12, y - 1.6])
			p("98745e", [a + 2, y - 2., a + 6, y - h - 1.5, a + 7, y - h - 1.5, a + 3, y - 2])
	else:
		box("241726", x - 54, y - 14, 108, 6.)
		g("ae6d52", "64322e", [x - 55, y - 14, x + 55, y - 14, x + 53, y - 10, x - 53, y - 10])
		box("c9967877", x - 54, y - 14, 108, .75)
		for k in 10:
			box("593133", x - 48 + k * 10., y - 10, 6, 2.35)
	var h := y - 14. - (1.8 if arch else .5)
	if not arch:
		for d in DIRS:
			p("673a34", [x + d * 8, y - 11, x + d * 28, y - 11, x + d * 25, y - 13, x + d * 16, y - 12])
			p("d09a6a", [x + d * 24, y - 10.5, x + d * 39, y - 10.5, x + d * 42, y - 11, x + d * 28, y - 10.9])
	p("26131b", [x - 6, h, x + 6, h, x + 4, y - 2.2, x - 4, y - 1.4])
	g("c57f55", "6a3630", [x - 5, h, x + 5, h, x + 3, y - 3., x - 3, y - 3.])
	box("e2ad7d", x - 5, h, 10, .9)
	_rosette(x, h + 4.7, 2.93, false)
	p("4d2325", [x - 1.4, h + 8., x + 1.4, h + 8., x, y - 4.])
	box("542f2a", x - 3., y - 4., 6., .64)
	box("090b15", x - 50.5, y - 1.5, 101, 1.5)
	box("b77d55", x - 50.5, y - 1.1, 101, .33)


func _sill(x: float, y: float, c: int, r: int) -> void:
	# A bevelled slab bedded over two scrolls. Sky puddles at the outer
	# edge vary from bay to bay and meet the externally animated drips.
	p("180d19", [x - 6, y + 2, x + 107, y + 2, x + 102, y + 11, x + 6, y + 11, x - 6, y + 15])
	g("413040", "764038", [x - 3, y, x + 104, y, x + 107, y + 3.3, x - 6, y + 3.3])
	box("663638", x - 6, y + 3.25, 113, 3.8)
	box("bd8062", x - 6, y + 3.22, 113, .94)
	box("341a22", x - 5, y + 6.8, 111, 1.8)
	box("78483d", x - 3, y + 8, 107, 1.8)
	box("ae6a50", x - 3, y + 8, 107, .62)
	var a := x + sin(x * .06 + y * .072) * 17.
	p("4e4f60", [a + 20, y + .8, a + 71, y + .5, a + 59, y + 1.72, a + 21, y + 1.93])
	p("737c94", [a + 43, y + 1.93, a + 63, y + 1.3, a + 81, y + 1.9, a + 70, y + 2.25])
	box("cfc8c3", x + 25. + (c * 36 + r * 17) % 54, y + 2.38, 8., .38)
	var q := x + 4 + (27 * r + 17 * c) % 83
	p("351b245e", [q, y + 4, q + 4, y + 5, q + 8, y + 6.7, q + 6, y + 6.7, q + 3, y + 5])
	box("a56e5959", q + 2, y + 4.8, 6., .57)
	box("4e2a2b", q + 14., y + 5.4, .85, .55)
	box("3216248b", q + 15.6, y + 4.65, .51, .63)
	for d in DIRS:
		var b: float = x + 50.5 + d * 44.
		box("2b1420", b - 4, y + 9.8, 8, 5)
		box("6e3631", b - 3, y + 9.7, 6, 2.2)
		p("9f624a", [b - 2.5, y + 10.3, b + 2.5, y + 10.3, b + 1.4, y + 13, b - 1.4, y + 13])


# Cast letters on the canvas valance. Each heavy stem and its serifs
# is a filled cut. The design remains readable on unlit brass.
const LETTERS := {
	"M": [[-9, 9, -9, -9, -6, -9, 0, 3, 6, -9, 9, -9, 9, 9, 6, 9, 6, -5, 0, 8, -1, 8, -7, -5, -7, 9]],
	"A": [[-9, 9, -1, -9, 1, -9, 9, 9, 5, 9, -.6, -5, -7, 9], [-5, 3, 5, 3, 5, 4.5, -5, 4.5]],
	"R":
	[
		[-7, 9, -7, -9, 2, -9, 6, -8, 8, -5, 7, -1, 4, 1, -5, 1, -5, -.4, 2, -.4, 4, -2, 4, -6, 2, -7.6, -4, -7.6, -4, 9],
		[0, 0, 4, 0, 9, 9, 5, 9]
	],
	"L": [[-7, -9, -4, -9, -4, 7.5, 3, 7.5, 6, 4, 6, 9, -7, 9]],
	"O":
	[
		[-2, -9, 3, -9, 7, -7, 9, -3, 9, 3, 6, 8, 2, 9, -2, 9, -2, 7.6, 2, 7.6, 5, 4, 5, -4, 2, -7.6, -2, -7.6],
		[-2, -9, -2, -7.6, -5, -4, -5, 4, -2, 7.6, -2, 9, -6, 8, -9, 3, -9, -3, -7, -7]
	],
	"W": [[-10, -9, -6.5, -9, -2, 4, 1, -4, 2, -3, -2, 9, -4, 9], [-2, -9, 1.5, -9, 6, 4, 10, -9, 12, -9, 6, 9, 4, 9]],
	"E": [[-7, -9, 6, -9, 6, -5, 3, -7.7, -4, -7.7, -4, -1, 1, -1, 3, -3, 3, 2, 1, .4, -4, .4, -4, 7.5, 3, 7.5, 7, 4, 7, 9, -7, 9]]
}
const FEET := {"M": [-8, 7], "A": [-8, 7], "R": [-6, 7], "L": [-6], "W": [], "O": [], "E": [-6]}
const HEADS := {"M": [-8, 7], "A": [], "R": [-6], "L": [-6], "W": [-9, -1, 10], "O": [], "E": [-6]}


func _letter(ch: String, x: float, y: float, on: bool) -> void:
	var hi := "fff3bc" if on else "98704e"
	var lo := "e0a25f" if on else "533329"
	for shape in LETTERS[ch]:
		var a: Array = []
		for i in range(0, shape.size(), 2):
			a.append(x + shape[i])
			a.append(y + shape[i + 1])
		g(hi, lo, a)
	for k in FEET[ch]:
		box(lo, x + k - 3., y + 8., 6., 1.16)
	for k in HEADS[ch]:
		box(hi, x + k - 3., y - 9.1, 6., 1.14)


func _lobby() -> void:
	# Brass threshold and two recessed salons below the granite belt course.
	box(INK, 556, 643, 488, 119)
	g("281625", "77433a", [556, 643, 1044, 643, 1044, 667, 556, 667])
	box("28141e", 556, 648, 488, 6)
	box("b97c5e", 556, 646, 488, 2)
	box("774337", 556, 654, 488, 4)
	for i in 17:
		p("2b1721", [557 + i * 29, 654, 558 + i * 29, 655, 560 + i * 29, 662, 558 + i * 29, 662])
	for x in [617., 983.]:
		_salon(x)
	for i in LAMPS.size():
		_sconce(LAMPS[i], i)
	# Interior steps, revolving door and the slanted panes either side.
	g("ac5e25", "ffe7a7", [682, 702, 918, 702, 918, 760, 682, 760])
	for d in DIRS:
		for i in 3:
			var x: float = 800. + d * (50. + i * 26.)
			g("bc6932", "432427", [x - 11, 705, x + 11, 705, x + 11, 755, x - 11, 755])
			p("f4a14d", [x - 11, 706, x + 11, 706, x + 11, 711, x - 11, 726])
			p("ffe79c32", [x + 10, 719, x + 10, 730, x - 10, 749, x - 10, 743])
			box("2e1921", x - 13, 703, 3, 52)
			box("4e2a23", x - 11, 741, 22, 3)
			box(BRASS, x + 10, 704, 1, 48)
		var jamb: float = 800 + d * 37.
		box("231620", jamb - 4, 708, 8, 47)
		box("faac4e", jamb - 4, 708, 1., 46)
		p("8d4931", [800, 706, jamb - 4. * d, 718, jamb - 4. * d, 752, 800, 755])
		p("ffcf7d", [800, 712, jamb - 7. * d, 720, jamb - 7. * d, 749, 800, 751])
		p("e19950", [800, 712, jamb - 7. * d, 720, jamb - 7. * d, 727, 800, 737])
		box("ac6222", jamb - 14 * d, 731, 2.5, 11)
		box("ffefb2", jamb - 14 * d, 731, .8, 11)
		l("9d6335", [800 + d * 5, 745, jamb - d * 8, 743], 1.)
	box("59321e", 798, 704, 4, 51)
	box("ffe780", 798, 706, 1, 47)
	for j in 3:
		box("53403b", 689 - 6 * j, 754 + 3 * j, 222 + 12 * j, 3)
		box("efaa6c", 689 - 6 * j, 754 + 3 * j, 222 + 12 * j, 1)
	_canopy()


func _salon(x: float) -> void:
	box("603235", x - 38, 663, 76, 96)
	g("9f6047", "58292e", [x - 39, 665, x - 27, 658, x, 654, x + 27, 658, x + 39, 665, x + 39, 678, x - 39, 678])
	p("321522", [x - 34, 668, x - 18, 662, x, 660, x + 18, 662, x + 34, 668, x + 34, 676, x - 34, 676])
	p("c78758", [x - 6, 654, x + 6, 654, x + 3, 666, x - 3, 666])
	box("331c24", x - 39, 665, 78, 2.)
	box("060914", x - 37, 666, 74, 94)
	g("d27635", "722b24", [x - 30, 675, x + 30, 675, x + 30, 749, x - 30, 749])
	p("713322", [x - 30, 676, x + 30, 676, x + 30, 684, x - 30, 724])
	p("fcb45e", [x - 24, 690, x + 25, 690, x + 12, 728, x - 16, 728])
	if _mains:
		glow(V(x, 705), 39., "ff9b3868", 1.6)
	# Shadow of curtain folds and the tops of easy chairs.
	p("341a22", [x - 30, 677, x - 7, 677, x - 22, 717, x - 12, 749, x - 30, 749])
	p("402127", [x + 30, 677, x + 9, 677, x + 23, 717, x + 15, 749, x + 30, 749])
	p(
		"2b1421",
		[
			x - 25,
			735,
			x - 21,
			728,
			x - 14,
			726,
			x - 7,
			729,
			x - 2,
			740,
			x + 8,
			739,
			x + 13,
			731,
			x + 21,
			729,
			x + 28,
			733,
			x + 30,
			749,
			x - 28,
			749
		]
	)
	l("412123", [x, 682, x, 701], 1.25)
	p("ffde88", [x - 6, 702, x + 6, 702, x + 9, 713, x - 9, 713])
	p("fff5c0", [x - 3, 702, x + 3, 702, x + 6, 713, x - 6, 713])
	for k in [-1., 1.]:
		var a: float = x + k * 11.
		box("241624", a - 1.4, 674, 2.8, 77)
		box("714536", a + .6, 674, .8, 77)
	for y in [674., 688., 722., 748.]:
		box("402524", x - 31, y, 62, 2.4)
		box("b18555", x - 31, y, 62, .65)
	p("ffecb81f", [x + 12, 691, x + 18, 691, x - 13, 746, x - 24, 746])
	p("ffecb824", [x + 24, 691, x + 25.5, 691, x - 4, 746, x - 7, 746])
	box("342028", x - 35, 750, 70, 12)
	box("69483b", x - 35, 750, 70, 2.)
	l("cc8a50", [x - 30, 670, x + 30, 670], .8)
	for i in range(-2, 3):
		l("30141a", [x, 688, x + 14 * i, 675], 1.14)


func _sconce(x: float, index: int) -> void:
	var on: bool = _mains and (_dead & (1 << index)) == 0
	for i in 8:
		var y := 662. + 12. * i
		box("61342f", x - 12, y, 24, 11.)
		box("9b5a44", x - 12, y, 24, .75)
		box("331a21", x - 10, y + 1, 3, 10.)
	p("1c101f", [x - 11, 687, x - 3, 672, x + 9, 707, x - 2, 734, x - 12, 748])
	g("312124", "111622", [x - 8, 685, x + 8, 685, x + 5, 706, x - 5, 706])
	p(INK, [x - 11, 687, x - 3, 680, x, 674, x + 3, 680, x + 11, 687, x + 7, 689, x + 5, 706, x, 716, x - 5, 706, x - 8, 689])
	p("65726a", [x - 10, 686, x - 3, 680, x + 3, 680, x + 10, 686])
	p("c89150", [x + 2, 680, x + 10, 686, x + 6, 686])
	box(BRASS, x - 1.5, 674, 3, 4)
	if on:
		glow(V(x, 694), 52., "ff812999", 1.5)
		g("ffb94f95", "ff912311", [x - 4, 707, x + 4, 707, x + 12, 760, x - 12, 760])
		g("ffd882", "ff9320", [x - 7, 689, x + 7, 689, x + 4, 705, x - 4, 705])
		p("fff7be", [x - 4, 689, x + 4, 689, x + 2, 705, x - 2, 705])
	else:
		p("343139", [x - 7, 689, x + 7, 689, x + 4, 705, x - 4, 705])
	for d in DIRS:
		l("72442b", [x + 4 * d, 688, x + 2 * d, 705], .85)
	box(BURNISH, x - 10, 686, 20, 1.17)
	box(BRASS if on else BURNISH, x - 6, 705, 12, 1.35)
	box("926147", x - 2, 709, 4, 2)
	box("271521", x - 12, 754, 24, 8)
	box("ca8963", x - 12, 753, 24, 1.8)


func _canopy() -> void:
	var on := marquee_power > 0.
	# A faded oxblood canopy hangs from iron stays above the entrance.
	p("100c13", [674, 666, 697, 647, 903, 647, 926, 666, 926, 700, 901, 716, 699, 716, 674, 700])
	g("29121a", "aa3b2e", [698, 648, 902, 648, 923, 670, 677, 670])
	for i in range(-7, 8):
		p("551e24", [796 + i * 14, 648, 804 + i * 14, 648, 805 + i * 16, 667, 795 + i * 16, 667])
		p("c8745159", [803 + i * 14, 648, 804 + i * 14, 648, 805 + i * 16, 667, 803 + i * 16, 667])
	l("55332c", [697, 648, 676, 668], 1.7)
	l("75442d", [903, 648, 924, 668], 1.7)
	# Recessed bulbs under a varnished soffit.
	g("341823", "a36a3a" if on else "251d21", [680, 697, 920, 697, 898, 713, 702, 713])
	for i in 17:
		var x := 688. + 14. * i
		l("51211f", [x, 699, 800 + (x - 800) * .863, 711], .94)
	for i in 22:
		var x := 700. + i * 9.5
		box(IVORY if on else "352a2a", x - 1.45, 709, 2.9, 2.44)
	if on:
		glow(V(800, 713), 163., "ffb44b87", .24)
		for x in [712., 752., 794., 836., 879.]:
			glow(V(x, 708), 45., "ffa34a87", .38)
	# Scalloped canvas valance around a hand-lettered brass nameplate.
	for j in 15:
		var x := 688. + 16. * j
		p("431a1e", [x - 8, 696, x + 8, 696, x + 8, 702, x + 4, 706, x - 4, 706, x - 8, 702])
		l("dca45e", [x - 8, 702, x - 4, 706, x + 4, 706, x + 8, 702], .7)
	box("120e18", 676, 665, 248, 35)
	g("15403e", "101824", [678, 667, 922, 667, 922, 699, 678, 699])
	g("9a6536", "3a2c26", [678, 665, 922, 665, 922, 668, 678, 668])
	box("edb86d", 678, 665, 244, .8)
	box("c0965a", 677, 698, 246, 1.36)
	l("b7804b", [691, 670, 909, 670, 915, 676, 915, 690, 910, 695, 690, 695, 685, 690, 685, 676, 691, 670], .88)
	for d in DIRS:
		var x: float = 800 + d * 103.
		p("ce9452", [x - 5, 683, x, 678, x + 5, 683, x, 688])
		p("422429", [x - 3, 683, x, 680, x + 3, 683, x, 686])
		box("e0b679", x - .79, 681, 1.6, 4.)
	if on:
		glow(V(800, 684), 149., "ffac3936", .29)
	for i in 7:
		_letter("MARLOWE"[i], 800. + (i - 3) * 26.5, 682.4, on)
