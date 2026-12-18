extends SceneTree
## Reproduce the two camera passes in the Marlowe review at 800×450.
## Pass an output directory after -- or use -- timing to skip JPEG readback.
var game
var out := ""
var timing := false
var intervals := PackedFloat64Array()
var previous := 0


func _initialize() -> void:
	main.call_deferred()


func tap(pos: Vector2) -> void:
	for press in [true, false]:
		var f := InputEventScreenTouch.new()
		f.index = 0
		f.position = pos
		f.pressed = press
		root.push_input(f, true)


func run_for(seconds: float) -> void:
	for i in roundi(seconds * 20.):
		game._process(.05)


func frame(name: String) -> void:
	await RenderingServer.frame_post_draw
	if timing:
		var now := Time.get_ticks_usec()
		if previous > 0:
			intervals.append((now - previous) / 1000.)
		previous = now
	elif root.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), .9) != OK:
		push_error("Failed to save " + name)
		quit(1)


func main() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if not args.is_empty() else "res://build/clip"
	timing = out == "timing"
	if not timing:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	tap(game.hud.PREV.get_center())
	run_for(.75)
	tap(game.hud.RESUME.get_center())
	run_for(3.)
	var s = game.stage
	if timing:
		for i in 30:
			await RenderingServer.frame_post_draw
	# A · 1x, camera fixed, lens drift sweeps left-right-left (aim only).
	game.aim = Vector2(800, 420)
	for f in 120:
		var u := sin(TAU * f / 120.)
		game.aim = Vector2(800. + 790. * u, 420.)
		game._process(1. / 30.)
		await frame("A_%03d" % f)
	if timing:
		intervals.sort()
		print(
			"1× full hotel, ",
			RenderingServer.get_video_adapter_name(),
			" ",
			root.size,
			" median ",
			snappedf(intervals[59], .01),
			" ms / p95 ",
			snappedf(intervals[113], .01),
			" ms"
		)
		await finish()
		return
	# B · 4x pan along the lowest guest floor and back.
	var a: Vector2 = s.center(12)
	var b: Vector2 = s.center(17)
	game.power = 4.
	game.zoom = 4.
	game._lens_velocity = 0.
	game.aim = a
	run_for(1.)
	for f in 150:
		var u := .5 - .5 * cos(TAU * f / 150.)
		game.aim = a.lerp(b, u)
		game._process(1. / 30.)
		await frame("B_%03d" % f)
	await finish()


func finish() -> void:
	game.sound.mute(true)
	game.queue_free()
	await create_timer(.35).timeout
	quit()
