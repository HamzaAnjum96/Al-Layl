extends SceneTree
## Side wall material and road registration tests. Run in a rendered 1600×900 viewport.
const P = preload("res://missions/new_york/projection.gd")
const Hotel = preload("res://missions/new_york/hotel.gd")
var wall := Hotel.new()
var failed := false


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if root.size != Vector2i(1600, 900) or DisplayServer.get_name() == "headless":
		push_error("Use a rendered viewport at --resolution 1600x900")
		quit(1)
		return
	root.add_child(wall)
	wall.present(6., 0., -400., true)
	for zoom in [1., 4.]:
		wall.scale = Vector2.ONE * zoom
		wall.position = Vector2.ZERO if zoom == 1. else Vector2(800, 450) - P.p(1084., 228.) * zoom
		# Across the slope rather than along it, enough to expose a texture
		# left behind in screen coordinates even on the foreshortened bays.
		var a := await relief(Vector2(-.98, .94))
		var b := await relief(Vector2(.92, -.76))
		var energy := Vector3.ZERO
		for i in a.size():
			energy += Vector3(a[i] * a[i], b[i] * b[i], a[i] * b[i])
		var contrast := 255. * sqrt((energy.x + energy.y) / (2. * a.size()))
		var lock := energy.z / maxf(.000001, sqrt(energy.x * energy.y))
		print(
			(
				"Return wall %d× · course relief %.2f tones · registration %.3f"
				% [zoom, contrast, lock]
			)
		)
		if contrast < (1.5 if zoom == 1. else 3.5):
			push_error("Side wall lacks readable courses at %d×" % zoom)
			failed = true
		if zoom == 4. and lock < .88:
			push_error("The masonry moved relative to the side wall")
			failed = true
	wall.queue_free()
	await process_frame
	await road_motion()
	await process_frame
	quit(int(failed))


func relief(drift: Vector2) -> PackedFloat32Array:
	# Keep time and illumination fixed, then align by the actual projected
	# course height. Averaging across each pier suppresses high-frequency
	# grain. A broad cast shadow alone cannot mimic the repeated bevels.
	wall.material.set_shader_parameter("drift", drift)
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var detail := PackedFloat32Array()
	for pier in [1033., 1134.]:
		var strip := PackedFloat32Array()
		for y in range(188, 263):
			var light := 0.
			for dx in range(-6, 7, 2):
				var at := wall.transform * P.project(P.p(pier + dx, y), drift)
				light += sample_at(frame, at - Vector2(.5, .5))
			strip.append(light / 7.)
		for j in range(3, strip.size() - 3):
			detail.append(strip[j] - .5 * (strip[j - 3] + strip[j + 3]))
	return detail


func sample_at(frame: Image, at: Vector2) -> float:
	var base := Vector2i(at)
	var f := at - Vector2(base)
	var a := frame.get_pixelv(base).lerp(frame.get_pixelv(base + Vector2i.RIGHT), f.x)
	base.y += 1
	var b := frame.get_pixelv(base).lerp(frame.get_pixelv(base + Vector2i.RIGHT), f.x)
	return a.lerp(b, f.y).get_luminance()


func road_motion() -> void:
	# Move the camera by exactly ten pixels on the tyre plane. Keep time
	# fixed and shut off the lamps so the reflected hotel cannot mask slip.
	var road := preload("res://missions/new_york/street_avenue.gd").new()
	root.add_child(road)
	road.light(0., 0., 15)
	var drift := Vector2(5. / (P.LENS.x * absf(P.ROAD_DEPTH)), 0.)
	for zoom: int in [1, 4]:
		road.scale = Vector2.ONE * zoom
		road.position = Vector2(800., 450.) - road.STEAM * zoom
		road.present(5.1, 0., -drift)
		await RenderingServer.frame_post_draw
		var a := root.get_texture().get_image()
		road.present(5.1, 0., drift)
		await RenderingServer.frame_post_draw
		var b := root.get_texture().get_image()
		for area in [Rect2i(-30, -6, 60, 12), Rect2i(46, 22, 130, 31)]:
			var score := Vector2.ZERO
			for y in range(area.position.y, area.end.y):
				for x in range(area.position.x, area.end.x):
					var at := Vector2i(800, 450) + Vector2i(x, y) * zoom
					var luma := a.get_pixelv(at).get_luminance()
					var aligned := at - Vector2i(10 * zoom, 0)
					score.x += absf(luma - b.get_pixelv(aligned).get_luminance())
					score.y += absf(luma - b.get_pixelv(at).get_luminance())
			print("Road ", zoom, "× ", area.position, " aligned / fixed error ", score)
			if score.y < .5 or score.x > .5 * score.y:
				push_error("Road slipped at %s at %d×" % [area.position, zoom])
				failed = true
	road.queue_free()
