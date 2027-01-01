extends Node2D
## Whoever lives behind the bay window. A shape that crosses the lit openings
## now and then, and puts the lamp out when the street turns loud.
const Paper := preload("res://src/paint/paper.gd")
const Sheet := preload("res://src/paint/sheet.gd")
const Wall := preload("res://src/set/wall.gd")
const MIDDLE := 742.

var lit := true

var _who := Node2D.new()
var _front: Node2D
var _side: Node2D
var _arm: Node2D
var _dark: Node2D
var _x := 640.
var _goal := 640.
var _pause := 1.
var _pace := 21.
var _stride := 0.
var _way := 1.              # the way they're going
var _face := 1.             # -1 left, 0 towards the street, 1 right
var _raise := 0.
var _bow := 0.
var _alarm := -1.
var _out := 0.
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	add_child(Sheet.new(Wall.panes()))
	# They're only ever seen through the openings, never past the box.
	var room := Node2D.new()
	RenderingServer.canvas_item_set_custom_rect(room.get_canvas_item(), true, Rect2(689., 262., 107.4, 90.))
	RenderingServer.canvas_item_set_clip(room.get_canvas_item(), true)
	room.add_child(_who)
	add_child(room)
	var ink := Paper.tone("#2a1840")
	var p := Paper.new()
	p.shape(Paper.join([
		Paper.curve([-19., 60., -18.6, 30., -15., 19., -5.4, 13.6, -3.8, 9.], 4),
		Paper.curve([-3.8, 9., -7.8, 4., -8.6, -3.], 3), [-9.4, -4.6, -8.8, -9.4],
		Paper.curve([-8.8, -9.4, -5., -13.6, 1., -14.2, 6.6, -12., 9., -8.4], 3), [9.2, -4.2, 8.2, -3.],
		Paper.curve([8.2, -3., 7.4, 4., 3.8, 9.], 3), Paper.curve([3.8, 9., 5.6, 13.6, 15., 19., 18.6, 30., 19., 60.], 4)
	]), ink)
	_front = Sheet.new(p)
	_who.add_child(_front)
	p = Paper.new()
	p.shape(Paper.join([
		Paper.curve([-13.6, 60., -15., 34., -12.4, 20., -6.6, 13.], 4), Paper.curve([-6.6, 13., -6.4, 6., -8.4, 0., -9., -3.6], 3), [-10.4, -5., -10.2, -9.],
		Paper.curve([-10.2, -9., -6., -13.8, 0., -14.4, 6., -12.4, 8.6, -8.6], 3), [8.6, -5.2, 7.6, -4.4, 11., .8, 8.4, 1.8, 8.8, 4., 7.8, 5.],
		Paper.curve([7.8, 5., 8.4, 8.6, 6., 11.4, 3., 10.6], 3), Paper.curve([3., 10.6, 5., 15., 10.6, 22., 13., 36., 12.4, 60.], 4)
	]), ink)
	_side = Sheet.new(p)
	_who.add_child(_side)
	p = Paper.new()
	p.shape(Paper.join([Paper.curve([-3.6, 1., -3.8, -10., -3.2, -20.], 3), [-4.6, -25.4, -2., -31., 1.4, -31.4, 3.8, -28., 3., -21.], Paper.curve([3., -21., 4., -10., 3.8, 1.], 3)]), ink)
	_arm = Sheet.new(p)
	_arm.position = Vector2(14., 27.)
	_who.add_child(_arm)
	add_child(Sheet.new(Wall.screen()))
	add_child(Sheet.new(Wall.lattice()))
	_dark = Node2D.new()
	_dark.add_child(Sheet.new(Wall.panes(false)))
	_dark.add_child(Sheet.new(Wall.lattice(false)))
	add_child(_dark)
	begin_round()


func begin_round() -> void:
	_rng.seed = 11
	lit = true
	_x = 640.
	_goal = 640.
	_pause = 2.4
	_pace = 21.
	_way = 1.
	_face = 1.
	_raise = 0.
	_bow = 0.
	_alarm = -1.
	_out = 0.
	_show()


## Loud enough to come and see, and then to think better of it.
func alarm() -> void:
	if lit and _alarm < 0.:
		_alarm = 0.


## A round through one of the openings.
func hit(at: Vector2) -> bool:
	if not lit:
		return false
	for pane in Wall.openings():
		if Geometry2D.is_point_in_polygon(at, pane):
			lit = false
			return true
	return false


func advance(dt: float) -> void:
	if _alarm >= 0.:
		_alarm += dt
		_goal = MIDDLE + 5.
		_pace = 74.
		_pause = 0.
		if absf(_x - _goal) < 1. and _alarm > .9:
			_bow = minf(1., _bow + dt * 4.)
			if _bow >= 1.:
				_raise = minf(1., _raise + dt * 3.)
			if _raise >= 1. and lit:
				lit = false
	var going := false
	if _pause > 0.:
		_pause -= dt
		if _pause <= 0.:
			_goal = [640., 704., 744., 782., 846.][_rng.randi_range(0, 4)]
	else:
		var left := _goal - _x
		going = absf(left) > .1
		if going:
			_way = signf(left)
			# They slow down as they get there.
			var by := minf(_pace * dt * clampf(absf(left) / 9., .25, 1.), absf(left))
			_x += by * _way
			_stride += by
		elif _alarm < 0.:
			_pause = _rng.randf_range(1.6, 4.2)
	_face = move_toward(_face, _way if going and absf(_goal - _x) > 6. else 0., dt * 5.)
	_out = move_toward(_out, 0. if lit else 1., dt * 14.)
	_show()


func _show() -> void:
	var sway := sin(_stride * .17)
	_who.position = Vector2(_x, 311. - 1.4 * absf(sway) + 3. * smoothstep(0., 1., _bow))
	_who.rotation = .02 * sway + .05 * smoothstep(0., 1., _bow)
	_who.visible = _out < 1. and _x > 660. and _x < 826.
	# A turn goes edge on, like a card.
	var turned := absf(_face)
	_side.visible = turned > .5
	_front.visible = not _side.visible
	_side.scale.x = signf(_face) * remap(turned, .5, 1., .66, 1.)
	_front.scale.x = remap(turned, 0., .5, 1., .78)
	_arm.visible = _front.visible
	_arm.rotation = lerpf(PI - .1, .30, smoothstep(0., 1., _raise))
	_dark.visible = _out > 0.
	_dark.modulate.a = _out
