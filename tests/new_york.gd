extends SceneTree
## Use real viewport events so a misplaced control, disconnected trigger or
## zoom-dependent coordinate error fails the run even if simulation tests pass.
const P = preload("res://missions/new_york/projection.gd")
const Escape = preload("res://missions/new_york/fire_escape.gd")
const Depth = preload("res://tests/marlowe_depth.gd")
var game
var failed := 0
var checks := 0
var out_dir := "res://build"


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func _initialize() -> void:
	main.call_deferred()


func snap(id: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame.save_png(out_dir + "/" + id + ".png") == OK, "Write frame " + id)
	print(id, "  ", game.result, "  ", game.last_kind, "  ", game.rounds)


func touch(pos: Vector2, press: bool, index := 0) -> void:
	var finger := InputEventScreenTouch.new()
	finger.index = index
	finger.position = pos
	finger.pressed = press
	root.push_input(finger, true)


func tap(pos: Vector2) -> void:
	touch(pos, true)
	touch(pos, false)


func run_for(seconds: float) -> void:
	for i in roundi(seconds * 20.):
		game._process(.05)


func select_room(n: int) -> void:
	var rect: Rect2 = game.hud.DIRECTORY
	var cell := Vector2(n % P.COLUMNS + .5, n / P.COLUMNS + .5)
	tap(rect.position + cell * rect.size / Vector2(P.COLUMNS, P.FLOORS))
	check(game.aim.distance_to(game.stage.center(n)) < .01, "Directory pans to %s" % n)


func room_point(room, local: Vector2) -> Vector2:
	return game.stage.room_point(room.index, local)


func _facade(x: float, y: float) -> Vector2:
	return P.project(P.p(x, y), game.stage.drift)


# A point on the fire escape, off the alley wall, where the lens shows it.
func _iron(u: float, y: float, n: float) -> Vector2:
	return P.wall(u, y, n) + game.stage.drift * P.LENS * P.return_depth(u)


# The first point of a steel door that shows between the ironwork.
func _door_face(span: Vector2, top: float, bottom: float) -> Vector2:
	var y := top + 3.
	while y < bottom - 2.:
		var u := span.x + 2.
		while u < span.y - 2.:
			var at := _facade(900. + u, y)
			if not game.stage.escape.covers(at):
				return at
			u += 2.
		y += 3.
	return Vector2.INF


func check_opening(s, room) -> void:
	# Cross-check projectile coordinates against the actual canvas transform,
	# including the level sill of each recessed opening.
	var i: int = room.index
	var center: Vector2 = s.center(i)
	var middle: Vector2 = P.opening(i) + P.APERTURE * .5
	var rear: Vector2 = P.project(P.point(middle), s.drift) + P.LENS * s.drift * P.RECESS
	check(center.distance_to(rear) < .25, "Room %d centered in the masonry" % i)
	var slope := room_point(room, Vector2(96, 82)) - room_point(room, Vector2(12, 82))
	check(
		absf(slope.y) < .001 and absf(slope.x - 59.73333) < .01,
		"Sill %d stays parallel to camera" % i
	)
	var address := "Room %d0%d" % [4 - i / P.COLUMNS, 1 + i % P.COLUMNS]
	check(s.focus_label(center) == address, "Correct front room address " + address)
	var top := Vector2(54, 1)
	var bottom := Vector2(54, 87)
	for local in [Vector2(1, 44), Vector2(107, 44), top, bottom, Vector2(54, 44)]:
		var point := room_point(room, local)
		var rendered: Vector2 = s.to_local(room.glass.to_global(local))
		var furniture: Vector2 = s.to_local(room.interior.to_global(local - room.interior.offset))
		check(
			rendered.distance_to(point) < .05 and furniture.distance_to(point) < .05,
			"Room %d paint and picking agree at %s" % [i, local]
		)
		check(s.room_at(point) == room, "Shot maps to room %d at %s" % [i, local])
	for local in [Vector2(-1, 44), Vector2(109, 44), Vector2(54, -1), Vector2(54, 89)]:
		check(
			s.room_at(room_point(room, local)) == null, "Masonry stops a shot outside room %d" % i
		)
	var cloth: Vector2 = s.annex_at(i)
	check(
		(
			s.suite_at(cloth) == room
			and s.room_at(cloth) == room
			and s.focus_label(cloth) == s.focus_label(center)
			and s.shades[i].lit == room.lit
			and not s.shades[i].torn
		),
		"Curtain %d is part of the same opening and circuit" % i
	)


func check_moving_lens(room) -> void:
	# A one-frame delay here makes sleeves and curtains bleed onto the brick
	# only during a zoom. Compare the live clipping uniforms to the reticle.
	run_for(.1)
	check_mask(room)
	run_for(.55)


func check_mask(room) -> void:
	var local := Vector2(101, 81)
	var pixel: Vector2 = game.screen(room_point(room, local))
	var sample := Vector3(pixel.x, pixel.y, 1.)
	for surface in [room.guest.material, room.interior.material]:
		var across: Vector3 = surface.get_shader_parameter("across")
		var down: Vector3 = surface.get_shader_parameter("down")
		var drawn := Vector2(sample.dot(across), sample.dot(down))
		check(drawn.distance_to(local) < .05, "Room %d stays in its frame during zoom" % room.index)


func check_photo(s) -> void:
	var time_before: float = s.clock
	var steam: Vector3 = s.street._vapor.get_shader_parameter("draft")
	var lamp: float = s.bridge._sway
	var fabric: float = s.sidewalk.people[0].gust
	var pose: Transform2D = game.get_node("World").transform
	game.pause(true)
	game.command("photo")
	game.photo.tick(3.)
	for centre in [Vector2(879., 258.), Vector2(1160., 379.), Vector2(307., 748.)]:
		game.photo.scale = 4.
		game.photo.centre = centre
		game.photo.compose()
		await RenderingServer.frame_post_draw
		check(
			s.street._vapor.get_shader_parameter("draft") == steam
			and s.bridge._sway == lamp
			and s.sidewalk.people[0].gust == fabric,
			"Frozen wind is registered to the street across photo pans"
		)
		for room in s.rooms:
			check_mask(room)
		var road = s.street._street
		var view: Vector3 = road._detail.get_shader_parameter("view")
		var point: Vector2 = road.global_transform * road.STEAM
		var world := (point - Vector2(view.x, view.y)) * view.z
		check(world.distance_to(road.STEAM) < .02, "The street grate stays in its frame")
	game.photo.leave()
	await RenderingServer.frame_post_draw
	check(
		game.get_node("World").transform == pose and s.clock == time_before, "Restore frozen frame"
	)
	for room in s.rooms:
		check_mask(room)
	game.pause(false)


func pixels() -> PackedByteArray:
	for i in 2:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_data()


func check_outage(s) -> void:
	check(not s.escape.exit_lit(), "Hotel mains also feed the kitchen bulb")
	check(not s.service.powered and s.service.connected, "Hotel dark, phone line still live")
	check(
		s.hotel.marquee_power == 0. and s.hotel.blade_power == 0. and s.hotel.dark_lamps() == 15,
		"Outage extinguishes the marquee and all four entrance lamps"
	)
	var street = s.street.get_node("MarloweAvenue")
	check(
		street.marquee == 0. and street.blade == 0. and street.dark_lamps == 15,
		"No reflection from unpowered fixtures"
	)
	for i in P.COUNT:
		check(not s.rooms[i].lit and not s.shades[i].lit, "Suite %d and curtain are dark" % i)


func check_repair(s) -> void:
	check(
		s.escape.exit_lit() and s.escape.bulb_intact and s.hotel._dents.is_empty(),
		"Kitchen exit restored"
	)
	check(s.service.powered and s.service.connected, "Replay restores the grid and phone line")
	check(
		s.hotel.marquee_power == 1. and s.hotel.blade_power == 1. and s.hotel.dark_lamps() == 0,
		"Replay restores all entrance lights"
	)
	for i in P.COUNT:
		check(s.rooms[i].lit and s.shades[i].lit, "Suite %d and curtain have power again" % i)


func mean_luma(frame: Image, area: Rect2i) -> float:
	var total := 0.
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			total += frame.get_pixel(x, y).get_luminance()
	return total / area.get_area()


func winner(id: String) -> void:
	# A directory tap centres the window at that instant. Once the lens
	# settles, aim again at the visible silhouette using the current pose.
	var target = game.stage.target
	var chest: Vector2 = target.mark.to_global(Vector2(0., -48.))
	tap(chest)
	var local: Vector2 = game.stage.inverses[target.index] * game.aim
	check(target.is_visible_at(target.mark, local), "Aim reaches the smoker for " + id)
	tap(game.hud.FIRE)
	check(game.last_kind == "mark" and game.result == id and game.won(), "Correct route " + id)
	check(game.impact.active, "Decisive frame at the window")
	run_for(1.65)


