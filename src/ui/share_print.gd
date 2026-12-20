extends "res://src/ui/drawing.gd"
## Make a clean print, never a screenshot. The only inputs are public
## contract copy, the grade and the city artwork. No save data or EXIF.
const Plates := preload("res://src/ui/solution_plates.gd")
const FORMAT := Vector2i(1200, 900)
const BUTTON := Rect2(925, 32, 239, 90)
var city := ""
var heading := ""
var solution := ""
var grade := ""


func _draw() -> void:
	box(DARK, 0, 0, FORMAT.x, FORMAT.y)
	g("1e2243", "0a0c24", [0,0, 1200,0, 1200,900, 0,900])
	panel(Rect2(22, 22, 1156, 856), 31., Color("0c0d24"), BRASS, 3.)
	panel(Rect2(31, 31, 1138, 838), 27., Color("101229"), EDGE, 1.5)
	insignia(V(105, 102), .79, city, 0.)
	left("Al Layl", 184, 122, 64, CREAM)
	for x in [635., 1116.]:
		star(BRASS, x, 101, 7.)
	label("C O N T R A C T   C L O S E D", V(876, 112), 29, GOLD, FONT)
	var bounds := Rect2(63, 168, 1074, 448)
	panorama(bounds, city)
	draw_rect(bounds, GOLD, false, 2.)
	draw_rect(bounds.grow(6.), EDGE, false, 1.5)
	_fitted(heading, 81, 729, 74, CREAM, HEAD, 846.)
	_fitted(solution, 85, 805, 45, GOLD, FONT, 813.)
	Plates._stamp(self, V(1025, 742), 1.48, grade)


func render_file(host: Node, path: String) -> Error:
	var frame := SubViewport.new()
	frame.size = FORMAT
	frame.disable_3d = true
	frame.render_target_update_mode = SubViewport.UPDATE_ONCE
	host.add_child(frame)
	frame.add_child(self)
	await RenderingServer.frame_post_draw
	var picture := frame.get_texture().get_image()
	var err := ERR_CANT_CREATE if not picture or picture.is_empty() else picture.save_png(path)
	frame.queue_free()
	return err


# Godot's stock Android template declares .fileprovider with a files-path
# root. Grant access to this stream alone. The system chooser is the only
# sender and still requires the player to pick a recipient.
static func chooser(path: String) -> bool:
	if not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper"):
		return false
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var java = Engine.get_singleton("JavaClassWrapper")
	var intent = java.wrap("android.content.Intent")
	var provider = java.wrap("androidx.core.content.FileProvider")
	var file = java.wrap("java.io.File")
	if not activity or not intent or not file or not provider:
		return false
	var authority: String = activity.getPackageName() + ".fileprovider"
	var stream = provider.getUriForFile(activity, authority, file.File(ProjectSettings.globalize_path(path)))
	if not stream or java.get_exception():
		return false
	var send = intent.Intent()
	if not send:
		return false
	send.setAction("android.intent.action.SEND")
	send.setType("image/png")
	send.putExtra("android.intent.extra.STREAM", stream)
	send.addFlags(1) # FLAG_GRANT_READ_URI_PERMISSION
	var sheet = intent.createChooser(send, "Share Al Layl")
	if not sheet:
		return false
	activity.startActivity(sheet)
	return java.get_exception() == null
