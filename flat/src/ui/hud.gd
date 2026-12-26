extends "res://src/ui/drawing.gd"
## What stays on the glass during a round: the plaque with the job on it, the
## rounds left, the lens, the trigger and the pause.
const PLAQUE := Vector2(25., 27.)
const PAUSE := Vector2(1550., 50.)
const DIAL := Vector2(1520., 824.)
const LENS := Rect2(16., 786., 168., 104.)
const ROUNDS := Vector2(37., 818.)
const TEXT := 31.

var game
var show := 0.              # 0 is off the glass, 1 in place
var _safe := Rect2(0., 0., 1600., 900.)
var _fit := 1.
var _right := 0.
var _low := 0.
var _text := ""
var _old := ""
var _swap := 1.
var _spent := PackedFloat32Array([9., 9., 9., 9., 9., 9., 9., 9.])   # seconds since each round went
var _left := 3
var _stop := 1
var _turn := 1.             # seconds since the lens last changed
var _nudge := 0.
var _dry := 9.


## Safe area in canvas units. Everything keeps its distance from the nearest
## corner of it.
func fit(safe: Rect2) -> void:
	_safe = safe
	_fit = minf(1., minf(safe.size.x / 1600., safe.size.y / 900.))
	position = safe.position
	scale = Vector2.ONE * _fit
	_right = safe.size.x / _fit - 1600.
	_low = safe.size.y / _fit - 900.


func reset(text: String, rounds: int) -> void:
	_text = text
	_old = ""
	_swap = 1.
	_left = rounds
	_stop = 1
	_turn = 9.
	_nudge = 0.
	_dry = 9.
	for i in _spent.size():
		_spent[i] = 9.


func say(text: String) -> void:
	if text == _text:
		return
	_old = _text
	_text = text
	_swap = 0.


func spend(left: int) -> void:
	_left = left
	if left < _spent.size():
		_spent[left] = 0.


## The trigger was pulled on nothing.
func dry() -> void:
	_dry = 0.


func lens(stop: int) -> void:
	_stop = stop
	_turn = 0.
	_nudge = -1.


## A quiet reminder of the lens for whoever hasn't touched it.
func remind(dt: float) -> void:
	if _nudge >= 0.:
		_nudge += dt


func advance(dt: float) -> void:
	_swap = minf(1., _swap + dt / .42)
	_turn += dt
	_dry += dt
	for i in _spent.size():
		_spent[i] += dt
	visible = show > .002
	if visible:
		queue_redraw()


func button_at(at: Vector2) -> String:
	var q := transform.affine_inverse() * at
	if q.distance_to(PAUSE + Vector2(_right, 0.)) < 58.:
		return "pause"
	if q.distance_to(DIAL + Vector2(_right, _low)) < 84.:
		return "fire"
	if Rect2(LENS.position + Vector2(0., _low), LENS.size).grow(8.).has_point(q):
		return "zoom"
	return "aim"


func _draw() -> void:
	var away := 1. - ease_out(show)
	modulate.a = smoothstep(0., .6, show)
	_plaque(Vector2(-90. * away, -16. * away))
	_pause(Vector2(_right + 70. * away, -8. * away))
	_rounds(Vector2(-80. * away, _low + 14. * away))
	_lens(Vector2(-80. * away, _low + 14. * away))
	_dial(Vector2(_right + 90. * away, _low + 20. * away))


func _plaque(by: Vector2) -> void:
	var go := smoothstep(0., .8, _swap)
	var width := lerpf(wide(_old, TEXT) if _old else wide(_text, TEXT), wide(_text, TEXT), go)
	var r := Rect2(PLAQUE + by, Vector2(width + 88., 56.))
	fill(octagon(r, 16.), Color(NIGHT, .94))
	outline(octagon(r, 16.), GOLD, 2.6)
	outline(octagon(r.grow(-4.5), 13.6), Color(GOLD, .22), 1.)
	var turn := PI * .5 * spring(_swap)
	emblem(r.position + Vector2(33., 28.), 17., GOLD, turn)
	var base := r.position + Vector2(70., 38.5)
	if _swap < 1. and _old:
		write(_old, base + Vector2(0., -13. * go), TEXT, Color(CREAM, 1. - smoothstep(0., .45, _swap)))
	write(_text, base + Vector2(0., 14. * (1. - ease_out(_swap)) if _old else 0.), TEXT, Color(CREAM, smoothstep(.25, .8, _swap) if _old else 1.))


func _pause(by: Vector2) -> void:
	var at := PAUSE + by
	var on: bool = game.held == "pause" or game.hover == "pause"
	disc(at, 26.5, Color(WELL if on else NIGHT, .92))
	ring(at, 26.5, GOLD, 3.)
	for x in [-6.6, 6.6]:
		draw_rect(Rect2(at + Vector2(x - 3.3, -12.), Vector2(6.6, 24.)), CREAM)


