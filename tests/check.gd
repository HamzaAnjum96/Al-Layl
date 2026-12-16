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
			var offset := (texcoords[i]-Vector2(.5,.5))*Vector2(26.4,-52.8)
			worst = maxf(worst, projected.distance_to(offset))
		check(worst < .001,"Street UV alignment (m): %s" % worst)
	for pos in [Vector2.ZERO,Lane.ARCH,Lane.HOUSE,Vector2(-6.,-8.)]:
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
	var field = game.lane
	check(field.shapes.size()>=40, "Blender collision layout loaded")
	check(field.walk(Vector2(-2.88,1.0),Vector2(0,5)).y<4., "House blocks entry")
	var exit: Vector2 = field.walk(Lane.ARCH-Vector2(0,2),Vector2(0,4))
	check(exit.distance_to(Lane.ARCH+Vector2(0,2))<.01,"Arch opening stays clear")
	for side in [-1,1]:
		var start := Lane.ARCH+Vector2(side*1.457,-2).rotated(-.144)
		var travel := Vector2(0,4).rotated(-.144)
		check(field.walk(start,travel).distance_to(start)<1.25, "Solid arch pier")
	check(field.walk(Vector2(-.87,1), Vector2(0,2.2)).y<2.6, "Thin canopy pole")
	check(field.walk(Vector2(-6.92,3.746),Vector2(2,0)).x<=-6.44, "Palm trunk")
	check(field.walk(Vector2(3.7,.619),Vector2(3,0)).x<4.7, "Broken column")
	check(field.walk(Vector2(-.72,-9.85),Vector2(0,2.75)).y< -9., "Tilted carved slab")
	# The sand reaches the three lowest wall caps. One is also beside a column.
	for spot in [Vector2(7.3363,-6.198),Vector2(-3.6235,-9.9108)]:
		var end:Vector2 = field.walk(spot+Vector2(0,.27),Vector2(0,-.54))
		check(end.distance_to(spot+Vector2(0,-.27))<.002,"Low stone at %s is traversable" % spot)
	var approach: Vector2 = field.walk(Vector2(-5.18,-10.24),Vector2(0,1.35))
	check(approach.y > -9.85 and approach.distance_to(Vector2(-5.38,-8.97))>=.811,"Step over buried stone but stop at its column")
	var slide: Vector2 = field.walk(Vector2(.9,5.2),Vector2(-1.65,2.1))
	check(slide.x>.75 and slide.y>7.1,"Slide along house")
	check(field.height(Vector2(-4.12,-2.68))>.4,"Sand drifts rise around ruins")
	check(not field.sandy(Vector2(-2.97,2.3)),"No tracks on rug")
	check(game.traces.last_step>0 and game.traces.prints[0].visible,"Walking leaves a print")
	check(game.traces.motes[0].visible,"Stopping lifts sand")
	var shadow = game.traces.shade.material_override
	var day_crown: Vector2 = shadow.get_shader_parameter("crown")
	var button: Vector2 = game.toggle.get_global_rect().get_center()
	touch(button,true)
	touch(button,false,0,true)
	check(not game.night and game.pad.id==-1,"Cancelled phase touch leaves controls alone")
	touch(button,true)
	touch(button+Vector2(0,-126),false)
	check(not game.night, "Slide off cancels")
	touch(Vector2(51,254),true,0)
	tap_phase()
	check(game.night and game.toggle.text=="Daybreak" and game.pad.id==0,"Second finger switches to night exactly once")
	touch(Vector2(51,254),false,0,true)
	for i in 90:game._process(1./60)
	check(game.view.tone>.99,"Dusk reached night")
	var night_crown: Vector2 = shadow.get_shader_parameter("crown")
	check(day_crown.distance_to(night_crown)>1.0,"Moonlight turns the shadow")
	for i in 220: game._process(1./60)
	check(not game.traces.prints[0].visible,"Footprints fade")
	check(not game.traces.motes[0].visible,"Dust settles")
	tap_phase()
	for i in 90:game._process(1./60)
	check(not game.night and game.view.tone<.01 and game.toggle.text=="Nightfall","Touch returns to day")
	game.focus=Vector2(-2.0,9.65)
	for i in 12: game._process(1./60)
	check(game.marker.modulate.a>.95,"Locator behind the house")
	game.focus=Vector2(.30,.53)
	for i in 12: game._process(1./60)
	check(game.marker.modulate.a<.05,"Locator hidden in open sand")
	test_sand(game)
	stress_walk(field)
	print("Street checks failed: ",failures)
	quit(int(failures>0))

# Hold movement into angled walls, clustered props and tight map corners. A
# stationary character should never need a second collision correction.
func stress_walk(field: Lane) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 551
	var p := Vector2(0.,-.69)
	var worst := 0.
	for path in 230:
		var velocity := Vector2.RIGHT.rotated(rng.randf_range(0,TAU))*.216
		for frame in 70:
			p = field.walk(p,velocity)
			worst = maxf(worst, field.limit(p).distance_to(p))
	print("16,100 movement samples, largest secondary correction (m): ", worst)
	check(worst<.001,"No wall penetration or jitter in tight corners")

func touch(pixel: Vector2, down: bool, finger := 0, cancelled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = pixel
	event.index = finger
	event.pressed = down
	event.canceled = cancelled
	root.push_input(event,true)

func tap_phase() -> void:
	var centre: Vector2 = root.get_node("AlLayl").toggle.get_global_rect().get_center()
	touch(centre,true,1)
	touch(centre+Vector2(3,2),false,1)

func test_sand(game) -> void:
	var field = game.lane
	var origin := Vector2(.5,-1.35)
	game.focus = origin
	game.velocity = Vector2.ZERO
	game.view.follow(origin,0.,Vector2.ZERO,true)
	var dest := Vector2(4.11,-2.45)
	var pixel: Vector2 = game.view.screen(dest,field.height(dest))
	touch(pixel,true)
	touch(pixel,false)
	for i in 95:game._process(1./60)
	check(game.focus.distance_to(dest)<.05, "Sand tap reaches world destination")
	for path in [[Vector2(-2.95,2.38),Vector2(-3.,10.6)], [Vector2(3.35,-7.5),Vector2(3.35,-3.8)], [Vector2(1.,-4.),Vector2(7.,-18.)], [Vector2(1.9,2.), Vector2(-9.,20.)]]:
		var start: Vector2 = path[0]
		var goal: Vector2 = path[1]
		game.route.plan(start,goal)
		var pos := start
		for i in 700:
			if game.route.points.is_empty():break
			pos = game.route.advance(pos,.025)
		print("Sand route ",start," to ",goal," arrived at ",pos)
		check(pos.distance_to(goal)<.08,"Clear route to %s" % goal)
	var dune := Vector2(6.3,-15.6)
	game.view.follow(dune,0.,Vector2.ZERO,true)
	check(game.view.sand_at(game.view.screen(dune,field.height(dune))).distance_to(dune)<.01,"Tap projection on raised dune")
	touch(game.view.screen(dune,field.height(dune)),true)
	touch(game.view.screen(dune,field.height(dune)),false)
	touch(Vector2(11,133),true)
	check(game.route.points.is_empty(),"A new finger gesture cancels tap travel")
	touch(Vector2(11,133),false,0,true)
