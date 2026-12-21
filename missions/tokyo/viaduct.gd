extends Node2D
## The elevated line runs behind the courier and in front of the bay.
## Headlight, station pavement glints and the scope all use this one timetable.
const CITY = preload("res://missions/tokyo/viaduct_city.gd")
const COACH = preload("res://missions/tokyo/viaduct_coach.gd")
const ALLEY = preload("res://missions/tokyo/viaduct_alley.gd")
const MASK = preload("res://src/batch/silhouette.gd")
const PERIOD := 14.
const STEP := 452.
const SPEED := 273.
var train_x := 0.
var lamps_out := Vector3i.ZERO
var ambient := Vector2.ONE
var direction := 1.
var coaches: Array[Node2D] = []
var front := Rail.new()
var _bay := CITY.new()
var _shops := ALLEY.new()
var _steel := Trestle.new()
var _trip := -1
var _signal := SignalLamp.new()
var _arc := Arc.new()
var _mask := PackedVector2Array()


func _ready() -> void:
	for part in [_bay, _shops, _steel, _signal]:
		add_child(part)
	for i in 3:
		var coach := COACH.new()
		add_child(coach)
		coach.serial = i
		coaches.append(coach)
	# The middle car carries the traction equipment. Its single arm and
	# the trailing sparks share its transform through both directions.
	coaches[COACH.MOTOR].add_child(_arc)
	_arc.position = COACH.SHOE - Vector2(223., 0.)
	present(0., Vector2.ZERO, false)


func reset() -> void:
	_trip = -1
	_shops.reset()
	_signal.broken.clear()
	_steel.marks.clear()
	_steel.queue_redraw()
	_signal.queue_redraw()
	front.holes.clear()
	front.queue_redraw()
	_bay.mend()
	present(0., Vector2.ZERO, false)


## A round that missed everything near may still reach the skyline. Answers
## the sound of its strike, {"cue", "at"}, or {} for none.
func pierce_sky(at: Vector2, t: float) -> Dictionary:
	return _bay.pierce(transform.affine_inverse() * at, t)


func present(t: float, drift: Vector2, reduced: bool) -> void:
	_bay.present(t, drift, reduced)
	var trip := floori(t / PERIOD)
	var age := t - trip * PERIOD
	direction = -1. if trip % 2 else 1.
	if trip != _trip:
		_trip = trip
		for coach in coaches:
			coach.reset()
	_signal.show_block(age < 6.8)
	var nose := -67. + age * SPEED if direction > 0 else 588. - age * SPEED
	train_x = nose - direction * 223.
	for j in coaches.size():
		coaches[j].move(train_x - j * direction * STEP, direction, t, ambient)
	# Occasional contact bounce at the same splice. No flicker timer or
	# random rolls, so pause and replay return to exactly the same light.
	var shoe_x: float = (coaches[COACH.MOTOR].transform * _arc.position).x
	var gap := direction * (shoe_x - Trestle.SPLICE)
	_arc.visible = (
		not reduced and trip % 4 < 2 and coaches[COACH.MOTOR].visible
		and gap > -10. and gap < 36.
	)
	if _arc.visible:
		_arc.modulate.a = smoothstep(-10., 0., gap) * (1. - smoothstep(0., 36., gap))
	var beam := train_x + direction * 205.
	var pair := headlights()
	var total := (pair.x + pair.y) * .5
	if total > 0.:
		beam = train_x + direction * (184. * pair.x + 206. * pair.y) / (2. * total)
	_shops.present(t, beam, reduced, total)
	# Pack each coach's broken fluorescent tubes in one integer. Masks follow
	# the carriage across the entire junction and reset on a new service.
	lamps_out = Vector3i.ZERO
	for coach in coaches:
		for slot in coach.extinguished:
			var index: int = 6 if slot == 381 else COACH.WINDOWS.find(slot)
			lamps_out[coach.serial] |= 1 << index
	front.gleam(beam, total, ambient)
	front.material.set_shader_parameter("train", Vector2(train_x, direction))
	front.material.set_shader_parameter("dark_panes", lamps_out)
	front.material.set_shader_parameter("pair", pair)
	front.material.set_shader_parameter("clock", t)