func inspect_at(at: Vector2) -> void:
	tap(at)
	for i in 2:
		tap(game.hud.SCOPE)
	run_for(.85)
	check(game.zoom == 4. and game.aim.distance_to(at) < .01, "4× inspection at %s" % at)


func check_cab_cover(s) -> void:
	# Start the same dash twice. At this instant the passenger door hides
	# the running woman's leg while her upper body clears the taxi roof.
	for covered in [true, false]:
		game.reset()
		check(
			game.fire(s.street.ground(s.street.STEAM)) == "steam", "Steam startles the pedestrians"
		)
		run_for(2.05)
		var runner = s.sidewalk.people[0]
		var shin: Vector2 = runner.bones[s.sidewalk.Cuts.SHIN] * Vector2(0, 18)
		var point: Vector2 = shin if covered else s.sidewalk.chest(0)
		check(s.sidewalk.visible_at(point) == 0, "The runner occupies the point behind the cab")
		if covered:
			check(
				(
					game.fire(s.sidewalk.transform * point) == "metal"
					and not s.sidewalk.down(0)
					and game.result == ""
				),
				"The door shields a passing pedestrian's legs"
			)
		else:
			check(
				(
					game.fire(s.sidewalk.transform * point) == "body"
					and s.sidewalk.down(0)
					and game.result == "innocent"
				),
				"The exposed part of the same pedestrian can still be hit"
			)
	game.reset()


func _check_taxi_tyres(s, taxi, focus: Vector2) -> void:
	# Aim through the scope at the hubs as they move with the suspension.
	var height: float = taxi.position.y
	inspect_at(focus)
	var rear := Vector2(taxi.WHEELS[0], taxi.AXLE)
	var front := Vector2(taxi.WHEELS[1], taxi.AXLE)
	var foot: Vector2 = s.sidewalk.people[0].anchor
	tap(game.screen(taxi.transform * rear))
	tap(game.hud.FIRE)
	check(
		game.last_kind == "wheel" and game.message_time > 0. and game.message != "",
		"A scoped tyre hit gives feedback"
	)
	var hiss: AudioStream = game.sound.CUES["puncture"]
	check(
		game.sound._effects.any(func(voice): return voice.stream == hiss),
		"Play the escaping air sound"
	)
	check(taxi.is_flat(0) and not taxi.is_flat(1), "A rear puncture leaves the front inflated")
	run_for(.4)
	tap(game.hud.PAUSE)
	var settling: Transform2D = taxi.transform
	run_for(.75)
	check(game.paused and taxi.transform == settling, "Pause freezes the suspension")
	tap(game.hud.CONTINUE.get_center())
	run_for(1.9)
	check(taxi.rotation < -.01, "The rear drops towards the road")
	check(s.sidewalk.people[0].anchor.x > foot.x + 50., "The puncture scares a nearby pedestrian")
	tap(game.screen(taxi.transform * rear))
	tap(game.hud.FIRE)
	check(game.last_kind == "metal", "A flat tyre cannot pop twice")
	run_for(1.4)
	tap(game.screen(taxi.transform * front))
	tap(game.hud.FIRE)
	check(game.last_kind == "wheel" and taxi.is_flat(0) and taxi.is_flat(1), "Both tyres can pop")
	run_for(2.)
	check(
		(
			absf(taxi.rotation) < .005
			and taxi.position.y > (taxi.transform * taxi._mirror.transform).origin.y + 2.
		),
		"The cab sits lower and level on two flats"
	)
	check(game.rounds == 2 and game.result == "", "Cab damage costs ammunition only")
	tap(game.screen(focus))
	run_for(.45)
	await snap("nyc-flats")
	tap(game.screen(taxi.transform * taxi.REAR_LAMP))
	tap(game.hud.FIRE)
	check(
		game.last_kind == "glass" and not taxi._tail and taxi.lamp,
		"The rear lamp moves with the chassis and breaks independently"
	)
	game.reset()
	check(taxi._tail, "Replay restores the rear lamp")
	check(
		not taxi.is_flat(0) and not taxi.is_flat(1) and absf(taxi.position.y - height) < 1.,
		"Replay reinflates both tyres and restores the body height"
	)


func check_radiator(taxi) -> void:
	var vapor = taxi.radiator
	var at := Vector2(226., -31.)
	check(not vapor.visible and vapor.born < 0., "No steam from an intact cab")
	check(game.fire(taxi.transform * at) == "steam", "The bare radiator bars can rupture")
	run_for(.54)
	var born: float = vapor.born
	var initial: Vector3 = vapor._cloud.get_shader_parameter("air")
	check(vapor.visible and initial.x > .5, "Steam rises from the grille")
	check(vapor._jets.size() > 5, "Droplets leave the grille under pressure")
	game.pause(true)
	run_for(.75)
	check(
		game.paused and vapor._cloud.get_shader_parameter("air") == initial,
		"Pause freezes the radiator and wind"
	)
	game.pause(false)
	run_for(.6)
	check(game.fire(taxi.transform * taxi.LENSES[1]) == "headlight", "Hit a lamp through steam")
	run_for(.86)
	var lights: Vector4 = vapor._cloud.get_shader_parameter("lamps")
	check(lights.x == 1. and lights.y == 0., "The surviving beam lights the same mist")
	check(game.fire(taxi.transform * at) == "metal", "The radiator cannot rupture twice")
	run_for(.9)
	check(vapor.born == born, "A repeat strike leaves the first pressure loss in flight")
	check(
		game.fire(taxi.transform * Vector2(taxi.WHEELS[1], taxi.AXLE)) == "wheel",
		"The tyre can still take a hit"
	)
	run_for(.6)
	check(
		(vapor.transform * vapor.tip).distance_to(at) < .01,
		"The nozzle follows the bonnet as the suspension drops"
	)
	check(absf((taxi.transform * vapor.transform).get_rotation()) < .001, "The spray stays level")
	run_for(3.6)
	check(not vapor.visible, "A cold grille stops drawing vapour")
	game.reset()
	check(vapor.born < 0. and vapor._jets.is_empty(), "Replay clears droplets and pressure")
	check(game.fire(taxi.transform * Vector2(202., -53.)) == "metal", "Bonnet shields the engine")
	check(vapor.born < 0., "A hit beside the radiator leaves the core intact")
	game.reset()


func check_street(s) -> void:
	# The trestle's lamp is close to the player, so its drop must be tracked
	# in world space. The shot severs the chain before the lamp can break.
	var start: Vector2 = s.bridge.lamp_at()
	check(
		s.bridge.strike(s.bridge.position + Vector2(161, 217)) == "metal" and s.bridge.lit,
		"Solid lamp bracket"
	)
	check(s.bridge.strike(s.bridge.position + Vector2(168, 202)) == "", "Air behind the bracket")
	check(s.bridge.lit and game.fire(start) == "lamp" and not s.bridge.lit, "Break the glass")
	game.reset()
	check(s.bridge.lit and game.fire(s.bridge.hook_at()) == "rope", "Cut the hanger")
	run_for(.3)
	var corner: Vector2 = s.bridge.lamp_at() + Vector2(27, -22).rotated(s.bridge._angle())
	check(s.bridge.strike(corner) == "metal" and s.bridge.lit, "Strike the tilted shade in mid-air")
	check(s.bridge.lamp_at().y > start.y, "The lamp falls under its severed chain")
	run_for(1.7)
	check(not s.bridge.lit and s.service.powered, "The lamp lands without tripping the hotel")
	game.reset()
	check(s.bridge._chips.is_empty() and s.bridge._dents.is_empty(), "Repair the bracket and shade")
	check(game.fire(_facade(170, 115)) == "neon", "Break the uplight between rooms")
	run_for(1.)
	check(game.fire(_facade(170, 115)) == "metal", "A broken fixture stays dark")
	run_for(1.)
	check(game.fire(Vector2(360, 268)) == "air", "The open sky has no invisible wall")
	game.reset()
	var paving = s.street.get_node("MarloweAvenue")
	var bar := Vector2(118, 690)
	check(
		s.street.strike(s.street.ground(bar + Vector2(0, 12))) == "",
		"The gap between rails stays open"
	)
	check(
		(
			game.fire(s.street.ground(bar)) == "metal"
			and not paving._scuffs.is_empty()
			and bar.distance_to(paving._scuffs[-1]) < .01
		),
		"A shot scars the river railing"
	)
	game.reset()
	check(paving._scuffs.is_empty(), "Rail damage clears on replay")
	var taxi = s.street.get_node("Taxi")
	check(
		paving.get_index() < s.sidewalk.get_index() and s.sidewalk.get_index() < taxi.get_index(),
		"The taxi is drawn in front of pedestrians on the pavement"
	)
	for person in s.sidewalk.people:
		var foot: Vector2 = person.anchor
		check(foot.y < 782. + .004 * foot.x, "Pedestrian stands on the pavement above the curb")
	for x in taxi.WHEELS:
		var tire: Vector2 = taxi.transform * Vector2(x, 0)
		check(tire.y > 792. + .004 * tire.x, "Taxi tires rest on the road")
	var focus := Vector2(307, 766)
	inspect_at(focus)
	await snap("nyc-cab")
	tap(game.screen(taxi.transform * taxi.PLATE.get_center()))
	tap(game.hud.FIRE)
	check(game.last_kind == "glass" and not taxi.topper, "Hit the taxi roof sign at 4×")
	run_for(1.3)
	check(
		game.fire(taxi.transform * taxi.LENSES[0]) == "headlight" and taxi.lamp,
		"One headlamp remains"
	)
	run_for(1.3)
	check(
		game.fire(taxi.transform * taxi.LENSES[1]) == "headlight" and not taxi.lamp,
		"Both headlamps out"
	)
	run_for(1.3)
	check(
		game.fire(taxi.transform * Vector2(taxi.WHEELS[1], taxi.AXLE)) == "wheel",
		"Puncture the front tyre"
	)
	run_for(1.6)
	check(taxi.rotation > .01 and taxi.is_flat(1), "The cab settles onto the flat front tyre")
	var reflection := Vector2(357, 833)
	check(
		(
			s.street.strike(s.street.ground(reflection)) == "stone"
			and not paving._chips.is_empty()
			and reflection.distance_to(paving._chips[-1]) < .01
		),
		"A shot at a reflected tyre chips the road"
	)
	check(
		s.street.strike(s.street.ground(Vector2(962, 791))) == "stone", "The curb face stops a shot"
	)
	game.reset()
	check(taxi.lamp and taxi.topper and is_zero_approx(taxi.rotation), "Taxi restored on replay")
	check(paving._chips.is_empty(), "Replay clears chips on the road")
	await _check_taxi_tyres(s, taxi, focus)
	check_radiator(taxi)
	inspect_at(Vector2(929, 770))
	await snap("nyc-street")
	tap(game.screen(s.street.ground(s.street.STEAM)))
	tap(game.hud.FIRE)
	check(game.last_kind == "steam", "Touch the steam grate through the scope")
	check_cab_cover(s)


