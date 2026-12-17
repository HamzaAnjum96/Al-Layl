extends "res://src/ink.gd"
## Power trunks and hotel line on the east fire stair. Rebuild the ironwork
## only after a shot. Gone-dark lamps stay electrically isolated per floor.
const BOX := Vector2(1074, 181.4)
const BELL := Vector2(1074, 705)
const LINE := 6
const AMBER := Color("ffd483")
const JADE := Color("7fefee")
const TYPE = preload("res://art/Text.ttf")
var mask := (1 << LINE) - 1
var connected := true
var _age := 4.
var _last := Vector2.ZERO
var scars: Array[Vector2] = []


func reset() -> void:
	mask = (1 << LINE) - 1
	connected = true
	_age = 4.
	scars.clear()
	queue_redraw()


func present(_t: float, dt: float) -> void:
	if _age < .48:
		queue_redraw()
	_age += dt


func box_at(row: int) -> Vector2:
	return BOX + Vector2(0, 85 * row)


func lookup(point: Vector2) -> int:
	for i in LINE:
		var d := point - box_at(i)
		if absf(d.x) < 19. and absf(d.y) < 21.:
			return i
	if absf(point.x - BELL.x) < 23. and absf(point.y - BELL.y) < 21.:
		return LINE
	return -1


func strike(point: Vector2) -> String:
	var id := lookup(point)
	if id < 0:
		if Rect2(1044, 150, 60, 585).has_point(point):
			scars.append(point)
			queue_redraw()
			return "metal"
		return ""
	_last = point
	_age = 0.
	queue_redraw()
	if id == LINE and connected:
		connected = false
		return "phone"
	if id < LINE and mask & (1 << id):
		mask &= ~(1 << id)
		return "fuse"
	return "metal"


func _draw() -> void:
	box("060918", 1044, 144, 6, 616)
	box("152143", 1046, 144, 1.3, 616)
	for x in [1057, 1066, 1081]:
		l("070816", [x, 710, x, 147, 1042, 134], 2.5)
		l("555573", [x + 1, 710, x + 1, 147, 1042, 134], .52)
	for i in LINE:
		var at := box_at(i)
		var y := at.y + 31
		if i < LINE:
			var run := 47. if i % 2 == 0 else -47.
			var left := 1050. if run > 0 else 1097.
			l("050615", [left, y, left + run, y + 85], 10.)
			l("4e536a", [left + 3., y, left + run + 3., y + 85], .8)
			for j in 10:
				box("070b1b", left - 7. + (j + .5) * run * .1, y + j * 8.5, 14., 2.7)
				box("59638b", left - 7. + (j + .5) * run * .1, y + j * 8.5, 14., .55)
		l("050919", [1047, y - 16, 1103, y - 16, 1103, y + 1], 2.)
		l("68617a", [1047, y - 17, 1103, y - 17, 1103, y], .65)
		for j in 6:
			box("050919", 1052. + 9 * j, y - 16, 1.45, 16)
		box("080817", 1044, y, 62, 4)
		box("70779c", 1046, y - .6, 60, .84)
		l("080817", [1044, y + 17, 1089, y + 4], 2.)
		var on: bool = bool(mask & (1 << i))
		_unit(at, on, false)
		box("070c1b", 1044, at.y - 7, 12, 15)
		draw_string(
			TYPE,
			at + V(-29, 5),
			str(7 - i),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			12,
			AMBER if on else Color("555978")
		)
	_unit(BELL, connected, true)
	for pt in scars:
		dot("080715", pt.x, pt.y, 2.)
	if _age < .48:
		var u := _age / .48
		for i in 12:
			var dir := Vector2.from_angle(i * 2.4)
			var head := _last + dir * (u * float(16 + i * 2)) + V(0, u * u * 27.)
			draw_line(head - dir * 4., head, Color(1., .63, .2, 1. - u), 1.2, true)


func _unit(at: Vector2, on: bool, phone: bool) -> void:
	var tint := JADE if phone else AMBER
	var col := tint if on else Color("515875")
	draw_set_transform(at, 0., Vector2.ONE * (.92 if phone else .76))
	if on:
		glow(Vector2.ZERO, 63., Color(tint, .42))
	p("050719", [-24, -22, -15, -27, 15, -27, 24, -21, 24, 24, -24, 24])
	g("66505a", "161623", [-22, -21, 22, -21, 22, 21, -22, 21])
	box("09091a", -19, -19, 38, 37)
	l(Color(col, .65), [-17, 16, -17, -15, 17, -15, 17, 16, -17, 16], 1.)
	l("9798ad", [-23, -22, 23, -22], 1.25)
	for dx in [-20.8, 20.8]:
		for dy in [-18., 18.]:
			dot("959499", dx, dy, 1.)
	if phone:
		draw_arc(V(0, 5), 6.5, 0., TAU, 25, col, 2.8, true)
		l(col, [-14, -3, -11, -8, -4, -10, 4, -10, 11, -8, 14, -3], 4.)
		for i in [-1, 1]:
			box(col, 11 * i - 4, -5, 8, 6)
	elif on:
		p("fff3bd", [-2, -13, 9, -13, 1, -2, 10, -2, -7, 14, -2, 3, -10, 3])
	else:
		p("171526", [-15, -16, 10, -11, 14, 6, 2, 14, -10, 5])
		l(col, [-11, -14, 4, -7, -1, 1, 7, 9], 1.2)
	if on:
		glow(Vector2.ZERO, 24., Color(tint, .47))
		box(tint, -10, 19, 20, 1.5)
		glass_glint(V(0, 20), 27., Color(tint, .68))
	draw_set_transform(Vector2.ZERO)
