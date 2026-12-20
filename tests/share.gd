extends SceneTree
## Test through the touch handler. No Android activity is launched by CI.
var failed := 0
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	game.sound.mute(true)
	game.load_contract(game.catalog[0], false)
	var point: Vector2 = game.hud.transform * (game.hud.top_right + game.SharePrint.BUTTON.get_center())
	check(game.hud.button_at(point) != "share", "No card before a win")
	for i in 353:
		game._process(1. / 60.)
	game.fire(game.stage.crowd.letter)
	for i in 128:
		game._process(1. / 60.)
	check(game.can_print() and game.won(), "Campaign success earns a print")
	check(game.hud.button_at(point) == "share", "Result card hit area")
	var path := "user://test-%d-Al-Layl-last_ferry-paper-S.png" % OS.get_process_id()
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = pressed
		touch.position = root.get_final_transform() * point
		root.push_input(touch)
	for i in 4:
		await RenderingServer.frame_post_draw
	check(FileAccess.file_exists(path) and game.print_state == "Saved", "Wrote the card")
	if FileAccess.file_exists(path):
		var image := Image.load_from_file(path)
		check(image.get_size() == game.SharePrint.FORMAT, "Full size, independent of screen")
		check(image.get_pixel(310, 378) != image.get_pixel(900, 469), "Illustration rendered")
		var captures := OS.get_environment("OUT")
		if not captures.is_empty():
			image.save_png(captures.path_join("ferry-card.png"))
			root.get_texture().get_image().save_png(captures.path_join("result.png"))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.command("replay")
	check(not game.can_print() and game.print_state.is_empty(), "Replay clears print status")
	check(not game.sound._music.playing and not game.sound._location.playing
		and not game.sound._rain.playing, "Muted sharing and replay leave all beds closed")
	game.queue_free()
	for i in 3:
		await process_frame
	print("Share checks: %d failed: %d" % [checks, failed])
	quit(int(failed != 0))
