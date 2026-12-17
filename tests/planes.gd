extends SceneTree
## Render the same exit poses twice. Run after import with an actual renderer:
## xvfb-run -a godot --resolution 1600x900 --audio-driver Dummy --script tests/planes.gd
const SIZE := Vector2(1600, 900)
const TITLES := ["Quiet departure", "Alarm", "Interrupted boarding", "Rooftop escape"]
const STOPS := [[1140, 1270, 1345, 1392], [1140, 1270, 1355, 1420], [], [1300, 1425, 1505, 1552]]
const HEADING := preload("res://art/Head.ttf")
const TEXT := preload("res://art/Text.ttf")
const GOLD := Color("f5c578")
const MINT := Color("70e6ca")
const WHITE := Color("fff4de")
var game
var sheets := {1: [], 4: []}
var errors := 0
var samples := 0


# A camera, occluding wall, hidden node or clipped rig cannot release the
# baseline. Only a whole pose outside the unzoomed frame can release it.
class Lane:
	var locked := false
	var height: float
	var size: Vector2

	func sample(root_y: float, scale: Vector2, bounds: Rect2) -> bool:
		var ok := true
		if locked:
			ok = is_equal_approx(height, root_y) and size.is_equal_approx(scale)
		else:
			height = root_y
			size = scale
		locked = bounds.intersects(Rect2(Vector2.ZERO, SIZE))
		return ok


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)


# Stop at the stage. World transform includes magnification, pan and recoil.
func relative(item: Node2D, stage: Node2D) -> Transform2D:
	var pose := Transform2D.IDENTITY
	while item != stage:
		pose = item.transform * pose
		item = item.get_parent()
	return pose


func inspect(actor, stage: Node2D, lane: Lane) -> bool:
	var root_pose := relative(actor, stage)
	var rig = actor.rig
	var pose: Transform2D = root_pose * rig.transform
	var bounds := Rect2(pose.origin, Vector2.ONE)
	# A root on screen already counts. At the edges include the wardrobe
	# and both scarf tails. Pose bounds only decide if the frame is empty.
	if not Rect2(Vector2.ZERO, SIZE).has_point(pose.origin):
		if actor.role == "courier":
			for tail in [rig._silk, rig._under]:
				for vertex in tail:
					bounds = bounds.expand(pose * vertex)
		var facing := pose.scaled_local(Vector2(rig._facing, 1.))
		for i in rig._count:
			bounds = bounds.merge((facing * rig._bone[i]) * rig._part[i])
	return lane.sample(root_pose.origin.y, pose.get_scale(), bounds)


func fixture() -> void:
	# An isolated actor allows negative tests without editing a mission.
	var camera := Node2D.new()
	var stage := Node2D.new()
	var actor = preload("res://src/actors/person.tscn").instantiate()
	actor.role = "courier"
	actor.position = Vector2(1410, 701)
	root.add_child(camera)
	camera.add_child(stage)
	stage.add_child(actor)
	actor.reset()
	actor.pose("look")
	var lane := Lane.new()
	check(inspect(actor,stage,lane), "Lock the first visible pose")
	camera.transform = Transform2D(0., Vector2(4, 4), 0., Vector2(-440, -880))
	actor.pose("duck", 1.)
	check(inspect(actor,stage,lane), "A crouch and camera zoom keep the same lane")
	actor.rig.scale.y *= .83
	check(not inspect(actor,stage,lane), "Catch a scaled rig outside the scope")
	actor.rig.scale = Vector2.ONE
	actor.hide()
	actor.scale *= .76
	check(not inspect(actor,stage,lane), "Catch shrinking behind a pillar outside the lens")
	actor.scale = Vector2.ONE
	actor.position.y -= 1.
	check(not inspect(actor,stage,lane), "Catch a one-point shift in ground level")
	actor.position.y += 1.
	actor.show()
	actor.position.x = 1601.
	check(inspect(actor,stage,lane) and lane.locked, "The scarf still trails on screen")
	actor.position.x = 1980.
	check(inspect(actor,stage,lane) and not lane.locked, "A full exit releases the lane")
	actor.scale = Vector2(1.2, 1.2)
	actor.position = Vector2(1540, 756)
	check(inspect(actor,stage,lane) and lane.locked, "Allow re-entry on a nearer plane")
	camera.queue_free()


