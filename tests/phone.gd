extends SceneTree
## Whole-window, touch-only check. Run with --resolution 780x360, 2340x1080,
## 640x360, 800x360 or 840x360. The display itself must fit the chosen size.
## Pass -- --left-hand to repeat the whole suite with a large left trigger.
var game
var ui
var checks := 0
var failed := 0
var pixels: Vector2i


func _initialize() -> void:
	main.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func touch(point: Vector2, pressed: bool, index := 0, canceled := false) -> void:
	var finger := InputEventScreenTouch.new()
	finger.position = root.get_final_transform() * point
	finger.pressed = pressed
	finger.index = index
	finger.canceled = canceled
	root.push_input(finger)


func tap(point: Vector2) -> void:
	touch(point, true)
	touch(point, false)


func pan(to: Vector2) -> void:
	# Repeated swipes from the middle, keeping the finger inside the screen.
	var reach: Vector2 = game.view_mid * .9
	for i in 12:
		var before: Vector2 = game.aim
		var delta: Vector2 = game.screen(to) - game.screen(before)
		if delta.length() < .01:
			break
		var end: Vector2 = game.view_mid + delta.clamp(-reach, reach)
		var drag := InputEventScreenDrag.new()
		drag.position = root.get_final_transform() * end
		touch(game.view_mid, true)
		root.push_input(drag)
		touch(end, false)
		if game.aim == before:
			break


func tick(frames: int) -> void:
	for i in frames:
		game._process(1. / 60.)


func snap(id: String, edges := true) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame.get_size() == pixels, "Render target fills window")
	var grip := "left-" if game.options.left else ""
	var path := "res://build/phone-%dx%d-%s%s.png" % [pixels.x, pixels.y, grip, id]
	check(frame.save_png(path) == OK, "Saved " + path)
	if edges:
		# A clear strip or constant letterbox at either edge is a regression.
		for x in [2, pixels.x - 3]:
			var colors := {}
			for y in range(pixels.y / 5, pixels.y * 4 / 5, 4):
				colors[frame.get_pixel(x, y)] = true
			check(colors.size() > 6, "%s has scenery at x=%d" % [id, x])


func enter(index: int) -> void:
	tap(ui.transform * (ui.top_right + ui.OPEN_BOOK.get_center()))
	check(game.ledger_open, "Open contracts")
	tap(ui.transform * ui.tile_rect(index).get_center())
	check(game.selection == index, "Select contract %d" % index)
	tap(ui.transform * (ui.bottom_right + ui.RESUME.get_center()))
	check(not game.readying, "Start mission")
	check(game.film.get_shader_parameter("view_size") == game.view_size, "Full-screen optics")
	tap(Vector2(game.view_size.x - 8., 445.))
	check(absf(game.aim.x - game.field.end.x + 8.) < .01, "Aim at right edge")
	tap(game.view_mid)


func photo_check() -> void:
	var t: float = game.time
	var at: Vector2 = game.aim
	var zoom: float = game.zoom
	var rounds: int = game.rounds
	tap(ui.transform * (ui.top_right + ui.PAUSE))
	tap(ui.transform * (ui.bottom_center + ui.PHOTO.get_center()))
	check(game.photo != null and game.paused, "Photo button inside the cutout")
	if game.photo:
		tick(175)
		check(
			game.film.get_shader_parameter("scope") == 0. and not game.front.visible, "Clear view"
		)
		# The gameplay trigger closes a photograph without firing.
		tap(ui.transform * ui.fire_at())
		check(game.paused and game.photo == null and game.rounds == rounds, "Return to pause")
	tap(ui.transform * (ui.top_right + ui.PAUSE))
	check(
		game.time == t and game.aim == at and game.zoom == zoom and not game.paused, "Resume shot"
	)


func shoot(at: Vector2) -> void:
	tap(game.screen(at))
	tap(ui.transform * ui.fire_at())


func scope() -> void:
	tap(ui.transform * ui.lens_at())


func finish(id: String) -> void:
	check(game.won() and game.result == id, "Solved " + id)
	tick(98)
	tap(ui.transform * (ui.bottom_right + ui.RESUME.get_center()))
	check(game.readying, "Result advances")


