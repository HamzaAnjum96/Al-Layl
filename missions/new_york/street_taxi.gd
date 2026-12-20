extends "res://src/batch/plane.gd"
## The near wheels sit inside the wing cut-outs. Paint, broken glass and
## both headlamps follow the sprung body while the tyres stay on the road.
signal vented(kind: String, at: Vector2)
const P := preload("res://missions/new_york/projection.gd")
# Both axles share the depth of the outer lane at the tyre line. Keep the cab a
# rigid plane, including its headlight pools and independently sprung tyres.
const PARKED := Vector2(173., P.TYRE_LINE)
const Ink = preload("res://src/ink.gd")
const TEXT = preload("res://art/Text.ttf")
const COACH = preload("res://missions/new_york/taxi_coach.svg")
const LACQUER = preload("res://missions/new_york/taxi_coach.gdshader")
const TYRE = preload("res://missions/new_york/taxi_tyre.svg")
const FRAME := Rect2(-10., -87., 268., 88.)
const AXLE := -20.4
const REAR_LAMP := Vector2(3., -30.)
const WHEELS := [47., 184.]
const DROP := 6.5
const LENSES := [Vector2(210., -42.), Vector2(235., -44.)]
# Visible bars inside the chrome surround, above the registration plate.
const GRILLE := [Vector2(218, -48), Vector2(223, -53), Vector2(229, -51),
	Vector2(237, -26), Vector2(220, -23)]
const PLATE := Rect2(101., -94., 29., 12.)
# The base of the car stays horizontal when a tyre deflates. Paint the
# light on the ground in that frame so it can't tip up with the bonnet.
# One small, car-local mesh replaces a separate pass over the street.
const WET := preload("res://missions/new_york/taxi_rain.gdshader")
const Avenue := preload("res://missions/new_york/street_avenue.gd")

var lamp := true
var topper := true
var _dark := 0
var _tail := true
var _struck := Vector2(-1., -1.)
var _pierced := [Vector2.ZERO, Vector2.ZERO]
var _holes: Array[Vector2] = []
var _glint := Ink.new()
var _under := Ink.new()
var _coach := Sprite2D.new()
var _clearcoat := ShaderMaterial.new()
var _weather := Vector4(0., 0., 1., 1.)
var _mirror := Polygon2D.new()
var _pool := ShaderMaterial.new()
var _compression := Vector2.ZERO
var _emitter := Node2D.new()
var radiator := preload("res://missions/new_york/taxi_radiator.gd").new()
var _clock := 0.


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_glint.draw.connect(_paint_glint)
	add_child(_glint)
	_pool.shader = WET
	_pool.set_shader_parameter("coach", COACH)
	_pool.set_shader_parameter("tyre", TYRE)
	_pool.set_shader_parameter("grit", Avenue.aggregate())
	_pool.set_shader_parameter("parked", PARKED)
	_mirror.polygon = pts(
		[-40, -20, 211, -20, 211, -56, 510, -56, 510, 90, -40, 90]
	)
	_mirror.material = _pool
	_mirror.show_behind_parent = true
	add_child(_mirror)
	_under.show_behind_parent = true
	_under.draw.connect(_paint_axles)
	add_child(_under)
	_clearcoat.shader = LACQUER
	_coach.texture = COACH
	_coach.material = _clearcoat
	_coach.position = FRAME.get_center()
	_coach.scale = FRAME.size / COACH.get_size()
	_coach.show_behind_parent = true
	add_child(_coach)
	_update_lenses()
	_emitter.draw.connect(_exhaust)
	add_child(_emitter)
	add_child(radiator)


func reset() -> void:
	_dark = 0
	lamp = true
	topper = true
	_tail = true
	_compression = Vector2.ZERO
	_struck = Vector2(-1., -1.)
	_holes.clear()
	radiator.reset()
	_under.queue_redraw()
	queue_redraw()
	_update_lenses()


