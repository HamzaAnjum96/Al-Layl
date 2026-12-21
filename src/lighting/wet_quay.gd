extends Node2D
## A shallow strip of reflected colour for this particular stretch of paving.
## No camera, physics, second cast or copy of the main framebuffer.
const Ink = preload("res://src/ink.gd")
const AREA := Rect2(-352.,610.,2304.,216.)
const RASTER := Vector2i(1472,138)
var _crowd
var _wharf
var _car
var _arch := 0.
var _sky := Color("364eaf")
var _silver := Color("818ade")
var _moon_x := 420.
var _harbor

var _strip := SubViewport.new()
var _wash := Ink.new()
var _figures: Array[Node2D] = []
var _foreground := Ink.new()
var _field


func setup(crowd, wharf, sedan, field) -> void:
	_field = field
	name = "WetQuay"
	_crowd = crowd
	_wharf = wharf
	_car = sedan
	var harbor = wharf.get_node_or_null("../../Waterfront/Harbor")
	if harbor:
		_harbor = harbor
		_sky = harbor.lapis
		_silver = harbor.haze
		_moon_x = harbor.moon.x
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
	# Reuse the five pose display lists and the small shared irradiance
	# texture. Clip and shade each costume in its real lane before ripples.
	for actor in crowd.actors:
		var layer := Node2D.new()
		var fill := ShaderMaterial.new()
		fill.shader = preload("res://src/lighting/bounce.gdshader")
		fill.set_shader_parameter("light_field", _field.texture)
		fill.set_shader_parameter("view", Vector3(_wash.position.x, _wash.position.y, 1. / _wash.scale.x))
		fill.set_shader_parameter("mirrored", true)
		layer.material = fill
		_wash.add_child(layer)
		layer.draw.connect(_mirror.bind(actor, layer))
		_figures.append(layer)
	_wash.add_child(_foreground)
	_foreground.draw.connect(_paint_foreground)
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
	surface.set_shader_parameter("extent",AREA.size)
	surface.set_shader_parameter("grain", ImageTexture.create_from_image(data))
	material = surface
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _draw() -> void:
	draw_texture_rect(_strip.get_texture(), AREA, false)


func reflect(clock: float, arch: float, lights: Array[Vector4]) -> void:
	_arch = arch
	if _harbor:
		_moon_x = _harbor.moon.x + _harbor.stars.position.x
	material.set_shader_parameter("clock", clock)
	for i in _figures.size():
		var actor = _crowd.actors[i]
		var layer := _figures[i]
		layer.visible = actor.visible and lights[i].w > 0.
		if not layer.visible:
			continue
		var edge: float = _crowd.floor_limit(actor)
		var fill := layer.material as ShaderMaterial
		fill.set_shader_parameter("exit_jamb", edge if is_finite(edge) else 9999.)
		fill.set_shader_parameter("source", lights[i])
		fill.set_shader_parameter("stance", actor.position)
		fill.set_shader_parameter("sleeve", actor.rig.sleeve_span(actor.transform))
		fill.set_shader_parameter("tie", actor.rig.tie_span(actor.transform))
		fill.set_shader_parameter("arch", arch)
		layer.queue_redraw()
	_foreground.queue_redraw()
	_wash.queue_redraw()
	_strip.render_target_update_mode = SubViewport.UPDATE_ONCE


## Reflected shins pick up the same headlamp beams as the figures above them.
func headlamps(a: Vector4, b: Vector4) -> void:
	for layer in _figures:
		if layer.visible:
			layer.material.set_shader_parameter("beam_a", a)
			layer.material.set_shader_parameter("beam_b", b)


func _streak(x: float, y: float, width: float, light: Color) -> void:
	# A diffuse halo surrounds a narrower blade of reflected light.
	_foreground.glow(Vector2(x,y),width*6.,Color(light,light.a*.78),1.)
	_foreground.g(Color(light,0.),light,[x-width,y-85,x+width,y-85,x+width*1.6,y+57,x-width*1.5,y+57])
	_foreground.g(Color(light,.16*light.a), Color(light,.63*light.a),
		[x-width*2.25,y-38,x-width*1.56,y-29,x-width*.85,y+48,x-width*1.74,y+48])
	_foreground.g(Color("fff7b9",light.a),Color(light,light.a*.52),
		[x-width*.38,y-28,x+width*.38,y-28,x+width*.6,y+53,x-width*.62,y+53])


