extends Node2D
const Hood = preload("res://missions/harbor/hood.gd")
@onready var art = $Wharf
var hoods: Array[Hood] = []


func _ready() -> void:
	for fixture in art.loads:
		if fixture.kind == "lamp":
			var hood := Hood.new(fixture, get_parent().rain)
			art.add_child(hood)
			art.move_child(hood, fixture.get_index() + 1)
			hoods.append(hood)


func begin_round() -> void:
	art.reset()
	for hood in hoods:
		hood.hide()


func resolve_shot(at: Vector2) -> String:
	var kind: String = art.strike(at)
	for hood in hoods:
		if kind == "lamp":
			hood.release()
		elif kind == "" and hood.strike(at):
			return "metal"
	return kind


func simulate(dt: float, clock: float) -> void:
	art.update_scene(dt, clock)
	for hood in hoods:
		hood.advance(dt)


func render_world(_clock: float, _drift: Vector2) -> void:
	var lights = get_parent().get_node("Bounce")
	for hood in hoods:
		hood.illuminate(lights.light_map)
