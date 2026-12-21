extends "res://src/runtime/stage.gd"
## Fixed-camera street. All moving silhouettes, hit tests and reflections
## use the same feet in world units. A paused game has no independent timers.
const Person := preload("res://missions/tokyo/person.gd")
const Journey := preload("res://missions/tokyo/itinerary.gd")
const PAVEMENT := [0, 7, 8, 9, 11, 12, 13, 14]
const DINERS := [Vector2(1020, 765), Vector2(1170, 765), Vector2(1290, 765), Vector2(1108, 743)]
const REACTION := [Vector2(.12, .51), Vector2(.23, .58), Vector2(.055, .47), Vector2(.16, .55)]
# Offset the two clear umbrellas. Their first run used to converge
# directly over the middle seat during the move into cover.
const LANES := [Vector2(263, 788), Vector2(1798, 782), Vector2(697, 778), Vector2(1988, 799)]
const SPEED := [54., -61., 49., -48.]
const BACK := [10, 7, 8, 9, 1, 2, 3, 4, 5, 6, 0]
const FORE := [13, 12, 11, 14]
const Storm := preload("res://missions/tokyo/storm.gd")
# Crows roost on the catenary truss above the tracks, dark against the bay.
const PERCH := Vector2(214., 357.5)
# The platform plays its approach phrase before each train appears.
const CALL := 2.4
var haze := preload("res://missions/tokyo/halation.gd").new()
var lens := preload("res://missions/tokyo/focus.gd").new()
var district := preload("res://missions/tokyo/inn.gd").new()
var rail := preload("res://missions/tokyo/viaduct.gd").new()
var street := preload("res://missions/tokyo/crosswalk.gd").new()
var gallery := preload("res://missions/tokyo/gallery.gd").new()
var kitchen := preload("res://missions/tokyo/yatai.gd").new()
var riser := preload("res://missions/tokyo/riser.gd").new()
var pole := preload("res://missions/tokyo/lantern.gd").new()
var crows := preload("res://src/air/roost.gd").new()
var stray := preload("res://missions/tokyo/stray.gd").new()
var cast: Array[Person] = []
var case := preload("res://missions/tokyo/network.gd").new()
var splash := preload("res://missions/tokyo/splash.gd").new()
var chain := preload("res://missions/tokyo/rain_chain.gd").new()
var spatter := preload("res://missions/tokyo/spatter.gd").new()
var fx := preload("res://src/fx.gd").new()
var shower := preload("res://src/sky/rain.tscn").instantiate()
var reduced := false
var previous := Vector3i(-1, 0, 0)
var _projected := Node2D.new()
var _illumination := preload("res://missions/tokyo/street_light.gd").new()
var _badges := Node2D.new()
var _footfalls := PackedVector4Array()
var _poses: Array[Vector4] = []
var _faces := PackedFloat32Array()
var _retreat := PackedFloat64Array()
var _last_train := -1
var _last_call := -1
var _cawed := false
## Strikes across the bay still to be heard: [time, cue, where].
var _echoes: Array = []


