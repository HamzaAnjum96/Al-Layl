extends SceneTree
## Everyone, large, from several sides. Arguments: out=, who=, warm=, moon=, yaws=, zoom=, up=, grip= (hands held out)
const Figure := preload("res://src/cast/figure.gd")

func _initialize() -> void:
	run.call_deferred()

func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return other

func run() -> void:
	root.content_scale_size = root.size / 2
	RenderingServer.global_shader_parameter_set("px", .5 / float(arg("zoom", "2")))
	var warm := float(arg("warm", "0"))
	var back := ColorRect.new()
	back.size = Vector2(root.size)
	back.color = Color("#e98a48") if warm > .5 else Color("#5b6bd2")
	root.add_child(back)
	var holder := Node2D.new()
	holder.scale = Vector2.ONE * float(arg("zoom", "2"))
	holder.position.y = -float(arg("up", "0"))
	root.add_child(holder)
	var who := arg("who", "server").split(",")
	var yaws := []
	for y in arg("yaws", "0.12,.55,1.57,2.5,3.02").split(","):
		yaws.append(float(y))
	var n := 0
	for kind in who:
		for yaw in yaws:
			var f: Figure = load("res://src/cast/%s.gd" % kind).new()
			f.floor_at = 420.
			f.stand(0., yaw)
			f.breeze = .5
			for i in 60:
				if "wind" in f:
					f.wind = Vector2(-150., -6.)
				if f.seat > 0.:
					f.act.hip = Vector3(-1., -31., 0.)
					f.act.pelvis = Vector3(0., -.12, 0.)
					if i == 0:
						f.gait.left.x += 19.
						f.gait.right.x += 32.
				if arg("grip", "") != "":
					for h in 2:
						f.act.grips[h] = int(arg("grip", "0"))
					f.hold = Vector2.ONE
					f.act.hands[0] = Vector3(20., -9., 3.)
					f.act.hands[1] = Vector3(12., -19., -3.)
				f.advance(1. / 60.)
			f.position.x = 90. + n * 152.
			f.light(Vector2(-.75, .35), warm, float(arg("moon", "1")))
			holder.add_child(f)
			n += 1
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arg("out", "user://line.png"))
	quit()
