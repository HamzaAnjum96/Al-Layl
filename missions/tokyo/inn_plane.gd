extends "res://src/batch/plane.gd"
## Shared palette and carpentry. Geometry is retained at any magnification.
const INK := "090b20"
const NIGHT := "151633"
const TRIM := "433353"


func grad(a: String, b: String, x: float, y: float, w: float, h: float, axis := 1) -> void:
	g(a, b, [x, y, x + w, y, x + w, y + h, x, y + h], axis)


func oval(c: String, x: float, y: float, rx: float, ry: float) -> void:
	var poly := PackedVector2Array()
	for j in 16:
		poly.append(V(x, y) + Vector2.from_angle(j * TAU / 16.) * V(rx, ry))
	fill_shape(poly, Color(c))


func post(x: float, y: float, w: float, h: float, rim: String) -> void:
	box(INK, x, y, w, h)
	grad("2d2642", "4d3348", x + 1, y, w * .5, h)
	box(rim, x + .5, y, .9, h)
	box("060720", x + w * .73, y, w * .27, h)
	for z in [y + 6, y + h - 12]:
		grad("5e5063", "131022", x - 1, z, w + 2, 6)
		box("a98268", x, z, w * .51, 1)


func wall_lamp(x: float, y: float) -> void:
	glow(V(x, y), 54, "ff9124ee")
	box("511d1f", x - 2, y - 20, 4, 37)
	p("211534", [x - 12, y - 8, x - 9, y + 12, x + 9, y + 12, x + 12, y - 8])
	g("ffbd37", "fff2a5", [x - 10, y - 8, x - 7, y + 9, x + 7, y + 9, x + 10, y - 8])
	box("fff6c7", x - 3, y - 8, 6, 17)
	for j in [-1, 1]:
		l("81362a", [x + j * 6, y - 8, x + j * 4, y + 9], 1.)
	p("321424", [x - 15, y - 8, x - 4, y - 14, x + 4, y - 14, x + 15, y - 8])
	l("f77941", [x - 13, y - 8, x + 13, y - 8], 1.)
	glow(V(x, y), 23, "ffcc5596")
	dot("ed7826", x, y + 15, 1.4)
