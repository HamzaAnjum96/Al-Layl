extends SceneTree
## Draws the set and saves it. Arguments: out=path size=1600x900 zoom=1 at=800,450
const Town := preload("res://src/set/town.gd")
const Paper := preload("res://src/paint/paper.gd")
const Sheet := preload("res://src/paint/sheet.gd")

func _initialize() -> void:
	run.call_deferred()

func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return other

func run() -> void:
	var size := arg("size", "1600x900").split("x")
	var view := Vector2(float(size[0]), float(size[1]))
	root.content_scale_size = Vector2i(1600, 900)
	var town := Town.new()
	root.add_child(town)
	for q in [["pot", 30., 747., 90., 156.], ["pot", 104., 747., 66., 94.]]:
		var pot := Sheet.new(load("res://src/set/cafe.gd").pot(q[3], q[4]))
		pot.position = Vector2(q[1], q[2])
		town.yard.add_child(pot)
	var zoom := float(arg("zoom", "1"))
	var at := arg("at", "800,450").split(",")
	town.scale = Vector2.ONE * zoom
	town.position = Vector2(800., 450.) - Vector2(float(at[0]), float(at[1])) * zoom
	var lamps := arg("lamps", "1,1,1,1").split(",")
	RenderingServer.global_shader_parameter_set("lamps", Vector4(float(lamps[0]), float(lamps[1]), float(lamps[2]), float(lamps[3])))
	RenderingServer.global_shader_parameter_set("lantern_at", Vector4(78., 435., 190., 0.))
	RenderingServer.global_shader_parameter_set("hall_at", Vector4(1165., 110., 420., 0.))
	RenderingServer.global_shader_parameter_set("px", 1. / zoom)
	var none := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	RenderingServer.global_shader_parameter_set("shade_mask", ImageTexture.create_from_image(none))
	if arg("grain", "1") == "1":
		var film := ColorRect.new()
		film.size = Vector2(1600., 900.)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://src/ui/film.gdshader")
		mat.set_shader_parameter("grain", load("res://art/grain.png"))
		mat.set_shader_parameter("zoom", zoom)
		var corner := town.get_transform().affine_inverse() * Vector2.ZERO
		mat.set_shader_parameter("view", Vector4(corner.x, corner.y, 1600. / zoom, 900. / zoom))
		film.material = mat
		root.add_child(film)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arg("out", "user://look.png"))
	quit()
