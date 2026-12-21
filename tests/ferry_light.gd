extends SceneTree
## The live lamp positions and power used by the wet quay and cast must
## agree on the first shot frame, even while the camera is moving.
var checks := 0
var failed := 0


func _initialize() -> void:
	run.call_deferred()


func expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		push_error(message)


func run() -> void:
	var port = load("res://missions/harbor/ferry.tscn").instantiate()
	root.add_child(port)
	port.start()
	for i in 30:
		port.advance(1. / 30.)
	port.present(Vector2(.34, -.25))
	var bounce = port.get_node("Bounce")
	var harbor = port.harbor
	var pier = port.tackle.get_node("PierLight")
	var reflection: Vector2 = harbor.sky.get_shader_parameter("pier")
	expect(is_equal_approx(reflection.x, pier.at.x), "Pier light follows its swinging shade")
	expect(reflection.y > .5, "Pier light reaches the channel")
	expect(port.tackle.strike(pier.at) == "lamp", "Pier shade shatters")
	port.present(Vector2(-.47, .21))
	expect(harbor.sky.get_shader_parameter("pier").y == 0., "No amber streak from a broken shade")
	expect(harbor.sky.get_shader_parameter("deck_light"), "Dhow light remains independent")

	var car = port.car
	var sailor = port.crowd.actors[4]
	var lens: Vector2 = car.headlight_at(0)
	var paint = car._paintwork.material
	var receivers := [sailor.rig.material, bounce._wet._figures[4].material, bounce._props[0]]
	for i in 2:
		var beam := "beam_a" if i == 0 else "beam_b"
		var emitted: Vector4 = car.headlight_beam(i)
		expect(emitted.z > 0., "Other headlamp remains live until hit")
		for material in receivers:
			expect(material.get_shader_parameter(beam) == emitted, "Lamp position and output agree")
		var before: Color = bounce.light_map.sample(lens)
		var key: Vector4 = sailor.rig.material.get_shader_parameter("source")
		car.damage(car.transform.affine_inverse() * car.headlight_at(i), "lamp")
		port.present(Vector2.ZERO)
		for material in receivers:
			expect(material.get_shader_parameter(beam).z == 0., "Extinguish on cloth, water and clay")
		expect(paint.get_shader_parameter("lenses")[i] == 0., "Headlight leaves the chrome")
		expect(bounce.light_map.sample(lens).r < before.r, "Each lens loses its own pool")
		expect(sailor.rig.material.get_shader_parameter("source").x < key.x, "Coat loses each lens")
	var buyer = port.crowd.actors[1]
	var reflected = bounce._wet._figures[1].material
	var lit: Vector4 = reflected.get_shader_parameter("source")
	var shadow = port.tackle.light_layer._cargo[1].patch
	var density: float = shadow.modulate.a
	expect(port.tackle.strike(port.tackle.market_lamp.at) == "lamp", "Cut market lantern")
	port.present(Vector2.ZERO)
	var dim: Vector4 = reflected.get_shader_parameter("source")
	expect(dim.x < lit.x, "Reflection also loses warm light")
	expect(dim == buyer.rig.material.get_shader_parameter("source"), "Cloth and image agree")
	expect(shadow.modulate.a < density, "No dark basket projection after cutting its key")
	expect(reflected.get_shader_parameter("arch") == .5, "One jamb remains live")
	port.start()
	port.present(Vector2.ZERO)
	expect(paint.get_shader_parameter("lenses") == Vector2.ONE, "Restart restores both beams")
	for material in receivers:
		for beam in ["beam_a", "beam_b"]:
			expect(material.get_shader_parameter(beam).z > 0., "Replay restores each receiver")
	expect(reflected.get_shader_parameter("arch") == 1., "Restart restores both jambs")
	port.crowd.update_scene(.01, 7.3, false, car)
	port.present(Vector2.ZERO)
	var ivory: Color = port.crowd.post.paper_tint
	expect(port.tackle.strike(port.tackle.market_lamp.at) == "lamp", "Cut during exchange")
	port.present(Vector2.ZERO)
	var cool: Color = port.crowd.post.paper_tint
	expect(cool.r < ivory.r and cool.b > ivory.b, "The exposed seal loses its warm key")
	check_exchange(port)
	check_seal(port)
	check_wake(port)
	check_tear(port)
	check_missed_seal(port)
	check_brass(port)
	check_riding_light(port)
	check_watch(port)
	check_patrol(port)
	check_citrus(port)
	port.free()
	print("Ferry lighting checks: ", checks, " failed: ", failed)
	quit(int(failed != 0))


