extends Node2D
## Ironwork and fittings on the alley return, modelled as solids in wall
## coordinates: u runs along the return from the corner, y is the
## architectural height and n is the distance out from the brick in the
## units of y (see projection.gd wall()). Each solid keeps the faces that
## turn toward the camera. Faces are cut into small cells, lit once on the
## CPU and painted far to near. Shots test the same opaque triangles.
const Vapor = preload("res://missions/new_york/vapor.gd")
const P = preload("res://missions/new_york/projection.gd")
# Layout in wall units. The doors, stains and cast shadows use these too.
const DECKS := [133., 275., 417.]
const SPAN := Vector2(18., 184.)
const DEPTH := 38.
const RAIL := 38.
const DOOR := Vector2(26., 60.)
const DOOR_HEIGHT := 84.
const FLIGHT := Vector4(176., 92., 15., 34.)
const HATCH := Vector2(106., 180.)
const PICKET := 6.
const BRACKETS := [30., 101., 172.]
const BEARERS := [30., 65.5, 101., 136.5, 172.]
const EXIT := Vector2(44., 76.)
const EXIT_TOP := 574.
const STEP_TOP := 658.
const STEP := Vector3(40., 80., 7.)
const VENT := Vector4(230., 282., 470., 506.)
# Gooseneck to the roof: stile positions along the wall, stand-off from the
# brick and the top of the parapet.
const GOOSENECK := Vector4(78., 94., 6., -21.)
## The enamel shade in passage.gd hangs here, beyond the far bracket.
const LAMP := Vector3(285., 442., 116.)
const BULB := Vector3(60., 562., 10.)
# The drop ladder hangs in a plane square to the wall beside the lowest
# landing. Its fixed half is bolted to the end of the deck.
const LADDER := Vector2(8.8, 11.6)
const STILES := Vector4(3.4, 20.6, 5., 19.)
const SLIDE_TOP := 443.
const SLIDE_ROWS := 12
const SOLE := SLIDE_TOP + SLIDE_ROWS * 10. + 5.
const DELAY := .084
const TRAVEL := 100.
const STOP := .61
# One unit along the return measures .914 units of height. The camera
# stands 502.6 units in front of the corner, level with y = 637.
const UNIT := .914
const EYE := Vector3(-502.63 * UNIT, 637.06, 258.53)
const CELL := 9.
const STEEL := 0
const CAGE := 1
const GLASS := 2
const STONE := 3
const SHEET := 4
const IRON := Color(.17, .16, .22)
const GRANITE := Color(.3, .25, .31)
const ENAMEL := Color(.2, .26, .24)
const SKY := Color(.36, .5, 1.)
const AVENUE := Color(.62, .5, .52)
const SHADE := Color(1., .55, .22)
const FILAMENT := Color(1., .68, .36)
const UP := Vector3(-.28, -1., .4)
const DIRS := [-1., 1.]
var released := false
var elapsed := 0.
var drop := 0.
var bulb_intact := true
var _drift := Vector2.ZERO
var _lamp := true
var _mains := true
var _iron := ShaderMaterial.new()
var _frame := Section.new()
var _slide := Section.new()
var _halo := preload("res://src/ink.gd").new()
var _spray := preload("res://src/ink.gd").new()
var _vapor := ShaderMaterial.new()
var _vent := Polygon2D.new()
var _quiet_at := INF
# Scratch arrays for the solid being emitted.
var _cells: Array[PackedVector3Array] = []
var _cell_normals := PackedVector3Array()
var _cell_kinds := PackedByteArray()
var _cell_tints := PackedColorArray()


class Dent:
	extends Node2D
	# Keep the crater out of the iron shader. Its primitive UVs are not
	# the exposure and depth attributes packed into the parent mesh.
	var depth: float

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 1.6, Color("090720"), true, -1., true)
		draw_arc(Vector2.ZERO, 1.55, .5, 2.96, 6, Color("ed9960"), .66, true)


