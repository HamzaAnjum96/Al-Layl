extends Control
## A five-minute phase indicator for the art test. One timer in the scene, no offline clock.
const BODY = preload("res://art/Text.ttf")
const SERIF = preload("res://art/Head.ttf")
const IVORY := Color("ffebbb")
const BRASS := Color("efbd65")
const BLUE := Color("101c33")
const AMBER := Color("ffc760")
const FACE := Vector2(35,35)
var remaining := 300.0
var day := 1
var dark := false
var active_time := 0.0
var visible_seconds := 300
var wind := 0.0
var motes : Array[Vector3] = []

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    var r := RandomNumberGenerator.new()
    r.seed = 73
    for i in range(106):
        motes.append(Vector3(r.randf(),r.randf(),r.randf()))
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func tick(delta:float, night:bool) -> void:
    if night != dark:
        dark = night
        remaining = 300.0
        if not dark: day+=1
    active_time += delta
    remaining = maxf(0.,remaining-delta)
    wind += delta
    visible_seconds = ceili(remaining)
    queue_redraw()

func star(origin:Vector2, radius:float, c:Color, inner:float, offset:float, count:int) -> void:
    var p := PackedVector2Array()
    for i in count*2:
        var f := 1. if i%2==0 else inner
        p.append(origin + Vector2.UP.rotated(PI*i/count+offset)*radius*f)
    draw_colored_polygon(p,c)

func _draw() -> void:
    for grain in motes:
        var d := grain.z
        var pt := Vector2(fposmod(grain.x+wind*.039*(.44+d),1.)*size.x,grain.y*size.y+cos(4.3*wind*grain.x+grain.y)*7.1)
        var tint := Color("ffa84b") if dark and grain.x>.47 else Color("ceeafa" if dark else "ffefba")
        tint.a = (.54+.30*sin(3.2*wind+grain.x*53.))*d
        draw_line(pt,pt+Vector2(1.23+d*d*1.8,-.66),tint,.3+d*.86,true)
    draw_set_transform(Vector2(15,24))
    var w := 145.
    var plaque := PackedVector2Array([Vector2(32,10),Vector2(w,10),Vector2(w+9,19),Vector2(w+9,51),Vector2(w,60),Vector2(32,60),Vector2(32,10)])
    draw_colored_polygon(plaque,Color("101b30f5"))
    draw_polyline(plaque,Color("e6b575"),1.35,true)
    star(FACE+Vector2(0,2),36,Color("14132c70"),.786,0,8)
    star(FACE,36,BLUE,.786,0,8)
    star(FACE,34.6,BRASS,.786,0,8)
    star(FACE,32.8,BLUE,.786,0,8)
    draw_circle(FACE,23.1,Color("283e52"),true,-1,true)
    draw_circle(FACE,20.7,BLUE,true,-1,true)
    draw_arc(FACE,22.,-PI/2.,-PI/2.+TAU*remaining/300.,80,BRASS,2.4,true)
    if dark:
        draw_circle(FACE+Vector2(-1,1),11.,IVORY,true,-1,true)
        draw_circle(FACE+Vector2(4,-3),10.5,BLUE,true,-1,true)
        star(FACE+Vector2(7,-6),4,IVORY,.33,.0,4)
    else:
        star(FACE,16.,AMBER,.55,0.,12)
        draw_circle(FACE,9.,BLUE,true,-1,true)
        draw_circle(FACE,7.5,AMBER,true,-1,true)
    var period := "NIGHT" if dark else "DAY"
    draw_string(BODY,Vector2(66,29),"%s  %02d"%[period,day],HORIZONTAL_ALIGNMENT_CENTER,80,12,BRASS)
    draw_string(SERIF,Vector2(66,52),"%02d:%02d"%[visible_seconds/60,visible_seconds%60],HORIZONTAL_ALIGNMENT_CENTER,80,24,IVORY)
