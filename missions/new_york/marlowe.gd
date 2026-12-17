extends "res://src/runtime/stage.gd"
## Four interchangeable room arrangements. Retrying keeps the address stable,
## discovering a new route advances the register on the next visit.
const Room = preload("res://missions/new_york/room.gd")
const REGISTER := [9, 14, 4, 19]
const VISITORS := [16, 3, 20, 10]
const FACADE := Rect2(376, 159, 834, 605)
var skyline = preload("res://missions/new_york/skyline.gd").new()
var hotel = preload("res://missions/new_york/hotel.gd").new()
var service = preload("res://missions/new_york/service.gd").new()
var street = preload("res://missions/new_york/street.gd").new()
var fx = preload("res://src/fx.gd").new()
var suites := Node2D.new()
var rooms: Array[Room] = []
var target: Room
var variant := 0
var reduced := false


func _ready() -> void:
	fx.ground_y = 775.
	fx.mote_count = 0
	for layer in [skyline, hotel, suites, service, street, fx]:
		add_child(layer)
	super()


func start() -> void:
	super()
	for r in rooms:
		suites.remove_child(r)
		r.queue_free()
	rooms.clear()
	for i in 24:
		var r := Room.new()
		r.position = Vector2(401 + 135 * (i % 6), 197 + 119 * (i / 6))
		var style := ""
		var who := "guest"
		if i == REGISTER[variant % 4]:
			target = r
			who = "target"
			style = "suite"
		elif i == VISITORS[variant % 4]:
			who = "guard"
			style = "suite"
		elif i in [2, 7, 17, 21]:
			style = "lamp"
		elif i in [5, 8, 13, 23]:
			style = "bird"
		r.furnish(i, style, who)
		rooms.append(r)
		suites.add_child(r)
	for layer in [skyline, hotel, service, street, fx]:
		layer.reset()


func room_at(at: Vector2) -> Room:
	for r in rooms:
		if r.get_rect().has_point(at):
			return r
	return null


func center(i: int) -> Vector2:
	return rooms[i].position + Room.SIZE * .5


func focus_label(at: Vector2) -> String:
	if street.train_rect().has_point(at):
		return "Local train"
	var key: int = service.lookup(at)
	if key == 4:
		return "Switchboard" if service.connected else "Line cut"
	if key >= 0:
		return "Floor %d  ·  %s" % [5 - key, "Power" if service.mask & (1 << key) else "Off"]
	var r = room_at(at)
	if r:
		return "Room %d0%d" % [5 - r.index / 6, 1 + r.index % 6]
	var addr: Vector3i = skyline.address(at)
	if addr.x and (at.x < 296. or at.x > 1286.) and at.y < 535.:
		return "Midtown"
	return "The Marlowe"


func _trigger(at: Vector2) -> String:
	# Check the passing train and street first, in the same order as compositing.
	var material: String = street.strike(at)
	if material != "":
		return material
	material = service.strike(at)
	if material == "fuse":
		var row: int = service.lookup(at)
		for i in range(row * 6, row * 6 + 6):
			rooms[i].blackout(clock)
		cue.emit("breaker", at)
	elif material == "phone":
		target.draw_out(clock, "phone" if target.lit else "match")
		cue.emit("ring", center(target.index))
	if material != "":
		return material
	var room := room_at(at)
	if room:
		material = room.strike(at - room.position)
		if material == "mark":
			publish("route." + target.route)
		return material
	material = hotel.strike(at)
	if material != "":
		return material
	if FACADE.has_point(at):
		return "stone"
	if at.x > 296. and at.x < 370. and at.y >= 210. and at.y <= 560.:
		return "metal"
	if skyline.switch_off(at):
		return "window"
	return "air"


func shoot(at: Vector2) -> String:
	var kind := _trigger(at)
	if kind not in ["train", "air", "window", "mark", "decoy", "body", "phone", "fuse"]:
		for r in rooms:
			if center(r.index).distance_squared_to(at) < 175. * 175.:
				r.react(clock, r.get_rect().grow(12.).has_point(at))
	return kind


func burst(at: Vector2, kind: String) -> void:
	var r := room_at(at)
	var floor_y := r.position.y + 90. if r else minf(845., at.y + 72.)
	fx.burst(at, kind, floor_y)


func advance(dt: float) -> void:
	var before := clock
	super(dt)
	target.advance(clock)
	var ignition := target.reveal_at + 2.85
	if target.route == "match" and before < ignition and clock >= ignition:
		cue.emit("match", center(target.index))
	if fposmod(clock + offset - 13., 26.) < dt:
		cue.emit("rail", Vector2(1220, 600))
	idle(dt, clock + offset)


func idle(dt: float, at: float) -> void:
	fx.update_scene(dt, at)
	service.present(at, dt)


func aftermath(dt: float, at: float) -> void:
	idle(dt, at)


func present(drift: Vector2) -> void:
	var t := clock + offset
	var phase := fposmod(t + 12., 27.)
	var flash := (
		0. if reduced else .68 * smoothstep(.0, .16, phase) * (1. - smoothstep(.16, .88, phase))
	)
	var sweep := -300. + 2200. * fposmod(t / 17. + .12, 1.)
	skyline.present(t, drift, flash)
	for r in rooms:
		var beam := 1. - smoothstep(0., 128., absf(center(r.index).x - sweep))
		r.present(clock, t, (service.mask & (1 << (r.index / 6))) != 0, flash, beam)
		hotel.spills[r.index] = r.interior.spill if r.lit else Color.BLACK
	hotel.present(t, flash, sweep, service.mask)
	street.set_neon(hotel.blade_power, hotel.marquee_power)
	street.present(t, drift, flash)
