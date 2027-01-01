extends Node2D
## A lantern on its chain. Wind and bullets swing it, and its light goes with
## it. With the chain cut it comes down, breaks, and burns out where it lies.
signal smashed(at: Vector2, whole: bool)    # whole: there was still glass in it

const Sheet := preload("res://src/paint/sheet.gd")
const Wares := preload("res://src/props/wares.gd")
const Cord := preload("res://src/props/cord.gd")
const Fire := preload("res://src/props/fire.gd")
const FLAME := 92.
const MIDDLE := 82.
const LIE := 1.443          # on its side, down on its rim and its foot
const OIL := 2.5            # how long the spill burns
const RIM: Array[Vector2] = [Vector2(31., 55.), Vector2(24., 109.), Vector2(14., 118.), Vector2(0., 144.)]

var lamp
var chain := 20.
var fit := 1.
var angle := 0.
var spin := 0.
var broken := false
var loose := false          # the chain's cut
var down := false           # and it has reached the ground
var floor_at := 752.

var _cord: Cord
var _body := Node2D.new()
var _glass: Node2D
var _teeth: Node2D          # what stays in the frame of it
var _fire := Fire.new()
var _length := 100.
var _stub := 0.             # what's left of the chain, swinging by itself
var _stub_v := 0.
var _stub_at := 0.
var _mid := Vector2.ZERO
var _v := Vector2.ZERO
var _turn := 0.
var _roll := 0.
var _spill := Vector2.ZERO


func _init(lamp_, pivot: Vector2, chain_: float, fit_: float, give: Vector4, warm: Vector4, floor_: float) -> void:
	lamp = lamp_
	position = pivot
	chain = chain_
	fit = fit_
	floor_at = floor_
	_length = chain + 86. * fit
	_cord = Cord.new(3.4 * fit, 5.5 * fit, Color("#6a3b52"), Color("#22163f"))
	add_child(_cord)
	add_child(_body)
	add_child(_fire)
	_body.scale = Vector2.ONE * fit
	var drawn := Wares.lantern(give, warm)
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
	var ring := _body.position + _body.transform.basis_xform(Vector2(0., 11.))
	_cord.lay(PackedVector2Array([Vector2.ZERO, ring * .5, ring]))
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
	var end := Vector2(-sin(_stub_at), cos(_stub_at)) * _stub
	_cord.lay(PackedVector2Array([Vector2.ZERO, end * .5, end]))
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
	if q.y < 24. or q.y > 122.:
		return false
	var half := lerpf(8., 31., smoothstep(28., 54., q.y)) if q.y < 56. else lerpf(29., 20., clampf((q.y - 56.) / 50., 0., 1.))
	return absf(q.x) < half + 1.5


func on_chain(at: Vector2) -> bool:
	if loose:
		return false
	var ring := _body.transform * Vector2(0., 22.)
	return Geometry2D.get_closest_point_to_segment(at, position, position + ring).distance_to(at) < 5. * fit + 1.4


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


## A round through the chain.
func sever(at: Vector2) -> void:
	loose = true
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