class Section:
	extends Node2D
	var points := PackedVector2Array()
	var faces := PackedInt32Array()
	var colors := PackedColorArray()
	var surface := PackedVector2Array()
	var kinds := PackedByteArray()
	var marks := PackedVector2Array()
	# Per vertex, for relighting: wall position, world normal, albedo
	# and the three light terms.
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var albedo := PackedColorArray()
	var glass := PackedByteArray()
	var ambient := PackedColorArray()
	var lamp := PackedColorArray()
	var bulb := PackedColorArray()
	var _grid := {}

	func index() -> void:
		# Bucket every triangle by its undrifted bounds. The lens moves a
		# vertex by at most two pixels, so pad each bucket by three.
		_grid.clear()
		for t in range(0, faces.size(), 3):
			var a := points[faces[t]]
			var b := points[faces[t + 1]]
			var c := points[faces[t + 2]]
			var lo := a.min(b).min(c) - Vector2(3., 3.)
			var hi := a.max(b).max(c) + Vector2(3., 3.)
			for gx in range(floori(lo.x / 8.), floori(hi.x / 8.) + 1):
				for gy in range(floori(lo.y / 8.), floori(hi.y / 8.) + 1):
					var key := Vector2i(gx, gy)
					if not _grid.has(key):
						_grid[key] = PackedInt32Array()
					_grid[key].append(t)

	func pick(q: Vector2, ray: Vector2, through := -1) -> int:
		# The nearest triangle under q, after the per-vertex lens shift,
		# optionally looking through every triangle of one kind.
		var key := Vector2i(floori(q.x / 8.), floori(q.y / 8.))
		if not _grid.has(key):
			return -1
		var best := -1
		for t in _grid[key]:
			if t <= best or kinds[t / 3] == through:
				continue
			var a := points[faces[t]] + ray * surface[faces[t]].y
			var b := points[faces[t + 1]] + ray * surface[faces[t + 1]].y
			var c := points[faces[t + 2]] + ray * surface[faces[t + 2]].y
			if Geometry2D.point_is_inside_triangle(q, a, b, c):
				best = t
		return best

	func dent(t: int, q: Vector2, ray: Vector2) -> void:
		# Interpolate depth at the exact point hit on the shifted triangle.
		# Keeping the undrifted position lets a dent follow both a pan and
		# the drop without resubmitting the mesh or repainting the crater.
		var i := faces[t]
		var j := faces[t + 1]
		var k := faces[t + 2]
		var a := points[i] + ray * surface[i].y
		var ab := points[j] + ray * surface[j].y - a
		var ac := points[k] + ray * surface[k].y - a
		var area := ab.cross(ac)
		var depth := surface[i].y
		if not is_zero_approx(area):
			var u := (q - a).cross(ac) / area
			var v := ab.cross(q - a) / area
			depth += u * (surface[j].y - surface[i].y) + v * (surface[k].y - surface[i].y)
		var crater := Dent.new()
		crater.depth = depth
		crater.position = q
		marks.append(q - ray * depth)
		add_child(crater)

	func pan(ray: Vector2) -> void:
		for i in marks.size():
			var crater := get_child(i) as Dent
			crater.position = marks[i] + ray * crater.depth

	func clear_dents() -> void:
		for crater in get_children():
			crater.free()
		marks.clear()

	func _draw() -> void:
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(), faces, points, colors, surface
		)


func _ready() -> void:
	_iron.shader = preload("res://missions/new_york/fire_escape.gdshader")
	P.bind(_iron)
	material = _iron
	_build_frame()
	_seal(_frame)
	_build_slide()
	_seal(_slide)
	_vent.polygon = PackedVector2Array(
		[Vector2(-121, -205), Vector2(55, -205), Vector2(55, 3), Vector2(-58, 3), Vector2(-121, -100)]
	)
	_vent.scale = Vector2(.42, .62)
	_vapor.shader = preload("res://missions/new_york/street_steam.gdshader")
	_vapor.set_shader_parameter("steam", .35)
	_vent.material = _vapor
	add_child(_vent)
	for layer in [_halo, _spray]:
		layer.use_parent_material = false
		add_child(layer)
	_halo.draw.connect(_bulb_glow)
	_spray.draw.connect(_water)
	reset()


func reset() -> void:
	released = false
	elapsed = 0.
	drop = 0.
	bulb_intact = true
	_quiet_at = INF
	_mains = true
	_lamp = true
	_vent.modulate.a = 1.
	_vent.show()
	_slide.position = Vector2.ZERO
	for layer in [_frame, _slide]:
		layer.clear_dents()
	_relight(_frame)
	_relight(_slide)
	_halo.queue_redraw()
	_spray.queue_redraw()


## Whether a shot at this point would meet the ironwork, with no dent.
func covers(at: Vector2) -> bool:
	var ray := P.LENS * _drift
	for layer in [_slide, _frame]:
		if layer.pick(at - layer.position, ray, -1 if bulb_intact else GLASS) >= 0:
			return true
	return false


## Where the drop ladder's shoes meet the alley.
func foot() -> Vector2:
	return P.wall(LADDER.x, SOLE + TRAVEL, (STILES.x + STILES.y) * .5)


