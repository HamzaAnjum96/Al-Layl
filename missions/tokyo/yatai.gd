extends "res://src/batch/plane.gd"
## The cook stands between the recess and the bar. The mat, stools and
## counter guests have the same contact line on the pavement.
signal spill(at: Vector2)
signal broth(at: Vector2)
const Cel = preload("res://missions/tokyo/cast_ink.gd")
const Breeze = preload("res://src/air/breeze.gd")
const FIXTURES := preload("res://missions/tokyo/district_goods.gd")
const WET := preload("res://missions/tokyo/yatai.gdshader")
const INK := "0b0a20"
const BLADE := Rect2(854, 578, 46, 126)
const FAN := Vector2(1236, 659)
const PANEL := Rect2(1254, 641, 32, 39)
const Fracture = preload("res://missions/new_york/fracture.gd")
var _panel_crack: Fracture
var _panel_gone := false
const POTS := [1359, 1537]
const POT := Rect2(1068, 686, 28, 19)
const DOWNLIGHTS := [1018, 1138, 1258]
const BOWLS := [1055, 1124, 1169, 1262]
const DINING := [1020, 1170, 1290]
const VACANT := [1092, 1232]
const BIKE := Rect2(856, 701, 113, 68)
var front := Board.new()
var turntable := preload("res://missions/tokyo/turntable.gd").new()
var ramen := 1.
var counter := Vector3.ONE
const Porcelain = preload("res://missions/tokyo/porcelain.gd")
var _settings: Array[Porcelain] = []
var _fractured: Array[int] = []
var _chipped := {}
var _scars := PackedVector2Array()
var _houseware := Board.new()
var _burner := INF
var _runoff := Runoff.new()
var _topple := PackedFloat64Array([INF, INF])
var _seats: Array[Board] = []
var _contacts: Array[Board] = []
var rung_at := Vector3(-INF, -INF, -INF)
var _sign := Board.new()
var _props := FIXTURES.new()
var _steam := ShaderMaterial.new()
var _bowls := ShaderMaterial.new()
var _spilled := Vector2(INF, INF)
var _fan := Board.new()
var _bicycle := Board.new()
var _time := 0.
var _cut := INF
var _bike_hit := INF
var _wheels: Array[int] = []
var _fan_angle := 0.
var _planters: Array[Board] = []
var _pot_cracks := PackedFloat64Array([INF, INF])
var noren := preload("res://missions/tokyo/noren.gd").new()
var _pin := Vector2.ZERO
var _light := ShaderMaterial.new()
var _incident := preload("res://missions/tokyo/inn_incident.gd").new()
var _bar := ShaderMaterial.new()
var _leather := ShaderMaterial.new()


class Board:
	extends "res://src/batch/plane.gd"
	var paint_board: Callable

	func _paint_plane() -> void:
		paint_board.call(self)


func _ready() -> void:
	_light.shader = WET
	_light.set_shader_parameter("fan_at", FAN)
	_bar.shader = WET
	_bar.set_shader_parameter("outside", true)
	material = _light
	front.material = _bar
	front.paint_board = _counter
	_sign.paint_board = _blade
	_bicycle.paint_board = _cycle
	_fan.paint_board = _fan_blades
	_fan.position = FAN
	add_child(_fan)
	_houseware.paint_board = _utensils
	_houseware.material = _bar
	front.add_child(noren)
	front.add_child(_houseware)
	front.add_child(_runoff)
	for x in BOWLS:
		var setting := Porcelain.new()
		setting.material = _bar
		setting.hide()
		_settings.append(setting)
		front.add_child(setting)
	_leather.shader = WET
	_leather.set_shader_parameter("outside", true)
	_leather.set_shader_parameter("furniture", true)
	# Contact ink stays on the pavement. Only the two empty seats can tip.
	var grounded := Board.new()
	grounded.paint_board = _occupied_feet
	front.add_child(grounded)
	for i in VACANT.size():
		var contact := Board.new()
		contact.paint_board = _footing.bind(0)
		contact.position = V(VACANT[i], 0)
		_contacts.append(contact)
		front.add_child(contact)
	var taken := Board.new()
	taken.paint_board = _occupied
	taken.material = _leather
	front.add_child(taken)
	for x in VACANT:
		var seat := Board.new()
		seat.paint_board = _stool.bind(x)
		seat.material = _leather
		_seats.append(seat)
		front.add_child(seat)
	front.add_child(_sign)
	front.add_child(turntable)
	front.add_child(_bicycle)
	for i in POTS.size():
		var pot := Board.new()
		pot.paint_board = _plant.bind(i)
		pot.position = Vector2(POTS[i], 764)
		pot.scale = Vector2.ONE * (.78 if i == 0 else 1.)
		_planters.append(pot)
		front.add_child(pot)
	# A released can travels in front of the planters.
	front.add_child(_props)
	var steam := Polygon2D.new()
	steam.polygon = pts([-64, 0, 59, 0, 59, -92, -64, -92])
	steam.position = V(1082, 686)
	_steam.shader = preload("res://missions/tokyo/yatai_vapour.gdshader")
	steam.material = _steam
	front.add_child(steam)
	_bowls.shader = _steam.shader
	_bowls.set_shader_parameter("serving", true)
	var wisps := Board.new()
	wisps.paint_board = _hot_bowls
	wisps.material = _bowls
	front.add_child(wisps)


func _hot_bowls(a: Board) -> void:
	for x in [BOWLS.front(), BOWLS.back()]:
		a.box("ffffff", x - 11., 663., 22., 31.)


func fixtures() -> Vector4:
	return _props.fixtures()


# Side of the key and its temperature follow the remaining fixtures.
func actor_light(at: Vector2) -> Color:
	var lamps := fixtures()
	for i in 3:
		var dx: float = DOWNLIGHTS[i] - at.x
		var reach := 1. - smoothstep(10., 122., absf(dx))
		_incident.add(Color("ffecae"), counter[i] * 1.26 * reach, dx)
	for i in 2:
		var dx: float = FIXTURES.LAMPS[i] - at.x
		var reach := 1. - smoothstep(10., 138., absf(dx))
		_incident.add(Color("ff6a29"), lamps[i] * .86 * reach, dx)
	var blade_dx := BLADE.get_center().x - at.x
	_incident.add(Color("ff455c"), .39 * ramen * (1. - smoothstep(5., 192., absf(blade_dx))), blade_dx)
	for i in 2:
		var dx: float = FIXTURES.SODA[i] + 30. - at.x
		var reach := 1. - smoothstep(10., 192., absf(dx))
		_incident.add(Color("5bccff"), lamps[2 + i] * .53 * reach, dx)
	if _burner == INF:
		var dx := POT.get_center().x - at.x
		_incident.add(Color("83baff"), .08 * (1. - smoothstep(0., 64., absf(dx))), dx)
	return _incident.sample()


func reset() -> void:
	rung_at = Vector3(-INF, -INF, -INF)
	counter = Vector3.ONE
	_burner = INF
	_runoff.hide()
	_fractured.clear()
	for setting in _settings:
		setting.started = INF
		setting.hide()
	_spilled = Vector2(INF, INF)
	if not _chipped.is_empty() or _panel_crack != null or _panel_gone:
		_panel_crack = null
		_panel_gone = false
		_chipped.clear()
		queue_redraw()
	_scars.clear()
	front.queue_redraw()
	_topple.fill(INF)
	_seat_angles(Vector4(1., 0., 1., 0.))
	_leather.set_shader_parameter("heels", Vector3.ONE)
	for i in _seats.size():
		_seats[i].transform = Transform2D.IDENTITY
		_contacts[i].position.x = VACANT[i]
		_contacts[i].scale.x = 1.
	_houseware.queue_redraw()
	_props.reset()
	turntable.reset()
	ramen = 1.
	_bike_hit = INF
	_wheels.clear()
	noren.reset()
	_pot_cracks.fill(INF)
	for plant in _planters:
		plant.rotation = 0.
		plant.queue_redraw()
	_cut = INF
	_fan_angle = 0.
	_sign.queue_redraw()
	_bicycle.queue_redraw()


# Sample after posing so the shadow under a raised elbow and the pool
# under a folded coat follow the same frame as bullet picks and mirrors.
func diner_shadows(cast: Array) -> void:
	var centers := Vector3.ZERO
	var elbows := Vector3.ZERO
	var pressure := Vector3.ZERO
	var hands := Vector3.ZERO
	var heights := Vector3.ZERO
	for i in DINING.size():
		var guest = cast[Cel.GUEST + i]
		var elbow: Vector2 = guest._bones[Cel.SLEEVE].origin
		centers[i] = guest.center().x
		var pinch: Vector2 = guest._bones[Cel.BACK_SLEEVE] * Vector2(0., 30.)
		hands[i] = pinch.x
		heights[i] = maxf(0., 703. - pinch.y)
		elbows[i] = elbow.x
		pressure[i] = 1. - smoothstep(2., 18., absf(elbow.y - 705.))
	_bar.set_shader_parameter("diners", centers)
	_bar.set_shader_parameter("elbows", elbows)
	_bar.set_shader_parameter("pressure", pressure)
	_bar.set_shader_parameter("hands", hands)
	_bar.set_shader_parameter("heights", heights)
	_leather.set_shader_parameter("diners", centers)


