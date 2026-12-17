extends "res://src/ink.gd"
## The dial and buttons stay outside the magnified world.
const HEAD = preload("res://art/Head.ttf")
const FONT = preload("res://art/Text.ttf")
const GOLD := Color("ffe2a2")
const PALE := Color("ffedc6")
const BLUE := Color("100e29f5")
const RED := Color("ff5141")
const FIRE := Vector2(1512,813)
const SCOPE := Vector2(1369,825)
const PAUSE := Vector2(1541,54)
const RESUME := Rect2(552,567,496,73)
const AGAIN := Rect2(552,655,240,61)
const MUTE := Rect2(808,655,240,61)
var game

func button_at(at:Vector2) -> String:
	if game.paused or game.result!="":
		if not game.paused and game.finish<1.12:return ""
		if RESUME.has_point(at):return "pause" if game.paused else "replay"
		if game.paused:
			if AGAIN.has_point(at):return "replay"
			if MUTE.has_point(at):return "mute"
			if at.distance_to(PAUSE)<50.:return "pause"
		return ""
	if at.distance_to(PAUSE)<55. or Rect2(0,0,380,98).has_point(at):return "pause"
	if at.distance_to(FIRE)<80.:return "fire"
	if at.distance_to(SCOPE)<62. or Rect2(0,780,184,120).has_point(at):return "zoom"
	return "aim"

func label(msg:String,at:Vector2,size:int,c:Color=PALE,font:Font=HEAD,shadow:=false) -> void:
	var where := at-V(font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5,0)
	if shadow:draw_string_outline(font,where,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color("140e26ad"))
	draw_string(font,where,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func panel(bounds:Rect2,cut:float,fill:Color,stroke:Color,w:=2.) -> void:
	var a := bounds.position.x
	var b := bounds.position.y
	var x := bounds.end.x
	var y := bounds.end.y
	var line := pts([a+cut,b,x-cut,b,x,b+cut,x,y-cut,x-cut,y,a+cut,y,a,y-cut,a,b+cut])
	draw_colored_polygon(line,fill)
	line.append(line[0])
	draw_polyline(line,stroke,w,true)

func circle(at:Vector2,r:float,c:Color,w:float=2.) -> void:
	draw_arc(at,r,0.,TAU,160,c,w,true)

func diamond(at:Vector2,s:float,c:Color) -> void:
	var a := at.x
	var b := at.y
	l(c,[a-s,b,a,b-s,a+s,b,a,b+s,a-s,b],1.8)
	star(c,a,b,s*.56)

func reticle() -> void:
	var at:Vector2 = game.screen(game.aim)
	var z:float = smoothstep(1.05,1.58,game.zoom)
	if z>.001:
		var ink := Color(.03,.019,.069,z)
		for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			draw_line(at+dir*11.,at+dir*541.,ink,2.45,true)
			var normal:Vector2 = dir.orthogonal()
			for i in range(1,10):
				var mark:Vector2 = at+dir*56.*i
				var span := 10. if i%2==0 else 6.
				draw_line(mark+normal*span,mark-normal*span,ink,2.,true)
		draw_circle(at,7.7,Color(.18,.02,.06,z),true,-1,true)
		draw_circle(at,5.8,Color(1.,.06,.053,z),true,-1,true)
	if z<1.:
		for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			var a:Vector2 = at+dir*(9.+game.shake*16.)
			var b:Vector2 = a+dir*14.
			draw_line(a,b,Color(.12,.033,.091,.53*(1-z)),5.1,true)
			draw_line(a,b,Color(1.,.96,.8,1.-z),2.6,true)
		draw_circle(at,1.75,Color(1.,.91,.71,1.-z),true,-1,true)

func aim_buttons() -> void:
	var hold:bool = game.held=="fire"
	draw_circle(FIRE,61.,Color("ffb666") if hold else Color("0b0b24c9"))
	circle(FIRE,61.,PALE,2.5)
	var gold := BLUE if hold else GOLD
	circle(FIRE,53.,gold,1.3)
	for dir in [Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2.RIGHT]:
		draw_line(FIRE+dir*7,FIRE+dir*36,gold,2.7,true)
	draw_circle(FIRE,3.,gold)
	if game.cooldown>0:
		draw_arc(FIRE,57.,-PI/2,TAU*(1.-game.cooldown/game.RATE)-PI/2,72,RED,4.,true)
	draw_circle(SCOPE,43.,Color("0b0b24da"))
	circle(SCOPE,43.,GOLD)
	circle(SCOPE-V(4,4),16.,GOLD,3.)
	draw_line(SCOPE+V(8,8),SCOPE+V(24,24),GOLD,5.,true)
	draw_line(SCOPE+V(-13,-4),SCOPE+V(5,-4),GOLD,2.,true)
	if game.power<4:draw_line(SCOPE+V(-4,-13),SCOPE+V(-4,5),GOLD,2.,true)
	draw_circle(PAUSE,28.,BLUE)
	circle(PAUSE,28.,GOLD)
	for x in [-6,6]:box(GOLD,PAUSE.x+x-2.5,PAUSE.y-11,5,22)

func status() -> void:
	var title := "Stop the handoff"
	if game.crowd.panic>=0.:
		title = "Block the arch"
		if game.crowd.exit=="car" or game.tackle.falling or game.tackle.gate_blocked:title = "Stop the car"
	if game.won():title = "Deal stopped"
	elif game.result!="":title = "Mission failed"
	var width := HEAD.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,29).x+102.
	panel(Rect2(25,24,width,58),14.,BLUE,GOLD)
	diamond(V(58,53),16.,GOLD)
	label(title,V(25.+width*.5+19,63),29)
	p("090a23ef",[0,777,149,798,205,900,0,900])
	for i in 3:
		var x := 46.+i*24.
		var c := GOLD if i<game.rounds else Color("50405a")
		p(c,[x-5,833,x-4,824,x,815,x+4,824,x+5,833])
		p(c,[x-6,865,x-5,834,x+5,834,x+6,865])
		box(c,x-7,867,14,3)
	label("%d×"%game.power,V(143,864),31,GOLD)
	if game.result!="":return
	if game.message_time>0.:
		label(game.message,V(800,77),25,PALE,FONT,true)
	elif not game.took_action and game.time>2.25 and game.time<11.:
		label("Tap to aim    ·    Spare everyone",V(824,853),23,PALE,FONT,true)