# The pillars run from the back of the lane to the water's edge. Only
# their light centre is sharp. Uneven stone breaks them into slivers in
# the material, leaving the reflected ribs intact in deeper standing water.
func _pillar(at: Vector2, w: float, colour: Color, power: float) -> void:
	var x := at.x
	var front := 793.-.053*x
	var back := 628. if x<830. else 648.
	var veil := Color(colour, .74*power)
	var tip := Color(colour, .27*power)
	_wash.glow(at, w*3.4, Color(colour, .86*power), 1.55)
	_wash.g(tip, veil, [x-w*.42,back,x+w*.56,back,x+w*1.75,front,x-w*1.64,front])
	_wash.g(Color(colour,.51*power), Color("ffe79d",.93*power),
		[x-w*.32,back,x+w*.18,back,x+w*.49,front,x-w*.61,front])
	_wash.g(tip,Color("ffb04e",.64*power),
		[x+w*.44,back,x+w*.76,back+6.,x+w*1.41,front,x+w,front])
	_wash.g(tip,Color("ffb766",.47*power),
		[x-w*.8,back,x-w*.42,back+9.,x-w*.9,front,x-w*1.24,front])


func _reflected_lamp(lamp) -> void:
	# Compress the reflected silhouette around the contact line. A falling
	# lantern's reflection moves up toward the falling glass until it breaks.
	var y: float = lamp.floor_y + maxf(9.,lamp.floor_y-lamp.at.y)*.305
	var at := Vector2(lamp.at.x, y)
	var power: float = lamp.intensity()
	_pillar(at, 23.*lamp.scale.x, Color("ff7422"), power)
	_wash.draw_set_transform(at, -lamp.angle*.4, lamp.scale*Vector2(1.,-.52))
	_wash.p(Color("602136",.87*power),[-32,-23,-8,-41,7,-41,32,-23,18,29,0,50,-18,29])
	_wash.g(Color("ff9235",power), Color("fff197",power),[-25,-17,25,-17,14,26,-14,26])
	_wash.box(Color("ffefd0",power),-5,-16,10,41)
	for side in [-1.,1.]:
		_wash.l(Color("7c2833",power), [side*11,-17,side*7,25], 3.)
	_wash.box(Color("ffb447",power),-31,-24,62,4.)
	_wash.draw_set_transform(Vector2.ZERO)


func _reflected_windows() -> void:
	for pane in _wharf.panes:
		if not pane.visible or pane.broken:
			continue
		# Two paths. A narrow pillar at the physical source and a fainter
		# reflected fragment where the projected lattice meets the water.
		var base := Vector2(pane.position.x,701.)
		var tint := Color("ff8e30")
		var strength := .88+.075*sin(_wharf.clock*2.4 + base.x)
		_pillar(base, 9., tint, strength)
		_wash.g(Color("ffce65",strength), Color("fff1bc",strength),
			[base.x-7,684,base.x+7,684,base.x+6,700,base.x,709,base.x-6,700])
		var pool: Vector2 = pane.position + pane.projection + Vector2(-57,34)
		_pillar(pool, 11., tint, strength*.91)
		# The pointed window is upside down in the puddle. Leave its
		# near edge dark enough to separate from the glowing threshold.
		_wash.draw_set_transform(pool)
		_wash.g(Color("ffaf34",strength), Color("fff2b2",strength),
			[-9,-28,-8,6,0,14,8,6,9,-28])
		_wash.p(Color("8d3631",strength*.83),[-11,-29,-10,8,0,15,-6,5,-6,-28])
		_wash.box(Color("fff5cc",strength),-2,-25,5,26)
		_wash.draw_set_transform(Vector2.ZERO)


func _plane(line_y: float) -> Transform2D:
	return Transform2D(Vector2.RIGHT, Vector2(0.,-.39), Vector2(0.,1.39*line_y))


# Paint just the broad, high-contrast cuts in the reflection. The inverse
# scale goes on the *outside* of the transform to mirror the swing and the
# whole fall about a single fixed contact line in stage coordinates.
func _load_reflection(prop) -> void:
	var cargo: bool = prop.kind == "cargo"
	var floor_y: float = prop.floor_y + (67.*prop.scale.y if cargo else 0.)
	var mirror := _plane(floor_y)
	var power := clampf(_field.sample(prop.at).r * 1.7, 0., 1.)
	var gold := Color("5567aa").lerp(Color("ffb84e"), power)
	var oak := Color("33346b").lerp(Color("b05038"), power)
	_wash.draw_set_transform_matrix(mirror * prop.transform * prop.get_node("Body").transform)
	if cargo:
		_wash.p("211336",[-104,-60,-75,-68,102,-67,104,55,80,67,-104,67])
		_wash.g("7a3149","361736",[-102,-58,79,-58,79,65,-102,65])
		_wash.p(oak,[-103,39,37,-55,73,-55,-72,51])
		_wash.box(oak.lightened(.07),-103,47,181,14)
		_wash.box(oak.lightened(.15),-103,-58,181,9)
		_wash.star(gold,-15,1,18)
	else:
		_wash.p("411537",[-51,-19,51,-20,34,27,-34,27])
		_wash.box(gold,-51,-21,102,6)
		_wash.box("d16730",-37,16,74,7)
		for x in [-29,0,26]:
			_wash.dot(gold.darkened(.22),x,-24,13)
	_wash.draw_set_transform(Vector2.ZERO)


