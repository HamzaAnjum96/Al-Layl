extends SceneTree
## A one-frame identity buffer tests 1,000 addresses on the GPU at once.
## Run after import with --resolution 1600x900 --script tests/skyline.gd.
const Skyline := preload("res://missions/new_york/skyline.gd")
var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		if failed < 6:
			push_error(label)


func capture() -> Image:
	for i in 3:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func check_bridge(skyline: Skyline) -> void:
	# Freeze the tug, rain and traffic. A cable light and a deck light
	# should each lose their own streak without changing the river clock.
	skyline.present(13.24, Vector2.ZERO, 0.)
	var water := Rect2i(0, 648, 413, 105)
	var lit := (await capture()).get_region(water)
	for loc in [Vector2(226, 568), Vector2(228, 599)]:
		var lamp: Vector2 = skyline._bridge.bulbs.reduce(
			func(a, b): return a if a.distance_to(loc) < b.distance_to(loc) else b
		)
		check(skyline.strike(lamp) == "window", "Bridge lamp breaks once")
		check(skyline.strike(lamp) == "metal", "Broken lamp leaves its fitting")
		var dark := (await capture()).get_region(water)
		var changed := 0
		for y in water.size.y:
			for x in water.size.x:
				if lit.get_pixel(x, y).r8 > dark.get_pixel(x, y).r8:
					changed += 1
		check(changed > 80, "Bridge lamp reflected below %s" % lamp)
		skyline.reset()
		var repaired := (await capture()).get_region(water)
		check(repaired.get_data() == lit.get_data(), "Repair restores bridge reflection")


