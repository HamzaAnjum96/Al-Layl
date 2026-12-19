extends SceneTree
const P = preload("res://missions/new_york/projection.gd")
## Run with --script tests/alley_capture.gd -- <directory> [label].
## Render the active camera in Photo mode after the optics settle.
var game
var out := ""


func _initialize() -> void:
	main.call_deferred()


func run_for(seconds: float) -> void:
	for i in roundi(seconds * 20.):
		game._process(.05)


func view(name: String, aim: Vector2, power: int, settle := .6) -> void:
	assert(power in game.LENS_STOPS)
	game.power = power
	game.zoom = power
	game._lens_velocity = 0.
	game.aim = aim
	for i in roundi(settle * 30.):
		game.aim = aim
		game._process(1. / 30.)
	game.pause(true)
	game.command("photo")
	game.photo.tick(3.)
	await process_frame
	await RenderingServer.frame_post_draw
	var path := out.path_join(name + ".png")
	if root.get_texture().get_image().save_png(path) != OK:
		push_error("Failed to save " + path)
		quit(1)
	game.photo.leave()
	game.pause(false)


func main() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if not args.is_empty() else ProjectSettings.globalize_path("res://build/alley")
	DirAccess.make_dir_recursive_absolute(out)
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	game.sound.mute(true)
	seed(942)
	game.load_contract(game.catalog[2], false)
	game.lead = 1.
	run_for(4.)
	var s = game.stage
	var tag := "" if args.size() < 2 else args[1] + "-"
	await view(tag + "street-1x", Vector2(800, 450), 1)
	await view(tag + "corner-2x", Vector2(1180, 390), 2)
	await view(tag + "wall-4x", Vector2(1330, 330), 4)
	await view(tag + "foot-4x", Vector2(1320, 640), 4)
	await view(tag + "upper-4x", Vector2(1325, 200), 4)
	await view(tag + "roof-4x", Vector2(1320, 110), 4)
	await view(tag + "corner-4x", Vector2(1250, 450), 4)
	await view(tag + "exit-4x", Vector2(1305, 680), 4)
	await view(tag + "sign-4x", Vector2(1350, 600), 4)
	await view(tag + "landing-4x", Vector2(1318, 470), 4)
	# Knock the ladder loose from the stairs and watch it come down.
	game.power = 1
	game.zoom = 1.
	print("ladder: ", game.fire(P.wall(134., 352., 33.5)))
	run_for(2.)
	await view(tag + "dropped-4x", Vector2(1300, 640), 4)
	# Cut the mains through the first transformer and let the reveal play.
	var bank = s.service
	var hit: Vector2 = bank.transform * (bank.box_at(0) + Vector2(0., -5.))
	game.power = 1
	game.zoom = 1.
	print("power cut: ", game.fire(hit))
	run_for(3.)
	await view(tag + "dark-street-1x", Vector2(800, 450), 1)
	await view(tag + "dark-wall-4x", Vector2(1330, 330), 4)
	await view(tag + "dark-foot-4x", Vector2(1320, 640), 4)
	game.queue_free()
	await create_timer(.35).timeout
	quit()
