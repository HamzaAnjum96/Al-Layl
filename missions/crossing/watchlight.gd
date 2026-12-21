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
const Grain = preload("res://missions/new_york/street_avenue.gd")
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
var _call_age := INF
var _witness := INF
var _interrupt := 0.
var _bearing := 1.
var _search := 0.
var _fall := 0.
var _recoil := 0.
var _break_age := 0.
var _support := Tower.new()
var _guard := Watchman.new()
var _shaft := Ink.new()
var _cone := Ink.new()
var _housing := Instrument.new()
var strikes := preload("res://missions/crossing/art/strikes.gd").new()


func _ready() -> void:
	post_light.shader = Post
	post_light.set_shader_parameter("origin", position)
	for part in [_support, _guard, _housing]:
		part.material = post_light
	_shaft.material = ShaderMaterial.new()
	_shaft.material.shader = Beam
	_shaft.material.set_shader_parameter("grit", Grain.aggregate())
	_shaft.material.set_shader_parameter("origin", position)
	_shaft.draw.connect(_air)
	_cone.draw.connect(_beam)
	_guard.scale.x = -side
	_guard.captain = side > 0
	_support.scale.x = -side
	_housing.scale = Vector2.ONE * .55
	for piece in [_guard, _support, _shaft, _cone, _housing]:
		piece.show_behind_parent = true
		add_child(piece)
	add_child(strikes)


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
	_call_age = INF
	_witness = INF
	_interrupt = 0.
	_guard.reset_glass()
	_bearing = 1.
	_search = 0.
	_fall = 0.
	_recoil = 0.
	_break_age = 0.
	_support.marks.clear()
	strikes.reset()
	_support.queue_redraw()
	_refresh_art()


func _scan(t: float) -> float:
	return 158. * sin(1.24 * t + phase - .8)


func idle(t: float) -> void:
	strikes.advance(maxf(0., t - _time))
	aim = move_toward(aim, _scan(t), maxf(0., t - _time) * 390.)
	_time = t
	_refresh_art()


# Observe the other tower without redirecting the actual searchlight.
# Already distracted guards keep pointing and never queue a stale answer.
func witness() -> void:
	if not off and not locked and _call_age >= 2.32 and _recoil <= 0. and _witness == INF:
		_witness = 0.


func distract(point: Vector2) -> void:
	var dx := point.x - position.x
	if off or absf(dx) > HEARING:
		return
	# A second sound can move the beam straight away. Finish the first
	# pointing gesture before changing shoulders or raising the hand again.
	if _call_age >= 2.32:
		_call_age = 0.
		_bearing = -1. if dx * -side < -86. else 1.
	diverted = diversion_time
	_focus = dx
	locked = false


# Losing the operator stops detection immediately. The working lamp
# takes a fraction of a second to swing down. Sample the same cone for
# the air, the runner, the roof and its reflection during that motion.
func beam_length() -> float:
	return lerpf(deck - position.y, 139., slump())


func beam_width() -> float:
	return lerpf(BEAM_RADIUS, 48., slump())


func _falloff(y: float) -> float:
	if broken:
		return 0.
	if not fallen:
		return 1.
	# Scattered light softens the lower edge. The pool on the wet
	# slate disappears before the last warm edge on the shoulder.
	return (1. - .76 * _fall) * (1. - smoothstep(0., 37., y - beam_length()))


func floor_power() -> float:
	return _pulse() * _falloff(deck - position.y)


func reach(at: Vector2) -> float:
	var v := at - position
	var power := _falloff(v.y)
	if power <= 0.:
		return 0.
	var u := clampf(v.y / beam_length(), 0., 1.)
	var radius := lerpf(16., beam_width(), u)
	return power * (1. - smoothstep(.8 * radius, radius, absf(v.x - aim * u)))


