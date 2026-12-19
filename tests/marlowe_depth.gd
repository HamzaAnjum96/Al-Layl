extends RefCounted
## Exercised by tests/new_york.gd in the same viewport as actual play.
## Keep the lens and the drift independent here. A fast pan can put a room
## on one side of the scope while foreground layers still move the other way.
const P = preload("res://missions/new_york/projection.gd")
const Escape = preload("res://missions/new_york/fire_escape.gd")
const AXIS := [-1., 0., 1.]
var suite
var game
var stage


func verify(tests) -> void:
	suite = tests
	game = suite.game
	stage = game.stage
	_elevations()
	for dx in AXIS:
		for dy in AXIS:
			game.reset()
			stage.clock = 5.3
			game.drift = Vector2(dx, dy)
			for power in [12, 4, 1]:
				game.power = power
				game.zoom = power
				if power == 1:
					game.aim = game.MID
					game.refresh()
				for room in stage.rooms:
					if power > 1:
						# Sample off-axis to separate glass, guest and furniture.
						game.aim = stage.center(room.index) + Vector2(356. * dx, 180. * dy) / power
						game.refresh()
					suite.check_opening(stage, room)
					_room(room)
			_impacts()
			_street()


func _elevations() -> void:
	# Check both elevations independently. Front bays stay equally
	# spaced. Only the alley wall converges with distance.
	suite.check(P.p(0, -21).distance_to(Vector2(415., 22.95)) < .01, "River cornice")
	suite.check(P.p(900, -21).distance_to(Vector2(1279., 22.95)) < .01, "Corner cornice")
	suite.check(absf(P.depth(P.p(0, 450)) + .2) < .01, "River end depth")
	suite.check(absf(P.depth(P.p(900, 450)) + .2) < .01, "Corner depth")
	suite.check(absf(P.depth(P.p(1222, 450)) - .05) < .01, "Return depth")
	# Neither the alley slope nor an unconstrained foreground ramp should
	# make a foot, wheel or the near edge of the road slip during a pan.
	for x in [0., P.RIVER.x, 900., P.CORNER.x, 1332., P.END.x, 1650.]:
		for y in [P.WALK_BACK, P.WALK_EDGE, P.TYRE_LINE, 862., 900.]:
			var at := Vector2(x, y)
			var depth := -.22 if y <= P.WALK_EDGE else -.74
			suite.check(is_equal_approx(P.depth(at), depth), "Street contact at %s" % at)
			for d in [Vector2.ONE, -Vector2.ONE]:
				var back := P.unproject(P.project(at, d), d)
				suite.check(back.distance_to(at) < .001, "Pick through kerb at %s" % at)
	for row in P.FLOORS:
		var origin := P.point(P.opening(row * P.COLUMNS))
		for col in P.COLUMNS:
			var loc := P.opening(row * P.COLUMNS + col)
			var start := P.point(loc)
			suite.check(
				start.distance_to(origin + Vector2(134.4 * col, 0.)) < .01,
				"Level row at bay %d" % col
			)
			suite.check(
				(P.point(loc + P.APERTURE) - start).distance_to(Vector2(76.8, 96.6)) < .01,
				"Uniform aperture at bay %d" % col
			)
	for wall in [Vector2(0, 900), Vector2(900, 1222)]:
		var left := P.p(wall.x, -21.)
		var right := P.p(wall.y, -21.)
		var h0 := P.p(wall.x, 670.).y - left.y
		var h1 := P.p(wall.y, 670.).y - right.y
		for i in range(1, 19):
			var t := i / 18.
			var x := lerpf(wall.x, wall.y, t)
			var expected := lerpf(left.x, right.x, t * h0 / lerpf(h1, h0, t))
			suite.check(absf(P.p(x, 670.).x - P.p(x, -21.).x) < .01, "Plumb jamb at %s" % x)
			suite.check(absf(P.p(x, 40.).x - expected) < .5, "Perspective spacing at %s" % x)
			for y in [-21., 132., 274., 416., 670.]:
				var a := P.p(wall.x, y)
				var b := P.p(wall.y, y)
				var error := absf((P.p(x, y) - a).cross((b - a).normalized()))
				suite.check(error < .25, "Straight course at %s, %s" % [x, y])


