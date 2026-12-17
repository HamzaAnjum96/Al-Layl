extends Node2D
var last_x := 0.

@onready var art = $Sedan
@onready var parked: Vector2 = art.position


func begin_round() -> void:
	art.reset()
	art.position = parked
	last_x = parked.x


func resolve_shot(at: Vector2) -> String:
	var local: Vector2 = art.transform.affine_inverse() * at
	var part: String = art.hit(local)
	if not part.is_empty():
		art.damage(local, part)
	return "headlight" if part == "lamp" else part


func simulate(dt: float, clock: float) -> void:
	art.update_scene(clock, (art.position.x - last_x) / maxf(dt, .001))
	last_x = art.position.x
