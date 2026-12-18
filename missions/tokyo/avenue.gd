extends "res://src/runtime/stage.gd"
## The shopfront, cast and road share one registration. Only the skyline
## drifts with the lens. Cut-outs and pickers always use the same transforms.
const TRANSFER := 11.
const DEPART := 13.
const DUMP := .85
const DRIVE := 14.32
var sky := preload("res://missions/tokyo/skyline.gd").new()
var street := preload("res://missions/tokyo/asphalt.gd").new()
var district := preload("res://missions/tokyo/district.gd").new()
var rail := preload("res://missions/tokyo/rail.gd").new()
var neon := preload("res://missions/tokyo/neon.gd").new()
var poster := preload("res://missions/tokyo/poster.gd").new()
var rig := preload("res://missions/tokyo/service.gd").new()
var cast := preload("res://missions/tokyo/cast.gd").new()
var car := preload("res://missions/tokyo/saloon.gd").new()
var fx := preload("res://src/fx.gd").new()
var shower := preload("res://src/sky/rain.tscn").instantiate()
var levels := Vector3.ONE
var reduced := false
var power := Vector3.ONE
var jam := INF
var deluge := INF
var halt := INF
var route := ""
var passed := false
var puncture := INF
var stranded := INF


func _ready() -> void:
	shower.name = "Rain"
	shower.drops = 445
	shower.wind = -.175
	shower.speed = 1.07
	shower.intensity = .9
	shower.wet_edge = Vector2(-240, 732)
	shower.far_edge = Vector2(1840, 732)
	shower.depth = 91.
	shower.ripples = 42
	shower.mist_centers = PackedVector2Array(
		[Vector2(27, 605), Vector2(520, 598), Vector2(1360, 618)]
	)
	fx.scale = Vector2.ONE * .36
	fx.mote_count = 0
	fx.ground_y = 786. / fx.scale.y
	for node in [sky, street, rail, district, neon, poster, rig, cast, car, shower, fx]:
		add_child(node)
	super()


func start() -> void:
	super()
	power = Vector3.ONE
	levels = power
	jam = INF
	halt = INF
	deluge = INF
	puncture = INF
	stranded = INF
	route = ""
	passed = false
	for layer in [district, neon, poster, rig, rail, cast, street, car, fx]:
		layer.reset()


func _resolve(solution: String, drop: bool) -> void:
	if route != "":
		return
	route = solution
	halt = clock
	cast.abort(clock, drop)
	publish("route." + solution)
	pending = false


func shoot(at: Vector2) -> String:
	var kind := car.strike(at)
	if kind == "tyre":
		# A flat slows the car. Two different flats strand it, even if the
		# arm has already started rising. Re-hitting bare metal does neither.
		if puncture < INF:
			stranded = clock
			pending = true
		puncture = minf(clock, puncture)
	if kind.is_empty():
		kind = cast.strike(at)
	if kind == "body":
		cast.abort(clock, false)
	elif kind.is_empty():
		kind = rig.strike(at, clock)
		if kind == "cabinet":
			power = Vector3(1., 0., 0.)
			if clock < TRANSFER and route.is_empty():
				_resolve("dark", false)
		elif kind == "tank":
			deluge = clock + DUMP
			pending = pending or deluge < DEPART
	if kind.is_empty():
		kind = poster.strike(at, clock)
	if kind.is_empty():
		kind = neon.strike(at)
		if kind == "neon":
			kind = "tube"
	if kind.is_empty():
		kind = district.strike(at)
	if kind.is_empty() and at.x >= 1195.:
		kind = rail.strike(at)
		if kind == "gate" and jam == INF:
			jam = clock
			pending = true
			cue.emit("crossing", at)
	if kind.is_empty() and at.y >= 653.:
		kind = street.strike(at, clock + offset)
	if kind.is_empty():
		kind = "metal" if at.y >= 132. and at.x > 536. and at.x < 1195. else "air"
	cast.scatter(clock)
	return report(at, kind)


func advance(dt: float) -> void:
	var prev := clock
	super(dt)
	for ring in [.55, 8.9]:
		if prev < ring and clock >= ring and jam == INF:
			cue.emit("crossing", Vector2(1415, 516))
	for train in [2.1, 10.4]:
		if prev < train and clock >= train:
			cue.emit("rail", Vector2(1380, 455))
	if prev < jam + .46 and clock >= jam + .46:
		burst(Vector2(1415, 605), "metal")
		cue.emit("metal", Vector2(1415, 605))
	if route.is_empty():
		if deluge < DEPART and clock >= deluge:
			_resolve("tank", true)
			impact.emit(Vector2(811, 564), "water")
		elif clock >= minf(jam, stranded) + .68:
			_resolve("gate", clock >= TRANSFER)
		elif prev < DRIVE and clock >= DRIVE and minf(stranded, jam) == INF:
			cue.emit("engine", Vector2(1190, 703))
		elif not passed and clock >= TRANSFER:
			passed = true
			publish("passed")
	fx.update_scene(dt, clock + offset)


func idle(dt: float, t: float) -> void:
	fx.update_scene(dt, t)


func aftermath(dt: float, t: float) -> void:
	idle(dt, t)


func burst(at: Vector2, kind: String) -> void:
	fx.burst(at / fx.scale, kind, maxf(at.y + 3., 666.) / fx.scale.y)


func present(drift: Vector2) -> void:
	var t := clock + offset
	neon.present(t, power, reduced)
	levels = neon.levels
	shower.neon(levels)
	super(drift)
	sky.present(t, drift, reduced)
	street.present(t, levels, clock)
	rail.power = levels
	rail.present(clock, jam < INF, reduced)
	district.present(2. if reduced else t, levels)
	poster.present(clock, levels)
	rig.present(clock, levels, reduced)
	cast.present(clock, levels, drift)
	var run := maxf(0., minf(clock, minf(minf(jam, stranded), halt)) - DRIVE)
	var travel := 225. * run * run
	if puncture < INF:
		var first := clampf(puncture - DRIVE, 0., run)
		travel = lerpf(225. * first * first, travel, .36)
	car.present(t, travel, levels, minf(stranded, jam) < INF or route != "")
