extends "res://src/ink.gd"
## Local origin is the brass hinge. The footprint at street level determines
## both the cone and the detection test. A broken jar distracts the operator.
@export_range(-1, 1, 2) var side := -1
@export var phase := 0.
@export var deck := 681.
@export_range(0., 5., .05) var diversion_time := 3.8
const POST := 148.
const BEAM_RADIUS := 119.
const Beam = preload("res://missions/crossing/art/beam.gdshader")
const Reflect = preload("res://missions/crossing/art/reflect.gdshader")
const Gantry = preload("res://missions/crossing/gantry.gd")
const Ink = preload("res://src/ink.gd")
const Instrument = preload("res://missions/crossing/art/instrument.gd")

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
var _shaft := Ink.new()
var _cone := Ink.new()
var _links := Instrument.new()
var _housing := Instrument.new()


func _ready() -> void:
	_support.deck = deck - position.y
	_support.side = side
	_shaft.material = ShaderMaterial.new()
	_shaft.material.shader = Beam
	_shaft.draw.connect(_air)
	_support.material = ShaderMaterial.new()
	_support.material.shader = Reflect
	_support.material.set_shader_parameter("cedar", true)
	_cone.draw.connect(_beam)
	_links.chain = true
	_links.position = V(0, _chain_top())
	for piece in [_shaft, _cone, _support, _links, _housing]:
		piece.show_behind_parent = true
		add_child(piece)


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
	_refresh_art()


func _scan(t: float) -> float:
	return 158. * sin(1.24 * t + phase - .8)


func idle(t: float) -> void:
	aim = move_toward(aim, _scan(t), maxf(0., t - _time) * 390.)
	_time = t
	_refresh_art()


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
	_refresh_art()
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
		_refresh_art()
		return "lamp"
	if _cut < 0. and absf(point.x) < 12. and point.y > _chain_top() and point.y < -34.:
		_cut = _time
		if not off:
			get_parent().cue.emit("blackout", position)
		off = true
		locked = false
		_refresh_art()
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
		_refresh_art()
		return "wood"
	return ""


func _refresh_art() -> void:
	# The post occludes the shaft. Only the lit edge of the cedar
	# changes as the cone moves over it.
	_links.broken = _cut >= 0.
	_housing.broken = off
	_shaft.queue_redraw()
	_cone.queue_redraw()
	queue_redraw()


func _chain() -> void:
	var sway := 0.
	if _links.broken:
		var age := maxf(0., _time - _cut)
		sway = sin(age * 9.) * exp(-age * 2.) * .92 * side
	_links.rotation = sway


func _pulse() -> float:
	return .92 + .055 * sin(8. * _time + phase) + .024 * cos(18.2 * _time)


func axis_gap(at: Vector2) -> float:
	if off:
		return INF
	var t := clampf((at.y - position.y) / (deck - position.y), 0., 1.)
	return absf(at.x - position.x - aim * t)


func illuminate(surface: CanvasItem, origin: Vector2, axis: float) -> void:
	var receiver: ShaderMaterial = surface.material
	receiver.set_shader_parameter("spill", 0. if off else 1.)
	if off:
		return
	var extent := Vector4(origin.x, origin.y, aim / axis, (deck - position.y) / absf(axis))
	receiver.set_shader_parameter("hinge", extent)
	receiver.set_shader_parameter("radius", BEAM_RADIUS / absf(axis))
	receiver.set_shader_parameter("alert", _alert)


func _air() -> void:
	illuminate(_support, Vector2.ZERO, side)
	if off:
		return
	var length := deck - position.y
	var shaft: ShaderMaterial = _shaft.material
	shaft.set_shader_parameter("focus", V(aim, length))
	shaft.set_shader_parameter("radius", BEAM_RADIUS)
	shaft.set_shader_parameter("alert", _alert)
	shaft.set_shader_parameter("pulse", _pulse())
	var width := BEAM_RADIUS * 1.28
	_shaft.p(Color.WHITE, [-24., 0., 24., 0., aim + width, length, aim - width, length])