func _paint() -> void:
	# The distant sky, moon path and arcade are broad paint shapes. Only
	# the parts that can move or go out need their live silhouette.
	_wash.box("101738",-352,608,2304,222)
	_wash.g("101839",_sky,[-352,625,800,613,878,800,-352,824])
	_wash.g("131c49",_silver,[229,636,376,635,359,802,168,812])
	_wash.glow(Vector2(_moon_x,776),288.,_silver,.75)
	_wash.glow(Vector2(_moon_x,777),123.,"bdedff",1.3)
	_wash.g("2f477700","dcf7ff",[_moon_x-28,635,_moon_x+23,636,_moon_x+31,804,_moon_x-42,805])
	_wash.p("131a3cb8",[522,618,702,618,670,824,504,825])
	_wash.p(_sky.darkened(.21),[709,617,788,613,832,809,690,805])
	_wash.g("182249","343461",[816,616,1130,624,1084,805,779,809])
	_wash.g("120f31","574974",[1394,622,1952,605,1952,756,1351,790])
	_wash.glow(Vector2(1235,697),234., Color(1.,.35,.15,_arch),.74)
	_wash.g(Color("ffcb66",_arch),Color("a93431",_arch),
		[1161,635,1344,635,1361,757,1104,773])
	_reflected_windows()
	for light in _wharf.loads:
		if not light.visible or light.smashed:
			continue
		if light.kind != "lamp":
			_load_reflection(light)
			continue
		_reflected_lamp(light)
	for jar in _wharf.jars:
		if jar.broken or not jar.visible:
			continue
		_wash.draw_set_transform(jar.position,0.,jar.scale*Vector2(1.,-.49))
		_wash.fill_shape(jar.contour(), Color("6d2640" if jar.glaze else "0b1542"))
		var warm := clampf(_field.sample(jar.position - Vector2(0, 23)).r * 1.5, 0., 1.)
		var edge := Color("eda45e") if jar.glaze else Color("78cddd")
		_wash.box(Color("405892").lerp(edge, warm),-27,-50,54,6)
		_wash.draw_set_transform(Vector2.ZERO)


func _paint_foreground() -> void:
	var staff = _crowd.staff
	if staff.visible:
		_foreground.draw_set_transform_matrix(_plane(staff.floor_y) * staff.transform)
		_foreground.box("101334",-2.3,-199.,4.6,200.)
		_foreground.p("758cc4",[-7,-196,0,-222,7,-196,0,-186])
		_foreground.draw_set_transform(Vector2.ZERO)
	if _car.visible:
		var at: Vector2 = _car.position
		_car.draw_reflection(_foreground,Transform2D(Vector2.RIGHT*_car.scale.x,Vector2(0.,-.55)*_car.scale.y,at))
		for i in _car.LIGHTS.size():
			if _car.headlight_lit(i):
				var lens: Vector2 = _car.headlight_at(i)
				_streak(lens.x, at.y+.55*(at.y-lens.y), 13., Color(1.,.65,.22,.91))
		_streak(at.x+346.*_car.scale.x,at.y+32.,10.,Color(1.,.06,.04,.32 if _car.disabled else .86))


func _mirror(actor, canvas: Node2D) -> void:
	var mirrored := Transform2D(Vector2(actor.scale.x*actor.rig.scale.x,0.),
		Vector2(.013,-.39)*actor.scale.y,actor.position)
	actor.rig.draw_costume(canvas,mirrored)
	# Include the seal with its carrier, including the fall, retrieval
	# and clipping at the arch. The contact line stays on that lane.
	var post = _crowd.post
	if _crowd.torn.visible and actor.role == _crowd.carrier:
		_crowd.torn.paint_pieces(canvas, _plane(_crowd.torn.deck), true)
	elif post.visible and actor.role == _crowd.carrier:
		canvas.draw_set_transform_matrix(_plane(actor.position.y) * post.transform)
		# A face-up page hides its own image in the film of water.
		canvas.draw_texture_rect(post.SEAL,Rect2(-23.,-14.,46.,29.),false,
			Color(post.paper_tint, 1. - post.pitch))
		canvas.draw_set_transform(Vector2.ZERO)
