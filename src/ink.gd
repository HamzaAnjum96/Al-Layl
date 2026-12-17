@tool
extends Node2D
## Illustration coordinates are in points on the 1600 by 900 shooting plate.
func V(x:float,y:float) -> Vector2:return Vector2(x,y)
const TAU8 := PI/4.

func pts(a:Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0,a.size(),2):points.push_back(V(a[i],a[i+1]))
	return points

func paint(c:Variant) -> Color:
	return Color(c) if c is String else c

func fill_shape(poly:PackedVector2Array, tint:Color) -> void:
	draw_colored_polygon(poly,tint)

func shade_shape(poly:PackedVector2Array, colors:PackedColorArray) -> void:
	draw_polygon(poly,colors)

func p(c:Variant,a:Array) -> void:
	fill_shape(pts(a),paint(c))

func box(c:Variant,x:float,y:float,w:float,h:float) -> void:
	draw_rect(Rect2(x,y,w,h),paint(c))

func l(c:Variant,a:Array,w:=1.5) -> void:
	draw_polyline(pts(a),paint(c),w,true)

func dot(c:Variant,x:float,y:float,r:float) -> void:
	draw_circle(V(x,y),r,paint(c),true,-1,true)

func g(c:Variant,d:Variant,a:Array,axis:=1) -> void:
	var poly := pts(a)
	var lo := INF
	var hi := -INF
	for v in poly:
		lo = minf(lo,v[axis])
		hi = maxf(hi,v[axis])
	var colors := PackedColorArray()
	for v in poly: colors.append(paint(c).lerp(paint(d),(v[axis]-lo)/maxf(.001,hi-lo)))
	shade_shape(poly,colors)

# These alpha profiles are baked once by tools/halos.gd and imported lossless.
# The same two small textures serve distant lights, pools and glass highlights.
const AURA := preload("res://src/lighting/aura.png")
const GLINT := preload("res://src/lighting/glint.png")

func glow(v:Vector2,r:float,c:Variant,ratio:=1.) -> void:
	var ext := Vector2(r,r*ratio)
	draw_texture_rect(AURA,Rect2(v-ext,ext*2.),false,paint(c))

func glass_glint(at: Vector2, radius: float, tint: Color) -> void:
	var ext := Vector2(radius, .22 * radius)
	draw_texture_rect(GLINT, Rect2(at-ext,ext*2.), false, tint)

func arch(c:Variant,x:float,y:float,w:float,h:float,bottom:Variant=null) -> void:
	var d := minf(w*.73,h*.594)
	var a := [x-w*.5,y+h,x-w*.5,y+d]
	for i in range(1,17):
		var t := i/16.
		a.append_array([x-w*.5*(1.-t*t),y+d*(1.-t)])
	for i in range(15,-1,-1):
		var t := i/16.
		a.append_array([x+w*.5*(1.-t*t),y+d*(1.-t)])
	a.append_array([x+w*.5,y+h])
	if bottom==null:p(c,a)
	else:g(c,bottom,a)

func star(c:Variant,x:float,y:float,r:float) -> void:
	var poly := PackedVector2Array()
	for i in 16:poly.append(V(x,y)+Vector2.UP.rotated(i*PI/8.)*r*(.58 if i%2 else 1.))
	fill_shape(poly,paint(c))
