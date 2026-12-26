extends SceneTree
## Plays the level and saves frames. Arguments: out=prefix at=t1,t2,...
## shots=time:x:y;... view=x,y,zoom size=1600x900
const Handoff := preload("res://src/level/handoff.gd")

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
	root.add_child(stage)
	var view := arg("view", "800,450,1").split(",")
	var zoom := float(view[2])
	var full := root.get_visible_rect().size
	var t := Transform2D(0., Vector2.ONE * zoom, 0., full * .5 - Vector2(float(view[0]), float(view[1])) * zoom)
	root.canvas_transform = t
	stage.shade.fit(Vector2(root.size))
	stage.shade.look(t, full)
	RenderingServer.global_shader_parameter_set("px", full.x / root.size.x / zoom)
	if arg("grain", "1") == "1":
		var top := CanvasLayer.new()
		var film := ColorRect.new()
		film.size = full
		var mat := ShaderMaterial.new()
		mat.shader = load("res://src/ui/film.gdshader")
		mat.set_shader_parameter("grain", load("res://art/grain.png"))
		mat.set_shader_parameter("zoom", zoom)
		var corner := t.affine_inverse() * Vector2.ZERO
		mat.set_shader_parameter("view", Vector4(corner.x, corner.y, full.x / zoom, full.y / zoom))
		film.material = mat
		top.add_child(film)
		root.add_child(top)
	stage.fact.connect(func(k: String, v: bool) -> void: print("%.2f %s %s" % [stage.clock, k, v]))
	stage.start()
	var shots := []
	for s in arg("shots", "").split(";", false):
		var q := s.split(":")
		shots.append([float(q[0]), Vector2(float(q[1]), float(q[2]))])
	var times := arg("at", "0").split(",")
	var n := 0
	for when in times:
		while stage.clock < float(when) - .0001:
			if not shots.is_empty() and stage.clock >= shots[0][0]:
				print("%.2f shot %s -> %s" % [stage.clock, shots[0][1], stage.shoot(shots[0][1])])
				shots.pop_front()
			stage.advance(1. / 60.)
		stage.present(Vector2.ZERO)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s%d.png" % [arg("out", "user://f"), n])
		n += 1
	quit()