## One cartridge: a pointed bullet over its case.
func _round(at: Vector2, tint: Color, case_only := false, turn := 0.) -> void:
	draw_set_transform(at + Vector2(8.5, 30.), turn)
	var lit := tint.lightened(.35)
	if not case_only:
		fill(PackedVector2Array([
			Vector2(-5.6, -8.4), Vector2(-5.2, -13.), Vector2(-3.8, -19.5), Vector2(-1.7, -26.), Vector2(0., -30.),
			Vector2(1.7, -26.), Vector2(3.8, -19.5), Vector2(5.2, -13.), Vector2(5.6, -8.4)
		]), lit)
	fill(PackedVector2Array([
		Vector2(-5.8, -5.4), Vector2(5.8, -5.4), Vector2(6.8, -1.5), Vector2(6.8, 18.), Vector2(-6.8, 18.), Vector2(-6.8, -1.5)
	]), tint)
	draw_rect(Rect2(-6.8, -1.5, 3.4, 19.5), Color(lit, .8))
	draw_rect(Rect2(-8.1, 19.2, 16.2, 2.7), lit)
	draw_set_transform(Vector2.ZERO)


func _rounds(by: Vector2) -> void:
	var most: int = game.contract.rounds
	for i in most:
		var at := ROUNDS + by + Vector2(19.5 * i, 0.)
		if i < _left:
			_round(at, Color("#efc68e"))
			continue
		# Spent: the case jumps out and only its outline stays.
		var age := _spent[i]
		var frame_ := Color(GOLD, .30 * smoothstep(.1, .5, age))
		draw_rect(Rect2(at + Vector2(1.7, 24.5), Vector2(13.6, 23.)), frame_, false, 1.3, true)
		if age < .62:
			var fly := at + Vector2(26. * age + 60. * age * age, -190. * age + 560. * age * age)
			_round(fly, Color(Color("#efc68e"), 1. - smoothstep(.40, .62, age)), true, age * 9.)


func _lens(by: Vector2) -> void:
	var at := Vector2(111., 866.) + by
	var on: bool = game.held == "zoom" or game.hover == "zoom"
	var pop := 1. + .16 * exp(-_turn * 9.) * cos(_turn * 22.)
	var tint := Color.WHITE if on else CREAM
	draw_set_transform(at + Vector2(19., -12.), 0., Vector2.ONE * pop)
	write("%d×" % _stop, Vector2(-20., 12.), 40., tint, 1)
	draw_set_transform(Vector2.ZERO)
	# Three stops, the lit one in use.
	for i in 3:
		var spot := at + Vector2(6. + 14.5 * i, 14.)
		var stop: int = game.STOPS[i]
		if stop == _stop:
			fill(diamond(spot, 4.6), GOLD)
		else:
			outline(diamond(spot, 4.2), Color(GOLD, .55), 1.3)
	if _nudge > 3.4:
		var u := fmod(_nudge - 3.4, 2.4) / 1.3
		if u < 1.:
			ring(at + Vector2(20., -8.), 24. + 18. * ease_out(u), Color(GOLD, .75 * (1. - u)), 2.)


func _dial(by: Vector2) -> void:
	var at := DIAL + by
	var on: bool = game.held == "fire"
	var cycle := clampf(1. - game.session.cooldown / game.contract.recovery, 0., 1.) if game.session else 1.
	var empty: bool = game.session and game.session.rounds <= 0
	disc(at, 53., Color(WELL.lightened(.12) if on else WELL, .93))
	ring(at, 54., GOLD, 4.)
	# The inner ring closes again as the bolt goes home.
	var inner := 45.5 - 3. * float(on)
	if cycle < 1.:
		ring(at, inner, Color(GOLD, .28), 1.8)
		ring(at, inner, GOLD, 2.6, -PI * .5, -PI * .5 + TAU * cycle)
	else:
		ring(at, inner, GOLD, 1.8)
	var shake := sin(_dry * 60.) * 4. * exp(-_dry * 11.)
	var kick := exp(-cycle * 5.) * (1. - cycle) if cycle < 1. else 0.
	var turn := PI * .5 * spring(cycle) if cycle < 1. else 0.
	var tint := Color(GOLD, .35) if empty else CREAM
	for i in 4:
		var d := Vector2.UP.rotated(i * PI * .5 + turn)
		draw_line(at + Vector2(shake, 0.) + d * (8. + 9. * kick), at + Vector2(shake, 0.) + d * (25. + 6. * kick), tint, 2.8, true)
