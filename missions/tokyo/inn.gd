extends Node2D
## Three rooms above the late counter. Front glass and gallery rails remain
## in registration with the actors. Only the furniture recedes with the pan.
const FLOORS := preload("res://missions/tokyo/itinerary.gd").FLOORS
const BACK := preload("res://missions/tokyo/inn_rooms.gd")
const FRONT := preload("res://missions/tokyo/inn_gallery.gd")
const FIXTURES := preload("res://missions/tokyo/inn_fixtures.gd")
const BEAMS := preload("res://missions/tokyo/inn_beams.gdshader")
const LIGHT := preload("res://missions/tokyo/inn.gdshader")
const GLASS := preload("res://missions/tokyo/inn_glass.gdshader")
const BREAK := preload("res://missions/tokyo/inn_break.gd")
const FRACTURE := preload("res://missions/new_york/fracture.gd")
const LAMPS := [
	Rect2(1075, 110, 34, 36),
	Rect2(1176, 78, 26, 37),
	Rect2(1484, 78, 26, 37),
	Rect2(1040, 260, 38, 37),
	Rect2(1312, 332, 24, 31),
	Rect2(1425, 331, 26, 32),
	Rect2(951, 430, 100, 16),
	Rect2(1168, 430, 104, 16),
	Rect2(1430, 496, 36, 46)
]
const BLADE := Rect2(1521, 229, 54, 159)
const PANES := [
	Rect2(1115, 79, 402, 132),
	Rect2(943, 243, 565, 147),
	Rect2(937, 420, 413, 136),
	Rect2(1350, 420, 160, 136)
]
# One glass sheet between each pair of sliding-door tracks.
const MULLIONS := [
	[1115, 1165, 1249, 1359, 1463, 1517],
	[943, 1123, 1346, 1508],
	[937, 1109, 1200, 1350],
	[1350, 1510]
]
const TINT := [Color("ffd487"), Color("ff7294"), Color("7de9ff"), Color("ffbc6e")]
const PRACTICAL := [
	Color("ffbd58"), Color("ffdb91"), Color("ffcd80"),
	Color("ff995b"), Color("ff6381"), Color("ff765e"),
	Color("84ffef"), Color("73ecff"), Color("ffb869")
]
var _incident := preload("res://missions/tokyo/inn_incident.gd").new()
var _lit_spots := Vector3.ONE
var _sweep := .52
var _passing := Vector2.ZERO
const RAILS := [Rect2(912, 173, 632, 38), Rect2(912, 519, 629, 39)]
var power := Vector3.ONE
var blade := 1.
var front := FRONT.new()
var fixtures := FIXTURES.new()
var fan := preload("res://missions/tokyo/inn_fan.gd").new()
var drums := PackedFloat32Array()
var _shadows := Node2D.new()
var _subjects: Array = []
var _glazing := Node2D.new()
var _glass := ShaderMaterial.new()
var _room := BACK.new()
var _clock := 0.
var _train := Vector2.ZERO
var _lamps := PackedFloat32Array()
var _sheets: Array[Rect2] = []
var _cracks: Dictionary = {}
var _broken: Dictionary = {}
var _marks: Array[Node2D] = []
var _spots := Vector3.ONE
var _air := Node2D.new()
var _beams := ShaderMaterial.new()
var _back_light := ShaderMaterial.new()
var _front_light := ShaderMaterial.new()


class Scar:
	extends "res://src/batch/plane.gd"
	var fracture: FRACTURE
	var exposure := .8

	func _paint_plane() -> void:
		if fracture:
			fracture.paint(get_canvas_item(), exposure, .08 + .27 * exposure)
		else:
			star("ebbd9c", 0, 0, 4.)
			dot("491c33", 0, 0, 2.7)
			dot("090d1f", -.25, .32, 2.2)


