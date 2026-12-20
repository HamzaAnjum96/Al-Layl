extends SceneTree
## Independent of the solution suite. Exercise motion and sound from the
## same accepted trigger, including paths which use custom shot picking.
var game
var failed := 0
var checks := 0
var calls: Array[String] = []


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		failed += 1


func tick(frames: int) -> void:
	for i in frames:
		game._process(.05)


func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	for i in 3:
		game.load_contract(game.catalog[i], false)
		var s = game.stage
		calls.clear()
		s.cue.connect(func(key, _at): calls.append(key))
		tick(25)
		var windows
		var at := Vector2(793, 102)
		match i:
			0:
				windows = s.harbor.shutters
			1:
				windows = s.get_node("Rooftops").shutters
				at = s.pots[1].at + Vector2(0., -18.)
			2:
				at = s.room_point(0, Vector2(30., 9.))
		var first: float = s.clock + s.offset
		var kind: String = game.fire(at)
		check(not kind.is_empty() and game.result.is_empty(), "Live shot, scene %s" % i)
		check(game.fire(at) == "", "A blocked trigger cannot add another reaction")
		tick(8)
		if i == 2:
			check(s.pigeons.launched == first and s.pigeons.visible, "Birds lifting off")
			check(s.skyline._reports == 1, "One group of neighbours")
			check(s.gutters.spray.visible and s.gutters._shocks.size() == 1, "One wet ledge")
			check(s.neighbour._reaction.x > 0., "Pharmacy lamp wakes up")
			check(calls.count("pigeons") == 1, "One wing cue")
		else:
			check(windows.reported == first and windows.visible, "Neighbours hear the shot")
			if i == 0:
				check(s.harbor.startled == first, "Gulls scatter")
			else:
				check(kind == "pot" and s.pots[1].broken, "A jar alerts the rooftops")
				var roofs = s.get_node("Rooftops")
				check(
					roofs._wind.fright == first and roofs._sparks.fright == first, "Birds and dust"
				)
		game.pause(true)
		var stopped: float = s.clock
		tick(30)
		check(s.clock == stopped and "hounds" not in calls, "Pause also holds delayed sound")
		game.pause(false)
		tick(13)
		var again: String = game.fire(Vector2(972., 48.))
		check(not again.is_empty(), "Second accepted shot")
		tick(3)
		check(calls.count("hounds") == 1, "One delayed answer per scene")
		if i == 2:
			check(s.pigeons.launched == first and s.neighbour._startled_at == first, "No rewind")
			check(s.neighbour._reaction.y > .8, "Drape pulled back")
			check(s.skyline._reports == 2 and s.skyline._calls.has(first), "Independent replies")
			check(not s.gutters.spray.visible, "Drain the first sill")
		else:
			check(windows.reported == first, "Keep opening on second report")
		tick(103)
		check(calls.count("hounds") == 1, "No retrigger")
		if i == 2:
			check(not s.pigeons.visible and s.pigeons.departed, "Clear the sky")
			check(s.neighbour._reaction == Vector2.ZERO, "Curtains and lamp restored")
		else:
			check(not windows.visible, "Distant shutters closed")
		game.reset()
		calls.clear()
		if i == 2:
			check(s.pigeons.launched == INF and s.pigeons.visible, "Roost restored")
			check(s.skyline._reports == 0 and not s.gutters.spray.visible, "Fresh neighbourhood")
			check_train(s)
		else:
			check(windows.reported == -INF and not windows.visible, "Clear shutter history")
		check("hounds" not in calls, "Silent on restart")
	await check_material_mix()
	check_tokyo()
	await check_aircraft_mix(game.stage)
	await check_warning_lamps(game.stage)
	check_bay_life(game.stage)
	game.queue_free()
	# Let the dummy mixer retire positional voices and the rain bed before shutdown.
	await create_timer(.55).timeout
	print("Aftershot checks: ", checks, " failed: ", failed)
	quit(int(failed > 0))


func check_train(s) -> void:
	# Time spent on a briefing still counts for the trains and city.
	var arrival: float = s.street.first_arrival(s.PERCH.x)
	s.offset = arrival - .6
	s.idle(.6, s.offset)
	game.refresh()
	check(s.pigeons.launched < s.offset and s.pigeons.visible, "Clear the track before arrival")
	check(s.skyline._reports == 0 and s.neighbour._reaction == Vector2.ZERO, "Train is not a shot")
	game.reset()
	s.street.viaduct.cut = true
	s.advance(arrival + .5)
	game.refresh()
	check(s.pigeons.launched == INF, "No local on a cut signal")
	game.reset()
	s.advance(15.12)
	game.refresh()
	for i in range(12, 18):
		var at: Vector2 = s.center(i)
		if s.street.train_at(at):
			s.shoot(at)
			check(s.gutters._shocks.is_empty(), "Train shields the ledge")
			check(s.gutters.spray.get_index() < s.street.get_index(), "Train covers runoff")
			return
	check(false, "Expected an occupied track")


