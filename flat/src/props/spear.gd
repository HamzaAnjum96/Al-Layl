extends Node2D
## A pole and a point, laid through a fist. Let go of, it topples over.
const Sheet := preload("res://src/paint/sheet.gd")
const Wares := preload("res://src/props/wares.gd")
const Cord := preload("res://src/props/cord.gd")
const LONG := 306.
const TOPPLE := 1.5 * 1650. / LONG

var loose := false
var butt := Vector2.ZERO
var angle := 0.
var rang := 0               # how many times it has struck the ground

var _pole := Cord.new(6., 0., Color("#20297a"), Color("#0d1238"))
var _point := Sheet.new(Wares.spearhead())
var _spin := 0.
var _v := Vector2.ZERO


func _init() -> void:
	add_child(_pole)
	add_child(_point)


## `below` is how much of it shows under the hand.
func lay(palm: Vector2, tilt: float, below: float) -> void:
	butt = palm - Vector2.UP.rotated(tilt) * below
	angle = tilt
	_show()


func tip() -> Vector2:
	return butt + Vector2.UP.rotated(angle) * LONG


func drop(way: float) -> void:
	loose = true
	rang = 0
	_spin = .9 * way
	_v = Vector2(24. * way, 0.)


func hold() -> void:
	loose = false
	rang = 0


func advance(dt: float, ground: float) -> void:
	if not loose:
		return
	butt.y = minf(ground, butt.y + 700. * dt)
	butt += _v * dt
	_v *= exp(-2.5 * dt)
	_spin += TOPPLE * sin(angle) * dt
	angle += _spin * dt
	var flat := PI * .5 - .012
	if absf(angle) > flat:
		angle = flat * signf(angle)
		if absf(_spin) > .5:
			rang += 1
			_spin *= -.22
		else:
			_spin = 0.
	_show()


func _show() -> void:
	var top := butt + Vector2.UP.rotated(angle) * LONG
	_pole.lay(PackedVector2Array([butt, top]))
	_point.position = top
	_point.rotation = angle