func _ready() -> void:
	shower.name = "Rain"
	shower.drops = 820
	shower.wind = -.31
	shower.speed = 1.03
	shower.intensity = 1.17
	shower.wet_edge = Vector2(-245, 809)
	shower.far_edge = Vector2(1845, 809)
	shower.depth = 81.
	shower.ripples = 42
	shower.mist_centers = PackedVector2Array(
		[Vector2(245, 712), Vector2(825, 738), Vector2(1480, 760)]
	)
	fx.scale = Vector2.ONE * .36
	fx.mote_count = 0
	fx.ground_y = 805. / fx.scale.y
	for i in 15:
		var actor := Person.new()
		actor.configure(i)
		actor.prop_contact.connect(cue.emit)
		cast.append(actor)
	cast[10].hide_below = 704.
	_poses.resize(15)
	_faces.resize(15)
	_retreat.resize(15)
	for layer in [rail, street, gallery, district, kitchen, riser]:
		add_child(layer)
	# Rain on the stair roofs, behind anyone on the flights.
	add_child(spatter.back)
	# Jungle crows: heavier bills and a blue sheen instead of grey plumage.
	crows.ink = Color("05060c")
	crows.slate = Color("181a2b")
	crows.indigo = Color("0b0c1a")
	crows.rim = Color("5a6aa3")
	crows.sheen = Color("3b4881")
	crows.horn = Color("0a0a12")
	crows.beak = 1.55
	rail.add_child(crows)
	rail.add_child(spatter.dent)
	rail.add_child(spatter.train)
	crows.setup(PERCH, 3, 1.3, -1.)
	# The dog answers from a yard behind the inn.
	yard = Vector2(1730., 540.)
	add_child(_projected)
	_projected.draw.connect(_cast_shadows)
	for i in PAVEMENT:
		street.reflect(cast[i].mirror)
	for id in BACK:
		add_child(cast[id])
		if id == 10:
			add_child(kitchen.front)
			add_child(spatter.awning)
			add_child(chain)
			# The stray sits on the machines, behind anyone on the pavement.
			add_child(stray)
	for layer in [_badges, rail.front, gallery.front, district.front, spatter]:
		add_child(layer)
	for id in FORE:
		add_child(cast[id])
	for layer in [splash, pole, haze, shower, fx, lens]:
		add_child(layer)
	_badges.draw.connect(_show_pins)
	pole.landed.connect(_lantern_drop)
	splash.footfall.connect(func(at: Vector2): cue.emit("puddle", at))
	kitchen.broth.connect(func(at: Vector2): cue.emit("broth", at))
	kitchen.spill.connect(func(at: Vector2): cue.emit("soda", at))
	case.fact.connect(func(key: String): publish(key))
	case.confirmed.connect(func(id: int): cue.emit("ready", cast[id].center()))
	super()


func start() -> void:
	super()
	_last_train = -1
	_last_call = -1
	_cawed = false
	_echoes.clear()
	crows.reset()
	stray.reset()
	case.reset(previous)
	_retreat.fill(INF)
	for layer in [rail, street, gallery, district, kitchen, riser, pole, chain, splash, fx]:
		layer.reset()
	for actor in cast:
		actor.reset()


func advance(dt: float) -> void:
	super(dt)
	case.study(clock, dt)
	var train := floori((clock + offset) / 14.)
	if _last_train != train:
		_last_train = train
		if fmod(clock + offset, 14.) < .25:
			cue.emit("rail", Vector2(268, 451))
	var call := floori((clock + offset + CALL) / 14.)
	if _last_call != call:
		_last_call = call
		if fmod(clock + offset + CALL, 14.) < .25:
			cue.emit("chime_b" if call % 2 else "chime_a", Vector2(268, 451))
	var now := clock + offset
	for k in range(Storm.latest(now - 4.), Storm.latest(now) + 1):
		var rumble := Storm.strike_time(k) + Storm.delay(k)
		if k >= 0 and now - dt < rumble and now >= rumble:
			cue.emit("thunder", Storm.origin(k))
	if not _cawed and now >= crows.launched + .12:
		_cawed = true
		cue.emit("crows", PERCH)
	while not _echoes.is_empty() and now >= _echoes[0][0]:
		var echo: Array = _echoes.pop_front()
		cue.emit(echo[1], echo[2])
	fx.update_scene(dt, clock + offset)


func idle(dt: float, t: float) -> void:
	fx.update_scene(dt, t)


func aftermath(dt: float, t: float) -> void:
	idle(dt, t)


