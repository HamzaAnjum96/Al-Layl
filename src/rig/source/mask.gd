extends SceneTree
## Run this after tailor.py. Keeping a packed opacity map avoids GPU readbacks
## on phones and keeps hit testing identical in server and UI tests.
func _initialize() -> void:
	var alpha := BitMap.new()
	var art := Image.new()
	var png := FileAccess.get_file_as_bytes("res://src/rig/wardrobe.png")
	if art.load_png_from_buffer(png) != OK:
		quit(1)
		return
	alpha.create_from_image_alpha(art, .2)
	quit(ResourceSaver.save(alpha,"res://src/rig/wardrobe.res",ResourceSaver.FLAG_COMPRESS))