func _ready() -> void:
	for row in PANES.size():
		var pane: Rect2 = PANES[row]
		var cuts: Array = MULLIONS[row]
		for i in cuts.size() - 1:
			_sheets.append(Rect2(cuts[i], pane.position.y, cuts[i + 1] - cuts[i], pane.size.y))
	_glass.shader = GLASS
	_glazing.material = _glass
	_glazing.show_behind_parent = true
	_glazing.draw.connect(_paint_glass)
	front.add_child(_glazing)
	_back_light.shader = LIGHT
	_front_light.shader = LIGHT
	_front_light.set_shader_parameter("front", true)
	_room.material = _back_light
	front.material = _front_light
	_room.add_child(fan)
	_room.add_child(fixtures)
	_beams.shader = BEAMS
	_air.material = _beams
	var sources := Vector3(BACK.SPOTS[0], BACK.SPOTS[1], BACK.SPOTS[2])
	_beams.set_shader_parameter("sources", sources)
	_back_light.set_shader_parameter("sources", sources)
	_air.draw.connect(_light_bar)
	_room.add_child(_air)
	add_child(_room)
	_shadows.draw.connect(_project)
	add_child(_shadows)
	reset()


func _light_bar() -> void:
	# Shade these once after the furniture, before the figures and the glass.
	_air.draw_rect(Rect2(1264, 112, 42, 43), Color.WHITE)
	_air.draw_rect(Rect2(1144, 254, 352, 134), Color.WHITE)
	_air.draw_rect(Rect2(954, 487, 246, 50), Color.WHITE)


func project(actors: Array) -> void:
	_subjects = actors
	_shadows.queue_redraw()


func _project() -> void:
	# Compress the posed mesh along the floor, away from the brightest live
	# source. Shafts end at the skirting board, never on the next floor.
	for id in mini(7, _subjects.size()):
		var actor = _subjects[id]
		if actor.posed.is_empty():
			continue
		var feet: Vector2 = actor._feet
		if feet.x < 944. or feet.y > 563. or feet.x < actor.hide_left or feet.x >= actor.hide_right:
			continue
		var row := 0 if feet.y < 280. else (1 if feet.y < 450. else 2)
		var lamp: Color = actor._light
		var key := smoothstep(.38, .99, maxf(lamp.r, maxf(lamp.g, lamp.b)))
		var shear := (lamp.a - .5) * .79 * key
		var base: float = FLOORS[row]
		# A soft heel contact holds the figure down even between two pools.
		# Keep its centre under the weight-bearing foot during a bow.
		for layer in 2:
			var span := (17. if layer == 0 else 10.) + 6. * key
			var pos := Vector2(feet.x - shear * (8. - layer * 5.), base - 2.5)
			var color := Color(.016, .009, .063, .16 + layer * .16)
			RenderingServer.canvas_item_add_set_transform(
				_shadows.get_canvas_item(), Transform2D(Vector2(span, 0), Vector2(0, 3.6 - layer * 1.8), pos)
			)
			RenderingServer.canvas_item_add_circle(_shadows.get_canvas_item(), Vector2.ZERO, 1., color)
		RenderingServer.canvas_item_add_set_transform(_shadows.get_canvas_item(), Transform2D.IDENTITY)
		var press := Transform2D(
			Vector2.RIGHT, Vector2(shear, .174), Vector2(-shear * base, base * .826)
		)
		var density := .076 + .204 * key
		RenderingServer.canvas_item_add_triangle_array(
			_shadows.get_canvas_item(),
			actor.indices,
			press * actor.posed,
			PackedColorArray([Color(.024, .019, .087, density)])
		)


func _paint_glass() -> void:
	for sheet in _sheets:
		if not _broken.has(sheet):
			# Supply a stable reflection angle per sheet via its vertex colour.
			var tilt := fposmod(sheet.position.x * .618033, 1.)
			# Local distance to the gasket controls the wet return and the
			# edge meniscus. All sheets still share a single material.
			var a := sheet.position
			var b := sheet.end
			var side := Color(tilt, 0., sheet.size.x / 256.)
			var far := Color(tilt, 1., side.b)
			_glazing.draw_polygon(
				PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]),
				PackedColorArray([side, far, far, side])
			)


func _window(at: Vector2) -> Rect2:
	for sheet in _sheets:
		if sheet.has_point(at):
			return sheet
	return Rect2()


func reset() -> void:
	for node in _marks:
		node.queue_free()
	_marks.clear()
	_cracks.clear()
	_broken.clear()
	_glazing.queue_redraw()
	_clock = 0.
	_lamps.resize(LAMPS.size())
	_lamps.fill(1.)
	_spots = Vector3.ONE
	fixtures.reset()
	fan.reset()
	drums.resize(6)
	drums.fill(-1000.)
	_back_light.set_shader_parameter("drums", drums)
	blade = 1.
	_light()