func present(t: float, drift: Vector2, reduced: bool) -> void:
	_time = t
	for setting in _settings:
		setting.present(t)
	var heat := 2. if reduced else t
	_props.present(t, drift, reduced)
	turntable.present(t, .25 * fixtures().y + .75 * counter.z)
	_props.counter_light(counter)
	_fan.modulate = Color("24224c").lerp(Color.WHITE, .11 * fixtures().y + .89 * counter.z)
	_runoff.modulate = Color("633871").lerp(Color.WHITE, .62 * counter.x + .38 * counter.y)
	for mat in [_light, _bar, _leather]:
		mat.set_shader_parameter("pan", drift)
		mat.set_shader_parameter("clock", heat)
		mat.set_shader_parameter("fixtures", fixtures())
		mat.set_shader_parameter("ramen", ramen)
		mat.set_shader_parameter("counter", counter)
		mat.set_shader_parameter("burner", float(_burner == INF))
	# The shoe hides the reflection on the brass while it rests on the
	# hoop. Lift the shadow with the recoil, including the held beat.
	var heels := Vector3.ONE
	for i in DINING.size():
		var age := t - rung_at[i]
		if age < .56:
			heels[i] += smoothstep(.24, .56, age) - smoothstep(.055, .19, age)
	_leather.set_shader_parameter("heels", heels)
	noren.present(t, counter, fixtures(), reduced)
	_steam.set_shader_parameter("clock", heat)
	var draft := Breeze.flow(heat, 1082.)
	_steam.set_shader_parameter("breeze", draft)
	_bowls.set_shader_parameter("clock", heat)
	_bowls.set_shader_parameter("breeze", draft)
	_bowls.set_shader_parameter("age", (Vector2(t, t) - _spilled).clampf(0., 1.))
	_steam.set_shader_parameter("drained", minf(3., maxf(0., t - _burner)))
	var lights := fixtures()
	var steam_light := .43 * counter.x + .50 * counter.y + .07 * lights.x
	_steam.set_shader_parameter("lamp", steam_light)
	var rim := Vector2(counter.x, counter.z) * .72 + Vector2.ONE * .17 * counter.y
	_bowls.set_shader_parameter("rim_light", rim + Vector2(lights.x, lights.y) * .11)
	# The bicycle faces the blade. The first planter catches the paper
	# lantern as well as the two refrigerated cabinets to its right.
	var night := Color("485593")
	_bicycle.self_modulate = night.lerp(Color.WHITE, .51 * ramen + .36 * lights.x + .13 * counter.x)
	_planters[0].self_modulate = night.lerp(Color.WHITE, .54 * lights.y + .29 * lights.z + .17 * counter.z)
	_planters[1].self_modulate = night.lerp(Color.WHITE, .19 * lights.z + .81 * lights.w)
	_steam.set_shader_parameter("vent", 1. - smoothstep(.0, 1.2, t - _cut))
	if _burner < INF:
		_runoff.present(t - _burner)
	for i in VACANT.size():
		if _topple[i] < INF:
			_tip(i, t - _topple[i])
	if t < _cut:
		_fan_angle = heat * 8.4
		_fan.rotation = _fan_angle
	else:
		var decay := clampf(t - _cut, 0., 1.2)
		_fan.rotation = _fan_angle + 8.4 * decay * (1. - .5 * decay / 1.2)
	if _topple[0] < INF or _topple[1] < INF:
		var a := _seats[0].transform.x
		var b := _seats[1].transform.x
		_seat_angles(Vector4(a.x, a.y, b.x, b.y))
	for i in _planters.size():
		if _pot_cracks[i] < INF:
			var dt := t - _pot_cracks[i]
			var angle := (1. if i == 0 else -1.) * minf(1.58, dt * dt * 11.)
			if dt > .38:
				angle *= 1. - .19 * absf(sin(19. * (dt - .38))) * exp(-9. * (dt - .38))
			_planters[i].rotation = angle
	if _bike_hit < INF:
		_bicycle.position = V(912, 765)
		_bicycle.rotation = -.052 * exp(-3.8 * (t - _bike_hit)) * sin(21. * (t - _bike_hit))
		_bicycle.scale.y = 1. - .054 * smoothstep(.0, .21, t - _bike_hit)
	else:
		_bicycle.position = V(912, 765)
		_bicycle.rotation = 0.
		_bicycle.scale = Vector2.ONE


func _seat_angles(axes: Vector4) -> void:
	_leather.set_shader_parameter("seats", axes)
	_bar.set_shader_parameter("seats", axes)


func strike(at: Vector2) -> String:
	if BLADE.has_point(at):
		if ramen == 0.:
			return "metal"
		ramen = 0.
		_pin = at
		_sign.queue_redraw()
		_bicycle.queue_redraw()
		return "neon"
	var sound := turntable.strike(at, _time)
	if not sound.is_empty():
		return sound
	var before := fixtures()
	var kind := _props.strike(at)
	if fixtures().z < before.z or fixtures().w < before.w:
		spill.emit(at)
	if not kind.is_empty():
		return kind
	for i in POTS.size():
		if _pot_cracks[i] == INF and Rect2(POTS[i] - 12, 741, 24, 23).has_point(at):
			_pot_cracks[i] = _time
			_planters[i].queue_redraw()
			return "pot"
	var hit := _wares(at)
	if hit.is_empty() and noren.strike(at):
		return "curtain"
	return _surfaces(at) if hit.is_empty() else hit


func _tip(i: int, age: float) -> void:
	# Pivot on a single foot. A seat bounces once against the pavement.
	var d := 1. if i == 0 else -1.
	var spin := 1.57 * minf(1., age * (1.35 + 2.65 * age))
	if age > .41:
		spin -= .20 * absf(sin(24. * (age - .41))) * exp(-9. * (age - .41))
	var anchor := V(VACANT[i] + d * 14., 765)
	_seats[i].transform = Transform2D(d * spin, anchor - anchor.rotated(d * spin))
	# As the far leg lifts, the footprint shrinks to the pivot. The seat's
	# edge lays down a longer shadow as it approaches the wet stones.
	var heel := 28. * smoothstep(.67, 1., cos(spin))
	var rim := 39. * smoothstep(.54, 1., sin(spin))
	_contacts[i].position.x = anchor.x + d * (rim - heel) * .5
	_contacts[i].scale.x = maxf(.23, (heel + rim) / 28.)


# Test in the stool's moving frame. A shot between the legs should leave
# a scar on the wood behind it instead of tipping the whole seat.
func _seat_hit(offset: Vector2) -> String:
	var x := absf(offset.x)
	var h := -offset.y
	if x > 16. or h < -1. or h > 41.:
		return ""
	if h >= 28. and x <= 14.:
		return "wood"
	if x < 13. and ((h >= 16.9 and h <= 20.4) or (h >= 21.2 and h <= 23.1)):
		return "metal"
	if absf(x - (14. - h * .15)) < 2. or (h > 4. and absf(x - (10.5 - h * .11)) < 1.5):
		return "wood"
	return ""


# The visible pot lip extends above the burner. The serving bowl loses
# its cover as soon as it breaks. Use these contours for both depth and hits.
func _stockpot(at: Vector2) -> bool:
	return (Rect2(1068, 684, 28, 3).has_point(at)
		or Rect2(1070, 682, 24, 2).has_point(at)
		or Rect2(1070, 687, 24, 14).has_point(at)
		or Rect2(1066, 691, 32, 2).has_point(at)
		or Rect2(1069, 701, 27, 3).has_point(at))


func _porcelain(x: int, at: Vector2) -> bool:
	if x in _fractured or at.y < 692. or at.y >= 704.:
		return false
	var half := 10.5 - 5.5 * smoothstep(695., 702., at.y)
	return absf(at.x - x) < half


func has_crockery_debris(at: Vector2) -> bool:
	for x in _fractured:
		if absf(at.x - x) <= 10.5 and at.y >= 692. and at.y < 704.:
			return true
	return false


func obscures_cook(at: Vector2) -> bool:
	return at.y >= 703. or noren.covers(at) or _stockpot(at) or _porcelain(BOWLS[1], at)