func _beam() -> void:
	if _cut >= 0.:
		var contact := smoothstep(0., 1., _shell.y / (deck - position.y - 36.))
		_cone.glow(
			V(_shell.x, deck - position.y),
			91. - 27. * contact,
			Color(.12, .043, .14, .68 * contact),
			.25
		)
	if off:
		return
	var length := deck - position.y
	var x := aim
	var w := BEAM_RADIUS
	var pulse := _pulse()
	var color := Color("fff28d").lerp(Color("ff401f"), _alert)
	var bright := Color("fffbd2").lerp(Color("ff7042"), _alert)
	# The footprint flattens into an oval over the stone. Its tangent
	# points stay on the two corners that locate the bottom of the cone.
	_cone.g(
		Color(color, .29 * pulse),
		Color(color, .11 * pulse),
		[
			x - w,
			length,
			x + w,
			length,
			x + .86 * w,
			length + 7.,
			x + .46 * w,
			length + 12.,
			x - .47 * w,
			length + 12.,
			x - .89 * w,
			length + 6.
		]
	)
	_cone.p(
		Color(bright, .48 * pulse),
		[
			x - .74 * w,
			length + 8.,
			x - .42 * w,
			length + 7.,
			x + .50 * w,
			length + 8.,
			x + .64 * w,
			length + 9.,
			x - .25 * w,
			length + 11.
		]
	)
	# The paving is polished along the direction of traffic. The
	# reflection breaks at the two rows of chipped stone tile.
	_cone.glow(V(x, length + 4.), w * 1.67, Color(color, .85 * pulse), .234)
	_cone.glow(V(x, length + 9.), w * 1.25, Color(bright, .96 * pulse), .125)
	for i in 2:
		var y := length + 16. + 4. * i
		var shift := x + (position.x + x - 711.) * y / 18200.
		_cone.g(
			Color(bright, (.54 - i * .21) * pulse), Color(color, .02),
			[shift - 54., y, shift + 58., y - 2., shift + 37., y + 1., shift - 89., y + 3.]
		)
	# Dust is stationary in world space. The search cone reveals a slice.
	for i in 72:
		var k := float(i) * 5.37 + phase
		var px := fposmod(657. * sin(k) + 12. * _time, 612.) - 306.
		var py := fposmod(463. * sin(k * 1.31) - _time * 11., length)
		var u := py / length
		var visibility := 1. - smoothstep(.72, 1., absf(px - x * u) / lerpf(22., w, u))
		if visibility > .05:
			_cone.dot(
				Color(bright, visibility * (.62 + .27 * cos(_time * 4.57 + k))),
				px,
				py,
				1.5 + .92 * sin(k)
			)


func _lamp() -> void:
	var tilt := -atan2(aim, deck - position.y)
	_housing.position = _shell
	_housing.rotation = tilt * .42 + _spin
	if off:
		return
	# Stacked Fresnel steps concentrate the highlight as the beam swings.
	draw_set_transform(_shell, _housing.rotation)
	var amber := Color("ffab22").lerp(Color("ff2111"), _alert)
	var glow_ring := Color("fff593").lerp(Color("ff8232"), _alert)
	var pupil := V(aim * .028, 7.)
	glow(Vector2.ZERO, 161., Color(amber, .46))
	dot(amber, 0., 0., 31.)
	dot(glow_ring, 0., 0., 27.)
	dot(amber, 0., .86, 25.4)
	dot(glow_ring, 0., 1.7, 21.)
	dot("fffbd5", pupil.x, pupil.y, 14.)
	draw_arc(Vector2.ZERO, 32., 3.28, 4.65, 20, Color("fff9cb"), 2., true)
	draw_arc(Vector2.ZERO, 29., .13, 1.2, 17, Color("ffeda9"), 1.6, true)
	p("fffad4bb", [-26, -6, -21, -15, -14, -21, 0, -24, -13, -17, -19, -9])
	dot("fffce3", -13, -14, 2.3)
	p("fff6a77e", [-93, 2, -6, -2, 98, 1, 7, 3, -5, 5])
	glow(pupil, 65., "fffccb81")
	glow(pupil, 137., "fff8a366", .085)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	_chain()
	_lamp()