func _voices(key: String) -> int:
	var sample: AudioStream = game.sound.CUES[key]
	return game.sound._effects.filter(func(p): return p.stream == sample).size()


func check_material_mix() -> void:
	var mix = game.sound
	mix.mute(false)
	mix.unseal()
	game.load_contract(game.catalog[0], false)
	var basket = game.stage.tackle.get_node("Oranges")
	check(game.fire(basket.at) == "fruit", "Break the hanging basket")
	check(_voices("wicker") == 1 and _voices("wood") == 0, "One wicker break without a wood hit")
	tick(25)
	check(_voices("spill") == 1 and _voices("wood") == 0, "Only fruit bounces at ground contact")
	check(game.fire(basket.spill.point(8)) == "fruit", "Hit a single loose orange")
	check(_voices("orange") == 1 and _voices("wicker") == 1, "An orange cannot break the basket again")
	game.load_contract(game.catalog[2], false)
	var taxi = game.stage.street._cab
	var grille: Vector2 = taxi.transform * Vector2(226., -31.)
	check(game.fire(grille) == "steam", "Breach the radiator")
	check(
		_voices("radiator") == 1 and _voices("metal") == 0 and _voices("puncture") == 0,
		"Only the radiator foley plays on a fresh breach"
	)
	await physics_frame
	await physics_frame
	var vent = mix._effects[mix.RADIATOR_VOICE]
	game.pause(true)
	check(vent.stream_paused, "Pause holds the steam hiss")
	game.pause(false)
	check(vent.playing and not vent.stream_paused, "Resume the original pressure loss")
	tick(20)
	check(game.fire(grille) == "metal" and _voices("metal") == 1, "Repeat hit only scores the grille")
	tick(20)
	var rear: Vector2 = taxi.transform * Vector2(taxi.WHEELS[0], taxi.AXLE)
	check(game.fire(rear) == "wheel" and _voices("puncture") == 1, "Tyre still gets its own pop")
	for i in mix.VOICES:
		mix.play("glass")
	check(vent.playing and _voices("radiator") == 1, "Debris cannot steal the pressure tail")
	mix.play("lose")
	var initial: float = vent.volume_db
	mix._process(.2)
	check(vent.playing and vent.volume_db < initial, "An early result fades the pressure tail")
	mix._process(.6)
	mix.play("radiator")
	check(not vent.playing and vent.stream == null, "Result retires the hiss and blocks a relaunch")
	game.reset()
	check(game.fire(grille) == "steam" and vent.playing, "Replay restores the radiator cue")
	game.reset()
	check(not vent.playing and vent.stream == null, "Retry clears pressure immediately")
	check(
		game.fire(game.stage.street.ground(game.stage.street.STEAM)) == "steam"
		and _voices("metal") == 1 and _voices("radiator") == 0,
		"Street grate keeps its independent metal impact"
	)