func main() -> void:
	DirAccess.make_dir_recursive_absolute("res://build")
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	if "--left-hand" in OS.get_cmdline_user_args():
		game.options.left = true
		game.options.large = true
	ui = game.hud
	pixels = root.size
	var expected := Vector2(pixels) * 900. / pixels.y
	check(game.view_size.distance_to(expected) < 1., "Expanded canvas")
	check(game.screen(game.MID).distance_to(game.view_mid) < .01, "Centred stage")
	check(game.unproject(Vector2.ZERO).distance_to(game.field.position) < .01, "Left extent")

	# Simulate a cutout and gesture bar in physical pixels on desktop CI.
	var notch := Vector2i(pixels.x * .055, pixels.y * .018)
	var safe := Rect2i(notch, pixels - notch - Vector2i(pixels.x * .025, pixels.y * .048))
	game._layout_safe_area(Rect2i(DisplayServer.window_get_position() + notch, safe.size))
	var canvas: Transform2D = root.get_final_transform() * ui.transform
	check((canvas * Vector2.ZERO).distance_to(safe.position) < 1., "Upper left inset")
	check((canvas * (game.SIZE + ui.bottom_right)).distance_to(safe.end) < 1., "Lower right inset")
	enter(0)
	tick(354)
	await snap("quay")
	tap(game.screen(game.stage.crowd.letter))
	scope()
	tick(23)
	scope()
	tick(21)
	check(game.zoom > 3.95, "Scope works with cutout")
	var letter: Vector2 = game.aim
	pan(game.field.position - Vector2(25, 25))
	check(game.aim == game.field.position, "Swipes stop at the top left")
	check(game.screen(game.aim).length() < .01, "Camera stays inside the set")
	pan(game.field.end + Vector2(25, 25))
	check(game.aim == game.field.end, "Swipes stop at the bottom right")
	check(game.screen(game.aim).distance_to(game.view_size) < .01, "Zoom bounds track width")
	pan(letter)
	check(
		game.film.get_shader_parameter("centre").distance_to(game.view_mid) < 1., "Sight tracks aim"
	)
	await snap("seal", false)
	photo_check()
	tap(ui.transform * (ui.top_right + ui.PAUSE))
	check(game.paused, "Pause inside safe area")
	tap(ui.transform * (ui.bottom_center + ui.RESTART.get_center()))
	check(game.pending_action == "replay", "Open confirmation")
	for i in 2:
		tap(ui.transform * (ui.bottom_center + ui.CONTINUE.get_center()))
	check(not game.paused and game.zoom > 3.95, "Cancel and resume")
	tap(ui.transform * ui.fire_at())
	finish("paper")

	enter(1)
	tick(121)
	await snap("crossing")
	photo_check()
	shoot(Vector2(510, 256))
	tick(67)
	shoot(Vector2(1120, 219))
	tick(263)
	finish("safe")

	enter(2)
	tick(60)
	await snap("marlowe")
	var stage = game.stage
	shoot(stage.service.transform * stage.service.BELL)
	tick(258)
	for i in 2:
		scope()
	tick(60)
	var n: int = stage.target.index
	var cell := Vector2(n % stage.COLUMNS + .5, n / stage.COLUMNS + .5)
	var pos: Vector2 = ui.DIRECTORY.position + cell * ui.DIRECTORY.size / Vector2(stage.COLUMNS, 3)
	tap(ui.transform * (ui.top_right + pos))
	check(game.aim.distance_to(stage.center(n)) < .01, "Directory focuses correct room")
	tick(318)
	await snap("suite", false)
	photo_check()
	tap(stage.target.mark.to_global(Vector2(0., -48.)))
	tap(ui.transform * ui.fire_at())
	finish("phone")
	game.sound.mute(true)
	game.queue_free()
	for i in 8:
		await process_frame
	await create_timer(.35).timeout
	print("Phone %s: %d checks, %d failed" % [pixels, checks, failed])
	quit(int(failed > 0))
