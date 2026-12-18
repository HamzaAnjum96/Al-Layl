extends "res://src/batch/plane.gd"
## Small, breakable planes. Opening a single lamp circuit or fracturing
## the glazing must not rebuild the whole block in the middle of a shot.
const FRACTURE := preload("res://missions/new_york/fracture.gd")
const INK := "0b0c23"
const SODA := [1025, 1110]
const LAMPS := [161, 484]
const DYE := ["103973", "da2c6e", "163369", "f89919", "0488be", "df4555"]
var _broken := {}
var _cracks: Array[Node2D] = []
var _props: Array[Node2D] = []


class Pane:
	extends Node2D
	var cut: FRACTURE
	var warm: float

	func _draw() -> void:
		cut.paint(get_canvas_item(), warm, .23)


class Prop:
	extends "res://src/batch/plane.gd"
	var art: Callable

	func _paint_plane() -> void:
		art.call()


func _ready() -> void:
	for i in 5:
		var part := Prop.new()
		part.art = _paint.bind(part, i)
		add_child(part)
		_props.append(part)


func reset() -> void:
	for chip in _cracks:
		chip.queue_free()
	_cracks.clear()
	if not _broken.is_empty():
		_broken.clear()
		for part in _props:
			part.queue_redraw()


func _chip(at: Vector2, lit: bool) -> void:
	var pane := Pane.new()
	pane.position = at
	pane.warm = float(lit)
	pane.cut = FRACTURE.new(Vector2.ZERO, hash(at))
	add_child(pane)
	_cracks.append(pane)


func _hit(id: int, part: int) -> void:
	if not _broken.has(id):
		_broken[id] = true
		_props[part].queue_redraw()


func strike(at: Vector2) -> String:
	for i in SODA.size():
		if Rect2(SODA[i], 468, 82, 182).has_point(at):
			_hit(i, i)
			var glazed := at.y < 572
			if glazed:
				_chip(at, false)
			return "glass" if glazed else "metal"
	for i in LAMPS.size():
		if Rect2(LAMPS[i] - 19, 410, 38, 77).has_point(at):
			_hit(i + 2, i + 2)
			return "paper"
	if Rect2(211, 497, 55, 30).has_point(at):
		_hit(10 + floori((at.x - 211) / 11.), 4)
		return "glass"
	if Rect2(618, 467, 390, 157).has_point(at) or Rect2(404, 463, 73, 153).has_point(at):
		_chip(at, at.x < 500.)
		return "glass"
	if Rect2(325, 497, 47, 28).has_point(at):
		return "metal"
	return ""


func _paint(part: Prop, id: int) -> void:
	if id < 2:
		_machine(part, SODA[id], id)
	elif id < 4:
		_lantern(part, LAMPS[id - 2], _broken.has(id))
	else:
		for i in 5:
			_bottle(part, 212 + i * 11, i)


func _bottle(a: Prop, x: int, i: int) -> void:
	var y := 496 + i % 3 * 3
	var tint := ["1a1929", "6f211f", "41332a", "431528", "5e2024"][i] as String
	if _broken.has(10 + i):
		a.p(tint, [x, 518, x + 2, 520, x + 4, 523, x + 9, 516, x + 9, 525, x, 525])
		a.l("ffe494", [x + 4, 522, x + 9, 516], .7)
		a.p("dc8b38", [x + 3, 524, x + 5, 522, x + 6, 524])
		return
	a.p("9b382757", [x, 525, x + 4, 519, x + 9, 525, x + 19, 525, x + 22, 526, x + 1, 526])
	a.g(
		tint,
		"201329",
		[
			x + 2,
			y,
			x + 6,
			y,
			x + 6,
			y + 7,
			x + 9,
			y + 10,
			x + 9,
			525,
			x,
			525,
			x,
			y + 10,
			x + 2,
			y + 7
		],
		0
	)
	a.box("602234", x + 1, y, 6, 2)
	a.box("ffe784", x + 1, y, 5, .6)
	a.box("ffb34d", x + 2, y + 3, 1, 4)
	a.box("ffdc8e" if i % 3 else "dd4328", x, y + 12, 8, 7)
	a.box("ffdc88", x, y + 9, .7, 6)
	a.box(tint, x + 4, y + 13, 1.5, 5)
	a.box("ffa841", x + 2, 523, 4, .5)


