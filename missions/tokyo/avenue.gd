extends "res://src/runtime/stage.gd"
## Fixed-camera street. All moving silhouettes, hit tests and reflections
## use the same feet in world units. A paused game has no independent timers.
const Person := preload("res://missions/tokyo/person.gd")
const Journey := preload("res://missions/tokyo/itinerary.gd")
const LIGHT := [Color("ffbc6a"), Color("ff528e"), Color("54e7ff")]
const DINERS := [Vector2(1020, 765), Vector2(1170, 765), Vector2(1290, 765), Vector2(1108, 743)]
const LANES := [Vector2(263, 788), Vector2(1582, 782), Vector2(726, 778), Vector2(1988, 799)]
const SPEED := [54., -61., 68., -48.]
const BACK := [10, 7, 8, 9, 1, 2, 3, 4, 5, 6, 0]
const FORE := [13, 12, 11, 14]
var haze := preload("res://missions/tokyo/halation.gd").new()
var lens := preload("res://missions/tokyo/focus.gd").new()
var district := preload("res://missions/tokyo/inn.gd").new()
var rail := preload("res://missions/tokyo/viaduct.gd").new()
var street := preload("res://missions/tokyo/crosswalk.gd").new()
var gallery := preload("res://missions/tokyo/gallery.gd").new()
var kitchen := preload("res://missions/tokyo/yatai.gd").new()
var riser := preload("res://missions/tokyo/riser.gd").new()
var pole := preload("res://missions/tokyo/lantern.gd").new()
var cast: Array[Person] = []
var case := preload("res://missions/tokyo/network.gd").new()
var splash := preload("res://missions/tokyo/splash.gd").new()
var fx := preload("res://src/fx.gd").new()
var shower := preload("res://src/sky/rain.tscn").instantiate()
var reduced := false
var previous := Vector3i(-1, 0, 0)
var _badges := Node2D.new()
var _footfalls := PackedVector4Array()
var _poses: Array[Vector4] = []
var _faces := PackedFloat32Array()
var _retreat := PackedFloat64Array()
var _report := -INF
var _last_train := -1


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
		cast.append(actor)
	cast[10].hide_below = 704.
	_poses.resize(15)
	_faces.resize(15)
	_retreat.resize(15)
	for layer in [rail, street, gallery, district, kitchen, riser]:
		add_child(layer)
	for i in [0, 7, 8, 9, 11, 12, 13, 14]:
		add_child(cast[i].mirror)
	for id in BACK:
		add_child(cast[id])
		if id == 10:
			add_child(kitchen.front)
	for layer in [_badges, rail.front, gallery.front, district.front]:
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
	_report = -INF
	_last_train = -1
	case.reset(previous)
	_retreat.fill(INF)
	for layer in [rail, street, gallery, district, kitchen, riser, pole, splash, fx]:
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
	fx.update_scene(dt, clock + offset)


func idle(dt: float, t: float) -> void:
	fx.update_scene(dt, t)


func aftermath(dt: float, t: float) -> void:
	idle(dt, t)


func burst(at: Vector2, kind: String) -> void:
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
		if id == 10 and (
			kitchen.noren.covers(at)
			or kitchen.POT.has_point(at)
			or Rect2(1114, 692, 21, 12).has_point(at)
		):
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
		if kind == "cloth":
			cast[prop].puncture(at, clock)
		elif kind == "metal":
			cast[prop].dent(at, clock)
	else:
		for layer in [pole, riser, kitchen, district, gallery]:
			kind = layer.strike(at)
			if not kind.is_empty():
				break
		if kind.is_empty():
			kind = street.strike(at, clock + offset)
		if kind.is_empty():
			kind = rail.strike(at)
		if kind.is_empty():
			kind = "air"
	if clock - _report > 1.15:
		_report = clock
	if case.alarm == INF:
		for id in FORE:
			_retreat[id] = clock + .09 + .051 * (id % 4)
	case.report(body)
	if kind == "cabinet" and pole.disconnected:
		gallery.cut_feed()
	if kind == "steam":
		case.vent(0 if at.y < 200. else (1 if at.y < 400. else 2))
		cue.emit("vent", at)
	return report(at, kind)


func _lantern_drop(at: Vector2) -> void:
	street.strike(at, clock + offset)
	impact.emit(at, "lamp")
	cue.emit("water", at)


func _flinch(id: int) -> float:
	var age := clock - _report - .035 * (id % 4)
	return -smoothstep(.03, .34, age) * (1. - smoothstep(.72, 1.17, age))


