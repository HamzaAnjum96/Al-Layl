extends "res://src/ink.gd"
## Local origin is the brass hinge. The footprint at street level determines
## both the cone and the detection test. A broken jar distracts the operator.
@export_range(-1, 1, 2) var side := -1
@export var phase := 0.
@export var deck := 681.
@export_range(0., 5., .05) var diversion_time := 3.8
const POST := 148.
const BEAM_RADIUS := 119.
const BRASS := "e39759"
const GOLD := "ffd883"
const Gantry = preload("res://missions/crossing/gantry.gd")
const DARK := "140f29"

var off := false
var locked := false
var diverted := 0.
var aim := 0.
var _focus := 0.
var _time := 0.
var _spin := 0.
var _cut := -1.
var _fallen := false
var _shell := Vector2.ZERO
var _alert := 0.
var _support := Gantry.new()


func _ready() -> void:
	_support.deck = deck - position.y
	_support.side = side
	_support.show_behind_parent = true
	add_child(_support)


func begin_round() -> void:
	off = false
	locked = false
	diverted = 0.
	_focus = 0.
	_time = 0.
	aim = _scan(0.)
	_spin = 0.
	_cut = -1.
	_shell = Vector2.ZERO
	_alert = 0.
	_fallen = false
	_support.marks.clear()
	_support.queue_redraw()
	queue_redraw()


func _scan(t: float) -> float:
	return 158. * sin(1.24 * t + phase - .8)


func idle(t: float) -> void:
	aim = move_toward(aim, _scan(t), maxf(0., t - _time) * 390.)
	_time = t
	queue_redraw()


func distract(point: Vector2) -> void:
	var dx := point.x - position.x
	if off or absf(dx) > 391.:
		return
	diverted = diversion_time
	_focus = dx
	locked = false


func reach(at: Vector2) -> float:
	if off:
		return 0.
	var v := at - position
	var u := clampf(v.y / (deck - position.y), 0., 1.)
	var radius := lerpf(16., BEAM_RADIUS, u)
	return 1. - smoothstep(.8 * radius, radius, absf(v.x - aim * u))


func tick(dt: float, t: float, subject: Vector2, detected: float) -> void:
	_time = t
	if off and (_cut < 0. or (_fallen and t - _cut > 3.)):
		return
	queue_redraw()
	if off:
		if _cut >= 0. and not _fallen:
			var age := t - _cut
			_shell = V(-side * 58. * age, 689. * age * age)
			_spin = -side * 5.3 * age
			if _shell.y >= deck - position.y - 36.:
				_shell.y = deck - position.y - 36.
				_fallen = true
				get_parent().impact.emit(position + _shell, "lamp")
		return
	diverted = maxf(0., diverted - dt)
	# A caught runner freezes. The operator then keeps the light on him
	# until another event breaks the lock, even if the runner crouches.
	if diverted <= 0. and not locked and reach(subject) > .5:
		locked = true
		get_parent().cue.emit("detected", subject)
	# The briefing can last any length. Ease into the same opening sweep
	# before the courier starts moving, independent of the briefing clock.
	var target := _scan(get_parent().clock)
	if diverted > 0.:
		target = _focus
	elif locked:
		target = (subject.x - position.x) * (deck - position.y) / maxf(1., subject.y - position.y)
	aim = move_toward(aim, target, dt * (1330. if diverted > 0. else 454.))
	_alert = move_toward(_alert, .41 + .59 * detected if locked else 0., dt * 3.7)


func _chain_top() -> float:
	return -128.


func resolve_shot(point: Vector2) -> String:
	var v := point - _shell
	var s := V(point.x * side, point.y)
	if not off and v.length() < 36.:
		get_parent().cue.emit("blackout", position)
		off = true
		locked = false
		queue_redraw()
		return "lamp"
	if _cut < 0. and absf(point.x) < 12. and point.y > _chain_top() and point.y < -34.:
		_cut = _time
		if not off:
			get_parent().cue.emit("blackout", position)
		off = true
		locked = false
		queue_redraw()
		return "rope"
	if v.length() < 50.:
		return "metal"
	if (
		Rect2(-24, -157, POST + 56., 30.).has_point(s)
		or Rect2(120, deck - position.y - 56., 56., 56.).has_point(s)
		or Rect2(POST - 15., -179., 31., deck - position.y + 179.).has_point(s)
		or (
			Geometry2D.get_closest_point_to_segment(s, V(40, -130), V(POST - 11, -21)).distance_to(
				s
			)
			< 10.
		)
	):
		_support.marks.append(point)
		_support.queue_redraw()
		queue_redraw()
		return "wood"
	return ""