# The railway plane on the scope's depth plate, as one triangle list in the
# parent's space: the trestle, both wires, the signal, the parapet and each
# carriage in view with its collector. Sky seen through the steel and under
# the line keeps the sky's depth, so the skyline behind it never bands.
func silhouette() -> PackedVector2Array:
	if _mask.is_empty():
		_steel.silhouette(_mask)
		_signal.silhouette(_mask)
		front.silhouette(_mask)
	var shape := _mask.duplicate()
	for coach in coaches:
		if coach.visible:
			shape.append_array(coach.transform * coach.silhouette())
	return transform * shape


# The scope racks to the railway anywhere on its steel, wires or parapet,
# not only on a member, so panning across the lattice cannot make it hunt.
func on_line(at: Vector2) -> bool:
	at = transform.affine_inverse() * at
	if Rect2(-385., 349., 951., 43.).has_point(at) or Rect2(-391., 451., 961., 60.).has_point(at):
		return true
	if _signal.BODY.grow(1.).has_point(at):
		return true
	for x in Trestle.POSTS:
		if Rect2(x - 9., 349., 19., 145.).has_point(at):
			return true
	for coach in coaches:
		if coach.covers(at):
			return true
	return false


# The flank vanishes behind the stair tower. Receivers use the actual
# emitter's position, so the two lamps clear the corner independently.
func openness(x: float) -> float:
	return 1. - smoothstep(480., 540., x)


func headlights() -> Vector2:
	var dark: int = coaches[0].dark
	var pair := Vector2.ZERO
	for i in 2:
		if (dark & (1 << i)) == 0:
			var x: float = train_x + direction * (COACH.HEADS[i].x - 223.)
			pair[i] = openness(x)
	return pair


func startle(t: float) -> void:
	for coach in coaches:
		if coach.visible and coach.position.x < 789.:
			coach.riders.alarm = minf(coach.riders.alarm, t)


func strike(at: Vector2) -> String:
	if at.x > 566.:
		return ""
	if _signal.BODY.has_point(at):
		return _signal.strike(at)
	if (
		(at.y >= 492. and at.y <= 510.)
		or absf(at.y - 455.) < 2.1
		or absf(at.y - 482.) < 1.3
		or (at.y > 455. and at.y < 492. and absf(fposmod(at.x + 12., 26.) - 13.) < 1.35)
	):
		front.holes.append(at)
		front.queue_redraw()
		return "metal"
	for coach in coaches:
		var kind: String = coach.strike(at)
		if not kind.is_empty():
			return kind
	if at.y > 510.:
		return _shops.strike(at)
	return _steel.strike(at)


class Arc:
	extends "res://src/batch/plane.gd"

	func _paint_plane() -> void:
		glow(Vector2.ZERO, 24., "637bf985", .74)
		glow(Vector2.ZERO, 15., "6bbfffe6", .32)
		glow(V(-2, 20), 22., "53abff8b", .17)
		p("c3f0ff", [-13, -4, -6, -.56, -6.7, -2.6, 1, .1, -5.6, -1.2, -4.7, .68])
		l("88c5ff", [-7., 2., -12., 3.8], .43)
		l("c3e6ff", [-18., .2, -19., .6], .44)
		glass_glint(Vector2.ZERO, 20., "e8fcff")
		dot("f6ffff", 0., 0., 1.18)