func check_seal(port) -> void:
	var crowd = port.crowd
	var post = crowd.post
	for rate in [30, 60, 120]:
		var dt: float = 1. / rate
		for buyer in [false, true]:
			var owner = crowd._receiver if buyer else crowd._sender
			for lifted in [false, true]:
				port.start()
				# Warm the two actors up to the shared grip on either side
				# of the ownership change, then interrupt the same motion.
				var until := 7.4 if buyer else 7.2
				crowd.update_scene(dt, until - .4, false, port.car)
				for f in roundi(.4 * rate):
					crowd.update_scene(dt, crowd.clock + dt, false, port.car)
				expect(crowd._owner == owner and post._holders.size() == 2, "Shared grip")
				var angle: float = post.rotation
				crowd.alarm(Vector2(0., 0.))
				crowd.update_scene(dt, crowd.clock + dt, false, port.car)
				expect(absf(post.rotation - angle) < .012, "Interrupted transfer keeps the tilt")
				crowd.spill(owner.position)
				for f in rate:
					crowd.update_scene(dt, crowd.clock + dt, false, port.car)
				var floor_point: Vector2 = post.position
				expect(crowd.loose and post.pitch == 1., "Seal turns face up on landing")
				expect(post.hit(floor_point), "Wax on the ground stays exposed")
				expect(not post.hit(floor_point + Vector2.UP * 12.), "Air above the paper clears")
				expect(crowd.target(floor_point) == crowd.actors.size(), "Loose seal remains pickable")
				crowd.alarm(Vector2(8., 70.))
				for f in roundi(rate * .4):
					crowd.update_scene(dt, crowd.clock + dt, false, port.car)
				expect(post.position == floor_point and post._holders.is_empty(), "Refire leaves paper alone")
				if lifted:
					for f in roundi(rate * .6):
						crowd.update_scene(dt, crowd.clock + dt, false, port.car)
					expect(post.position.y < floor_point.y - 60., "Recovered seal has cleared ground")
					expect(post._holders == [owner] and post.pitch == 0., "Only the lifting hand grips")
				var before: Vector2 = post.position
				crowd.injured = crowd.actors.find(owner)
				crowd.update_scene(dt, crowd.clock + dt, false, port.car)
				expect(before.distance_to(post.position) < 2., "A hit never reuses the previous fall")
				expect(post._holders.is_empty(), "The thumb leaves with the hand")
				for f in roundi(rate * .6):
					crowd.update_scene(dt, crowd.clock + dt, false, port.car)
				expect(post.position.is_equal_approx(floor_point), "Paper returns to the same plane")
				expect(post.pitch == 1. and post.hit(floor_point), "Landing restores exposed wax")
				port.start()
				expect(post.pitch == 0. and post.skew == 0. and not post.visible, "Reset clears tilt and grip")