func check_pedestrians(s) -> void:
	# An actor takes the impact first, even on a mission-ending shot.
	for i in 3:
		run_for(.45)
		var at: Vector2 = s.sidewalk.chest(i)
		check(s.sidewalk.visible_at(at) == i, "Pedestrian %d is exposed" % i)
		tap(game.screen(s.sidewalk.transform * at))
		tap(game.hud.FIRE)
		check(
			game.last_kind == "body" and s.sidewalk.down(i) and game.result == "innocent",
			"Pedestrian %d takes the hit before failure" % i
		)
		run_for(.4)
		check(
			game.finish < game.RESULTS_AT and s.sidewalk.chest(i).y > at.y + 8.,
			"Pedestrian %d visibly falls before the debrief" % i
		)
		game.reset()
		check(not s.sidewalk.down(i), "Pedestrian %d restored on replay" % i)
	var materials := ["metal", "wood", "paper"]
	for i in 3:
		run_for(1.6)
		var item: Vector2 = s.sidewalk.prop(i)
		var previous: Vector2 = s.sidewalk.chest(i)
		check(
			(
				game.fire(s.sidewalk.transform * item) == materials[i]
				and game.result == ""
				and not s.sidewalk.down(i)
			),
			"Pedestrian prop %d reacts independently" % i
		)
		run_for(1.)
		check(item.distance_to(s.sidewalk.prop(i)) > 12., "Pedestrian prop %d falls free" % i)
		if i == 0:
			# Check the flight independently of the runner and restore the pose.
			var lady = s.sidewalk.people[0]
			var previous_x: float = s.sidewalk.prop(0).x
			var west := true
			for frame in range(1, 51):
				lady.drop(s.sidewalk._clock + frame * .1)
				var x: float = s.sidewalk.prop(0).x
				west = west and x < previous_x
				previous_x = x
			check(west and previous_x < -375., "Umbrella clears the wide frame without reversing")
			lady.drop(s.sidewalk._clock)
		run_for(.35)
		var fleeing: Vector2 = s.sidewalk.chest(i)
		var change := (fleeing - previous).abs()
		check(change.x > 55. and change.y < 15., "Pedestrian %d flees along the curb" % i)
		check(
			(
				game.fire(s.sidewalk.transform * fleeing) == "body"
				and s.sidewalk.down(i)
				and game.result == "innocent"
			),
			"Pedestrian %d stays hittable while running" % i
		)
		game.reset()


func _check_lobby(s) -> void:
	inspect_at(_facade(450, 558))
	await snap("nyc-lobby")
	tap(game.screen(_facade(450, 575)))
	tap(game.hud.FIRE)
	check(game.last_kind == "metal" and s.hotel._dead == 0, "Brass shields the revolving door")
	for x in [470, 430]:
		run_for(1.25)
		var before: int = s.hotel._dead
		tap(game.screen(_facade(x, 585)))
		tap(game.hud.FIRE)
		check(
			game.last_kind == "glass" and s.hotel._dead != before and s.hotel.marquee_power == 1.,
			"Each door panel cracks independently"
		)
	run_for(1.25)
	check(
		game.fire(_facade(450, 467)) == "neon" and s.hotel.marquee_power == 0.,
		"The projecting canopy can be shot separately"
	)
	game.reset()
	check(s.hotel._dead == 0 and s.hotel.marquee_power == 1., "Replay repairs the entrance")
	var west := _facade(333., 470.)
	var east := _facade(522., 470.)
	var avenue = s.street._street
	var pool: float = avenue.spill(west.x)
	check(game.fire(west) == "neon", "The brass M releases its end of the canopy")
	run_for(.15)
	var stamp: float = s.hotel._clock
	game.pause(true)
	run_for(.5)
	check(s.hotel._clock == stamp, "Suspended letters and runoff use the mission clock")
	game.pause(false)
	run_for(1.)
	check(
		(
			avenue.spill(west.x) < pool
			and s.hotel.wings == Vector2(0., 1.)
			and s.hotel.marquee_power == 1.
			and s.hotel._branch(518.)
			and s.hotel._loose.size() == 1
		),
		"Only the damaged end loses its lights and pavement spill"
	)
	check(
		game.fire(west) == "metal" and s.hotel.sign_hits.size() == 1,
		"A cold fixture cannot restart the spark shower"
	)
	run_for(1.)
	check(
		game.fire(east) == "neon" and s.hotel.wings == Vector2.ZERO and s.hotel._branch(425.),
		"The opposite end has its own fuse"
	)
	run_for(1.)
	check(game.fire(_facade(427., 470.)) == "neon" and not s.hotel._branch(425.), "Centre cut")
	game.reset()
	check(
		s.hotel.wings == Vector2.ONE and s.hotel.sign_hits.is_empty() and s.hotel._loose.is_empty(),
		"Replay rehangs the letters and clears the short"
	)


func _check_blinds(s) -> void:
	inspect_at(s.center(2))
	for i in [2, 16]:
		if i != 2:
			select_room(i)
			run_for(.55)
		var room = s.rooms[i]
		var cord := room_point(room, Vector2(91, 42))
		tap(game.screen(cord))
		tap(game.hud.FIRE)
		check(
			game.last_kind == "rope" and room.glass.cord_cut and room.glass.marks.is_empty(),
			"Sever the blind cord in room %d without breaking glass" % i
		)
		run_for(.7)
		check(
			room.glass.blind_lift > 0. and room.glass.blind_lift < 1., "The blind rises over time"
		)
		run_for(1.25)
		check(is_equal_approx(room.glass.blind_lift, 1.), "The slats clear the opening")
		tap(game.screen(cord))
		tap(game.hud.FIRE)
		check(
			game.last_kind == "glass" and room.glass.marks.size() == 1,
			"A follow-up shot reaches the uncovered glass"
		)
		run_for(1.25)
	game.reset()
	for i in [2, 16]:
		var pane = s.rooms[i].glass
		check(not pane.cord_cut and is_zero_approx(pane.blind_lift), "Replay restrings the blind")