class Trestle:
	extends "res://src/batch/plane.gd"
	const STEEL := "101b3e"
	const POSTS := [-253, 55, 411]
	const WIRE := COACH.ROOF + COACH.SHOE.y
	const SPLICE := 296.
	const ANCHORS := [-382., -244., 65., 423., 566.]
	var marks := PackedVector2Array()

	func strike(at: Vector2) -> String:
		var cross := absf(fposmod(at.x, 25.) - 12.5)
		var span := (
			(at.y > 357. and at.y < 361.5)
			or (at.y >= 371. and at.y < 375.)
			or absf(372. - cross - at.y) < 1.83
		)
		var post := false
		for x in POSTS:
			if Rect2(x - 4., 350., 8.2, 144.).has_point(at):
				post = true
				break
		if _on_wire(at):
			return "metal"
		if not (span or post or Rect2(409., 342., 4., 12.).has_point(at)):
			return ""
		marks.append(at)
		queue_redraw()
		return "metal"

	# Only the messenger sags. Variable-length droppers keep the copper
	# contact line level so the carbon shoe never floats clear of it.
	func _messenger(u: float) -> float:
		return 379. + 19. * u * (1. - u)

	func _on_wire(at: Vector2) -> bool:
		if at.y < 378. or at.y > WIRE + .85:
			return false
		if absf(at.y - WIRE) <= .85:
			return true
		for j in range(1, ANCHORS.size()):
			var a: float = ANCHORS[j - 1]
			var length: float = ANCHORS[j] - a
			var u := (at.x - a) / length
			if u >= 0. and u <= 1.:
				var dy := at.y - _messenger(u)
				var step := length / roundf(length / 46.)
				var dx := at.x - a
				return absf(dy) < .75 or (dy > 0. and absf(dx - snappedf(dx, step)) < .65)
		return false

	func _catenary() -> void:
		for j in range(1, ANCHORS.size()):
			var a: float = ANCHORS[j - 1]
			var length: float = ANCHORS[j] - a
			var count := roundi(length / 46.)
			var path := PackedVector2Array()
			for k in range(2 * count + 1):
				var u := float(k) / (2 * count)
				var x := a + u * length
				var y := _messenger(u)
				path.append(V(x, y))
				if k % 2 == 0 and k < 2 * count:
					box("111935", x - .34, y, .68, WIRE - y)
					box("1c2541", x - 1.25, WIRE - 1.42, 2.5, 1.34)
					box("869cc6", x - 1.15, WIRE - 1.56, 1.24, .43)
			stroke(path, Color(STEEL), .91)
			if j < ANCHORS.size() - 1:
				var end: float = ANCHORS[j]
				box(STEEL, end - 1.2, 364., 2.4, 16.)
				for k in 3:
					box("182039", end - 3.5, 374 + k * 1.85, 7., 1.38)
					box("788bc3", end - 3.4, 374 + k * 1.85, 2.8, .47)
		box("0c1330", -382., WIRE - .81, 948., 1.14)
		box("b6766284", -382., WIRE + .27, 948., .4)
		box("131932", SPLICE - 5., WIRE - 1.5, 10., 1.75)
		box("a18d85", SPLICE - 3., WIRE - 1.5, 6., .49)

	# Member for member with _paint_plane and _catenary. The far overhead
	# lines belong to the sky above the bay and stay out.
	func silhouette(into: PackedVector2Array) -> void:
		for i in POSTS:
			MASK.box(into, Rect2(i - 4, 350, 8, 144))
			MASK.box(into, Rect2(i - 9, 362, 19, 5))
			MASK.box(into, Rect2(i - 6, 350, 12, 7.8))
			MASK.bar(into, V(i, 392), V(i + 26, 371), 3.2)
			MASK.bar(into, V(i, 392), V(i - 26, 371), 3.2)
		for i in 38:
			var a := -375 + i * 25
			MASK.bar(into, V(a, 359), V(a + 13, 372), 1.4)
			MASK.bar(into, V(a + 13, 372), V(a + 25, 359), 1.4)
		MASK.box(into, Rect2(-380, 357, 940, 4.4))
		MASK.box(into, Rect2(-380, 371, 940, 3))
		for j in 20:
			MASK.box(into, Rect2(-365 + j * 50, 358, 5, 15))
		for j in range(1, ANCHORS.size()):
			var a: float = ANCHORS[j - 1]
			var length: float = ANCHORS[j] - a
			var count := roundi(length / 46.)
			var path := PackedVector2Array()
			for k in range(2 * count + 1):
				var u := float(k) / (2 * count)
				var x := a + u * length
				var y := _messenger(u)
				path.append(V(x, y))
				if k % 2 == 0 and k < 2 * count:
					MASK.box(into, Rect2(x - .34, y, .68, WIRE - y))
					MASK.box(into, Rect2(x - 1.25, WIRE - 1.56, 2.5, 1.48))
			MASK.line(into, path, .91)
			if j < ANCHORS.size() - 1:
				MASK.box(into, Rect2(ANCHORS[j] - 1.2, 364., 2.4, 16.))
				MASK.box(into, Rect2(ANCHORS[j] - 3.5, 374., 7., 5.08))
		MASK.box(into, Rect2(-382, WIRE - .81, 948, 1.48))
		MASK.box(into, Rect2(SPLICE - 5, WIRE - 1.5, 10, 1.75))
		MASK.box(into, Rect2(-377, 480, 943, 13))

	func _paint_plane() -> void:
		# Insulators and a long span of overhead wires high above the bay.
		for j in [0, 1, 4]:
			var line := PackedVector2Array()
			for i in 41:
				var u := i / 40.
				line.append(
					V(
						-391. + u * 1338.,
						96. + j * 13. - u * (255. + j * 16.) + (270. + j * 20.) * u * (1. - u)
					)
				)
			stroke(line, Color("050d28dc"), 2.92 if j == 0 or j == 5 else 1.35)
		for i in POSTS:
			box(STEEL, i - 4, 350, 8, 144)
			box("5271aa", i + 3, 351, 1.2, 130)
			box("233760", i - 9, 362, 19, 5)
			l(STEEL, [i, 392, i + 26, 371], 3.2)
			l(STEEL, [i, 392, i - 26, 371], 3.2)
			for k in 3:
				box("395588", i - 6, 350 + k * 3, 12, 1.8)
		for i in 38:
			var a := -375 + i * 25
			l(STEEL, [a, 359, a + 13, 372], 1.4)
			l(STEEL, [a + 13, 372, a + 25, 359], 1.4)
		box(STEEL, -380, 358, 940, 3.4)
		box(STEEL, -380, 371, 940, 3)
		box("51689b", -380, 357, 940, 1.3)
		# Tiny catches of the sky along the wet flange break its straight edge.
		for i in 32:
			var x := -368. + i * 28.57
			var tint := "afccffe8" if i % 4 == 0 else "8999cd85"
			box(tint, x, 357., 3.2 + fposmod(i * 4.72, 12.), .64)
			box(tint, x + 9.4, 357., .6, .96)
		for j in 20:
			var x := -363 + j * 50
			box("0c1231", x - 2., 358., 5., 15.)
			box("6576a5", x - 1.62, 358., 2.4, .86)
			box("334778", x - .8, 362., 1.8, 1.45)
			box("2c4071", x - .8, 370., 1.8, 1.45)
		_catenary()
		box("101738", -377, 481, 943, 12)
		box("586f9a", -377, 480, 943, 1.2)
		for v in marks:
			star("e7b06b", v.x, v.y, 2.68)
			dot("090d20", v.x, v.y, 1.56)


