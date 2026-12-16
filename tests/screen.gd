extends SceneTree
func _initialize() -> void:
	capture.call_deferred()

func capture() -> void:
	var game = load("res://street.tscn").instantiate()
	root.add_child(game)
	for stage in ["day","night"]:
		game.view.illuminate(float(stage=="night"))
		game.night = stage=="night"
		for f in range(4):
			await RenderingServer.frame_post_draw
		var img = root.get_texture().get_image()
		var err = img.save_png("res://build/"+stage+".png")
		if err!=OK:
			quit(1)
			return
		if stage == "day":
			game.change_light()
	quit()
