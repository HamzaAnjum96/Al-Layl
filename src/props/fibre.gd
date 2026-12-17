@tool
extends "res://src/ink.gd"
## Rope and chain brush shared by the load body and loose ends.

func _chain(a:Vector2,b:Vector2) -> void:
	var n := maxi(2,roundi(a.distance_to(b)/9.))
	draw_line(a,b,Color("1d123a"),2.6,true)
	for i in n:
		draw_arc(a.lerp(b,(i+.5)/n),3.9,0.,TAU,12,Color("211435"),2.6,true)

func _cord(a:Vector2,b:Vector2,w:float) -> void:
	var n := a.direction_to(b).orthogonal()
	draw_line(a,b,Color("281536"),w+2.4,true)
	draw_line(a,b,Color("d87636"),w,true)
	draw_line(a+n*w*.28,b+n*w*.28,Color("ffcd67"),w*.45,true)
	var d := a.direction_to(b)
	for i in range(3,int(a.distance_to(b))-1,7):
		draw_line(a+d*i-n*w*.42,a+d*(i+3)+n*w*.42,Color("fcb358"),1.9,true)
