extends SceneTree
## Contact sheets of a figure in motion. Arguments: out=, mode=walk|stop|turn|run|stairs
const Figure := preload("res://src/cast/figure.gd")
const Costumes := preload("res://src/cast/costumes.gd")

func _initialize() -> void:
	run.call_deferred()

func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return other

func run() -> void:
	root.content_scale_size = Vector2i(1600, 900)
	RenderingServer.global_shader_parameter_set("px", 1.)
	var back := ColorRect.new()
	back.size = Vector2(1600, 900)
	back.color = Color("#8792dd")
	root.add_child(back)
	var mode := arg("mode", "walk")
	var kind := arg("who", "plain")
	var rows := 3
	var row_h := 300.
	var shots := []
	var made: Dictionary = Costumes.new().call("plain")
	for i in 24:
		var f: Figure
		if kind == "plain":
			f = Figure.new()
			f.build.merge(made.build, true)
			f.size = float(arg("size", "2.5"))
			f.dress(made.cuts)
		else:
			f = load("res://src/cast/%s.gd" % kind).new()
			f.size = float(arg("size", "2.5"))
		shots.append(f)
	# One figure lives through the action, each copy freezes at its moment.
	var every := float(arg("every", ".083"))
	for i in shots.size():
		var f: Figure = shots[i]
		var row := i / 8
		f.floor_at = 285. + row * row_h
		f.stand(0., 0.)
		var clock := 0.
		var until := float(arg("from", "1.4")) + every * i
		var dt := 1. / 60.
		while clock < until:
			drive(f, mode, clock)
			if "wind" in f:
				f.wind = Vector2(-150. - f.gait.v * f.size * .8, 0.)
			f.advance(dt)
			clock += dt
		# Pan so the planted feet can be compared between frames.
		f.position.x = 100. + (i % 8) * 200. - (f.place() if arg("follow", "1") == "1" else 0.)
		var warm := float(arg("warm", "0"))
		f.material_.set_shader_parameter("lamp_key", Vector4(-.75, .35, 0., warm))
		root.add_child(f)
		var line := ColorRect.new()
		line.position = Vector2((i % 8) * 200. + 4., 285. + row * row_h)
		line.size = Vector2(192., 1.)
		line.color = Color("#2a3a9b")
		root.add_child(line)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arg("out", "user://sheet.png"))
	quit()

func drive(f: Figure, mode: String, t: float) -> void:
	match mode:
		"walk":
			f.gait.pace = float(arg("pace", "80"))
			f.gait.yaw = float(arg("yaw", ".25"))
		"run":
			f.gait.pace = 175.
			f.gait.run = 1.
			f.gait.yaw = .15
		"stop":
			f.gait.yaw = .25
			f.gait.pace = 80. if t < 1.6 else 0.
		"stand":
			f.gait.yaw = -.4 + 3.9 * clampf((t - float(arg("from", "1.4"))) / (float(arg("every", ".083")) * 24.), 0., 1.)
		"turn":
			f.gait.yaw = lerpf(.3, 2.8, smoothstep(1.2, 1.9, t))
