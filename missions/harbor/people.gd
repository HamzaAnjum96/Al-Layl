extends Node2D
@onready var cast = $People


func begin_round() -> void:
	cast.reset()


func resolve_shot(at: Vector2) -> String:
	var who: int = cast.target(at)
	if who == cast.actors.size():
		# Capture the illuminated folds and both thumb contacts before
		# the report starts the carrier's reaction.
		cast.torn.split(cast.post, at, cast._owner.position.y, cast.clock)
		cast.post.hide()
		cast.visible_letter = false
		return "paper"
	if who >= 0:
		cast.injured = who
		return "body"
	return "metal" if cast.spear_at(at) else ""


func on_report(at: Vector2, _kind: String) -> void:
	cast.alarm(at)


func simulate(dt: float, _clock: float) -> void:
	var stage = get_parent()
	cast.update_scene(dt, stage.clock, stage.tackle.gate_blocked or stage.tackle.falling, stage.car)