func check_brass(port) -> void:
	var rig = port.get_node("Rigging")
	expect(rig.hoods.size() == 3, "One solid brass roof per lantern")
	for hood in rig.hoods:
		var lamp = hood.lamp
		var landing := Vector2.ZERO
		for rate in [30, 60, 120]:
			var dt: float = 1. / rate
			port.start()
			expect(not hood.visible, "Restart clears loose brass")
			expect(rig.resolve_shot(lamp.at - Vector2(6., 0.)) == "lamp", "Break the glass")
			expect(hood.visible and lamp.smashed, "Roof separates when the wick dies")
			var lowest := -INF
			for frame in rate * 2:
				rig.simulate(dt, frame * dt)
				for v in hood.outline:
					lowest = maxf(lowest, (hood.pose * v).y)
			expect(absf(lowest - lamp.floor_y) < .01, "The rotating edge never crosses the quay")
			if rate == 30:
				landing = hood.at
			expect(landing.distance_to(hood.at) < .01, "Brass lands on the same stone at each rate")
			expect(not hood.strike(hood.pose * hood.RING), "The hole in the eyelet stays empty")
			var edge: Vector2 = hood.pose * Vector2(19., 2.)
			expect(hood.strike(edge), "The fallen rim remains solid")
			rig.simulate(.13, 2.13)
			expect(hood.at.x < landing.x - 12. and hood.at.y < landing.y - 8.,
					"Rim skips away from a second hit")
			expect(not hood.strike(edge), "The brass leaves no stale collision behind")
			rig.simulate(1., 3.13)
			var resting: Vector2 = hood.at
			rig.resolve_shot(Vector2(878., 108.))
			rig.simulate(.2, 3.33)
			expect(hood.at == resting, "Unrelated reports cannot relaunch the canopy")
		port.start()
		var rope := Vector2(lamp.position.x, lamp.top + 7.)
		expect(rig.resolve_shot(rope) == "rope", "The chain remains severable")
		rig.simulate(.12, .12)
		expect(not lamp.smashed and not hood.visible, "Intact falling light carries its own roof")
		for frame in 48:
			rig.simulate(1. / 60., .12 + frame / 60.)
		expect(lamp.rest and hood.visible, "The roof separates when the glass reaches the stones")

	# Replay a street shot through the full stack. The fallen staff is close
	# to the lip, so test the high side of the crown where the metal is clear.
	port.start()
	for i in 23:
		port.advance(1. / 30.)
	expect(port.shoot(port.tackle.market_lamp.at - Vector2(6., 0.)) == "lamp", "Market hit")
	for i in 47:
		port.advance(1. / 30.)
	var market = rig.hoods[1]
	var old: Vector2 = market.at
	expect(port.shoot(old + Vector2(0., -5.)) == "metal", "Loose brass uses the metal impact")
	port.advance(.1)
	expect(market.at.y < old.y - 8., "A second live shot lifts the same piece")


func check_watch(port) -> void:
	var crowd = port.crowd
	var guard = crowd._watch
	var staff = crowd.staff
	var held: Vector2
	for rate in [30, 60, 120]:
		var dt: float = 1. / rate
		port.start()
		for i in int(rate * .6):
			port.advance(dt)
		held = staff.transform * Vector2(0., -172.)
		var origin: Vector2 = guard.position
		expect(port.shoot(held) == "metal", "Disarm the moving sentry through the stage picker")
		for i in int(rate * .1):
			port.advance(dt)
		expect(guard.action == "disarm" and guard.disarmed, "Direct strike opens the hand immediately")
		expect(guard.rig._stance.hand_shape == guard.rig.Motion.OPEN, "No grip on empty air")
		expect(guard.hand_point().y < origin.y - 115., "Wrist comes up before he runs")
		var blade: Vector2 = staff.transform * staff.TIP
		expect(blade.x < held.x - 60. and staff.position.y < staff.floor_y - 7.,
				"Blade swings away from the guard and the ferrule lifts")
		expect(not staff.hit(held) and staff.hit(blade), "Moving steel has no stale hit region")
		crowd.alarm(Vector2.ZERO)
		for i in int(rate * .5):
			port.advance(dt)
		expect(guard.action == "run" and guard.position.x < origin.x, "Disarm flows into the exit run")
		expect(is_equal_approx(staff.position.y,staff.floor_y), "Fallen staff stays in its lane")
		var butt: Vector2 = staff.position
		expect(crowd.spear_at(staff.transform * Vector2(0., -32.)), "Follow-up strikes the fallen pole")
		for i in int(rate * .2):
			port.advance(dt)
		expect(staff.position.x < butt.x - 7. and staff.position.y < butt.y - 9.,
				"Second impact kicks the staff away from the struck end")
		for i in rate:
			port.advance(dt)
		var raised: float = guard.rig._stance.lean
		var foothold: Vector2 = guard.rig.sole(1)
		var resting: Vector2 = staff.position
		expect(guard.action == "duck" and guard.position.y == origin.y, "Lookout keeps his depth")
		crowd.alarm(Vector2(120., 140.))
		expect(guard._duck_again < 0., "Distant report leaves the lookout watching")
		crowd.alarm(guard.position + Vector2.UP * 72.)
		for i in int(rate * .2):
			port.advance(dt)
		expect(guard.rig._stance.lean > raised + .06, "Nearby shot lowers his head again")
		expect(guard.rig.sole(1).distance_to(foothold) < .01, "Front boot holds while ducking")
		for i in rate:
			if i == int(rate * .4):
				crowd.alarm(guard.position)
			port.advance(dt)
		expect(absf(guard.rig._stance.lean - raised) < .05, "A second report cannot restart the dip")
		expect(staff.position.is_equal_approx(resting), "Reports do not relaunch steel")
		expect(guard.reaction > 3. - .01, "Refiring cannot rewind the escape")
	port.start()
	expect(not guard.disarmed and not staff.released, "Restart restores the grip")
	port.shoot(Vector2(960., 420.))
	for i in 8:
		port.advance(1. / 60.)
	expect(guard.action == "startle" and staff.released, "A distant report retains the normal flinch")