func check_kitchen(s) -> void:
	game.reset()
	run_for(1.)
	var vent := Escape.VENT
	for direction in [Vector2(-1, 1), Vector2(1, -1), Vector2.ZERO]:
		game.drift = direction
		game.refresh()
		var grille := P.project(P.wall((vent.x + vent.y) * .5, (vent.z + vent.w) * .5), direction)
		var dents: int = s.hotel._dents.size()
		check(
			s._trigger(grille) == "metal" and s.hotel._dents.size() == dents + 1,
			"Steel exhaust grille takes a dent under drift %s" % direction
		)
		check(
			s._trigger(P.project(P.wall(vent.y + 16., vent.z), direction)) == "stone",
			"Brick beside the vent stays solid"
		)
	check(s.service.powered and not s.escape.released, "Grille leaves the mains and ladder alone")
	# Keep time, camera and rain fixed while comparing the light on the
	# flags. A local failure must leave both transformer feeds live.
	game.refresh()
	await RenderingServer.frame_post_draw
	var lit := root.get_texture().get_image()
	var bulb := _iron(Escape.BULB.x, Escape.BULB.y, Escape.BULB.z)
	var flags := Rect2i(roundi(bulb.x) - 11, 750, 16, 14)
	check(s.escape.covers(bulb + Vector2.RIGHT), "Glass behind the cage")
	check(s._trigger(bulb) == "lamp", "First round finds the kitchen bulb")
	game.refresh()
	await RenderingServer.frame_post_draw
	var dark := root.get_texture().get_image()
	var loss := mean_luma(lit, flags) - mean_luma(dark, flags)
	print("Kitchen reflection change Δ", roundi(loss * 255.))
	check(loss > .045, "Breaking the kitchen lamp removes its reflection")
	check(
		(
			s.service.powered
			and not s.service.kitchen_lit
			and not s.street.kitchen_lit
			and s.alley.lit
		),
		"Enamel and pavement lose only the kitchen light"
	)
	check(not s.escape.covers(bulb + Vector2.RIGHT), "Gap through the broken glass")
	check(s.escape.covers(bulb) and s._trigger(bulb) == "metal", "The cage wire remains solid")
	check(not s.escape.released, "The cage does not drop the ladder")
	game.reset()
	check(s.service.kitchen_lit and s.street.kitchen_lit, "Replay relights the alley")
	var feed: Vector2 = s.service.transform * s.service.box_at(0)
	check(s._trigger(feed) == "fuse", "Kitchen exhaust runs on the hotel circuit")
	game.refresh()
	run_for(1.)
	var steam: float = s.escape._vent.modulate.a
	check(steam > 0. and steam < 1., "Fan runs down after the mains trip")
	game.pause(true)
	run_for(.8)
	check(s.escape._vent.modulate.a == steam, "Pause stops the plume")
	game.pause(false)
	run_for(1.55)
	check(not s.escape._vent.visible, "Stopped exhaust leaves no new steam")
	game.reset()
	check(s.escape._vent.visible and s.escape._vent.modulate.a == 1., "Replay restarts the fan")


func check_corner(s) -> void:
	# The alley return has no windows. Each steel door shows past the
	# ironwork and only dents. The kitchen bulb breaks and nothing else on
	# the hotel changes. The far end of the wall never belongs to a guest.
	var doors: Array[Vector3] = []
	for deck in Escape.DECKS:
		doors.append(Vector3(deck - Escape.DOOR_HEIGHT, deck, 0.))
	doors.append(Vector3(Escape.EXIT_TOP, Escape.STEP_TOP, 1.))
	for door in doors:
		var span: Vector2 = Escape.EXIT if door.z > 0. else Escape.DOOR
		var point := _door_face(span, door.x, door.y)
		check(point != Vector2.INF, "Door at %d shows past the ironwork" % door.y)
		if point == Vector2.INF:
			continue
		check(s.room_at(point) == null and s.suite_at(point) == null, "No suite behind %s" % point)
		check(not s.focus_label(point).begins_with("Room "), "No address at %s" % point)
		var dents: int = s.hotel._dents.size()
		check(
			game.fire(point) == "metal" and s.hotel._dents.size() == dents + 1,
			"A shot dents the door at %s" % point
		)
		check(
			game.result == "" and s.hotel._dead == 0 and s.hotel.dark_lamps() == 0,
			"A dented door leaves the lights alone"
		)
		check(not s.escape.released, "The door is not part of the ironwork")
		run_for(.85)
	for y in [40., 330., 600.]:
		var far := _facade(1218., y)
		check(s.room_at(far) == null and s.suite_at(far) == null, "Brick at the far end %d" % y)
	var bulb := _iron(Escape.BULB.x, Escape.BULB.y, Escape.BULB.z)
	check(s.escape.exit_lit(), "The kitchen bulb burns on the hotel circuit")
	check(game.fire(bulb) == "lamp" and not s.escape.exit_lit(), "Break the kitchen bulb")
	check(
		(
			s.service.powered
			and s.service.connected
			and s.alley.lit
			and s.neighbour.sign_lit
			and s.hotel.dark_lamps() == 0
			and game.result == ""
		),
		"The kitchen bulb is the only light that goes"
	)
	check(s._trigger(bulb) == "metal", "A second impact hits the wire even after round five")
	run_for(.85)
	game.reset()
	check(
		s.hotel._dents.is_empty() and s.escape.bulb_intact and s.escape.exit_lit(),
		"Replay clears the dents and replaces the bulb"
	)
	# Check actual impacts immediately outside the four inner edges.
	# Even at the shallowest part, masonry must protect the glass.
	var slot = s.rooms[11]
	for edge in [Vector2(-3, 44), Vector2(111, 44), Vector2(54, -3), Vector2(54, 91)]:
		var point := room_point(slot, edge)
		check(
			game.fire(point) == "stone" and slot.glass.marks.is_empty() and not slot.drape.torn,
			"Shot on the reveal stops before the opening at %s" % edge
		)
		run_for(.85)
	game.reset()
	# Show a lit opening and the closed side panes together, then inspect the room
	# through the long lens. Hit the guest in their actual pose.
	run_for(10.3)
	var corner = s.rooms[11]
	tap(_facade(860, 242))
	tap(game.hud.SCOPE)
	check_moving_lens(corner)
	await snap("nyc-angle")
	select_room(corner.index)
	tap(game.hud.SCOPE)
	check_moving_lens(corner)
	var chest: Vector2 = (
		corner.get_global_transform().affine_inverse() * corner.guest.to_global(Vector2(0, -48))
	)
	check(corner.is_visible_at(corner.guest, chest), "A guest is at the last front window")
	tap(game.screen(room_point(corner, chest)))
	tap(game.hud.FIRE)
	check(
		(
			game.zoom == 4.
			and game.last_kind == "body"
			and corner._dead == corner.guest
			and game.result == "innocent"
		),
		"Touch hits a guest in the recessed opening at 4×"
	)


func check_seated_guest() -> void:
	var room = preload("res://missions/new_york/room.gd").new()
	root.add_child(room)
	room.furnish(7, "", "guest")
	var now := 4.
	room.present(now, now, true, 0., 0.)
	var guest = room.guest
	check(guest._action == "sit", "Guest starts in the chair")
	var last: Vector2 = guest.shadow_anchor()
	var peak := 0.
	for tick in 60:
		now = 4. + tick / 60.
		room.present(now, now, true, 0., 0.)
		if tick in [0, 15, 33]:
			var before: Vector2 = guest.shadow_anchor()
			room.react(now, true)
			room.present(now, now, true, 0., 0.)
			check(before.distance_to(guest.shadow_anchor()) < .01, "Report preserves the current pose")
		var head: Vector2 = guest.shadow_anchor()
		peak = maxf(peak, last.distance_to(head))
		last = head
	check(peak < 3., "Guest ducks from the chair without standing first")
	check(last.y > 88., "Guest stays behind the sill on refire")
	room.free()


func check_window_hits(s) -> void:
	game.reset()
	s.clock = 5.3
	game.refresh()
	for index in [0, 2, 5, 14]:
		var r = s.rooms[index]
		var loose_glass := Vector2(0., 9.9 if index < 5 else -7.)
		var lamp_at: Vector2 = r.interior.fixture + r.interior.offset
		var at: Vector2 = s.room_point(index, lamp_at + loose_glass)
		var light: Color = s.hotel.spills[index]
		check(s._trigger(at) == "glass", "Open pane beside lamp %d takes a glass hit" % index)
		game.refresh()
		check(
			r.lit and not r.broken and r.glass.marks.size() == 1 and light == s.hotel.spills[index],
			"Lamp %d and its spill survive broken glass" % index
		)
		check(
			s._trigger(s.room_point(index, lamp_at)) == "lamp", "Aimed strike on fixture %d" % index
		)
		game.refresh()
		check(not r.lit and r.broken and s.service.powered, "Only fixture %d turns off" % index)
	game.reset()


