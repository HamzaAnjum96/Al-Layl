extends "res://src/runtime/stage.gd"
## All playable rooms face the street. The service stairs face the alley.
const P = preload("res://missions/new_york/projection.gd")
const Room = preload("res://missions/new_york/room.gd")
const Drape = preload("res://missions/new_york/curtain.gd")
const Escape = preload("res://missions/new_york/fire_escape.gd")
const REGISTER := [15, 8, 3, 12]
const COLUMNS := P.COLUMNS
const PERCH := Vector2(226., 495.)
const CABIN := Rect2(Vector2.ZERO, Room.SIZE)
var skyline = preload("res://missions/new_york/skyline.gd").new()
var alley = preload("res://missions/new_york/passage.gd").new()
var neighbour = preload("res://missions/new_york/neighbour.gd").new()
var hotel = preload("res://missions/new_york/hotel.gd").new()
var pigeons := preload("res://src/air/roost.gd").new()
var escape := Escape.new()
var lamplight = preload("res://missions/new_york/lamplight.gd").new()
var service = preload("res://missions/new_york/service.gd").new()
var street = preload("res://missions/new_york/street.gd").new()
var sidewalk = preload("res://missions/new_york/sidewalk.gd").new()
var bridge = preload("res://missions/new_york/trestle.gd").new()
var shower = preload("res://src/sky/rain.tscn").instantiate()
var gutters = preload("res://missions/new_york/gutters.gd").new()
var fx = preload("res://src/fx.gd").new()
var suites := Node2D.new()
var rooms: Array[Room] = []
var shades: Array[Drape] = []
var planes: Array[Transform2D] = []
var inverses: Array[Transform2D] = []
var target: Room
var grey_room: int = REGISTER[0]
var visitor_room: int = REGISTER[1]
var reduced := false
var drift := Vector2.ZERO


const Wireless := preload("res://src/props/wireless.gd")
var receiver := Wireless.new()
var lens := preload("res://missions/new_york/focus.gd").new()


func _ready() -> void:
	add_child(lens)
	receiver.fit(neighbour._projected(Vector2(41, 714)), Wireless.Finish.BAKELITE, 43.)
	# The pharmacy owns the lighting circuit and its own projected motion.
	receiver.scale.y *= .90
	neighbour.add_child(receiver)
	fx.scale = Vector2.ONE * .25
	fx.ground_y = 775. / fx.scale.x
	fx.mote_count = 0
	shower.drops = 1050
	shower.intensity = .93
	shower.wind = -.36
	shower.speed = .74
	shower.ripples = 0
	shower.mist_centers = PackedVector2Array(
		[Vector2(155, 593), Vector2(410, 530), Vector2(338, 731), Vector2(P.CORNER.x, 758)]
	)
	for layer in [
		skyline,
		alley,
		hotel,
		suites,
		gutters.spray,
		escape,
		lamplight,
		neighbour,
		alley.fixture,
		street,
		bridge,
		shower,
		gutters,
		fx
	]:
		add_child(layer)
	street.place_sidewalk(sidewalk, service)
	sidewalk.landed.connect(cue.emit)
	street._cab.vented.connect(cue.emit)
	yard = Vector2(1414., 574.)
	street.viaduct.add_child(pigeons)
	pigeons.setup(PERCH, 6, 1.28, -1.)
	shower.bank.material.set_shader_parameter("avenue", true)
	for i in P.COUNT:
		# A Node2D parent retains both axes of the projected window, including
		# shear. Control.size and actor bones remain in the illustrator's units.
		var frame := Node2D.new()
		frame.transform = P.pose(P.opening(i), P.APERTURE, Room.SIZE)
		planes.append(frame.transform)
		inverses.append(frame.transform.affine_inverse())
		suites.add_child(frame)
	super()


# Peek at the next booking. Browsing briefings can build several stages
# before Begin, so only the controller consumes a booking when play starts.
func reserve(remaining: Array[int], previous: int) -> void:
	if remaining.is_empty():
		remaining.assign(REGISTER)
		remaining.shuffle()
		if remaining.back() == previous:
			var other := randi_range(0, remaining.size() - 2)
			remaining[-1] = remaining[other]
			remaining[other] = previous
	grey_room = remaining.back()
	# Any other suite can have the same lamp and cage. A fixed pairing
	# would let the two windows alone identify the smoker.
	var choices := REGISTER.duplicate()
	choices.erase(grey_room)
	visitor_room = choices.pick_random()