func _wares(at: Vector2) -> String:
	for i in DOWNLIGHTS.size():
		if absf(at.y - 591.) < 6. and absf(at.x - DOWNLIGHTS[i]) <= 43.:
			if counter[i] == 0.:
				return "metal"
			counter[i] = 0.
			_houseware.queue_redraw()
			return "lamp"
	for i in VACANT.size():
		var local := _seats[i].transform.affine_inverse() * at
		var material_hit := _seat_hit(local - V(VACANT[i], 765))
		if not material_hit.is_empty():
			_topple[i] = minf(_topple[i], _time)
			return material_hit
	# Cast picking already resolved any shoe in front of this point.
	# The occupied stool bears weight. Only a strike to its exposed
	# brass hoop makes the diner snatch that foot off the metal.
	for i in DINING.size():
		var surface := _seat_hit(at - V(DINING[i], 765))
		if surface.is_empty():
			continue
		if surface == "metal" and _time - rung_at[i] > .56:
			rung_at[i] = _time
		return surface
	if _stockpot(at):
		if _burner == INF:
			_burner = _time
			_runoff.show()
			_runoff.present(0.)
			_houseware.queue_redraw()
			broth.emit(at)
		return "metal"
	for x in BOWLS:
		if _porcelain(x, at):
			_fractured.append(x)
			var id := BOWLS.find(x)
			_settings[id].crack(x, id >= 2, at.x, _time)
			if x == BOWLS.front():
				_spilled.x = _time
			elif x == BOWLS.back():
				_spilled.y = _time
			_houseware.queue_redraw()
			return "pot"
	return ""


func _surfaces(at: Vector2) -> String:
	if at.distance_to(FAN) < 13.:
		_cut = minf(_cut, _time)
		return "metal"
	# Block the bottle shelf only while the frosted panel is in place.
	if not _panel_gone and PANEL.has_point(at):
		if _panel_crack == null:
			_panel_crack = Fracture.new(at, 4)
			for i in _panel_crack._vertices.size():
				var delta := (_panel_crack._vertices[i] - at) / Fracture.ASPECT
				_panel_crack._vertices[i] = (at + delta).clamp(PANEL.position, PANEL.end)
		else:
			_panel_gone = true
			_panel_crack = null
		queue_redraw()
		return "glass"
	if absf(at.x - FAN.x) <= 17. and absf(at.y - FAN.y) <= 17.:
		_scars.append(at)
		front.queue_redraw()
		return "metal"
	if BIKE.has_point(at):
		for x in [-32, 32]:
			if x not in _wheels and at.distance_to(V(912 + x, 744)) < 23.:
				_wheels.append(x)
				_bike_hit = minf(_bike_hit, _time)
				_bicycle.queue_redraw()
				return "wheel"
		return "metal"
	if Rect2(907, 558, 650, 26).has_point(at):
		return "metal"
	return _cabinet(at)


func _cabinet(at: Vector2) -> String:
	if not Rect2(910, 558, 650, 207).has_point(at):
		return ""
	for cabinet in [Vector3(982, 641, 64), Vector3(1199, 637, 95)]:
		var column := floori((at.x - cabinet.x - 3.) / 8.)
		if column < 0 or column >= floori(cabinet.z / 8.1):
			continue
		var row := 0 if at.y < cabinet.y + 21. else 1
		var base: float = cabinet.y + 20. + row * 23.
		var slot := Vector2(cabinet.x + 4. + column * 8., base)
		if at.y > base - 15. and at.y <= base and not _chipped.has(slot):
			_chipped[slot] = true
			queue_redraw()
			return "pot" if row == 0 and column % 4 < 2 else "glass"
	_scars.append(at)
	front.queue_redraw()
	return "paper" if Rect2(1048, 646, 145, 32).has_point(at) else "wood"


func _paint_plane() -> void:
	# Warmth behind occupants and cooler outer piers.
	box(INK, 910, 558, 650, 206)
	g("11142e", "261527", [916, 596, 1548, 596, 1548, 761, 916, 761])
	g("78211d", "ff9d35", [951, 605, 1337, 605, 1337, 701, 951, 701])
	g("2c1223", "ae3123", [959, 612, 1028, 616, 1028, 700, 959, 705], 0)
	g("ff9529", "862523", [1158, 632, 1328, 626, 1328, 700, 1158, 703], 0)
	p("291025", [947, 597, 1338, 597, 1338, 621, 1244, 645, 1065, 632, 1000, 658, 947, 662])
	# Shaded maple panels and a wall of shoji behind the cook.
	g("a63926", "ffdd80", [1034, 629, 1206, 629, 1218, 701, 1026, 701])
	_paper_landscape()
	for i in 11:
		var x := 1031. + i * 17.35
		box("4d1222a2", x + 2., 632, 2.9, 72)
		box("97311e", x, 632, 1.95, 72)
		box("ffb345", x + 2., 637, .9, 57)
	for y in [643, 659, 676, 691]:
		box("b23f20", 1032, y, 178, 1.4)
		box("ffce5d", 1032, y + 1, 176, .35)
	for x in [1031, 1083, 1152, 1204]:
		box("671622", x, 630, 5, 75)
		box("c94b28", x + 4, 633, 1.4, 71)
	p("ff953336", [1134, 636, 1208, 637, 1210, 691, 1093, 696])
	# Deep reveals and an offset edge of the small sliding window.
	p("45102499", [1118, 632, 1128, 632, 1148, 681, 1138, 681])
	box("601723", 1151, 637, 4, 43)
	box("ffab53", 1155, 637, .8, 43)
	box("521624", 1160, 634, 2.6, 48)
	box("46101d", 1150, 659, 4, 9)
	box("e37c39", 1153, 660, .7, 7)
	# A glazed crock of chopsticks and knives above the board.
	for i in 9:
		var x := 1178. + i * 1.24
		var y := 649. + fmod(2.4 * i, 5.)
		l("671923", [x + (i - 4) * 1.1, y, x, 677], 1.42)
		l("ffad57", [x + (i - 4) * 1.1 - .48, y, x - .48, 677], .51)
		box("712025", x + (i - 4) * 1.1 - 1., y, 2, 2)
	g("571426", "a0532a", [1174, 665, 1192, 665, 1191, 679, 1176, 679], 0)
	box("ffb448", 1174, 665, 18, 1.1)
	box("fccf64", 1189, 666, .82, 11)
	for i in 3:
		box("741927", 1178 + 3 * i, 668, 1.2, 7)

	_shelf(982, 641, 64)
	_shelf(1199, 637, 95)
	# Four order tickets clipped to a rail at different angles. Paper
	# curls cast shadows and carry a small red stamp under the writing.
	box("621021", 1044, 641, 39, 1.9)
	for i in 4:
		var x := 1047. + i * 8.
		var y := 642. + fmod(i * 5.4, 2.)
		var lean := sin(i * 2.3)
		var h := 19. + 2.8 * cos(i * 1.32)
		p("4a0719a2", [x + 1, y, x + 9, y, x + 11 - lean, y + h + 3, x + 3, y + h + 4])
		g("ab5429", "ffbe60", [x, y, x + 7, y, x + 7 - lean, y + h, x + lean, y + h - .34])
		l("ffcb60", [x + lean, y + h - .34, x + 7 - lean, y + h], .82)
		box("693323", x + 2, y - 2, 3, 2.5)
		box("ffa83d", x + 3, y - 1, 1., 1.)
		for j in 3:
			var top := y + 2. + 4. * j
			var u := x + .46 * lean * j
			box("672027", u + 1.5, top, 3.5, .9)
			box("7a211f", u + 2.3 + j * .31, top, .81, 2.66)
			l("962526", [u + 1.5, top + 1, u + 4, top + 2.6], .46)
		box("ac2822", x + 1.5, y + h - 3.9, 2.5, 2.1)
	# Mount the extractor between guests. The panel screens the busy
	# bottles behind the last guest, letting a dark cap read in profile.
	var x0 := FAN.x
	var y0 := FAN.y
	p("250d22b1", [x0-17,y0-17, x0+17,y0-17, x0+21,y0+19, x0-13,y0+20])
	g("341328", "722937", [x0-17,y0-17, x0+17,y0-17, x0+17,y0+17, x0-17,y0+17])
	g("4f2830", "b67547", [x0-15.8,y0-15.7, x0+15.8,y0-15.7, x0+15.8,y0+15.7, x0-15.8,y0+15.7], 0)
	box("ffcb79", x0-16, y0+15.5, 31, .76)
	box("ff9a56", x0+15.2, y0-15, .63, 30)
	for i in [-14, 14]:
		for j in [-14, 14]:
			box("2b162b", x0+i-1, y0+j-1, 2, 2)
			box("fea163", x0+i-.61, y0+j, 1.22, .65)
	dot("ffb169", x0+.48, y0+.35, 13.7)
	dot("381c29", x0, y0, 13.5)
	dot("15122a", x0, y0, 12.)
	for i in 8:
		var offset := -10.5 + i * 3.
		var half := sqrt(144. - offset * offset)
		box("a0574059", x0-half, y0+offset, half*2., .64)
	_glazed_panel()
	# Glazed far cabinet.
	g("93221b", "ffbb47", [1287, 625, 1327, 622, 1327, 699, 1287, 702])
	for i in 5:
		box("732322", 1288 + i * 8, 625, 1.7, 78)
	box("641227", 1285, 659, 47, 3)
	g("381323", "9a3020", [953, 681, 1320, 681, 1320, 705, 953, 705])
	box("5d221a", 1045, 679, 160, 2.)
	box("fa8a30", 1045, 680, 160, .68)
	for j in 17:
		box("3a0d2373", 984 + j * 19, 686, 1.6, 17)
	for base in [980, 1134, 1286]:
		g("8e301e", "4a091f", [base, 688, base + 29, 688, base + 26, 702, base + 2, 702], 0)
		box("c05926", base + 4, 689, 1.3, 10)
		box("ffb749", base + 24, 689, 1., 7)
		box("842217", base - 2, 687, 33, 1.8)
		box("feaa3c", base, 687, 30, .72)
	glow(V(1133, 669), 87, "ffb93765", .78)
	glow(V(1155, 701), 94, "ffcf5b4b", .42)
	glow(V(1021, 665), 75, "ff8c3248", .96)
	for x in DOWNLIGHTS:
		glow(V(x, 646), 69, "ffb12e3f", .86)
	# Shallow, bright kick from the lacquer behind the counter props.
	glow(V(1137, 701), 205, "ffb32953", .057)
	g("ffb02f00", "ffd65557", [971, 694, 1316, 694, 1316, 703, 971, 703])
	for x in [939, 1315]:
		g("3b1025", "c54828", [x, 615, x + 21, 615, x + 21, 727, x, 727], 0)
		box("ff882a", x + 19, 628, 1.4, 93)
		box("461624", x, 648, 4, 79)
	for i in 8:
		var x := 1305. + i * 6.5
		box("601525", x, 639, 3.8, 91)
		box("c55131", x + 3, 643, .65, 82)
	# Steel cooler recess and timber slats in the side entrance.
	g("0f0c25", "282a48", [1340, 594, 1523, 594, 1523, 760, 1340, 760])
	g("20203a", "212353", [1376, 604, 1517, 604, 1517, 712, 1376, 712])
	for i in 10:
		box("12142d", 1368., 605 + 5 * i, 161, 2.)
		box("393459", 1368., 608 + 5 * i, 161, .7)
	box("101028", 1374, 628, 141, 133)
	for i in 10:
		var x := 1518. + i * 4.
		box("160f27", x, 598, 2., 157)
		box("363154", x + 2., 598, .73, 157)
	p("381128", [911, 597, 946, 597, 946, 754, 911, 751])
	g("451230", "142345", [912, 598, 938, 598, 938, 752, 912, 752])
	for i in 5:
		box("120d25", 912 + 5 * i, 598, 3, 154)
		box("632a47", 914 + 5 * i, 598, 1, 154)
	# Small downlights under the eaves. These bloom through the curtain.
	for i in 8:
		var x := 962. + 57. * i
		glow(V(x, 608), 53, "ffa43877", .81)
	box("090c21", 910, 752, 650, 13)