class SignalLamp:
	extends "res://src/batch/plane.gd"
	const BODY := Rect2(405., 318., 13., 28.)
	const HOUSING := [405, 322, 408, 318, 415, 318, 418, 322, 418, 341, 415, 346, 408, 346, 405, 341]
	var broken := {}
	var _stop := true

	func silhouette(into: PackedVector2Array) -> void:
		MASK.box(into, Rect2(409, 342, 4, 12))
		MASK.shape(into, pts(HOUSING))
		MASK.box(into, Rect2(417, 323, .63, 17))

	func show_block(occupied: bool) -> void:
		if _stop != occupied:
			_stop = occupied
			queue_redraw()

	func strike(at: Vector2) -> String:
		var slot := int(at.y > BODY.get_center().y)
		if slot in broken:
			return "metal"
		broken[slot] = true
		queue_redraw()
		return "glass"

	func _paint_plane() -> void:
		box("0d1432", 409, 342, 4, 12)
		box("8697bc", 412, 344, .82, 8.)
		p("090f27", HOUSING)
		box("575978", 417, 323, .63, 17.)
		for i in 2:
			var v := 326. + i * 11.
			var red := i == 0
			dot("252e4c", 411.5, v, 3.95)
			if i in broken:
				star("040716", 411.5, v, 5.)
			elif _stop == red:
				glow(V(411.5, v), 19., "ff392db8" if red else "68ea9688")
				dot("ff4834" if red else "66d29d", 411.5, v, 3.)
				dot("ffc198" if red else "ddfed3", 411., v - .6, 1.3)
				glow(V(411.5, v), 24., "ff423759" if red else "69ffb359", .16)
				glow(V(411.5, 357), 14., "e23b2859" if red else "50cb8d52", .29)
			else:
				dot("451c30" if red else "103436", 411.5, v, 2.54)
			box("526085", 407., v - 4.3, 9., .8)