func check_district(s) -> void:
	game.reset()
	game.lead = 1.
	s.clock = 15.61
	game.refresh()
	var shop = s.neighbour
	var alley = s.alley
	var train = s.street
	var head = train._train[0]
	var tail = train._train[-1]
	var bulb: Vector2 = alley.LAMP + alley.fixture.position
	var sign_at: Vector2 = shop.position + Vector2(42, 241)
	var window_at: Vector2 = shop.position + Vector2(38, 655)
	# A negative ray past the side-plane horizon must never wrap onto the
	# pharmacy glass, even with a window exactly behind the reticle.
	for i in P.COUNT:
		check(shop.strike(s.center(i)) == "", "Neighbour clears room %d" % i)
	check(shop.strike(Vector2(360, 268)) == "", "Shop never wraps onto the sky")
	check(s.focus_label(bulb) == "Alley lamp", "Find the independent alley light")
	check(train.headlight_on() and tail.lens_on, "Both lamps on at approach")
	for p in [Vector2(104, 43), Vector2(188, 37), Vector2(53, 43), Vector2(9, 31)]:
		check(
			s.impact_material(head.transform * p, "train", "metal") == "glass", "Train pane %s" % p
		)
	for p in [Vector2(118, 43), Vector2(104, 33), Vector2(53, 35), Vector2(17.5, 37)]:
		check(
			s.impact_material(head.transform * p, "train", "metal") == "metal", "Train frame %s" % p
		)
	await snap("nyc-local")
	var live := root.get_texture().get_image()
	var bank = s.service
	check(
		s._trigger(bank.transform * bank.box_at(1)) == "fuse", "Rear alley transformer trips hotel"
	)
	game.refresh()
	check_outage(s)
	check(alley.lit and shop.sign_lit and shop.shop_lit(0), "Separate circuit across the alley")
	check(train.headlight_on(), "Hotel outage leaves the train lit")
	await snap("nyc-local-dark")
	var dark := root.get_texture().get_image()
	# Sample only the lower strips of carriage steel, never the hotel
	# behind them. Keep clock, train, rain and camera fixed between frames.
	var skirt := Rect2i(680, 450, 200, 21)
	var delta := mean_luma(live, skirt) - mean_luma(dark, skirt)
	print("Hotel light on carriage steel Δ", roundi(delta * 255.))
	check(delta > .046, "Marquee reflection on the passing train")
	var nose: Vector2 = head.transform * head.HEAD
	check(s._trigger(nose) == "headlight" and not head.lens_on, "Break moving headlight")
	check(s._trigger(nose) == "train" and head.holes.size() == 2, "Broken lens stays dark")
	game.refresh()
	await pixels()
	var dim := root.get_texture().get_image()
	var lens := Rect2i(Vector2i(nose) - Vector2i(8, 8), Vector2i(16, 16))
	check(mean_luma(dark, lens) - mean_luma(dim, lens) > .14, "Headlight glow disappears")
	var passing: Vector4 = s.rooms[8].glass._rain.get_shader_parameter("passing")
	check(
		passing.z == 0. and passing.y > passing.x, "Keep the coaches in the glass after a lens hit"
	)
	var glazing := Vector2(104., 43.)
	check(
		(
			s._trigger(head.transform * glazing) == "train"
			and head.holes[-1].distance_to(glazing) < .01
		),
		"Pane intercepts shot"
	)
	s.clock += .12
	game.refresh()
	check(
		head.holes.size() == 3 and not head.lens_on and train.glazing_at(head.transform * glazing),
		"This carriage keeps moving damage"
	)
	s.clock += train.INTERVAL
	game.refresh()
	check(head.lens_on and head.holes.is_empty(), "The next local has undamaged windows")
	check(s._trigger(bulb) == "lamp" and s._trigger(bulb) == "metal", "Alley lamp breaks once")
	check(
		s._trigger(sign_at) == "neon" and s._trigger(sign_at) == "metal",
		"Drugstore sign opens once"
	)
	check(
		s._trigger(window_at) == "glass" and shop.shop_lit(0),
		"Cracking the pharmacy leaves the light on"
	)
	var upstairs: Vector2 = shop.position + shop._projected(Vector2(123, 40))
	check(
		s._trigger(upstairs) == "glass" and shop.shop_lit(4),
		"Upper pharmacy window stays lit after a glass hit"
	)
	game.refresh()
	check(train._shops == 15, "All wet shop reflections persist through broken glass")
	var strip: Vector2 = shop.position + shop._projected(shop.BULB + Vector2.RIGHT * shop.SPACING)
	check(
		s._trigger(strip) == "lamp" and not shop.shop_lit(0),
		"Only a direct bulb hit darkens the first shop bay"
	)
	game.refresh()
	check(
		not shop.sign_lit and shop.shop_lit(1) and not alley.lit, "Storefront bays are independent"
	)
	check(not bank.alley_lit and not shop.alley_lit, "Both alley surfaces lose the lamp")
	s.clock = 18.
	game.refresh()
	check(
		s._trigger(tail.transform * tail.TAIL) == "headlight" and not tail.lens_on,
		"Rear marker has its own lens"
	)
	game.reset()
	check(
		head.lens_on and tail.lens_on and head.holes.is_empty() and tail.holes.is_empty(),
		"New train lenses on retry"
	)
	check(
		shop.sign_lit and shop.shop_lit(0) and alley.lit and bank.powered,
		"Retry restores both buildings"
	)
	game.lead = 1.
	game.power = 4
	game.zoom = 4.
	game.aim = Vector2(1384., 658.)
	s.clock = 4.2
	game.refresh()
	await snap("nyc-alley")
	game.reset()


func check_escape(s) -> void:
	game.reset()
	var stair = s.escape
	var calls: Array[Vector2] = []
	var listen := func(kind, at):
		if kind == "ladder":
			calls.append(at)
	s.cue.connect(listen)
	# A stringer in each flight, a landing, the fixed ladder, the sliding
	# section and the roof ladder all belong to the same piece of ironwork.
	var tread := Vector3(137.4, 205.7, 34.)
	var rung := Vector3(8.25, 549.65, 12.)
	var roof := Escape.GOOSENECK
	var steel := [
		tread,
		tread + Vector3(0., 142., 0.),
		Vector3(100., 276.3, 38.),
		Vector3(10.9, 480., 5.),
		rung,
		Vector3(roof.x, 60., roof.z),
	]
	for direction in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2.ZERO]:
		game.drift = direction
		game.refresh()
		for gap in [
			Vector3(8.25, 554.3, 12.),
			Vector3(60., 560., 30.),
			Vector3(100., 80., 38.),
			Vector3(86., 55., roof.z)
		]:
			check(
				stair.strike(_iron(gap.x, gap.y, gap.z)) == "" and not stair.released,
				"Clear sight through ironwork at %s" % gap
			)
		for pos in steel:
			var hit := _iron(pos.x, pos.y, pos.z)
			check(s.focus_label(hit) in ["The Marlowe", "East River"], "Unmarked steel")
			check(s._trigger(hit) == "metal" and stair.released, "Release on steel at %s" % pos)
			stair.reset()
	var at := _iron(rung.x, rung.y, rung.z)
	game.aim = at
	game.power = 4
	game.zoom = 4.
	game.refresh()
	await snap("nyc-stairs")
	check(game.fire(game.aim) == "metal" and stair.released, "Release the ladder")
	check(
		stair._slide.marks.size() == 1 and stair._slide.marks[0].distance_to(at) < 3.,
		"Dent belongs to sliding rung"
	)
	# At 4×, 650 ms of wall time advances the stage by about 400 ms.
	run_for(.65)
	var drop: float = stair.drop
	check(drop > 12. and drop < 74., "Free fall through the guides")
	game.pause(true)
	run_for(.5)
	check(is_equal_approx(stair.drop, drop) and calls.is_empty(), "Pause before landing")
	game.pause(false)
	check(s._trigger(_iron(tread.x, tread.y, tread.z)) == "metal", "Second shot on upper stairs")
	check(is_equal_approx(stair.drop, drop), "Second hit cannot rewind drop")
	check(stair.strike(_iron(rung.x, rung.y + drop, rung.z)) == "metal", "Moving ladder collision")
	for direction in [Vector2(-1., 1.), Vector2(1., -1.)]:
		game.drift = direction
		game.refresh()
		var crater: Vector2 = stair._slide.position + stair._slide.get_child(0).position
		check(
			crater.distance_to(_iron(rung.x, rung.y + drop, rung.z)) < .15,
			"Rung dent tracks the slide during a pan"
		)
	run_for(.5)
	var near := P.COLUMNS - 1
	check(
		s.rooms[near]._startle > .5 and s.rooms[2 * P.COLUMNS + near]._startle > .5,
		"Impact spooks the rooms beside the landings"
	)
	check(s.rooms[0]._startle < 0. and s.rooms[2]._startle < 0., "Rooms on the river end sleep on")
	run_for(.6)
	check(stair.released and is_equal_approx(stair.drop, stair.TRAVEL), "Bottomed out on stop")
	check(calls.size() == 1 and calls[0].y > 740., "One landing cue on the pavement")
	check(
		stair.strike(_iron(rung.x, rung.y + stair.TRAVEL, rung.z)) == "metal",
		"Hit the deployed step"
	)
	run_for(.8)
	check(
		calls.size() == 1 and is_equal_approx(stair.drop, stair.TRAVEL),
		"Deployed ladder cannot fall twice"
	)
	game.aim = _iron(10., 640., 12.)
	game.refresh()
	await snap("nyc-ladder")
	s.cue.disconnect(listen)
	game.reset()
	check(not stair.released and stair._slide.position.y == 0., "Ladder stowed on retry")
	check(stair._slide.marks.is_empty() and stair._frame.marks.is_empty(), "No old dents")


