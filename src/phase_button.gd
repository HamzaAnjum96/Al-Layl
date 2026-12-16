extends Button
const GOLD := Color("f7c67e")
const INK := Color("142439")
func _ready() -> void:
	flat = true
	for style in ["normal","hover","pressed","focus","hover_pressed"]:
		add_theme_stylebox_override(style,StyleBoxEmpty.new())
	add_theme_color_override("font_color",Color.TRANSPARENT)
	add_theme_color_override("font_hover_color",Color.TRANSPARENT)
	add_theme_color_override("font_pressed_color",Color.TRANSPARENT)
	add_theme_color_override("font_focus_color",Color.TRANSPARENT)
	add_theme_color_override("font_hover_pressed_color",Color.TRANSPARENT)

func outline(m: float) -> PackedVector2Array:
	var r := 15.0+m*.43
	var x := size.x
	var y := size.y
	return PackedVector2Array([Vector2(r,m),Vector2(x-r,m),Vector2(x-m,r),Vector2(x-m,y-r),Vector2(x-r,y-m),Vector2(r,y-m),Vector2(m,y-r),Vector2(m,r),Vector2(r,m)])

func _draw() -> void:
	var pressed_now := is_pressed()
	draw_set_transform(Vector2(0, 2 if pressed_now else 0))
	var fill := Color("23354a") if pressed_now else INK
	draw_colored_polygon(outline(1.5),fill)
	draw_polyline(outline(1.5),GOLD,1.8,true)
	draw_polyline(outline(5.6),Color("ad785dab"),.9,true)
	var ctr := Vector2(38,size.y*.5)
	draw_circle(ctr,10.,GOLD,true,-1,true)
	if text=="Nightfall":
		draw_circle(ctr+Vector2(5,-4),9.24,fill,true,-1,true)
		for i in 2:
			var arm := Vector2.RIGHT.rotated(PI*.5*i)
			draw_line(ctr+Vector2(7,-6)-arm*2.8,ctr+Vector2(7,-6)+arm*2.8,GOLD,1.56,true)
	else:
		for i in 8:
			var ray := Vector2.UP.rotated(i*PI*.25)
			draw_line(ctr+ray*12.,ctr+ray*15.,GOLD,1.95,true)
	var font := get_theme_font("font")
	draw_string(font,Vector2(49.,size.y*.5+7.),text,HORIZONTAL_ALIGNMENT_CENTER,size.x-66.,21,Color("ffe5b6"))
