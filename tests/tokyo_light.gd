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


# Sum the luminance of the head and shoulders, measured from the head bone.
func head_light(image: Image, actor) -> float:
	var head: Vector2 = actor.get_global_transform_with_canvas() * actor._bones[actor.Cel.PROFILE].origin
	var total := 0.
	for x in range(int(head.x) - 10, int(head.x) + 11):
		for y in range(int(head.y) - 8, int(head.y) + 23):
			total += image.get_pixel(x, y).get_luminance()
	return total


# The red canopy shades the head and shoulders. Clear vinyl lets the light
# through, so lifting its cover leaves the same head and shoulders.
func canopies() -> void:
	for id in [11, 13]:
		var actor = stage.cast[id]
		for layer in stage.get_children():
			if layer is CanvasItem:
				layer.visible = layer == actor
		var shade: ShaderMaterial = actor.material
		var rim: Vector4 = shade.get_shader_parameter("canopy")
		var tip: Vector2 = actor.umbrella() * Vector2(59, -43)
		expect(
			shade.get_shader_parameter("covered") == 1.
			and shade.get_shader_parameter("vinyl") == (id != 11)
			and Vector2(rim.z, rim.w).is_equal_approx(tip),
			"Carrier %d traces its shade to its own canopy rim" % id
		)
		var held := head_light(await frame(), actor)
		for layer in [actor, actor.mirror]:
			layer.material.set_shader_parameter("covered", 0.)
		var bare := head_light(await frame(), actor)
		if id == 11:
			expect(held < bare * .85, "The red canopy shades the head and shoulders")
		else:
			expect(absf(held - bare) < bare * .03, "Clear vinyl lets the light through")
		for layer in [actor, actor.mirror]:
			layer.material.set_shader_parameter("covered", 1.)


# Compare the wet handrail alone so a bright train behind a dark bar
# cannot disguise a stale highlight after a window has been hit.
func handrail() -> void:
	stage.street.hide()
	for actor in stage.cast:
		actor.hide()
	var rail = stage.rail
	rail.front.show()
	rail.present(1.6, Vector2.ZERO, false)
	var cab = rail.coaches[0]
	var lit := await frame()
	var pane: Vector2 = cab.transform * Vector2(324 - 223, 23)
	expect(rail.strike(pane) == "glass", "Coach window behind handrail")
	rail.present(1.6, Vector2.ZERO, false)
	var cut := await frame()
	var behind := Rect2i(int(pane.x) - 16, 451, 32, 56)
	expect(changes(lit, cut, behind) > 28, "Reflection dims on the handrail")
	expect(changes(lit, cut, Rect2i(320, 451, 60, 56)) == 0, "Cab still lights deck")


func rooms() -> void:
	var inn = load("res://missions/tokyo/inn.gd").new()
	root.add_child(inn)
	root.add_child(inn.front)
	inn.present(1.5, Vector2.ZERO, false)
	var lit := await frame()
	expect(inn.strike(Vector2(1291, 267)) == "glass", "Cut stage light")
	var cut := await frame()
	expect(changes(lit, cut, Rect2i(1140, 80, 375, 119)) == 0, "Room above unchanged")
	expect(changes(lit, cut, Rect2i(1190, 265, 150, 78)) > 100, "Beam disappears")
	expect(changes(lit, cut, Rect2i(1190, 365, 95, 14)) > 40, "Pool leaves lacquer")
	expect(inn.strike(Vector2(1245, 305)) == "glass", "Break the pane")
	inn.present(2.8, Vector2.ZERO, false)
	var resting := await frame()
	expect(inn.strike(Vector2(1324, 344)) == "glass", "Cut table lamp")
	var dark := await frame()
	expect(changes(resting, dark, Rect2i(1123, 378, 221, 12)) > 40, "Relight sill fragments")
	inn.reset()
	inn.present(1.5, Vector2.ZERO, false)
	var replay := await frame()
	expect(changes(lit, replay, Rect2i(1120, 251, 374, 133)) == 0, "Replay restores stage")
	await fan_drop(inn)
	inn.front.free()
	inn.free()


