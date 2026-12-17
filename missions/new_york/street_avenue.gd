extends "res://src/batch/plane.gd"
## Street level from the East River railing to the near traffic lane.
## Fixed world coordinates keep the flags and aggregate stable under zoom.
const PAVING := preload("res://missions/new_york/street_avenue.gdshader")
const BANK_END := 431.
const POSTS := [41., 135., 228., 321., 415.]
const STEAM := Vector2(1000., 844.)
const LAMPS := [555., 806., 1118., 1385.]
const IRON := [-27., -6., 34., -6., 28., 6., -35., 6.]
var marquee := 1.
var blade := 1.
var dark_lamps := -1
var _wet := ShaderMaterial.new()
var _pavement := Polygon2D.new()

var _scuffs := PackedVector2Array()


func reset() -> void:
	_scuffs.clear()
	queue_redraw()


func _ready() -> void:
	_wet.shader = PAVING
	_pavement.material = _wet
	_pavement.polygon = pts([0, 746, 530, 747, 1434, 756, 1600, 754, 1600, 901, 0, 901])
	_pavement.show_behind_parent = true
	add_child(_pavement)
	light(1., 1., 0)


func light(b: float, m: float, mask: int) -> void:
	blade = b
	marquee = m
	dark_lamps = mask
	var active := Vector4.ZERO
	for i in 4:
		active[i] = float(mask >= 0 and not mask & (1 << i)) if mask >= 0 else blade
	_wet.set_shader_parameter("lamps", active)
	_wet.set_shader_parameter("lobby", marquee)
	_wet.set_shader_parameter("hotel", float(b > .0 or m > .0))
	queue_redraw()


func present(_t: float, flash: float) -> void:
	_wet.set_shader_parameter("lightning", flash)


func spill(x: float) -> float:
	var power := marquee * (1. - smoothstep(16., 191., absf(x - 963.)))
	for i in 4:
		if dark_lamps < 0 or not dark_lamps & (1 << i):
			power = maxf(power, .8 * (1. - smoothstep(2., 37., absf(x - LAMPS[i]))))
	return power


func strike(at: Vector2) -> String:
	if Geometry2D.is_point_in_polygon(at, _pavement.polygon):
		return "stone"
	if at.x >= 0. and at.x < BANK_END:
		var y := at.y - at.x * .004
		if y >= 730. and y < 747.:
			return "stone"
		if _on_iron(at.x, y):
			_scuffs.append(at)
			queue_redraw()
			return "metal"
	return ""


func _on_iron(x: float, y: float) -> bool:
	if y < 680. or y > 730.:
		return false
	for post in POSTS:
		if absf(x - post) < (7. if y < 693. or y > 721. else 4.):
			return true
	return absf(y - 690.) < 2.5 or absf(y - 714.) < 1.9


func _embankment() -> void:
	# A cool strip of coping and an iron guard rail separate the avenue
	# from the river. Keep the openings clear between the actual bars.
	var end := BANK_END
	g("343558", "151027", [0, 730, end, 730 + end * .004, end, 747, 0, 746])
	l("0a081e", [0, 732, end, 732 + end * .004], 2.2)
	l("7c88ab", [0, 730, end, 730 + end * .004], 1.37)
	for i in range(6):
		var x := 18. + 78. * i
		l("110d20", [x, 732 + x * .004, x, 746], 1.2)
		l("5c5473", [x + 1.2, 732 + x * .004, x + 1.2, 745], .67)
	for y in [690., 714.]:
		var w := 4.8 if y < 700. else 3.6
		l("080922", [0, y, end, y + end * .004], w)
		l("616b99", [0, y - w * .39, end, y + end * .004 - w * .39], .85)
		for x in [86., 174., 309., 391.]:
			l("aaa7b0", [x - 8, y + x * .004 - w * .39, x + 8, y + x * .004 - w * .39], .68)
	for x in POSTS:
		var z: float = x * .004
		g("232448", "080a21", [x - 5, 686 + z, x + 5, 686 + z, x + 5, 730 + z, x - 5, 730 + z], 0)
		box("585886", x - 4.4, 692 + z, 1.1, 31.)
		box("0a0a1e", x - 7, 722 + z, 14., 8.)
		box("2e2e4c", x - 7, 722 + z, 14., 1.5)
		box("0c0b23", x - 7, 682 + z, 14., 10.)
		p("464773", [x - 8, 682 + z, x - 5, 679 + z, x + 5, 679 + z, x + 8, 682 + z])
		box("9893a1", x - 5, 679 + z, 9., .9)
		box("915c57", x - 7, 685 + z, 14., 1.25)
		box("f2c98e", x - 5, 685 + z, 4., .86)
	for hit in _scuffs:
		l("f4ba83", [hit.x - 2, hit.y + 1, hit.x + 2, hit.y - 1], 1.)
		box("080714", hit.x - 1.2, hit.y - .8, 2.3, 1.6)


func _paint_plane() -> void:
	_embankment()
	# A small number of low-contrast edge marks, concentrated in the
	# gutter. The light pools in the shader carry most of the reflection.
	for i in 62:
		var x := fposmod(i * 1301.293 + sin(i * 3.2) * 37., 1600.)
		var y := (
			798.
			+ x * .004
			+ fposmod(i * 325.4 + cos(i * 3.7) * 77., 93.) * (.14 if i % 3 == 0 else 1.)
		)
		var w := 2. + 16. * absf(sin(i * 54.21))
		var warmth := spill(x)
		var tint := Color("6b85cc").lerp(Color("ffc878"), warmth)
		tint.a = .12 + .17 * absf(sin(i * 2.312)) + .16 * warmth
		p(tint, [x - w, y, x - w * .15, y - .57, x + w, y + .13, x + .14 * w, y + .41])
	# A narrow steam grate, tilted with the street, in a rain-cut iron rim.
	place(STEAM)
	p("080818", IRON)
	l("332334", [-36, 6, -28, -7, 36, -6, 29, 8, -36, 7], 2.)
	var copper := Color("797bb1").lerp(Color("f78e45"), marquee)
	l(copper, [-36, 6, -28, -6, 34, -6], 1.6)
	for j in 9:
		var x := -23. + j * 6.
		p("403345", [x - 6, 5, x, -5, x + 3, -5, x - 3, 5])
		l(copper, [x - 6, 4, x, -5], .72)
	l("140f23", [-35., 6., 30., 6.], 2.)
	l("4f517e", [-34., 8., 29., 8.], .92)
	l("d3804984", [-25., 7., 21., 7.], .64)
	place(Vector2.ZERO)
