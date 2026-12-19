extends "res://src/batch/plane.gd"
## A steam tug crossing the near channel, in front of the bridge piers.
## Hull, glass, lights and hits all ride on one rigid, clock-driven pose.
const Breeze = preload("res://src/air/breeze.gd")
const Air := preload("res://missions/new_york/skyline_air.gdshader")
const LIGHTS := [Vector2(26, -33), Vector2(-40, -17), Vector2(10, -46)]
const HULL := [-46, -12, -12, -11, 21, -12, 47, -16, 45, -8, 40, 0, -39, 0, -45, -6]
const PILOT := [5, -31, 29, -31, 29, -29, 27, -29, 27, -19, 7, -19, 7, -29, 5, -29]
const GLASS := [
	Rect2(8, -29, 3.6, 5.8),
	Rect2(12.6, -29, 3.6, 5.8),
	Rect2(17.2, -29, 3.6, 5.8),
	Rect2(22, -29, 3.9, 5.8)
]
const BULKHEAD := Rect2(-26, -20, 55, 10)
const STACK := Rect2(-13, -38, 9, 18)
const INK := "0c1330"
const LIMESTONE := "bdac91"
const GOLD := "ffcd7c"
const PORTS := [-21., -13.8, -6.6, .6, 7.8, 15.]
const RAIL := "35325d"
var _dead := 0
var _marks := PackedVector2Array()
var _hull := pts(HULL)
var _pilot := pts(PILOT)
var _smoke := ShaderMaterial.new()


func _ready() -> void:
	var smoke := Polygon2D.new()
	smoke.position = V(-8.5, -37.)
	smoke.polygon = pts([-120., -47., 7., -47., 7., -1., -120., -1.])
	_smoke.shader = Air
	_smoke.set_shader_parameter("funnel", true)
	smoke.material = _smoke
	add_child(smoke)


func reset() -> void:
	if _dead or not _marks.is_empty():
		_dead = 0
		_marks.clear()
		queue_redraw()


func sail(t: float, river: Vector2, flash: float) -> void:
	# Allow the entire beam, plume and wake to clear the widest gate
	# before wrapping. The hull stays on one lane throughout.
	var local := V(
		fposmod(675. + t * 21.5, 1220.) - 560., 680. + .41 * sin(2.17 * t) + .17 * cos(4.3 * t)
	)
	rotation = .012 * sin(2.17 * t + .94) + .004 * sin(4.32 * t)
	position = local + river
	visible = local.x > -495. and local.x < 602.
	_smoke.set_shader_parameter("wind", t)
	_smoke.set_shader_parameter("draft", Breeze.pulse(t - .67, local.x))
	self_modulate = Color(1. + flash * .39, 1. + flash * .49, 1. + flash * .7)


func wash(river: Vector2) -> Vector4:
	var local := position - river
	return Vector4(local.x, local.y, rotation, _dead)


func strike(at: Vector2) -> String:
	if not visible:
		return ""
	var q := transform.affine_inverse() * at
	if not Rect2(-47, -51, 96, 53).has_point(q):
		return ""
	for i in LIGHTS.size():
		if q.distance_squared_to(LIGHTS[i]) < 5.76:
			if _dead & (1 << i):
				return "metal"
			_dead |= 1 << i
			queue_redraw()
			return "lamp"
	if (
		not Geometry2D.is_point_in_polygon(q, _hull)
		and not Geometry2D.is_point_in_polygon(q, _pilot)
		and not BULKHEAD.has_point(q)
		and not STACK.has_point(q)
		and not Rect2(9.2, -48, 1.6, 18).has_point(q)
		and not Rect2(-41, -17, 2, 7).has_point(q)
	):
		return ""
	_marks.append(q)
	queue_redraw()
	return "glass" if _glazing(q) else "metal"


func _glazing(q: Vector2) -> bool:
	for x in PORTS:
		if q.distance_squared_to(V(x, -15.35)) < 1.84:
			return true
	for pane in GLASS:
		if pane.has_point(q):
			return true
	return false


