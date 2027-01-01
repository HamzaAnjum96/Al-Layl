extends Node2D
## A lantern on its chain. Wind and bullets swing it, and its light goes with
## it. With the chain cut it comes down, breaks, and burns out where it lies.
signal smashed(at: Vector2, whole: bool)    # whole: there was still glass in it

const Sheet := preload("res://src/paint/sheet.gd")
const Wares := preload("res://src/props/wares.gd")
const Fire := preload("res://src/props/fire.gd")
const FLAME := 94.
const MIDDLE := 86.
const LIE := 1.354          # on its side, down on its rim and its base
const OIL := 2.5            # how long the spill burns
const TOP := 15.            # where the chain takes hold
const RIM: Array[Vector2] = [Vector2(34., 64.), Vector2(23.6, 113.), Vector2(7.6, 135.), Vector2(0., 152.)]

var lamp
var chain := 20.
var fit := 1.
var angle := 0.
var spin := 0.
var broken := false
var loose := false          # the chain's cut
var down := false           # and it has reached the ground
var floor_at := 752.

var _chain: Node2D
var _tail: Node2D           # what's left of the chain on the lantern itself
var _tail_at := 0.
var _tail_v := 0.
var _links := 1
var _warm := Vector4.ZERO
var _stretch := 1.
var _body := Node2D.new()
var _glass: Node2D
var _teeth: Node2D          # what stays in the frame of it
var _fire := Fire.new()
var _length := 100.
var _stub := 0.             # the length left on the hook, swinging by itself
var _stub_v := 0.
var _stub_at := 0.
var _mid := Vector2.ZERO
var _v := Vector2.ZERO
var _turn := 0.
var _roll := 0.
var _spill := Vector2.ZERO


func _init(lamp_, pivot: Vector2, chain_: float, fit_: float, give: Vector4, warm: Vector4, floor_: float, corner := false) -> void:
	lamp = lamp_
	position = pivot
	chain = chain_
	fit = fit_
	floor_at = floor_
	_length = chain + 86. * fit
	_warm = warm
	# A whole number of links, drawn out to reach from the hook to the cap.
	var run := chain / fit + TOP + 2.
	_links = maxi(1, roundi((run - 2.6) / Wares.LINK))
	_stretch = run / (_links * Wares.LINK + 2.6)
	_chain = Sheet.new(Wares.links(_links, warm))
	_chain.scale = Vector2(fit, fit * _stretch)
	add_child(_chain)
	add_child(_body)
	_tail = Sheet.new(Wares.links(1, warm))
	_tail.position = Vector2(0., TOP)
	_body.add_child(_tail)
	add_child(_fire)
	_body.scale = Vector2.ONE * fit
	var drawn := Wares.lantern(give, warm, corner)
	for i in 3:
		var sheet := Sheet.new(drawn[i])
		_body.add_child(sheet)
		if i == 1:
			_glass = sheet
			_teeth = Sheet.new(drawn[3])
			_body.add_child(_teeth)
	begin_round()


func begin_round() -> void:
	angle = .035
	spin = 0.
	broken = false
	loose = false
	down = false
	_fire.out()
	_show_glass()
	(_chain as MeshInstance2D).mesh = Wares.links(_links, _warm).mesh()
	_chain.visible = true
	_tail.visible = false
	_hang()


func _show_glass() -> void:
	_glass.visible = not broken
	_teeth.visible = broken


func simulate(dt: float, clock: float, wind: float) -> void:
	var left := dt
	while left > 0.:
		var h := minf(left, .008)
		left -= h
		if loose:
			_stub_v += (-1700. / maxf(9., _stub) * sin(_stub_at) - 1.6 * _stub_v) * h
			_stub_at += _stub_v * h
			# It trails up behind the fall, then drops over when that stops.
			_tail_v += ((-1500. / 14. * sin(_tail_at) if down else 0.) - 2.6 * _tail_v) * h
			_tail_at += _tail_v * h
			_drop(h)
			continue
		var pull := -1700. / _length * sin(angle) - .34 * spin
		pull += wind * (.5 + .22 * sin(clock * 1.9 + position.x))
		spin += pull * h
		angle += spin * h
	if loose:
		_lie()
	else:
		_hang()
	_fire.advance(dt)


## How far it leans, for whatever its frame throws on the wall.
func lean() -> float:
	return _turn if loose else angle


func falling() -> bool:
	return loose and not down


func _hang() -> void:
	var way := Vector2(-sin(angle), cos(angle))
	_body.position = way * chain
	_body.rotation = angle * 1.06
	_chain.rotation = (-(_body.transform * Vector2(0., TOP)).x) / maxf(1., (_body.transform * Vector2(0., TOP)).y)
	lamp.at = position + _body.transform * Vector2(0., FLAME)


