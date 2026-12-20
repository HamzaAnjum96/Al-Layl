extends Node2D
## The asphalt and light map share stage coordinates. Rain breaks up the
## reflections of the passing train and the lamps lining the approach.
const Grain := preload("res://missions/new_york/street_avenue.gd")
const DRY := Vector3(0., 0., -10.)
# Only the film below the curb needs a second image. The offscreen strip
# holds ink with no distortion or scenery. One sample in the road material
# bends the entire silhouette, including the gaps between arms and coat.
const MIRROR := Rect2(-352., 752., 2304., 216.)
var _strip := SubViewport.new()
var surface := ShaderMaterial.new()
var lantern := 1.
var ramen := 1.
var blade := 1.
var direction := 1.
var lamps := Vector4.ONE
var _last := DRY
var _gutter := Node2D.new()
var _marks := PackedVector3Array()
var _time := 0.
var _flow_until := -INF


func _ready() -> void:
	surface.shader = preload("res://missions/tokyo/asphalt.gdshader")
	surface.set_shader_parameter("grit", Grain.aggregate())
	_strip.name = "ReflectedCast"
	_strip.size = Vector2i(2048, 192)
	_strip.transparent_bg = true
	_strip.disable_3d = true
	_strip.gui_disable_input = true
	_strip.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_strip)
	var ratio := Vector2(_strip.size) / MIRROR.size
	_strip.canvas_transform = Transform2D(Vector2.RIGHT * ratio.x, Vector2.DOWN * ratio.y, -MIRROR.position * ratio)
	surface.set_shader_parameter("silhouettes", _strip.get_texture())
	surface.set_shader_parameter("mirror_bounds", Vector4(MIRROR.position.x, MIRROR.position.y, MIRROR.size.x, MIRROR.size.y))
	material = surface
	add_child(_gutter)
	_gutter.draw.connect(_draw_gutter)
	reset()


func reflect(ink: Node2D) -> void:
	_strip.add_child(ink)


func contacts(steps: PackedVector4Array) -> void:
	# Each pedestrian can leave two distinct contacts. At most one foot
	# per person is planted hard at walking pace, both during flight.
	var active := PackedVector4Array()
	for s in steps:
		if s.w > 0. and s.z < 1. and s.x >= MIRROR.position.x and s.x < MIRROR.end.x:
			active.append(s)
	surface.set_shader_parameter("step_count", active.size())
	if not active.is_empty():
		active.resize(8)
		surface.set_shader_parameter("footprints", active)
	_strip.render_target_update_mode = SubViewport.UPDATE_ONCE


func reset() -> void:
	surface.set_shader_parameter("flash", 0.)
	surface.set_shader_parameter("step_count", 0)
	_last = DRY
	_marks.clear()
	_gutter.queue_redraw()
	_flow_until = -INF
	lantern = 1.
	ramen = 1.
	blade = 1.
	direction = 1.
	lamps = Vector4.ONE
	surface.set_shader_parameter("alley", Vector4.ONE)
	surface.set_shader_parameter("side_lights", Vector4.ONE)
	surface.set_shader_parameter("head", Vector3.ONE)
	surface.set_shader_parameter("dark_panes", Vector3i.ZERO)
	surface.set_shader_parameter("hit", DRY)
	surface.set_shader_parameter("wake", DRY)


func _draw() -> void:
	# One extra strip leads into the alley. Its shader traces the kerbs
	# of the lane in world space, leaving the shopfronts and drain intact.
	draw_rect(Rect2(235, 694, 246, 26), Color.WHITE)
	draw_rect(Rect2(-355, 720, 895, 575), Color.WHITE)
	draw_rect(Rect2(540, 765, 1430, 530), Color.WHITE)