func strike(at: Vector2) -> String:
	var ray := P.LENS * _drift
	for layer in [_slide, _frame]:
		var q: Vector2 = at - layer.position
		# A round finds the bulb between the cage wires. Only a wire with
		# nothing behind it takes the hit itself.
		# After breakage the glass is invisible, leaving individual wires
		# and the gaps between them as distinct targets.
		var t: int = layer.pick(q, ray, CAGE if bulb_intact else GLASS)
		if t < 0 and bulb_intact:
			t = layer.pick(q, ray)
		if t < 0:
			continue
		var kind: int = layer.kinds[t / 3]
		if kind == GLASS:
			bulb_intact = false
			_relight(_frame)
			_relight(_slide)
			_halo.queue_redraw()
			return "lamp"
		layer.dent(t, q, ray)
		if kind == STONE:
			return "stone"
		if kind == STEEL:
			# Every connected piece of the escape can shake the ladder loose.
			released = true
		return "metal"
	return ""


func _fall(t: float) -> float:
	return clampf((t - DELAY) / (STOP - DELAY), 0., 1.)


func advance(dt: float) -> bool:
	if not released or elapsed > STOP + .65:
		return false
	var before := elapsed
	elapsed += dt
	# Release, accelerate under gravity, bottom out on the stop. One
	# small bounce settles back into the guide without a second bang.
	var fall := _fall(elapsed)
	var bounce := clampf((elapsed - STOP) / .17, 0., 1.)
	var next := TRAVEL * fall * fall - 12. * bounce * (1. - bounce)
	# Spray outlives the bounce. Leave the steel's lighting alone once
	# the ladder has stopped, even if the mist is still moving.
	if next != drop:
		drop = next
		_slide.position.y = drop / _scale(LADDER.x)
		_relight(_slide)
	_spray.queue_redraw()
	return before < STOP and elapsed >= STOP


func present(
	t: float, drift: Vector2, flash: float, lamp: bool, mains: bool, express := Vector4.ZERO
) -> void:
	if drift != _drift:
		_frame.pan(drift * P.LENS)
		_slide.pan(drift * P.LENS)
	_drift = drift
	_iron.set_shader_parameter("drift", drift)
	_iron.set_shader_parameter("express", express)
	_iron.set_shader_parameter("time_s", t)
	_iron.set_shader_parameter("flash", flash)
	_vapor.set_shader_parameter("clock", t * .7 + 11.)
	_vapor.set_shader_parameter("draft", Vapor.profile(t, 1310.))
	_vapor.set_shader_parameter("flash", flash)
	_vapor.set_shader_parameter("lamp", float(lamp) * .42 + .12 * float(mains and bulb_intact))
	# The kitchen fan is on the hotel's mains. Its plume thins and stops.
	if mains:
		_quiet_at = INF
	elif _quiet_at == INF:
		_quiet_at = t
	_vent.modulate.a = 1. - smoothstep(0., 2.4, t - _quiet_at)
	_vent.visible = _vent.modulate.a > 0.
	var mouth := Vector3((VENT.x + VENT.y) * .5, VENT.w - 3., 2.)
	_vent.position = P.wall(mouth.x, mouth.y, mouth.z) + drift * P.LENS * P.return_depth(mouth.x)
	_halo.position = drift * P.LENS * P.return_depth(BULB.x)
	_spray.position = drift * P.LENS * P.return_depth(LADDER.x)
	if lamp != _lamp or mains != _mains:
		_lamp = lamp
		_mains = mains
		_relight(_frame)
		_relight(_slide)
		_halo.queue_redraw()


func exit_lit() -> bool:
	return _mains and bulb_intact


## The brick's shader casts the alley shade's shadow of this ironwork.
static func bind(surface: ShaderMaterial) -> void:
	var run := SPAN.y - SPAN.x - 4.
	surface.set_shader_parameter("escape_span", Vector4(SPAN.x, SPAN.y, DEPTH, pitch(run)))
	surface.set_shader_parameter("escape_flight", FLIGHT)
	surface.set_shader_parameter("escape_hatch", Vector4(HATCH.x, HATCH.y, RAIL, pitch(DEPTH - 4.)))
	surface.set_shader_parameter("escape_decks", Vector3(DECKS[0], DECKS[1], DECKS[2]))
	surface.set_shader_parameter("escape_brackets", Vector3(BRACKETS[0], BRACKETS[1], BRACKETS[2]))
	surface.set_shader_parameter("alley_shade", LAMP)
	surface.set_shader_parameter("exit_bulb", Vector4(BULB.x, BULB.y, BULB.z, 1.))


## Spacing of the balusters along a rail of this length.
static func pitch(length: float) -> float:
	return length / (int(length / PICKET) + 1)


static func _scale(u: float) -> float:
	return (P.SIDE * Vector3(u, 0., 1.)).z


