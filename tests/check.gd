extends SceneTree
const Lane = preload("res://src/lane.gd")
var failures := 0
func check(ok:bool, what:String) -> void:
	if not ok:
		push_error(what)
		failures += 1

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var game = load("res://street.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	check(game.view.street.mesh != null, "Street depth mesh loaded")
	if game.view.street.mesh != null:
		var arrays: Array = game.view.street.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var texcoords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var worst := 0.0
		for i in range(0,points.size(),31):
			var p := points[i]
			var projected: Vector2 = game.view.uv(Vector2(p.x,-p.z),p.y)
			var offset := (texcoords[i]-Vector2(.5,.5))*Vector2(19.2,-38.4)
			worst = maxf(worst, projected.distance_to(offset))
		check(worst < .001,"Street UV alignment (m): %s" % worst)
	for pos in [Vector2.ZERO,Lane.TIMBER,Lane.GATE,Lane.WELL]:
		check(game.view.floor_at(game.view.screen(pos)).distance_to(pos)<.001, "Camera projection round trip")
	for vec in [Vector2.UP,Vector2.LEFT,Vector2(1,1)]:
		var xy: Vector2 = game.view.screen(Lane.direction(vec))-game.view.screen(Vector2.ZERO)
		check(xy.normalized().dot(vec.normalized())>.999,"Move along screen axes")
	var t := InputEventScreenTouch.new()
	t.position = Vector2(49,210)
	t.pressed = true
	game._input(t)
	var drag := InputEventScreenDrag.new()
	drag.position = t.position+Vector2(0,-100)
	game._input(drag)
	var origin: Vector2 = game.focus
	for i in 24: game._process(1./60)
	check(game.focus.distance_to(origin)>.95,"Drag moved player")
	t.pressed = false
	game._input(t)
	for i in 15:game._process(1./60)
	check(game.velocity.is_zero_approx(),"Finger release stopped player")
	check(Lane.limit(Lane.WELL).distance_to(Lane.WELL)>1.4,"Well blocks movement")
	game.change_light()
	for i in 90:game._process(1./60)
	check(game.view.tone>.99,"Dusk reached night")
	print("Street checks failed: ",failures)
	quit(int(failures>0))
