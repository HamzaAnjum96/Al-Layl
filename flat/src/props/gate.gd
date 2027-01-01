extends Node2D
## The gate and the load that holds it open, one at each end of a rope. Cut
## the rope anywhere and both come down.
const Sheet := preload("res://src/paint/sheet.gd")
const Wares := preload("res://src/props/wares.gd")
const Cord := preload("res://src/props/cord.gd")
const Strand := preload("res://src/props/strand.gd")
const WHEEL := Vector2(1453., 96.)
const MOUTH := Vector2(1531., 63.)
const ROUND := 14.
const KNOT := 206.
const GROUND := 757.
const FALL := 1700.
const DROP := 268.

signal landed(what: String, at: Vector2)

var grille: Node2D             # stands in the doorway, below in the picture
var cut := false
var shut := false
var shake := 0.
var load_at := Vector2(WHEEL.x - ROUND, KNOT)
var down := false

var _drop := 0.
var _fall := 0.
var _v := 0.
var _gate_v := 0.
var _angle := 0.
var _spin := 0.
var _rest := 0.
var _hop := 0.
var _wheel: Sheet
var _knot: Sheet
var _rope := Cord.new(5.2, 8.)
var _load := Node2D.new()
var _slings: Array[Cord] = []
var _ends: Array = []


func _init() -> void:
	grille = Sheet.new(Wares.grille())
	for i in 2:
		_ends.append(Strand.new(Cord.new(5.2, 8.)))
	add_child(_load)
	for i in 2:
		_slings.append(Cord.new(3.8, 6.4))
		_load.add_child(_slings[i])
	_load.add_child(Sheet.new(Wares.load_box()))
	for i in 2:
		_slings.append(Cord.new(4.4, 7.))
		_load.add_child(_slings[i + 2])
	# The rope runs in the groove, between the wheel's two cheeks.
	var wheel := Wares.wheel()
	for i in 3:
		var sheet := Sheet.new(wheel[i])
		sheet.position = WHEEL
		if i == 1:
			_wheel = sheet
			add_child(_rope)
			for e in _ends:
				add_child(e)
		add_child(sheet)
	_knot = Sheet.new(Wares.knot())
	_load.add_child(_knot)
	begin_round()


func begin_round() -> void:
	cut = false
	shut = false
	down = false
	shake = 0.
	_drop = 0.
	_fall = 0.
	_v = 0.
	_gate_v = 0.
	_angle = .012
	_spin = 0.
	_rest = 0.
	_hop = 0.
	_wheel.rotation = 0.
	_rope.visible = true
	for e in _ends:
		e.visible = false
	_place()


func simulate(dt: float, clock: float, wind: float) -> void:
	var left := dt
	while left > .0001:
		var h := minf(left, .012)
		left -= h
		if not cut:
			_spin += (-1700. / 190. * sin(_angle) - .5 * _spin + wind * .5 * (.6 + .4 * sin(clock * 1.3))) * h
			_angle += _spin * h
			continue
		_gate(h)
		_box(h)
	if cut:
		_wheel.rotation += dt * maxf(0., 9. - _rest * 7.)
	_place()
	if cut:
		_ends[0].advance(dt, MOUTH + Vector2(0., _drop))
		_ends[0].visible = _drop < 30. or _ends[0].at[_ends[0].at.size() - 1].x < 1500.
		_ends[1].advance(dt, load_at)


func _gate(h: float) -> void:
	if shut:
		return
	_gate_v += FALL * h
	_drop += _gate_v * h
	if _drop >= DROP:
		_drop = DROP
		if _gate_v > 200.:
			_gate_v *= -.10
			if not _landed_gate:
				_landed_gate = true
				landed.emit("gate", Vector2(1531., 340.))
		else:
			shut = true


var _landed_gate := false