func fan_drop(inn) -> void:
	var fan = inn.fan
	var pivot: Vector2 = fan.PIVOT
	var sun := Rect2i(1043, 292, 68, 37)
	var face := Rect2i(1187, 285, 59, 47)
	inn.reset()
	inn.present(.6, Vector2.ZERO, true)
	var open := await frame()
	expect(inn.strike(Vector2(1059, 251)) == "glass", "Cut the lantern cord")
	var shade := await frame()
	expect(changes(open, shade, sun) > 1700, "The plum screen loses the lantern")
	# The left edge of the glass still picks up the hanging lamp.
	expect(changes(open, shade, Rect2i(1240, 292, 13, 25)) == 0,
			"Far side of the fan is lit by the stage circuit")
	expect(inn.strike(Vector2(1324, 344)) == "glass", "Cut centre stage")
	var dim := await frame()
	expect(changes(shade, dim, face) > 1600, "The fan and its trim dim with the stage")
	for side in [-1., 1.]:
		inn.reset()
		inn.present(1., Vector2(.67, -.47), false)
		var mark: Vector2 = pivot + Vector2(side * 29., -33.) + inn._room.position
		expect(inn.strike(mark) == "glass", "Fold through the window")
		expect(fan.position == pivot and inn.power == Vector3.ONE, "Only the mount breaks")
		inn.present(1.27, Vector2.ZERO, false)
		var hold: Transform2D = fan.transform
		var leaf: float = fan._blades[0].rotation
		expect(hold.origin.y > pivot.y and hold.x.y * side < 0., "Folds away from the hit")
		expect(inn.strike(mark) == "glass", "Second round lets the pane go")
		inn.present(1.27, Vector2(-.6, .5), false)
		expect(fan.transform == hold and fan._blades[0].rotation == leaf,
				"No new fold on a second strike or paused pan")
		inn.present(2., Vector2.ZERO, false)
		expect(absf(fan.position.y - 375.) < .01, "Pin lands on the stage")
		var angle: float = fan._blades[-1].rotation - fan._blades[0].rotation
		expect(angle < .1 and angle > .05, "Leaves close without inverting")
		expect(inn.strike(mark) == "wood", "Exposed timber behind the fan")
	inn.reset()
	inn.present(.6, Vector2.ZERO, true)
	expect(changes(open, await frame(), face) == 0, "Restart reopens every pleat")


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
	await reflected_storm(paint, empty)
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
			layer.visible = layer == walker or layer == stage.street
	# The road now composites a strip of reflected costumes. Leave the
	# asphalt lights fixed and isolate the walker's ink on that strip.
	for id in stage.PAVEMENT:
		stage.cast[id].mirror.visible = id == 13
	stage.street._strip.render_target_update_mode = SubViewport.UPDATE_ONCE
	var lit := await frame()
	expect(stage.gallery.strike(Vector2(679,615)) == "lamp", "Hit stair light")
	stage.present(Vector2.ZERO)
	paint.set_shader_parameter("stairs", Vector4.ONE)
	stage.cast[0].mirror.hide()
	var dark := await frame()
	expect(changes(lit, dark, Rect2i(660, 635, 132, 143)) > 75, "Coat loses stair light")
	expect(changes(lit, dark, Rect2i(660, 779, 132, 110)) > 8, "Wet image loses stair light")
	# Probe through a wet silhouette with and without the same impact.
	# Subtract the change on bare asphalt so an unrelated lamp or the
	# white crest alone cannot satisfy this check.
	var shoe: Vector2 = walker._feet + Vector2(14.,52.)
	stage.street.strike(shoe, stage.clock + stage.offset - .118)
	var ring := await frame()
	walker.mirror.hide()
	stage.street._strip.render_target_update_mode = SubViewport.UPDATE_ONCE
	var wet := await frame()
	paint.set_shader_parameter("hit", stage.street.DRY)
	var bare := await frame()
	var shifted := 0
	for x in range(int(shoe.x)-57, int(shoe.x)+57):
		for y in range(int(shoe.y)-13, int(shoe.y)+13):
			var calm := dark.get_pixel(x,y)-bare.get_pixel(x,y)
			var rough := ring.get_pixel(x,y)-wet.get_pixel(x,y)
			if absf(calm.b-rough.b) > .035:
				shifted += 1
	expect(shifted > 12, "The wave breaks reflected cloth")
	expect(changes(dark, ring, Rect2i(650, 620, 150, 156)) == 0, "A ripple stays below the pedestrian")
	await canopies()
	await handrail()
	await rain_backlight()
	stage.free()
	await rooms()
	print("Tokyo lighting checks: ", checks, " failed: ", failed)
	quit(int(failed > 0))