## One step of the fall, the smash and the roll on to its side.
func _drop(h: float) -> void:
	_v.y += 1650. * h
	_mid += _v * h
	_turn += _roll * h
	var under := _mid.y + fit * _reach(_turn) - floor_at
	if under < 0.:
		return
	_mid.y -= under
	if not down:
		down = true
		_roll += (.9 + _v.y * .0022) * (1. if _turn + _v.x * .002 >= 0. else -1.)
		_tail_v = 7. * signf(_roll)
		_break()
	_v.y = -_v.y * .17 if _v.y > 130. else 0.
	_v.x *= exp(-4.5 * h)
	_roll += 27. / fit * sin(_turn) * h
	if absf(_turn) > LIE:
		_turn = LIE * signf(_turn)
		_roll = -_roll * .26 if absf(_roll) > .8 else 0.


## Its lowest corner under its middle, leaning so far.
func _reach(turn: float) -> float:
	var low := -INF
	for c in RIM:
		low = maxf(low, absf(sin(turn)) * c.x + cos(turn) * (c.y - MIDDLE))
	return low


func _lie() -> void:
	_body.rotation = _turn
	_body.position = _mid - position - Vector2(0., MIDDLE * fit).rotated(_turn)
	_chain.rotation = _stub_at
	_tail.rotation = _tail_at - _turn
	if down and lamp.spill > 0.:
		lamp.at = _spill + Vector2(0., -20.)
	else:
		lamp.at = position + _body.transform * Vector2(0., FLAME)


func _break() -> void:
	_lie()
	var lit: bool = lamp.alive
	var whole := not broken
	broken = true
	_show_glass()
	_spill = Vector2(_mid.x, floor_at)
	if lit:
		lamp.spill_out(OIL)
		_fire.light(_spill - position, OIL, 30. * fit, 30. * fit)
	smashed.emit(_spill, whole)


## The lamp's outline, for hits.
func holds(at: Vector2) -> bool:
	var q := _body.transform.affine_inverse() * (at - position)
	if q.y < 30. or q.y > 134.:
		return false
	var half := lerpf(7., 34., smoothstep(30., 64., q.y)) if q.y < 66. else lerpf(31., 21., clampf((q.y - 66.) / 46., 0., 1.))
	if q.y > 114.:
		half = lerpf(22., 5., clampf((q.y - 114.) / 15., 0., 1.))
	return absf(q.x) < half + 1.5


func on_chain(at: Vector2) -> bool:
	if loose:
		return false
	var cap := _body.transform * Vector2(0., TOP + 6.)
	return Geometry2D.get_closest_point_to_segment(at, position, position + cap).distance_to(at) < 5. * fit + 1.4


## A round goes through the glass. If that's gone already it rings off the frame.
func strike(from_left := true) -> void:
	var way := 1. if from_left else -1.
	if not broken:
		broken = true
		_show_glass()
		lamp.kill()
	if loose:
		_v += Vector2(70. * way, -90.)
		_roll += 2.2 * way
	else:
		spin -= 3.1 * way


## Something in the way takes most of its speed.
func check(keep: float) -> void:
	_v.y *= keep
	_roll += 1.6


## Whether a place on the stage is behind it.
func covers(at: Vector2) -> bool:
	var q := _body.transform.affine_inverse() * (at - position)
	return absf(q.x) < 30. and q.y > 50. and q.y < 140.


## A round through the chain. One link goes; the rest stay where they hang, some
## on the hook and some on the lantern.
func sever(at: Vector2) -> void:
	loose = true
	var each := Wares.LINK * fit * _stretch
	var above := clampi(floori(at.distance_to(position) / each), 0, _links - 1)
	_chain.visible = above > 0
	if above > 0:
		(_chain as MeshInstance2D).mesh = Wares.links(above, _warm).mesh()
	var below := _links - above - 1
	_tail.visible = below > 0
	if below > 0:
		(_tail as MeshInstance2D).mesh = Wares.links(below, _warm).mesh()
	_tail_at = PI + _body.rotation
	_tail_v = 1.6 * signf(spin + .01)
	_stub = clampf(at.distance_to(position), 5., chain + 8.)
	_stub_at = angle
	_stub_v = spin + 9.
	_turn = _body.rotation
	_roll = spin * 1.06 - .5
	_mid = position + _body.transform * Vector2(0., MIDDLE)
	_v = Vector2(-cos(angle), -sin(angle)) * spin * _length + Vector2(9., 0.)


## Where the glass is, for the shards.
func glass_at() -> Transform2D:
	return transform * _body.transform