func check_tokyo() -> void:
	# Neon Rain: crows on the catenary truss, a stray on the vending machines
	# and a dog behind the inn answer the first report once.
	game.load_contract(game.catalog[3], false)
	var s = game.stage
	var stamps := []
	calls.clear()
	s.cue.connect(func(key, _at):
		calls.append(key)
		stamps.append([key, s.clock + s.offset])
	)
	tick(25)
	check(s.crows.launched == INF and s.crows.visible, "Crows roost on the truss")
	check(s.crows.get_parent() == s.rail, "Crows share the railway plane")
	check(s.stray.startled == INF and s.stray.visible, "Stray on the vending machine")
	check(
		s.stray.get_parent() == s
		and s.chain.get_index() == s.spatter.awning.get_index() + 1
		and s.stray.get_index() == s.chain.get_index() + 1
		and s.stray.get_index() < s.cast[s.BACK[1]].get_index(),
		"Stray sits on the machines, behind the people on the pavement"
	)
	var widest: float = game.MID.x + game.MAX_WIDTH * .5
	check(
		s.stray.SEAT.x + s.stray.reach(s.stray.GONE).x - s.stray.TAIL > widest,
		"Stray leaves the widest view before it hides"
	)
	var path := PackedVector2Array()
	for age in range(0, 161, 2):
		path.append(s.stray.reach(age * .01))
	var drift := 0.
	var lowest := -INF
	for i in range(1, path.size()):
		drift = minf(drift, path[i].x - path[i - 1].x)
		lowest = maxf(lowest, path[i].y)
	check(drift >= 0., "Stray only ever runs right")
	check(lowest == s.stray.HOP.y, "Stray lands on the pavement and stays there")
	check(
		s.stray.SEAT.x + s.stray.reach(s.stray.DROP).x + s.stray.NOSE <= s.stray.GLASS,
		"Stray leaves the lid at the end of the right machine"
	)
	check_stray_shapes(s.stray)
	# No render between these samples. Focus asks for the new silhouette
	# during stage presentation, before the next canvas redraw.
	var perch: Rect2 = s.crows.bounds()
	check(perch.has_area() and not s.crows.silhouette().is_empty(), "Flock ready before first draw")
	var first: float = s.clock + s.offset
	var kind: String = game.fire(Vector2(300., 120.))
	check(kind == "air" and game.result.is_empty(), "Live shot into the sky, Tokyo")
	check(game.fire(Vector2(300., 120.)) == "", "A blocked trigger cannot startle Tokyo twice")
	tick(8)
	check(s.crows.launched == first and s.crows.visible, "Crows lift off the truss")
	var flying: Array = s.crows.silhouette()
	var sky: Rect2 = s.crows.bounds()
	check(flying.size() == 2 and sky.end.y < perch.position.y, "Focus follows takeoff on this frame")
	if flying.size() == 2:
		var box := Rect2(flying[1][0], Vector2.ZERO)
		for vertex in flying[1]:
			box = box.expand(vertex)
		check(box == sky, "Lens and flock share a pose")
	check(s.stray.startled == first and s.stray.visible, "Stray bolts along the machines")
	check(calls.count("crows") == 1, "One caw")
	game.pause(true)
	var stopped: float = s.clock
	tick(30)
	check(s.clock == stopped and "hounds" not in calls, "Pause holds the dog in Tokyo")
	game.pause(false)
	tick(13)
	check(not game.fire(Vector2(330., 110.)).is_empty(), "Second accepted shot, Tokyo")
	tick(3)
	check(calls.count("hounds") == 1, "The dog answers once")
	check(s.crows.launched == first and s.stray.startled == first, "No second startle")
	tick(103)
	check(calls.count("hounds") == 1 and calls.count("crows") == 1, "No retrigger, Tokyo")
	check(not s.crows.visible and s.crows.departed, "Crows gone")
	check(s.crows.silhouette().is_empty() and not s.crows.bounds().has_area(), "Flock clears focus")
	check(not s.stray.visible and s.stray.gone, "Stray gone")
	game.reset()
	calls.clear()
	check(s.crows.launched == INF and s.crows.visible, "Crows back on the truss")
	check(s.stray.startled == INF and s.stray.visible and not s.stray.gone, "Stray back")
	check("hounds" not in calls and "crows" not in calls, "Silent on restart, Tokyo")
	check_platform(s, stamps)
	check_storm(s, stamps)
	check_rain_contact(s)
	check_airliner(s)


# Every outline the stray paints must triangulate, or the canvas drops it.
# NOSE bounds the gallop along the lids and TAIL the sprint once landed.
func check_stray_shapes(stray) -> void:
	var broken := 0
	for i in 1500:
		var sit: Dictionary = stray.sitting(i * .02, float(i % 5) * .25)
		for key in ["body", "tail"]:
			broken += int(Geometry2D.triangulate_polygon(sit[key]).is_empty())
	var front := -INF
	var back := INF
	for i in range(roundi(stray.RUN * 100.), roundi(stray.GONE * 100.)):
		var age := i * .01
		var pose: Dictionary = stray.stride(age, stray.leap(age).x)
		var xs := PackedFloat32Array()
		for key in ["body", "neck", "skull", "tail"]:
			broken += int(Geometry2D.triangulate_polygon(pose[key]).is_empty())
			for v in pose[key]:
				xs.append(v.x)
		for leg in pose.far + pose.near:
			for piece in leg[0]:
				for v in piece:
					xs.append(v.x)
			for j in leg[1].size():
				xs.append(leg[1][j].x + leg[2][j])
				xs.append(leg[1][j].x - leg[2][j])
		if age < stray.DROP:
			front = maxf(front, Array(xs).max())
		elif age >= stray.LAND + .12:
			back = minf(back, Array(xs).min())
	check(broken == 0, "Every stray outline triangulates, %d broken" % broken)
	check(front <= stray.NOSE, "Stray reaches %.1f ahead along the lids" % front)
	check(-back <= stray.TAIL, "Stray trails %.1f behind on the pavement" % -back)
	# Idle life: the stray watches each train and now and then shakes the
	# rain off its head, flinging drops clear of its body.
	var Stray = stray.get_script()
	var shaking := 0
	var flung := 0
	var inside := 0
	for i in 4600:
		var t := i * .02
		if Stray.shake(t) < 0.:
			continue
		shaking += 1
		var sit: Dictionary = stray.sitting(t)
		for drop in stray.flung(t, sit.nod, sit.breath):
			flung += 1
			inside += int(Geometry2D.is_point_in_polygon(drop[1], sit.body))
	check(
		shaking > 0 and shaking < 4600 * .03 and flung > 0 and inside == 0,
		"Stray shakes off the rain now and then, %d of %d drops on its body" % [inside, flung]
	)
	var watching: Dictionary = stray.sitting(Stray.RAIL.PERIOD * 3. + 1.5)
	var idle: Dictionary = stray.sitting(Stray.RAIL.PERIOD * 3. + 8.)
	check(watching.nod > idle.nod + .07, "Stray lifts its head to watch the train go over")