func check_patrol(port) -> void:
	var crowd = port.crowd
	var guard = crowd._watch
	var staff = crowd.staff
	var wet = port.get_node("Bounce")._wet
	for rate in [30, 60, 120]:
		var dt: float = 1. / rate
		port.start()
		var paired := 0
		var gap := 0.
		var foot := Vector2.ZERO
		var planted := true
		var porter := false
		var sailor := false
		for f in int(4.1 * rate):
			crowd.update_scene(dt, crowd.clock + dt, false, port.car)
			for i in [3, 4]:
				var rig = crowd.actors[i].rig
				if rig._action != "station": continue
				var neck: Transform2D = rig._bone[rig._coat + 2]
				var palm: Vector2 = rig.hand * Vector2(rig._facing, 1.)
				if i == 3:
					porter = porter or palm.distance_to(neck * Vector2(13.,-21.)) < 4.
				else:
					sailor = sailor or palm.distance_to(neck * Vector2(16.,-7.)) < 1.
			if guard.action == "station" and crowd.clock > 3.5:
				if paired == 0: foot = staff.position
				var palm: Vector2 = guard.rig._bone[1] * Vector2(14.,0.)
				var at: Vector2 = guard.transform * (palm * Vector2(guard.heading,1.))
				var off: Vector2 = staff.transform.affine_inverse() * at
				paired += 1
				gap = maxf(gap, absf(off.x))
				planted = planted and staff.position.is_equal_approx(foot)
		expect(porter and sailor, "Porter shades his brow and sailor calls at %d Hz" % rate)
		expect(paired > rate / 2 and gap < .01 and planted, "Both grips share one planted staff")
		port.present(Vector2.ZERO)
		for i in [2, 3, 4]:
			var actor = crowd.actors[i]
			var band: Vector4 = actor.rig.tie_span(actor.transform)
			var knot := Vector2(band.x,band.y)
			var tip := Vector2(band.z,band.w)
			expect(actor.hit(knot.lerp(tip,.50)), "Loose sash stays in the hit mask")
			expect(band == actor.rig.material.get_shader_parameter("tie")
				and band == wet._figures[i].material.get_shader_parameter("tie"),
				"The reflected sash shades the same fold")
	port.start()