func reflected_storm(paint: ShaderMaterial, empty: Image) -> void:
	paint.set_shader_parameter("flash", 1.)
	paint.set_shader_parameter("cell_x", 252.)
	var peak := await frame()
	var pool := Rect2i(125, 811, 303, 75)
	expect(changes(empty, peak, pool) > 5000, "Lightning reaches the exposed crossing")
	expect(changes(empty, peak, Rect2i(585, 766, 620, 15)) == 0, "Dry curb stays under cover")
	expect(changes(empty, peak, Rect2i(290, 695, 130, 30)) == 0, "Deck shields the distant lane")
	paint.set_shader_parameter("flash", .2)
	var glow := await frame()
	var bright := Color(0., 0., 0., 0.)
	var soft := 0.
	for x in range(182, 316, 2):
		for y in range(821, 892, 2):
			var base := empty.get_pixel(x, y)
			bright += peak.get_pixel(x, y) - base
			soft += glow.get_pixel(x, y).b - base.b
	expect(bright.b > bright.r and bright.b > 10., "Wet highlights favour cool light")
	expect(soft > 1. and soft < .5 * bright.b, "Reduced flash attenuates wet highlights")
	paint.set_shader_parameter("flash", 0.)
	expect(changes(empty, await frame(), pool) == 0, "Afterglow clears with the storm")


# Compare the same falling bank twice, changing only the lighting uniform.
# The sheet and the accessible slow swell must follow the actual sky clock.
func rain_backlight() -> void:
	for child in stage.get_children():
		if child is CanvasItem:
			child.visible = child == stage.shower
	var material: ShaderMaterial = stage.shower.bank.material
	var drift := Vector2(.6, -.5)
	var storm = stage.rail._bay.storm
	stage.reduced = false
	stage.offset = storm.strike_time(1) - stage.clock + .001
	stage.present(drift)
	var lit: Vector3 = material.get_shader_parameter("backlight")
	var origin: Vector2 = storm.centre()
	expect(lit.z > .95 and origin.is_equal_approx(Vector2(lit.x, lit.y)), "Rain follows the moving mast")
	var peak := await frame()
	material.set_shader_parameter("backlight", Vector3.ZERO)
	var dark := await frame()
	expect(changes(peak, dark, Rect2i(54, 5, 454, 325)) > 300, "Backlit streaks over the bay")
	expect(changes(peak, dark, Rect2i(1020, 5, 450, 325)) == 0, "No silver wash over the inn")
	stage.reduced = true
	stage.offset += .35
	stage.present(drift)
	lit = material.get_shader_parameter("backlight")
	expect(lit.z > .18 and lit.z <= .2 + .0001, "Gentle rain light with reduced flashes")
	stage.offset = storm.sheet_time(0) - stage.clock + .111
	stage.present(drift)
	lit = material.get_shader_parameter("backlight")
	expect(lit.z == 0., "Reduced flashes suppress the sheet on the rain")
	stage.reduced = false
	stage.present(drift)
	lit = material.get_shader_parameter("backlight")
	expect(lit.z > .4 and is_equal_approx(lit.z, storm.flash), "Rain follows the first sheet")
	stage.offset += 2.
	stage.present(drift)
	lit = material.get_shader_parameter("backlight")
	expect(lit.z == 0., "No retained lightning on the next bank")
