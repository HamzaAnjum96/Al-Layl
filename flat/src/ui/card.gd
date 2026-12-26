extends "res://src/ui/drawing.gd"
## The screens before, between and after rounds. The scope's own circle holds
## the picture on the right, and the words stand in the dark beside it.
const LEFT := 96.
const EYE := Vector2(1136., 450.)
const EYE_R := 392.
const WIDE := 540.
const DUSK := Color("#aab6ee")

var game
var kind := &"title"
var show := 0.
var age := 0.
var rings := 0.             # how much of the gilt frame round the picture shows
var eye := EYE              # on the canvas
var eye_r := EYE_R
var _fit := 1.
var _y := 0.
var _spots := {}
var _columns := {}
var _found := {}
var _new := ""
var _rule


func fit(canvas: Vector2, safe: Rect2) -> void:
	_fit = minf(1., minf(safe.size.x / 1600., safe.size.y / 900.))
	scale = Vector2.ONE * _fit
	# The pair stays in the middle of the screen, clear of any cutout.
	position = safe.position + (safe.size - Vector2(1600., 900.) * _fit) * .5
	position.x = maxf(position.x, safe.position.x)


## Where the picture's circle sits, in canvas units.
func eye_at() -> Vector2:
	return transform * EYE


func eye_radius() -> float:
	return EYE_R * _fit


func open(kind_: StringName, found: Dictionary, rule = null, new := "") -> void:
	kind = kind_
	age = 0.
	_found = found
	_rule = rule
	_new = new
	queue_redraw()


func primary() -> String:
	return {&"title": "start", &"pause": "pause", &"result": "again"}[kind]


func button_at(at: Vector2) -> String:
	if show < .5 or age < .25:
		return ""
	var q := transform.affine_inverse() * at
	for id in _spots:
		if _spots[id].has_point(q):
			return id
	return ""


func advance(dt: float) -> void:
	age += dt
	visible = show > .002 or rings > .002
	if visible:
		queue_redraw()


## Each line arrives a beat after the one above it.
func _come(n: float) -> float:
	return ease_out((age - .12 - n * .07) / .42) * smoothstep(0., .5, show)


func _line(text: String, y: float, size: float, tint: Color, n: float, gap := 0) -> void:
	var u := _come(n)
	write(text, Vector2(LEFT, y + 22. * (1. - u)), size, Color(tint, tint.a * u), gap)


func _words(text: String, y: float, size: float, tint: Color, n: float, room := WIDE, gap := 0) -> float:
	var u := _come(n)
	var font := spaced(gap)
	room = _even(font, text, room, int(size))
	draw_multiline_string(font, Vector2(LEFT, y + 22. * (1. - u)), text, HORIZONTAL_ALIGNMENT_LEFT, room, int(size), -1, Color(tint, tint.a * u))
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room, int(size)).y


## The narrowest column that takes no more lines, so no word is left alone.
func _even(font: Font, text: String, room: float, size: int) -> float:
	var key := "%s %d %d" % [text, room, size]
	if not _columns.has(key):
		var tall := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room, size).y
		var a := 0.
		for word in text.split(" "):
			a = maxf(a, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1., size).x + 2.)
		var b := room
		while b - a > 2.:
			var m := (a + b) * .5
			if font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, m, size).y > tall + 1.:
				a = m
			else:
				b = m
		_columns[key] = b + 1.
	return _columns[key]


func _draw() -> void:
	_frame()
	_spots.clear()
	if show <= .002:
		return
	match kind:
		&"title": _title()
		&"pause": _pause()
		&"result": _result()


## Gilt rings round the picture, the dial's big sister.
func _frame() -> void:
	if rings <= 0.:
		return
	draw_set_transform_matrix(transform.affine_inverse())
	ring(eye, eye_r + 5. * _fit, Color(GOLD, rings), 4.6 * _fit)
	ring(eye, eye_r + 17. * _fit, Color(GOLD, .75 * rings), 1.8 * _fit)
	for i in 4:
		var d := Vector2.UP.rotated(i * PI * .5)
		fill(diamond(eye + d * (eye_r + 17. * _fit), 9. * _fit), Color(NIGHT, rings))
		fill(diamond(eye + d * (eye_r + 17. * _fit), 6. * _fit), Color(GOLD, rings))
	draw_set_transform(Vector2.ZERO)


