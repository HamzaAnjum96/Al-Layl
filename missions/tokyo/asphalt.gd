extends Node2D
## A shallow mirror under a broken film of water. Anchor every pool in
## street space so that panning over a parked car cannot drag the road.
const Grain := preload("res://missions/new_york/street_avenue.gd")
var surface := ShaderMaterial.new()


func _ready() -> void:
	surface.shader = preload("res://missions/tokyo/asphalt.gdshader")
	surface.set_shader_parameter("grit", Grain.aggregate())
	material = surface


func reset() -> void:
	surface.set_shader_parameter("hit", Vector3(0., 0., -10.))


func _draw() -> void:
	draw_rect(Rect2(-332, 626, 2272, 307), Color.WHITE)


func present(t: float, levels: Vector3, train_clock: float) -> void:
	surface.set_shader_parameter("seconds", t)
	surface.set_shader_parameter("levels", levels)
	surface.set_shader_parameter("train", train_clock)


func strike(at: Vector2, t: float) -> String:
	surface.set_shader_parameter("hit", Vector3(at.x, at.y, t))
	return "metal" if at.y > 675 and at.y < 688 else "water"