func _box(h: float) -> void:
	if down:
		_rest += h
		return
	_v += FALL * h
	_fall += _v * h
	_angle = move_toward(_angle, 0., h * .4)
	var most := GROUND - 3. - Wares.LOAD.end.y - KNOT
	if _fall >= most:
		_fall = most
		if _v > 260.:
			_v *= -.13
			if _rest == 0.:
				landed.emit("crash", Vector2(load_at.x, GROUND))
			_rest += .001
		else:
			down = true


func _place() -> void:
	var from := Vector2(WHEEL.x - ROUND, WHEEL.y)
	var long := KNOT - WHEEL.y
	if not cut:
		load_at = from + Vector2(sin(_angle), cos(_angle)) * long
	else:
		load_at.y = KNOT + _fall
	_load.position = load_at
	_load.rotation = -_angle if not down else 0.
	grille.position = Vector2(shake * 1.6, _drop - DROP)
	if _rope.visible:
		var run := PackedVector2Array([MOUTH, Vector2(WHEEL.x + 6., WHEEL.y - ROUND + .6)])
		for i in 6:
			run.append(WHEEL + Vector2(0., -ROUND).rotated(-PI * .5 * i / 5.))
		run.append(load_at.lerp(from, .5))
		run.append(load_at)
		_rope.lay(run)
	# The slings go slack once the load is down.
	var slack := smoothstep(0., .22, _rest)
	var knot := Vector2(0., 0.).lerp(Vector2(7., Wares.LOAD.position.y - 4.), slack)
	var top := Wares.LOAD.position.y
	_knot.position = knot
	_knot.rotation = slack * 1.25
	var ends := [Vector2(-31., top + 1.), Vector2(37., top), Vector2(-18., top + 1.), Vector2(17., top + 1.)]
	for i in 4:
		var e: Vector2 = ends[i]
		var sag := Vector2(e.x * .32, -5.) * slack
		var run := PackedVector2Array([knot, knot.lerp(e, .5) + sag, e])
		if i > 1:
			run.append(Vector2(e.x, Wares.LOAD.end.y + 1.6))
		_slings[i].lay(run)


## "rope", "crate" or "metal", with the place the rope would part.
func hit(at: Vector2) -> String:
	if not cut:
		if at.distance_to(WHEEL) < 15.:
			return "metal"
		if _near(at, MOUTH, Vector2(WHEEL.x + 4., WHEEL.y - ROUND)) < 5.2 or _near(at, Vector2(WHEEL.x - ROUND, WHEEL.y), load_at) < 5.2:
			return "rope"
		var q := _load.transform.affine_inverse() * at
		if q.y > -6. and q.y < Wares.LOAD.position.y and absf(q.x) < 34. * q.y / Wares.LOAD.position.y + 4.:
			for e in [Vector2(-34., 55.), Vector2(34., 55.), Vector2(-17., 58.), Vector2(17., 58.)]:
				if _near(q, Vector2.ZERO, e) < 4.:
					return "rope"
	if Wares.LOAD.grow(2.).has_point(_load.transform.affine_inverse() * at):
		return "crate"
	return ""


static func _near(p: Vector2, a: Vector2, b: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)


func sever(at: Vector2) -> void:
	if cut:
		return
	cut = true
	_landed_gate = false
	_rope.visible = false
	var over := WHEEL + Vector2(0., -ROUND)
	var by_mouth := at.x > WHEEL.x + 4. and at.y < WHEEL.y
	var c := Geometry2D.get_closest_point_to_segment(at, MOUTH, over) if by_mouth else Geometry2D.get_closest_point_to_segment(at, load_at, Vector2(load_at.x, WHEEL.y))
	_ends[0].start(MOUTH, c if by_mouth else over, Vector2(1.6, -1.8))
	_ends[1].start(load_at, c if not by_mouth else over, Vector2(-1.4, -2.2))
	for e in _ends:
		e.visible = true


func shove(from_left := true) -> void:
	if not cut:
		_spin += .34 if from_left else -.34


## How high the load hangs over the ground, for its shadow.
func height() -> float:
	return GROUND - (load_at.y + Wares.LOAD.end.y)
