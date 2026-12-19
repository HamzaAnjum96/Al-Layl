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


func _ready() -> void:
	surface.shader = preload("res://missions/tokyo/asphalt.gdshader")
	surface.set_shader_parameter("grit", Grain.aggregate())
	material = surface
	reset()


func reset() -> void:
	_last = DRY
	lantern = 1.
	ramen = 1.
	blade = 1.
	direction = 1.
	lamps = Vector4.ONE
	surface.set_shader_parameter("alley", Vector4.ONE)
	surface.set_shader_parameter("head", Vector3.ONE)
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
	surface.set_shader_parameter("alley", glow)
	surface.set_shader_parameter("head", head)


func present(t: float, fixtures: Vector4, power: Vector3, train_x: float, bar: Vector2) -> void:
	# A carriage length maps onto fifteen narrow glass reflections in the
	# rear window, so the nearest coach can switch without a jump.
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


func strike(at: Vector2, t: float) -> String:
	if at.y < (720. if at.x < 540. else 765.):
		return ""
	if at.y > 779. and at.y < 788. and (at.x < 285. or at.x > 525.):
		return "metal"
	surface.set_shader_parameter("wake", _last)
	_last = Vector3(at.x, at.y, t)
	surface.set_shader_parameter("hit", _last)
	return "water"
