extends Node2D
## The silk merchant's hanging panels. Wind, holes in the fringe, pick and
## hem embroidery all use the same eight cross sections of each strip.
const Breeze := preload("res://src/air/breeze.gd")
const COUNT := 7
const ROWS := 8
const DECK := 684.
const FLIGHT := 1.52
const INDIGO := Color("291235")
const ROSE := Color("e64247")
const GOLD := Color("f9b761")
const AMBER := Color("d97446")
const STITCH := Color("ffda86")

class Strip:
	var cut := -1.
	var hand := 0.
	var center := PackedVector2Array()
	var edge := PackedVector2Array()
	var outline := PackedVector2Array()
	var sheen := PackedFloat32Array()

	func _init() -> void:
		center.resize(ROWS)
		edge.resize(ROWS)
		outline.resize(ROWS * 2)
		sheen.resize(ROWS)

	func point(row: int, x: float) -> Vector2:
		return center[row] + edge[row] * x


var strips: Array[Strip] = []
var _time := 0.
var _mesh := PackedVector2Array()
var _tones := PackedColorArray()
var _faces := PackedInt32Array()


func _init() -> void:
	# One indexed draw per panel. Four columns across the silk plus
	# two rows each for the bright hem and inset rhombus.
	_mesh.resize(ROWS * 4 + 8)
	_tones.resize(_mesh.size())
	for j in ROWS - 1:
		for i in 3:
			var k := j * 4 + i
			_faces.append_array(PackedInt32Array([k,k+1,k+4, k+4,k+1,k+5]))
	for k in [ROWS * 4, ROWS * 4 + 4]:
		_faces.append_array(PackedInt32Array([k,k+1,k+2, k,k+2,k+3]))
	for i in COUNT:
		strips.append(Strip.new())
	begin_round()


func begin_round() -> void:
	for strip in strips:
		strip.cut = -1.
		strip.hand = 0.
	render_world(0., Vector2.ZERO)


func resolve_shot(at: Vector2) -> String:
	for i in range(COUNT - 1, -1, -1):
		var strip := strips[i]
		if Geometry2D.is_point_in_polygon(at, strip.outline):
			if strip.cut < 0.:
				strip.cut = _time
				strip.hand = 1. if at.x > strip.center[3].x else -1.
			return "rope"
	return ""


func render_world(t: float, _drift: Vector2) -> void:
	_time = t
	for i in COUNT:
		_fold(strips[i], -43. + 31. * i, t)
	queue_redraw()


func _fold(strip: Strip, x: float, t: float) -> void:
	var age := 0. if strip.cut < 0. else clampf(t - strip.cut, 0., FLIGHT)
	var u := age / FLIGHT
	var loose := smoothstep(0., .24, age)
	var rest := smoothstep(.88, 1., u)
	var air := loose * (1. - rest)
	if rest >= 1.:
		t = strip.cut + FLIGHT
	var wind := Breeze.pulse(t, x)
	var drift := Breeze.displacement(t, age, x)
	var phase := 5.8 * t + .042 * x
	var turn := air * (.55 * strip.hand + .93 * sin(age * 6. + .05 * x))
	var contact := Vector2(x, 347. + .132 * x)
	contact.x += 33. * drift * loose + 9. * air * sin(phase)
	contact.y = lerpf(contact.y, DECK - 5., u * u * (2. - u))
	for j in ROWS:
		var v := float(j) / (ROWS - 1)
		var ripple := sin(phase - 4. * v)
		var flutter := (wind + .18) * (4. * ripple - 6.) * v * v
		var bend := flutter + air * 6. * sin(phase - 5.7 * v) * v
		var y := v * (43. - wind * (2. + ripple))
		var axis := Vector2(1., .132 - .16 * ripple * v).rotated(turn)
		var width := (15.2 - 1.6 * v + v * ripple) * (1. - .25 * air)
		var mid := Vector2(bend, y).rotated(turn)
		# The wet hem gathers first. Keep a small rumple in the pile.
		mid = mid.lerp(Vector2(-13. * v, 4. * v + .32 * sin(v * 9.)), rest)
		axis = axis.lerp(Vector2(1., .055), rest)
		if j == ROWS - 1:
			width *= .21
		strip.center[j] = contact + mid
		strip.edge[j] = axis * width
		strip.outline[j] = strip.point(j, -1.)
		strip.outline[2 * ROWS - 1 - j] = strip.point(j, 1.)
		strip.sheen[j] = clampf(.5 + .37 * ripple + .14 * v, .02, 1.)


func _draw() -> void:
	for i in COUNT:
		var strip := strips[i]
		# Short contact shadow cast to the left of the gold seam.
		if strip.cut < 0. or _time - strip.cut >= FLIGHT:
			draw_set_transform(Vector2(-4., 4.) if strip.cut < 0. else Vector2(0., 1.5))
			draw_colored_polygon(strip.outline, Color("0908239f"))
			draw_set_transform(Vector2.ZERO)
		var dye := ROSE if i % 2 == 0 else Color("a63062")
		var seam := PackedVector2Array()
		for j in ROWS:
			var a := strip.sheen[j]
			var k := j * 4
			# A broad illuminated fold and its narrow dark return.
			_mesh[k] = strip.point(j, -1.)
			_mesh[k+1] = strip.point(j, -.45)
			_mesh[k+2] = strip.point(j, .7)
			_mesh[k+3] = strip.point(j, 1.)
			_tones[k] = INDIGO.lerp(dye, .29 * a)
			_tones[k+1] = INDIGO.lerp(dye, .32 + .5 * a)
			_tones[k+2] = INDIGO.lerp(dye, .18 * a)
			_tones[k+3] = INDIGO.lerp(dye, .62 + .36 * a)
			seam.append(strip.point(j, .88))
		var hem := ROWS * 4
		_mesh[hem] = strip.point(5, -1.)
		_mesh[hem+1] = strip.point(5, 1.)
		_mesh[hem+2] = strip.point(6, 1.)
		_mesh[hem+3] = strip.point(6, -1.)
		_tones[hem] = GOLD
		_tones[hem+1] = STITCH
		_tones[hem+2] = AMBER.lerp(STITCH, strip.sheen[6])
		_tones[hem+3] = AMBER
		_mesh[hem+4] = strip.point(2, 0.)
		_mesh[hem+5] = strip.point(3, .25)
		_mesh[hem+6] = strip.point(4, 0.)
		_mesh[hem+7] = strip.point(3, -.25)
		_tones[hem+4] = GOLD
		_tones[hem+5] = STITCH
		_tones[hem+6] = AMBER
		_tones[hem+7] = STITCH.lerp(AMBER, strip.sheen[3])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _faces, _mesh, _tones)
		draw_polyline(seam, AMBER, .87, true)
		draw_polyline(PackedVector2Array([
			strip.point(1, 0.), strip.point(3, .49), strip.point(5, 0.),
			strip.point(3, -.49), strip.point(1, 0.)
		]), GOLD, 1.16, true)
		draw_circle(strip.center[ROWS - 1], 1.68, GOLD, true, -1., true)
