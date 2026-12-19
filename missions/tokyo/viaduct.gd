extends Node2D
## The elevated line runs behind the courier and in front of the bay.
## Headlight, station pavement glints and the scope all use this one timetable.
const CITY = preload("res://missions/tokyo/viaduct_city.gd")
const COACH = preload("res://missions/tokyo/viaduct_coach.gd")
const ALLEY = preload("res://missions/tokyo/viaduct_alley.gd")
const PERIOD := 14.
const STEP := 452.
const SPEED := 273.
var train_x := 0.
var direction := 1.
var coaches: Array[Node2D] = []
var front := Rail.new()
var _bay := CITY.new()
var _shops := ALLEY.new()
var _steel := Trestle.new()
var _trip := -1


func _ready() -> void:
	for part in [_bay, _shops, _steel]:
		add_child(part)
	for i in 3:
		var coach := COACH.new()
		add_child(coach)
		coach.serial = i
		coaches.append(coach)
	present(0., Vector2.ZERO, false)


func reset() -> void:
	_trip = -1
	_shops.reset()
	front.holes.clear()
	front.queue_redraw()
	present(0., Vector2.ZERO, false)


func present(t: float, drift: Vector2, reduced: bool) -> void:
	_bay.present(t, drift, reduced)
	var trip := floori(t / PERIOD)
	var age := t - trip * PERIOD
	direction = -1. if trip % 2 else 1.
	if trip != _trip:
		_trip = trip
		for coach in coaches:
			coach.reset()
	var nose := -67. + age * SPEED if direction > 0 else 588. - age * SPEED
	train_x = nose - direction * 223.
	for j in coaches.size():
		coaches[j].move(train_x - j * direction * STEP, direction, t)
	_shops.present(t, train_x + direction * 205., reduced)


func strike(at: Vector2) -> String:
	if at.x > 566.:
		return ""
	if (
		(at.y >= 492. and at.y <= 510.)
		or absf(at.y - 455.) < 3.
		or absf(at.y - 471.) < 2.
		or (at.y > 455. and at.y < 492. and absf(fposmod(at.x + 12., 26.) - 13.) < 2.2)
	):
		front.holes.append(at)
		front.queue_redraw()
		return "metal"
	for coach in coaches:
		var kind: String = coach.strike(at)
		if not kind.is_empty():
			return kind
	if at.y > 510.:
		return _shops.strike(at)
	if (at.y >= 357. and at.y < 375.) or (at.y > 352. and absf(at.x - 411) < 5.):
		return "metal"
	return ""


class Trestle:
	extends "res://src/batch/plane.gd"
	const STEEL := "101b3e"

	func _paint_plane() -> void:
		# Insulators and a long span of overhead wires high above the bay.
		for j in 6:
			var line := PackedVector2Array()
			for i in 41:
				var u := i / 40.
				line.append(
					V(
						-391. + u * 1338.,
						96. + j * 13. - u * (255. + j * 16.) + (270. + j * 20.) * u * (1. - u)
					)
				)
			stroke(line, Color("050d28dc"), 2.92 if j == 0 or j == 5 else 1.35)
		for i in [-253, 55, 411]:
			box(STEEL, i - 4, 350, 8, 144)
			box("5271aa", i + 3, 351, 1.2, 130)
			box("233760", i - 9, 362, 19, 5)
			l(STEEL, [i, 392, i + 26, 371], 3.2)
			l(STEEL, [i, 392, i - 26, 371], 3.2)
			for k in 3:
				box("395588", i - 6, 350 + k * 3, 12, 1.8)
		for i in 38:
			var a := -375 + i * 25
			l(STEEL, [a, 359, a + 13, 372], 1.4)
			l(STEEL, [a + 13, 372, a + 25, 359], 1.4)
		box(STEEL, -380, 358, 940, 3.4)
		box(STEEL, -380, 371, 940, 3)
		box("51689b", -380, 357, 940, 1.3)
		for a in [-244, 65, 423]:
			l(STEEL, [a, 363, a, 386], 2.5)
			for j in 4:
				box("1c284b", a - 4, 376 + j * 3, 8, 1.75)
			for k in 2:
				var path := PackedVector2Array()
				for i in 30:
					var u := i / 29.
					path.append(V(a + u * 360, 386 + k * 6 + (19. - k * 17.) * u * (1. - u)))
				stroke(path, Color(STEEL), 1.)
		box("101738", -377, 481, 943, 12)
		box("586f9a", -377, 480, 943, 1.2)


class Rail:
	extends "res://src/batch/plane.gd"
	var holes := PackedVector2Array()

	func _paint_plane() -> void:
		box("10152b", -385, 455, 951, 3.)
		box("596293", -385, 454, 951, 1.)
		box("161830", -385, 470, 951, 2.)
		for x in range(-389, 566, 26):
			var heavy: bool = (x - 1) % 78 == 0
			box("10132c", x - 1.3, 455, 3.6 if heavy else 2.2, 39)
			box("3c4567", x - 1.4, 456, .68, 33)
			if heavy:
				box("12172e", x - 3.4, 451, 7, 5)
				box("909abb", x - 3.4, 451, 7, 1.)
				box("0b1024", x - 4, 483, 9, 10)
		g("364266", "10122d", [-380, 492, 570, 492, 570, 511, -380, 511])
		box("687aa4", -380, 491, 950, 1.36)
		box("0a0e24", -380, 496, 950, 1.85)
		box("080d21", -380, 508, 950, 3)
		for i in range(-389, 568, 78):
			box("111529", i - 2, 494, 5, 16)
			box("404563", i - 3, 497, 1, 11)
			for j in 4:
				box("64627d", i + 4 + j * 21, 500, 1.86, 1.44)
		for v in holes:
			star("9b7973", v.x, v.y, 3.6)
			dot("09091c", v.x, v.y, 2.2)
