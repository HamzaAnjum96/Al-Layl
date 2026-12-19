extends Node2D
## The gallery shares its two planes with the courier. The stair rails are
## added by the stage after the actors have been placed between the plates.
const INK := preload("res://missions/tokyo/gallery_ink.gd")
const WET := preload("res://missions/tokyo/gallery.gdshader")
const GRAIN := preload("res://missions/new_york/street_avenue.gd")
const FRACTURE := preload("res://missions/new_york/fracture.gd")
const LANDINGS := [Vector2(945, 163), Vector2(945, 315), Vector2(945, 483), Vector2(876, 641)]
const SPILL := [Color("ffd590"), Color("ff6080"), Color("6df0ff"), Color("ff4350")]
var front := INK.new()
var signboard := preload("res://missions/tokyo/gallery_sign.gd").new()
var _back := INK.new()
var _spill := Vector4.ONE
var _incident := preload("res://missions/tokyo/inn_incident.gd").new()
var _light := ShaderMaterial.new()
var _bulbs := Vector4.ONE
var _fittings := Fittings.new()
var _marks := Node2D.new()
var _dents := PackedVector2Array()
var _glass := []


func _ready() -> void:
	front.foreground = true
	_light.shader = WET
	_light.set_shader_parameter("grain", GRAIN.aggregate())
	_light.set_shader_parameter("fixtures", PackedVector2Array(INK.LAMPS))
	for surface in [_back, front]:
		surface.material = _light
	for part in [_back, _fittings, signboard, _marks]:
		add_child(part)
	_marks.draw.connect(_damage)
	reset()


func reset() -> void:
	_bulbs = Vector4.ONE
	_dents.clear()
	_glass.clear()
	_marks.queue_redraw()
	signboard.reset()
	_refresh()
	present(0., Vector2.ZERO, false)


func _refresh() -> void:
	_light.set_shader_parameter("bulbs", _bulbs)
	_light.set_shader_parameter("bar", bar_light())
	_fittings.on = _bulbs
	_fittings.cut = signboard.cuts
	_fittings.queue_redraw()


func bar_light() -> Vector2:
	return signboard.position if signboard.lit else Vector2.ZERO


func present(t: float, _drift: Vector2, reduced: bool) -> void:
	signboard.present(t)
	_light.set_shader_parameter("bar", bar_light())
	_light.set_shader_parameter("seconds", 0. if reduced else t)


func neighbours(levels: Vector3, ramen: float, train := -1000., power := 1.) -> void:
	_light.set_shader_parameter("headlights", power)
	_light.set_shader_parameter("train", train)
	_spill = Vector4(levels.x, levels.y, levels.z, ramen)
	_light.set_shader_parameter("next_door", _spill)


func courier_light(at: Vector2) -> Color:
	var chest := at - Vector2(0., 47.)
	for i in INK.LAMPS.size():
		var ray: Vector2 = INK.LAMPS[i] - chest
		var direct := 1. - smoothstep(15., 122., ray.length())
		_incident.add(Color("ffbe63"), _bulbs[i] * 1.33 * direct, ray.x)
	# Rice-paper light leaks from the separate rooms behind the steps.
	for cell in INK.SCREENS:
		if cell[2] > 0:
			var pane: Rect2 = cell[0]
			var ray := pane.get_center() - chest
			var bounce := 1. - smoothstep(12., 103., ray.length())
			_incident.add(Color("ff9748"), .20 * cell[2] * bounce, ray.x)
	if signboard.lit:
		var ray := bar_light() - chest
		_incident.add(Color("ffe49c"), .91 * (1. - smoothstep(20., 138., ray.length())), ray.x)
	if at.x > 707.:
		for i in 4:
			var ray: Vector2 = LANDINGS[i] - chest
			_incident.add(SPILL[i], .81 * _spill[i] * (1. - smoothstep(4., 153., ray.length())), ray.x)
	return _incident.sample(Color("303f73"))


func cut_feed() -> void:
	_bulbs = Vector4.ZERO
	_refresh()