func check_platform(s, stamps: Array) -> void:
	# One approach phrase 2.4 s ahead of each train, alternating with the
	# direction of travel.
	game.reset()
	stamps.clear()
	tick(600)
	var rails := stamps.filter(func(e): return e[0] == "rail")
	var chimes := stamps.filter(func(e): return e[0].begins_with("chime_"))
	check(rails.size() == 3 and chimes.size() == 2, "One phrase before each train")
	for c in chimes:
		var next := rails.filter(func(e): return e[1] > c[1])
		check(not next.is_empty() and absf(next[0][1] - c[1] - s.CALL) < .1, "Phrase leads the train")
	check(chimes.size() == 2 and chimes[0][0] != chimes[1][0], "Phrases alternate with direction")


func check_storm(s, stamps: Array) -> void:
	# The bolt, the glow and the roll of thunder all follow the stage clock.
	var storm = s.rail._bay.storm
	var Storm = s.Storm
	var strike: float = Storm.strike_time(0)
	check(Storm.latest(strike - .01) == -1 and Storm.latest(strike) == 0, "First strike")
	game.reset()
	s.offset = strike - .02
	stamps.clear()
	tick(1)
	check(storm.flash > .3 and storm._k == 0, "Lightning lights the bay")
	tick(30)
	check(storm.flash < .002, "Flash settles")
	s.offset = strike + Storm.delay(0) - .5 - s.clock
	tick(20)
	var thunder := stamps.filter(func(e): return e[0] == "thunder")
	check(thunder.size() == 1, "One roll of thunder per strike")
	check(
		thunder.size() == 1 and absf(thunder[0][1] - strike - Storm.delay(0)) < .06,
		"Thunder trails the flash"
	)
	game.reset()
	game.impact.reduced = true
	s.offset = strike - .02
	var peak := 0.
	for i in 30:
		tick(1)
		peak = maxf(peak, storm.flash)
	check(peak > 0. and peak <= .2 and storm._quiet, "Reduce flashes keeps one dim glow")
	game.impact.reduced = false
	game.reset()


# Rain contact: every splash is a function of the stage clock, lands only
# on open surfaces and never on anything a player could shoot.
func check_rain_contact(s) -> void:
	game.reset()
	tick(4)
	var sp = s.spatter
	check(
		sp.get_parent() == s and sp.get_index() == s.district.front.get_index() + 1
		and sp.get_index() < s.cast[s.FORE[0]].get_index(),
		"Rain contact paints between the inn's front and the pavement"
	)
	check(
		sp.awning.get_parent() == s and sp.awning.get_index() == s.kitchen.front.get_index() + 1,
		"Awning splashes sit just above the counter"
	)
	check(
		sp.back.get_parent() == s and sp.back.get_index() < s.cast[s.BACK[0]].get_index(),
		"Stair roof splashes stay behind the cast"
	)
	check(
		sp.train.get_parent() == s.rail and sp.dent.get_parent() == s.rail
		and sp.dent.get_index() == s.crows.get_index() + 1
		and sp.train.get_index() == sp.dent.get_index() + 1,
		"Train roof splashes share the railway plane, over the dents in the roof's sheen"
	)
	check(
		sp.dent.material.blend_mode == CanvasItemMaterial.BLEND_MODE_SUB
		and sp.train.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
		"Dents take light away and crowns add it"
	)
	var t: float = s.clock + s.offset
	var first := _spatter(sp, s, t)
	_spatter(sp, s, t + .37)
	var again := _spatter(sp, s, t)
	check(not first[0].is_empty() and first == again, "Splashes follow the stage clock")
	# Every site stays inside its strip's bounds and away from the props.
	var housing := Rect2(405, 318, 13, 28).grow(4.)
	var blade: Rect2 = s.district.BLADE.grow(3.)
	var lamps: Array = preload("res://missions/tokyo/gallery_ink.gd").LAMPS
	var strays := 0
	var props := 0
	var perch := 0
	for strip in sp._front + sp._back + sp._tiles + sp._steel:
		for i in 61:
			for j in 11:
				sp._perched = true
				var at: Vector2 = sp._site(strip, lerpf(strip.span.x, strip.span.y, i / 60.), j / 10.)
				if at == Vector2.INF:
					continue
				strays += int(not strip.bounds.has_point(at))
				props += int(housing.has_point(at) or blade.has_point(at))
				for lamp in lamps:
					props += int(at.distance_to(lamp) < 9.)
				perch += int(strip.trim == sp.TRUSS and at.x > 180. and at.x < 252.)
	check(strays == 0, "Splash sites stay inside their strips, %d astray" % strays)
	check(props == 0, "No splash lands on a prop, %d found" % props)
	check(perch == 0, "The crows' perch stays dry while they roost")
	sp._perched = false
	var truss = sp._steel[0]
	check(
		sp._site(truss, (214. - truss.a.x) / (truss.b.x - truss.a.x), 0.) != Vector2.INF,
		"Rain reaches the perch once the crows have gone"
	)
	# The motor car's collector stays dry: drops on the roof skip its base.
	var wet := 0
	var collector := 0
	for serial in 3:
		for i in 501:
			var spot: Vector2 = sp.roof_site(serial, i / 500.)
			if spot == Vector2.INF:
				continue
			wet += 1
			collector += int(serial == 1 and spot.x + 223. > 165. and spot.x + 223. < 241.)
	check(wet > 1300 and collector == 0, "Coach roofs wet, the collector's base dry")
	var landed := 0
	# Drips leave the deck's edge and land on the kerb.
	var drop := sqrt(2. * (sp.KERB - sp.DECK - 2.) / sp.FALL)
	check(drop > .4 and drop < .7, "Drips fall for about half a second")
	for spot in sp.DRIPS:
		landed += int(spot.x > -300. and spot.x < 480.)
	check(landed == sp.DRIPS.size(), "Every drip falls across the arcade mouth")
	check_wet_edges(sp, s.rail._shops)