func burst(at: Vector2, kind: String) -> void:
	# The spilled ramen, glaze and broken rims land on the serving board.
	# Keep the generic earthenware burst for the outdoor planters.
	if kind == "pot" and kitchen.has_crockery_debris(at):
		return
	var ground := maxf(766., at.y + 4.)
	if at.y < 560. and at.x > 532.:
		ground = 211. if at.y < 211. else (390. if at.y < 390. else 557.)
	elif at.y < 492. and at.x <= 532.:
		ground = 492.
	fx.burst(at / fx.scale, kind, ground / fx.scale.y)


func impact_material(_at: Vector2, kind: String, fallback: String) -> String:
	return "rope" if kind == "curtain" else fallback


func shoot(at: Vector2) -> String:
	var kind := ""
	var body := -1
	var prop := -1
	# Clear umbrellas never shield another pedestrian. A closed door edge
	# clips the ink and its pick at the same position.
	for id in [14, 11, 12, 13, 0, 6, 5, 4, 3, 2, 1, 9, 8, 7, 10]:
		if id == 10 and kitchen.obscures_cook(at):
			continue
		var hit := cast[id].pick(at)
		if hit.is_empty():
			continue
		if hit == "canopy":
			kind = "cloth"
			prop = id
			break
		if hit == "body":
			body = id
			kind = "body"
			break
		if prop < 0:
			prop = id
			kind = hit
	if body >= 0:
		if body <= 6:
			district.pierce(at)
		if case.hits[body] == INF:
			cast[body].detach(clock)
	elif prop >= 0:
		if kind in ["wood", "ceramic"]:
			cast[prop].break_utensil()
			if kind == "ceramic":
				kind = "glass"
		elif kind == "cloth":
			cast[prop].puncture(at, clock)
		elif kind == "metal" and prop == Person.Cel.SINGER:
			cast[prop].drop_mic(clock, true)
			district.pierce(at)
		elif kind == "metal" and prop == 10:
			cast[prop].dislodge_ladle(at)
		elif kind == "metal":
			cast[prop].dent(at, clock)
			district.pierce(at)
	else:
		for layer in [pole, riser, chain, kitchen, district, gallery]:
			kind = layer.strike(at)
			if not kind.is_empty():
				break
		if kind.is_empty():
			kind = street.strike(at, clock + offset)
		if kind.is_empty():
			kind = rail.strike(at)
		if kind.is_empty():
			kind = "air"
			var echo := rail.pierce_sky(at, clock + offset)
			if not echo.is_empty():
				_echoes.append([echo["at"], echo["cue"], at])
				_echoes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if case.alarm == INF:
		for id in FORE:
			_retreat[id] = clock + .09 + .051 * (id % 4)
	# The first report owns the move into cover. Later nearby impacts
	# can tighten a huddle without replaying a bite, sip or duck.
	if case.alarm < INF:
		for i in 3:
			if body != 7 + i and case.hits[7 + i] == INF:
				cast[7 + i].brace_at(at, clock)
	case.report(body)
	if body < 0 and kind == "body":
		case.fact.emit("civilian")
	rail.startle(clock + offset)
	if kind == "cabinet" and pole.disconnected:
		gallery.cut_feed()
	if kind == "steam":
		case.vent(0 if at.y < 200. else (1 if at.y < 400. else 2))
		cue.emit("vent", at)
	crows.startle(clock + offset)
	stray.startle(clock + offset)
	return report(at, kind)


func _lantern_drop(at: Vector2) -> void:
	street.strike(at, clock + offset)
	impact.emit(at, "lamp")
	cue.emit("water", at)


func _inside(id: int) -> Vector4:
	var m := case.motion(id, clock)
	var greeting := case.touching(id)
	var actor := cast[id]
	var face := case.trip.facing if id == 0 else (-1. if id % 2 == 0 or id == case.trip.contact else 1.)
	if case.rush < INF and case.suspect(id):
		face = -1. if case.at_door(id) else 1.
	actor.hide_left = case.DOOR if case.at_door(id) else -9999.
	actor.hide_right = case.right_edge(id)
	var gesture := greeting - case.shield(id)
	if case.rush < INF and case.suspect(id):
		gesture = lerpf(gesture, -1., case.duck_steam(id, clock))
	_apply(id, m, face, gesture)
	return m