static func world(v: Vector3) -> Vector3:
	return Vector3(v.x * UNIT, v.y, v.z)


# ---------------------------------------------------------------- lighting


func _relight(layer: Section) -> void:
	var lift := drop if layer == _slide else 0.
	var on := float(_lamp)
	var bulb := float(exit_lit())
	if layer == _slide or layer.lamp.is_empty():
		_bake(layer, lift)
	layer.colors.resize(layer.albedo.size())
	for i in layer.albedo.size():
		var c: Color = layer.ambient[i] + layer.lamp[i] * on + layer.bulb[i] * bulb
		c.a = layer.albedo[i].a
		if layer.glass[i]:
			# The filament outshines everything. A broken bulb keeps a
			# few dark shards in the socket.
			c = Color(1., .93, .74) if bulb > 0. else Color(.1, .1, .13, .55 if bulb_intact else 0.)
		layer.colors[i] = c
	layer.queue_redraw()


func _bake(layer: Section, lift: float) -> void:
	var count := layer.spots.size()
	layer.ambient.resize(count)
	layer.lamp.resize(count)
	layer.bulb.resize(count)
	var sky_dir := world(UP).normalized()
	var lamp_at := world(LAMP)
	var bulb_at := world(BULB)
	for i in count:
		var spot := layer.spots[i] + Vector3(0., lift, 0.)
		var w := world(spot)
		var nrm := layer.normals[i]
		var tint := layer.albedo[i]
		var to_eye := (EYE - w).normalized()
		# Sky dome over the alley, weaker against the brick and under decks.
		var open := .45 + .55 * smoothstep(0., 30., spot.z)
		open *= _sheltered(spot)
		var dome := (.25 + .75 * maxf(0., nrm.dot(sky_dir))) * open
		# The avenue's mixed light enters at the mouth of the alley, and
		# the wet pavement returns a little of the shade's light upward.
		var street := .3 * maxf(0., -nrm.x) * (1. - smoothstep(40., 240., spot.x))
		var bounce := .16 * maxf(0., nrm.y) * smoothstep(250., 670., spot.y)
		var ambient := SKY * tint * (.34 * dome) + AVENUE * tint * street + SHADE * tint * bounce
		ambient += Color(.014, .016, .034)
		# The rain film mirrors the sky on every face that can see it.
		var gloss := _gloss(nrm, (sky_dir + to_eye).normalized(), 12.) * .16 * open
		ambient += SKY * gloss
		layer.ambient[i] = ambient
		layer.lamp[i] = _point(w, nrm, to_eye, lamp_at, 300., SHADE, tint) * _lit_by_shade(spot)
		layer.bulb[i] = _point(w, nrm, to_eye, bulb_at, 40., FILAMENT, tint)


func _point(
	w: Vector3, nrm: Vector3, to_eye: Vector3, source: Vector3, reach: float, hue: Color, tint: Color
) -> Color:
	var to_light := source - w
	var dist := to_light.length()
	to_light /= maxf(dist, .001)
	var falloff := 1. / (1. + dist * dist / (reach * reach))
	# A soft terminator keeps the light painterly on the small bars.
	var diffuse := smoothstep(-.1, .55, nrm.dot(to_light))
	var half := (to_light + to_eye).normalized()
	var spec := pow(maxf(0., nrm.dot(half)), 24.) * .9
	return hue * (tint * diffuse * 3.2 + Color(spec, spec, spec)) * falloff


static func _gloss(nrm: Vector3, half: Vector3, power: float) -> float:
	return pow(maxf(0., nrm.dot(half)), power)


static func _sheltered(spot: Vector3) -> float:
	# A deck above blocks most of the sky for anything just below it.
	for deck in DECKS:
		var below: float = spot.y - deck
		if below > 2. and below < 60. and spot.x > SPAN.x - 4. and spot.x < SPAN.y + 4.:
			return .55 + .45 * smoothstep(10., 60., below) * smoothstep(20., DEPTH + 10., spot.z)
	return 1.


static func _lit_by_shade(spot: Vector3) -> float:
	# The landing directly between the shade and a point casts the
	# only shadow that matters on the ironwork itself.
	var to := LAMP - spot
	for deck in DECKS:
		if absf(to.y) < .001:
			continue
		var t: float = (deck - spot.y) / to.y
		if t <= .02 or t >= 1.:
			continue
		var hit := spot + to * t
		if hit.z > 0. and hit.z < DEPTH and hit.x > SPAN.x and hit.x < SPAN.y:
			return .25
	return 1.


# ---------------------------------------------------------------- geometry