func check_wet_edges(sp, shops) -> void:
	var samples = sp.Layer.new()
	var flash: float = sp._flash
	sp._flash = 1.
	sp._glints(samples, sp._front)
	sp._flash = flash
	var valid: bool = not samples._xy.is_empty()
	for v in samples._xy:
		valid = valid and v.is_finite()
	check(valid, "A lightning glint clipped by the karaoke sign keeps the rain batch finite")
	samples.free()

	# At this age only the beads remain. A moving roof shifts the whole
	# bead by slip * age, its trail by the slip at the start of the stroke.
	var still = sp.Layer.new()
	var moving = sp.Layer.new()
	var age := .11
	sp._crown(still, Vector2.ZERO, age, 1., Color.WHITE, 0., 2, .31)
	sp._crown(moving, Vector2.ZERO, age, 1., Color.WHITE, -64., 2, .31)
	check(
		still._xy.size() >= 6 and moving._xy.size() >= 6
		and is_equal_approx(still._xy[4].x - moving._xy[4].x, 64. * age)
		and is_equal_approx(still._xy[1].x - moving._xy[1].x, 64. * (age - .018)),
		"Carriage slip affects rain beads and trails exactly once"
	)
	still.free()
	moving.free()

	# Isolate a single drip above the arcade's second lamp, just as it
	# releases. Break the lamp without moving the train or the clock.
	var stamp: float = sp._t
	var spot: Vector3 = sp.DRIPS[7]
	var view := Rect2(spot.x - 8., sp.DECK - 5., 16., 30.)
	sp._t = (1.62 - spot.z) * spot.y + .001
	var lit = sp.Layer.new()
	var dim = sp.Layer.new()
	sp._drips(lit, view, 2)
	shops._broken[1] = true
	sp._drips(dim, view, 2)
	shops._broken.erase(1)
	sp._t = stamp
	check(lit._xy.size() == 13, "One six-vertex trail and one bead remain at release")
	check(lit._xy == dim._xy and lit._tints != dim._tints, "Drip light follows a broken arcade lamp")
	lit.free()
	dim.free()


func _spatter(sp, s, t: float) -> Array:
	sp._t = -1.
	sp.present(t, s)
	var out := []
	for layer in [sp, sp.train, sp.dent, sp.back, sp.awning]:
		layer._xy = PackedVector2Array()
		layer._tints = PackedColorArray()
		layer._tri = PackedInt32Array()
		layer.painter.call(layer)
		out.append(layer._xy)
		out.append(layer._tints)
		layer._xy = PackedVector2Array()
		layer._tints = PackedColorArray()
		layer._tri = PackedInt32Array()
	return out