func main() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	tap(game.hud.OPEN_BOOK.get_center())
	tap(game.hud.tile_rect(2).get_center())
	run_for(.75)
	check(game.selection == 2 and game.contract.id == "new_york", "Third contract")
	var s = game.stage
	check(
		P.COLUMNS == 6 and P.FLOORS == 3 and P.COUNT == 18,
		"Only the front elevation contains rooms"
	)
	check(s.suites.get_child_count() == P.COUNT, "Only front rooms have actors")
	check_four_calls()
	var t = s.target
	var cues: Array[String] = []
	s.cue.connect(func(id, _at): cues.append(id))
	await snap("nyc-brief")
	tap(game.hud.RESUME.get_center())
	check(
		not game.readying and s.rooms.size() == 18 and game.rounds == 5,
		"Start with 18 front suites"
	)
	check(not t.mark.visible and not t.guest.visible, "Target starts behind the jamb")
	var a: int = t.index
	check(s.shades.size() == 18, "Each opening has fabric")
	var rooms := 0
	for r in s.rooms:
		if r.motif == "suite":
			rooms += 1
		check_opening(s, r)
	check(rooms == 2, "Two rooms fit the dossier")
	await check_photo(s)
	run_for(5.)
	await snap("nyc-wide")
	var lit := root.get_texture().get_image()
	# Compare the centres of nearby openings, keeping the stone surrounds
	# and brass edge lights out of the samples.
	for pair in [Vector2i(4, 1), Vector2i(11, 9)]:
		var extent := Vector2i(48, 64)
		var bright := Rect2i(Vector2i(s.center(pair.x)) - extent / 2, extent)
		var dim := Rect2i(Vector2i(s.center(pair.y)) - extent / 2, extent)
		var difference := mean_luma(lit, bright) - mean_luma(lit, dim)
		print("Open and drawn curtains Δ", roundi(difference * 255.))
		check(difference > .1, "Lit windows stand apart from closed curtains")
	check(
		s.service.LINE == 2 and s.service.lookup(s.service.BELL) == s.service.LINE,
		"The switchboard is separate from the pair of transformers"
	)
	for i in 2:
		check(s.service.lookup(s.service.box_at(i)) == i, "Transformer %d has its own hit area" % i)
	tap(s.center(a))
	for power in [2, 4]:
		tap(game.hud.SCOPE)
		check_moving_lens(t)
		check(game.zoom == power and game.power == power, "Discrete scope stop %s" % power)
		check(game.sight == "", "No aim assist over the visitor")
		if power == 4:
			await snap("nyc-4x")
	check(t.guest.visible and not t.mark.visible, "Fedora in the right room")
	await snap("nyc-visitor")
	# A room jump centres the window. The hat can be either side of
	# the crosshair after parallax, so tap the visible visitor himself.
	tap(t.guest.to_global(Vector2(0., -48.)))
	tap(game.hud.FIRE)
	check(
		t._dead == t.guest and game.last_kind == "decoy" and game.result == "wrong",
		"The visitor takes the hit before the wrong-man ending"
	)
	run_for(1.6)
	tap(game.hud.RESUME.get_center())
	check(game.result == "" and s.target.index != a, "A loss moves Grey on retry")
	t = s.target
	a = t.index
	for i in 100:
		game._process(.05)
		check(not t.mark.visible, "No premature appearance")
	tap(s.service.transform * s.service.box_at(0))
	tap(game.hud.FIRE)
	check(
		game.last_kind == "fuse" and cues.count("breaker") == 1, "First transformer opens circuit"
	)
	check_outage(s)
	for i in 32:
		game._process(.05)
		check(not (t.guest.visible and t.mark.visible), "Cross the jamb before swapping guests")
	check(game.zoom == 1., "Review the whole dark hotel")
	check(s.bridge.lit, "River light is independent of the hotel supply")
	await snap("nyc-dark")
	var dark := root.get_texture().get_image()
	# Read broad patches of the sign, doorway and their broken reflections.
	var exit := Vector2i(P.wall(Escape.BULB.x, Escape.BULB.y + 8.))
	var entry := roundi(P.p(450., 658.).x)
	var samples := {
		"Kitchen exit": Rect2i(exit - Vector2i(6, 6), Vector2i(12, 16)),
		"Marquee": Rect2i(entry - 110, 515, 221, 40),
		"Lobby": Rect2i(entry - 56, 629, 113, 93),
		"Reflection": Rect2i(entry - 60, 785, 120, 43)
	}
	for label in samples:
		var area: Rect2i = samples[label]
		var drop := mean_luma(lit, area) - mean_luma(dark, area)
		print(label, " light change Δ", roundi(drop * 255.))
		check(drop > .07, label + " visibly darkens when the feed trips")
	tap(game.hud.SCOPE)
	run_for(.65)
	for i in P.COUNT:
		select_room(i)
	select_room(a)
	tap(game.hud.SCOPE)
	run_for(5.2)
	check(
		t.mark.visible and t.open > .97 and t._flare > .5 and "match" in cues,
		"Match illuminates open sash"
	)
	var match_point: Vector2 = t.mark.get_parent().to_global(t.mark.ignition_point())
	for glow in [t.glass.flame, t.interior.material.get_shader_parameter("flame")]:
		check(t.glass.to_global(glow).distance_to(match_point) < .05, "Match glow tracks the hand")
	await snap("nyc-match")
	tap(game.hud.CASE_FILE.get_center())
	check(game.paused, "Open case file")
	await snap("nyc-file")
	var paused: PackedByteArray = await pixels()
	var at: float = s.clock
	run_for(1.)
	check(at == s.clock and paused == await pixels(), "Frozen scene, optics and match during pause")
	tap(game.hud.CONTINUE.get_center())
	check(not game.paused and game.power == 4 and game.rounds == 4, "Resume at 4× without a reset")
	winner("match")
	await snap("nyc-win")
	tap(game.hud.AGAIN.get_center())
	check(game.result == "" and s.target.index != a, "A win moves Grey on replay")
	check_repair(s)
	t = s.target
	run_for(1.)
	tap(s.service.transform * s.service.BELL)
	tap(game.hud.FIRE)
	check(
		(
			game.last_kind == "phone"
			and not s.service.connected
			and s.service.powered
			and "ring" in cues
		),
		"Ring the suite without cutting power"
	)
	run_for(4.3)
	tap(s.center(t.index))
	for i in 2:
		tap(game.hud.SCOPE)
	run_for(1.)
	check(
		game.zoom == 4 and t.mark.visible and t.mark.on_call() and t.interior._off_hook,
		"Inspect the receiver at 4×"
	)
	await snap("nyc-call")
	run_for(5.3)
	check(not t.mark.on_call() and not t.interior._off_hook, "Return the receiver")
	winner("phone")
	game.reset()
	t = s.target
	run_for(15.)
	var gap: Vector2 = s.street.train_rect().position + Vector2(103., 116.)
	check(
		(
			s.street.train_rect().has_point(gap)
			and not s.street.train_at(gap)
			and s.street.strike(gap) == ""
		),
		"Clear space under the carriage does not stop a shot"
	)
	run_for(.95)
	check(s.street.train_at(s.center(13)) and "rail" in cues, "Train arrives after warning")
	await snap("nyc-train")
	check(
		game.fire(s.center(13)) == "train" and s.rooms[13].glass.marks.is_empty(),
		"Steel stops the shot"
	)
	run_for(7.65)
	check(t.mark.visible and t.route == "wait", "Natural break after train")
	var sill_y: float = t.mark.position.y
	var pose_scale: Vector2 = t.mark.scale
	check(
		pose_scale.x > 1.5 and sill_y > t.size.y + 30., "Window frames the smoker above the waist"
	)
	var miss := room_point(t, Vector2(36, 8))
	check(game.fire(miss) == "glass" and t.glass.marks.size() == 1, "Miss breaks glazing")
	run_for(2.)
	check(not t.mark.visible and t.mark.position.x > t.size.x, "Smoker left through the side")
	run_for(13.45)
	check(
		(
			t.mark.visible
			and is_equal_approx(t.mark.position.y, sill_y)
			and t.mark.scale.is_equal_approx(pose_scale)
		),
		"Second opportunity, same plane"
	)
	tap(s.center(t.index))
	for i in 2:
		tap(game.hud.SCOPE)
	run_for(1.5)
	await snap("nyc-smoke")
	winner("smoke")
	check(game.solutions.size() == 3, "All solutions tracked")
	game.reset()
	await check_street(s)
	check_pedestrians(s)
	check_sidewalk_motion(s)
	await _check_lobby(s)
	_check_blinds(s)
	await check_corner(s)
	game.reset()
	t = s.target
	run_for(5.3)
	var guest = s.rooms[4]
	check(
		(
			game.fire(s.to_local(guest.guest.to_global(Vector2(0, -48)))) == "body"
			and guest._dead == guest.guest
			and game.result == "innocent"
		),
		"The visible guest takes the hit before the failure screen"
	)
	game.reset()
	# The cloth has its own response inside the projected opening.
	for i in [1, 9, 13]:
		var drawn = s.rooms[i]
		var cloth := room_point(drawn, Vector2(42., 44.))
		check(
			game.fire(cloth) == "curtain" and drawn.drape.torn and drawn._dead == null,
			"Room %d has cloth across the opening" % i
		)
		run_for(.85)
	game.reset()
	var torn_room: int = s.target.index
	var annex: Vector2 = s.annex_at(torn_room)
	check(
		(
			game.fire(annex) == "curtain"
			and s.shades[s.target.index].torn
			and s.target.glass.marks.is_empty()
			and game.result == ""
		),
		"Cut a curtain without puncturing the clear area"
	)
	for i in P.COUNT:
		check(s.shades[i].torn == (i == s.target.index), "Curtain damage stays local")
	game.reset()
	check(not s.shades[torn_room].torn, "Retry repairs the curtains in the previous room")
	# Inspect the pair at 4×, then hit the second transformer through the lens.
	var bank: Vector2 = s.service.box_at(0).lerp(s.service.box_at(1), .5)
	tap(s.service.transform * (bank - Vector2(8, 17)))
	for i in 2:
		tap(game.hud.SCOPE)
	run_for(1.)
	check(
		game.zoom == 4. and s.service.lookup(s.service.transform.affine_inverse() * game.aim) == 0,
		"Inspect the bank at 4×"
	)
	await snap("nyc-utility")
	var trips := cues.count("breaker")
	tap(game.screen(s.service.transform * s.service.box_at(1)))
	tap(game.hud.FIRE)
	check(game.last_kind == "fuse" and cues.count("breaker") == trips + 1, "Second transformer")
	check_outage(s)
	for i in 2:
		run_for(1.3)
		check(
			(
				game.fire(s.service.transform * s.service.box_at(i)) == "metal"
				and cues.count("breaker") == trips + 1
			),
			"An unpowered transformer cannot trip the grid twice"
		)
	run_for(1.3)
	check(
		(
			game.fire(s.service.transform * s.service.BELL) == "phone"
			and not s.service.powered
			and not s.service.connected
		),
		"The independent switchboard still works in the dark"
	)
	game.reset()
	check_repair(s)
	check(
		game.fire(_facade(294, 547)) == "neon" and s.hotel.blade_power < 1.,
		"Entrance sconce goes out"
	)
	run_for(1.)
	var r = s.rooms[0]
	check(
		(
			game.fire(room_point(r, r.interior.fixture + r.interior.offset)) == "lamp"
			and not r.lit
			and not s.shades[0].lit
			and s.shades[1].lit
		),
		"Independent lamp failure"
	)
	run_for(1.)
	check(
		game.fire(s.service.transform * s.service.BELL) == "phone" and s.target.lit,
		"A broken lamp leaves the phone intact"
	)
	run_for(1.)
	check(
		game.fire(_facade(450, 459)) == "neon" and s.hotel.marquee_power == 0., "Marquee goes out"
	)
	run_for(1.)
	game.fire(Vector2(360, 268))
	run_for(1.1)
	check(game.result == "spent", "Ammunition exhausted")
	game.reset()
	check(
		s.hotel.blade_power == 1. and s.hotel.marquee_power == 1. and s.rooms[0].lit,
		"All damage resets"
	)
	s.advance(95.6)
	game.session.advance(95.6, false)
	run_for(.6)
	check(game.result == "timeout", "Hotel deadline")
	Depth.new().verify(self)
	check_window_hits(s)
	check_seated_guest()
	await check_district(s)
	await check_kitchen(s)
	await check_escape(s)
	game.reset(true)
	game.command("book")
	run_for(.6)
	await snap("nyc-book")
	game.command("book")
	game.pick(0)
	check(
		game.MAX_POWER == 4 and game.film.get_shader_parameter("optic_scale") == 1.,
		"Leave the hotel lens behind"
	)
	print("NYC checks: ", checks, " failed: ", failed)
	game.queue_free()
	for i in 6:
		await process_frame
	await create_timer(.65).timeout
	quit(int(failed > 0))


