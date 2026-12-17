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
		# A side window can break and expose the actor in one shot.
		# Defer the actual victim selection to the next layer in the stack.
		var stage = get_parent()
		if not art.covers(local) and stage.sight(transform * at) != "":
			if part == "glass":
				art.damage(local, part)
				stage.cue.emit("glass", at)
			return ""
		art.damage(local, part)
	return "headlight" if part == "lamp" else part


func simulate(dt: float, clock: float) -> void:
	art.update_scene(clock, (art.position.x - last_x) / maxf(dt, .001))
	last_x = art.position.x