func _button(id: String, text: String, y: float, n: float) -> void:
	var u := _come(n)
	var held: bool = game.held == id
	var over: bool = game.hover == id
	var r := Rect2(LEFT, y + 22. * (1. - u) + (2. if held else 0.), wide(text, 38.) + 128., 76.)
	var shape := octagon(r, 21.)
	fill(shape, Color(GOLD if held or over else WELL, u))
	outline(shape, Color(GOLD, u), 3.)
	outline(octagon(r.grow(-6.), 18.), Color(NIGHT if held or over else GOLD, .30 * u), 1.2)
	var ink := NIGHT if held or over else CREAM
	emblem(r.position + Vector2(44., 38.), 18., Color(NIGHT if held or over else GOLD, u), age * .5)
	write(text, r.position + Vector2(82., 51.), 38., Color(ink, u))
	_spots[id] = r.grow(12.)


func _switch(id: String, text: String, on: bool, x: float, y: float, n: float) -> float:
	var u := _come(n)
	var over: bool = game.held == id or game.hover == id
	var at := Vector2(x, y + 22. * (1. - u))
	var tint := Color(CREAM if over else DUSK, u)
	if on:
		fill(diamond(at + Vector2(8., -8.), 7.5), Color(GOLD, u))
	else:
		outline(diamond(at + Vector2(8., -8.), 7.), Color(DUSK, .8 * u), 1.8)
	write(text, at + Vector2(26., 0.), 25., tint)
	var w := 26. + wide(text, 25.)
	_spots[id] = Rect2(x - 16., y - 44., w + 32., 68.)
	return x + w + 40.


func _switches(y: float, n: float) -> void:
	var x := _switch("sound", "Sound", not game.muted, LEFT, y, n)
	if game.haptics.available:
		x = _switch("buzz", "Vibration", game.haptics.enabled, x, y, n + .5)
	_switch("calm", "Flashes", not game.calm, x, y, n + 1.)


func _ways(y: float, n: float) -> void:
	var u := _come(n)
	var i := 0
	for rule in game.contract.endings:
		if not rule.success:
			continue
		var at := Vector2(LEFT + 20. + 50. * i, y)
		var got := _found.has(rule.id)
		var late := 1.
		if rule.id == _new:
			late = spring((age - .75) / .5) if age > .75 else 0.
		emblem(at, 19., Color(GOLD, u * (1. if got else .42)), (1. - late) * 2.4, (late if got else 0.) * u)
		i += 1


func _title() -> void:
	var u := _come(0.)
	draw_string(KUFI, Vector2(LEFT - 8., 316. + 30. * (1. - u)), "الليل", HORIZONTAL_ALIGNMENT_LEFT, -1., 250, Color(RED, u))
	_line("Al Layl", 470., 104., CREAM, 1.)
	_line(game.contract.title, 524., 34., GOLD, 2., 1)
	_words(game.contract.brief, 580., 25., DUSK, 3., 500.)
	_button("start", "Begin", 690., 4.)
	_switches(836., 5.)


func _pause() -> void:
	_line("Paused", 330., 92., CREAM, 0.)
	_words(game.contract.brief, 392., 25., DUSK, 1., 500.)
	_button("pause", "Resume", 520., 2.)
	_switch("again", "Start again", false, LEFT, 668., 3.)
	_switch("title", "Leave", false, LEFT + 210., 668., 3.5)
	_switches(836., 4.)


func _result() -> void:
	var good: bool = _rule.success
	_ways(238., 0.)
	var tall := _words(_rule.title, 342., 70., CREAM if good else Color("#ffc1a8"), 1., 560.)
	var y := 342. + tall - 32.
	y += _words(_rule.description, y, 27., DUSK, 2., 480.)
	_button("again", "Again" if good else "Try again", maxf(560., y + 26.), 3.)
	_switch("title", "Leave", false, LEFT, maxf(560., y + 26.) + 150., 4.)