# The airliners keep to a timetable on the stage clock and to open sky.
func check_warning_lamps(s) -> void:
	# The skyline paints itself, and publishes its lamps, on a drawn frame.
	for i in 3:
		await process_frame
	var city = s.rail._bay
	var total := 0
	var shared := 0
	for plane in [city._bay, city._towers]:
		check(
			plane.warnings.size() == 2
			and plane.warnings.all(func(w): return w.get_parent() == plane),
			"Each skyline plane flashes its own lamps over its towers"
		)
		for w in plane.warnings:
			total += w.lamps.size()
		shared += plane.warnings[0].lamps.size()
	check(
		city._bay.warnings[0].lamps.size() >= 15 and city._towers.warnings[0].lamps.size() >= 10,
		"Obstruction lamps across the far and near towers, %d in all" % total
	)
	check(shared > total * .55, "Most of the city's lamps flash together, %d of %d" % [shared, total])
	var clear := true
	for w in city._bay.warnings:
		for each in w.lamps:
			var at: Vector2 = each[0]
			var half := 3.
			if at.y > 211.:
				half = 3.17 + pow((at.y - 211.) / 137.2, 2.45) * 36.
			if at.y > 150. and absf(at.x - 311.) < half:
				clear = false
	for w in city._towers.warnings:
		for each in w.lamps:
			var at: Vector2 = each[0]
			var y := at.y - 224.
			if y > 0. and y < 140.:
				var a := 20. * sqrt(maxf(0., 1. - pow((y - 88.) / 99., 2.)))
				if absf(at.x - 222.) < a:
					clear = false
	check(clear, "No lamp shows through the tower lattice or the glass spire")
	var lowest := -INF
	var hud := false
	for plane in [city._bay, city._towers]:
		for w in plane.warnings:
			for each in w.lamps:
				var at: Vector2 = each[0]
				lowest = maxf(lowest, at.y)
				hud = hud or (at.x < 475. and at.y < 100.) or (at.x < 245. and at.y < 178.)
	check(lowest < 300. and not hud, "Lamps stay on the rooftops, clear of the HUD")
	var w0 = city._towers.warnings[0]
	var on := 0
	var peak := 0.
	var floor_ := INF
	for i in 120:
		var f: float = w0.flash(i / 60., w0.clock)
		on += int(f > .5)
		peak = maxf(peak, f)
		floor_ = minf(floor_, f)
	check(
		peak > .99 and floor_ == 0. and on > 24 and on < 60
		and absf(w0.flash(.4, w0.clock) - w0.flash(2.4, w0.clock)) < .001,
		"Lamps flash thirty times a minute and go dark between flashes"
	)
	city._towers.pulse(7.3, true)
	city._bay.pulse(.1, true)
	check(
		[city._bay, city._towers].all(func(plane): return plane.warnings.all(
			func(w): return w.modulate.a == .5)),
		"Reduced flashes hold the lamps steady"
	)
	city._towers.pulse(7.3, false)
	city._bay.pulse(.1, false)
	var scud = city.scud
	var Scud = scud.get_script()
	check(
		scud.get_index() == city._beacon.get_index() + 1 and scud.get_index() == city._towers.get_index() - 1,
		"Scud passes in front of the far city and the tower top, behind the near towers"
	)
	var lap: float = Scud.SPAN / Scud.SPEED
	var seam := absf(Scud.slide(3.7) - Scud.slide(3.7 + lap)) < .01
	var covered := true
	for i in 200:
		var shift: float = Scud.slide(i * lap / 200.)
		covered = covered and Scud.LEFT + shift < -460. and Scud.LEFT + 2. * Scud.SPAN + shift > 900.
	check(seam and covered, "Scud repeats seamlessly and always covers the widest view")


func check_airliner(s) -> void:
	var city = s.rail._bay
	var air = city.airliner
	check(
		air.get_parent() == city and air.get_index() == city._bay.get_index() + 1
		and air.get_index() < city._towers.get_index(),
		"Airliners fly above the far ridge and behind the towers"
	)
	var Air = air.get_script()
	check(Air.flights(Air.SERVICES[0][4] - .01).is_empty(), "Empty sky before the first arrival")
	var arrival: Array = Air.flights(24.8)
	check(
		arrival.size() == 1 and arrival[0].arriving and absf(arrival[0].nose.x - 427.) < 30.,
		"The arrival crosses the moon"
	)
	var high := INF
	var low := -INF
	var both := 0
	var gap := INF
	for i in 1200:
		var t := i * .1
		var sky: Array = Air.flights(t)
		both += int(sky.size() == 2)
		for leg in sky:
			if leg.nose.x < 530.:
				high = minf(high, leg.nose.y)
				low = maxf(low, leg.nose.y if leg.arriving else -INF)
		if sky.size() == 2:
			gap = minf(gap, sky[0].nose.distance_to(sky[1].nose))
	check(high > 100. and low < 185., "Arrivals stay in open sky, %.0f to %.0f" % [high, low])
	check(both > 0 and gap > 60., "Two aircraft never close on each other, %.0f apart" % gap)
	var west: Transform2D = Air.pose(arrival[0])
	check(west.determinant() < 0. and (west * Vector2(0, 1) - west.origin).y > 0., "Belly down flying west")
	# Reduced flashes: the beacon and strobes swell slowly.
	air._reduced = true
	var steepest := 0.
	var previous: float = air._beat(0., Air.STROBE, .035)
	for i in range(1, 600):
		var beat: float = air._beat(i / 60., Air.STROBE, .035)
		steepest = maxf(steepest, absf(beat - previous))
		previous = beat
	air._reduced = false
	check(steepest < .02, "Reduced flashes swell the strobes slowly")
	var peak := 0.
	for i in 200:
		peak = maxf(peak, air._beat(i * .007, Air.STROBE, .035))
	check(peak > .95, "Strobes flash at full strength")


