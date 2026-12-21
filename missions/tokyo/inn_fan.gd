extends Node2D
## A folding screen behind the stage. Individual lacquer ribs turn about
## one brass pivot so the painting remains attached as the silk bunches up.
const LEAVES := 20
const PIVOT := Vector2(1223., 334.)
const RADIUS := 62.
const ARC := 2.88
const STEP := ARC / LEAVES
var _blades: Array[Node2D] = []
var _rivet := Rivet.new()
var _start := INF
var _side := 1.


func _ready() -> void:
	for i in LEAVES:
		var blade := Leaf.new()
		blade.index = i
		_blades.append(blade)
		add_child(blade)
	add_child(_rivet)
	reset()


func reset() -> void:
	_start = INF
	position = PIVOT
	rotation = 0.
	for i in LEAVES:
		_blades[i].rotation = _angle(i)


func _angle(i: int) -> float:
	return STEP * (i + .5) - ARC * .5


func light(key: float) -> void:
	modulate = Color(.16, .24, .47).lerp(Color.WHITE, key)


func strike(at: Vector2, clock: float) -> bool:
	if is_finite(_start):
		return false
	var d := at - PIVOT
	if d.length_squared() > RADIUS * RADIUS or d.y > -absf(d.x) * .13:
		return false
	_start = clock
	_side = -1. if d.x > 0. else 1.
	return true


func present(t: float) -> void:
	if not is_finite(_start):
		return
	var age := maxf(t - _start, 0.)
	# The pin comes free first. The outer rib catches on the low stage
	# and the rest of the leaves settle against it in a travelling wave.
	var flight := minf(age / .52, 1.)
	var bounce := smoothstep(.52, .64, age) - smoothstep(.64, .85, age)
	position = PIVOT + Vector2(-_side * 15. * flight, 41. * flight * flight - 6. * bounce)
	rotation = _side * (1.53 * smoothstep(.13, .53, age) - .12 * bounce)
	for i in LEAVES:
		var initial := _angle(i)
		var delay := .049 * (1.47 + _side * initial)
		var fold := smoothstep(.01, .364, age - delay)
		_blades[i].rotation = initial * (1. - .97 * fold + .027 * bounce)


class Rivet:
	extends "res://missions/tokyo/inn_plane.gd"

	func _paint_plane() -> void:
		dot("210c21", 0., 0., 5.)
		dot("a53b38", 0., -.3, 4.3)
		dot("ffc768", 0., -.6, 3.5)
		dot("471331", 0., -.4, 2.7)
		dot("ed8756", 0., 0., 1.3)
		dot("ffedbe", -1., -2.9, .8)


class Leaf:
	extends "res://missions/tokyo/inn_plane.gd"
	var index: int

	# Cut each painted strip along the radial pleats. Heights refer to
	# the unfolded painting, measured upward from the brass pin.
	func _height(angle: float) -> Vector2:
		# Intersect the radial paper crease with each straight flank.
		var rise := cos(angle)
		var run := sin(angle)
		var side := signf(run + .13)
		var ridge := (43. - 5. * side) / (rise + side * run)
		var foothill := 16. + 4.2 * cos(angle * 8.) + 1.3 * sin(angle * 9.)
		var top := maxf(foothill, ridge)
		var cap := minf(top, (31. - 3. * cos(angle * 19.)) / rise)
		return Vector2(top, cap)

	func _paint_plane() -> void:
		var angle := (index + .5) * STEP - ARC * .5
		var left := Vector2.UP.rotated(-STEP * .51)
		var right := Vector2.UP.rotated(STEP * .51)
		var ridge_a := _height(angle - STEP * .5)
		var ridge_b := _height(angle + STEP * .5)
		var shade := .23 if index % 2 else 0.
		var a := left * ridge_a.x
		var b := right * ridge_b.x
		var c := left * ridge_a.y
		var d := right * ridge_b.y
		var start := 14.
		var sky := Color("991139").darkened(shade)
		var haze := Color("fc7964").darkened(shade)
		shade_shape(PackedVector2Array([left*RADIUS, right*RADIUS, b, a]),
				PackedColorArray([sky, sky, haze, haze]))
		# Indigo and plum foot of Fuji with a broken line of gold snow.
		var dusk := Color("421339").darkened(shade)
		var blue := Color("190f2e").darkened(shade)
		shade_shape(PackedVector2Array([c, d, right*4., left*4.]),
				PackedColorArray([dusk, dusk, blue, blue]))
		if a != c or b != d:
			var crest := PackedVector2Array([a, b])
			if d != b:
				crest.append(d)
			if a != c:
				crest.append(c)
			fill_shape(crest, Color("ffcf9f").darkened(shade))
		l("ffcc865b", [a.x,a.y,b.x,b.y], .75)
		var strip := left * (RADIUS - .4)
		l("430f2d89", [0,0,strip.x,strip.y], .83)
		var rib := left * start
		l("d57240", [0,0,rib.x,rib.y], 1.3)
		l("eb8a60", [0,0,rib.x,rib.y], .51)
		for r: float in [19., 55., 60.7]:
			var u := left * r
			var v := right * r
			l("dd9248", [u.x,u.y,v.x,v.y], .8 if r > 59. else .36)
		dot("e99751", .1, -58., .72)
		if index % 2 == 0:
			p("e07052", [-1.7,-52., 0.,-54., 1.7,-52., 0.,-50.])