func _lantern(a: Prop, x: int, dark: bool) -> void:
	a.box(INK, x - 1, 393, 2, 24)
	if not dark:
		a.glow(V(x, 447), 114, "ff3b0ba8")
	var rim := "ff3c14" if not dark else "4a1627"
	var mid := "ffbc39" if not dark else "811e2a"
	var ink := "551125" if not dark else "220f23"
	a.g(
		rim,
		mid,
		[
			x - 10,
			415,
			x + 10,
			415,
			x + 18,
			425,
			x + 20,
			438,
			x + 19,
			463,
			x + 11,
			477,
			x - 11,
			477,
			x - 18,
			464,
			x - 20,
			439,
			x - 18,
			425
		],
		0
	)
	if not dark:
		a.glow(V(x, 444), 31, "fff893", 1.48)
		a.glow(V(x + 1, 447), 23, "ffdd7b", 1.75)
	for k in 15:
		var y := 420 + k * 3.6
		var r := minf(19., 20. - pow((k - 7) / 3.4, 2.))
		a.l("7c0c245b", [x - r, y, x, y + 1.36], .73)
		a.l("7c0c245b", [x, y + 1.36, x + r, y], .73)
		if not dark:
			a.l("ffff9e7a", [x - r + 4, y + 1, x + 12, y + 2], .52)
	a.box(INK, x - 12, 412, 24, 6)
	a.box(INK, x - 12, 475, 24, 6)
	a.box("ed562f", x - 10, 412, 16, .8)
	a.box("ef7830", x - 10, 475, 20, .8)
	a.box("ad2237", x - 2, 481, 4, 4)
	a.p("70142d", [x - 2, 485, x + 1, 485, x + 2, 494, x - 6, 493])
	a.l("fa652a", [x - 1, 486, x - 4, 492], .8)
	# The same little lantern guild mark, a round bowl and curls of steam.
	a.p(
		ink,
		[
			x - 12,
			445,
			x + 11,
			445,
			x + 9,
			450,
			x + 4,
			455,
			x + 3,
			458,
			x - 5,
			458,
			x - 5,
			455,
			x - 10,
			451
		]
	)
	a.l(mid, [x - 8, 448, x + 6, 448], .8)
	for j in 3:
		var b := x - 8 + j * 6
		a.p(ink, [b, 443, b - 2, 439, b + 2, 434, b + 1, 430, b + 4, 435, b + 1, 440, b + 2, 443])
	if dark:
		a.p(
			INK,
			[
				x - 11,
				441,
				x - 4,
				441,
				x,
				436,
				x + 1,
				442,
				x + 8,
				445,
				x,
				450,
				x - 6,
				455,
				x - 5,
				448
			]
		)


func _machine(a: Prop, x: int, i: int) -> void:
	var bad := _broken.has(i)
	var strip := "395878" if bad else "deffff"
	var body := "174782" if i == 0 else "6d9ac0"
	var frame := "84d9f4" if i == 0 else "b8f5ff"
	a.g("152143", "080e2a", [x, 468, x + 74, 468, x + 84, 473, x + 84, 648, x + 74, 651, x, 651], 0)
	a.g(body, "0b1644", [x + 2, 468, x + 77, 468, x + 80, 472, x + 80, 645, x, 645, x, 473])
	a.box(frame, x + 3, 468, 73, 1)
	a.box("aceffc8e", x + 1, 471, 1, 109)
	a.box("406cb1", x + 77, 472, 1, 152)
	a.box("0c1a44", x + 4, 474, 72, 98)
	a.g("315073" if bad else "d7ffff", "1f4a76", [x + 6, 476, x + 75, 476, x + 75, 570, x + 6, 570])
	for j in 3:
		var y := 483 + j * 30
		a.box(strip, x + 6, y - 5, 69, 2)
		a.box("173468", x + 6, y + 14, 69, 3)
		a.box("061634", x + 6, y + 17, 69, 5)
		if not bad:
			a.box("66e4f2", x + 6, y + 14, 69, 1)
			a.box("6cb0e4", x + 6, y + 22, 69, 1)
		for k in 8:
			var b := x + 9 + k * 8
			var tint: String = DYE[(i + k * 2 + j * k + j) % DYE.size()]
			var can := j == 2 or k == i
			a.box(tint, b, y + 3 if not can else y + 4, 6, 11 if not can else 10)
			if not can:
				a.box(tint, b + 1, y, 4, 5)
				a.box("101944", b + 1, y, 4, 1)
			else:
				a.box("98a4cd", b, y + 4, 6, 1)
			a.box(strip, b, y + 6, 5, 2)
			a.box("1320427d", b + 4, y + 4, 1, 10)
			a.box("a9edfa", b, y + 4, .55, 7)
			a.box("4493ba" if not bad else "22304d", b, y + 18, 6, 3)
			a.box(strip if not bad or k != 2 else "ff3212", b + 1, y + 18, 3, .8)
	a.p("baedff31", [x + 6, 477, x + 63, 477, x + 6, 531])
	a.p("95d8ff26", [x + 6, 539, x + 73, 477, x + 75, 477, x + 75, 486, x + 6, 550])
	a.box(INK, x + 5, 575, 70, 29)
	a.box(strip, x + 7, 577, 42, 17)
	for j in 4:
		a.l(body, [x + 10 + j * 5, 591, x + 17 + j * 5, 580], 1.8)
	a.box("183567", x + 53, 577, 20, 24)
	a.box("fa4442" if not bad else "3c2353", x + 55, 579, 11, 3)
	a.dot(INK, x + 61, 589, 4)
	a.box("ace8f6", x + 58, 587, 6, 1)
	a.box("5d7fab", x + 55, 596, 9, 3)
	a.box(INK, x + 7, 613, 62, 20)
	a.box("366993", x + 9, 615, 58, 16)
	a.box("0b1234", x + 9, 617, 58, 14)
	a.box("1e3861", x + 11, 625, 53, 4)
	a.box("eab3f9", x + 10, 617, 42, .65)
	for j in 13:
		a.box(INK, x + 6 + j * 5, 637, 3, 5)
	a.box(INK, x + 1, 644, 77, 7)
	if not bad:
		a.glow(V(x + 41, 517), 127, "119fff65", 1.38)
		a.glow(V(x + 41, 496), 56, "73fcff52", 1.38)
		a.glow(V(x + 31, 584), 42, "049cff95", .66)
