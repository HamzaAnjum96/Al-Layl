extends Node2D
## Two pages slip from the fold on the first direct strike. Each catches
## the wind on a different tack. The wet edges stick where they touch down.
const Breeze = preload("res://src/air/breeze.gd")
const Cuts = preload("res://missions/new_york/sidewalk_shapes.gd")
const Wet = preload("res://missions/new_york/sidewalk.gdshader")
const LAND := [1.22, 2.08]
var page: Cuts
var sheet: int
var start: Vector2
var born := -1.
var _age := -1.
var center: Vector2
var mesh := PackedVector2Array()


func _init(n: int) -> void:
	sheet = n
	page = Cuts.new(Cuts.READER, n)
	mesh.resize(page.vertices[Cuts.OBJECT].size())
	for reflected in [true, false]:
		var surface := Node2D.new()
		var mat := ShaderMaterial.new()
		mat.shader = Wet
		mat.set_shader_parameter("reflection", reflected)
		surface.material = mat
		add_child(surface)
		surface.draw.connect(_ink.bind(surface))
	reset()


func _ink(surface: Node2D) -> void:
	RenderingServer.canvas_item_add_triangle_array(
		surface.get_canvas_item(), page.index, mesh, page.tint, page.edges
	)


func reset() -> void:
	born = -1.
	_age = -1.
	hide()


func hit(at: Vector2) -> bool:
	if not visible or center.distance_squared_to(at) > 25. * 25.:
		return false
	var ids := page.index
	for i in range(0, ids.size(), 3):
		if Geometry2D.point_is_inside_triangle(at, mesh[ids[i]], mesh[ids[i + 1]], mesh[ids[i + 2]]):
			return true
	return false


func present(t: float, ground: float, incident, flash: float) -> void:
	if born < 0. or t <= born:
		return
	var age := minf(t - born, LAND[sheet])
	var moved := age != _age
	if moved:
		_age = age
		_curl(age, ground)
	var key: Color = incident.sample(center)
	for surface in get_children():
		surface.material.set_shader_parameter("floor_y", ground)
		surface.material.set_shader_parameter("clock", t)
		surface.material.set_shader_parameter("prop", key)
		surface.material.set_shader_parameter("flash", flash)
		if moved:
			surface.queue_redraw()
	show()


func _curl(age: float, ground: float) -> void:
	var u: float = age / LAND[sheet]
	var press := smoothstep(.72, 1., u)
	var cross := Breeze.displacement(born + age, age, start.x)
	var lift := 34. if sheet == 0 else 64.
	var kick := 41. if sheet == 0 else -32.
	var phase := 12. * age + 2.8 * sheet
	var flutter := sin(PI * u)
	center = start.lerp(Vector2(start.x, ground - 2.), u * u)
	center.x += cross * 71. + kick * (1. - exp(-5. * age)) + 11. * flutter * sin(phase * .57)
	center.y -= lift * 6.75 * u * (1. - u) * (1. - u) + 8. * flutter * sin(phase)
	var angle := .05 + (1. - press) * (.91 * sin(phase * .61) - .12)
	var slope := lerpf(.78 * cos(phase), .15, press)
	var spread := smoothstep(0., .094, age)
	var original := page.vertices[Cuts.OBJECT]
	for i in original.size():
		var pt := original[i]
		var roll := sin(phase - pt.x * .14)
		pt.y = pt.y * slope + (3.6 - 3.3 * press) * roll
		pt.x *= 1. - .14 * (1. - press) * cos(phase)
		pt = center + pt.rotated(angle) * spread
		pt.y = minf(pt.y, ground)
		mesh[i] = pt