func check_aircraft_mix(s) -> void:
	var mix = game.sound
	mix.mute(false)
	mix.unseal()
	mix._process(.5)
	var view: Transform2D = s.rail._bay.airliner.global_transform
	check(mix.JET.loop and mix.JET.get_length() > 10., "Seamless aircraft bed")
	mix.aircraft(14., view, true)
	check(mix._jet_gain.is_empty() or mix._jet_gain[0] == 0., "Arrival still behind the stairs")
	mix.aircraft(16., view, true)
	var entering: float = mix._jet_gain[0]
	s.offset = 39. - s.clock
	game.refresh()
	mix._process(.05)
	var jet = mix._jets[0]
	var sky: float = jet.volume_db
	check(jet.playing and mix._jet_gain[0] > entering and entering > 0., "Arrival swells in open sky")
	check(jet.bus == mix._weather and sky < mix._rain.volume_db - 5., "Aircraft beneath rain")
	var now: Vector2 = view * s.rail._bay.airliner.flights(39.)[0].nose
	var heard: Vector2 = view * s.rail._bay.airliner.flights(39. - mix.JET_LAG)[0].nose
	var mid := root.get_visible_rect().get_center()
	check(
		heard.x > now.x and is_equal_approx(jet.global_position.x, lerpf(mid.x, heard.x, .55)),
		"Sound trails the passing aircraft"
	)
	for cue in ["chime_a", "chime_b", "thunder"]:
		mix.play(cue)
		mix._process(.05)
		check(jet.volume_db <= sky - 10., "Aircraft ducks under " + cue)
		mix._process(7.)
		check(is_equal_approx(jet.volume_db, sky), "Roar returns after " + cue)
	mix.aircraft(54., view, true)
	check(mix._jets[1].playing and jet.playing, "Two services overlap")
	# Positional voices are submitted on the next physics frame.
	await physics_frame
	await physics_frame
	mix.pause_scene(true)
	check(jet.stream_paused and mix._jets[1].stream_paused, "Pause holds both engines")
	mix.pause_scene(false)
	mix.aircraft(54., view, false)
	check(not jet.playing and not mix._jets[1].playing, "Immediate silence before a delayed result cue")
	mix.aircraft(54., view, true)
	mix.play("win")
	mix.aircraft(54., view, true)
	check(not jet.playing and not mix._jets[1].playing, "No service starts after a result")
	game.reset()