func _room(room) -> void:
	var label := "%s at %s× drift %s" % [room.index, game.power, game.drift]
	var half: Vector2 = game.get_viewport_rect().size * .5
	var view: Vector2 = Vector2.ONE - game.screen(stage.center(room.index)) / half
	var lighting: Vector4 = room.interior.material.get_shader_parameter("view")
	suite.check(Vector2(lighting.x, lighting.y).distance_to(view) < .01, "Room lens " + label)
	suite.check(
		room.interior.offset.distance_to(view * Vector2(4., 2.5)) < .01,
		"Furniture projection " + label
	)
	for surface in [room.guest.material, room.interior.material]:
		var across: Vector3 = surface.get_shader_parameter("across")
		var down: Vector3 = surface.get_shader_parameter("down")
		for pos in [Vector2(.25, .25), Vector2(107.75, 87.75)]:
			var pixel: Vector2 = game.screen(stage.room_point(room.index, pos))
			var sample := Vector3(pixel.x, pixel.y, 1.)
			var local := Vector2(sample.dot(across), sample.dot(down))
			suite.check(local.distance_to(pos) < .05, "Reveal follows the lens " + label)
	var guest = room.guest
	var offset: Vector2 = guest.get_parent().position
	suite.check(offset.distance_to(view * Vector2(3.6, 2.25)) < .01, "Guest projection " + label)
	if not guest.visible:
		return
	# Evaluate both sleeves and empty space along a horizontal cut through
	# the silhouette. The guest's parent moves independently of the glass.
	var mismatch := Vector2.INF
	for x in range(-15, 16):
		var bone := Vector2(x + .127, -47.31)
		var local: Vector2 = stage.inverses[room.index] * stage.to_local(guest.to_global(bone))
		var visible: bool = (
			stage.CABIN.has_point(local) and not room.drape.covers(local) and guest.hit(bone)
		)
		if room.is_visible_at(guest, local) != visible:
			mismatch = bone
			break
	suite.check(not mismatch.is_finite(), "Guest outline at %s in %s" % [mismatch, label])


func _street() -> void:
	var street = stage.street
	var taxi = street.get_node("Taxi")
	var d: Vector2 = game.drift
	for rest in [P.p(0, 50), P.p(900, 400), P.p(1222, 500), Vector2(732, 796), street.STEAM]:
		var projected := P.project(rest, d)
		suite.check(P.unproject(projected, d).distance_to(rest) < .01, "Invert depth %s" % rest)
	var expected := Vector2(173, 813) - d * Vector2(5.2, 1.5)
	suite.check(taxi.position.distance_to(expected) < .1, "Cab depth %s" % d)
	for axle in taxi.WHEELS:
		var base := Vector2(axle, 0.)
		var patch: Vector2 = street.ground(taxi.PARKED + base)
		suite.check(patch.distance_to(taxi.transform * base) < .01, "Tyre on road at %s" % d)
	var vent: Vector2 = street._plume.position
	suite.check(vent.distance_to(P.project(street.STEAM, d)) < .01, "Grate depth %s" % d)
	if d.x != 0.:
		suite.check(
			(vent.x - street.STEAM.x) * d.x < 0. and stage.skyline._plates[0].position.x * d.x > 0.,
			"Steam opposes the skyline"
		)
	suite.check(stage._trigger(vent) == "steam", "Hit moving grate %s" % d)
	suite.check(
		stage._trigger(taxi.transform * taxi.REAR_LAMP) == "glass" and not taxi._tail,
		"Hit tail lamp %s" % d
	)
	var walk = stage.sidewalk
	for walker in walk.people:
		var patch: Vector2 = street.ground(walker.anchor)
		suite.check(patch.distance_to(walk.transform * walker.anchor) < .01, "Feet on paving %s" % d)
	var chest: Vector2 = walk.transform * walk.chest(2)
	suite.check(walk.position.distance_to(d * P.LENS * -.22) < .08, "Sidewalk depth %s" % d)
	suite.check(stage._trigger(chest) == "body" and walk.down(2), "Hit pedestrian %s" % d)
	var grid = stage.service
	var box: Vector2 = grid.transform * (grid.box_at(0) + Vector2(-14.95, -26.95))
	suite.check(stage.focus_label(box) == "Transformer", "Transformer label %s" % d)
	var line: Vector2 = grid.transform * (grid.BELL + grid.CABINET.end - Vector2(.05, .05))
	var stone: Vector2 = grid.transform * (grid.BELL + Vector2(15.1, 0.))
	var pipe: Vector2 = grid.transform * (grid.BELL + Vector2(-6., -31.))
	suite.check(stage.focus_label(line) == "The Marlowe", "Unmarked cabinet %s" % d)
	suite.check(stage._trigger(stone) == "stone" and grid.connected, "Clear the box %s" % d)
	suite.check(stage._trigger(pipe) == "metal" and grid.connected, "Only the conduit %s" % d)
	suite.check(
		stage._trigger(line) == "phone" and not grid.connected and grid.powered, "Hit line %s" % d
	)
	suite.check(stage._trigger(box) == "fuse" and not grid.powered, "Hit transformer %s" % d)