# The standard feather is broad compared with the tiny gallery lights
# and tyre sidewalls at this distance. Keep their rims sharp at 4×.
func _disc(tint: String, x: float, y: float, r: float) -> void:
	var face := PackedVector2Array()
	for i in 20:
		face.append(V(x, y) + Vector2.from_angle(TAU * i / 20.) * r)
	fill_shape(face, Color(tint))


func _paint_plane() -> void:
	# Rigging silhouettes, round ventilator and soot-stained funnel.
	l(RAIL, [-41, -12, -40, -17, 9.8, -43, 38, -14], .67)
	box(INK, 9.32, -47., 1.37, 18.)
	box("becbe6", 9.32, -46., .44, 15.)
	box(INK, -40.65, -17., 1.3, 7.)
	for j in 4:
		box("7177a2", 8.95, -44. + 3. * j, 2.97, .43)
	g(INK, "4a4676", [-13, -38, -4, -38, -4, -19, -13, -19], 0)
	box("1f2456", -6.8, -38, 2.6, 18)
	box("7582bc", -5.18, -38, .7, 18)
	g("742640", "ee6445", [-13, -33, -4, -33, -4, -29, -13, -29], 0)
	box("bb4a4a", -5.81, -33, 1.81, 4.)
	box("efb973", -13, -29.5, 9., .62)
	for y in [-38., -35., -23.]:
		box(INK, -13.8, y, 10.6, 1.5)
		box("8898b9", -10.26, y, .6 - y * .178, .43)
	box("cfd6ed", -6.7, -38, 2.9, .67)
	p("c4a886", [-18, -19, -18, -24, -17, -26, -14.6, -26, -14.6, -22.8, -15.6, -22.8, -15.6, -19])
	box("653657", -15.6, -25.4, 1., 2.5)
	# Wheelhouse set back from the projecting boat deck.
	g("766483", LIMESTONE, [-25, -20, 28, -20, 28, -10, -25, -10], 0)
	box("413957", -26, -20, 9, 10)
	for i in PORTS.size():
		var x: float = PORTS[i]
		_disc("bd9d85", x, -15.1, 2.22)
		_disc(INK, x, -15.35, 2.05)
		_disc("e99863" if i % 3 else "414575", x, -15.31, 1.36)
		p(
			"fff1c5",
			[x - 1.09, -16.2, x - .51, -16.58, x + .37, -16.51, x + .18, -16.27, x - .59, -16.19]
		)
	box("7e5c61", 19., -18.46, 4.84, 7.)
	box("282048", 19.4, -18.3, 4.11, 6.95)
	box("5f434e", 19.82, -17.9, 3.27, 6.16)
	box("db9448", 20.1, -17.54, 2.63, 2.13)
	box("ffeec1", 20.48, -17.38, 2.25, .56)
	box("f9c589", 22.4, -14.52, .71, .44)
	box("3f3550", -26, -12.3, 54., .7)
	box(INK, -27.2, -20.6, 56.8, 2.2)
	box("beac9b", -27., -20.6, 55.8, .49)
	g("704057", "e98e49", [7, -30, 27, -30, 27, -20, 7, -20], 0)
	box("844059", 21, -29, 6, 8)
	box("544267", 7, -29, 1, 8)
	for pane in GLASS:
		var a: Vector2 = pane.position
		var b: Vector2 = pane.end
		box(INK, a.x - .41, a.y - .2, pane.size.x + .82, pane.size.y + .9)
		g("ffe393", "e78d48", [a.x, a.y, b.x, a.y, b.x, b.y, a.x, b.y])
		p("fff1bc9a", [a.x, a.y, b.x - .72, a.y, a.x, a.y + 4.])
		box("c7784695", a.x, a.y + 2., b.x - a.x, .46)
	glow(V(17, -25), 21., "ff913578", .61)
	box(INK, 5, -31, 24, 2.24)
	box("b1bad8", 5, -31, 24, .55)
	box("c2a385", 6, -22, 22, .61)
	# Low rail and bollards. The lower sheer line rises at the bow.
	for i in 8:
		var x := -37. + 10. * i
		box(INK, x, -15., .69, 4.73)
	box(RAIL, -37., -13.44, 71., .67)
	box("98848a", -37., -13.53, 71., .26)
	g("343357", "101237", HULL)
	p("131231", [-46, -12, -19, -11, -26, -4, -39, -2, -45, -6])
	g("8c3244", "341832", [-43, -4, 43, -4, 40, 0, -39, 0])
	g("594171", "121638", [37, -13.4, 47, -16, 45, -8, 40, 0, 35, 0], 0)
	l("11102d", [-46, -11, -12, -10, 21, -11, 46, -15], 2.12)
	l("c58d6e", [-45, -12, -12, -11, 21, -12, 46, -16], .86)
	l("a3c3e4", [24, -12.6, 46, -16], .9)
	l("c66d56", [-43, -4., 15, -4., 42, -6.1], .62)
	# Wet scuppers, abraded paint, rivets and a rope fender.
	for i in 14:
		var x := -40. + i * 6.07
		box("0c1331", x, -9., 1.6, .92)
		box("75697d", x, -8.36, 1.6, .27)
		box("906b70", x, -4.8, .58, .36)
		box("624961", x + 2.9, -4.8, .58, .36)
	for x in [-41., -27., -14., 11., 27.]:
		p("6c4b6459", [x, -9.4, x + 1.7, -9.24, x + .57, -4.1])
		box("131634", x + 1.65, -9.36, .31, 5.14)
	box("101330", -8.81, -9.71, 16.97, 2.72)
	box("b78867", -8.13, -9.66, 15.64, .32)
	box("8a614d", -8.13, -7.27, 15.64, .25)
	for i in range(-3, 4):
		var x := i * 1.77
		box("ce9b6c", x, -8.91, .43, 1.26)
		box("8b636a", x + .64, -8.91, .36, 1.26)
	# Dressed life ring. Four ties to its bracket.
	_disc(INK, -3.6, -13.25, 3.35)
	_disc("d64f32", -3.6, -13.33, 2.92)
	for i in 4:
		var v := Vector2.from_angle(PI * .5 * i + .41)
		var tip := v * 2.85 + V(-3.6, -13.33)
		var foot := v * 1.6 + V(-3.6, -13.33)
		var a := v.orthogonal() * .6
		fill_shape(PackedVector2Array([tip - a, tip + a, foot + a, foot - a]), Color("ffd393"))
	_disc("322641", -3.6, -13.33, 1.59)
	for x in [-32., -19., 22., 35.]:
		l(INK, [x, -12, x - 1, -6], .8)
		_disc("3f3555", x, -7.7, 3.63)
		_disc("0c102b", x, -7.59, 3.09)
		_disc("030d24", x, -7.63, 1.79)
		_disc("393455", x, -7.47, 1.24)
		p("88758a", [x - 2.43, -8.36, x - 1.9, -9.74, x - .9, -10.3, x - 1.71, -9.4])
		l("b3b6db", [x, -11.28, x + 1.31, -10.92], .42)
	box("090f2b", -46, -13, 2.5, 7)
	box("131539", 44, -17, 3.7, 8.5)
	box("a9add0", 44, -17, 3.6, .69)
	box("b0a586", 31, -19, 2, 5)
	box(INK, 30, -19, 4, 1)
	for i in LIGHTS.size():
		var point: Vector2 = LIGHTS[i]
		dot(INK, point.x, point.y, 2.12)
		if _dead & (1 << i):
			continue
		if i == 0:
			g("ffcb7936", "ffc56600", [26, -34, 124, -27, 111, 1, 26, -32], 0)
			g("ffedb83f", "ffc56600", [26, -34, 112, -19, 109, -6, 26, -32], 0)
			glow(V(54, -24), 58., "ffc56a2b", .28)
		var color := "ff623b" if i == 2 else "ffad54"
		glow(point, 18. if i == 0 else 9., Color(color, .79))
		glow(point, 5., Color(color, .9))
		dot("ff6461" if i == 2 else "fff4b7", point.x, point.y, 1.03)
	for q in _marks:
		_disc(INK, q.x, q.y, .7)
		if _glazing(q):
			l("e0f1ff", [q.x - 1., q.y + 1.5, q.x + 1., q.y - 1.6], .39)
			l("d1eaff", [q.x - 1., q.y - .7, q.x + 1., q.y + .75], .34)
		else:
			l("a39298", [q.x - .71, q.y + .61, q.x + .11, q.y + .84], .53)
