extends SceneTree
## Pixel checks in the compatibility renderer at 1600 × 900. The clock
## stays still during each comparison. Read the light that reaches the art,
## including secondary receivers, independently of material uniforms.
var stage
var checks := 0
var failed := 0


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func frame() -> Image:
	stage.present(Vector2.ZERO)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


# Warm spill registers in red, even when the blue moonlight is unchanged.
# Allow three steps of 8-bit conversion for filtering and rounding.
func loss(lit: Image, dark: Image, area: Rect2i) -> int:
	var pixels := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if lit.get_pixel(x, y).r - dark.get_pixel(x, y).r > .015:
				pixels += 1
	return pixels


func changes(a: Image, b: Image, area: Rect2i) -> int:
	var count := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var d := a.get_pixel(x, y) - b.get_pixel(x, y)
			if maxf(absf(d.r), maxf(absf(d.g), absf(d.b))) > .015:
				count += 1
	return count


# Hidden layers keep updating their lights while the camera sees only
# the receivers under test.
func isolate(parent: Node, keep: Array) -> void:
	for layer in parent.get_children():
		if layer is CanvasItem and layer not in keep:
			layer.hide()


func ferry() -> void:
	stage = load("res://missions/harbor/ferry.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	# Isolate the channel and paving from the foreground glow so hiding
	# the flame alone cannot pass the reflection checks.
	var bounce = stage.get_node("Bounce")
	isolate(stage, [stage.harbor.get_parent(), bounce])
	isolate(bounce, [bounce._wet])
	var lit := await frame()
	expect(lit.get_size() == Vector2i(1600, 900), "Native camera size")
	var pier := Rect2i(104, 574, 50, 48)
	var quay := Rect2i(95, 710, 62, 59)
	var boat := Rect2i(313, 541, 60, 34)
	expect(stage.tackle.strike(stage.tackle.get_node("PierLight").at) == "lamp", "Pier lamp")
	var dark := await frame()
	expect(loss(lit, dark, pier) > 140, "Pier light leaves the near channel")
	expect(loss(lit, dark, quay) > 80, "Pier light leaves the paving")
	expect(changes(lit, dark, boat) == 0, "The dhow keeps its own lantern")
	expect(stage.tackle.strike(stage.tackle.market_lamp.at) == "lamp", "Market lamp")
	var market := await frame()
	expect(loss(dark, market, Rect2i(975, 681, 84, 39)) > 80, "Market reflection dims")
	expect(changes(dark, market, pier) == 0, "Market has no effect on the channel")
	stage.start()
	var restored := await frame()
	expect(loss(restored, dark, pier) > 140, "Replay restores the gold on the water")
	expect(changes(lit, restored, pier) == 0, "Replay matches the first pier reflection")
	var vessel = stage.harbor.dhow
	expect(stage.harbor.strike(vessel.transform * vessel.LAMP) == "lamp", "Deck lantern")
	var unlit := await frame()
	expect(loss(restored, unlit, Rect2i(288, 514, 130, 59)) > 35, "Deck light leaves the water")
	# The edge of the boat's glow overlaps this patch of water. Check
	# the pier by measuring its contribution with the boat already dark.
	expect(stage.tackle.strike(stage.tackle.get_node("PierLight").at) == "lamp", "Cut pier last")
	var neither := await frame()
	expect(loss(unlit, neither, pier) > 140, "The pier stays lit after the deck lamp breaks")
	stage.free()


# Keep the actor and his mirrored strip, with no car sprites or fog that
# could hide a broken costume shader. Each shot removes only one lens.
func headlamps() -> void:
	stage = load("res://missions/harbor/ferry.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	var bounce = stage.get_node("Bounce")
	var company = stage.crowd.get_parent()
	isolate(stage, [company, bounce])
	isolate(company, [stage.crowd])
	isolate(bounce, [bounce._wet])
	var lit := await frame()
	for i in 2:
		var car = stage.car
		car.damage(car.transform.affine_inverse() * car.headlight_at(i), "lamp")
		var dark := await frame()
		expect(loss(lit, dark, Rect2i(188, 668, 63, 37)) > 320, "Deckhand loses a warm edge")
		expect(loss(lit, dark, Rect2i(188, 710, 63, 24)) > 280, "Boot reflection loses a lens")
		lit = dark
	stage.free()


# The rooftop courier checks his clasp once on the way out. The cut of
# the bag also defines its silhouette on the main, wet and shadow plates.
func dispatch_check() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	var runner = stage.runner
	var rig = runner.rig
	var bag = rig.dispatch
	for hz in [30,60,120]:
		stage.start()
		var held := 0
		var gap := 0.
		var speed := 0.
		var swing := 0.
		var visible := true
		var corner := Vector2(-25.,16.)
		for i in 3 * hz:
			var palm: Vector2 = rig.hand
			var strap: Vector2 = bag.case.x
			stage.advance(1. / hz)
			if stage.clock < .97:
				speed = maxf(speed, palm.distance_to(rig.hand) * hz)
			if rig._stance.hold == 1.:
				held += 1
				gap = maxf(gap, rig.hand.distance_to(bag.case * bag.STUD))
			swing = maxf(swing, absf(strap.angle_to(bag.case.x)) * hz)
			var edge: Vector2 = runner.transform * (bag.case * corner)
			visible = visible and stage.sight(edge) == "body"
		expect(held >= .12 * hz and gap < .01, "Glove checks the brass in place")
		expect(speed < 426. and swing < 4.8, "Smooth clasp release and running swing")
		expect(visible, "The leather is part of the moving costume")
		var shade: Vector4 = rig.material.get_shader_parameter("satchel")
		expect(shade == stage.get_node("Rain")._image.get_shader_parameter("satchel"),
				"The moving fold reaches the wet image")
		stage.start()
		var miss: Vector2 = runner.transform * (bag.case * Vector2(-33., 10.))
		expect(stage.sight(miss) == "", "Clear the space above the hem")
		var point: Vector2 = runner.transform * (bag.case * corner)
		expect(stage.shoot(point) == "body", "Strike the exposed gusset")
		var bottom := -INF
		for i in hz:
			stage.advance(1. / hz)
			for v in bag._edge:
				bottom = maxf(bottom, (bag.case * v).y)
		expect(bottom <= 0., "The dispatch case stays on the roof through a fall")
	stage.free()


func palm_catch() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	var rain = stage.get_node("Rain")
	var runner = stage.runner
	var rig = runner.rig
	for hz in [30, 60, 120]:
		stage.start()
		expect(not rain._braced and rain._palm.z < 0., "Replay clears roof contact")
		var step: float = 1. / hz
		var sighted := false
		for i in 4 * hz:
			stage.advance(step)
			if runner.action == "run" and rig._stance.nod < -.20:
				sighted = true
			if rain._braced:
				break
		expect(sighted, "Glance before lock at %d Hz" % hz)
		var splash: Vector3 = rain._palm
		var palm: Vector2 = runner.transform * rig.palm_at()
		expect(splash.z > 0. and Vector2(splash.x,splash.y).distance_to(palm) < 1.3,
			"Water displaced at the glove")
		expect(stage.sight(runner.transform * (rig._bone[1] * Vector2(7.,0.))) == "body",
			"Support hand shares the live silhouette")
		var arm: Vector4 = rig.sleeve_span(runner.transform)
		expect(arm == rig.material.get_shader_parameter("forearm") and
			arm == rain._image.get_shader_parameter("forearm"), "Sleeve shade mirrors on slate")
		stage.shoot(Vector2(1420.,703.))
		for i in roundi(hz * .17):
			stage.advance(step)
		expect(splash == rain._palm, "A second shot leaves the first ripple in flight")
		stage.shoot(stage.left.position)
		for i in roundi(hz * .28):
			stage.advance(step)
		expect(runner.action == "run" and rig.spring > .8 and not rain._braced,
			"Runner pushes off after lens loss")
	stage.free()


func crossing() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	# Catch the runner inside the western cone. Hide the shaft, the lens
	# flare and the wet paving to measure the actual figures and their ink.
	for step in 195:
		stage.advance(1. / 60.)
	var rain = stage.get_node("Rain")
	isolate(rain, [rain._mirror])
	var shadow = stage.cast.get_parent()
	isolate(stage, [stage.runner, stage.left, stage.right, rain, shadow])
	for lamp in stage.lamps:
		isolate(lamp, [lamp._guard])
		lamp.self_modulate.a = 0.
	shadow.hide()
	var lit := await frame()
	rain.hide()
	shadow.show()
	var beam_shadow := await frame()
	expect(stage.shoot(stage.left.position) == "lamp", "Strike west searchlight")
	var moon_shadow := await frame()
	shadow.hide()
	rain.show()
	var dark := await frame()
	var west := Rect2i(Vector2i(stage.left.operator_at) - Vector2i(17, 28), Vector2i(34, 52))
	var east := Rect2i(Vector2i(stage.right.operator_at) - Vector2i(17, 28), Vector2i(34, 52))
	var x := roundi(stage.runner.position.x)
	expect(loss(lit, dark, west) > 70, "West operator loses direct light")
	expect(changes(lit, dark, east) == 0, "East operator stays lit")
	expect(loss(lit, dark, Rect2i(x - 52, 527, 104, 144)) > 80, "Runner loses searchlight")
	expect(loss(lit, dark, Rect2i(x - 68, 693, 136, 31)) > 30, "Runner reflection reacts")
	var heel := Rect2i(x - 68, 695, 136, 26)
	expect(changes(beam_shadow, moon_shadow, heel) > 25, "Isolated shadow reacts")
	stage.start()
	for step in 195:
		stage.advance(1. / 60.)
	var restored := await frame()
	expect(loss(restored, dark, west) > 70, "West light comes back on restart")
	stage.free()


# Suppress moonlight to measure only the watchlight's projection. Keep
# the same pose and both boots when the lamp turns away.
func cast_on_slate() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	for step in 179:
		stage.advance(1. / 60.)
	var shadow = stage.cast.get_parent()
	isolate(stage, [stage.runner, shadow, stage.right])
	stage.right.modulate.a = 0.
	stage.runner.modulate.a = 0.
	var at: Vector2 = stage.runner.position
	var x := roundi(at.x)
	var y := roundi(at.y)
	var first: Vector2 = stage._throw
	expect(first.x < 0., "West lamp projects away from its hinge")
	shadow.material.set_shader_parameter("moon", 0.)
	var near := await frame()
	stage.left.aim = 158.
	stage._relight()
	shadow.material.set_shader_parameter("moon", 0.)
	var clear := await frame()
	expect(stage._secondary == 0., "Sweeping away releases the shadow on this frame")
	expect(changes(near, clear, Rect2i(x - 226, y + 8, 131, 23)) > 90, "Shadow reaches past the boots")
	expect(changes(near, clear, Rect2i(x - 280, y + 34, 410, 16)) == 0, "Clear of the cornice")
	stage.runner.position.x = stage.right.position.x + 75.
	stage.right.aim = 100.
	stage._relight()
	expect(stage._throw.x > absf(first.x), "A lower eastern ray casts farther to the right")
	shadow.material.set_shader_parameter("moon", 0.)
	var raked := await frame()
	expect(stage.shoot(stage.right.position) == "lamp", "Strike east lens")
	expect(stage._secondary == 0., "No watchlight projection after lens breaks")
	shadow.material.set_shader_parameter("moon", 0.)
	var out := await frame()
	x = roundi(stage.runner.position.x)
	expect(changes(raked, out, Rect2i(x + 155, y + 8, 195, 23)) > 90, "Raking shadow lost with lens")
	stage.free()


# The two ways of disabling a watchlight have different optical results.
# A released lamp keeps throwing light until it swings past each surface.
func released_lamp() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	for step in 191:
		stage.advance(1. / 60.)
	var west = stage.left
	var rain = stage.get_node("Rain")
	var lit := await frame()
	var watched: float = stage.exposure_fraction()
	var spread: float = stage._secondary
	var pool: float = rain._pools[0].w
	var roof := Rect2i(320, 484, 295, 251)
	expect(west.locked and watched > 0. and pool > .8, "Start in west beam")
	expect(stage.shoot(west.operator_at) == "operator", "Release west lamp")
	var impact := await frame()
	expect(not west.locked and west.off, "Unmanned light cannot report the runner")
	expect(changes(lit, impact, roof) == 0, "No blackout under a still-lit shaft")
	expect(stage._secondary == spread and rain._pools[0].w == pool, "Hold shadow and reflection")
	for step in 6:
		stage.advance(1. / 60.)
	await frame()
	var ray: float = stage.runner.rig.material.get_shader_parameter("incidence")
	expect(stage.exposure_fraction() < watched, "Exposure drops before the beam clears")
	expect(rain._pools[0].w == 0. and ray > .6, "Beam clears the roof before the shoulders")
	for step in 20:
		stage.advance(1. / 60.)
	await frame()
	expect(stage._secondary == 0. and west.emission().r > .1, "Short shaft stays on tower")
	for lamp in stage.lamps:
		for tilt in [-350., 0., 350.]:
			stage.start()
			lamp.aim = tilt
			lamp._refresh_art()
			var rod: Vector2 = lamp.position + lamp._handle() * .965 * lamp._guard.scale
			var rim: Vector2 = lamp.position + lamp._housing.transform * Vector2(0, -42)
			var glass: Vector2 = lamp.position + lamp._housing.transform * Vector2(0, -28)
			expect(stage.shoot(rod) == "metal" and not lamp.off, "Exposed moving lever")
			expect(stage.shoot(rim) == "metal" and not lamp.off, "The brass rim is solid")
			expect(stage.sight(glass) == "lens" and stage.shoot(glass) == "lamp", "Tilted glass")
			expect(lamp.floor_power() == 0., "Broken lens cuts the pool immediately")
	stage.free()


# Test actual impact paint, with the same two calls as the firearm.
func lamp_materials() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	for lamp in stage.lamps:
		stage.start()
		stage.reduced = true
		var spray = lamp.strikes
		var patch := Rect2i(Vector2i(lamp.position) - Vector2i(76, 80), Vector2i(152, 130))
		var rod: Vector2 = lamp.position + lamp._handle() * .965 * lamp._guard.scale
		var rim: Vector2 = lamp.position + lamp._housing.transform * Vector2(0, -41)
		var glass: Vector2 = lamp.position + lamp._housing.transform * Vector2(0, -31.99)
		var edge: Vector2 = lamp.position + lamp._housing.transform * Vector2(0, -32.01)
		expect(stage.sight(edge) == "" and stage.sight(glass) == "lens", "Exact glass border")
		for point in [rod, rim, glass]:
			stage.burst(point, stage.shoot(point))
			for step in 3:
				stage.advance(1. / 60.)
			var quiet := await frame()
			var still := await frame()
			expect(changes(quiet, still, patch) == 0, "Held impacts do not advance")
			stage.reduced = false
			var hot := await frame()
			expect(changes(quiet, hot, patch) > 30, "Reduce flashes suppresses impact flare")
			stage.reduced = true
			spray.hide()
			var bare := await frame()
			expect(changes(quiet, bare, patch) > 30, "Reduced mode retains flying fragments")
			spray.show()
		expect(stage.fx._hits.is_empty(), "No foreground duplicate")
		expect(spray.marks.size() == 3 and spray.marks[0].age > .14, "Follow-up preserves first arc")
		expect(spray.marks[0].part == spray.LEVER and spray.marks[1].part == spray.RIM
			and spray.marks[2].part == spray.GLASS, "Distinct spray materials")
		stage.start()
		expect(spray.marks.is_empty(), "Replay clears shrapnel and scars")
		expect(stage.shoot(lamp.operator_at) == "operator", "Exposed sentry still takes priority")
	stage.free()


# The operator, coping and coil all stay on one tower. Track fracture,
# a follow-up chip, first bounce and the final pose on each mirrored ledge.
func cooling_lens() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	for lamp in stage.lamps:
		var spray = lamp.strikes
		for tilt in [-336.,0.,336.]:
			stage.start()
			lamp.aim = tilt
			lamp._refresh_art()
			var delta := Vector2(0., signf(tilt) * 31.4)
			var at: Vector2 = lamp.position + lamp._housing.transform * delta
			var impact: String = stage.shoot(at)
			expect(impact == "lamp", "Offset Fresnel contact")
			stage.burst(at, impact)
			var hit = spray.marks[0]
			expect(hit.facets.size() > 11, "The broadest sections split before leaving the rim")
			var bounded := true
			var rests := true
			var edge := true
			for chip in hit.facets:
				var first: Transform2D = lamp._housing.transform.affine_inverse() * chip.pose(0.)
				var last: Transform2D = chip.pose(spray.LIFE)
				var low := -INF
				for vertex in chip.shape:
					bounded = bounded and (first * vertex).length() <= 32.
					low = maxf(low, (last * vertex).y)
				rests = rests and absf(low - (spray.LEDGE + .7)) < .01
				rests = rests and last.is_equal_approx(chip.pose(3.))
				var final_x: float = last.origin.x * -lamp.side
				edge = edge and final_x >= -120.01 and final_x <= 23.01
			expect(bounded and edge, "Lens sectors originate on glass and land between stones")
			expect(rests, "Glass settles on the coping and stays there")
			spray.advance(.18)
			var warmth: float = lamp.post_light.get_shader_parameter("coil")
			expect(warmth > 0. and warmth < 1. and lamp.floor_power() == 0.,
				"Only the metal retains heat after the light goes out")
			var chip_pose: Transform2D = hit.facets[0].pose(hit.age)
			var nick: Vector2 = lamp.position + lamp._housing.transform * Vector2(0,-42)
			stage.burst(nick, stage.shoot(nick))
			expect(spray.marks.size() == 2 and hit.facets[0].pose(hit.age) == chip_pose,
				"New nick leaves the glass mid-flight")
			spray.advance(1.3)
			expect(lamp.post_light.get_shader_parameter("coil") == 0., "The wire cools")
		stage.start()
		var point: Vector2 = lamp.position
		stage.burst(point, stage.shoot(point))
		var rect := Rect2i(Vector2i(point) - Vector2i(22, 19), Vector2i(44, 40))
		var hot := await frame()
		spray.advance(1.3)
		var cold := await frame()
		expect(loss(hot, cold, rect) > 240, "Cooling visible on this lens")
		spray.hide()
		var empty := await frame()
		var ledge := Rect2i(int(point.x) - 130, int(point.y) + 33, 260, 12)
		expect(changes(cold, empty, ledge) > 40, "Settled glass is still visible")
		spray.show()
		stage.start()
		stage.burst(point, stage.shoot(point))
		stage.start()
		expect(spray.marks.is_empty() and lamp.post_light.get_shader_parameter("coil") == 0.,
			"Replay resets the lens during the hot phase")
	stage.free()


# The watchman's hand leaves the lens, clears the turban, then closes
# around the same lever. Check both mirrors through the actual shot path.
func sentry_signal() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	for lamp in stage.lamps:
		for hz in [30,60,120]:
			stage.start()
			var guard = lamp._guard
			var dt: float = 1. / hz
			var step_count: int = roundi(hz * 1.2)
			expect(stage.shoot(lamp.position) == "lamp", "Break lens before signal")
			for step in step_count:
				stage.advance(dt)
			var fold: Vector4 = lamp.post_light.get_shader_parameter("fold")
			expect(Vector2(fold.z,fold.w).is_equal_approx(guard._elbow * guard.scale),
				"The sleeve shadow follows the raised elbow on either tower")
			var hem: Vector2 = guard._hem
			var palm: Vector2 = guard._hand
			var finger: Vector2 = palm + Vector2(1,-10).rotated(guard._wrist)
			var aim: Vector2 = lamp.position + finger * guard.scale
			expect(finger.y < -60 and stage.sight(aim) == "operator", "Pick high signal fingers")
			var age: float = lamp._break_age
			expect(stage.shoot(lamp.position) == "metal", "Second impact meets broken housing")
			expect(guard._hand == palm and lamp._break_age == age, "Do not rewind the wave")
			expect(guard._hem == hem, "Repeated impacts preserve the wind in the mantle")
			var fastest := 0.
			for step in 2*hz:
				stage.advance(dt)
				fastest = maxf(fastest, palm.distance_to(guard._hand)*hz)
				palm = guard._hand
			expect(guard._hem.distance_to(hem) > 1., "The heavy fold settles after the signal")
			expect(fastest < 390., "Smooth wrist through signal and return at %s Hz" % hz)
			expect(stage.sight(aim) == "", "No signal-shaped target in the sky")
			expect(palm.is_equal_approx(lamp._handle()), "Settle at the broken instrument")
			expect(lamp.floor_power() == 0. and not lamp.locked, "No relight when checking lever")
			stage.start()
			expect(lamp._break_age == 0. and guard._open == 0., "Replay cancels signal")
			stage.shoot(lamp.position)
			for step in step_count:
				stage.advance(dt)
			expect(stage.shoot(aim) == "operator", "Interrupt signal by hitting a fingertip")
			for step in hz:
				stage.advance(dt)
			expect(lamp.fallen and stage.sight(aim) == "", "Fallen watchman stays down")
	stage.free()


# A lamp crash can replace the west jar as the first distraction. Keep
# the contact, its reflection and the reporting guard on simulation time.
func awning_lantern() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	var lamp = stage.fanous
	var glass: Vector2 = lamp.pose.origin
	var rope := Vector2(258,382)
	var rim := Vector2(244,473)
	stage.runner.position = glass + Vector2(0,110)
	expect(stage.shoot(glass) == "body" and not lamp.broken, "Courier shields the lantern")
	stage.start()
	stage.present(Vector2.ZERO)
	var floor: float = stage.get_node("Rain").paving.get_shader_parameter("lantern").z
	var face := Vector2(178,542)
	var spill: float = stage.light_map.sample(face).r
	expect(stage.shoot(glass) == "glass", "Glass breaks apart from frame")
	stage.present(Vector2.ZERO)
	var dark: float = stage.get_node("Rain").paving.get_shader_parameter("lantern").z
	expect(floor > .7 and dark == 0., "Wet echo goes dark on impact")
	expect(spill > stage.light_map.sample(face).r + .1, "Remove spill on the courier")
	expect(not lamp.cut and stage.left.diverted == 0., "Glass alone does not drop the lamp")
	stage.start()
	expect(stage.shoot(rim) == "metal", "Strike the brass lip")
	for step in 40:
		stage.advance(1./60.)
	var swing: Transform2D = lamp.pose
	stage.present(Vector2.ZERO)
	stage.present(Vector2.ZERO)
	expect(lamp.pose == swing and swing.origin.x > 290., "Hold the swinging lamp")
	expect(stage.shoot(glass) == "air", "No pane remains at the old position")
	expect(stage.shoot(swing.origin) == "glass", "Hit a tilted moving pane")
	for hz in [30,60,120]:
		stage.start()
		expect(not lamp.cut and not lamp.broken and lamp.pose.origin == glass, "Relight on replay")
		var dt: float = 1./hz
		for step in roundi(hz*2.5):
			stage.advance(dt)
		expect(stage.shoot(rope) == "rope", "Cut the hanging line")
		for step in roundi(hz*.4):
			stage.advance(dt)
		expect(lamp.cut and not lamp.landed and stage.left.diverted == 0., "Silent in flight")
		for step in roundi(hz*.4):
			stage.advance(dt)
		expect(lamp.landed and lamp.broken and stage.left.diverted > 3., "West hears the crash")
		expect(stage.right.diverted == 0., "No alert at the distant tower")
		for step in roundi(hz*2.85):
			stage.advance(dt)
		expect(stage.left.diverted < 1., "No retrigger on bounce")
		expect(is_equal_approx(lamp.pose.origin.y+lamp._low_edge(), lamp.DECK), "Rest on slate")
		expect(stage.shoot(Vector2(826,642)) == "pot", "Distract east after dropping the light")
		for step in 4*hz:
			stage.advance(dt)
		expect(stage._safe and not stage.left.off and not stage.right.off, "Both towers survive")
	stage.free()


# A diversion turns a working light. A broken lens calls for help.
# Follow the hand all the way back, including when another noise occurs.
func sentry_turn() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	for x in [225., 826., 1348.]:
		var lamp = stage.left if x < 500. else stage.right
		var guard = lamp._guard
		for hz in [30, 120]:
			stage.start()
			var dt: float = 1. / hz
			var source := Vector2(x, 681.)
			stage._divert(source)
			var previous: Vector2 = guard._hand
			var fastest := 0.
			var short_arm := INF
			var steering := true
			var tip: Vector2
			for n in range(1, roundi(hz * 2.5) + 1):
				stage.advance(dt)
				var hold := Geometry2D.get_closest_point_to_segment(
					guard._grip, Vector2(-22.,5.), lamp._handle())
				steering = steering and hold.distance_to(guard._grip) < .01
				fastest = maxf(fastest, previous.distance_to(guard._hand) * hz)
				short_arm = minf(short_arm, guard._shoulder.distance_to(guard._elbow))
				short_arm = minf(short_arm, guard._hand.distance_to(guard._elbow))
				previous = guard._hand
				if n == hz:
					tip = lamp.position + guard.scale * (
						guard._hand + Vector2(2,-14).rotated(guard._wrist))
					expect(stage.sight(tip) == "operator", "Exposed pointing index is hittable")
					expect((tip.x - lamp.operator_at.x) * (x - lamp.operator_at.x) > 0.,
						"Point toward the source from either post")
					expect(lamp._search > .9 and absf(lamp.position.x+lamp.aim-x) < 13.,
						"The live beam has settled on the actual noise")
					var age: float = lamp._call_age
					stage._divert(source)
					expect(lamp._call_age == age, "Do not rewind the arm on a second crash")
			expect(steering and guard._hand.is_equal_approx(lamp._handle()), "Hold and regrip")
			expect(fastest < 500. and short_arm > 15., "Keep arm volume and a smooth wrist")
			expect(stage.sight(tip) != "operator", "Clear the pointing fingertip after returning")
	stage.start()
	var west = stage.left
	stage._divert(Vector2(225., 681.))
	for n in 60:
		stage.advance(1./60.)
	var lit := await frame()
	var edge: float = west.reach(Vector2(327.,681.))
	west._search = 0.
	west._refresh_art()
	var dim := await frame()
	expect(loss(lit, dim, Rect2i(250,395,203,210)) > 500, "Hot inner shaft over the crash")
	expect(loss(lit, dim, Rect2i(140,673,174,50)) > 40, "Light reaches the wet slate")
	expect(west.reach(Vector2(327.,681.)) == edge, "Opening the shutter keeps detection fixed")
	var hand: Vector2 = west._guard._hand
	expect(stage.shoot(west.position) == "lamp" and west._guard._hand == hand,
		"No wrist snap on interruption")
	stage.start()
	expect(west._search == 0. and west._guard._indicate == 0., "Clear the search on retry")
	stage.free()


func marlowe() -> void:
	stage = load("res://missions/new_york/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	stage.offset = .4
	# Draw the three passing characters and their wet images separately
	# from the taxi and hotel so the background cannot dominate the test.
	isolate(stage, [stage.street])
	isolate(stage.street, [stage.sidewalk])
	var lit := await frame()
	var bank = stage.service
	expect(stage._trigger(bank.transform * bank.box_at(1)) == "fuse", "Trip hotel power")
	var dark := await frame()
	var porter := Rect2i(720, 630, 98, 133)
	var flags := Rect2i(720, 798, 108, 84)
	expect(loss(lit, dark, porter) > 80, "Porter loses lobby light")
	expect(loss(lit, dark, flags) > 15, "Porter reflection loses lobby light")
	var cab = stage.street._cab
	var hem := Rect2i(447, 681, 137, 93)
	var hem_mirror := Rect2i(447, 798, 137, 63)
	for lens in cab.LENSES:
		expect(stage._trigger(cab.transform * lens) == "headlight", "Taxi lens hit")
		var dim := await frame()
		expect(loss(dark, dim, hem) > 10, "Each headlight reaches the nearby coat")
		expect(loss(dark, dim, hem_mirror) > 20, "Cab light also reaches the mirrored hem")
		expect(changes(dark, dim, porter) == 0, "Headlight stays off the distant porter")
		dark = dim
	# On the same unpowered block the pedestrian reaches the pharmacy
	# after the train has cleared. The pharmacy has an independent supply.
	stage.offset = 33.
	var pharmacy := await frame()
	var sign_at: Vector2 = stage.neighbour.position + Vector2(42, 241)
	expect(stage._trigger(sign_at) == "neon", "Break the pharmacy sign")
	var cut := await frame()
	expect(loss(pharmacy, cut, Rect2i(1410, 624, 152, 148)) > 100, "Coat loses neon")
	expect(changes(pharmacy, cut, porter) == 0, "Neon cut stays local")
	stage.start()
	stage.offset = .4
	var restored := await frame()
	expect(loss(restored, dark, porter) > 80, "Replay restores the porter's light")
	expect(changes(lit, restored, flags) == 0, "Replay matches the first porter reflection")
	stage.free()


# Freeze the runner and isolate the wet roof. Breaking the lens must
# extinguish the light beyond its sprite. Clay stays in the reflection.
func roof() -> void:
	seed(97)
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	for step in 78:
		stage.advance(1. / 60.)
	var rain = stage.get_node("Rain")
	isolate(stage, [rain, stage.runner, stage.left])
	stage.runner.modulate.a = 0.
	stage.left.modulate.a = 0.
	isolate(rain, [rain._stone])
	var lit := await frame()
	var spot := Rect2i(roundi(stage.left.position.x + stage.left.aim) - 119, 674, 238, 48)
	var echo := Rect2i(770, 681, 115, 28)
	expect(rain._heel.z > .9, "Heel hits slate")
	var held := await frame()
	expect(changes(lit, held, spot) == 0, "Repeated presentation freezes the light")
	expect(stage.shoot(stage.left.position) == "lamp", "West lens")
	var dark := await frame()
	expect(loss(lit, dark, spot) > 700, "Light on slate follows west lens")
	expect(stage.shoot(stage.pots[1].position - Vector2(0, 38)) == "pot", "Lidded jar")
	var broken := await frame()
	expect(changes(dark, broken, echo) > 70, "Jar reflection changes shape")
	rain._glaze[1].hide()
	var gone := await frame()
	expect(changes(broken, gone, echo) > 20, "Remaining shards are reflected")
	rain._glaze[1].show()
	stage.start()
	stage.present(Vector2.ZERO)
	expect(rain._heel.z < -90. and rain._toe.z < -90., "Replay clears boot prints")
	expect(not rain._glaze[1].broken, "Replay restores the whole jar")
	stage.free()


# A glancing shot buys a second distraction without shattering the whole urn.
# The new target is also a second piece of illuminated, mirrored metal.
func brass_cover() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	var lid = stage.cover
	var jar = stage.pots[1]
	var rain = stage.get_node("Rain")
	var crown := Vector2(831, 579)
	var belly := Vector2(826, 642)
	var pose: Transform2D = lid.transform
	stage.runner.position = crown + Vector2(0., 110.)
	expect(stage.shoot(crown) == "body" and not lid.loose, "Courier in front shields the lid")
	stage.start()
	expect(stage.shoot(crown) == "metal" and not jar.broken, "Lift only the brass")
	expect(stage.right.diverted > 0. and stage.left.diverted == 0., "One listener at the urn")
	for i in 12:
		stage.advance(1. / 60.)
	var flying: Transform2D = lid.transform
	var moving := await frame()
	expect(stage.shoot(crown) == "air" and not jar.broken, "No phantom lid over the mouth")
	var held := await frame()
	var clip := Rect2i(Vector2i(lid.position) - Vector2i(30, 30), Vector2i(60, 60))
	expect(lid.transform == flying and changes(moving, held, clip) == 0, "Hold the airborne cover")
	var rim: Vector2 = flying * Vector2(12., -2.)
	expect(stage.shoot(rim) == "metal" and lid.transform == flying, "Tilted moving rim takes a shot in place")
	stage.start()
	expect(lid.transform == pose and not lid.loose, "Restart seats the cover")
	expect(stage.shoot(crown) == "metal", "Strike east edge to skip west")
	for i in 86:
		stage.advance(1. / 60.)
	var rested: Vector2 = lid.position
	expect(rested.x < 660. and is_equal_approx(rested.y, lid.deck), "Lands by the other light")
	expect(rain._skip.z > .6 and rain._skip.x > rested.x, "Splash on first contact before sliding")
	var still := await frame()
	lid._echo.hide()
	var dry := await frame()
	var strip := Rect2i(Vector2i(rested) - Vector2i(28, 0), Vector2i(56, 8))
	expect(changes(still, dry, strip) > 10, "The wet echo follows the cover")
	lid._echo.show()
	expect(stage.shoot(rested - Vector2(0., 8.)) == "metal" and stage.left.diverted > 0.,
		"A second shot draws the listener at the new position")
	stage.advance(.06)
	var arc: Vector2 = lid.position
	expect(stage.shoot(belly) == "pot" and jar.broken, "The exposed jar still breaks")
	stage.advance(.06)
	expect(lid.position.distance_to(arc) < 17., "Shattering the jar never restarts the loose cover")
	stage.start()
	expect(rain._skip.z < 0. and not jar.broken, "Reset clears splash and restores clay")
	expect(stage.shoot(belly) == "pot" and lid.loose, "Body strike also releases the lid")
	stage.advance(.25)
	expect(lid.position.y < pose.origin.y, "Cover is airborne after a full break")
	# The rim can substitute for the second broken jar on the ghost route.
	stage.start()
	for tick in 510:
		if tick == 155:
			expect(stage.shoot(Vector2(225, 634)) == "pot", "Break the western jar")
		elif tick == 347:
			expect(stage.shoot(crown) == "metal", "Release the cover at the second lock")
		stage.advance(1. / 60.)
	expect(stage._safe and not stage._caught and not jar.broken, "Reach cover without breaking the urn")
	expect(not stage.left.off and not stage.right.off, "The brass route spares both watchmen")
	stage.free()


func train() -> void:
	seed(97)
	stage = load("res://missions/new_york/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	var road = stage.street
	var cab = road._cab
	isolate(stage, [road])
	isolate(road, [cab, road._plume])
	stage.offset = 14.83
	stage.present(Vector2.ZERO)
	var bank = stage.service
	expect(stage._trigger(bank.transform * bank.box_at(1)) == "fuse", "Blackout")
	road._vent = 14.25
	var lit := await frame()
	var head = road._train[0]
	expect(road.strike(head.transform * head.HEAD) == "headlight", "Break train headlamp")
	var dim := await frame()
	expect(loss(lit, dim, Rect2i(919, 670, 116, 156)) > 120, "Steam loses amber shaft")
	expect(loss(lit, dim, Rect2i(945, 850, 116, 50)) > 12, "Reflected steam loses shaft")
	stage.offset = 15.72
	var dark := await frame()
	head.reset()
	var glint := await frame()
	expect(loss(glint, dark, Rect2i(191, 729, 197, 59)) > 60, "Train headlamp on taxi")
	expect(loss(glint, dark, Rect2i(191, 829, 197, 60)) > 40, "Taxi reflects train on road")
	stage.offset = 19.22
	lit = await frame()
	var tail = road._train[-1]
	expect(road.strike(tail.transform * tail.TAIL) == "headlight", "Break tail marker")
	dim = await frame()
	expect(loss(lit, dim, Rect2i(191, 729, 197, 59)) > 40, "Red marker on taxi")
	expect(loss(lit, dim, Rect2i(191, 829, 197, 60)) > 20, "Red marker reflected under taxi")
	stage.offset = .4
	var base := await frame()
	road._street._time = .18
	expect(road.strike(Vector2(381, 843)) == "stone", "Hit wet asphalt")
	var impact := await frame()
	expect(changes(base, impact, Rect2i(348, 819, 77, 50)) > 50, "Ring through reflected car")
	expect(changes(base, impact, Rect2i(181, 715, 251, 100)) == 0, "Car above ring unchanged")
	expect(road.strike(cab.transform * Vector2(184, -12)) == "wheel", "Puncture front tyre")
	stage.offset = .81
	var ripple := await frame()
	expect(changes(impact, ripple, Rect2i(303, 813, 106, 14)) > 123, "Pressure wave under tyre")
	var still := await frame()
	expect(changes(ripple, still, Rect2i(170, 710, 298, 188)) == 0, "Hold settles taxi")
	stage.start()
	stage.offset = .4
	await frame()
	expect(road._street.impact.z < 0. and not cab.is_flat(1), "No impact on replay")
	stage.free()


# Only the attached panels share a seam. A travelling tear stays on its
# own clock even if a second panel is released during the fall.
func merchant_silk() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	var fringe = stage.valance
	var silk = fringe.strips[5]
	var adjacent = fringe.strips[4]
	var original: Vector2 = silk.center[3]
	stage.runner.position = original + Vector2(0., 110.)
	expect(stage.shoot(original) == "body" and silk.cut < 0., "Courier shields the silk")
	for hz in [30, 60, 120]:
		stage.start()
		expect(silk.cut < 0. and silk.center[3] == original, "Rehang silk on retry")
		for i in hz / 2:
			stage.advance(1. / hz)
		stage.present(Vector2.ZERO)
		var seam: Vector2 = silk.center[0]
		var tip: Vector2 = silk.center[7]
		var mark: Vector2 = silk.center[3]
		expect(mark != original and seam.x == 112., "Gust bends the hem below the rail")
		expect(stage.shoot(mark) == "rope" and adjacent.cut < 0., "Only the struck panel drops")
		var origin: float = silk.cut
		for i in hz / 2:
			stage.advance(1. / hz)
		stage.present(Vector2.ZERO)
		var air: Vector2 = silk.center[3]
		expect(air.y > tip.y and fringe.resolve_shot(mark) == "", "Open space below broken tie")
		stage.present(Vector2.ONE)
		expect(silk.center[3] == air, "Pause holds silk through camera drift")
		expect(stage.shoot(air) == "rope" and silk.cut == origin, "Refire preserves flight")
		expect(stage.shoot(adjacent.center[3]) == "rope", "Neighbour remains shootable")
		for i in hz * 2:
			stage.advance(1. / hz)
		stage.present(Vector2.ZERO)
		expect(absf(silk.center[7].y - fringe.DECK) < 2., "Gather on the slate")
		var landed: Vector2 = silk.center[7]
		stage.advance(1. / hz)
		stage.present(Vector2.ZERO)
		expect(silk.center[7] == landed, "Wet cloth stays put")
	stage.start()
	var hem := Rect2i(127, 368, 33, 40)
	isolate(stage, [fringe])
	var lit := await frame()
	stage.fanous.resolve_shot(stage.fanous.pose.origin)
	var dark := await frame()
	expect(loss(lit, dark, hem) > 140, "Lamp loss reaches the merchant's thread")
	stage.free()


# One tower goes dark. Its counterpart keeps steering while raising
# the spyglass. The uncovered objective can be struck independently.
func sentry_spyglass() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	for lamp in stage.lamps:
		var opposite = stage.left if lamp == stage.right else stage.right
		var guard = lamp._guard
		for hz in [30,60,120]:
			stage.start()
			var dt: float = 1. / hz
			var palm: Vector2 = guard._hand
			var fastest := 0.
			stage.shoot(opposite.position)
			for i in roundi(hz * 1.4):
				stage.advance(dt)
				fastest = maxf(fastest, guard._hand.distance_to(palm)*hz)
				palm = guard._hand
			var eye: Vector2 = guard._head * Vector2(9,2)
			expect(eye.distance_to(guard._tube * Vector2(-13,0)) < .01,
				"Eyepiece meets the mirrored profile")
			expect(guard._extension == 1. and lamp.floor_power() > 0. and not lamp.locked,
				"Surviving keeper keeps the floor sweep")
			var glove: Vector2 = lamp.position + palm * guard.scale
			expect(stage.sight(glove) == "operator", "Visible glove shields the brass")
			for i in 2*hz:
				stage.advance(dt)
				fastest = maxf(fastest, guard._hand.distance_to(palm)*hz)
				palm = guard._hand
			expect(fastest < 330., "Smooth glass draw and stow at %s Hz (%s)" % [hz, fastest])
			expect(palm.is_equal_approx(lamp._handle()), "Reclaim the lever")
			stage.start()
			stage.shoot(opposite.operator_at)
			for i in roundi(hz * 1.4): stage.advance(dt)
			var tip: Vector2 = lamp.position + (guard._tube * Vector2(26.,0.)) * guard.scale
			expect(stage.shoot(tip) == "metal", "Strike the glass independently")
			expect(not lamp.off and guard._drop_age == 0., "Keeper releases the glass")
			for i in roundi(.3*hz): stage.advance(dt)
			expect(guard._drop_age > .29 and guard._tube.origin.x < guard._release_pose.origin.x,
				"Loose spyglass spins behind the parapet")
			stage.start()
			expect(guard._drop_age == INF and guard._extension == 0., "Reset the glass")
			lamp.distract(lamp.position)
			stage.shoot(opposite.position)
			expect(lamp._witness == INF, "No interrupted pointing signal")
	stage.free()


func run() -> void:
	seed(97)
	await ferry()
	await headlamps()
	dispatch_check()
	palm_catch()
	await crossing()
	await merchant_silk()
	await cast_on_slate()
	await released_lamp()
	await lamp_materials()
	await cooling_lens()
	sentry_signal()
	sentry_spyglass()
	await sentry_turn()
	awning_lantern()
	await marlowe()
	await roof()
	await brass_cover()
	await train()
	print("Wet lighting checks: ", checks, " failed: ", failed)
	quit(int(failed > 0))
