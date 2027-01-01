extends Node2D
## The far rampart, seen through the arch at the end of the balcony, and the man
## who walks it. He keeps to his own wall. A shot sends him down behind it.
const Paper := preload("res://src/paint/paper.gd")
const Sheet := preload("res://src/paint/sheet.gd")
const Balcony := preload("res://src/set/balcony.gd")
const WALL := 162.          # the top of his wall
const LEFT := 911.
const RIGHT := 1004.
const SIZE := 1.62

var down := false           # hurt

var _who := Node2D.new()
var _spear: Node2D
var _x := RIGHT
var _goal := RIGHT
var _pause := 1.
var _stride := 0.
var _face := -1.
var _way := -1.
var _low := 0.              # 1 is out of sight behind the wall
var _hide := 0.
var _fall := 0.
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	add_child(Sheet.new(_sky()))
	add_child(_who)
	_spear = Sheet.new(_pole())
	_who.add_child(_spear)
	_who.add_child(Sheet.new(_man()))
	add_child(Sheet.new(_wall()))
	begin_round()


func begin_round() -> void:
	_rng.seed = 5
	down = false
	_x = RIGHT
	_goal = 959.
	_pause = 3.5
	_stride = 0.
	_face = -1.
	_way = -1.
	_low = 0.
	_hide = 0.
	_fall = 0.
	_show()


func alarm() -> void:
	if not down:
		_hide = 2.6


## A round through the arch that finds him.
func hit(at: Vector2) -> bool:
	if down or _low > .6:
		return false
	var q := _who.transform.affine_inverse() * at
	if absf(q.x) > 6. or q.y > 2. or q.y < -21.:
		return false
	down = true
	return true


func advance(dt: float) -> void:
	if down:
		_fall = minf(1., _fall + dt / .5)
		_show()
		return
	_hide = maxf(0., _hide - dt)
	# Down fast, up again a little at a time.
	_low = move_toward(_low, 1. if _hide > 0. else 0., dt * (5.5 if _hide > 0. else .8))
	var going := false
	if _hide > 0. or _low > 0.:
		pass
	elif _pause > 0.:
		_pause -= dt
		if _pause <= 0.:
			_goal = [LEFT, 946., 964., RIGHT][_rng.randi_range(0, 3)]
	else:
		var left := _goal - _x
		going = absf(left) > .1
		if going:
			_way = signf(left)
			var by := minf(10.5 * dt * clampf(absf(left) / 5., .3, 1.), absf(left))
			_x += by * _way
			_stride += by
		else:
			_pause = _rng.randf_range(2., 5.5)
	_face = move_toward(_face, _way, dt * 4.)
	_show()


func _show() -> void:
	var step := sin(_stride * .42)
	var gone := smoothstep(0., 1., _low) * 44. + _fall * _fall * 52.
	_who.position = Vector2(_x + 7. * _fall, WALL + .5 - 1.1 * absf(step) + gone)
	_who.rotation = .025 * step + .5 * smoothstep(0., 1., _fall) + .10 * _low
	# A turn goes edge on, like a card.
	_who.scale = Vector2(SIZE * signf(_face + .001) * lerpf(.55, 1., absf(_face)), SIZE)
	_spear.rotation = .03 * sin(_stride * .42 + .8) - .7 * smoothstep(0., 1., _fall)


static func _sky() -> Paper:
	var p := Paper.new()
	p.shape([918, 76, 1000, 76, 1000, 176, 918, 176], Paper.ramp(Paper.tone("#2740b2"), Paper.tone("#3c56cf"), 0., 84., 0., 158.))
	p.shape([918, 140, 934, 140, 934, 133, 945, 133, 945, 144, 960, 143, 960, 176, 918, 176], Paper.tone("#2c43b0"))
	p.shape([969, 128, 1000, 126, 1000, 176, 969, 176], Paper.ramp(Paper.tone("#2a3fa6"), Paper.tone("#253792"), 0., 128., 0., 164.))
	p.shape([969, 128, 971, 127.9, 971, 176, 969, 176], Paper.tone("#5069d6"))
	return p


## The moon comes over the top of it and leaves the foot of it dark.
static func _wall() -> Paper:
	var p := Paper.new()
	p.shape([914, 162, 1004, 160, 1004, 376, 914, 376], Paper.ramp(Paper.tone("#253690"), Paper.tone("#1c2674"), 0., 165., 0., 290.))
	p.shape([914, 206, 949, 205, 962, 240, 962, 376, 914, 376], Paper.tone("#1c2777"))
	p.shape([914, 162, 1004, 160, 1004, 161.6, 914, 163.6], Paper.tone("#5a70dc"))
	return p


static func _pole() -> Paper:
	var p := Paper.new()
	p.shape([8.4, 2, 9.2, 2, 11.9, -21, 11.3, -21], Paper.tone("#0e1444"))
	p.shape([12.1, -26, 13, -22.6, 11.9, -20.4, 10.5, -22.8], Paper.tone("#101748"))
	return p


## From the belt up; the wall has the rest. Facing right, on its own belt.
static func _man() -> Paper:
	var p := Paper.new()
	var dark := Paper.tone("#0d133e")
	var cloth := Paper.tone("#17205e")
	var mantle := Paper.tone("#2a3690")
	# The far arm goes out to the spear.
	p.shape([3.4, -9.6, 5.1, -8.4, 5.9, -3.6, 8.9, -5.8, 9.9, -4.2, 5.8, .2, 4., -.4], dark)
	p.shape([8.2, -6.2, 10., -6.4, 10.4, -4.4, 8.8, -3.6], dark)
	p.shape([-5.4, 1.5, 5., 1.5, 4.9, -3., 4.4, -9.4, 1.4, -11.4, -2.6, -11.4, -6.8, -10.2], cloth)
	p.shape([-7.5, -10.5, -1.9, -12.2, .9, -7.8, 1.6, -11.8, 4.2, -10.2, 4.7, -6., 1.8, -1.6, -3.4, -6.8], mantle)
	p.shape([-1.9, -12.2, 1.6, -11.8, .9, -7.8], dark)
	# The near one is on his hip.
	p.shape([-7.4, -10.2, -4.8, -8.6, -7., -3.2, -2.8, 1.2, -4.4, 2.4, -9.6, -3.], dark)
	p.shape(Paper.join([[-1.7, -11.4, -1.5, -14.], Paper.curve([-1.5, -14., -2.5, -16., -1.8, -18.4, .4, -19.2, 2.4, -18.4, 3., -16.6], 3), [3.2, -14.9, 2.3, -13.3, 1.2, -13.6, 1.2, -11.2]]), Paper.tone("#0a0f30"))
	p.shape([-4.4, -18.6, 3.9, -21.8, 3.2, -18., -2.7, -16.], Paper.tone("#222c7c"))
	p.shape([-4.4, -18.6, 3.9, -21.8, 3.7, -20.8, -4., -17.8], Paper.tone("#3a48a8"))
	return p