func strike(at: Vector2) -> String:
	if at.x < 475. or at.x > 917. or at.y > 766.:
		return ""
	var hit := signboard.strike(at)
	if not hit.is_empty():
		_refresh()
		return hit
	for i in INK.LAMPS.size():
		var off: Vector2 = at - INK.LAMPS[i]
		if absf(off.x) < 11. and absf(off.y) < 16.:
			if _bulbs[i] == 0.:
				return "metal"
			_bulbs[i] = 0.
			_refresh()
			return "lamp"
	return _structure(at)


func _structure(at: Vector2) -> String:
	for piece in INK.STEPS:
		var a: Vector2 = piece[0]
		var b: Vector2 = piece[1]
		if at.x < minf(a.x, b.x) - 2. or at.x > maxf(a.x, b.x) + 2.:
			continue
		var u := (at.x - a.x) / (b.x - a.x)
		var rise := lerpf(a.y, b.y, u) - at.y
		var spacing := roundf(absf(a.x - b.x) / 9.8)
		var bar := absf(u * spacing - roundf(u * spacing)) < .17
		if (
			rise >= -15.
			and rise <= 37.
			and (bar or rise < 3. or absf(rise - 10.) < 1.6 or rise > 32.)
		):
			return "metal"
	for screen in INK.SCREENS:
		if screen[0].has_point(at):
			_glass.append(FRACTURE.new(at, hash(at)))
			_marks.queue_redraw()
			return "glass"
	var roof := 54. if at.x >= 774 else 94. if at.x >= 638 else 187. if at.x >= 527. else 368.
	if at.y < roof or at.x < 493.:
		return ""
	_dents.append(at)
	_marks.queue_redraw()
	if at.y > 741. or absf(at.x - 788.) < 4. or absf(at.x - 622.) < 4.:
		return "metal"
	return "wood"


func _damage() -> void:
	for hole in _glass:
		hole.paint(_marks.get_canvas_item(), .7, .28)
	for at in _dents:
		_marks.draw_circle(at + Vector2.DOWN * .6, 2.5, Color("ba7a58"), true, -1, true)
		_marks.draw_circle(at, 2.1, Color("0a081c"), true, -1, true)


class Fittings:
	extends "res://src/batch/plane.gd"
	var on := Vector4.ONE
	var cut := PackedFloat64Array()

	func _paint_plane() -> void:
		for j in 4:
			_lamp(INK.LAMPS[j], on[j] > 0.)
		for i in 2:
			var x := 564 + i * 32
			var end := 545 if cut[i] == INF else 518
			box("090820", x - 4, 503, 8, 9)
			box("aa775e", x - 3, 505, 1.2, 7)
			l("080921", [x, 508, x, end], 3.3)
			for y in range(512, end, 6):
				box("221328", x - 2, y, 4, 4)
				box("b68268", x - 1.8, y, 1.1, 3)

	func _lamp(at: Vector2, lit: bool) -> void:
		place(at)
		l("0a0a24", [0, -14, 0, -22, -17, -22], 2.2)
		l("9c6556", [-17, -23, -1, -23], .8)
		p("110c21", [-10, -13, -5, -19, 4, -19, 10, -13])
		box("5e2933", -11, -14, 22, 3)
		var a := "ea5c29" if lit else "151329"
		var b := "fff59f" if lit else "432336"
		g(a, b, [-9, -11, 9, -11, 6, 12, -6, 12])
		if lit:
			g("ff9f30", "fffcd2", [-6, -10, 6, -10, 4, 10, -4, 10])
		for i in [-1, 1]:
			l("1f1020", [9 * i, -11, 6 * i, 12], 1.6)
			l("9a432b", [5 * i, -11, 3 * i, 12], .7)
		box("271128", -8, 11, 16, 2.8)
		box("8f4944", -8, 11, 16, .86)
		p("141029", [-5, 14, 5, 14, 0, 20])
		if lit:
			glow(Vector2.ZERO, 36, "ff7f2965", 1.2)
			glow(Vector2.ZERO, 15, "ffebb893", 1.41)
		else:
			p("0b0b20", [-8, -6, 2, 0, 7, -4, 4, 9, -3, 11])
		place(Vector2.ZERO)