func check_citrus(port) -> void:
	var rig = port.get_node("Rigging")
	var basket = port.tackle.get_node("Oranges")
	var fruit = basket.spill
	var cues := []
	var reports := []
	port.cue.connect(func(sound: String, _at: Vector2):
		if sound in ["wicker", "orange"]: reports.append(sound))
	port.tackle.spilled.connect(func(at: Vector2): cues.append(at))
	var rest := Vector2.ZERO
	for rate in [30,60,120]:
		port.start()
		cues.clear()
		reports.clear()
		var dt: float = 1./rate
		rig.simulate(.5,.5)
		var rim: Vector2 = basket.at + Vector2(-38.,-21.).rotated(basket.angle)*basket.scale
		expect(port.shoot(basket.at) == "fruit", "Split the wicker in midair")
		expect(fruit.visible and fruit.point(4).distance_to(rim) < .01, "Fruit inherits the swinging rim")
		expect(fruit.wet and fruit.material.get_shader_parameter("light_field") != null,
				"Loose oranges receive wet contact and the live lamp map")
		var previous: Vector2 = rim
		var jump := 0.
		var penetration := 0.
		for frame in rate*2:
			rig.simulate(dt,.5+(frame+1)*dt)
			var next: Vector2 = fruit.point(4)
			jump = maxf(jump,next.distance_to(previous)/dt)
			previous = next
			for i in fruit.PACK.size():
				var bottom: float = fruit.point(i).y + fruit.PACK[i].z*basket.scale.x
				penetration = maxf(penetration,bottom-fruit._lane[i])
			if frame == rate/2:
				expect(cues.is_empty(), "The mission waits for the basket to reach the floor")
				expect(fruit.point(8).x-next.x > 144., "Opposite edges of the basket fan apart")
				var picked: Vector2 = fruit.point(8)
				expect(rig.resolve_shot(picked) == "fruit", "Pick a single moving orange")
				expect(not fruit.strike(picked), "No second hit on missing fruit")
		# Falling from the hook builds nearly 1,000 points/s at impact.
		# Bound the whole path by the speed just before the first bounce.
		var peak: Vector2 = fruit._launch[4] + Vector2.DOWN * fruit.GRAVITY * fruit._flight[4]
		expect(jump <= peak.length() + .01 and penetration < .01,
				"No teleport or sinking on the first or later contacts")
		if rate == 30: rest = fruit.point(4)
		expect(rest.distance_to(fruit.point(4)) < .03, "Same resting mark at 30, 60 and 120 Hz")
		expect(port.shoot(rest) == "fruit" and not fruit.strike(rest), "Popped fruit stays gone")
		expect(reports == ["wicker","orange"], "Only the first direct hit breaks the wicker")
		expect(cues.size() == 1, "One spill cue regardless of hits on loose fruit")
	port.start()
	cues.clear()
	expect(not fruit.visible and not fruit.strike(rest), "Retry clears the fruit picker")
	expect(port.shoot(Vector2(916.,221.)) == "rope", "Cut the sling instead of breaking the bowl")
	for step in 12: port.advance(1./30.)
	expect(not fruit.visible, "Intact load keeps its oranges on the way down")
	for step in 64: port.advance(1./30.)
	expect(fruit.visible and cues.size() == 1 and port.crowd.interrupted,
			"Rope release still spills on impact and trips the courier")


