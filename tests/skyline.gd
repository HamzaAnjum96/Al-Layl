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


func _run() -> void:
	if DisplayServer.get_name() == "headless" or root.size != Vector2i(1600, 900):
		push_error("Use a rendered viewport at 1600x900 for the skyline address test.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var skyline := Skyline.new()
	root.add_child(skyline)
	# Test a drifted camera instead of the default editing pose.
	skyline.present(4.63, Vector2(.312, -.658), 0.)
	var live := await capture()
	# Side-by-side detail sheet of the two visible districts. The hotel
	# and street hide the central gap and the skyline’s lower edge.
	var districts := Image.create_empty(1112, 662, false, live.get_format())
	districts.blit_rect(live, Rect2i(0, 0, 556, 662), Vector2i.ZERO)
	districts.blit_rect(live, Rect2i(1044, 0, 556, 662), Vector2i(556, 0))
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
		var x := rng.randi_range(0, 551)
		if n % 2 == 1:
			x = 1599 - x
		var pixel := Vector2i(x, rng.randi_range(191, 743))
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
	# Locate a live lamp on the west spire and confirm the shader draws
	# the outage, including its effect on the surrounding glow.
	var lum := -1.
	var brightest := Vector2i.ZERO
	for x in range(244, 317):
		for y in range(280, 389):
			var level := live.get_pixel(x, y).get_luminance()
			if level > lum:
				lum = level
				brightest = Vector2i(x, y)
	var sample := Vector2(brightest) + Vector2(.5, .5)
	check(skyline.switch_off(sample), "Disconnect occupied room")
	check(not skyline.switch_off(sample), "Repeated impact on the same room")
	var broken := await capture()
	check(broken.get_pixelv(brightest).get_luminance() < lum * .57, "Switched room dims")
	skyline.reset()
	check((await capture()).get_data() == live.get_data(), "Reset restores the captured frame")
	print(
		(
			"Skyline · %d windows · %d addresses · %d buildings · %d errors"
			% [count, n, seen.size(), failed]
		)
	)
	skyline.queue_free()
	await process_frame
	quit(int(failed > 0))
