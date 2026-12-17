extends "res://src/ink.gd"
## Rooftop feeds down the east fire stair. Each numbered breaker follows
## its own landing and the hotel switchboard has a separate bell line.
const BOX := Vector2(1247, 241)
const BELL := Vector2(1247, 709)
const AMBER := Color("ffc358")
const JADE := Color("60ffdb")
const TYPE = preload("res://art/Text.ttf")
var mask := 15
var connected := true
var _clock := 0.
var _age := 4.
var _last := Vector2.ZERO
var scars: Array[Vector2] = []


func reset() -> void:
	connected = true
	mask = 15
	_age = 4.
	scars.clear()
	queue_redraw()


func present(t: float, dt: float) -> void:
	_clock = t
	_age += dt
	queue_redraw()


func box_at(row: int) -> Vector2:
	return BOX + V(0, 119 * row)


func lookup(point: Vector2) -> int:
	for i in 4:
		var d := point - box_at(i)
		if absf(d.x) < 25. and absf(d.y) < 28.:
			return i
	if absf(point.x - BELL.x) <= 29. and absf(point.y - BELL.y) <= 24.:
		return 4
	return -1


func strike(point: Vector2) -> String:
	var id := lookup(point)
	if id < 0:
		if point.x >= 1208 and point.x < 1286 and point.y > 167. and point.y < 757.:
			scars.append(point)
			return "metal"
		return ""
	_last = point
	_age = 0.
	if id == 4 and connected:
		connected = false
		return "phone"
	if id < 4 and (mask & (1 << id)) != 0:
		mask &= ~(1 << id)
		return "fuse"
	return "metal"


func _draw() -> void:
	# Open tread landings, with the risers visible against distant blue.
	p("0b0c23", [1206, 176, 1223, 168, 1223, 748, 1206, 753])
	for i in 4:
		var at := box_at(i)
		var y := at.y + 47.
		if i < 3:
			p("07091e", [1217, y, 1234, y, 1286, y + 119, 1268, y + 119])
			l("3c477d", [1219, y, 1271, y + 119], 2.)
			for j in 11:
				var a := j * 10.
				box("06071c", 1217 + a * .43, y + a + 9., 27, 4)
				box("495787", 1217 + a * .43, y + a + 9., 26, 1)
		for x in [1217., 1282.]:
			l("0a0a22", [x, y - 74, x, y + 4], 4)
			l("676eaa", [x + 1, y - 74, x + 1, y], .8)
		for offset in [0., 12.]:
			l("0b091c", [1204, y - offset, 1290, y - offset], 3.8)
			l("475281", [1205, y - offset - 2, 1290, y - offset - 2], .7)
		p("0b0a25", [1207, y, 1289, y, 1286, y + 8, 1207, y + 12])
		l("545782", [1208, y, 1288, y], 1.4)
	for x in [1233., 1244., 1259.]:
		l("08091f", [x, 703, x, 168, 1213, 152], 4.)
		l("63587c", [x + 1, 703, x + 1, 168, 1213, 152], .8)
	for i in 4:
		var on: bool = (mask & (1 << i)) != 0
		var at := box_at(i)
		_unit(at, on, false)
		var col := AMBER if on else Color("695576")
		draw_set_transform(at)
		if on:
			p("fff2b7", [-2, -15, 9, -15, 1, -2, 10, -2, -7, 15, -2, 3, -10, 3])
			glow(Vector2.ZERO, 21., Color(AMBER, .44))
		else:
			p("1d142a", [-15, -16, 10, -11, 14, 6, 2, 14, -10, 5])
			l(col, [-11, -14, 4, -7, -1, 1, 7, 9], 1.2)
		draw_set_transform(Vector2.ZERO)
		draw_string(TYPE, at + V(-36, 6), str(5 - i), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col)
	_unit(BELL, connected, true)
	draw_set_transform(BELL)
	var col := Color("b4fff3") if connected else Color("536984")
	# Receiver and dial.
	draw_arc(V(0, 5), 7., 0., TAU, 25, col, 2.8, true)
	l(col, [-15, -3, -12, -8, -4, -10, 4, -10, 12, -8, 15, -3], 4.)
	for i in [-1, 1]:
		draw_rect(Rect2(12 * i - 4, -5, 8, 6), col)
	draw_set_transform(Vector2.ZERO)
	for at in scars:
		draw_circle(at, 3., Color("070618"))
	if _age < .48:
		var u := _age / .48
		for i in 15:
			var dir := Vector2.from_angle(i * 2.4)
			var head := _last + dir * (u * float(21 + i * 2)) + V(0, u * u * 34.)
			draw_line(head - dir * 6., head, Color(1., .63, .2, 1. - u), 1.6, true)


func _unit(at: Vector2, on: bool, phone: bool) -> void:
	var tint := JADE if phone else AMBER
	var pulse := .76 + .18 * sin(_clock * 3. + at.y)
	draw_set_transform(at)
	if on:
		glow(Vector2.ZERO, 65., Color(tint, pulse * .59))
	p("08061b", [-24, -24, 16, -26, 24, -21, 24, 22, -24, 25])
	g("585373", "100e2b", [-21, -24, 20, -24, 20, 19, -21, 19])
	box("130b20", -18, -20, 36, 38)
	l(tint if on else Color("6a5f74"), [-18, 18, -18, -20, 18, -20, 18, 18, -18, 18], 1.6)
	if on:
		box(tint, -13, 20, 26, 2)
		glass_glint(V(0, 21), 37., Color(tint, pulse * .73))
	draw_set_transform(Vector2.ZERO)