func is_flat(i: int) -> bool:
	return _struck[i] >= 0.


func _sag(age: float) -> float:
	# Air escapes before the chassis falls. The spring overshoots, rises and
	# settles without a timer that would keep moving while the game pauses.
	if age >= 1.08:
		return 1.
	var landing := maxf(0., age - .3)
	return smoothstep(.02, .36, age) + .23 * sin(landing * 18.) * exp(-5.7 * landing)


func tick(
	t: float, drift: Vector2, light: float, marquee := 1.,
	river_lamp := true, train := Vector4.ZERO, impact := Vector3(0., 0., -2.)
) -> void:
	_clock = t
	for i in 2:
		if not is_flat(i):
			continue
		var fall := _sag(t - _struck[i])
		if not is_equal_approx(_compression[i], fall):
			_compression[i] = fall
			_under.queue_redraw()
	_pool.set_shader_parameter("crush", _compression)
	_pool.set_shader_parameter("puncture", _struck)
	# Solve both axle heights together. Either tyre can go first. With two
	# punctures the cab sits level again, lower by the full suspension travel.
	var base := P.project(PARKED, drift)
	rotation = asin(DROP * (_compression.y - _compression.x) / (WHEELS[1] - WHEELS[0]))
	var pivot := V(WHEELS[0], 0.)
	position = base + pivot - pivot.rotated(rotation) + Vector2.DOWN * DROP * _compression.x
	_mirror.transform = transform.affine_inverse() * Transform2D(0., base)
	_weather = Vector4(t, light, marquee, float(river_lamp))
	# The wet side glass catches carriage windows while the elevated
	# line crosses. Both puddle and paint go cold just behind its tail.
	var distance := base.x + 113. - train.x
	var passing := 0.
	var glint := Vector3.ZERO
	if train.y > train.x:
		var tail := train.y - base.x - 113.
		passing = smoothstep(-58., 91., distance) * smoothstep(-60., 92., tail)
		# Separate the train's moving headlamp and red marker from the
		# passenger windows so a broken lens leaves the carriages intact.
		glint.x = train.z * (1. - smoothstep(3., 198., absf(distance + 41.)))
		glint.y = train.w * (1. - smoothstep(3., 152., absf(tail)))
	glint.z = float(topper)
	_clearcoat.set_shader_parameter("glint", glint)
	_pool.set_shader_parameter("marker", V(glint.x, glint.y))
	_pool.set_shader_parameter("weather", _weather)
	_pool.set_shader_parameter("impact", impact)
	_pool.set_shader_parameter("track", V(distance, passing))
	_pool.set_shader_parameter("sign_light", float(topper))
	_clearcoat.set_shader_parameter("weather", _weather)
	_clearcoat.set_shader_parameter("track", Vector3(distance, passing, drift.x))
	_clearcoat.set_shader_parameter("lean", rotation)
	_under.modulate = (
		Color(.48 + .33 * marquee + .16 * float(river_lamp), .62 + .32 * marquee, 1.)
		. lightened(.19 * light)
	)
	if radiator.born >= 0.:
		radiator.advance(t, _mirror.transform, lenses(), _weather, PARKED.x + radiator.breach.x)
	_glint.queue_redraw()
	_emitter.queue_redraw()


