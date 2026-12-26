extends Node2D
## Spilt lamp oil: a low row of flat flames that eats itself up.
const Paper := preload("res://src/paint/paper.gd")
const Sheet := preload("res://src/paint/sheet.gd")

var burning := 0.
var _whole := 1.
var _wide := 30.
var _high := 30.
var _t := 0.
var _tongues: Array[Node2D] = []
var _pool: Node2D


func _init(count := 7) -> void:
	var p := Paper.new()
	p.shape(Paper.curve([-1., 0., -.62, -.13, 0., -.17, .64, -.12, 1., 0., .6, .13, 0., .17, -.6, .12], 3, true), Paper.tone("#e8662a"))
	p.shape(Paper.curve([-.66, 0., -.3, -.09, .3, -.09, .66, 0., .3, .09, -.3, .09], 3, true), Paper.tone("#ffb552"))
	_pool = Sheet.new(p)
	add_child(_pool)
	for i in count:
		# From the outside in, so the middle ones stand in front.
		var side := (1. if i % 2 == 0 else -1.) * (1. - float(i) / (count - 1)) * .86
		var node := Sheet.new(tongue())
		node.set_meta(&"side", side)
		add_child(node)
		_tongues.append(node)
	out()


## One flame of height 1 on its foot, leaning nowhere.
static func tongue() -> Paper:
	var p := Paper.new()
	p.shape(Paper.join([Paper.curve([0., -1., .10, -.72, .26, -.46, .30, -.20, .16, -.02], 4), Paper.curve([-.16, -.02, -.31, -.22, -.22, -.48, -.16, -.62, 0., -1.], 4)]), Paper.tone("#f07a2e"))
	p.shape(Paper.join([Paper.curve([.03, -.66, .12, -.44, .19, -.24, .10, -.03], 3), Paper.curve([-.10, -.03, -.20, -.22, -.10, -.42, .03, -.66], 3)]), Paper.tone("#ffd07a"))
	return p


func light(at: Vector2, seconds: float, wide: float, high: float) -> void:
	position = at
	burning = seconds
	_whole = seconds
	_wide = wide
	_high = high
	_t = 0.
	visible = true
	advance(0.)


func out() -> void:
	burning = 0.
	visible = false


func advance(dt: float) -> void:
	if burning <= 0.:
		return
	burning -= dt
	_t += dt
	if burning <= 0.:
		out()
		return
	# It runs out over the ground at once, then draws in from the edges.
	var spread := 1. - exp(-_t * 16.)
	var left := clampf(burning / _whole, 0., 1.)
	var draw := smoothstep(0., .75, left)
	_pool.scale = Vector2(_wide * spread * lerpf(.35, 1., draw), _wide * spread * lerpf(.35, 1., draw) * .9)
	for i in _tongues.size():
		var side: float = _tongues[i].get_meta(&"side")
		var beat := _t * (8.5 + i * 1.3) + i * 2.1
		var tall := .62 + .24 * sin(beat) + .20 * sin(beat * 1.73 + i)
		var mine := smoothstep(absf(side) * .62, absf(side) * .62 + .30, left)
		var h := _high * tall * mine * (1.25 - .55 * absf(side)) * minf(1., _t * 9.) * lerpf(.7, 1.35, exp(-_t * 3.))
		_tongues[i].position = Vector2(side * _wide * spread * lerpf(.4, 1., draw), 1.5 * (1. - absf(side)))
		_tongues[i].scale = Vector2(_wide * .52 * (.75 + .2 * sin(beat * .7)) * mine, maxf(.01, h))
		_tongues[i].skew = .30 * sin(beat * .61 + 1.) - side * .22
		_tongues[i].visible = mine > .01