func _build_frame() -> void:
	for k in DECKS.size():
		var deck: float = DECKS[k]
		_landing(deck, k < 2, k == 2)
		if k < 2:
			_flight(deck, DECKS[k + 1])
	_fixed_ladder()
	_roof_ladder()
	_fittings()


func _build_slide() -> void:
	_ladder_section(LADDER.x, STILES.x, STILES.y, SLIDE_TOP, SOLE - 1., SLIDE_TOP, true)


func _landing(deck: float, hatch: bool, lowest: bool) -> void:
	var u0 := SPAN.x
	var u1 := SPAN.y
	# Perimeter angles: outer edge, wall edge and the two ends.
	_box(Vector3(u0, deck - 1., DEPTH - 2.2), Vector3(u1, deck + 3.6, DEPTH))
	_box(Vector3(u0, deck, 0.), Vector3(u1, deck + 3.2, 2.))
	for u in [u0, u1 - 2.]:
		_box(Vector3(u, deck - .6, 0.), Vector3(u + 2., deck + 3.4, DEPTH))
	# Flat bars on edge, running the length of the landing. The stair
	# opening interrupts the outer bars on the upper two floors.
	var bars := 10
	for i in bars:
		var n := 3.4 + i * (DEPTH - 6.) / bars
		if hatch and n > FLIGHT.z - 1.5 and n < FLIGHT.w + 1.:
			_box(Vector3(u0 + 2., deck, n), Vector3(HATCH.x, deck + 2.6, n + .9))
			_box(Vector3(HATCH.y, deck, n), Vector3(u1 - 2., deck + 2.6, n + .9))
		else:
			_box(Vector3(u0 + 2., deck, n), Vector3(u1 - 2., deck + 2.6, n + .9))
	if hatch:
		# Trimmer angles around the opening and a guard rail on its
		# inner edge so nobody steps into the flight from the landing.
		for u in [HATCH.x - 1.5, HATCH.y]:
			_box(Vector3(u, deck - .4, FLIGHT.z - 2.), Vector3(u + 1.5, deck + 3.4, DEPTH - 2.))
		_box(Vector3(HATCH.x, deck - .4, FLIGHT.z - 2.5), Vector3(HATCH.y, deck + 3.4, FLIGHT.z - 1.))
		_box(Vector3(HATCH.x, deck - 33., FLIGHT.z - 2.4), Vector3(HATCH.y + 1.5, deck - 31.4, FLIGHT.z - 1.1))
		for u in [HATCH.x, (HATCH.x + HATCH.y) * .5, HATCH.y]:
			_box(Vector3(u, deck - 33., FLIGHT.z - 2.3), Vector3(u + 1.3, deck, FLIGHT.z - 1.2))
	# Cross bearers under the bars and a diagonal brace to the wall.
	for u in BEARERS:
		_box(Vector3(u - 1., deck + 2.6, 0.), Vector3(u + 1., deck + 5.2, DEPTH - 1.))
	for u in BRACKETS:
		_strut(Vector3(u - 1., deck + 33., 0.), Vector3(u - 1., deck + 4.4, DEPTH - 5.), 2., 2.6)
		# Anchor plate and two bolt heads at the brick.
		_box(Vector3(u - 4., deck + 26., 0.), Vector3(u + 4., deck + 40., .9))
		for y in [deck + 29., deck + 37.]:
			_box(Vector3(u - 1.6, y - 1., .9), Vector3(u + 1.6, y + 1., 1.9))
	# Railing: posts at the outer corners, top and foot rails on three
	# sides and square balusters between them.
	var top := deck - RAIL
	for u in [u0, u1 - 2.]:
		_box(Vector3(u, top - 1., DEPTH - 2.2), Vector3(u + 2., deck, DEPTH))
	_box(Vector3(u0, top - 1.6, DEPTH - 2.4), Vector3(u1, top + .4, DEPTH))
	_box(Vector3(u0, deck - 6., DEPTH - 1.8), Vector3(u1, deck - 4.6, DEPTH - .2))
	var space := pitch(u1 - u0 - 4.)
	for i in range(1, roundi((u1 - u0 - 4.) / space)):
		var u := u0 + 2. + i * space
		_box(Vector3(u - .5, top + .4, DEPTH - 1.6), Vector3(u + .5, deck - 1., DEPTH - .6))
	for end in [u0, u1 - 2.]:
		_box(Vector3(end, top - 1.6, 0.), Vector3(end + 2., top + .4, DEPTH))
		_box(Vector3(end + .2, deck - 6., 0.), Vector3(end + 1.8, deck - 4.6, DEPTH))
		var gap: bool = lowest and end == u0
		var across := pitch(DEPTH - 4.)
		for i in range(1, roundi((DEPTH - 4.) / across)):
			var n := 1. + i * across
			if gap and n > STILES.z - 2. and n < STILES.w + 2.:
				continue
			_box(Vector3(end + .5, top + .4, n - .5), Vector3(end + 1.5, deck - 1., n + .5))
		# Wall ties at the end of each top rail.
		_box(Vector3(end - 1., top - 3., 0.), Vector3(end + 3., top + 2., .9))