func check_tear(port) -> void:
	var people = port.crowd
	var post = people.post
	var scraps = people.torn
	var flight: Array = []
	for hz in [30,60,120]:
		var dt: float = 1. / hz
		port.start()
		people.update_scene(dt, 6.3, false, port.car)
		people.update_scene(dt, 6.5, false, port.car)
		var offered: float = post.position.y
		for i in hz:
			people.update_scene(dt, 6.5 + (i+1)*dt, false, port.car)
		expect(post.position.y < offered - 8., "The buyer lifts the handoff into the light")
		expect(post._holders.size() == 2, "Both hands support the raised page")
		for hand in post._holders:
			var local: Vector2 = post.transform.affine_inverse() * hand.hand_point()
			expect(absf(absf(local.x) - 20.) < 2. and absf(local.y) < .2,
				"Both grips track the pitched fold")
		var held: Transform2D = post.transform
		expect(port.shoot(post.position) == "paper", "Exposed seal between the two grips")
		expect(not post.visible and not post.hit(post.position) and post._holders.is_empty(),
			"No hidden target after the split")
		expect(scraps.visible and scraps._hands.size() == 2, "Retain the two physical pinches")
		for matrix in scraps._pivot:
			expect(matrix.is_equal_approx(held), "Rebuild the page at the exact shot pose")
		var t0: float = scraps.age
		port.present(Vector2.ZERO)
		port.present(Vector2(.51,.31))
		expect(scraps.age == t0, "Framing preserves the torn folds")
		for n in hz / 5:
			people.update_scene(dt, 7.5 + (n+1)*dt, false, port.car)
		if hz == 30: flight = scraps._pivot.duplicate()
		for i in scraps._pivot.size():
			expect(flight[i].is_equal_approx(scraps._pivot[i]), "Flight is independent of frame rate")
		for n in hz * 2:
			scraps.advance(dt)
		var wax: Vector2 = scraps._pivot[scraps.WAX].origin
		expect(absf(wax.y - scraps.deck + 5.) < .001, "Wax comes to rest on the original lane")
		port.start()
		expect(not scraps.visible and scraps._hands.is_empty(), "Retry clears the torn paper")
	# A shot at the grounded page must inherit its visible pitch.
	people.update_scene(.01, 7.1, false, port.car)
	people.alarm(Vector2.ZERO)
	people.spill(people._owner.position)
	for n in 45: people.update_scene(1./60., 7.1 + (n+1)/60., false, port.car)
	var flat: Transform2D = post.transform
	expect(post.wet and post._splash > 0. and post._splash < .39, "Wet landing starts a single ripple")
	expect(port.shoot(post.position) == "paper" and scraps._hands.is_empty(), "Loose hit has no hand")
	expect(scraps._pivot[scraps.WAX].is_equal_approx(flat), "Grounded wax keeps the low angle")
	port.start()


func check_wake(port) -> void:
	var people = port.crowd
	var page = people.post
	var wake = people.wake
	for rate in [30,60,120]:
		var dt: float = 1. / rate
		for rain in [true,false]:
			port.start()
			page.wet = rain
			people.update_scene(.01, 7.1, false, port.car)
			var lane: float = people._owner.position.y
			var moon: Transform2D = page.cast_pose(lane, Vector4(0.,0.,0.,1.))
			var lamp: Transform2D = page.cast_pose(lane, Vector4(1.,.8,0.,1.))
			expect(moon.origin.x > page.position.x and lamp.origin.x < page.position.x,
					"Shift the airborne cast away from the dominant source")
			people.alarm(Vector2.ZERO)
			people.spill(people._owner.position)
			var actor = people._owner
			var stance
			var skid_origin: Vector2
			for n in rate:
				people.update_scene(dt,people.clock + dt,false,port.car)
				stance = actor.rig._stance
				if n+1 == roundi(rate*.30):
					expect(actor.action == "skid" and stance.soles[1].x > 55. and stance.lean < 0.,
							"The boot slips ahead of the hips")
					expect(actor.position.y == lane and absf(actor.rig.sole(1).y)<1.,
							"The heel stays on the actor's lane")
					expect((wake.heel_age < .2) == rain and wake.palm_age == INF,
							"Only the heel throws water before the catch")
					skid_origin = wake._heel
					people.alarm(page.position)
			expect(stance.kneel > .99 and stance.hands[0].y == -6., "One palm breaks the fall")
			expect(actor.position.y == lane and wake._heel == skid_origin, "The spray stays on the paving")
			expect((wake.palm_age < .4) == rain and wake.heel_age > .7, "Refire never repeats the skid")
			var landing: Transform2D = page.transform
			var shadow: Transform2D = page.cast_pose(lane, Vector4(1.,.8,0.,1.))
			expect(landing.x.is_equal_approx(shadow.x) and landing.y.is_equal_approx(shadow.y),
					"At rest the shadow follows the pitched edge")
			expect(landing.origin.distance_to(shadow.origin) < 2.,"Tight contact at rest")
			expect(wake.visible == rain and wake.contact == rain,"Only rain makes a wake")
			if rain:
				expect(wake.plane == landing,"Place the splash on the page footprint")
			var first: float = wake.impact
			people.alarm(page.position)
			for n in rate:
				people.update_scene(dt,people.clock + dt,false,port.car)
			expect(not wake.contact and page.position.y < landing.origin.y-42.,"Grip lifts the page")
			if rain:
				expect(wake.visible and wake.plane == landing, "Peel leaves the contact on stone")
				expect(absf(wake.impact - first - 1.) < .001,"A second report cannot repeat the impact")
				expect(wake.peel > .20 and wake.peel < .3,"Drainage follows the lift")
				for n in rate:
					people.update_scene(dt,people.clock + dt,false,port.car)
				expect(not wake.visible,"Wake expires as the carrier runs")
			port.start()
			expect(not wake.visible and wake.impact == INF and wake.peel == INF,"Restart clears the print")
			expect(wake.heel_age == INF and wake.palm_age == INF, "Restart clears both sprays")
	page.wet = true


