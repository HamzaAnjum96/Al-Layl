extends RefCounted
## A flat thing with corners, knocked about by gravity. It turns on whichever
## corner touches and comes to rest on an edge.
const FALL := 1650.

var node: Node2D
var hull := PackedVector2Array()    # round its middle
var mid := Vector2.ZERO             # that middle, in the drawing's own numbers
var at := Vector2.ZERO
var v := Vector2.ZERO
var turn := 0.
var roll := 0.
var floor_at := 750.
var ledge := Vector3.ZERO           # from x, to x, at y: a table top on the way
var bounce := .26
var grip := .5
var says := ""                      # the sound it makes when it lands
var kept := true                    # a prop goes back to its place, a scrap is thrown away
var still := false
var knocks := 0
var _spread := 100.
var _quiet := 0.


## `hull_` is in the numbers it's drawn in.
func _init(node_: Node2D, hull_: PackedVector2Array, floor_: float, says_ := "") -> void:
	node = node_
	floor_at = floor_
	says = says_
	for p in hull_:
		mid += p / hull_.size()
	_spread = 0.
	for p in hull_:
		hull.append(p - mid)
		_spread += (p - mid).length_squared() * .45 / hull_.size()
	at = node.transform * mid
	turn = node.rotation


func throw(v_: Vector2, roll_: float) -> void:
	v = v_
	roll = roll_


## Returns how hard it knocked against something, in stage units a second.
func advance(dt: float) -> float:
	var hardest := 0.
	var left := dt
	while left > 0. and not still:
		var h := minf(left, .004)
		left -= h
		v.y += FALL * h
		at += v * h
		turn += roll * h
		hardest = maxf(hardest, _land())
	_quiet = _quiet + dt if v.length_squared() + roll * roll * _spread < 420. else 0.
	if _quiet > .30:
		still = true
	node.position = at - mid.rotated(turn)
	node.rotation = turn
	if hardest > 130.:
		knocks += 1
	return hardest


func _land() -> float:
	var ground := floor_at
	if ledge.y > ledge.x and at.x > ledge.x and at.x < ledge.y and at.y < ledge.z + 6.:
		ground = ledge.z
	var r := Vector2(0., -INF)
	for c in hull:
		var q := c.rotated(turn)
		if q.y > r.y:
			r = q
	var deep := at.y + r.y - ground
	if deep <= 0.:
		return 0.
	at.y -= deep
	var down := v.y + roll * r.x
	if down <= 0.:
		return 0.
	var push := -(1. + (bounce if down > 90. else 0.)) * down / (1. + r.x * r.x / _spread)
	v.y += push
	roll += r.x * push / _spread
	var slide := v.x - roll * r.y
	var drag := clampf(-slide / (1. + r.y * r.y / _spread), push * grip, -push * grip)
	v.x += drag
	roll -= r.y * drag / _spread
	return down