func run() -> void:
	fixture()
	game = preload("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	game.sound.mute(true)
	game.hud.hide()
	game.front.hide()
	for route in TITLES.size():
		await record(route)
	game.queue_free()
	if sheets[1].size() == 16:
		for lens in sheets:
			await draw_sheet(lens)
	print("Exit review · %d actor samples · %d errors" % [samples, errors])
	quit(int(errors > 0))


func record(route: int) -> void:
	game.load_contract(game.catalog[2 if route == 3 else 1 if route == 1 else 0], false)
	var stage = game.stage
	var cast: Array = [stage.runner] if route == 3 else stage.crowd.actors
	var subject = cast[1 if route == 0 else 0]
	var lanes := {}
	for actor in cast:
		lanes[actor] = Lane.new()
		inspect(actor, stage, lanes[actor])
	if route == 1: stage.shoot(Vector2(810, 96))
	if route == 2: stage.shoot(Vector2(1253, 270))
	if route == 3:
		stage.shoot(stage.left.position)
		stage.shoot(stage.right.position)
	var column := 0
	var parked: float = stage.car.position.x if route == 2 else 0.
	var reference := 0.
	var baseline: float = subject.position.y
	for frame in 1400:
		stage.advance(1. / 60.)
		for actor in cast:
			samples += 1
			if not inspect(actor, stage, lanes[actor]):
				check(false, "%s / %s changed plane at frame %d" % [TITLES[route], actor.name, frame])
				return
		if column == 4:
			if (route == 2 and stage.clock > 4.) or not subject.visible: break
			continue
		if route == 2:
			var crowd = stage.crowd
			match column:
				0: if crowd.board < .31: continue
				1: if crowd.board < .69: continue
				2: if not crowd.riding or stage.car.position.x > parked - 12.: continue
				3: if crowd.board > 0.: continue
		elif subject.position.x < STOPS[route][column]:
			continue
		if column == 0:
			# Find the first ink at the crown once. Never normalize later
			# frames to a crouched, bent or partially hidden silhouette.
			for y in range(-240, -110):
				for x in range(-100, 101, 2):
					if subject.rig.hit(Vector2(x,y)):
						reference = -y * subject.scale.y
						break
				if reference > 0.: break
			check(reference > 0., "Measure the first frame of " + TITLES[route])
		for lens in sheets:
			await capture(lens, subject, baseline, reference)
		if route == 2 and column == 2:
			var wheel: Vector2 = stage.car.transform * stage.car.AXLES[0]
			check(stage.shoot(wheel) == "wheel", "Interrupt the departure")
		column += 1
	check(column == 4, "Record all four poses of " + TITLES[route])


func capture(lens: int, actor, baseline: float, reference: float) -> void:
	game.aim = Vector2(actor.position.x, baseline - reference * .5)
	game.power = lens
	game.zoom = lens
	game.refresh()
	# Keep the full rectangular field unobscured by the circular sight.
	game.film.set_shader_parameter("scope", 0.)
	for i in 2: await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var at: Vector2 = game.screen(Vector2(actor.position.x, baseline))
	var dim := Vector2i(460, 300) if lens == 1 else Vector2i(1380, 900)
	var center := at - Vector2(0, reference * .5 * lens)
	var corner := (Vector2i(center) - dim / 2).clamp(Vector2i.ZERO, Vector2i(SIZE) - dim)
	if frame.get_size() != Vector2i(SIZE):
		frame.resize(1600, 900, Image.INTERPOLATE_LANCZOS)
	var crop := frame.get_region(Rect2i(corner,dim))
	var ratio := 1. if lens == 1 else .5
	if lens == 4: crop.resize(690, 450, Image.INTERPOLATE_LANCZOS)
	sheets[lens].append({
		"image": ImageTexture.create_from_image(crop),
		"foot": (at - Vector2(corner)) * ratio,
		"height": reference * lens * ratio,
		"scale": actor.scale.y,
		"baseline": baseline,
		"time": game.stage.clock
	})


func draw_sheet(lens: int) -> void:
	var viewport := SubViewport.new()
	var canvas := Node2D.new()
	var factor := 1. if lens == 1 else 1.5
	viewport.size = Vector2i(Vector2(1940, 1590) * factor)
	viewport.disable_3d = true
	root.add_child(viewport)
	viewport.add_child(canvas)
	canvas.scale = Vector2.ONE * factor
	canvas.draw.connect(layout.bind(canvas, lens, factor))
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build")
	var path := "res://build/lanes-%dx.png" % lens
	check(viewport.get_texture().get_image().save_png(path) == OK, "Write " + path)
	viewport.queue_free()


func layout(c: Node2D, lens: int, factor: float) -> void:
	c.draw_rect(Rect2(0, 0, 1940, 1590), Color("0c1026"))
	c.draw_string(HEADING, Vector2(36, 65), "Al Layl   /   Exit study", 0, -1, 44, WHITE)
	c.draw_string(TEXT, Vector2(555, 62), "%d×     ·     STAGE COORDINATES" % lens, 0, -1, 22, GOLD)
	for i in 2:
		var x := 1214. + 367. * i
		var tone := MINT if i == 1 else GOLD
		c.draw_line(Vector2(x, 54), Vector2(x + 52, 54), tone, 2.)
		c.draw_string(TEXT, Vector2(x + 68, 62), ["First-frame height","Foot line and root"][i], 0, -1, 22, tone)
	c.draw_line(Vector2(35, 96), Vector2(1905, 96), Color("3c4262"))
	for row in 4:
		var top := 159. + 367. * row
		var first = sheets[lens][4 * row]
		c.draw_string(HEADING, Vector2(35, top - 18), "%02d     %s" % [row+1, TITLES[row]], 0, -1, 30, WHITE)
		var name := "Buyer" if row == 0 else "Courier"
		var label := "%s     /     Ground Y  %.0f     /     Scale  %.2f" % [name, first.baseline, first.scale]
		c.draw_string(TEXT, Vector2(1020, top - 18), label, HORIZONTAL_ALIGNMENT_RIGHT, 884, 20, Color("a4b5d6"))
		for col in 4:
			var sample = sheets[lens][row * 4 + col]
			var p := Vector2(35 + col * 470, top)
			c.draw_texture_rect(sample.image, Rect2(p, Vector2(460, 300)), false)
			var foot: Vector2 = p + sample.foot / factor
			for i in 2:
				var start := Vector2(p.x, foot.y - sample.height / factor * i)
				var end := start + Vector2(460, 0)
				c.draw_line(start, end, Color("090d2366"), 3.)
				c.draw_line(start, end, MINT if i == 0 else GOLD, 1.25)
			c.draw_circle(foot, 6., Color("0c1026"))
			c.draw_circle(foot, 4., MINT)
			var stamp := p + Vector2(10, 266)
			c.draw_rect(Rect2(stamp, Vector2(96, 28)), Color("090d23dc"))
			c.draw_string(TEXT, stamp + Vector2(0,20), "%.2f s" % sample.time, HORIZONTAL_ALIGNMENT_CENTER, 96, 17, WHITE)
