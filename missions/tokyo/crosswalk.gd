extends Node2D
## The asphalt and light map share stage coordinates. Only the surface normals
## move. The near taxi can stand between the reflected tram and its passengers.
const Grain := preload("res://missions/new_york/street_avenue.gd")
const DRY := Vector3(0., 0., -10.)
var taxi := preload("res://missions/tokyo/taxi.gd").new()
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
	material = surface
	add_child(_gutter)
	_gutter.draw.connect(_draw_gutter)
	reset()


func reset() -> void:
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
	surface.set_shader_parameter("head", Vector3.ONE)
	surface.set_shader_parameter("dark_panes", Vector3i.ZERO)
	surface.set_shader_parameter("hit", DRY)
	surface.set_shader_parameter("wake", DRY)
	taxi.reset()


func _draw() -> void:
	draw_rect(Rect2(-355, 720, 895, 575), Color.WHITE)
	draw_rect(Rect2(540, 765, 1430, 530), Color.WHITE)


# Gather damage after each layer has advanced. The viaduct owns both
# headlights and the five paper lanterns down the lane.
func sources(rail, gallery, pole, district, kitchen) -> void:
	lantern = pole.power
	ramen = kitchen.ramen
	blade = district.blade
	direction = rail.direction
	lamps = gallery._bulbs
	var glow := Vector4.ONE
	for i in 4:
		glow[i] = float(not rail._shops._broken.has(i))
	var dark: int = rail.coaches[0].dark
	var head := Vector3(
		float((dark & 1) == 0), float((dark & 2) == 0), float(not rail._shops._broken.has(4))
	)
	# Pack each coach's broken fluorescent tubes in one integer. Masks follow
	# the carriage across the entire junction and reset on a new service.
	var lamps_out := Vector3i.ZERO
	for coach in rail.coaches:
		for slot in coach.extinguished:
			var index: int = 6 if slot == 381 else coach.WINDOWS.find(slot)
			lamps_out[coach.serial] |= 1 << index
	surface.set_shader_parameter("dark_panes", lamps_out)
	var slot := 0 if rail._signal._stop else 1
	var light := Vector3(.94, .062, .036) if slot == 0 else Vector3(.23, .94, .46)
	if slot in rail._signal.broken:
		light = Vector3.ZERO
	surface.set_shader_parameter("beacon", light)
	surface.set_shader_parameter("alley", glow)
	surface.set_shader_parameter("head", head)
	taxi.spill(Vector3(glow.x, ramen, blade))
	surface.set_shader_parameter("counter", kitchen.counter)
	var a: Vector2 = kitchen._seats[0].transform.x
	var b: Vector2 = kitchen._seats[1].transform.x
	surface.set_shader_parameter("seats", Vector4(a.x, a.y, b.x, b.y))


func present(t: float, fixtures: Vector4, power: Vector3, train_x: float, bar: Vector2) -> void:
	if _time < _flow_until:
		_gutter.queue_redraw()
	_time = t
	# Map the closest carriage to the cab glass.
	var nearest := clampf(roundf((train_x - 185.) * direction / 452.), 0., 2.)
	taxi.present(t, train_x - direction * 452. * nearest, lantern)
	surface.set_shader_parameter("seconds", t)
	surface.set_shader_parameter("fixtures", fixtures)
	surface.set_shader_parameter("levels", power)
	surface.set_shader_parameter("signs", Vector3(lantern, ramen, blade))
	surface.set_shader_parameter("bar", bar)
	surface.set_shader_parameter("train", Vector2(train_x, direction))
	surface.set_shader_parameter("stairs", lamps)
	surface.set_shader_parameter("lights", taxi.lights)
	var ride := taxi._body.transform
	var cab := Vector4(
		(ride * Vector2(87., 734.)).y,
		(ride * Vector2(189., 734.)).y,
		taxi._blink.modulate.a,
		taxi.panic
	)
	surface.set_shader_parameter("cab", cab)
	surface.set_shader_parameter(
		"axles", Vector2(taxi.CENTERS[0].y + taxi._ride.x, taxi.CENTERS[1].y + taxi._ride.y)
	)


func strike(at: Vector2, t: float) -> String:
	if at.y < (720. if at.x < 540. else 765.):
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