func tick(dt: float, t: float, subject: Vector2, detected: float) -> void:
	strikes.advance(dt)
	if fallen and _fall == 1. and broken:
		return
	_time = t
	_recoil = maxf(0., _recoil - dt)
	if broken and not fallen:
		_break_age += dt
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
	_call_age += dt
	if _witness < INF:
		_witness += dt
		_guard.advance_glass(dt)
		if _interrupt > 0. or off or _recoil > 0. or _call_age < 2.32 or locked:
			_interrupt = minf(1.,_interrupt + dt * 3.9)
	var listening := diverted > 0. and _call_age < .74
	_listen = move_toward(_listen, 1. if listening else 0., dt * 3.75)
	# Opening the inner shutter picks out a hot core in the same shaft.
	# The spill follows the sweep, while the detection radius stays fixed.
	var aligned := 1. - smoothstep(24., 146., absf(aim - _focus))
	var level := aligned * smoothstep(0., .44, diverted)
	_search = move_toward(_search, level, dt * 3.2)
	_alert = move_toward(_alert, .41 + .59 * detected if locked else 0., dt * 3.7)
	_refresh_art()


func _handle() -> Vector2:
	return V(-34.,10.+side*aim/245.*8.)


func _on_lever(point: Vector2) -> bool:
	var p := point * _guard.scale
	var contact := Geometry2D.get_closest_point_to_segment(p, V(-22, 5), _handle())
	return p.distance_squared_to(contact) <= 2.5 * 2.5


func inspect(point: Vector2) -> String:
	if _on_lever(point):
		return ""
	var local := _housing.transform.affine_inverse() * point
	if not fallen and _guard.hit(point * _guard.scale) and not _housing.covers(local):
		return "operator"
	# The glass sits inside the brass dial. Its ellipse follows the
	# moving housing even after the operator has let go.
	if not broken and local.length_squared() <= 32. * 32.:
		return "lens"
	return ""


func _hardware(point: Vector2) -> int:
	if _on_lever(point):
		return strikes.LEVER
	if _housing.covers(_housing.transform.affine_inverse() * point):
		return strikes.RIM
	if Rect2(-14,21,28,18).has_point(point):
		return strikes.BASE
	return -1


func scatter(point: Vector2, kind: String) -> bool:
	var part := _hardware(point)
	if part < 0:
		return false
	strikes.strike(point, strikes.GLASS if kind == "lamp" else part)
	return true


func resolve_shot(point: Vector2) -> String:
	var target := inspect(point)
	if not target.is_empty():
		locked = false
		diverted = 0.
		# Let the alert posture relax on the next tick. Dropping it
		# here moves the head on the frame the player actually hit.
		if target == "operator":
			fallen = true
			_refresh_art()
			return target
		get_parent().cue.emit("blackout", position)
		broken = true
		_flinch()
		_refresh_art()
		return "lamp"
	if not fallen and _guard.strike_glass(point * _guard.scale):
		_flinch()
		return "metal"
	var local := point * _support.scale
	if _hardware(point) >= 0:
		_flinch()
		return "metal"
	if _support.stone(local):
		_flinch()
		_support.marks.append(local)
		_support.queue_redraw()
		return "stone"
	return ""


func _flinch() -> void:
	# A second chip can mark the parapet without rewinding the guard.
	if not fallen and _recoil <= 0.:
		_recoil = .56