func bay_power(row: int) -> Vector3:
	var n := 3 * row
	return Vector3(_lamps[n], _lamps[n + 1], _lamps[n + 2])


func _light() -> void:
	if front.powered != (blade > 0.):
		front.powered = blade > 0.
		front.queue_redraw()
	for i in 3:
		power[i] = (_lamps[i * 3] + _lamps[i * 3 + 1] + _lamps[i * 3 + 2]) / 3.
	fixtures.light(_lamps)
	fan.light(_lamps[4])
	for sheet: Rect2 in _broken:
		_broken[sheet].relight(LAMPS, _lamps, _glass_row(sheet), _room.position.x)
	for sheet: Rect2 in _cracks:
		_light_crack(_cracks[sheet], sheet)
	_lit_spots = _spots * Vector3(_lamps[4], _lamps[4], _lamps[5])
	_beams.set_shader_parameter("spots", _lit_spots)
	_beams.set_shader_parameter("paper", bay_power(0))
	_beams.set_shader_parameter("tubes", bay_power(2))
	_back_light.set_shader_parameter("spots", _lit_spots)
	for mat in [_back_light, _front_light, _glass]:
		mat.set_shader_parameter("panels", bay_power(0))
		mat.set_shader_parameter("lounge", bay_power(1))
		mat.set_shader_parameter("wash", bay_power(2))
		mat.set_shader_parameter("blade", blade)


func train(beam: float, lit: float) -> void:
	var path := smoothstep(-40., 70., beam) * (1. - smoothstep(455., 566., beam))
	_train = Vector2(957. + beam * 1.02, lit * path)


func present(t: float, drift: Vector2, reduced: bool) -> void:
	_clock = t
	fixtures.present(t)
	fan.present(t)
	for sheet in _broken:
		_broken[sheet].present(t)
	var now := 2. if reduced else t
	_back_light.set_shader_parameter("elapsed", t)
	_room.position = -drift * Vector2(4., 1.85)
	_glass.set_shader_parameter("clock", now)
	_beams.set_shader_parameter("clock", now)
	_beams.set_shader_parameter("drift", drift)
	_passing = Vector2.ZERO if reduced else _train
	_sweep = .52 + .048 * sin(.46 * now)
	_glass.set_shader_parameter("beam", _passing)
	_beams.set_shader_parameter("beam", _passing)
	_glass.set_shader_parameter("room_offset", _room.position)
	_glass.set_shader_parameter("drift", drift)
	_back_light.set_shader_parameter("clock", now)
	_front_light.set_shader_parameter("clock", now)
	_front_light.set_shader_parameter("drift", drift)


func _surface(at: Vector2) -> String:
	if BLADE.has_point(at):
		blade = 0.
		_light()
		return "neon"
	if at.x >= 1540. and at.x < 1980. and at.y >= 18. and at.y < 765.:
		return "metal"
	if at.x < 910. or at.x >= 1540. or at.y > 565.:
		return ""
	if at.y < (21. if at.x >= 920. else 96.):
		return ""
	return _fittings(at)


func _fittings(at: Vector2) -> String:
	if _interior(at):
		return "glass"
	for rail in RAILS:
		if rail.has_point(at) and at.y - rail.position.y < 4.:
			return "metal"
	var sheet := _window(at)
	if sheet.has_area() and not _broken.has(sheet):
		return "glass"
	if at.y >= 210. and at.y < 246. or at.y < 76. or at.y >= 388. and at.y < 422.:
		return "metal"
	return "wood"


func _interior(at: Vector2) -> bool:
	var local := at - _room.position
	for i in BACK.SPOTS.size():
		if local.distance_squared_to(Vector2(BACK.SPOTS[i], 267.)) < 8. * 8. and _spots[i] > 0.:
			_spots[i] = 0.
			_light()
			return true
	if fan.strike(local, _clock):
		return true
	var hit := fixtures.strike(local)
	if hit == FIXTURES.SILK:
		_lamps[3] = 0.
		_light()
	if hit >= 0:
		return true
	var drum := floori((local.x - 954.) / 41.)
	if drum >= 0 and drum < drums.size():
		var axis := Vector2(974 + drum * 41, 507)
		if local.distance_squared_to(axis) < 17. * 17. and drums[drum] < 0.:
			drums[drum] = _clock
			_back_light.set_shader_parameter("drums", drums)
			return true
	for i in LAMPS.size():
		if LAMPS[i].has_point(local):
			_lamps[i] = 0.
			_light()
			return true
	return false


