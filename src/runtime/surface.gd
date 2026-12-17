@tool
extends Polygon2D
## Edit boundaries with Godot's polygon handles. This mask is invisible at runtime.
@export_enum("stone", "wood", "water", "metal", "glass") var material_name := "stone"


func _ready() -> void:
	if not Engine.is_editor_hint():
		hide()


func resolve_shot(at: Vector2) -> String:
	if Geometry2D.is_point_in_polygon(at, polygon):
		return material_name
	return ""
