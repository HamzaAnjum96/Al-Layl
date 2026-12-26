extends Node2D
## A lantern on its chain. Wind and bullets swing it, and its light goes with it.
const Sheet := preload("res://src/paint/sheet.gd")
const Wares := preload("res://src/props/wares.gd")
const Cord := preload("res://src/props/cord.gd")
const FLAME := 92.

var lamp
var chain := 20.
var fit := 1.
var angle := 0.
var spin := 0.
var broken := false

var _cord: Cord
var _body := Node2D.new()
var _length := 100.


func _init(lamp_, pivot: Vector2, chain_: float, fit_: float, give: Vector4, warm: Vector4) -> void:
	lamp = lamp_
	position = pivot
	chain = chain_
	fit = fit_
	_length = chain + 86. * fit
	_cord = Cord.new(3.4 * fit, 5.5 * fit, Color("#6a3b52"), Color("#22163f"))
	add_child(_cord)
	add_child(_body)
	_body.scale = Vector2.ONE * fit
	for paper in Wares.lantern(give, warm):
		_body.add_child(Sheet.new(paper))
	begin_round()


func begin_round() -> void:
	angle = .035
	spin = 0.
	broken = false
	_hang()


func simulate(dt: float, clock: float, wind: float) -> void:
	var left := dt
	while left > 0.:
		var h := minf(left, .012)
		left -= h
		var pull := -1700. / _length * sin(angle) - .34 * spin
		pull += wind * (.5 + .22 * sin(clock * 1.9 + position.x))
		spin += pull * h
		angle += spin * h
	_hang()


func _hang() -> void:
	var down := Vector2(-sin(angle), cos(angle))
	_body.position = down * chain
	_body.rotation = angle * 1.06
	var ring := _body.position + _body.transform.basis_xform(Vector2(0., 11.))
	_cord.lay(PackedVector2Array([Vector2.ZERO, ring * .5, ring]))
	lamp.at = position + _body.transform * Vector2(0., FLAME)


## The lamp's outline, for hits.
func holds(at: Vector2) -> bool:
	var q := _body.transform.affine_inverse() * (at - position)
	if q.y < 24. or q.y > 122.:
		return false
	var half := lerpf(8., 31., smoothstep(28., 54., q.y)) if q.y < 56. else lerpf(29., 20., clampf((q.y - 56.) / 50., 0., 1.))
	return absf(q.x) < half + 1.5


func on_chain(at: Vector2) -> bool:
	return Geometry2D.get_closest_point_to_segment(at, position, position + _body.position).distance_to(at) < 5. * fit + 1.


## A round goes through the glass.
func strike(from_left := true) -> void:
	broken = true
	lamp.kill()
	spin += 3.1 if from_left else -3.1


## Where the glass is, for the shards.
func glass_at() -> Transform2D:
	return transform * _body.transform
