extends SceneTree
const Lane = preload("res://src/lane.gd")
var game
var failed := false

func _initialize() -> void:
	capture.call_deferred()

func picture(filename := "") -> Image:
	for frame in range(2):
		await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if not filename.is_empty() and img.save_png("res://build/"+filename+".png") != OK:
		failed = true
	return img

func changed(a: Image, b: Image, feet: Vector2) -> int:
	var count := 0
	var roi := Rect2i(Vector2i(feet)-Vector2i(36,105), Vector2i(72,120))
	for x in range(roi.position.x,roi.end.x):
		for y in range(roi.position.y,roi.end.y):
			var d := a.get_pixel(x,y) - b.get_pixel(x,y)
			if absf(d.r)+absf(d.g)+absf(d.b) > .16:
				count += 1
	return count

func depth_check(label: String, pos: Vector2) -> void:
	game.focus = game.lane.limit(pos)
	game.hero.position = game.lane.point(game.focus)
	game.view.follow(game.focus,0.0,Vector2.ZERO,true)
	var feet: Vector2 = game.view.screen(game.focus,game.hero.position.y)
	game.view.street.hide()
	var control := await picture(label+"-control")
	game.view.street.show()
	var on := await picture(label)
	game.hero.hide()
	var empty := await picture()
	game.hero.show()
	var before := changed(control,empty,feet)
	var after := changed(on,empty,feet)
	print("Street depth ",label," at ", game.focus," visible pixels ",before," -> ",after)
	if before < 1000 or (label == "clear" and after < before * .98):
		push_error("Unexpected visibility for "+label)
		failed = true

func capture() -> void:
	game = load("res://street.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	await picture("day")
	game.change_light()
	game.view.illuminate(1.0)
	await picture("night")
	game.change_light()
	game.view.illuminate(0.0)
	game.hint.hide()
	await depth_check("clear",Vector2(.21,-.48))
	await depth_check("arch",Vector2(2.69,-3.53))
	await depth_check("column",Vector2(5.1,1.77))
	await depth_check("awning",Vector2(-2.78,3.47))
	await depth_check("ruin",Vector2(-4.25,-1.07))
	quit(int(failed))