# Follow the painted roof, wings and bumper, leaving the sky above the bonnet
# and the gap below the running board clear for background hits.
func _coach_at(q: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(
		q,
		pts(
			[
				-6,
				-15,
				-5,
				-20,
				-1,
				-20,
				2,
				-30,
				6,
				-35,
				17,
				-43,
				25,
				-48,
				44,
				-71,
				56,
				-79,
				67,
				-81,
				93,
				-83,
				135,
				-83,
				152,
				-80,
				160,
				-75,
				177,
				-59,
				210,
				-59,
				223,
				-57,
				229,
				-52,
				245,
				-38,
				248,
				-25,
				251,
				-26,
				254,
				-19,
				229,
				-12,
				212,
				-10,
				164,
				-10,
				68,
				-8,
				23,
				-11,
				1,
				-12
			]
		)
	)


func _strike_tyre(q: Vector2, t: float) -> String:
	for i in 2:
		var hub := V(WHEELS[i], AXLE)
		var local := (q - hub).rotated(rotation)
		if local.y > -AXLE - DROP * _compression[i] + .35:
			continue
		# The curved skirts shield the top of the wheel.
		var crown := 8.7 if i == 0 else 16.4
		var arch := crown * sqrt(maxf(0., 1. - pow(local.x / 19.8, 2.)))
		var edge := 20.7 + _compression[i] * smoothstep(8., 14., local.y) * 1.9
		if local.y < -arch or (local / V(.94, 1.)).length() > edge:
			continue
		if is_flat(i):
			_holes.append(q)
			queue_redraw()
			return "metal"
		_struck[i] = t
		_pierced[i] = q
		queue_redraw()
		return "wheel"
	return ""


func strike(at: Vector2, t: float) -> String:
	var q := transform.affine_inverse() * at
	var wheel := _strike_tyre(q, t)
	if wheel != "":
		return wheel
	if _tail and q.distance_to(REAR_LAMP) < 4.6:
		_tail = false
		queue_redraw()
		_update_lenses()
		return "glass"
	if topper and PLATE.has_point(q):
		topper = false
		queue_redraw()
		return "glass"
	var beam := _strike_lens(q)
	if beam != "":
		return beam
	if _coach_at(q):
		_holes.append(q)
		queue_redraw()
		if radiator.born < 0. and Geometry2D.is_point_in_polygon(q, GRILLE):
			radiator.start(q, t)
			vented.emit("puncture", at)
			return "steam"
		return "glass" if q.y < -57. else "metal"
	return ""


func _strike_lens(q: Vector2) -> String:
	for i in LENSES.size():
		if q.distance_to(LENSES[i]) < 9.:
			if _dark & (1 << i):
				return "metal"
			_dark |= (1 << i)
			lamp = _dark < 3
			queue_redraw()
			_update_lenses()
			return "headlight"
	return ""


func _oval(col: String, x: float, y: float, a: float, b: float) -> void:
	var path := PackedVector2Array()
	for i in 42:
		path.append(Vector2.from_angle(i * TAU / 42.) * V(a, b) + V(x, y))
	fill_shape(path, Color(col))


func _paint_axles() -> void:
	# Far tyres and running gear behind the near wheels.
	for x in [80., 217.]:
		var y: float = -21. - DROP * _compression.x - (x - WHEELS[0]) * rotation
		_under.draw_circle(V(x, y), 18., Color("08081b"), true, -1., true)
		_under.draw_circle(V(x + 1., y - 1.), 11., Color("381d2f"), true, -1., true)
		_under.draw_circle(V(x + 1., y - 1.), 10., Color("0a0a20"), true, -1., true)
	_under.p("090919", [22, -26, 214, -31, 243, -17, 223, -10, 26, -9])
	for i in 2:
		_wheel_art(i)


func _paint_plane() -> void:
	_topper()
	_lights()
	_damage()


func _wheel_art(i: int) -> void:
	_under.draw_set_transform(V(WHEELS[i], AXLE), -rotation)
	var pressure_lost := _compression[i]
	if pressure_lost <= 0.:
		_under.draw_texture_rect(TYRE, Rect2(-22., -22., 48., 44.), false)
	else:
		# Deform the lower rubber, leaving the steel rim circular. The last
		# strip spreads against the pavement at the precise lost height.
		var xy := PackedVector2Array()
		var uv := PackedVector2Array()
		var tri := PackedInt32Array()
		for y in [-22., 8., 12., 16., 19., 20.4, 22.]:
			var slide := smoothstep(8., 20.4, y) * pressure_lost
			var edge: float = y - maxf(0., y - 9.) / 11.4 * DROP * pressure_lost
			var k := xy.size()
			xy.append(V(-22. - slide * 6., edge))
			xy.append(V(26. + slide * 6., edge))
			uv.append(V(0., (y + 22.) / 44.))
			uv.append(V(1., (y + 22.) / 44.))
			if k:
				tri.append_array(PackedInt32Array([k - 2, k, k - 1, k - 1, k, k + 1]))
		RenderingServer.canvas_item_add_triangle_array(
			_under.get_canvas_item(),
			tri,
			xy,
			PackedColorArray([Color.WHITE]),
			uv,
			PackedInt32Array(),
			PackedFloat32Array(),
			TYRE.get_rid()
		)
		var base := -AXLE - DROP * pressure_lost
		var w := 2. + 12. * pressure_lost
		_under.p(
			"08081a", [-w, base, -w - 1., base - 2., 0., base - 1., w + 2., base - 2.5, w, base]
		)
		_under.l("413852", [-w, base - .9, -w + 3., base - 2.4], .66)
	_under.draw_set_transform(Vector2.ZERO)


func _topper() -> void:
	if topper:
		p("452536", [96, -82, 100, -94, 123, -95, 130, -91, 134, -83])
		g("ffd984", "d57932", [98, -82, 101, -94, 124, -94, 127, -83])
		p("15122d", [99, -83, 102, -93, 123, -93, 125, -83])
		g("f89623", "9a3c22", [124, -93, 129, -90, 132, -83, 127, -83])
		l("fff0b9", [101, -94, 124, -94], .76)
		l("ffb557", [125, -93, 130, -90], .66)
		glow(V(114, -87), 30., "ffae4346", .48)
		place(V(112, -84.8), 0., V(.22, .22))
		draw_string(TEXT, V(-62, 0), "TAXI", HORIZONTAL_ALIGNMENT_CENTER, 124, 37, Color("ffe498"))
		place(Vector2.ZERO)
	else:
		p("432633", [98, -81, 101, -85, 108, -84, 116, -82, 126, -86, 132, -80])
		l("ffc572", [116, -82, 126, -86], .8)


func _lights() -> void:
	if _tail:
		_oval("d22c18", 3., -30, 3., 3.2)
		_oval("ffc580", 2., -31, 1.6, 1.6)
		glow(REAR_LAMP, 23., "ff443499")
	else:
		_oval("281020", 3., -30., 3., 3.2)
	for i in LENSES.size():
		var h: Vector2 = LENSES[i]
		_oval("161633", h.x - .55, h.y, 8.14, 8.73)
		_oval("b78463", h.x + .5, h.y - .44, 7.28, 8.14)
		_oval("f2c783", h.x + 1.08, h.y - .5, 6.81, 7.95)
		_oval("17122b", h.x + 1., h.y, 6.34, 7.33)
		if _dark & (1 << i):
			_oval("3b3141", h.x + 1., h.y, 5.54, 6.71)
			_oval("0a0b21", h.x + 1., h.y, 3.6, 4.15)
			for j in 5:
				var axis := Vector2.from_angle(j * 1.2566 + i * 2.)
				var p1 := h + V(1., 0.) + V(2.8, 3.) * axis
				var p2 := h + V(1., 0.) + V(5.8, 6.7) * axis.rotated(.24)
				l("957779", [p1.x, p1.y, p2.x, p2.y], .54)
			continue
		_oval("fc9c31", h.x + 1., h.y, 5.54, 6.71)
		_oval("fff09c", h.x + 1.1, h.y, 4.4, 5.42)
		glow(h, 47., "ff6d13a2")
		glow(h, 17., "ffb040a3")
		glass_glint(h, 66., "ffd381c1")
		_oval("fffbe0", h.x + 1.2, h.y, 3.78, 4.84)
		# The beam behind the body meets this short glint at the lens edge.
		g(
			"fff3ae50",
			"ffc45900",
			[h.x, h.y - 2, h.x + 78, h.y + 2, h.x + 57, h.y + 16, h.x, h.y + 3],
			0
		)
		glow(h + V(33., 12.), 62., "ff8b2132", .38)


func _damage() -> void:
	_flush()
	for at in _holes:
		if at.y < -57.:
			for i in 7:
				var dir := Vector2.from_angle(i * .9)
				draw_line(at, at + dir * (3. + sin(i * 4.)), Color("c6d6ff"), .52, true)
		_oval("e1aa77", at.x, at.y + .51, 2.25, 2.23)
		_oval("100e21", at.x, at.y, 2.03, 1.97)
		_flush()


func _paint_glint() -> void:
	var hotel := _weather.z
	var lamp_light := _weather.w
	var flash := _weather.y
	var swing := 2.6 * sin(_clock * .82) - rotation * 85.
	var flare := .72 + .28 * sin(_clock * 2.1)
	var gold := Color(1., .69, .35, lamp_light * flare * .92)
	var pearl := Color(1., .88, .65, hotel * (.86 + .14 * cos(_clock * 1.6)))
	_glint.glow(V(25, -42), 19., Color(gold, gold.a * .56), .73)
	_glint.glass_glint(V(25 + swing, -42), 32., gold)
	_glint.glass_glint(V(68 + swing, -82), 43., Color(gold, gold.a * .83))
	_glint.glow(V(171, -48), 21., Color(pearl, pearl.a * .51), .56)
	_glint.glass_glint(V(172 + swing, -48), 32., pearl)
	_glint.glass_glint(V(206 - swing, -57), 23., Color(pearl, pearl.a * .71))
	_glint.glass_glint(V(118 - swing, -12), 24., Color(pearl, pearl.a * .59))
	if flash > 0.:
		_glint.glow(V(107, -78), 103., Color(.68, .8, 1., flash * .57), .24)


func lenses() -> Vector2:
	return V(float((_dark & 1) == 0), float((_dark & 2) == 0))


func _update_lenses() -> void:
	var pair := lenses()
	_clearcoat.set_shader_parameter("beams", pair)
	_pool.set_shader_parameter(
		"lenses", Vector3(pair.x, pair.y, float(_tail))
	)


func _spray(i: int, age: float) -> void:
	# A quick jet escapes at the puncture, lifting rain off the sidewall.
	var origin: Vector2 = _pierced[i]
	var side := -1. if i == 0 else 1.
	for j in 8:
		var f := clampf((age - j * .048) / .46, 0., 1.)
		if f <= 0. or f >= 1.:
			continue
		var v := V(side * (31. + 16. * sin(j * 3.7)), -14. + 7. * cos(j * 12.1))
		var at := origin + v * f - V(f * f * 8., f * f * 6.)
		var w := 3. + f * 17.
		_emitter.draw_texture_rect(
			AURA,
			Rect2(at - V(w, .46 * w), V(w * 2., .92 * w)),
			false,
			Color(.81, .84, 1., .56 * (1. - f))
		)
		if f < .52:
			_emitter.draw_line(at, at + v * .13, Color(.84, .89, 1., .72 - f), .92, true)


func _exhaust() -> void:
	for i in 2:
		if is_flat(i) and _clock - _struck[i] < .9:
			_spray(i, _clock - _struck[i])
	for i in 4:
		var t := fposmod(_clock * .8 + i * .25, 1.)
		var x := -10. - t * 66.
		var y := -8. - 13. * t * t + sin(_clock * 3. - t * 4.) * 4.
		var w := 13. + 43. * t
		_emitter.draw_texture_rect(
			AURA,
			Rect2(x - w, y - .47 * w, 2. * w, w * .95),
			false,
			Color(.49, .57, .77, .17 * (1. - t))
		)