func _chain() -> void:
	var loose := _cut >= 0.
	var sway := 0.
	if loose:
		var age := maxf(0., _time - _cut)
		sway = sin(age * 9.) * exp(-age * 2.) * .92 * side
	draw_set_transform(V(0, _chain_top()), sway)
	var end := 57 if loose else 89
	draw_line(Vector2.ZERO, V(0, end), Color(DARK), 8., true)
	for y in range(4, end - 3, 12):
		draw_arc(V(0, y), 6., 0., TAU, 12, Color(DARK), 4., true)
		draw_arc(V(0, y), 6., 2.2, 4.5, 6, Color(GOLD), 1.65, true)
	draw_set_transform(Vector2.ZERO)


func _beam() -> void:
	var length := deck - position.y
	var x := aim
	var w := BEAM_RADIUS
	var pulse := .92 + .055 * sin(8. * _time + phase) + .024 * cos(18.2 * _time)
	var color := Color("fff28d").lerp(Color("ff401f"), _alert)
	var bright := Color("fffbd2").lerp(Color("ff7042"), _alert)
	g(
		Color(color, .53),
		Color(color, .29 * pulse),
		[-29., 0., 29., 0., x + w, length, x - w, length]
	)
	g(
		Color(bright, .48),
		Color(bright, .076),
		[-23., 0., -12., 0., x - w * .49, length, x - w * .93, length]
	)
	g(
		Color(bright, .37),
		Color(color, .05),
		[2., 0., 13., 0., x + w * .74, length, x + .24 * w, length]
	)
	g(Color(bright, .35), Color(bright, .54), [21., 0., 28., 0., x + w, length, x + w - 9., length])
	glow(V(x, length + 7.), w * 1.76, Color(color, .85 * pulse), .239)
	glow(V(x, length + 11.), w * 1.17, Color(bright, .91 * pulse), .119)
	# Dust is stationary in world space. The search cone reveals a slice.
	for i in 72:
		var k := float(i) * 5.37 + phase
		var px := fposmod(657. * sin(k) + 12. * _time, 612.) - 306.
		var py := fposmod(463. * sin(k * 1.31) - _time * 11., length)
		var u := py / length
		var visibility := 1. - smoothstep(.72, 1., absf(px - x * u) / lerpf(22., w, u))
		if visibility > .05:
			dot(
				Color(bright, visibility * (.62 + .27 * cos(_time * 4.57 + k))),
				px,
				py,
				1.5 + .92 * sin(k)
			)


func _lamp() -> void:
	var tilt := -atan2(aim, deck - position.y)
	draw_set_transform(_shell, tilt * .42 + _spin)
	p(DARK, [-16, -34, -12, -48, 12, -48, 16, -34])
	box(BRASS, -17, -42, 34, 3)
	dot(DARK, 0., 0., 46.)
	draw_arc(Vector2.ZERO, 43., PI * .71, TAU * .928, 40, Color(BRASS), 3., true)
	for x in [-1, 1]:
		box("562737", x * 46 - 5, -17, 10, 34)
		box(BRASS, x * 46 - 5, -16, 10, 3)
		dot("ffdb83", x * 46, 0, 3.)
	for i in 10:
		var a := Vector2.from_angle(TAU * i / 10.) * 39.
		dot("b66c48", a.x, a.y, 1.7)
	dot("673040", 0., 0., 35.)
	dot("b15d40", 0., 0., 31.5)
	dot(DARK, 0., 0., 28.)
	if off:
		p("4e2846", [-21, -14, -10, -22, -2, -25, -5, -14, -16, -7, -14, 12, -23, 8])
		p("833a43", [8, 5, 17, 1, 24, -8, 20, 11, 11, 19, -4, 23])
		l("b95948", [-24, -8, -10, 1, -3, -5, 12, 5, 26, 6], 1.7)
		l("dd8a55", [-4, -5, 3, -12, 0, -25], 1.5)
	else:
		var amber := Color("ffb928").lerp(Color("ff2716"), _alert)
		glow(Vector2.ZERO, 134., Color(amber, .55))
		glow(Vector2.ZERO, 71., Color(amber, .91))
		dot(amber, 0., 0., 28.)
		dot("fff2a8", 0., 0., 22.)
		var pupil := V(aim * .028, 6.)
		dot("fffceb", pupil.x, pupil.y, 15.)
		draw_arc(Vector2.ZERO, 32., 3.3, 5.4, 20, Color("fff1a5"), 2., true)
		p(Color("fff8b682"), [-86, -2, -12, -4, 96, 0, 4, 3, -10, 6])
		glow(pupil, 45., "fffccb96")
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if _cut >= 0.:
		var contact := smoothstep(0., 1., _shell.y / (deck - position.y - 36.))
		glow(
			V(_shell.x, deck - position.y),
			91. - 27. * contact,
			Color(.12, .043, .14, .68 * contact),
			.25
		)
	_chain()
	if not off:
		_beam()
	_lamp()