func _apply(id: int, m: Vector4, face: float, gesture: float) -> void:
	var fallen := clock - case.hits[id]
	if fallen < 0.:
		_poses[id] = m
		_faces[id] = face
	else:
		m = _poses[id]
		face = _faces[id]
	# Freeze position before sampling. Even after a hit the world keeps
	# moving, so a passing train and a broken light still affect that pose.
	var feet := Vector2(m.x, m.y)
	var light: Color
	if id == 0:
		light = _courier_light(feet, 0 if m.y < 272 else (1 if m.y < 462 else 2))
	elif id <= 6:
		light = district.actor_light(feet, Journey.floor_of(id))
	elif id <= 10:
		light = kitchen.actor_light(feet)
	else:
		light = _outside(feet)
	cast[id].weather_time = clock + offset
	cast[id].calm = reduced
	# A late draw can skip the frame the guest first turns. Pose the
	# greeting from its scheduled cue, including on a slow display.
	var turn_age := 0.
	if case.rush == INF and case.trip.contact != 0 and (id == 0 or id == case.trip.contact):
		turn_age = case.trip.contact_age
	cast[id].pose(clock, feet, face, m.z, m.w, gesture, maxf(-1., fallen), light, turn_age)


func _train_nose() -> float:
	return rail.train_x + rail.direction * 206.


func _headlamp() -> float:
	var pair := rail.headlights()
	return .5 * (pair.x + pair.y)


func _courier_light(at: Vector2, row: int) -> Color:
	if at.y >= 754.:
		return _outside(at)
	if at.x >= 955.:
		return district.actor_light(at, row)
	var key := gallery.courier_light(at)
	if at.x > 866.:
		return key.lerp(district.actor_light(at, row), smoothstep(866., 955., at.x))
	if at.y > 706.:
		return key.lerp(_outside(at), smoothstep(706., 754., at.y))
	return _illumination.bridge(rail, at, key)


func _outside(at: Vector2) -> Color:
	return _illumination.street(self, at)


func _cast_shadows() -> void:
	for id in PAVEMENT:
		cast[id].cast_onto(_projected)


func _walkers() -> void:
	_footfalls.clear()
	for id in FORE:
		var n: int = id - 11
		var vel: float = SPEED[n]
		var delay := maxf(0., clock - _retreat[id])
		var pace := absf(vel)
		# The distance driving the shoes integrates the same ease as
		# the upper-body sprint. Both agree at the end of the launch.
		var extra := 148. * (maxf(0., delay - .36) + .36 * Journey._arc(minf(1., delay / .36)))
		var distance := pace * clock + extra
		var x: float = LANES[n].x + signf(vel) * distance
		if case.alarm == INF:
			x = wrapf(x, -590., 2190.)
		else:
			var x0: float = LANES[n].x + vel * case.alarm
			x += wrapf(x0, -590., 2190.) - x0
		var step := Vector4(x, LANES[n].y, distance, pace + 148. * smoothstep(0., .36, delay))
		_apply(id, step, signf(vel), 0.)
		var walker := cast[id]
		splash.collect(clock, n, walker.umbrella(), walker._release, step.y, walker._light)
		_footfalls.append_array(walker.ground_steps)
	splash.present(clock, _footfalls, _outside)


