extends "res://src/ink.gd"
## The emitter and operator are separate targets on the same distant roof.
## The beam is the projection of their aim onto the courier's walkway.
@export_range(-1, 1, 2) var side := -1
@export var phase := 0.
@export var deck := 681.
@export_range(0., 5., .05) var diversion_time := 3.8
const BEAM_RADIUS := 119.
const HEARING := 391.
const REACTION := .42
const Breeze = preload("res://src/air/breeze.gd")
const Beam = preload("res://missions/crossing/art/beam.gdshader")
const Post = preload("res://missions/crossing/art/lamplight.gdshader")
const Reflect = preload("res://missions/crossing/art/reflect.gdshader")
const Tower = preload("res://missions/crossing/art/watchtower.gd")
const Ink = preload("res://src/ink.gd")
const Instrument = preload("res://missions/crossing/art/instrument.gd")
const Watchman = preload("res://missions/crossing/art/watchman.gd")

var post_light := ShaderMaterial.new()
var broken := false
var fallen := false
var off: bool:
	get: return broken or fallen
var operator_at: Vector2:
	get: return position + _guard.position + _guard.center() * _guard.scale
var locked := false
var diverted := 0.
var aim := 0.
var _focus := 0.
var _time := 0.
var _alert := 0.
var _listen := 0.
var _fall := 0.
var _recoil := 0.
var _support := Tower.new()
var _guard := Watchman.new()
var _shaft := Ink.new()
var _cone := Ink.new()
var _housing := Instrument.new()


func _ready() -> void:
	post_light.shader = Post
	post_light.set_shader_parameter("origin", position)
	for part in [_support, _guard, _housing]:
		part.material = post_light
	_shaft.material = ShaderMaterial.new()
	_shaft.material.shader = Beam
	_shaft.draw.connect(_air)
	_cone.draw.connect(_beam)
	_guard.scale.x = -side
	_guard.captain = side > 0
	_support.scale.x = -side
	_housing.scale = Vector2.ONE * .55
	for piece in [_guard, _support, _shaft, _cone, _housing]:
		piece.show_behind_parent = true
		add_child(piece)


func begin_round() -> void:
	broken = false
	fallen = false
	locked = false
	diverted = 0.
	_focus = 0.
	_time = 0.
	aim = _scan(0.)
	_alert = 0.
	_listen = 0.
	_fall = 0.
	_recoil = 0.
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
	if off or absf(dx) > HEARING:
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
	if fallen and _fall == 1. and broken:
		return
	_time = t
	_recoil = move_toward(_recoil, 0., dt*1.25)
	if fallen:
		_fall = minf(1., _fall+dt*1.58)
		# Released from the hands, the yoke pitches down onto its stop.
		aim = move_toward(aim, 0., 780.*dt)
	if not off:
		diverted = maxf(0., diverted - dt)
		# The operator looks away while turning. Once settled, even
		# a diverted beam can catch the runner walking into its pool.
		var watching := diverted <= maxf(0.,diversion_time-REACTION)
		if watching and not locked and reach(subject) > .5:
			diverted = 0.
			locked = true
			get_parent().cue.emit("detected", subject)
		# The briefing can last any length. Ease into the same opening
		# sweep before the courier starts moving.
		var target := _scan(get_parent().clock)
		if diverted > 0.:
			target = _focus + 12.*sin(4.2*diverted)
		elif locked:
			target = (subject.x - position.x) * (deck - position.y) / maxf(1., subject.y - position.y)
		aim = move_toward(aim, target, dt * (1330. if diverted > 0. else 454.))
	_listen = move_toward(_listen, 1. if diverted > maxf(0.,diversion_time-REACTION) else 0., dt * 5.)
	_alert = move_toward(_alert, .41 + .59 * detected if locked else 0., dt * 3.7)
	_refresh_art()


func _handle() -> Vector2:
	return V(-34.,10.+side*aim/245.*8.)


func inspect(point: Vector2) -> String:
	var local := _housing.transform.affine_inverse() * point
	if not fallen and _guard.hit(point*_guard.scale) and not _housing.covers(local):
		var lever := point*_guard.scale
		if lever.distance_squared_to(Geometry2D.get_closest_point_to_segment(lever,V(-22,5),_handle())) > 2.5*2.5:
			return "operator"
	if not broken and point.length_squared() <= 25.*25.:
		return "lens"
	return ""