func start() -> void:
	super()
	receiver.begin_round()
	pigeons.reset()
	gutters.reset()
	for r in rooms:
		r.get_parent().remove_child(r)
		r.queue_free()
	rooms.clear()
	shades.clear()
	for i in P.COUNT:
		var r := Room.new()
		var style := ""
		var who := "guest"
		if i == grey_room:
			target = r
			who = "target"
			style = "suite"
		elif i == visitor_room:
			who = "guard"
			style = "suite"
		elif i in [5, 10, 14]:
			style = "lamp"
		elif i in [6, 11, 17]:
			style = "bird"
		r.furnish(i, style, who)
		rooms.append(r)
		suites.get_child(i).add_child(r)
		shades.append(r.drape)
	for layer in [skyline, alley, neighbour, hotel, escape, service, street, sidewalk, bridge, fx]:
		layer.reset()


func room_point(i: int, local: Vector2) -> Vector2:
	return planes[i] * local


func annex_at(i: int) -> Vector2:
	return room_point(i, Vector2(4., 46.))


func suite_at(at: Vector2) -> Room:
	return room_at(at)


func room_at(at: Vector2) -> Room:
	for i in rooms.size():
		if CABIN.has_point(inverses[i] * at):
			return rooms[i]
	return null


func center(i: int) -> Vector2:
	return room_point(i, Room.SIZE * .5)


func focus_label(at: Vector2) -> String:
	if street.viaduct.signal_at(at):
		return "Line held" if street.viaduct.cut else "Rail signal"
	if street.train_at(at):
		return "Local train"
	var key: int = service.lookup(service.transform.affine_inverse() * at)
	if key >= 0 and key != service.LINE:
		return "Transformer" if service.powered else "Power out"
	var r = room_at(at)
	if r:
		return "Room %d0%d" % [4 - r.index / COLUMNS, 1 + r.index % COLUMNS]
	if bridge.lamp_at().distance_to(at) < 39.:
		return "River lamp"
	if alley.lamp_at(at):
		return "Alley lamp"
	if at.x >= 1490.:
		return "Pharmacy"
	var bank := P.project(P.p(0., 570.), drift)
	return "East River" if at.x < bank.x and at.y < bank.y else "The Marlowe"


func _trigger(at: Vector2) -> String:
	# Foreground occluders take priority in exactly the order they are painted.
	var material: String = bridge.strike(at)
	if material != "":
		return material
	material = street.strike(at)
	if material != "":
		return material
	material = service.strike(service.transform.affine_inverse() * at)
	if material == "fuse":
		hotel.cut_power()
		for r in rooms:
			r.blackout(clock)
		cue.emit("breaker", at)
	elif material == "phone":
		target.draw_out(clock, "phone" if target.lit else "match")
		cue.emit("ring", center(target.index))
	if material != "":
		return material
	material = alley.strike_fixture(at)
	if material != "":
		return material
	material = neighbour.strike(at)
	if material == "glass":
		var local: Vector2 = at - neighbour.position
		var radio := receiver.resolve_shot(receiver.transform.affine_inverse() * local)
		if not radio.is_empty():
			return radio
	if material != "":
		return material
	material = escape.strike(at)
	if material != "":
		return material
	var room := room_at(at)
	if room:
		var contact := inverses[room.index] * at
		material = room.strike(contact)
		gutters.jar_sill(room.index, contact.x, clock + offset)
		if material == "mark":
			publish("route." + target.route)
		return material
	return _background_hit(at)


func _background_hit(at: Vector2) -> String:
	var rest := P.unproject(at, drift)
	var material: String = hotel.strike(rest)
	if material != "":
		return material
	if hotel.contains(rest):
		return "stone"
	material = alley.strike_background(at)
	if material != "":
		return material
	material = skyline.strike(at)
	if material != "":
		return material
	return "air"


func shoot(at: Vector2) -> String:
	var kind := _trigger(at)
	var t := clock + offset
	pigeons.startle(t)
	skyline.startle(t, at)
	neighbour.startle(t)
	if at.y > 490. or kind in ["fuse", "rope", "body"]:
		sidewalk.scare(at - sidewalk.position)
	if kind not in ["train", "air", "window", "mark", "decoy", "body", "phone", "fuse"]:
		for r in rooms:
			if center(r.index).distance_squared_to(at) < 158. * 158.:
				r.react(clock, r == room_at(at))
	return report(at, kind)


func impact_material(at: Vector2, kind: String, fallback: String) -> String:
	if kind == "ash":
		# The coal supplies its own spray at the scale of the window.
		return "air"
	if kind == "train" and street.glazing_at(at):
		return "glass"
	return fallback