func strike(at: Vector2) -> String:
	var material_hit := _surface(at)
	if material_hit.is_empty():
		return ""
	_scar(at, material_hit)
	return material_hit


func _glass_row(sheet: Rect2) -> int:
	return 0 if sheet.position.y < 220. else (1 if sheet.position.y < 400. else 2)


func _light_crack(chip: Scar, sheet: Rect2) -> void:
	var x := chip.position.x - _room.position.x
	chip.exposure = BREAK.exposure(x, LAMPS, _lamps, _glass_row(sheet))
	chip.queue_redraw()


func _scar(at: Vector2, material_hit: String) -> void:
	var sheet := _window(at) if material_hit == "glass" else Rect2()
	if _broken.has(sheet):
		return
	if sheet.has_area() and _cracks.has(sheet):
		# The remaining panel lets go, without touching the neighbouring
		# glass, the electricity or the person on the other side.
		_cracks[sheet].hide()
		_cracks.erase(sheet)
		var fall := BREAK.new()
		var row := _glass_row(sheet)
		var index := 3 if row == 2 and at.x >= 1350. else row
		fall.set_up(sheet, at, _clock, TINT[index])
		fall.relight(LAMPS, _lamps, row, _room.position.x)
		_broken[sheet] = fall
		_glazing.add_child(fall)
		_glazing.queue_redraw()
		_marks.append(fall)
		return
	var chip := Scar.new()
	chip.position = at
	if material_hit in ["glass", "neon"]:
		chip.fracture = FRACTURE.new(Vector2.ZERO, hash(at))
		chip.scale = Vector2(1.3, 1.72)
	if sheet.has_area():
		_cracks[sheet] = chip
		_glazing.add_child(chip)
		_light_crack(chip, sheet)
	else:
		front.add_child(chip)
	_marks.append(chip)


func pierce(at: Vector2) -> void:
	# A body hit can still leave a mark in the pane in front of a person.
	var sheet := _window(at)
	if sheet.has_area() and not _broken.has(sheet):
		_scar(at, "glass")


# Only the leftmost bay of each floor opens towards the stairwell.
func stair_light() -> Vector3:
	return Vector3(_lamps[0], _lamps[3], _lamps[6])


func actor_light(at: Vector2, row: int) -> Color:
	var x := at.x - _room.position.x
	for i in range(row * 3, row * 3 + 3):
		var dx: float = LAMPS[i].get_center().x - x
		var width := 260. if row == 0 else (190. if row == 1 else 166.)
		var reach := 1. - smoothstep(12., width, absf(dx))
		# The two long strips project across the laundry, ending at
		# the office partition. Only a little light gets past its edge.
		if row == 2:
			var office := smoothstep(1343., 1357., x)
			reach *= office if i == 8 else 1. - office
		_incident.add(PRACTICAL[i], _lamps[i] * (reach * 1.19 + .019), dx)
	if row == 1:
		# Sample the exact angle used by inn_beams. A light aimed across
		# the torso can miss the head, and a cut beam stops immediately.
		for i in 3:
			var dx: float = BACK.SPOTS[i] - x
			var torso := 1. - smoothstep(5., 36., absf(dx - _sweep * 68.))
			var head := 1. - smoothstep(3., 28., absf(dx - _sweep * 35.))
			_incident.add(Color("ffb474"), _lit_spots[i] * (.72 * torso + .43 * head), dx)
		var edge := 1. - smoothstep(8., 167., absf(1548. - x))
		_incident.add(Color("ff4243"), .47 * edge * blade, 1548. - x)
	elif row == 2:
		var dx := _passing.x - at.x
		var glare := _passing.y * (1. - smoothstep(0., 74., absf(dx)))
		_incident.add(Color("ffdeb2"), .56 * glare, dx)
	return _incident.sample()