func resolve_shot(point: Vector2) -> String:
	var target := inspect(point)
	if not target.is_empty():
		locked = false
		diverted = 0.
		_alert = 0.
		if target == "operator":
			fallen = true
			_refresh_art()
			return target
		get_parent().cue.emit("blackout", position)
		broken = true
		_recoil = 1.
		_refresh_art()
		return "lamp"
	var local := point * _support.scale
	if point.length() < 30. or Rect2(-14,21,28,18).has_point(point):
		_recoil = .86
		return "metal"
	if _support.stone(local):
		_recoil = .86
		_support.marks.append(local)
		_support.queue_redraw()
		return "stone"
	return ""


func _refresh_art() -> void:
	var light := emission()
	post_light.set_shader_parameter("emission", Vector3(light.r, light.g, light.b))
	_housing.broken = broken
	var tilt := -atan2(aim, deck - position.y)
	_housing.rotation = tilt*.58
	_housing.scale = V(.55*cos(tilt*.69),.55-.08*_fall)
	var recoil := smoothstep(.45,.88,_recoil) * (1.-smoothstep(.88,1.,_recoil))
	# The guard raises a hand to the broken glass as the initial
	# recoil subsides. Do not skip ahead to the final pose on impact.
	var shield := 1.-smoothstep(.63,.99,_recoil) if broken else 0.
	_guard.act(_time+phase,-side*aim/245.,_alert,_listen,recoil,_fall,shield)
	_shaft.queue_redraw()
	_cone.queue_redraw()
	queue_redraw()


func slump() -> float:
	return smoothstep(.0, .60, _fall)


func emission() -> Color:
	if broken:
		return Color.BLACK
	var hue := Color(1., .81, .415).lerp(Color(1., .24, .069), _alert)
	return hue * (_pulse() * (1. - .76 * _fall))


func _pulse() -> float:
	return .92 + .055 * sin(8. * _time + phase) + .024 * cos(18.2 * _time)


func axis_gap(at: Vector2) -> float:
	if off:
		return INF
	var t := clampf((at.y - position.y) / (deck - position.y), 0., 1.)
	return absf(at.x - position.x - aim * t)


func illuminate(surface: CanvasItem, origin: Vector2, axis: float) -> void:
	var receiver: ShaderMaterial = surface.material
	receiver.set_shader_parameter("spill", 0. if off else _pulse())
	if off:
		return
	var extent := Vector4(origin.x, origin.y, aim / axis, (deck - position.y) / absf(axis))
	receiver.set_shader_parameter("hinge", extent)
	receiver.set_shader_parameter("radius", BEAM_RADIUS / absf(axis))
	receiver.set_shader_parameter("alert", _alert)


func _air() -> void:
	if broken:
		return
	var drop := slump()
	var length := lerpf(deck - position.y, 139., drop)
	var base := lerpf(BEAM_RADIUS, 48., drop)
	var shaft: ShaderMaterial = _shaft.material
	shaft.set_shader_parameter("focus", V(aim, length))
	shaft.set_shader_parameter("radius", base)
	shaft.set_shader_parameter("alert", _alert)
	shaft.set_shader_parameter("pulse", _pulse())
	shaft.set_shader_parameter("slump", drop)
	var width := base * 1.28
	_shaft.p(Color.WHITE, [-24., 0., 24., 0., aim + width, length, aim - width, length])


func _beam() -> void:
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
	# Sweep across the mist. The droplets travel with the gust even
	# when the sentry reverses the lamp.
	var air := Breeze.drift(_time + (position.x - 800.) * Breeze.TRAVEL)
	for i in 72:
		var k := float(i) * 5.37 + phase
		var px := fposmod(657. * sin(k) + 20. * air, 612.) - 306.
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


func _draw() -> void:
	# The control lever and lamp sit above the cone in paint order.
	draw_set_transform(Vector2.ZERO,0.,V(-side,1.))
	var lever := _handle().x
	var grip := _handle().y
	l("111229",[-22,5,lever,grip],5.)
	l("b68260",[-22,4,lever,grip-2],1.)
	draw_set_transform(Vector2.ZERO, _housing.rotation, _housing.scale)
	if broken:
		return
	var amber := Color("ffab22").lerp(Color("ff2111"), _alert)
	var glow_ring := Color("fff593").lerp(Color("ff8232"), _alert)
	var pupil := V(aim * .039, 7.+_fall*4.)
	var power := _pulse() * (1. - .76 * _fall)
	glow(Vector2.ZERO, 210., Color(amber, .52 * power))
	glow(pupil, 99., Color(glow_ring, .59 * power))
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
	glass_glint(pupil, 163., Color(glow_ring, .78 * power))
	draw_set_transform(Vector2.ZERO)