func burst(at: Vector2, kind: String) -> void:
	var r := room_at(at)
	var floor_y := room_point(r.index, Vector2(54., 89.)).y if r else minf(861., at.y + 68.)
	# The street paper and hotel newspaper carry no wax seal.
	fx.burst(at / fx.scale, "newsprint" if kind == "paper" else kind, floor_y / fx.scale.y)


func advance(dt: float) -> void:
	var before := clock
	super(dt)
	target.advance(clock)
	var ignition := target.reveal_at + 2.85
	if target.route == "match" and before < ignition and clock >= ignition:
		cue.emit("match", center(target.index))
	if not street.viaduct.cut and fposmod(clock + offset - 13., 26.) < dt:
		cue.emit("rail", P.project(P.p(720., 366.), drift))
	idle(dt, clock + offset)


func idle(dt: float, at: float) -> void:
	# The train runs through the briefing as well as the playable round.
	# Never leave birds on the line if the player studies the case first.
	var flush_at: float = street.first_arrival(PERCH.x) - .89
	if not street.viaduct.cut and at >= flush_at:
		pigeons.startle(flush_at)
	var sound_at := pigeons.launched + .165
	if at - dt < sound_at and at >= sound_at:
		cue.emit("pigeons", street.viaduct.position + PERCH)
	fx.update_scene(dt, at)
	service.reduced = reduced
	service.present(at, dt)
	if escape.advance(dt):
		# The stop rings through the three landings to the corner rooms
		# beside them. Walkers already running keep their direction.
		var foot := escape.foot() + drift * P.LENS * P.return_depth(Escape.LADDER.x)
		cue.emit("ladder", foot)
		sidewalk.scare(foot - sidewalk.position)
		for floor_index in P.FLOORS:
			rooms[(floor_index + 1) * P.COLUMNS - 1].react(clock, false)
	if bridge.advance(dt):
		var landing: Vector2 = bridge.lamp_at()
		impact.emit(landing, "lamp")
		sidewalk.scare(landing - sidewalk.position)


func aftermath(dt: float, at: float) -> void:
	idle(dt, at)


func _stage_camera() -> void:
	hotel.material.set_shader_parameter("drift", drift)
	lamplight.material.set_shader_parameter("drift", drift)
	for i in P.COUNT:
		# Rebuild from the immutable address, never the last frame's pose.
		var pose := P.pose(P.opening(i), P.APERTURE, Room.SIZE, drift)
		planes[i] = pose
		inverses[i] = pose.affine_inverse()
		suites.get_child(i).transform = pose
	# Fit the switchboard to the front and the tanks to the alley.
	# Only interpolate the parallax displacement, keeping the boxes level.
	var left := Vector2(service.BELL.x, 749.)
	var right := Vector2(service.BOX.x, 738.)
	var a := P.project(left, drift)
	var slope := (P.depth(right) - P.depth(left)) / (right.x - left.x)
	var axis := Vector2.RIGHT + drift * P.LENS * slope
	service.transform = Transform2D(axis, Vector2.DOWN, a - left.x * axis - left.y * Vector2.DOWN)
	sidewalk.position = drift * P.LENS * P.WALK_DEPTH


func _pool(x: float, y: float, radius: float, strength: float) -> Vector4:
	var w := P.project(P.p(x, y), drift)
	return Vector4(w.x, w.y, 1. / radius, strength)


# Project weather into the same view as the fixtures. The pharmacy
# and street lamp keep their independent circuits in a hotel outage.
func _avenue_rain(train: Rect2) -> void:
	var wet = shower.bank.material
	var dark: int = hotel.dark_lamps()
	var side: Vector2 = alley.LAMP + alley.fixture.position
	var door := P.wall(Escape.BULB.x, Escape.BULB.y, Escape.BULB.z)
	door += drift * P.LENS * P.return_depth(Escape.BULB.x)
	wet.set_shader_parameter("avenue_lamps", PackedVector4Array([
		_pool(hotel.LAMPS[0], 547., 100., float((dark & 1) == 0)),
		_pool(hotel.LAMPS[3], 547., 100., float((dark & 8) == 0)),
		Vector4(side.x, side.y, 1. / 84., float(alley.lit)),
		Vector4(door.x, door.y, 1. / 53., float(escape.exit_lit()))
	]))
	var sign_at: Vector2 = neighbour.position + neighbour._projected(Vector2(40, 235))
	wet.set_shader_parameter(
		"pharmacy", Vector4(sign_at.x, sign_at.y, 1. / 79., float(neighbour.sign_lit))
	)
	var lens: Vector2 = train.position + street.Local.HEAD * street.COACH_SCALE
	wet.set_shader_parameter("express", Vector4(lens.x, lens.y, -1., float(street.headlight_on())))
	var cab = street._cab
	shower.headlamps(
		cab.transform * cab.LENSES[0], cab.transform * cab.LENSES[1], 1., cab.lenses() * .64
	)