func _refresh_art() -> void:
	var light := emission()
	post_light.set_shader_parameter("emission", Vector3(light.r, light.g, light.b))
	_housing.broken = broken
	var tilt := -atan2(aim, deck - position.y)
	post_light.set_shader_parameter("pan", -tilt)
	_housing.rotation = tilt*.58
	_housing.scale = V(.55*cos(tilt*.69),.55-.08*_fall)
	# The impact and the signal have separate clocks. A later chip can
	# rock the shoulders without rewinding the original gesture.
	var recoil := smoothstep(0., .36, _recoil) * (1. - smoothstep(.36, .56, _recoil))
	var point := smoothstep(.27, .75, _call_age) * (1. - smoothstep(1.48, 2.24, _call_age))
	var turn := smoothstep(.06, .43, _call_age) * (1. - smoothstep(1.7, 2.32, _call_age))
	_guard.act(_time+phase,-side*aim/245.,_alert,_listen,recoil,_fall,_break_age,_handle(),
		point, _bearing * turn, _witness, 1. - smoothstep(0.,1.,_interrupt))
	# Cast from the real tube axis, including the loft of a struck scope.
	var grip := _guard._tube.origin * _guard.scale
	var lens := _guard._tube * V(8.+21.*_guard._extension,0.) * _guard.scale
	post_light.set_shader_parameter("brass", Vector4(grip.x, grip.y, lens.x, lens.y))
	post_light.set_shader_parameter("drawtube", _guard._extension if _guard._drop_age < .61 or _guard._drop_age == INF else 0.)
	# The sleeve masks the light on the tunic as the elbow rolls up.
	var elbow: Vector2 = _guard._elbow * _guard.scale
	var collar: Vector2 = _guard._shoulder * _guard.scale
	post_light.set_shader_parameter("fold", Vector4(collar.x, collar.y, elbow.x, elbow.y))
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
	return .92 + .055 * sin(8. * _time + phase) + .024 * cos(18.2 * _time) + .19 * _search


func axis_gap(at: Vector2) -> float:
	if _falloff(at.y - position.y) <= 0.:
		return INF
	var t := clampf((at.y - position.y) / beam_length(), 0., 1.)
	return absf(at.x - position.x - aim * t)


func illuminate(surface: CanvasItem, origin: Vector2, axis: float) -> void:
	var receiver: ShaderMaterial = surface.material
	var power := _falloff(surface.position.y - 34. - position.y)
	receiver.set_shader_parameter("spill", power * _pulse())
	if power <= 0.:
		return
	var extent := Vector4(origin.x, origin.y, aim / axis, beam_length() / absf(axis))
	receiver.set_shader_parameter("hinge", extent)
	receiver.set_shader_parameter("radius", beam_width() / absf(axis))
	receiver.set_shader_parameter("alert", _alert)


func _air() -> void:
	if broken:
		return
	var drop := slump()
	var length := beam_length()
	var base := beam_width()
	var shaft: ShaderMaterial = _shaft.material
	shaft.set_shader_parameter("focus", V(aim, length))
	shaft.set_shader_parameter("radius", base)
	shaft.set_shader_parameter("alert", _alert)
	shaft.set_shader_parameter("pulse", _pulse())
	shaft.set_shader_parameter("slump", drop)
	shaft.set_shader_parameter("search", _search)
	shaft.set_shader_parameter("wind", V(Breeze.drift(_time)*63., -_time*8.))
	var width := base * 1.48 + absf(aim) * 9. / length
	length += 9.
	_shaft.p(Color.WHITE, [-24., 0., 24., 0., aim + width, length, aim - width, length])


func _beam() -> void:
	if broken:
		return
	var length := beam_length()
	var x := aim
	var w := beam_width()
	var pulse := floor_power()
	var color := Color("ffc65f").lerp(Color("ff401f"), _alert)
	var bright := Color("fff1b6").lerp(Color("ff7042"), _alert)
	# Broad halation reaches the lower edge of the mist. The elliptical
	# footprint and its broken speculars are drawn in slate.gdshader.
	if pulse > .001:
		var roof := deck - position.y
		_cone.glow(V(x, roof - 5.), w * 1.64, Color(color, .67 * pulse), .38)
		_cone.glow(V(x, roof + 4.), w * 1.17, Color(bright, .75 * pulse), .112)
	# Sweep across the mist. The droplets travel with the gust even
	# when the sentry reverses the lamp.
	var air := Breeze.drift(_time + (position.x - 800.) * Breeze.TRAVEL)
	for i in 72:
		var k := float(i) * 5.37 + phase
		var px := fposmod(657. * sin(k) + 20. * air, 612.) - 306.
		var py := fposmod(463. * sin(k * 1.31) - _time * 11., deck - position.y)
		var u := py / length
		var visibility := _falloff(py) * (1. - smoothstep(.72, 1., absf(px - x * u) / lerpf(22., w, u)))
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