func check_riding_light(port) -> void:
	var harbor = port.harbor
	var boat = harbor.dhow
	var lamp = boat.lamp
	var splash := Vector2.ZERO
	var cues: Array[Vector2] = []
	var collect := func(kind: String, at: Vector2):
		if kind == "water": cues.append(at)
	port.cue.connect(collect)
	for rate in [30, 60, 120]:
		port.start()
		harbor.update_scene(.8, Vector2(.4,-.2))
		expect(lamp.lit() and lamp.cut < 0., "Replay hoists an intact riding light")
		var start: Vector2 = lamp.at
		var link: Vector2 = lamp.HOOK.lerp(start,.4)
		expect(port.shoot(boat.transform * link) == "rope", "Cut the swaying outboard chain")
		expect(boat.hit(link) != "rope", "No floating chain pick")
		for i in range(1,rate+1):
			harbor.update_scene(.8+float(i)/rate,Vector2.ZERO)
			if i == rate/3:
				var key: Vector3 = harbor.sky.get_shader_parameter("riding_light")
				var falling: Vector2 = lamp.at
				expect(falling.y>start.y+20. and lamp.lit(), "Intact light slips overboard")
				expect(Vector2(key.x,key.y)==falling and key.z>0., "Water follows the falling wick")
				expect(not boat.lantern_on, "Gunwale blocks warm key to crew")
				expect(boat.hit(falling)=="lamp" and boat.hit(start)!="lamp", "Pick follows the glass")
				harbor.update_scene(.8+float(i)/rate,Vector2(.2,.3))
				expect(lamp.at == falling, "Presenting while paused leaves the lamp still")
		if rate==30: splash = lamp.at
		expect(cues.size()==1, "A single splash cue plays on contact")
		cues.clear()
		expect(splash.distance_to(lamp.at)<.01 and splash.y==lamp.SEA, "One landing at every cadence")
		expect(not lamp.lit() and harbor.sky.get_shader_parameter("riding_light").z==0.,
				"Water quenches the outboard light")
	port.start()
	port.present(Vector2.ZERO)
	expect(port.shoot(boat.transform*lamp.HOOK.lerp(lamp.at,.4))=="rope", "Chain restored")
	harbor.update_scene(.29,Vector2.ZERO)
	expect(harbor.strike(boat.transform*lamp.at)=="lamp", "Glass still breaks in flight")
	expect(harbor.sky.get_shader_parameter("riding_light").z==0., "No stale water reflection on impact")
	harbor.update_scene(.8,Vector2.ZERO)
	expect(cues.is_empty(), "Shattered glass cannot play the intact splash later")
	port.cue.disconnect(collect)
	expect(not lamp.lit() and lamp.broken>=0., "Airborne break kills the flame immediately")