func button(rect:Rect2,txt:String,bold:bool=false) -> void:
	panel(rect,13.,GOLD if bold else Color("1d193b"),GOLD)
	label(txt,rect.get_center()+V(0,10),26,BLUE if bold else PALE,FONT)

func card() -> void:
	var won:bool = game.won()
	var standby:bool = game.paused
	var tone := GOLD if standby or won else Color("ff9d78")
	box("0807209e",0,0,1600,900)
	panel(Rect2(429,119,742,660),36.,BLUE,tone,2.2)
	panel(Rect2(442,132,716,634),29.,Color("17132f60"),Color(tone,.37),1.2)
	label("A L   L A Y L      /      0 1",V(800,202),22,tone,FONT)
	var title := "The Last Ferry" if standby else ("Deal stopped" if won else "Mission failed")
	label(title,V(800,286),62,PALE)
	diamond(V(800,339),17.,tone)
	l(tone,[601,339,771,339],1.4)
	l(tone,[829,339,999,339],1.4)
	var lines := ["Keep the letter in the harbor.","Three shots. Everyone must survive.","Tap or drag to aim. Magnify with the lens.","Fire with the large crosshair."]
	match game.result:
		"trapped":lines=["The gate is blocked and the car is stranded.","The buyer dropped the letter."]
		"paper":lines=["The sealed letter is in shreds.","Everyone on the quay made it out alive."]
		"innocent":lines=["Someone on the quay was hit.","Keep every person out of the line of fire."]
		"escaped":lines=["The buyer escaped with the letter.","Watch the arch and the getaway car."]
		"empty":lines=["The letter is intact. Your magazine is empty.","Look for a way to stop both exits."]
	for i in lines.size():
		label(lines[i],V(800,402.+i*39.),24,PALE,FONT)
	if not standby:
		var shots := 3-int(game.rounds)
		label("1 SHOT" if shots==1 else "%d SHOTS"%shots,V(800,516),21,tone,FONT)
	button(RESUME,"Resume" if standby else "Play again",true)
	if standby:
		button(AGAIN,"Restart")
		button(MUTE,"Sound off" if game.muted else "Sound on")
	else:
		if won:
			var badge := "Both solutions found" if game.solutions.size()==2 else "1 of 2 solutions found"
			label(badge,V(800,708),21,tone,FONT)
		else:label("THE LAST FERRY",V(800,708),20,tone,FONT)

func _draw() -> void:
	if not game.paused and game.result=="":reticle()
	status()
	aim_buttons()
	if game.paused or game.finish>=1.12:card()