func _flight(upper: float, lower: float) -> void:
	# Open treads between two channel stringers. Seen from the pavement
	# the soffit of every tread and the outer stringer face the camera.
	var head := Vector3(FLIGHT.x, upper, 0.)
	var foot := Vector3(FLIGHT.y, lower, 0.)
	for n in [FLIGHT.z, FLIGHT.w - 1.]:
		var a := Vector3(head.x, head.y + 1., n)
		var b := Vector3(foot.x, foot.y - 1., n)
		_strut(a, b, 1., 7., true)
	var treads := 15
	for j in range(1, treads + 1):
		var t := float(j) / (treads + 1)
		var u := lerpf(head.x, foot.x, t)
		var y := lerpf(upper, lower, t)
		_box(Vector3(u - 3.2, y, FLIGHT.z + 1.), Vector3(u + 2.6, y + 1.3, FLIGHT.w - 1.))
		# A nosing angle on each tread catches the light first.
		_box(Vector3(u - 3.6, y - .4, FLIGHT.z + 1.), Vector3(u - 2.8, y + 2.2, FLIGHT.w - 1.))
	# Handrail on the open side, on three posts set into the stringer.
	var rise := 31.
	var a := Vector3(head.x + 4., upper - rise, FLIGHT.w + .4)
	var b := Vector3(foot.x - 2., lower - rise, FLIGHT.w + .4)
	_strut(a, b, 1.4, 1.6, true)
	for t in [.08, .5, .92]:
		var u := lerpf(head.x, foot.x, t)
		var y := lerpf(upper, lower, t)
		_box(Vector3(u - .6, y - rise, FLIGHT.w - .2), Vector3(u + .6, y + 1., FLIGHT.w + 1.))


func _fixed_ladder() -> void:
	# The fixed half hangs from the end of the lowest deck. Its stiles
	# rise through the gap in the end rail as handholds.
	var deck: float = DECKS[2]
	_ladder_section(LADDER.y, STILES.z, STILES.w, deck - RAIL + 4., SLIDE_TOP + TRAVEL - 4., deck + 10., false)
	for n in [STILES.z, STILES.w]:
		_box(Vector3(LADDER.y, deck - .6, n - .8), Vector3(SPAN.x, deck + 2.4, n + .8))
		_box(Vector3(LADDER.y, deck + 98., n - .8), Vector3(SPAN.x + 2., deck + 100.4, n + .8))
	# Guide shoes that keep the slide square to the wall.
	for y in [deck + 20., deck + 110.]:
		for n in [STILES.x, STILES.y]:
			_box(Vector3(LADDER.x - .9, y, n - 1.4), Vector3(LADDER.y, y + 3., n + 1.4))


func _roof_ladder() -> void:
	# From the top landing to the roof: two flat stiles stood off the brick
	# on clips, rungs to the coping, then the stiles bend back over the
	# parapet as handholds. The bend stops where the parapet hides it.
	var deck: float = DECKS[0]
	var stand := GOOSENECK.z
	var crest := GOOSENECK.w
	var knee := crest - 20.
	var bend := 9.
	for u in [GOOSENECK.x, GOOSENECK.y]:
		_box(Vector3(u - .7, knee, stand - .8), Vector3(u + .7, deck, stand + .8))
		var prev := Vector3(u, knee, stand)
		for i in range(1, 7):
			var turn := i / 6. * 2.4
			var at := Vector3(u, knee - sin(turn) * bend, stand - bend + cos(turn) * bend)
			_strut(prev, at, 1.4, 1.6)
			prev = at
		for clip in [deck - 58., deck - 118., crest + 7.]:
			_box(Vector3(u - .6, clip - .7, 0.), Vector3(u + .6, clip + .7, stand - .8))
			_box(Vector3(u - 1.6, clip - 2.2, 0.), Vector3(u + 1.6, clip + 2.2, .9))
	# A tie across the crown of the bend and rungs a foot apart.
	_box(Vector3(GOOSENECK.x + .7, knee - bend - .7, stand - bend - .6), Vector3(GOOSENECK.y - .7, knee - bend + .7, stand - bend + .6))
	var y := deck - 12.
	while y > crest + 4.:
		_box(Vector3(GOOSENECK.x + .7, y - .55, stand - .55), Vector3(GOOSENECK.y - .7, y + .55, stand + .55))
		y -= 12.