# A two-colour mountain print on the backlit screen. The mullions and
# the serving hatch pass in front of it, keeping the cook in a clear pool.
func _paper_landscape() -> void:
	dot("ffdc87c5", 1121, 650, 11.7)
	p("ffedb8bb", [1083, 649, 1118, 647.4, 1129, 648.7, 1119, 649.2])
	p("ffb052be", [1116, 653, 1140, 651.4, 1160, 652, 1152, 653])
	g("5b2030fb", "d45d2b81", [1067, 672, 1106, 661, 1123, 655, 1135, 647, 1142, 647,
		1154, 656, 1172, 663, 1204, 668, 1204, 682, 1067, 682])
	p("fff1b4c6", [1121, 656, 1135, 647, 1142, 647, 1151, 654, 1143, 651,
		1144, 654, 1139, 651, 1135, 657, 1136, 651, 1129, 655, 1131, 652])
	p("60203686", [1142, 647, 1155, 656, 1171, 663, 1161, 665, 1144, 656])
	p("ffd982a7", [1129, 659, 1157, 656.6, 1172, 658, 1155, 658.7])
	p("652039b5", [1032, 663, 1069, 665, 1081, 669, 1094, 668, 1118, 674, 1133, 673,
		1146, 668, 1165, 666, 1181, 659, 1204, 651, 1204, 681, 1032, 681])
	p("59193088", [1095, 680, 1128, 677, 1141, 673, 1166, 671, 1183, 666, 1204, 663,
		1204, 680])
	for i in 4:
		var x := 1124. + i * 5.1
		box("ffca7d87", x, 667. - i, 16. - i * 1.8, .64)


func _glazed_panel() -> void:
	var a := PANEL.position
	var b := PANEL.end
	_panel_edge(a, b)
	if _panel_gone:
		p("fff0b5", [a.x,b.y, a.x,b.y-7, a.x+2,b.y-3, a.x+6,b.y-5, a.x+8,b.y])
		p("f6d6a2", [b.x-7,a.y, b.x,a.y, b.x,a.y+9, b.x-3,a.y+2, b.x-4,a.y+4])
		return
	g("783032f5", "ffb451f7", [a.x,a.y, b.x,a.y, b.x,b.y, a.x,b.y])
	for j in 7:
		var x := a.x + 2. + 4.5 * j
		box("64203942", x-.82, a.y, .74, PANEL.size.y)
		box("ffde8752", x, a.y, .65, PANEL.size.y)
	# Frosted glass beads at the cold top edge. A couple of trickles
	# leave long trails through the bloom, all lost with the pane.
	for j in 16:
		var x := a.x + 1.8 + fmod(j * 11.18, 28.)
		var y := a.y + 2. + 17. * pow(.5 + .5 * cos(j * 4.13), 2.)
		var span := 1.28 if j % 5 == 1 else .72
		if span > 1.:
			box("fcd98749", x-.28, a.y, .64, y-a.y)
		p("641d37a5", [x-.57,y, x,y-1.35*span, x+.69,y, x+.35,y+.62, x-.41,y+.51])
		box("ffefa3ca", x-.38, y+.13, .76, .54)
	box("4a1a2b6b", a.x, a.y, 2., PANEL.size.y)
	box("51142e86", a.x, a.y, PANEL.size.x, 1.8)
	box("ffeab58a", a.x, b.y-1.2, PANEL.size.x, .65)
	p("ffefa032", [a.x,a.y+19, a.x+14,a.y, a.x+22,a.y, a.x,a.y+28])
	p("ffe08748", [a.x,a.y+31, a.x+24,a.y, a.x+26,a.y, a.x,a.y+33])
	if _panel_crack != null:
		_flush()
		_panel_crack.paint(get_canvas_item(), 1., .23)


func _panel_edge(a: Vector2, b: Vector2) -> void:
	box("4b1825", a.x-1.8, a.y-2., 1.8, PANEL.size.y+2.)
	box("dc8c42", a.x-.7, a.y, .7, PANEL.size.y)
	box("50162a", a.x-1., a.y-2., PANEL.size.x+2., 2.)
	box("6f2522", a.x-1., b.y, PANEL.size.x+2., 1.4)


func _shelf(x: float, y: float, w: float) -> void:
	g("180b22", "67231f", [x, y, x + w, y, x + w, y + 44, x, y + 44])
	for i in [0., 23.]:
		g("100c29eb", "210b2500", [x,y+i, x+w,y+i, x+w,y+i+16, x,y+i+16])
		p("200b2ad3", [x,y+i, x+9,y+i+1, x+9,y+i+17, x,y+i+20])
		p("74262dc5", [x+w,y+i, x+w-5,y+i+2, x+w-5,y+i+17, x+w,y+i+20])
	box("420e20", x - 2, y, 3.7, 47)
	box("e88427", x + 1.6, y, .7, 46)
	for row in 2:
		var base := y + 20 + row * 23
		for i in floori(w / 8.1):
			var b := x + 4 + i * 8.
			if _chipped.has(V(b, base)):
				p(
					"924627",
					[b, base, b + 1, base - 5, b + 3, base - 1, b + 6, base - 4, b + 7, base]
				)
				l("ffbe50", [b + 3, base - 1, b + 6, base - 4], .64)
				continue
			var top := base - 11. - fmod(i * 1.73 + row * 2., 6.)
			var shade := 1. if x < 1100 else -1.
			p(
				"20071e87",
				[b, base, b + shade * 6, top + 3, b + shade * 6 + 4, top + 3, b + 5, base]
			)
			if row == 0 and i % 4 < 2:
				for j in 3 + i % 3:
					var k := base - j * 2.5
					g("ffd68d", "a74c28", [b, k, b + 5, k, b + 7, k - 2., b - 1, k - 2.], 0)
					box("502042", b+.82, k-1.31, 1.6, .9)
					box("ffda78", b - 1, k - 2.3, 8, .72)
			else:
				var tint := Color(["1f162c", "7c2727", "203132", "822a26"][i % 4])
				p(
					tint,
					[
						b + 2,
						top,
						b + 4,
						top,
						b + 4,
						top + 4,
						b + 6,
						top + 6,
						b + 6,
						base,
						b,
						base,
						b,
						top + 6,
						b + 2,
						top + 4
					]
				)
				p("240d2794", [b,top+6, b+2,top+4, b+2.1,base-.6, b,base])
				p("ffc77374", [b+4,top+2, b+4.38,top+4, b+6,top+6, b+3,top+5.7])
				box("ae4b27", b + 1, top, 4, 1.3)
				box("ffd484", b + 1.3, top, 1.86, .65)
				box("ffce69" if i % 3 else "ee5925", b+.39, top + 6.5, 4.37, 4.2)
				box("732624", b + 1.8, top + 6.9, .8, 2.7)
				box("ffb947", b + 4, top + 4, .6, 7.)
				box("ffc058", b + .75, base - 1.7, 3.77, .48)
		box("461024", x - 2, base, w + 4, 3)
		box("ffa944", x - 2, base, w + 4, .86)
		box("2d0e2166", x - 2, base + 3, w + 4, 4)
		for i in [3., w - 3]:
			box("e28e42", x+i, base+1.1, .88, .85)