func present(lens_drift: Vector2) -> void:
	drift = lens_drift
	_stage_camera()
	# A window at the reticle still sees the correct wall when panning
	# against a camera limit. Recover its position in the actual lens.
	var half := get_viewport_rect().size * .5
	var camera := transform
	if get_parent() is Node2D:
		camera = get_parent().transform * transform
	var t := clock + offset
	var phase := fposmod(t + 12., 27.)
	var flash := (
		0. if reduced else .61 * smoothstep(.0, .16, phase) * (1. - smoothstep(.16, .88, phase))
	)
	var sweep := -300. + 2200. * fposmod(t / 17. + .12, 1.)
	skyline.present(t, drift, flash)
	for r in rooms:
		var beam := .45 * (1. - smoothstep(0., 155., absf(center(r.index).x - sweep)))
		var view := Vector2.ONE - (camera * center(r.index)) / half
		view = view.clamp(-Vector2.ONE * 1.4, Vector2.ONE * 1.4)
		r.present(clock, t, service.powered, flash, beam, view)
		hotel.spills[r.index] = (
			r.interior.spill * r.level if r.lit else Color(1., .35, .08) * r._flare * .64
		)
	hotel.present(t, flash, sweep, service.powered)
	lamplight.illuminate(t, hotel, flash, drift, reduced)
	street._street.wings = hotel.wings
	street.set_neon(hotel.blade_power, hotel.marquee_power, hotel.dark_lamps())
	street.river_lamp = bridge.lit
	street.reduced = reduced
	# Feed the iron, utility enamel and wet street from the same switch
	# before moving the train. The escape receives the train's final pose below.
	var kitchen_lit: bool = service.powered and escape.bulb_intact
	street.kitchen_lit = kitchen_lit
	service.kitchen_lit = kitchen_lit
	service.alley_lit = alley.lit
	service.wall_lit = (hotel.dark_lamps() & 8) == 0
	neighbour.alley_lit = alley.lit
	var shops := 0
	for i in 4:
		if neighbour.shop_lit(i):
			shops |= 1 << i
	street.district(service.powered, hotel.spills, sweep, alley.lit, neighbour.sign_lit, shops)
	street._street.set_library(hotel._active(hotel.FIRST_SHADE))
	street.present(t, drift, flash)
	pigeons.present(t)
	var train: Rect2 = street.train_rect()
	var express := Vector4(
		train.position.x, train.end.x, float(street.headlight_on()), float(alley.lit)
	)
	escape.present(t, drift, flash, alley.lit, service.powered, express)
	neighbour.present(t, drift, flash, train, street.headlight_on())
	receiver.render_world(t, drift)
	receiver.modulate = Color.WHITE if neighbour.shop_lit(0) else Color(.58, .59, .83)
	alley.present(t, drift, flash, train)
	hotel.material.set_shader_parameter("express", express)
	# The moving reflection belongs to the street. The drops stay on the
	# sash as it lifts. Use this frame's light state, including a broken lens.
	for i in P.COUNT:
		rooms[i].glass.reflect_street(center(i), express, drift, reduced)
	var bulb := Escape.BULB
	hotel.material.set_shader_parameter(
		"exit_bulb", Vector4(bulb.x, bulb.y, bulb.z, float(escape.exit_lit()))
	)
	bridge.present(t, drift, flash, express)
	var at: Vector2 = bridge.lamp_at()
	street.light_walkers(Vector3(at.x, at.y, float(bridge.lit)))
	sidewalk.present(t, service.powered, flash)
	shower.bank.material.set_shader_parameter(
		"pools",
		PackedVector4Array(
			[
				_pool(450., 555., 237., hotel.marquee_power),
				Vector4(at.x, at.y, 1. / 120., float(bridge.lit)),
				_pool(hotel.LAMPS[1], 547., 107., float((hotel.dark_lamps() & 2) == 0)),
				_pool(hotel.LAMPS[2], 547., 107., float((hotel.dark_lamps() & 4) == 0))
			]
		)
	)
	_avenue_rain(train)
	shower.render_world(t, drift)
	gutters.present(t, rooms, hotel.marquee_power, drift)