func _ladder_section(
	u: float, a: float, b: float, top: float, bottom: float, rungs: float, slide: bool
) -> void:
	for n in [a, b]:
		_box(Vector3(u - .7, top, n - .8), Vector3(u + .7, bottom, n + .8))
	var y := rungs + 6.
	while y < bottom - 3.:
		_box(Vector3(u - .55, y, a + .8), Vector3(u + .55, y + 1.3, b - .8))
		y += 10.
	if slide:
		# Iron shoes at the foot of each stile.
		for n in [a, b]:
			_box(Vector3(u - 1.4, bottom - 1., n - 1.6), Vector3(u + 1.4, bottom + 3., n + 1.6))


func _fittings() -> void:
	# Granite step under the kitchen door.
	_box(Vector3(STEP.x, STEP_TOP, 0.), Vector3(STEP.y, 670., STEP.z), STONE, GRANITE)
	_box(Vector3(STEP.x - 1., STEP_TOP - .8, STEP.z - 1.2), Vector3(STEP.y + 1., STEP_TOP + 1.4, STEP.z + .6), STONE, GRANITE * 1.25)
	# Caged bulb on a bracket over the door, wired to the hotel.
	var b := BULB
	_box(Vector3(b.x - 4., b.y - 9., 0.), Vector3(b.x + 4., b.y + 1., 1.), SHEET, ENAMEL * .7)
	_box(Vector3(b.x - .7, b.y - 6., 1.), Vector3(b.x + .7, b.y - 4.6, b.z - 1.), SHEET, IRON)
	# Enamel reflector above the lamp.
	_box(Vector3(b.x - 4.6, b.y - 5.4, b.z - 4.4), Vector3(b.x + 4.6, b.y - 4., b.z + 4.4), SHEET, ENAMEL)
	_box(Vector3(b.x - 1.8, b.y - 2.6, b.z - 1.8), Vector3(b.x + 1.8, b.y + 1.8, b.z + 1.8), GLASS, Color(1., .95, .8))
	for i in 4:
		var angle := i * PI / 4. + .3
		var off := Vector3(cos(angle) * 3.4 / UNIT, 0., sin(angle) * 3.4)
		_box(Vector3(b.x, b.y - 3.4, b.z) + off - Vector3(.25, 0., .25), Vector3(b.x, b.y + 3., b.z) + off + Vector3(.25, 0., .25), CAGE, IRON)
		var other := Vector3(-off.x, 0., -off.z)
		_box(Vector3(b.x, b.y - 3.4, b.z) + other - Vector3(.25, 0., .25), Vector3(b.x, b.y + 3., b.z) + other + Vector3(.25, 0., .25), CAGE, IRON)
	_box(Vector3(b.x - 3.8, b.y + 2.6, b.z - 3.4), Vector3(b.x + 3.8, b.y + 3.4, b.z + 3.4), CAGE, IRON)


# A solid is a parallelepiped: corner o and edges x, y and z, all in wall
# coordinates. Keep the faces that turn toward the camera.
func _solid(o: Vector3, ex: Vector3, ey: Vector3, ez: Vector3, kind: int, tint: Color) -> void:
	var middle := world(o + (ex + ey + ez) * .5)
	var sides := [[o, ey, ez], [o + ex, ey, ez], [o, ex, ez], [o + ey, ex, ez], [o, ex, ey], [o + ez, ex, ey]]
	for side in sides:
		var origin: Vector3 = side[0]
		var a: Vector3 = side[1]
		var b: Vector3 = side[2]
		var center := world(origin + (a + b) * .5)
		var nrm := world(a).cross(world(b)).normalized()
		if nrm.dot(center - middle) < 0.:
			nrm = -nrm
		if nrm.dot(EYE - center) <= 0.:
			continue
		var steps_a := maxi(1, ceili(world(a).length() / CELL))
		var steps_b := maxi(1, ceili(world(b).length() / CELL))
		for i in steps_a:
			for j in steps_b:
				var p0 := origin + a * (float(i) / steps_a) + b * (float(j) / steps_b)
				var da := a / steps_a
				var db := b / steps_b
				_cells.append(PackedVector3Array([p0, p0 + da, p0 + da + db, p0 + db]))
				_cell_normals.append(nrm)
				_cell_kinds.append(kind)
				_cell_tints.append(tint)


func _box(lo: Vector3, hi: Vector3, kind := STEEL, tint := IRON) -> void:
	var size := hi - lo
	_solid(lo, Vector3(size.x, 0., 0.), Vector3(0., size.y, 0.), Vector3(0., 0., size.z), kind, tint)


