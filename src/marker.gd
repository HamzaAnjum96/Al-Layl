extends Node2D
## A small gold locator only when the player is almost completely occluded.
func _draw() -> void:
	var points := PackedVector2Array()
	for i in 16:
		points.append(Vector2.UP.rotated(i*PI/8.)*(12. if i%2==0 else 7.8))
	draw_colored_polygon(points, Color("192335dc"))
	points.append(points[0])
	draw_polyline(points,Color("ffe197"),1.7,true)
	draw_circle(Vector2.ZERO,3.2,Color("ffb94c"),true,-1,true)
