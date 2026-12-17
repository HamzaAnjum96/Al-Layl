extends Node2D
## A shallow strip of reflected colour for this particular stretch of paving.
## No camera, physics, second cast or copy of the main framebuffer.
const Ink = preload("res://src/ink.gd")
const AREA := Rect2(0.,610.,1600.,200.)
const RASTER := Vector2i(1024,128)
var _crowd
var _wharf
var _car
var _arch := 0.
var _strip := SubViewport.new()
var _wash := Ink.new()
var _threshold := Control.new()
var _passing := Node2D.new()


func setup(crowd, wharf, sedan) -> void:
	name = "WetQuay"
	_crowd = crowd
	_wharf = wharf
	_car = sedan
	_strip.name = "ReflectedInks"
	_strip.size = RASTER
	_strip.disable_3d = true
	_strip.gui_disable_input = true
	_strip.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_strip.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_strip)
	_wash.scale = Vector2(RASTER) / AREA.size
	_wash.position = -AREA.position * _wash.scale
	_strip.add_child(_wash)
	_wash.draw.connect(_paint)
	# Keep the mirrored trailing foot on the same side of the jamb as
	# the real one. Clip this costume only, leaving the other lanes free.
	_threshold.clip_contents = true
	_threshold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wash.add_child(_threshold)
	_threshold.add_child(_passing)
	_passing.draw.connect(_paint_passing)
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://src/lighting/puddles.gdshader")
	# Three uncorrelated channels of tileable data. Linear filtering between
	# samples gives soft falloffs even when looking through the 4× scope.
	var data := Image.create(64,64,false,Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1093
	for y in 64:
		for x in 64:
			data.set_pixel(x,y,Color(rng.randf(),rng.randf(),rng.randf()))
	surface.set_shader_parameter("grain", ImageTexture.create_from_image(data))
	material = surface
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _draw() -> void:
	draw_texture_rect(_strip.get_texture(), AREA, false)


func reflect(clock: float, arch: float) -> void:
	_arch = arch
	material.set_shader_parameter("clock", clock)
	_threshold.hide()
	for actor in _crowd.actors:
		var edge: float = _crowd.floor_limit(actor)
		if actor.visible and is_finite(edge):
			_threshold.size = Vector2(edge, AREA.end.y)
			_threshold.show()
			_passing.modulate = Color("6571ac").lerp(Color.WHITE,_crowd.outdoors(actor))
			_passing.queue_redraw()
			break
	_wash.queue_redraw()
	_strip.render_target_update_mode = SubViewport.UPDATE_ONCE


func _streak(x: float, y: float, width: float, light: Color) -> void:
	# A diffuse halo surrounds a narrower blade of reflected light.
	_wash.glow(Vector2(x,y),width*6.,Color(light,light.a*.78),1.)
	_wash.g(Color(light,0.),light,[x-width,y-85,x+width,y-85,x+width*1.6,y+57,x-width*1.5,y+57])
	_wash.g(Color(light,.16), Color(light,.63),
		[x-width*2.25,y-38,x-width*1.56,y-29,x-width*.85,y+48,x-width*1.74,y+48])
	_wash.g(Color("fff7b9",light.a),Color(light,light.a*.52),
		[x-width*.38,y-28,x+width*.38,y-28,x+width*.6,y+53,x-width*.62,y+53])


func _paint() -> void:
	# The distant sky, moon path and arcade are broad paint shapes. Only
	# the parts that can move or go out need their live silhouette.
	_wash.box("101738",-10,608,1620,210)
	_wash.g("17284c","467caa",[0,625,800,613,878,800,0,811])
	_wash.g("112253","4d9ab5",[229,636,376,635,359,802,168,812])
	_wash.glow(Vector2(433,767),233.,"9fdfffda",.75)
	_wash.p("131a3cb8",[522,618,702,618,670,824,504,825])
	_wash.p("344b88",[709,617,788,613,832,809,690,805])
	_wash.g("182249","343461",[816,616,1130,624,1084,805,779,809])
	_wash.g("120f31","574974",[1394,622,1604,605,1604,756,1351,790])
	_wash.glow(Vector2(1235,697),234., Color(1.,.35,.15,_arch),.74)
	_wash.g(Color("ffcb66",_arch),Color("df4d33",_arch),
		[1161,635,1344,635,1361,757,1104,773])
	for x in [1190.,1226.,1287.]:
		_wash.box(Color("ffeb92",.62*_arch),x,651,16,95)
	for light in _wharf.loads:
		if light.kind != "lamp" or not light.visible or light.smashed:
			continue
		var y: float = light.floor_y + maxf(9., light.floor_y-light.at.y)*.31
		_streak(light.at.x, y, 24.*light.scale.x, Color(1.,.49,.12,light.intensity()))
	for jar in _wharf.jars:
		if jar.broken or not jar.visible:
			continue
		_wash.draw_set_transform(jar.position,0.,jar.scale*Vector2(1.,-.49))
		_wash.fill_shape(jar.contour(), Color("6d2640" if jar.glaze else "0b1542"))
		_wash.box("eda45e" if jar.glaze else "518db4",-27,-50,54,6)
		_wash.draw_set_transform(Vector2.ZERO)
	for actor in _crowd.actors:
		if actor.visible and is_inf(_crowd.floor_limit(actor)) and _crowd.outdoors(actor) > 0.:
			_mirror(actor,_wash)
	if _car.visible:
		var at: Vector2 = _car.position
		_car.draw_reflection(_wash,Transform2D(Vector2.RIGHT*_car.scale.x,Vector2(0.,-.55)*_car.scale.y,at))
		for i in _car.LIGHTS.size():
			if _car.headlight_lit(i):
				_streak(at.x+_car.LIGHTS[i].x*_car.scale.x, at.y+37., 13., Color(1.,.65,.22,.91))
		_streak(at.x+346.*_car.scale.x,at.y+32.,10.,Color(1.,.06,.04,.32 if _car.disabled else .86))


func _paint_passing() -> void:
	for actor in _crowd.actors:
		if actor.visible and is_finite(_crowd.floor_limit(actor)):
			_mirror(actor,_passing)


func _mirror(actor, canvas: Node2D) -> void:
	var mirrored := Transform2D(Vector2(actor.scale.x*actor.rig.scale.x,0.),
		Vector2(.013,-.39)*actor.scale.y,actor.position)
	actor.rig.draw_costume(canvas,mirrored)
