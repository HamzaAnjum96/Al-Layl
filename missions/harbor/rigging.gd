extends Node2D
@onready var art = $Wharf


func begin_round() -> void:
	art.reset()


func resolve_shot(at: Vector2) -> String:
	return art.strike(at)


func simulate(dt: float, clock: float) -> void:
	art.update_scene(dt, clock)