func _fan_blades(a: Board) -> void:
	for i in 4:
		a.place(Vector2.ZERO, PI * .5 * i)
		a.g("a75636", "411e2d", [0, 1, -.4, -5, 2, -11.3, 5, -10.8, 9, -8, 8.2, -5, 4, -1])
		a.p("cc7841", [1, -1, 3.5, -6, 9, -8, 5, -4.5])
		a.p("fcb264", [3.5,-6, 8.9,-8, 8.1,-6.7])
	a.dot("9e533b", 0, 0, 3.2)
	a.dot("291730", 0, 0, 2.65)
	a.box("e68e50", -.8, -.8, 1.6, 1.6)


func _counter(a: Board) -> void:
	# The weathered supports alternate lacquer, brass ferrules and cut stone.
	for x in [913, 943, 1332, 1361, 1514, 1542]:
		a.g("090b25", "2d2341", [x, 579, x + 16, 579, x + 16, 757, x, 757], 0)
		a.box("100e27", x + 7, 584, 7, 168)
		a.box("8a4246", x + 2, 597, .92, 152)
		a.box("482036", x + 5, 620, 1, 112)
		a.box(INK, x - 3, 744, 22, 18)
		a.box("472744", x - 2, 745, 20, 2.)
		a.box("996066", x - 1, 745, 13, .73)
		a.box("44203c", x, 602, 16, 5)
		a.box("a5563e", x, 603, 16, 1)
		a.box("180e26", x, 607, 16, 3)
	a.g("291123", "4b1c29", [942, 703, 1333, 703, 1333, 760, 942, 760])
	for i in 40:
		var x := 950. + i * 9.6
		var hue := Color("ad3b20").lerp(Color("781e26"), .53 + .47 * cos(7.5 * x))
		a.g(Color("3b1224"), hue, [x, 708, x + 8.42, 708, x + 8.42, 753, x, 753])
		a.box("c55225", x + 1., 712, .65, 40)
		var knot := 732. + sin(i * 8.57) * 8.
		var cut := x + 3.6 + .98 * cos(i * 2.3)
		a.p("48102189", [cut - .72, 716, cut + .92, knot, cut + .43, 750, cut - .6, knot + 2.])
		a.p("fc90424c", [cut + .85, knot, cut + 1.4, knot + 1., cut + .51, 751])
		a.box("311127ad", x + 7.77, 723, .7, 28)
	for i in 4:
		var x := 955. + i * 98.
		a.glow(V(x + 37, 738), 84, "ff783074", .37)
		a.glow(V(x + 30, 744), 47, "ffa23659", .43)
		a.box("511423", x, 711, 7., 42.)
		a.box("ca5c29", x + 6., 714, .8, 32.)
	# The counter casts a deep shadow above a strip of warm reflected light.
	a.g("201028e4", "3f111e00", [952, 711, 1334, 711, 1334, 735, 952, 735])
	a.g("541828", "301027", [937, 751, 1350, 751, 1348, 763, 937, 763])
	a.box("e35d24", 943, 753, 401, 1.2)
	a.box("3b0d22", 944, 755, 401, 3)
	a.glow(V(1148, 761), 225, "ff71256b", .024)
	a.box("fc7b29", 971, 759, 340, 1.2)
	# Tangential reflection off the underside of the overhang.
	a.g("090a22d6", "2b122300", [946, 715, 1331, 715, 1330, 730, 946, 730])
	a.box("320f1c", 944, 706, 389, 9)
	a.g("fff097", "a93f25", [948, 703, 1335, 703, 1342, 708, 940, 708])
	a.box("581127", 942, 708, 398, 4)
	a.box("ff9c2f", 942, 708, 396, 1.3)
	a.box("ed6025", 945, 711, 393, 1.)
	# Reflections in the front bevel of the counter. The pot and bowls
	# break these up with contact shadows in the houseware layer.
	for i in DOWNLIGHTS.size():
		var x: int = DOWNLIGHTS[i]
		a.g("ffde7700", "ffe6a1cd", [x - 44, 705, x, 705, x, 707, x - 44, 706], 0)
		a.g("ffe6a1cd", "ffde7700", [x, 705, x + 44, 705, x + 44, 706, x, 707], 0)
	a.g("1f0d218e", "2d102000", [944, 712, 1334, 712, 1334, 721, 944, 721])
	# Bottle bases stay on the counter even when the necks break.
	for x in FIXTURES.BOTTLES:
		a.g("3b1329ed", "5f1d2500", [x, 704, x + 6, 704, x + 7, 708, x - 1, 708])
	a.l("fff6ac", [956, 705, 1335, 705], .54)
	a.box("42132c", 943, 710, 396, .7)
	a.glow(V(1114, 704), 190, "ffa62d76", .044)
	_noren(a)
	_roof(a)
	for scar in _scars:
		a.dot("c8784c", scar.x, scar.y + .58, 2.55)
		a.dot("110b22", scar.x, scar.y, 2.43)
		a.p("32102b", [scar.x, scar.y - 5, scar.x - .3, scar.y, scar.x + 1.6, scar.y + 5])


func _utensils(a: Board) -> void:
	for i in DOWNLIGHTS.size():
		var x: int = DOWNLIGHTS[i]
		a.box("28152b", x - 42, 588, 84, 5)
		a.box("b07037", x - 42, 588, 84, .63)
		a.box("734539", x - 42, 593, 84, .73)
		if counter[i] > 0.:
			a.glow(V(x, 592), 91, "ff762660", .22)
			a.box("ffa329", x - 40, 590., 80, 2.8)
			a.box("ffce87", x - 39, 590., 78, 1.7)
			a.glow(V(x, 592), 45, "ffda7775", .19)
		else:
			a.p("513740", [x - 39, 590, x - 2, 590, x - 8, 592, x - 39, 592])
			a.p("533949", [x + 8, 590, x + 39, 590, x + 39, 592, x + 4, 592])
			a.l("ce7974", [x + 8, 590, x + 4, 592], .7)
	# A black stockpot with a blue flame and light from both lanterns.
	a.g("36112ab0", "5e1e2011", [1067, 701, 1097, 701, 1095, 707, 1062, 707])
	a.box("421425", 1069, 701, 27, 3)
	for i in 6 if _burner == INF else 0:
		var x := 1071. + 4 * i
		a.p("5ac2ff", [x, 702, x + 1, 698, x + 2.5, 702])
		a.box("d1ffff", x + 1, 701, 1.4, 1)
	# Hammered copper with a dark reflected apron, a pair of brass
	# rivets, two rolled seams and the cool strip reflected off the hob.
	a.g("4a1429", "ef7533", [1070, 686, 1094, 686, 1093, 699, 1091, 700,
		1073, 700, 1071, 699], 0)
	a.g("270e27", "933227", [1075,686, 1092,686, 1091,698, 1076,698], 0)
	a.p("431a32", [1079,687, 1084,687, 1091,695, 1091,697, 1084,697, 1080,694])
	a.p("eb632a", [1070,687, 1076,687, 1077,698, 1072,698])
	a.p("ffd382", [1072,687, 1074,687, 1075,697, 1073,697])
	a.p("ff9144", [1080,687, 1082,687, 1082,697, 1081,697])
	a.p("ffca60", [1091,687, 1092,687, 1091,697, 1090.4,697])
	a.g("280f29b5", "481d2800", [1070,686, 1094,686, 1094,691, 1070,691])
	a.p("3c132a", [1067,684, 1070,682, 1093,682, 1097,684, 1093,686, 1070,686])
	a.box("c5441b", 1071, 683, 21, 2)
	a.p("ffdc75", [1069,684,1071,682.3,1093,682.3,1094,683,1074,683])
	a.box("9d3525", 1068, 684, 28, 3)
	a.box("ffeba1", 1067, 684, 28, .97)
	a.box("ff9434", 1071, 686, 20, .57)
	for side in [-1., 1.]:
		var handle: float = 1082. + side * 12.6
		a.box("361129", handle-3., 691, 6, 2.2)
		a.box("ffa447", handle-3., 690.8, 6, .71)
		var stud: float = 1082. + side * 8.7
		a.box("250d20", stud-1., 691, 1.82, 1.94)
		a.box("fff6a4", stud-.68, 690.86, 1.32, .91)
	a.box("300e1f", 1072, 697.8, 20, 1.4)
	a.box("fead53", 1073, 697.8, 19, .61)
	a.box("ef975c", 1074, 699.4, 14, .54)
	if _burner == INF:
		a.box("97c0ef", 1075, 699.7, 15, .49)
		a.glow(V(1082, 701), 18, "4594ff89", .24)
		a.g("80f2ffc0", "4474cf19", [1073,704, 1090,704, 1095,706, 1077,706])
	else:
		a.dot("ffad43", 1079, 693, 2.6)
		a.dot("230e1e", 1079, 693, 2.)
	for x in BOWLS:
		if x in _fractured:
			continue
		_bowl(a, x)


