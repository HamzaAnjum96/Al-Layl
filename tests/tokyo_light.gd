extends SceneTree
## Real GLES compatibility frames at 1600 × 900. Move just the train,
## keeping rain, aim, pedestrians, grain and the signal on the same frame.
var stage
var failed := 0
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func frame() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


# Count changed pixels, allowing one value of rounding in an 8-bit buffer.
func changes(a: Image, b: Image, area: Rect2i) -> int:
	var count := 0
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			var d := a.get_pixel(x, y) - b.get_pixel(x, y)
			if maxf(absf(d.r), maxf(absf(d.g), absf(d.b))) > .005:
				count += 1
	return count


func run() -> void:
	stage = load("res://missions/tokyo/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	stage.present(Vector2.ZERO)
	# Look only at the wet surface, with its actual uniforms. Atmospheric
	# scatter is allowed to spill softly across edges in the final frame.
	for layer in stage.get_children():
		if layer is CanvasItem:
			layer.visible = layer == stage.street
	var paint = stage.street.surface
	paint.set_shader_parameter("train", Vector2(-2100., 1.))
	var empty := await frame()
	expect(empty.get_size() == Vector2i(1600, 900), "Native camera size")
	for dir in [1., -1.]:
		# Both directions carry the cab through the last 60 units in
		# front of the stair tower. Cross the corner and leave again.
		for nose in [351., 501., 557., 605.]:
			paint.set_shader_parameter("train", Vector2(nose - dir * 206., dir))
			var passing := await frame()
			var wall := Rect2i(540, 765, 124, 135)
			expect(changes(empty, passing, wall) == 0, "No train light beneath the stair wall")
			var drain := Rect2i(321, 714, 120, 2)
			expect(changes(empty, passing, drain) == 0, "Recessed drain masks alley light")
			if nose == 351.:
				expect(changes(empty, passing, Rect2i(96, 800, 415, 100)) > 110, "Near glints")
				expect(changes(empty, passing, Rect2i(310, 700, 96, 13)) > 25, "Far light")
	# The lit lens passes the corner a fraction of a second before its mate.
	var rail = stage.rail
	rail.present((550. + 17. + 67.) / rail.SPEED, Vector2.ZERO, false)
	var power: Vector2 = rail.headlights()
	expect(power.y == 0. and power.x > 0., "Clip the two headlamps independently")
	# Restore the real lighting but keep only one pedestrian and their wet
	# image visible. Test the shader result, not the incident RGB alone.
	stage.present(Vector2.ZERO)
	var walker = stage.cast[13]
	for layer in stage.get_children():
		if layer is CanvasItem:
			layer.visible = layer == walker or layer == walker.mirror
	var lit := await frame()
	expect(stage.gallery.strike(Vector2(679,615)) == "lamp", "Hit stair light")
	stage.present(Vector2.ZERO)
	var dark := await frame()
	expect(changes(lit, dark, Rect2i(660, 635, 132, 143)) > 75, "Coat loses stair light")
	expect(changes(lit, dark, Rect2i(660, 779, 132, 110)) > 8, "Wet image loses stair light")
	print("Tokyo lighting checks: ", checks, " failed: ", failed)
	stage.free()
	quit(int(failed > 0))