# Gather damage after each layer has advanced. The viaduct owns both
# headlights and the five paper lanterns down the lane.
func sources(rail, gallery, pole, district, kitchen) -> void:
	var storm = rail._bay.storm
	surface.set_shader_parameter("flash", storm.flash)
	if storm.flash > .001:
		var origin: Vector2 = storm.centre()
		surface.set_shader_parameter("cell_x", origin.x)
	lantern = pole.power
	ramen = kitchen.ramen
	blade = district.blade
	direction = rail.direction
	lamps = gallery._bulbs
	var glow := Vector4.ONE
	for i in 4:
		glow[i] = float(not rail._shops._broken.has(i))
	var pair: Vector2 = rail.headlights()
	var head := Vector3(pair.x, pair.y, float(not rail._shops._broken.has(4)))
	surface.set_shader_parameter("dark_panes", rail.lamps_out)
	var slot := 0 if rail._signal._stop else 1
	var light := Vector3(.94, .062, .036) if slot == 0 else Vector3(.23, .94, .46)
	if slot in rail._signal.broken:
		light = Vector3.ZERO
	surface.set_shader_parameter("beacon", light)
	# The bar sign has two independently breakable tubes. Three smaller
	# bulbs light the paving behind the crossing.
	var circuit: Dictionary = rail._shops._circuit
	var side_lights := Vector4(
		.56 * float(not circuit.has(0)) + .44 * float(not circuit.has(1)),
		float(not circuit.has(292)),
		float(not circuit.has(323)),
		float(not circuit.has(384))
	)
	surface.set_shader_parameter("side_lights", side_lights)
	surface.set_shader_parameter("alley", glow)
	surface.set_shader_parameter("head", head)
	var at: Vector2 = pole._at
	var axis := Vector2.from_angle(pole._angle)
	surface.set_shader_parameter("lantern", Vector4(at.x, at.y, axis.x, axis.y))
	var shop = rail._shops.bath
	surface.set_shader_parameter("bath", Vector2(float(is_inf(shop.cut)), 1. - shop.travel))
	var beams: Vector3 = district._lit_spots
	surface.set_shader_parameter("spots", beams)
	var source: Array = district.BACK.SPOTS
	var ends: Vector3 = Vector3(source[0], source[1], source[2]) - Vector3.ONE * district._sweep * 80.
	surface.set_shader_parameter("targets", ends)
	surface.set_shader_parameter("suite", district.bay_power(0))
	surface.set_shader_parameter("club", district.bay_power(1))
	surface.set_shader_parameter("laundry", district.bay_power(2))
	surface.set_shader_parameter("counter", kitchen.counter)
	var a: Vector2 = kitchen._seats[0].transform.x
	var b: Vector2 = kitchen._seats[1].transform.x
	surface.set_shader_parameter("seats", Vector4(a.x, a.y, b.x, b.y))


func present(t: float, fixtures: Vector4, train_x: float, bar: Vector2) -> void:
	if _time < _flow_until:
		_gutter.queue_redraw()
	_time = t
	surface.set_shader_parameter("seconds", t)
	surface.set_shader_parameter("fixtures", fixtures)
	surface.set_shader_parameter("signs", Vector3(lantern, ramen, blade))
	surface.set_shader_parameter("bar", bar)
	surface.set_shader_parameter("train", Vector2(train_x, direction))
	surface.set_shader_parameter("stairs", lamps)


func strike(at: Vector2, t: float) -> String:
	if at.y < 720.:
		# Only the wet opening. The trench, planters, people and stores
		# remain solid and keep their normal picking priority.
		var dy := at.y - 694.
		if dy < 0. or (at.y >= 713. and at.y <= 717. and at.x >= 318.):
			return ""
		if at.x < 319. - 2.53 * dy or at.x > minf(449., 395. + 2.32 * dy):
			return ""
	elif at.x >= 540. and at.y < 765.:
		return ""
	surface.set_shader_parameter("wake", _last)
	_last = Vector3(at.x, at.y, t)
	surface.set_shader_parameter("hit", _last)
	if at.y > 779. and at.y < 788. and (at.x < 308. or at.x > 564.):
		_marks.append(_last)
		_flow_until = t + .91
		_gutter.queue_redraw()
		return "metal"
	return "water"


func _draw_gutter() -> void:
	# An impact into a submerged grille throws droplets farther and leaves
	# a bright burr on the cast iron long after the water has settled.
	for cut in _marks:
		var at := Vector2(cut.x, cut.y)
		var grate := absf(fposmod(at.x, 341.) - 265.) < 25.
		var light := Color("ffbf7a") if at.x > 640. and at.x < 1350. else Color("9cbaff")
		_gutter.draw_line(at - Vector2(4., -1.2), at + Vector2(3., 1.2), light, .88, true)
		_gutter.draw_circle(at, 2.46, Color("060a1c"), true, -1., true)
		var age := _time - cut.z
		if age < 0. or age > .91:
			continue
		for j in 19 if grate else 9:
			var t := age - float(j % 6) * .02
			var duration := (.66 if grate else .41) - .18 * float((j * 13) % 19) / 19.
			if t < 0. or t > duration:
				continue
			var velocity := Vector2(float((j * 61) % 143) - 70., 272. * (t - duration))
			var p := at + t * velocity
			var tail := p - (velocity + Vector2(0., 272. * t)) * .018
			_gutter.draw_line(p, tail, Color(light, .93 * (1. - t / duration)), 1.15, true)