func check_exchange(port) -> void:
	var people = port.crowd
	var giver = people._sender.rig
	var buyer = people._receiver.rig
	var shirt = buyer.material
	var echo = port.get_node("Bounce")._wet._figures[1].material
	for hz in [30, 60, 120]:
		port.start()
		var dt: float = 1. / hz
		var shared := 0
		for frame in 3 * hz:
			var t: float = 5.5 + frame * dt
			people.update_scene(dt, t, false, port.car)
			if people.post._holders.size() == 2:
				shared += 1
				var spare: Vector2 = buyer._stance.hands[0]
				var wrist: Vector2 = buyer.wrist * Vector2(-1.,1.)
				expect(spare.distance_to(wrist) < 15., "Buyer braces the presenting wrist")
				expect(people.target(people.letter) == people.actors.size(), "Hands leave the seal clear")
			if frame == hz * 2:
				port.present(Vector2(-.28,.16))
				var arm: Vector4 = shirt.get_shader_parameter("sleeve")
				expect(arm == echo.get_shader_parameter("sleeve"), "Arm shade matches in water")
				expect(arm == buyer.sleeve_span(people._receiver.transform), "Arm shade follows buyer")
		expect(shared > hz / 3, "Shared grip at %d Hz" % hz)
		expect(giver._stance.hand_shape == giver.Motion.OPEN, "Free fingers after transfer")
		expect(people.post._holders == [people._receiver], "Buyer takes the envelope")
		port.start()
		expect(buyer.exchange_phase < 0. and giver.exchange_phase < 0., "Replay clears the lift")


func check_missed_seal(port) -> void:
	var people = port.crowd
	var torn = people.torn
	for start in [7.2, 7.5]:
		for hz in [30, 60, 120]:
			port.start()
			var dt: float = 1. / hz
			people.update_scene(dt, start - .4, false, port.car)
			for i in roundi(.4 * hz):
				people.update_scene(dt, start - .4 + (i + 1) * dt, false, port.car)
			port.present(Vector2.ZERO)
			var owner = people._owner
			var other = people._sender if owner == people._receiver else people._receiver
			var lane: Vector2 = owner.position
			expect(port.shoot(people.letter) == "paper", "Tear held by %s" % owner.role)
			var prev: Vector2 = owner.hand_point()
			var peak := 0.
			for i in range(1, 2 * hz + 1):
				people.update_scene(dt, start + i * dt, false, port.car)
				var stance = owner.rig._stance
				peak = maxf(peak, prev.distance_to(owner.hand_point()) * hz)
				prev = owner.hand_point()
				if i == hz / 5:
					expect(stance.lean < -.15 and other.action == "recoil",
							"Both hands release before the carrier reaches down")
				if i == hz / 2:
					# A later sound cannot rewind a tear or the release.
					people.alarm(Vector2(795., 410.))
					expect(other.action == "run", "The other actor has broken away")
					var sample := Vector2(1010., 574.)
					var warm: Color = torn.tint_at(sample)
					port.tackle.strike(port.tackle.market_lamp.at)
					port.present(Vector2.ZERO)
					var cool: Color = torn.tint_at(sample)
					expect(cool.r < warm.r and cool.b > warm.b, "Torn pieces lose the warm key")
				if i == roundi(.8 * hz):
					expect(absf(prev.y - lane.y + 8.) < 2., "Near hand reaches the paving")
					var wrist: Vector2 = owner.rig.wrist.lerp(owner.rig.hand, .2)
					expect(people.target(lane + wrist * owner.scale) == people.actors.find(owner),
							"Outstretched cuff stays hittable")
					var wax: Vector2 = torn._pivot[torn.WAX].origin
					expect(prev.distance_to(wax) > 15., "The fingers miss the bouncing seal")
			expect(owner.position == lane and peak < 640., "One fluid sweep on the same plane")
			expect(owner.rig._stance.hand_shape == owner.rig.Motion.GRIP and prev.y < lane.y - 73.,
					"The empty hand closes and comes back up")
			for sheet in torn._pivot:
				var vertical := Vector2(sheet.x.y, sheet.y.y)
				expect(absf(vertical.length() - .38) < .01, "Every scrap lies flat after tumbling")
	port.start()