# Cut porcelain, with a reflected foot on the wet lacquer. Only the chef’s
# serving bowl has spare sticks. Guests have their own animated pairs.
func _bowl(a: Board, x: int) -> void:
	var blue: bool = x == BOWLS.back() or x == BOWLS[2]
	var trim := "214269" if blue else "9b2431"
	a.g("371536ee", "721a3311", [x - 7, 703, x + 7, 703, x + 12, 708, x - 10, 708])
	a.g("efae797e", "ec824600", [x - 4, 704, x + 4, 704, x + 8, 708, x - 7, 707])
	a.box("300f24", x - 5, 702, 10, 2.3)
	a.box("ffa64c", x - 4, 702, 5, 1.)
	var body := [x - 10, 695, x + 10, 695, x + 9, 698, x + 6, 701, x + 4, 702.5,
		x - 4, 702.5, x - 7, 701, x - 9, 698.5]
	a.g("fff1b9", "99442f", body, 0)
	a.p("ffc46b", [x - 9, 696, x - 6, 697, x - 3, 702, x - 7, 700])
	a.p("69203980", [x - 9, 698, x - 4, 701, x + 5, 700, x + 9, 698, x + 4, 702.5, x - 4, 702.5])
	a.p(trim, [x - 10, 695, x + 10, 695, x + 9.6, 697, x + 4, 697.9, x - 5, 697.9, x - 9.6, 697])
	for dx in [-4.5, 0., 4.5]:
		a.p(trim, [x + dx, 698, x + dx + 1.8, 699, x + dx, 700.7, x + dx - 1.8, 699])
	a.p("fff6b8", [x - 10.5, 695, x - 8, 693.7, x + 6, 693.5, x + 10.5, 695,
		x + 6, 696.5, x - 5, 696.5])
	a.p("ae4321", [x - 9, 694.8, x - 4, 693, x + 5, 692.5, x + 9, 694.9, x + 5, 695.5, x - 5, 695.5])
	# Nori, sliced egg, green onion and a curl in the broth.
	if blue:
		a.p("263932", [x + 4, 694, x + 5, 690.6, x + 9, 691, x + 7, 694])
		a.p("7a7627", [x + 4, 694, x + 5, 690.6, x + 6, 691, x + 5, 694])
	else:
		a.p("192338", [x - 7, 694, x - 9, 689.6, x - 5, 688.5, x - 4, 693.6])
		a.p("645834", [x - 8.5, 690.5, x - 5, 688.5, x - 4, 693.6])
	var egg := x - 8 if blue else x
	a.p("ffeeb4", [egg + 1, 694.6, egg + 2.5, 691.7, egg + 5, 691.2, egg + 7, 692.6, egg + 6, 694.5])
	a.box("ff8522", egg + 3, 692.4, 2.2, 1.8)
	a.box("768543", x - 4, 691.4, 2.8, 2.6)
	a.box("c5b44a", x - 1.6, 692.6, 1.4, 1.7)
	a.box("ffc651", x - 6.3, 694., 6.8, .58)
	# Break the straight stripe into a curved highlight on glazed china.
	a.p("fff7c5", [x-9,695, x-6,695.5, x+3,695.8, x+6,695.4, x+3,696.5, x-5,696.4])
	a.p("fffde29d", [x-7,696, x-5,696, x-4,698, x-6.6,697.6])
	if x == BOWLS[1]:
		a.p("411e2a", [x + 2, 694, x + 10, 685, x + 11, 686, x + 4, 695])
		a.p("ee9c36", [x + 2, 694, x + 9, 685, x + 10, 685, x + 3, 694])
		a.p("91341e", [x + 4, 695, x + 13, 686, x + 14, 687, x + 5, 695])


# Thin shadows on the pavement need unlit ink. The furniture shader
# would add lantern light to the heel marks when all three strips are off.
func _footing(a: Board, x: int) -> void:
	a.g("160e3000", "0b0925eb", [x - 17, 759, x + 17, 759, x + 17, 765, x - 17, 765])
	a.g("0b0925eb", "0e0c2200", [x - 17, 765, x + 17, 765, x + 13, 767, x - 13, 767])
	for edge in [-1, 1]:
		var heel: int = x + 17 * edge
		a.g("0b0925ab" if edge == 1 else "0e0c2200", "0e0c2200" if edge == 1 else "0b0925ab",
			[heel, 760, heel + edge * 6, 762, heel + edge * 6, 765, heel, 765], 0)
		var foot: int = x + 14 * edge
		a.p("060719", [foot - 4, 765, foot - 1, 764, foot + 3, 764.6, foot + 4, 765.5,
			foot - 3, 765.6])


func _occupied_feet(a: Board) -> void:
	for x in DINING:
		_footing(a, x)


func _occupied(a: Board) -> void:
	for x in DINING:
		_stool(a, x)


