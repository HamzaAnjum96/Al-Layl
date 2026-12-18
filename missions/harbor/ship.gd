extends Node2D
@onready var art = $Harbor


func begin_round() -> void:
	art.reset()


func resolve_shot(at: Vector2) -> String:
	if not art.boat_hit(at):
		return ""
	return art.strike(at)


func on_report(at: Vector2, _kind: String) -> void:
	art.alarm(at)


func render_world(clock: float, drift: Vector2) -> void:
	art.update_scene(clock, drift)