func _inside(id: int) -> Vector4:
	var m := case.motion(id, clock)
	var greeting := case.touching(id)
	var actor := cast[id]
	var row := Journey.floor_of(id) if id else (0 if m.y < 272 else (1 if m.y < 462 else 2))
	var feet := Vector2(m.x, m.y)
	var light := district.actor_light(feet, row)
	if id == 0 and m.x < 914.:
		light = _outside(feet) if m.y > 735. else gallery.courier_light(feet)
		if m.y <= 735.:
			var nose := _train_nose()
			if m.x < 553.:
				var on := _headlamp()
				light = light.lerp(
					Color("ffeba4"), on * (1. - smoothstep(14., 164., absf(m.x - nose)))
				)
				light.a = lerpf(.2, smoothstep(-64., 64., nose - m.x), on)
			else:
				light.a = gallery.key_side(feet)
	var face := case.trip.facing if id == 0 else (-1. if id % 2 == 0 or greeting > 0. else 1.)
	if case.rush < INF and case.suspect(id):
		face = -1. if case.at_door(id) else 1.
	actor.hide_left = case.DOOR if case.at_door(id) else -9999.
	actor.hide_right = case.right_edge(id)
	var gesture := greeting if greeting > 0. else _flinch(id)
	if case.rush < INF and clock - case.rush > 1.2:
		gesture = 0.
	if case.rush < INF and case.suspect(id):
		gesture = minf(gesture, -case.duck_steam(id, clock))
	if case.rush < INF and not case.suspect(id):
		gesture = -smoothstep(case.rush + .05, case.rush + .49, clock)
	_apply(id, m, face, gesture, light)
	return m


func _apply(id: int, m: Vector4, face: float, gesture: float, light: Color) -> void:
	var fallen := clock - case.hits[id]
	if fallen < 0.:
		_poses[id] = m
		_faces[id] = face
	else:
		m = _poses[id]
		face = _faces[id]
	cast[id].weather_time = clock + offset
	cast[id].calm = reduced
	cast[id].pose(clock, Vector2(m.x, m.y), face, m.z, m.w, gesture, maxf(-1., fallen), light)


func _train_nose() -> float:
	return rail.train_x + rail.direction * 206.


func _headlamp() -> float:
	return rail.coaches[0].headlight_power()


func _outside(at: Vector2) -> Color:
	# Overlapping lights on the pavement. The dominant source travels across
	# a coat as its wearer passes a lamp, with the sky retained as fill.
	var fixtures := kitchen.fixtures()
	var bath := rail._shops.bath
	var pools := [
		Vector2(pole._at.x, pole.power * .62),
		Vector2(bath.DOOR.get_center().x, (1. - bath.travel) * .77),
		Vector2(580., float(gallery.signboard.lit) * .73),
		Vector2(875., kitchen.ramen),
		Vector2(965., fixtures.x),
		Vector2(1140., .74 * kitchen.room_power()),
		Vector2(1330., fixtures.y),
		Vector2(1412., fixtures.z),
		Vector2(1474., fixtures.w)
	]
	var sky := Color("688edf")
	var sum := sky * .37
	var weight := .37
	var bearing := 0.
	for i in pools.size():
		var dx: float = pools[i].x - at.x
		var falloff: float = pools[i].y * (1. - smoothstep(10., 157., absf(dx)))
		if falloff <= 0.:
			continue
		var hue := Color("ffad53")
		if i == 1:
			hue = Color("ffde98")
		elif i == 3:
			hue = Color("ff4c46")
		elif i >= 7:
			hue = Color("66dfff")
		bearing += clampf(dx * .022, -1., 1.) * falloff
		sum += hue * falloff
		weight += falloff
	var tint := sum / weight
	tint.a = clampf(.5 + bearing * .61 / weight, 0., 1.)
	return tint


func _walkers() -> void:
	_footfalls.clear()
	for id in FORE:
		var n: int = id - 11
		var vel: float = SPEED[n]
		var delay := maxf(0., clock - _retreat[id])
		var pace := absf(vel)
		var extra := 148. * (maxf(0., delay - .36) + .5 * pow(minf(.36, delay), 2.) / .36)
		var distance := pace * clock + extra
		var x: float = LANES[n].x + signf(vel) * distance
		if case.alarm == INF:
			x = wrapf(x, -590., 2190.)
		else:
			var x0: float = LANES[n].x + vel * case.alarm
			x += wrapf(x0, -590., 2190.) - x0
		var light := _outside(Vector2(x, LANES[n].y))
		var step := Vector4(x, LANES[n].y, distance, pace + 148. * smoothstep(0., .36, delay))
		_apply(id, step, signf(vel), 0., light)
		_footfalls.append_array(cast[id].ground_steps)
	splash.present(clock, _footfalls, Vector2(pole._at.x, pole.power))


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
	gallery.neighbours(district.power, kitchen.ramen, _train_nose(), _headlamp())
	riser.present(t, district.power, reduced)
	gallery.present(t, drift, reduced)
	street.sources(rail, gallery, pole, district, kitchen)
	street.present(t, kitchen.fixtures(), district.power, rail.train_x, gallery.bar_light())
	shower.neon(
		Vector3(kitchen.ramen, district.power.y, district.power.z),
		Vector4(pole._at.x, pole._at.y, 1. / 168., pole.power)
	)
	super(drift)
	for i in 7:
		_inside(i)
	district.project(cast)
	cast[0].mirror.visible = _poses[0].y >= 750.
	for i in 4:
		var at: Vector2 = DINERS[i]
		var duck := _flinch(7 + i)
		if case.alarm < INF:
			duck = -smoothstep(case.alarm + .083 * i, case.alarm + .46 + .083 * i, clock)
		_apply(
			i + 7, Vector4(at.x, at.y, 0., 0.), 1. if i % 2 else -1., duck, kitchen.actor_light(at)
		)
	_walkers()
	_badges.queue_redraw()