# A low lacquered stool. The far feet stop at the kickboard. The near pair
# touch the street at ±14 on y=765, the pivots shared by _tip and asphalt.
func _stool(a: Board, x: int) -> void:
	for edge in [-1., 1.]:
		var v: float = x + 7. * edge
		var foot: float = x + 10. * edge
		a.g("160d26", "361833", [v - 1.4, 732, v + 1.4, 732, foot + 1., 760, foot - 1., 760])
		a.box("180d24", foot - 1.5, 759., 3., 1.6)
	a.p("170e26", [x - 13, 733, x + 13, 733, x + 8, 738, x - 7, 738])
	# Distant half of the hoop recedes behind the front legs.
	a.p("331329", [x - 13, 745, x - 8, 742, x + 8, 742, x + 13, 745, x + 6, 743.4, x - 7, 743.4])
	for edge in [-1., 1.]:
		var v: float = x + 9. * edge
		var foot: float = x + 14. * edge
		a.g("1a0e2a", "110f24", [v - 2, 732, v + 2, 732, foot + 1.4, 764, foot - 1.4, 764])
		a.g("9e4626", "563044", [v - .9, 736, v + .6, 736, foot + .3, 761, foot - 1., 761])
		a.p("ff9c4e", [v - .87, 736, v + .05, 736, v + 3.1 * edge - 1., 752])
		a.box("482035", foot - 1.6, 761, 3.1, 2.6)
		a.box("dc823a", foot - 1.25, 761, 2.5, .6)
		a.box("0b0e23", foot - 1.9, 763, 3.7, 2.1)
		a.p("f2aa5c", [foot - 1.4, 761, foot - .5, 761, foot - .65, 762.9, foot - 1.3, 762.6])
		a.g("0a0b28dd", "160b2800", [v - 2, 735, v + 2, 735,
			v + 2 + edge, 742, v - 2 + edge, 742])
	# Foreshortened brass rail with a bright crescent at the worn edge.
	a.p("1c1129", [x - 13, 744.5, x - 6, 745.8, x + 8, 745.8, x + 13, 744.5,
		x + 13, 746.6, x + 8, 748.3, x - 7, 748.3, x - 13, 746.6])
	a.g("b25527", "e78b43", [x - 13, 744, x - 6, 745.4, x + 7, 745.4, x + 13, 744,
		x + 13, 745.2, x + 8, 746.8, x - 7, 746.8, x - 13, 745.2], 0)
	a.p("ffe08c", [x - 11, 744.4, x - 6, 745.2, x + 4, 745.2, x + 2, 746.2, x - 6, 746])
	# Rounded red leather, its lower welt and the tiny fold of the piping.
	var taken := x in DINING
	a.g("21122c", "4f1726", [x - 13.6, 730, x + 13.6, 730, x + 12, 735, x + 7, 736,
		x - 7, 736, x - 12, 735])
	a.g("c53327", "5b1029", [x - 14, 727, x + 14, 727, x + 14, 731.3, x + 11, 733,
		x + 5, 733.6, x - 5, 733.6, x - 11, 733, x - 14, 731.3], 0)
	a.g("fe622a", "c21524", [x - 14, 727, x - 11, 725.4, x - 5, 724.5, x + 5, 724.5,
		x + 11, 725.4, x + 14, 727, x + 11, 728.6, x + 5, 729.5, x - 6, 729.5, x - 12, 728.6])
	a.p("de5230", [x - 14, 727, x - 11, 728.2, x - 11, 732.6, x - 13, 731.5])
	a.p("8d1a2a", [x - 5, 729, x - 4, 733, x - 5.5, 732.8])
	a.p("541126", [x + 8, 729, x + 7, 733.2, x + 9, 732.8])
	a.p("eba450", [x - 13, 731.1, x - 8, 732.4, x + 4, 733, x + 2, 733.6, x - 9, 732.9])
	if taken:
		# Compression is deepest directly under the sitter. The welt still
		# catches reflected light under the shadow of their coat.
		a.g("090a20", "33112a56", [x - 13, 726, x + 13, 726, x + 13, 731,
			x + 5, 733, x - 8, 733, x - 13, 731])
		a.p("160c27", [x - 12, 726, x + 12, 726, x + 8, 729.1, x + 3, 730, x - 6, 730])
		a.p("d66443", [x - 13, 728.3, x - 8, 731, x - 11, 730.5, x - 13, 729.6])
		a.p("7a2130", [x + 9, 729.5, x + 13, 727.6, x + 13, 729, x + 10, 730.1])
	else:
		a.p("ffb551", [x - 14, 727, x - 10, 725.2, x - 5, 724.4, x + 5, 724.4, x + 9, 725,
			x - 4, 725.4, x - 9, 726.1])
		a.p("ffdd70", [x - 11, 726, x - 8, 725.5, x - 6, 725.9, x - 10, 726.5])
		a.p("ff9750", [x - 12, 728, x - 5, 729, x + 3, 729.35, x - 5, 729.8])
		# A long compression crease and two scuffs interrupt the empty
		# cushion's highlight. The raised piping turns with the seat.
		a.p("7d163286", [x-8,726.5, x-5,726.2, x+6,726.8, x+3,727.4])
		a.p("ffba5e86", [x-6,726.7, x-1,727.2, x+3,727.4, x-5,727.6])
		a.p("8520329f", [x-13,726.8, x-9,726.6, x-10,727.3])
		a.p("83323889", [x+11,727.3, x+10,726.2, x+13.2,726.7])
		a.p("ce753f", [x+6,729, x+12,727.8, x+10.8,728.7])
	for k in [-1., 1.]:
		var side: float = x+9.3*k
		a.box("4a1a29", side-1.8, 736.1, 3.6, 1.56)
		a.box("fbb456", side-1.61, 736.3, 3.22, .59)


func _noren(a: Board) -> void:
	a.box("4e1221", 964, 593, 354, 11)
	a.l("ffc445", [967, 596, 1320, 596], 1.35)
	for i in 7:
		for j in 3:
			var b := 974. + i * 48.8 + j * 16.
			a.box("151226", b, 594, 5.3, 8)
			a.box("bc5530", b, 594, 5.3, .7)


func _roof(a: Board) -> void:
	a.box("160f26", 908, 563, 657, 21)
	a.box("321625", 923, 581, 620, 11)
	a.box("391629", 943, 589, 393, 8)
	for i in 28:
		var x := 920. + i * 22.
		a.p("110a21", [x, 581, x + 9, 581, x + 13, 592, x + 2., 592])
		a.box("663239", x + 2., 590, 10., 1.1)
	a.box("723031", 930, 587, 417, 1.7)
	a.box("ed6024", 952, 588, 372, .86)
	a.box("7d3a32", 975, 595, 345, 1.)
	# Three rows of glazed kawara. The eave tips lift at both ends.
	a.g("242844", "0c0b24", [910, 558, 1557, 558, 1566, 580, 898, 580])
	for i in 46:
		var x := 913. + i * 14.2
		var dx := (x - 1232.) * .026
		var k := pow(absf(x - 1233.) / 340., 12.) * 8.
		var light := Color("293052").lerp(Color("513350"), .45 + .43 * sin(i * 1.06))
		for j in 3:
			var y := 558. + 7. * j - k * (j + 1.) * .28
			var b := x + dx * j / 3.
			var e := b + dx / 3.
			a.g(Color("0a0c28"), light, [b, y, b + 14.2, y, e + 14.2, y + 6.7, e, y + 6.7])
			a.box("0a0b23", e, y + 6.5, 14.2, .72)
			a.box("414369", e + 3., y + 6., 8.1, .58)
			a.l("080b23", [b, y, e, y + 7], 3.)
			a.l("484876", [b - 1., y, e - 1., y + 6], 1.3)
			if j < 2:
				a.l(
					Color(.61, .68, .85, .38 + .34 * sin(i * 3.65)), [b - 1, y, e - 1, y + 6.3], .83
				)
		a.dot("080a21", x + dx, 578 - k, 2.92)
		a.dot("393856", x + dx - .35, 577.2 - k, 2.22)
		a.dot("0f0a22", x + dx, 578 - k, 1.53)
		a.box("d4968e", x + dx - .7, 575.1 - k, 2.2, .66)
	a.box("090a20", 905, 580, 660, 4)
	a.box("56314b", 907, 579, 655, 1.2)
	a.l("ad5743", [922, 584, 1355, 584], .71)
	a.l("665074", [1404, 584, 1561, 584], .71)


func _blade(a: Board) -> void:
	var sign := ramen > 0.
	for y in [594, 683]:
		a.box("110f28", 897, y, 33, 7)
		a.box("994045" if sign else "42324a", 897, y, 31, 1.)
		a.l("261632", [899, y, 918, y - 14], 3.7)
		a.l("822243", [899, y, 918, y - 14], .62)
	a.g("172039", "54213e", [892, 580, 898, 577, 905, 583, 905, 694, 897, 704, 891, 704], 0)
	a.p("080c23", [853, 585, 860, 578, 892, 578, 900, 585, 900, 700, 892, 708, 860, 708, 853, 700])
	a.l("866495", [853, 592, 853, 584, 859, 578, 891, 577, 898, 583], 1.)
	a.p(
		"6e172b" if sign else "30112d",
		[856, 587, 862, 581, 890, 581, 897, 587, 897, 699, 891, 705, 862, 705, 856, 699]
	)
	if sign:
		a.glow(V(876, 645), 78, "ff142882", 1.9)
		a.glow(V(876, 645), 39, "f82a2582", 2.4)
	# Chiselled tube bent vertically. ー rotates with the writing direction.
	var paths := [
		[857, 648, 857, 587, 862, 582, 890, 582, 896, 588, 896, 618],
		[896, 623, 896, 699, 890, 704, 862, 704, 857, 698, 857, 653],
		[868, 594, 883, 594],
		[866, 600, 885, 600, 883, 606, 879, 611, 872, 615],
		[876, 622, 876, 640],
		[883, 646, 880, 654, 873, 662, 866, 667],
		[868, 651, 876, 655, 885, 663],
		[867, 675, 874, 679],
		[867, 693, 876, 690, 882, 685, 886, 676]
	]
	for i in paths.size():
		var w := 1.5 if i < 2 else 2.97
		if sign:
			a.l("ff562947", paths[i], w + 6.)
			a.l("ff4a257f", paths[i], w + 2.5)
		a.l(("ffb262" if i < 2 else "fff2ad") if sign else "6f4552", paths[i], w)
	if sign:
		a.glow(V(876, 602), 39, "ff531761", 1.5)
		a.glow(V(876, 676), 36, "ff712376", 1.2)
	else:
		for i in 6:
			var ray := Vector2.from_angle(i * TAU / 6.) * (4.5 + absf(6. * sin(i * 2.56)))
			a.l("15132e", [_pin.x, _pin.y, _pin.x + ray.x, _pin.y + ray.y], 1.3)
		a.dot("ff9a52", _pin.x, _pin.y, 3.)
		a.dot(INK, _pin.x + .3, _pin.y, 2.81)