func _show_pins() -> void:
	for id in case.known:
		if case.hits[id] < INF:
			continue
		var p := cast[id].lapel()
		if p.x < case.DOOR + 2.:
			continue
		var age := clock - case.when[id]
		var pulse := 0. if reduced else .5 + .5 * cos(age * 3.6)
		var r := 3.25 + 1.8 * pulse + 5. * (1. - smoothstep(0., .37, age))
		var halo := Rect2(p - Vector2.ONE * r * 3., Vector2.ONE * r * 6.)
		_badges.draw_texture_rect(
			preload("res://src/lighting/aura.png"), halo, false, Color(1., .52, .08, .8)
		)
		_badges.draw_colored_polygon(
			PackedVector2Array(
				[
					p + Vector2.UP * r,
					p + Vector2.RIGHT * r * .72,
					p + Vector2.DOWN * r,
					p + Vector2.LEFT * r * .72
				]
			),
			Color("ffe893")
		)
		_badges.draw_circle(p, r * .34, Color("a52e19"))


func present(drift: Vector2) -> void:
	var t := clock + offset
	pole.present(t, drift, reduced)
	rail.ambient = Vector2(pole.power, float(gallery.signboard.lit))
	rail.present(t, drift, reduced)
	district.train(_train_nose(), _headlamp())
	district.present(t, drift, reduced)
	kitchen.present(t, drift, reduced)
	gallery.neighbours(district.stair_light(), kitchen.ramen, _train_nose(), _headlamp())
	riser.present(t, district.stair_light(), reduced)
	crows.present(t)
	stray.present(t, _outside(stray.spot(t) + Vector2(0., -9.)), kitchen.fixtures())
	gallery.present(t, drift, reduced)
	street.sources(rail, gallery, pole, district, kitchen)
	street.present(t, kitchen.fixtures(), rail.train_x, gallery.bar_light())
	spatter.present(t, self)
	var storm = rail._bay.storm
	chain.present(t, kitchen.fixtures().w, storm.flash, reduced)
	# The two lenses clear the stairwell at different times. Put each
	# shaft on its own lens when a single housing is shot.
	var cab = rail.coaches[0]
	var lights: Vector2 = rail.headlights() if cab.visible else Vector2.ZERO
	shower.headlamps(
		cab.transform * (cab.HEADS[0] - Vector2(223, 0)),
		cab.transform * (cab.HEADS[1] - Vector2(223, 0)),
		rail.direction, .67 * lights
	)
	var rain = shower.bank.material
	var cell: Vector2 = storm.centre()
	rain.set_shader_parameter("backlight", Vector3(cell.x, cell.y, storm.flash))
	rain.set_shader_parameter("bays_offset", district._room.position)
	rain.set_shader_parameter("suite", district.bay_power(0))
	rain.set_shader_parameter("lounge", district.bay_power(1))
	rain.set_shader_parameter("wash", district.bay_power(2))
	shower.neon(
		kitchen.ramen,
		Vector4(pole._at.x, pole._at.y, 1. / 168., pole.power),
		kitchen.fixtures(),
		kitchen.counter,
		gallery._bulbs,
		district.blade
	)
	super(drift)
	for i in 7:
		_inside(i)
	district.project(cast)
	cast[0].mirror.visible = _poses[0].y >= 750.
	# Spills are stamped in street time, including the route's weather offset.
	cast[7].spill_age = t - kitchen._spilled.x
	cast[9].spill_age = t - kitchen._spilled.y
	for i in 4:
		var at: Vector2 = DINERS[i]
		var timing: Vector2 = REACTION[i]
		# The diners time their own wrist, head and elbow arcs. Feed them
		# linear beats so those arcs aren't eased a second time.
		cast[i + 7].interrupted_at = case.alarm
		if i < 3:
			cast[i + 7].rung_age = t - kitchen.rung_at[i]
		var age := clock - case.alarm
		var duck := -clampf((age - timing.x) / timing.y, 0., 1.)
		if i == 3:
			duck = -smoothstep(0., 1., -duck)
		_apply(
			i + 7, Vector4(at.x, at.y, 0., 0.), -1. if i == 2 else 1., duck
		)
	kitchen.diner_shadows(cast)
	_walkers()
	street.contacts(_footfalls)
	_projected.queue_redraw()
	_badges.queue_redraw()
