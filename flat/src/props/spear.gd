extends Node2D
## A pole and a point, laid through a fist.
const Sheet := preload("res://src/paint/sheet.gd")
const Wares := preload("res://src/props/wares.gd")
const Cord := preload("res://src/props/cord.gd")
const LONG := 306.

var _pole := Cord.new(6., 0., Color("#20297a"), Color("#0d1238"))
var _point := Sheet.new(Wares.spearhead())


func _init() -> void:
	add_child(_pole)
	add_child(_point)


## `below` is how much of it shows under the hand.
func lay(palm: Vector2, tilt: float, below: float) -> void:
	var up := Vector2.UP.rotated(tilt)
	var top := palm + up * (LONG - below)
	_pole.lay(PackedVector2Array([palm - up * below, top]))
	_point.position = top
	_point.rotation = tilt
