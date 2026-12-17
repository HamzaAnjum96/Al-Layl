@tool
extends "res://src/batch/plane.gd"
@export var projection := Vector2(-96.,333.)
var broken := false

func reset() -> void:
	broken = false
	queue_redraw()

func strike(point:Vector2) -> String:
	if not broken and Rect2(-11,3,22,96).has_point(transform.affine_inverse()*point):
		broken = true
		queue_redraw()
		return "glass"
	return ""

func _paint_plane() -> void:
	if broken:
		arch("0e1030",0,0,21,99)
		p("964455",[-10,63,-7,56,-8,93,-4,84,7,99,-10,99])
		p("ffaf63",[2,6,10,16,10,34])
		return
	glow(V(0,61),84,"ff602154",1.58)
	arch("c24736",0,0,21,99,"ffd179")
	p("ffb250",[-10,54,10,23,10,67,-10,91])
	p("ffde88",[-10,72,10,46,10,56,-10,82])
	for i in range(3):
		var y := 61.+12.*i
		p("782846",[-10,y,-5,y+6,-10,y+12])
		p("782846",[10,y,5,y+6,10,y+12])
	for yy in 3:
		for xx in 2:
			star("d76844" if yy%2 else "ffa94c",-6.+xx*12.,109.+yy*14.,6.3)
	glow(V(0,85),58,"ff923442",1.74)
	glow(V(0,51),24,"ffe98b7c",3.2)
	glass_glint(V(-4,55),42.,Color("ffed9eaa"))
