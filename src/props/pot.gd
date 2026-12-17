@tool
extends "res://src/batch/plane.gd"
## A fired ceramic vessel. Its contour doubles as the hit test.
const OUTLINE = [-15,0,-20,-9,-28,-42,-27,-53,-23,-61,-11,-72,-12,-80,-18,-85,-18,-90,18,-90,18,-85,12,-80,11,-72,23,-61,27,-53,28,-42,20,-9,15,0]
@export_enum("Violet", "Amber") var glaze := 0:
	set(value):
		glaze = value
		queue_redraw()
var at:Vector2:
	get:return position
var broken := false
var contour := pts(OUTLINE)

func strike(point:Vector2) -> String:
	if not broken and Geometry2D.is_point_in_polygon(transform.affine_inverse()*point,contour):
		broken = true
		queue_redraw()
		return "pot"
	return ""

func reset() -> void:
	broken = false
	queue_redraw()

func _paint_plane() -> void:
	p("1211329b",[-17,-2,17,-5,91,6,63,13,4,4])
	var rim := "ffad53" if glaze else "9c99d9"
	var side := "c46a43" if glaze else "585392"
	var clay := "8a3e44" if glaze else "353263"
	var dark := "481e3d" if glaze else "191844"
	if broken:
		p(dark,[-23,-25,-9,-13,0,-21,6,-9,22,-23,16,0,-17,0])
		p(side,[-23,-25,-9,-13,-4,0,-17,0])
		p(clay,[-48,3,-33,-11,-23,5])
		p(side,[26,1,44,-5,60,4])
		p(rim,[24,0,44,-6,34,0])
		return
	g(clay,dark,OUTLINE)
	p(side,[-16,0,-24,-29,-28,-44,-26,-55,-22,-61,-11,-72,-12,-81,-1,-81,-3,-69,-11,-58,-15,-45,-10,0])
	p(rim,[-27,-42,-27,-53,-23,-61,-11,-72,-8,-72,-21,-56])
	p(dark,[3,-75,12,-81,11,-72,23,-61,28,-45,20,-9,15,0,9,0,16,-48])
	p(rim,[-18,-90,18,-90,18,-87,-18,-87])
	p(dark,[-18,-85,17,-85,11,-80,-11,-79])
	for y in [-53,-42]:
		box("ce7755" if glaze else "8075a9",-27,y,44,2.5)
		box(rim,-27,y,10,2.5)
	for x in [-22,-12,-2,8]:
		p("db8465" if glaze else "817bb5",[x,-50,x+4,-46,x,-43,x-4,-46])