func check_sidewalk_motion(s) -> void:
	var walk = s.sidewalk
	var cuts = walk.Cuts
	check_street_gestures(walk)
	check_reader_watch(walk)
	# Catch a lifted suitcase, a lowered paper and an umbrella mid-step.
	for i in 3:
		var start: float = [1.58, 1.58, 3.2][i]
		var p = walk.people[i]
		for direction in [-1., 1.]:
			walk.reset()
			walk.present(start, true, 0.)
			var before: Vector2 = p.bones[cuts.HAND].origin
			p.alarm = start
			p.direction = direction
			walk.present(start, true, 0.)
			check(before.distance_to(p.bones[cuts.HAND].origin) < .001, "Grip at release %d" % i)
			var lengths_ok := true
			var max_step := 0.
			for frame in range(1, 22):
				walk.present(start + frame / 60., true, 0.)
				for arm in [cuts.FAR_ARM, cuts.ARM]:
					var sleeve: float = p.bones[arm].y.length() * 17.
					var cuff: float = p.bones[arm + 1].y.length() * 15.
					lengths_ok = lengths_ok and sleeve > 15. and cuff > 14. and sleeve + cuff < 35.
				var hand: Vector2 = p.bones[cuts.HAND].origin
				max_step = maxf(max_step, before.distance_to(hand))
				before = hand
				if frame == 10:
					var tip: Vector2 = p.bones[cuts.FINGERS] * Vector2(-1., 5.5)
					check(walk.visible_at(tip) == i, "Opening glove stays exposed %d" % i)
			check(lengths_ok and max_step < 9., "No shrunken cuffs or wrist pops %d" % i)
			walk.reset()
			p.alarm = start
			p.direction = direction
			walk.present(start + .35, true, 0.)
			check(before.distance_to(p.bones[cuts.HAND].origin) < .001, "Skipped release frames %d" % i)
			walk.present(start + 1.25, true, 0.)
			walk.strike(walk.chest(i))
			walk.present(start + 1.73, true, 0.)
			var deepest := 0.
			for pt in p.mesh:
				deepest = maxf(deepest, pt.y - p.ground)
			check(walk.down(i) and deepest < .2, "Landing meets the reflected outline %d" % i)

	walk.reset()
	var lady = walk.people[cuts.LADY]
	walk.present(44.99, true, 0.)
	var left := INF
	for pt in lady.mesh:
		left = minf(left, pt.x)
	walk.present(45., true, 0.)
	var right := -INF
	for pt in lady.mesh:
		right = maxf(right, pt.x)
	var half_width: float = game.MAX_WIDTH * .5
	check(
		left > game.MID.x + half_width and right + 32. < game.MID.x - half_width,
		"Whole scarf and wet reflection clear the widest screen before looping"
	)
	walk.present(49., true, 0.)
	var last: Vector2 = lady.anchor
	walk.present(49.25, true, 0.)
	check(last.distance_to(lady.anchor) < 13., "Walk back into frame without sprinting")
	walk.reset()
	check_newsprint(walk)


