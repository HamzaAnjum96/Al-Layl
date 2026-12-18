extends SceneTree
## Calibrate the entire print, including the wet lens and post-process pass.
## Run in a 1600×900 rendered viewport. No external image libraries required.
const P := preload("res://missions/new_york/projection.gd")
const FIELD := Rect2i(405, 0, 884, 526)
const LIMITS := [.08, .16, .28, .45]
var failed := 0
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(what)


func run() -> void:
	if root.size != Vector2i(1600, 900) or DisplayServer.get_name() == "headless":
		push_error("Use --resolution 1600x900 with a rendered viewport")
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	game.load_contract(game.catalog[2], false)
	for i in 120:
		game._process(.05)
	# Keep the reticle clear of the second pier on the lowest floor.
	# Hold wind, rain and lighting fixed across guest permutations.
	game.aim = Vector2(270, 450)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	for i in game.stage.REGISTER.size():
		var rooms = game.stage.REGISTER
		game.stage.grey_room = rooms[i]
		game.stage.visitor_room = rooms[(i + 1) % rooms.size()]
		game.stage.start()
		game.stage.clock = 6.
		game.refresh()
		for frame in 2:
			await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		check(picture.save_png("res://build/print-%d.png" % i) == OK, "Save print")
		_measure(picture, i)
	print("Facade checks: ", checks, " failed: ", failed)
	game.queue_free()
	await create_timer(.2).timeout
	quit(int(failed > 0))


func _stone(p: Vector2) -> bool:
	# Exclude the openings, reveals, keystone, lintel and slab of each bay.
	var d := p - Vector2(100, 86)
	d.x -= clampf(roundf(d.x / 140.), 0., 5.) * 140.
	d.y -= clampf(roundf(d.y / 142.), 0., 2.) * 142.
	if d.y > -55. and d.y <= 46. and d.x > -51. and d.x < 46.6:
		return false
	if d.y > 46. and d.y <= 55. and d.x > -52. and d.x < 51.:
		return false
	if d.y > -68. and d.y <= -46. and d.x > -55. and d.x < 50.:
		return false
	return not (d.y > -74. and d.y <= -46. and d.x > -14. and d.x < 8.)


func _measure(frame: Image, variant: int) -> void:
	var inv := P.FRONT.inverse()
	var green := 0
	var area := FIELD.size.x * FIELD.size.y
	var gray := PackedFloat32Array()
	gray.resize(area)
	var wall := PackedInt32Array()
	var n := 0
	for y in range(FIELD.position.y, FIELD.end.y):
		for x in range(FIELD.position.x, FIELD.end.x):
			var c := frame.get_pixel(x, y)
			var h := inv * Vector3(x + .5, y + .5, 1.)
			var p := Vector2(h.x, h.y) / h.z
			gray[n] = c.get_luminance()
			if p.x >= 0. and p.x < 900. and p.y >= -21. and p.y < 434.:
				if c.v > .35 and c.s > .45 and c.h >= .25 and c.h <= 170. / 360.:
					green += 1
				if variant == 0 and _stone(p):
					wall.append(n)
			n += 1
	print("Desk green, placement ", variant, " = ", green, " px")
	check(green <= 300 and green > 0, "Green occupies a small area at 1×")
	if variant == 0:
		_texture(gray, wall)
		_flames(frame)


func _texture(gray: PackedFloat32Array, wall: PackedInt32Array) -> void:
	# Separable Gaussian low pass, sigma 1.2. Radius five is over four sigma.
	var k := PackedFloat32Array()
	var sum := 0.
	for i in range(-5, 6):
		var weight := exp(-.5 * i * i / (1.2 * 1.2))
		sum += weight
		k.append(weight)
	var filtered := gray.duplicate()
	for i in range(5, gray.size() - 5):
		var value := 0.
		for j in 11:
			value += gray[i - 5 + j] * k[j]
		filtered[i] = value / sum
	var bright := 0
	for i in wall:
		var value := 0.
		for j in 11:
			value += (
				filtered[clampi(i + (j - 5) * FIELD.size.x, i % FIELD.size.x, gray.size() - 1)]
				* k[j]
			)
		if gray[i] - value / sum > .06:
			bright += 1
	var percent := bright * 100. / wall.size()
	print("Hairlines on stone = %.2f%% of %d pixels" % [percent, wall.size()])
	check(percent <= 7.5, "Fine stone highlights exceed 7.5%")


func _band(frame: Image, point: Vector2) -> int:
	var peak := 0.
	for x in range(-4, 5):
		var p := Vector2i(point) + Vector2i(x, 0)
		peak = maxf(peak, frame.get_pixelv(p).get_luminance())
	return LIMITS.bsearch(peak, false)


func _flames(frame: Image) -> void:
	var tallest := 0
	var drop := 4
	for i in 15:
		var wick := P.p(170 + 140 * (i % 5), 115 + 142 * (i / 5))
		var length := 0
		var height := 0
		for y in range(-30, 5):
			length = length + 1 if _band(frame, wick + Vector2(0, y)) == 4 else 0
			height = maxi(height, length)
		var fall := 4 - _band(frame, wick - Vector2(0, 30))
		check(height > 0 and height <= 15, "Pier %d core is %d pixels high" % [i, height])
		check(fall >= 1, "Pier %d falloff at 30 pixels" % i)
		tallest = maxi(tallest, height)
		drop = mini(drop, fall)
	print("Tallest flame = ", tallest, " px, minimum drop = ", drop, " bands")