func _impacts() -> void:
	# Clip the inside of each pier contact. A shot at the centre would
	# still pass if the projector were omitted from the hit path.
	for row in 3:
		for col in 5:
			var rest := P.p(170. + 140. * col, 115. + 142. * row)
			var direction := (P.project(rest, stage.drift) - rest).sign()
			var edge := P.p(170. + 140. * col + 9.95 * direction.x, 115. + 142. * row)
			var at := P.project(edge, stage.drift)
			suite.check(stage._trigger(at) == "neon", "Lit pier at %s" % at)
			suite.check(stage._trigger(at) == "metal", "Burnt pier at %s" % at)
	# The alley return carries no glass. The elevated rail still crosses
	# it, and its doors, ironwork and kitchen bulb follow the lens.
	var rail: Vector2 = stage.street.viaduct.position + Vector2(P.wall(150., 0.).x, 499.)
	suite.check(stage._trigger(rail) == "metal", "Steel over return")
	var d: Vector2 = stage.drift
	for deck in Escape.DECKS:
		var door: Vector2 = suite._door_face(Escape.DOOR, deck - Escape.DOOR_HEIGHT, deck)
		var dents: int = stage.hotel._dents.size()
		suite.check(
			door != Vector2.INF and stage._trigger(door) == "metal",
			"Door at %d past the ironwork at %s" % [deck, d]
		)
		suite.check(stage.hotel._dents.size() == dents + 1, "Dent on door %d at %s" % [deck, d])
	var exit: Vector2 = suite._door_face(Escape.EXIT, Escape.EXIT_TOP, Escape.STEP_TOP)
	suite.check(stage._trigger(exit) == "metal", "Kitchen door at %s" % d)
	var stile: Vector2 = suite._iron(10.9, 480., 5.)
	suite.check(stage._trigger(stile) == "metal", "Fixed ladder at %s" % d)
	stage.escape.reset()
	var bulb: Vector2 = suite._iron(Escape.BULB.x, Escape.BULB.y, Escape.BULB.z)
	suite.check(stage._trigger(bulb) == "lamp", "Kitchen bulb at %s" % d)
	for entry in [[0, "fixture", "lamp"], [0, "poster", "wood"], [6, "cage", "metal"]]:
		var room = stage.rooms[entry[0]]
		var radius: float = {"fixture": 6.6, "poster": 9.8, "cage": 10.8}[entry[1]]
		var local: Vector2 = (
			room.interior.get(entry[1]) + room.interior.offset + Vector2.DOWN * radius
		)
		var at: Vector2 = stage.room_point(room.index, local)
		suite.check(stage._trigger(at) == entry[2], "Shifted %s at %s" % [entry[1], at])