# The expressway, the video screen, the neon, the steam, the glare and
# the sheet lightning across the bay. All scenery, all on the stage clock.
func check_bay_life(s) -> void:
	var city = s.rail._bay
	var road = city.expressway
	var Road = road.get_script()
	check(
		road.get_parent() == city and road.get_index() == city._towers.get_index() + 1
		and road.get_index() == city.get_child_count() - 1 and city.get_index() < s.rail._steel.get_index(),
		"The expressway runs in front of the waterfront and behind the railway"
	)
	var west: float = Road.slide(10.5, Road.NEAR_SPEED) - Road.slide(10., Road.NEAR_SPEED)
	road.present(10., Vector2.ZERO)
	var east_from: float = road.far.position.x
	road.present(10.5, Vector2.ZERO)
	check(west < 0. and road.far.position.x > east_from, "Near traffic heads west, far traffic east")
	var seam := true
	for lane in [[Road.NEAR_SPEED, 3.1], [Road.FAR_SPEED, 7.9]]:
		var lap: float = Road.SPAN / lane[0]
		seam = seam and absf(Road.slide(lane[1], lane[0]) - Road.slide(lane[1] + lap, lane[0])) < .01
	var covered := true
	for i in 120:
		var shift: float = Road.slide(i * .37, Road.NEAR_SPEED)
		for drift in [-1., 1.]:
			var left: float = (-400. - Road.ORIGIN.x - drift * 8.) / Road.SIZE
			var right: float = (760. - Road.ORIGIN.x - drift * 8.) / Road.SIZE
			covered = covered and Road.LEFT + shift <= left and Road.LEFT + 2. * Road.SPAN + shift >= right
	check(seam and covered, "Traffic repeats seamlessly and fills the widest view")
	var lights := 0
	for lane in [road.near, road.far]:
		lights += lane._glows.size()
	check(lights > 150, "Two carriageways of traffic, %d lamps lit" % lights)
	var band := true
	for x in range(-400, 761, 20):
		var u: float = (x - Road.ORIGIN.x) / Road.SIZE
		var deck: float = Road.ORIGIN.y + Road.SIZE * Road.level(u)
		var top: float = Road.ORIGIN.y + Road.SIZE * (Road.level(u) - 15.)
		band = band and deck > 405. and deck < 445. and top > 395.
	check(band, "The deck and its gantry sit in the gap under the truss")
	road.present(10., Vector2.ZERO, .7)
	var flashed: bool = road.sheen.visible and road.gleam.visible and absf(road.sheen.modulate.a - .7) < .001
	road.present(10., Vector2.ZERO, 0.)
	check(
		flashed and not road.sheen.visible and not road.gleam.visible
		and road.gleam.get_index() == road.get_child_count() - 1
		and road.sheen.get_index() < road.far.get_index(),
		"Lightning flashes in the wet road under the traffic and along the near parapet"
	)
	var towers = city._towers
	var screen = towers.billboard
	var Screen = screen.get_script()
	var rect: Rect2 = Screen.RECT
	check(
		screen.get_parent() == towers and towers.warnings.all(func(w): return w.get_index() < screen.get_index())
		and rect.position.x > 437. and rect.end.x < 479. and rect.position.y > 243. and rect.end.y < 296.,
		"The video screen hangs on the face of the tower under the crane"
	)
	var shown := [0, 0, 0]
	var single := true
	var blended := 0
	for i in 400:
		var t: float = i * Screen.turn() * 3. / 400.
		screen.present(t, false)
		var lit: Array = screen.programmes.filter(func(p): return p.visible)
		if lit.size() == 1:
			single = single and lit[0].modulate.a == 1.
			shown[screen.programmes.find(lit[0])] += 1
		else:
			blended += 1
	check(
		shown.all(func(n): return n > 100) and single and blended > 0 and blended < 50,
		"The screen holds each programme and cross-fades between them"
	)
	screen.present(Screen.turn() - .2, true)
	var steady: bool = not screen.scan.visible and screen.fault.modulate.a == 1.
	screen.present(Screen.turn() - .2, false)
	check(steady and screen.scan.visible, "Reduced flashes drop the refresh line and the stutter")
	var dark := 0
	for i in 730:
		dark += int(screen.Neon.flicker(i * .01) < .5)
	check(dark > 20 and dark < 120, "One neon tube stutters, briefly")
	var roofs = towers.rooftops
	var Steam = roofs.Steam
	var rising := true
	var clear := true
	for j in roofs.PLUMES.size():
		var base: Vector2 = roofs.PLUMES[j][0]
		for i in 200:
			for k in roofs.PUFFS:
				var puff: Array = Steam.puff(i * .11, j, k)
				var at: Vector2 = puff[0]
				rising = rising and at.y <= base.y + .01 and at.x < base.x + 2.
				if puff[3] > .97:
					rising = rising and puff[2] < .01
				clear = clear and not rect.grow(2.).has_point(at)
	check(rising and clear, "Steam rises off the roof, leans downwind and clears the screen")
	roofs.present(1., .7)
	var glare: float = roofs.glare.modulate.a
	roofs.present(1., 0.)
	check(absf(glare - .7) < .001 and roofs.glare.modulate.a == 0., "Glass towers glare only in lightning")
	var Storm = s.Storm
	var apart := true
	var sheets := 0
	for n in 40:
		if not Storm.sheet_clear(n):
			continue
		if Storm.sheet_time(n) < 120.:
			sheets += 1
		for k in 20:
			apart = apart and absf(Storm.strike_time(k) - Storm.sheet_time(n)) > 3.
	check(apart and sheets >= 8, "Sheet lightning keeps clear of the strikes, %d in two minutes" % sheets)
	var storm = city.storm
	var peak := 0.
	var street := 0.
	for i in 30:
		var t: float = Storm.sheet_time(0) + i * .04
		storm.present(t, false)
		peak = maxf(peak, storm.sheet)
		street = maxf(street, storm.flash)
	storm.present(Storm.sheet_time(0) + .11, true)
	check(
		peak > .3 and peak <= 1. and street <= .6 and storm.sheet == 0.,
		"Sheets light the cloud, reach the street faintly and stay off with reduced flashes"
	)
	var aligned := true
	for n in 12:
		if not Storm.sheet_clear(n):
			continue
		var time: float = Storm.sheet_time(n) + .12
		city.present(time, Vector2(.42, -.5), false)
		s.street.sources(s.rail, s.gallery, s.pole, s.district, s.kitchen)
		var expected: Vector2 = Storm.sheet_origin(n) + storm.position
		var x: float = s.street.surface.get_shader_parameter("cell_x")
		aligned = aligned and storm.centre().is_equal_approx(expected) and absf(x - expected.x) < .01
	check(aligned, "Wet street follows the visible cloud through parallax, including before bolt one")
	city.present(Storm.FIRST, Vector2.ZERO, false)
	check(storm.centre() == Storm.origin(0), "Direct strikes still use the forked bolt position")
	city.present(Storm.sheet_time(0) + .12, Vector2.ZERO, true)
	s.street.sources(s.rail, s.gallery, s.pole, s.district, s.kitchen)
	check(s.street.surface.get_shader_parameter("flash") == 0., "No sheet on pavement when reduced")