class Rail:
	extends "res://src/batch/plane.gd"
	var holes := PackedVector2Array()
	var _flame := Glint.new()
	var _spill := Vector2.ONE

	class Glint:
		extends "res://src/batch/plane.gd"

		func _paint_plane() -> void:
			glow(V(0, 455), 87., "ffb0656d", .085)
			glow(V(0, 492), 78., "ffa7647e", .09)
			glow(V(0, 454.4), 47., "ffd985a3", .033)
			glow(V(0, 491.7), 36., "ffdda8b7", .037)
			glow(V(0, 501), 94., "ffac6734", .18)
			glow(V(0, 483), 61., "ffe18449", .047)

	func _init() -> void:
		material = ShaderMaterial.new()
		material.shader = preload("res://missions/tokyo/viaduct_rail.gdshader")
		add_child(_flame)

	# The parapet's rails, balusters and fascia, as _paint_plane lays them.
	func silhouette(into: PackedVector2Array) -> void:
		MASK.box(into, Rect2(-385, 454.1, 951, 2.52))
		MASK.box(into, Rect2(-385, 481.1, 951, 1.53))
		for x in range(-389, 566, 26):
			var heavy: bool = (x - 1) % 78 == 0
			MASK.box(into, Rect2(x - 1. if heavy else x - .65, 455, 2. if heavy else 1.26, 39))
			if heavy:
				MASK.box(into, Rect2(x - 2.45, 451.8, 5, 4.2))
				MASK.box(into, Rect2(x - 3, 484, 6, 9))
		MASK.box(into, Rect2(-380, 491, 950, 20))
		for i in range(-389, 568, 78):
			MASK.box(into, Rect2(i - 2, 494, 5, 16))

	func gleam(x: float, power: float, spill: Vector2) -> void:
		if spill != _spill:
			_spill = spill
			queue_redraw()
		_flame.position.x = x
		_flame.modulate.a = power * (1. - smoothstep(439., 544., x))
		_flame.visible = power > 0. and x > -460. and x < 545.

	func _paint_plane() -> void:
		box("10152b", -385, 454.9, 951, 1.72)
		box("707da9", -385, 454.1, 951, .79)
		box("121730cf", -385, 481.6, 951, 1.03)
		box("89667591", -385, 481.1, 951, .54)
		for x in [-180., 42., 98., 174., 436., 502.]:
			var tint := "ffce8cba" if (_spill.x > 0. and absf(x-155.) < 130.) or (_spill.y > 0. and x > 426.) else "abc2f9ae"
			g("595dac00", tint, [x - 42., 454., x, 454., x, 454.93, x - 42., 454.93], 0)
			g(tint, "595dac00", [x, 454., x + 40., 454., x + 40., 454.93, x, 454.93], 0)
		for x in range(-389, 566, 26):
			var heavy: bool = (x - 1) % 78 == 0
			box("10132c", x - 1. if heavy else x - .65, 455, 2. if heavy else 1.26, 39)
			box("bb86616b" if x > 426 and _spill.y > 0. else "456387ab", x - 1.15 if heavy else x - .79, 456, .46, 31)
			if heavy:
				box("12172e", x - 2.45, 451.8, 5., 4.2)
				box("ffd395" if x > 426 and _spill.y > 0. else "909abb", x - 2.45, 451.7, 5., .95)
				box("0b1024", x - 3., 484, 6., 9)
		g("364266", "10122d", [-380, 492, 570, 492, 570, 511, -380, 511])
		box("687aa4", -380, 491, 950, 1.36)
		box("0a0e24", -380, 496, 950, 1.85)
		box("080d21", -380, 508, 950, 3)
		var rng := RandomNumberGenerator.new()
		rng.seed = 39528
		for i in 72:
			var x := rng.randf_range(-376., 544.)
			var w := rng.randf_range(1., 17.)
			var hue := Color("f3b679") if (_spill.x > 0. and absf(x - 155.) < 60.) or (_spill.y > 0. and x > 468.) else Color("95c5ff")
			box(Color(hue, rng.randf_range(.17, .77)), x, 491., w, .64)
			box(Color(hue, rng.randf_range(.2, .8)), x + .6, 454.07, w * .43, .63)
			box(Color(hue, rng.randf_range(.14, .49)), x, 507.4, w * .93, .56)
			if i % 3 == 1:
				box(Color(hue, .6), x + w, 492., .58, 1.4)
				g(Color(hue, .22), Color(hue, 0.), [x, 493., x + .57, 493., x + .57, 502., x, 502.])
		for i in range(-389, 568, 78):
			box("111529", i - 2, 494, 5, 16)
			box("404563", i - 3, 497, 1, 11)
			for j in 4:
				box("64627d", i + 4 + j * 21, 500, 1.86, 1.44)
		for v in holes:
			star("9b7973", v.x, v.y, 3.6)
			dot("09091c", v.x, v.y, 2.2)