func _run() -> void:
	if DisplayServer.get_name() == "headless" or root.size != Vector2i(1600, 900):
		push_error("Use a rendered viewport at 1600x900 for the skyline address test.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var skyline := Skyline.new()
	root.add_child(skyline)
	await check_bridge(skyline)
	# Test a drifted camera instead of the default editing pose.
	skyline.present(4.63, Vector2(.312, -.658), 0.)
	var live := await capture()
	# The Marlowe occupies the right bank. Keep the unobstructed western view.
	var districts := live.get_region(Rect2i(0, 0, 548, 754))
	check(districts.save_png("res://build/skyline.png") == OK, "Write the city reference")
	var count := 0
	for blocks in Skyline.BLOCKS:
		for spec in blocks:
			count += spec[4] * spec[5]
	check(count == 5000, "Window count changed")
	skyline.debug_addresses(true)
	var ids := await capture()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99133
	var seen: Dictionary = {}
	var n := 0
	var attempts := 0
	while n < 1000 and attempts < 3000:
		attempts += 1
		var x := rng.randi_range(0, 524)
		var pixel := Vector2i(x, rng.randi_range(427, 645))
		var point := Vector2(pixel) + Vector2(.5, .5)
		var expected := skyline.address(point)
		if expected == Vector3i.ZERO:
			continue
		var v := ids.get_pixelv(pixel)
		var actual := Vector3i(v.r8, v.g8, v.b8)
		check(actual == expected, "Window at %s expected %s, got %s" % [point, expected, actual])
		seen[expected.x] = true
		n += 1
	check(n == 1000 and seen.size() >= 30, "Expected coverage across the skyline")
	skyline.debug_addresses(false)
	# A bullet breaks glass. Only a direct hit on a real lamp leaves
	# the lamp and the corresponding water reflection dark.
	var lum := -1.
	var brightest := Vector2i.ZERO
	for x in range(362, 399):
		for y in range(480, 530):
			var level := live.get_pixel(x, y).get_luminance()
			if level > lum:
				lum = level
				brightest = Vector2i(x, y)
	var sample := Vector2(brightest) + Vector2(.5, .5)
	check(skyline.strike(sample) == "glass", "Crack the lit pane")
	check(skyline.strike(sample) == "glass", "Glass still takes a second hit")
	var broken := await capture()
	_check_glass(live, broken, brightest)
	var lamp: Vector2 = skyline._bridge.bulbs[6] + skyline._bridge.position
	check(
		skyline.strike(lamp) == "window" and skyline.strike(lamp) == "metal",
		"Trip a single quay lamp"
	)
	var without_lamp := await capture()
	var shore := Vector2i(lamp)
	check(
		without_lamp.get_pixelv(shore).get_luminance() < broken.get_pixelv(shore).get_luminance(),
		"Quay lamp goes out"
	)
	var river := Rect2i(shore.x - 8, 660, 16, 41)
	check(
		without_lamp.get_region(river).get_data() != broken.get_region(river).get_data(),
		"Quay reflection follows the source"
	)
	skyline.reset()
	check((await capture()).get_data() == live.get_data(), "Reset restores the captured frame")
	await check_edge(skyline, -1)
	await check_edge(skyline, 1)
	await check_traffic(skyline)
	check_tug(skyline)
	await check_residents(skyline)
	print(
		(
			"Skyline · %d windows · %d addresses · %d buildings · %d errors"
			% [count, n, seen.size(), failed]
		)
	)
	skyline.queue_free()
	await process_frame
	quit(int(failed > 0))


## Move each extra strip into the 16:9 fixture at 1×. Compare address
## colours to picks at pixel centres, including a full drift in each axis.
func check_edge(skyline: Skyline, side: int) -> void:
	skyline.position.x = -side * 272.
	skyline.present(4.63, Vector2(side, -side), 0.)
	var wide := await capture()
	var shift := 0 if side < 0 else 1392
	var region := Rect2i(shift + 14, 456, 165, 55)
	var brightest := -1.
	var pixel := Vector2i.ZERO
	for x in range(region.position.x, region.end.x):
		for y in range(region.position.y, region.end.y):
			var p := Vector2i(x, y)
			var lum := wide.get_pixelv(p).get_luminance()
			if (
				lum > brightest
				and skyline.address(Vector2(p) + Vector2(.5, .5) - skyline.position).x >= 128
			):
				brightest = lum
				pixel = p
	var point := Vector2(pixel) + Vector2(.5, .5) - skyline.position
	check(brightest > .25 and skyline.strike(point) == "glass", "Crack an extended skyline window")
	check(skyline.strike(point) == "glass", "A repeated hit still strikes glass")
	var hit := await capture()
	_check_glass(wide, hit, pixel)
	var lamp_id := 18 if side < 0 else skyline._bridge.bulbs.size() - 1
	var bulb: Vector2 = skyline._bridge.bulbs[lamp_id] + skyline._bridge.position
	var center := Vector2i(bulb + skyline.position)
	var shine := Rect2i(center.x - 6, 664 if side < 0 else 741, 12, 14)
	check(skyline.strike(bulb) == "window", "Extinguish lamp on side %d" % side)
	var unlit := await capture()
	check(
		unlit.get_pixelv(center).get_luminance() < hit.get_pixelv(center).get_luminance(),
		"Lamp dims"
	)
	check(hit.get_region(shine).get_data() != unlit.get_region(shine).get_data(), "Reflection dims")
	skyline.debug_addresses(true)
	var ids := await capture()
	var n := 0
	for x in range(shift + 1, shift + 207, 9):
		for y in range(412, 644, 11):
			var at := Vector2(x + .5, y + .5) - skyline.position
			var expected := skyline.address(at)
			if expected == Vector3i.ZERO:
				continue
			var c := ids.get_pixel(x, y)
			check(
				Vector3i(c.r8, c.g8, c.b8) == expected and c.r8 >= 128, "Extended address %s" % at
			)
			n += 1
	check(n > 195, "Enough samples on side %d" % side)
	skyline.debug_addresses(false)
	skyline.reset()
	check((await capture()).get_data() == wide.get_data(), "Side lighting restored")
	print("Side %d · %d address probes" % [side, n])


# Compare each pair at the same instant so the waves cannot fake a hit.
func check_traffic(skyline: Skyline) -> void:
	skyline.position = Vector2.ZERO
	var drift := Vector2(.31, -.624)
	skyline.present(7.4, drift, 0.)
	var lit := await capture()
	var car := Vector2(277.76, 607.33)
	check(
		skyline.strike(car) == "window" and skyline.strike(car) == "metal", "Hit one eastbound car"
	)
	var dark := await capture()
	var water := Rect2i(258, 655, 40, 39)
	check(
		lit.get_region(water).get_data() != dark.get_region(water).get_data(),
		"Bridge headlights reflect on the river"
	)
	skyline.present(8.4, drift, 0.)
	var moved := await capture()
	skyline.reset()
	var restored := await capture()
	var deck := Rect2i(294, 603, 20, 10)
	check(
		moved.get_region(deck).get_data() != restored.get_region(deck).get_data(),
		"Broken headlights travel with the car until reset"
	)


func _check_glass(lit: Image, cracked: Image, point: Vector2i) -> void:
	var area := Rect2i(point - Vector2i(2, 2), Vector2i(5, 5))
	var before := lit.get_region(area)
	var after := cracked.get_region(area)
	check(before.get_data() != after.get_data(), "Local fracture at %s" % point)
	check(
		cracked.get_pixelv(point).get_luminance() >= lit.get_pixelv(point).get_luminance() * .85,
		"Light behind the pane stays on at %s" % point
	)


func check_tug(skyline: Skyline) -> void:
	# A window hit must not break a lamp. Sail through the same
	# camera position twice to check the damage survives a pause.
	var boat := skyline._tug
	for drift in [Vector2.ONE, -Vector2.ONE, Vector2.ZERO]:
		for t in [0., 5.1, 32., 54.]:
			skyline.reset()
			skyline.present(t, drift, 0.)
			for pane in boat.GLASS:
				var pt: Vector2 = boat.transform * pane.get_center()
				check(skyline.strike(pt) == "glass", "Tug cabin pane")
			for port in boat.PORTS:
				var pt := boat.transform * Vector2(port, -15.35)
				check(skyline.strike(pt) == "glass", "Tug porthole")
			check(boat._dead == 0, "Cabin damage leaves navigation lights on")
			for i in boat.LIGHTS.size():
				var pt: Vector2 = boat.transform * boat.LIGHTS[i]
				check(skyline.strike(pt) == "lamp", "Tug light on its own circuit")
				check(skyline.strike(pt) == "metal", "Broken lens stays dark")
				var wash: Vector4 = skyline._water.material.get_shader_parameter("tug")
				check(int(wash.w) == (2 << i) - 1, "River loses each lamp's reflection")
			var rest := boat.transform
			skyline.present(t, drift, 0.)
			check(boat.transform == rest and boat._dead == 7, "Still boat on pause")
			skyline.present(t + .05, drift, 0.)
			check(boat.position.x > rest.origin.x and boat._dead == 7, "Damage travels with tug")
	skyline.reset()
	check(boat._dead == 0 and boat._marks.is_empty(), "Tug restored on retry")


func check_residents(skyline: Skyline) -> void:
	# Compare identical weather and camera positions. Select the brightest
	# response on the GPU so the test need not encode a specific apartment.
	skyline.reset()
	var drift := Vector2(.57, -.66)
	var at := Vector2(870., 567.)
	skyline.present(7., drift, 0.)
	var base := await capture()
	skyline.startle(5., at)
	var awake := await capture()
	var touched := 0
	var brightest := Vector2i.ZERO
	var peak := 0
	for x in range(70, 390):
		for y in range(430, 640):
			var delta := awake.get_pixel(x, y).r8 - base.get_pixel(x, y).r8
			if delta > 30:
				touched += 1
			if delta > peak:
				peak = delta
				brightest = Vector2i(x, y)
	check(touched > 20 and peak > 80, "Several apartments answer the first shot")
	for i in 4:
		skyline.startle(5.1 + .07 * i, at)
	var busy := await capture()
	check(
		busy.get_pixelv(brightest) == awake.get_pixelv(brightest),
		"Subsequent reports preserve the first window's light"
	)
	skyline.reset()
	var hit := Vector2(brightest) + Vector2(.5, .5)
	check(skyline.strike(hit) == "glass", "The bright apartment uses its real glass")
	var damaged := await capture()
	skyline.startle(5., at)
	var again := await capture()
	check(
		damaged.get_pixelv(brightest) == again.get_pixelv(brightest),
		"A cracked dark pane stays out of the response"
	)
	skyline.present(11., drift, 0.)
	var settled := await capture()
	skyline.reset()
	skyline.present(11., drift, 0.)
	var bank := Rect2i(70, 430, 320, 210)
	# Reapply the same crack on the quiet frame before comparing.
	check(skyline.strike(hit) == "glass", "Same pane on replay")
	var clear := await capture()
	check(settled.get_region(bank).get_data() == clear.get_region(bank).get_data(), "City settles")
	skyline.reset()
