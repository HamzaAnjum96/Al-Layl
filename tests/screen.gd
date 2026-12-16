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
	game.traces.shadow(game.hero,game.lane.light(game.focus).x,0.)
	var feet: Vector2 = game.view.screen(game.focus,game.hero.position.y)
	game.view.street.hide()
	var control := await picture(label+"-control")
	game.view.street.show()
	var on := await picture(label)
	game.hero.hide()
	game.traces.hide()
	var empty := await picture()
	game.traces.show()
	game.hero.show()
	var before := changed(control,empty,feet)
	var after := changed(on,empty,feet)
	print("Street depth ",label," at ", game.focus," visible pixels ",before," -> ",after)
	if before < 1000 or (label == "clear" and after < before * .98) or (label != "clear" and after > before*.92):
		push_error("Unexpected visibility for "+label)
		failed = true

func capture() -> void:
	game = load("res://street.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	await picture("day")
	tap_phase()
	for i in 90:game._process(1./60)
	if not game.night or game.view.tone<.999: failed = true
	await picture("night")
	tap_phase()
	for i in 90:game._process(1./60)
	if game.night or game.view.tone>.001: failed = true
	game.hint.hide()
	await depth_check("clear",Vector2(.21,-.48))
	await depth_check("arch",Vector2(2.69,-3.53))
	await depth_check("column",Vector2(5.1,1.77))
	await depth_check("awning",Vector2(-2.78,3.47))
	await depth_check("ruin",Vector2(-4.25,-1.07))
	game.focus = Vector2(-1.86,-6.86)
	game.view.follow(game.focus,0.0,Vector2.ZERO,true)
	game.hero.rotation.y = PI
	game.pad.value = Vector2(.73,-.7).normalized()
	for i in 103: game._process(1./60)
	game.pad.value = Vector2(.94,.41).normalized()
	for i in 11: game._process(1./60)
	await picture("trail")
	game.pad.value = Vector2.ZERO
	game.velocity = Vector2.ZERO
	game.focus = Vector2(-2.0,9.65)
	game.view.follow(game.focus,0.0,Vector2.ZERO,true)
	for i in 12: game._process(1./60)
	await picture("behind")
	game.focus = Vector2(6.7,-14.2)
	game.view.follow(game.focus,0.,Vector2.ZERO,true)
	var sand := Vector2(7.35,-20.13)
	var pixel: Vector2 = game.view.screen(sand,game.lane.height(sand))
	touch(pixel,true)
	touch(pixel,false)
	for i in 80:game._process(1./60)
	await picture("dunes")
	for i in 65:game._process(1./60)
	if game.focus.distance_to(sand)>.12: failed=true
	quit(int(failed))

func touch(pixel: Vector2, down: bool, finger := 0, cancelled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = pixel
	event.index = finger
	event.pressed = down
	event.canceled = cancelled
	root.push_input(event,true)

func tap_phase() -> void:
	var centre: Vector2 = root.get_node("AlLayl").toggle.get_global_rect().get_center()
	touch(centre,true,1)
	touch(centre+Vector2(3,2),false,1)
