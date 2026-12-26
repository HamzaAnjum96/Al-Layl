extends SceneTree
## Saves a run of frames for a film. Arguments: out=folder from= to= fps=
## shots=time:x:y;... view=t:x,y,zoom;t:x,y,zoom scope=1
const Handoff := preload("res://src/level/handoff.gd")
const Print := preload("res://src/view/print.gd")

func _initialize() -> void:
	run.call_deferred()

func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return other

func run() -> void:
	root.content_scale_size = Vector2i(1600, 900)
	var stage := Handoff.new()
	var frame := Print.new(stage)
	root.add_child(frame)
	var full := root.get_visible_rect().size
	frame.fit(Vector2(root.size), full)
	var keys := []
	for k in arg("view", "0:800,450,1").split(";", false):
		var q := k.split(":")
		var v := q[1].split(",")
		keys.append([float(q[0]), Vector3(float(v[0]), float(v[1]), float(v[2]))])
	stage.start()
	var shots := []
	for s in arg("shots", "").split(";", false):
		var q := s.split(":")
		shots.append([float(q[0]), Vector2(float(q[1]), float(q[2]))])
	var fps := float(arg("fps", "30"))
	var n := int(round(float(arg("from", "0")) * fps))
	var last := int(round(float(arg("to", "4")) * fps))
	while n < last:
		var when := n / fps
		while stage.clock < when - .0001:
			if not shots.is_empty() and stage.clock >= shots[0][0]:
				stage.shoot(shots[0][1])
				shots.pop_front()
			stage.advance(1. / 60.)
		var v: Vector3 = keys[0][1]
		for i in keys.size() - 1:
			if when > keys[i][0]:
				v = (keys[i][1] as Vector3).lerp(keys[i + 1][1], smoothstep(0., 1., clampf((when - keys[i][0]) / (keys[i + 1][0] - keys[i][0]), 0., 1.)))
		frame.look(Transform2D(0., Vector2.ONE * v.z, 0., full * .5 - Vector2(v.x, v.y) * v.z), v.z)
		if arg("scope", "0") == "1":
			frame.scope(full * .5, lerpf(980., 617., smoothstep(1.05, 2., v.z)), smoothstep(1.05, 1.5, v.z))
		stage.present(Vector2.ZERO)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [arg("out", "user://"), n], .93)
		n += 1
	quit()