func check_street_gestures(walk) -> void:
	var cuts = walk.Cuts
	walk.reset()
	var porter = walk.people[cuts.PORTER]
	var guest = walk.people[cuts.LADY]
	walk.present(.49, true, 0.)
	var heel: Transform2D = porter.bones[cuts.FAR_SHOE]
	check(
		heel.origin.y < porter.ground - 4. and absf((heel * Vector2(10., 3.)).y - porter.ground) < .01,
		"Porter rocks on the toe of his back shoe before he pulls"
	)
	walk.present(.94, true, 0.)
	var umbrella: Transform2D = guest.bones[cuts.OBJECT]
	check(
		umbrella.origin == guest.bones[cuts.HAND].origin and guest.silk_lift > 3.,
		"Handle stays in the raised glove as the scarf lifts"
	)
	walk.present(1.30, true, 0.)
	var angle: float = porter.bones[cuts.OBJECT].get_rotation()
	var corner: Vector2 = porter.bones[cuts.OBJECT] * Vector2(-13., 35.)
	walk.present(1.79, true, 0.)
	check(
		angle - porter.bones[cuts.OBJECT].get_rotation() > .12
		and corner.distance_to(porter.bones[cuts.OBJECT] * Vector2(-13., 35.)) < .001,
		"The second tug rotates the case around the same brass foot"
	)
	for direction in [-1., 1.]:
		walk.reset()
		var reader = walk.people[cuts.READER]
		reader.alarm = 1.58
		reader.direction = direction
		walk.present(2.03, true, 0.)
		var hand: Vector2 = reader.bones[cuts.HAND].origin
		var brim: Vector2 = reader.bones[cuts.HEAD] * Vector2(13. * direction, -9.)
		check(hand.distance_to(brim) < 1., "A turn in either direction keeps the glove by the brim")
		var elbow: Vector2 = reader.bones[cuts.CUFF].origin
		var aim := Vector4(elbow.x, elbow.y, hand.x, hand.y)
		for layer in [reader.paper, reader.glass]:
			check(
				layer.material.get_shader_parameter("forearm") == aim,
				"Elbow shade follows the sleeve on the coat and in the reflection"
			)
		walk.scare(reader.anchor)
		walk.present(2.03, true, .9)
		check(hand == reader.bones[cuts.HAND].origin, "Refire leaves the raised glove in place")
	walk.reset()


func check_reader_watch(walk) -> void:
	var cuts = walk.Cuts
	var reader = walk.people[cuts.READER]
	walk.reset()
	walk.present(2.25, true, 0.)
	var last: Vector2 = reader.bones[cuts.HAND].origin
	var step := 0.
	var clear := true
	for frame in range(1, 49):
		walk.present(2.25 + frame / 30., true, 0.)
		var here: Vector2 = reader.bones[cuts.HAND].origin
		step = maxf(step, last.distance_to(here))
		clear = clear and reader.pick(walk.prop(cuts.READER)) == 1
		last = here
	check(step < 3.5 and clear, "Smooth wrist arc and a hittable front page through both turns")
	walk.reset()
	walk.present(3., true, 0.)
	var paper: Transform2D = reader.bones[cuts.OBJECT]
	var hand: Transform2D = reader.bones[cuts.HAND]
	var back: Vector2 = reader.bones[cuts.FAR_CUFF] * Vector2(0., 15.)
	var dial: Vector2 = reader.bones[cuts.CUFF] * Vector2(0., 9.8)
	check(
		back.distance_to(paper * Vector2(-6., -4.)) < .001
		and hand.origin.y < back.y - 20.,
		"The far glove carries the edition as the other checks the time"
	)
	check(walk.visible_at(dial) == cuts.READER, "Exposed watch is part of the reader's wrist")
	for layer in [reader.paper, reader.glass]:
		var edge: Vector4 = layer.material.get_shader_parameter("fold")
		check(
			Vector2(edge.x, edge.y).distance_to(paper * Vector2(-7., -26.)) < .001,
			"Moving paper shadow follows the same print in both views"
		)
	check(walk.strike(walk.prop(cuts.READER)) == "paper", "Can hit the slung newspaper")
	walk.present(3., false, .9)
	check(
		hand.is_equal_approx(reader.bones[cuts.HAND])
		and paper.is_equal_approx(reader.bones[cuts.OBJECT]),
		"Flash on release preserves the independent wrist and folded edition"
	)
	walk.reset()


func check_newsprint(walk) -> void:
	var reader = walk.people[walk.Cuts.READER]
	var first = walk.inserts[0]
	var last = walk.inserts[1]
	walk.scare(reader.anchor)
	walk.present(1., true, 0.)
	check(reader.released < 1. and not first.visible, "A startled reader drops an intact edition")
	walk.reset()
	walk.present(.75, true, 0.)
	var at: Vector2 = walk.prop(walk.Cuts.READER)
	check(walk.strike(at) == "paper", "The folded edition takes the first hit")
	walk.present(1.23, true, 0.)
	var gap: float = first.center.distance_to(last.center)
	check(gap > 42. and last.center.y < at.y, "A gust separates the two loose inserts")
	check(walk.strike(last.center) == "paper", "Falling type takes another hit")
	var vertices: PackedVector2Array = last.mesh.duplicate()
	walk.present(1.23, false, .9)
	check(last.mesh == vertices and last.born == .75, "Refire and flash preserve the paper's arc")
	walk.present(2.12, true, 0.)
	check(
		first.center.y > reader.ground - 3. and last.center.y < reader.ground - 10.,
		"The two inserts catch on the wet paving at different times"
	)
	walk.present(3., true, 0.)
	vertices = last.mesh.duplicate()
	walk.present(5., true, 0.)
	var floor_ok := true
	for vertex in last.mesh:
		floor_ok = floor_ok and vertex.y <= reader.ground and vertex.y >= reader.ground - 5.
	check(vertices == last.mesh and floor_ok, "Wet type stays pressed to the paving")
	check(walk.strike(last.center) == "paper", "The fallen paper remains shootable")
	walk.reset()
	check(not first.visible and not last.hit(last.center), "Replay clears ink and its silhouette")


func check_four_calls() -> void:
	const Stage = preload("res://missions/new_york/marlowe.gd")
	for index in Stage.REGISTER:
		var room := Stage.Room.new()
		root.add_child(room)
		room.furnish(index, "suite", "target")
		room.draw_out(0., "phone")
		var actor = room.mark
		var desk = room.interior
		var view := Vector2(.64, -.42)
		room.present(.31, .31, true, 0., 0., view)
		var lamp: Vector3 = desk.material.get_shader_parameter("ringing")
		check(lamp.z > .5 and absf(desk.phone.handle.x.y) > .012, "Line lamp and bells %s" % index)
		var source: Vector2 = desk.phone.at + desk.offset
		var rim: Vector3 = room._mask.get_shader_parameter("line_light")
		check(
			Vector2(rim.x, rim.y).is_equal_approx(source) and is_equal_approx(rim.z, lamp.z)
			and room.drape._cloth.get_shader_parameter("line_light") == rim,
			"Bell reaches the moving sleeve, sill and velvet %s" % index
		)
		room.present(.31, .31, true, 0., 0., -view)
		var reframed: Vector3 = room._mask.get_shader_parameter("line_light")
		check(
			Vector2(reframed.x, reframed.y).is_equal_approx(desk.offset + desk.phone.at)
			and rim.z == reframed.z and rim.x != reframed.x,
			"Frozen line follows the furniture through a pan %s" % index
		)
		room.present(2.36, 2.36, true, 0., 0., view)
		check(
			desk._rattle == 0. and desk._bell_light > .2 and desk._bell_light < lamp.z,
			"Silent pilot remains during the walk to the desk %s" % index
		)
		room.present(5.2, 5.2, true, 0., 0., view)
		var frame: Transform2D = room._cast_layer.transform * actor.transform * actor._reflect
		var receiver: Transform2D = actor._receiver_pose()
		var lead: PackedVector2Array = actor._lead(receiver)
		check(
			(frame * lead[0]).distance_to(frame * receiver * Vector2(9., 4.)) < .001
			and (frame * lead[-1]).distance_to(desk.offset + Vector2(86., 62.)) < .001,
			"Cord stays on the handset and desk at separate depths %s" % index
		)
		check(
			actor.telephone_power and desk._bell_light == 0. and desk._off_hook,
			"Only the lifted receiver remains during the call %s" % index
		)
		var point := frame * receiver * Vector2(10., 4.)
		check(room._contact(actor, point) == "receiver", "Speaking cup clears the jaw %s" % index)
		room.present(5.2, 5.2, true, 0., 0., view)
		check(actor._lead(actor._receiver_pose()) == lead, "Pause holds the complete coil %s" % index)
		room.blackout(5.2)
		room.present(5.2, 5.2, false, 0., 0., view)
		check(
			not actor.telephone_power and actor._receiver_pose().is_equal_approx(receiver),
			"Brass loses warm light before the hand leaves the ear %s" % index
		)
		room.present(5.46, 5.46, false, 0., 0., view)
		check(
			not desk._off_hook and room.route == "match" and desk._bell_light == 0.,
			"Blackout returns the receiver and keeps the match route %s" % index
		)
		room.free()

		var cut := Stage.Room.new()
		root.add_child(cut)
		cut.furnish(index, "suite", "target")
		cut.draw_out(0., "phone")
		cut.present(.44, .44, true, 0., 0., view)
		check(cut.interior._bell_light > .8, "Peak before mains cut %s" % index)
		cut.blackout(.44)
		cut.present(.44, .44, false, 0., 0., view)
		check(
			cut.interior.material.get_shader_parameter("ringing").z == 0.
			and cut._mask.get_shader_parameter("line_light").z == 0.
			and cut.drape._cloth.get_shader_parameter("line_light").z == 0.,
			"Power cut extinguishes all line lighting on the same tick %s" % index
		)
		cut.free()