func _plant(a: Board, index: int) -> void:
	var broken := _pot_cracks[index] < INF
	var moon := Color("409aba")
	var edge := Color("fc9935") if index == 0 else Color("4999db")
	for i in 4:
		var b := float(i * 4 - 6)
		var h := float(48 + (i * 13 + index * 5) % 17)
		var dx := (i - 1.5) * 5.
		a.l("151832", [b, -16, b + dx, -h], 1.8)
		a.l("5c745c", [b + .6, -21, b + dx + .6, -h], .54)
		for j in 6:
			var u := (j + 1.) / 6.
			var y := lerpf(-26., -h, u)
			var x := b + u * dx
			var sign_x := 1. if (j + i) % 2 == 0 else -1.
			var width := sign_x * (8. + 3.2 * cos(j * 3.89 + index + i * .7))
			var lift := 2.5 + 7. * u + 4. * sin(i * 2.7 + j * 6.14)
			var top := y - .58 * lift
			var blade := Color("15324a").lerp(Color("396043"), .68 + .26 * sin(i * 3. + j * 8.5))
			a.g(
				"10223a",
				blade,
				[
					x,
					y,
					x + width * .39,
					top - 2.,
					x + width * .68,
					top - 2.8,
					x + width,
					y - lift,
					x + width * .63,
					top + 1.,
					x + width * .33,
					top + 1.
				]
			)
			a.p(
				"0c183683",
				[x, y, x + width * .48, top - .66, x + width, y - lift, x + width * .54, top + 1.]
			)
			a.l(
				moon.lerp(edge, .43 + .42 * cos(i * j)),
				[x + width * .39, top - 2., x + width * .68, top - 2.8],
				.42
			)
	if broken:
		a.p("38203a", [-9, -4, 3, -11, 2, -21, 7, -10, 6, 0, -7, 0])
		a.p("472539", [-7, -12, -10, -17, -2, -23, 3, -22])
		return
	a.g("221934", "462036", [-13, -21, 13, -21, 9, -1, -8, -1], 0)
	a.p("100e27", [-7, -21, 7, -21, 5, -1, -4, -1])
	a.l(edge, [11, -19, 8, -3], .8)
	a.box("170e29", -14, -24, 28, 5)
	a.box(moon, -12, -24, 22, 1.)
	a.box(edge, 6, -23, 7, 1.)
	a.box(INK, -9, -2, 19, 2)


func _cycle(a: Board) -> void:
	# Curved rims catch warm light from the kitchen on the right and the
	# cool line of the viaduct at left. Buckle a struck wheel in place.
	for x in [-32, 32]:
		var center := V(x, -21)
		var lean := .83 if x in _wheels else 1.
		a.place(center + V(0, 21 * (1. - lean)), 0., Vector2(1., lean))
		for i in 9:
			var v := Vector2.from_angle(i * PI / 9.) * 17.8
			a.l("a8989a92", [-v.x, -v.y, v.x, v.y], .43)
		a._flush()
		a.draw_arc(Vector2.ZERO, 19.56, 0., TAU, 52, Color("0b0c23"), 4.1, true)
		a.draw_arc(Vector2.ZERO, 17.91, 0., TAU, 52, Color("6c5468"), 1.2, true)
		a.draw_arc(Vector2.ZERO, 19.65, -3.25, -1.31, 22, Color("bd8373"), 1.08, true)
		a.draw_arc(Vector2.ZERO, 21.12, -1.29, .61, 22, Color("ffc16b"), .82, true)
		a.draw_arc(Vector2.ZERO, 17.86, 1.48, 2.69, 20, Color("dc683b"), .76, true)
		# Wet, rolled steel fenders. Their trailing lip catches the sign
		# while the front edge catches the lamp above the noodle stall.
		var start := -3.05 if x < 0 else -2.73
		a.draw_arc(Vector2.ZERO, 22., start, -.80, 27, Color("160f29"), 2.4, true)
		a.draw_arc(Vector2.ZERO, 22.6, start, -1.63, 17, Color("ba675d"), .77, true)
		a.draw_arc(Vector2.ZERO, 22.63, -1.56, -.96, 11, Color("ffc680"), .84, true)
		a.dot("0b0f24", 0, 0, 3.3)
		a.dot("965962", 0, 0, 1.7)
	a.place(Vector2.ZERO)
	for path in [
		[-32, -21, -6, -18, -14, -46, -32, -21],
		[-8, -19, 22, -38, 32, -21],
		[25, -33, 17, -57],
		[-12, -41, 19, -45]
	]:
		a.l("100e26", path, 3.68)
		a.l("a83736" if ramen > 0. else "603248", path, 1.4)
		a.l("ffb35f", [path[0] + .5, path[1] - 1, path[2] + .7, path[3] - 1], .56)
	a.l(INK, [-14, -45, -14, -49], 2.4)
	a.l(INK, [-19, -49, -6, -50], 3.8)
	a.l("ffc67a", [-19, -51, -6, -52], 1.)
	a.l("140f25", [17, -57, 25, -61, 33, -60, 34, -56, 30, -53], 2.6)
	a.l("febb68", [25, -62, 34, -61, 35, -57], .8)
	a.dot("161226", -6, -18, 6.7)
	a.dot("8a5257", -6, -18, 4.8)
	a.dot("1d1026", -6, -18, 3.4)
	a.l("84636a", [-6, -18, 1, -11], 2.)
	a.l("36122d", [-2, -11, 4, -11], 3.)
	a.l("ec8055", [-2, -11, 3, -11], .72)
	a.l("190f24", [-9, -14, -36, -18], 1.54)
	a.l("311e2d", [-14, -45, -17, -36, -41, -36], 2.6)
	a.l("b23d3d", [-42, -37, -18, -37], .68)
	a.l("2c1a30", [-33, -21, -41, -36, -20, -36, -32, -21], 1.23)
	a.l("ac594c", [-32, -21, -40, -35], .56)
	a.l("17122d", [-38, -37, -38, -41, -23, -41, -21, -37], 1.2)
	a.l("120d26", [29, -55, 23, -53, 12, -50, 12, -46, 20, -43], .93)
	a.l("ae705e", [29, -55, 23, -53, 12, -50], .44)
	a.l("2a192b", [22, -43, 29, -45, 31, -43], 1.6)
	a.dot("151229", 31, -45, 3.6)
	a.dot("9e4c3b", 32, -45, 2.53)
	a.l("ffcc86", [33, -47, 33, -44], 1.07)
	a.dot("520e25", -41, -37, 1.6)
	a.glow(V(-41, -37), 5.9, "eb3336b9")


class Runoff:
	extends "res://src/ink.gd"
	var age := 0.

	func present(t: float) -> void:
		if age == 2.8 and t >= 2.8:
			return
		age = minf(t, 2.8)
		queue_redraw()

	func _draw() -> void:
		# Escape pressure drops with the stock level. The edge of the bar
		# catches the jet and breaks it into three slower streams.
		var amount := 1. - smoothstep(.15, 1.6, age)
		var wet := smoothstep(.07, .49, age)
		if amount > 0. and age > 0.:
			var curve := PackedVector2Array()
			for j in 10:
				var f := float(j) / 9. * smoothstep(0., .09, age)
				curve.append(V(1079. - f * (4. + 16. * amount), 693. + f * (20. * f - 7.)))
			draw_polyline(curve, Color("b63817"), 3.1 * amount + .3, true)
			draw_polyline(curve, Color("ffdc80"), 1.2 * amount + .16, true)
		if wet == 0.:
			return
		var extent := V(6. + wet * 10., 1.8)
		draw_set_transform(V(1065., 706.), 0., extent)
		glow(Vector2.ZERO, 1.4, "ec73246f")
		draw_set_transform(Vector2.ZERO, 0.)
		for i in 3:
			var x: float = 1059. + [0., 4., 10.7][i]
			var fall := maxf(.0, age - .116 * i - .08)
			var h := minf(58., 235. * fall * fall)
			var dribble := 1. - .83 * smoothstep(1.2, 2.4, age)
			if h < .02:
				continue
			var width := dribble * (.98 + .22 * sin(23. * age + i))
			var trail := PackedVector2Array()
			for j in 7:
				var damp := j / 6.
				trail.append(V(x + .68 * sin(i * 81. + j * 1.08), 706. + h * damp))
			draw_polyline(trail, Color("58221bac"), width + .51, true)
			draw_polyline(trail, Color("f8a04996"), width, true)
			if fall < .50:
				dot("ffd088", trail[-1].x, trail[-1].y, width * .75)
			if fall > .49:
				var n := smoothstep(.49, 1.30, fall)
				glow(V(x, 765), 19. * n, "dc5728cd", .2)
				box("ffc889a3", x - 5., 765 + i, 10. * n, .73)
				if fall < 1.67:
					var r := fmod(fall - .49, .28)
					var pos := V(x, 761. - 134. * r * (.28 - r))
					var fly := V(54. * r * (1. - 2. * (i % 2)), 0.)
					draw_line(pos + fly, pos + fly + V(.43, .95), Color("ffca7b99"), .72, true)
		for i in 10:
			var t := age - .05 - i * .09
			if t > .0 and t < .54:
				var r := V(1059. + 1.7 * i, 705.)
				var u := V(15. * sin(84. * i), -42. + 300. * t)
				draw_line(r + u * t, r + u * (t + .021), Color("ffcf70"), 1.36, true)