# A bar from a to b, thick in n (or along u when it runs out from the
# wall), deep at right angles to its own length in world space.
func _strut(
	a: Vector3, b: Vector3, thick: float, deep: float, plate := false, kind := STEEL, tint := IRON
) -> void:
	var along := b - a
	var wa := world(along)
	var across := Vector3(0., 0., 1.) if absf(along.z) < .001 else Vector3(1., 0., 0.)
	if plate or absf(along.z) < .001:
		across = Vector3(0., 0., 1.)
	var side := world(across).cross(wa).normalized()
	# Back to wall units for the edge that gives the bar its depth.
	var depth := Vector3(side.x / UNIT, side.y, side.z) * deep
	if depth.y < 0.:
		depth = -depth
	_solid(a, along, depth, across * thick, kind, tint)


func _seal(layer: Section) -> void:
	# Paint far to near: sort cells by distance from the camera.
	var order: Array[Vector2] = []
	for i in _cells.size():
		var quad := _cells[i]
		var mid := world((quad[0] + quad[2]) * .5)
		order.append(Vector2(-mid.distance_to(EYE), i))
	order.sort()
	var points := PackedVector2Array()
	var faces := PackedInt32Array()
	var surface := PackedVector2Array()
	var kinds := PackedByteArray()
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var albedo := PackedColorArray()
	var glass := PackedByteArray()
	for entry in order:
		var i := int(entry.y)
		var quad := _cells[i]
		var nrm := _cell_normals[i]
		var base := points.size()
		var exposure := clampf(.5 + .5 * nrm.dot(world(UP).normalized()), 0., .99)
		if _cell_kinds[i] == SHEET or _cell_kinds[i] == STONE:
			exposure *= .6
		# Painted iron rusts. Stone, enamel and glass keep their colour.
		if _cell_kinds[i] != STEEL and _cell_kinds[i] != CAGE:
			exposure += 2.
		for v in quad:
			points.append(P.wall(v.x, v.y, v.z))
			surface.append(Vector2(exposure, P.return_depth(v.x)))
			spots.append(v)
			normals.append(nrm)
			albedo.append(_cell_tints[i])
			glass.append(int(_cell_kinds[i] == GLASS))
		faces.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
		kinds.append(_cell_kinds[i])
		kinds.append(_cell_kinds[i])
	layer.points = points
	layer.faces = faces
	layer.surface = surface
	layer.kinds = kinds
	layer.spots = spots
	layer.normals = normals
	layer.albedo = albedo
	layer.glass = glass
	layer.use_parent_material = true
	layer.index()
	add_child(layer)
	_cells.clear()
	_cell_normals = PackedVector3Array()
	_cell_kinds = PackedByteArray()
	_cell_tints = PackedColorArray()


# ---------------------------------------------------------------- effects


func _bulb_glow() -> void:
	if not exit_lit():
		return
	var at := P.wall(BULB.x, BULB.y, BULB.z)
	_halo.glow(at, 26., Color("ff9a4a3a"), 1.1)
	_halo.glow(at, 9., Color("ffc77aa8"))
	_halo.glow(at, 3.2, Color("fff6d6ff"))


func _water() -> void:
	if not released:
		return
	# Each bead leaves a wet rung at the position and speed it had
	# at separation. The second spray comes from the shoes on impact.
	var s := 1. / _scale(LADDER.x)
	var ground := SOLE + TRAVEL
	for i in 30:
		var side: float = DIRS[i % 2]
		var land := i >= SLIDE_ROWS
		var phase := fposmod(i * .61, 1.)
		var shed := STOP + .089 * phase if land else DELAY + .31 * phase
		var age := elapsed - shed
		if age < 0. or age > .52:
			continue
		var n: float = STILES.x if i % 2 == 0 else STILES.y
		var pos := P.wall(LADDER.x, ground - 3., n)
		var dir := Vector2(side * (8. + 3.2 * (i % 10)), -19. - 12. * (i % 7)) * s
		if not land:
			var fall := _fall(shed)
			pos = P.wall(LADDER.x, SLIDE_TOP + 6. + i * 10. + TRAVEL * fall * fall, n)
			dir.y += 2. * TRAVEL * fall / (STOP - DELAY) * s
		pos += age * dir + Vector2(0., 207. * age * age)
		if pos.y > P.wall(LADDER.x, ground, n).y:
			continue
		var tint := Color("fce1a8" if side > 0 else "b7deff", 1. - smoothstep(.23, .52, age))
		_spray.draw_line(pos, pos - (dir + Vector2(0., 414. * age)) * .028, tint, .8, true)
