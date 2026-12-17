extends "res://src/ink.gd"
const Performer = preload("res://src/cast.gd")
const POS := [Vector2(734,701),Vector2(962,701),Vector2(1093,656),Vector2(1379,727),Vector2(220,698)]
const SIZE := [1.03,1.03,.885,.987,.95]
const ROLES := ["courier","buyer","guard","porter","sailor"]
const DIR := [1,-1,-1,-1,1]
var actors:Array = []
var letter := Vector2.ZERO
var tilt := 0.
var visible_letter := true
var panic := -1.
var wound_time := 0.
var injured := -1
var danger := Vector2.ZERO
var stride := 0.
var exit := ""
var board := 0.
var riding := false
var escaped := false
var clock := 0.
var dash := 0
var spear_hit := false
var post:Node2D

func _ready() -> void:
	for i in 5:
		var actor := Performer.new()
		actor.scale = Vector2.ONE*SIZE[i]
		actors.append(actor)
		add_child(actor)
	post = Node2D.new()
	post.draw.connect(draw_letter)
	add_child(post)
	reset()

func reset() -> void:
	clock = 0.
	panic = -1.
	injured = -1
	wound_time = 0.
	danger = Vector2.ZERO
	stride = 0.
	exit = ""
	escaped = false
	riding = false
	board = 0.
	spear_hit = false
	dash = 0
	visible_letter = true
	for i in 5:
		actors[i].position = POS[i]
		actors[i].show()
	calm()
	queue_redraw()
	post.queue_redraw()

func pose(i:int,name:String,u:float,dir:int) -> void:
	actors[i].pose(ROLES[i],name,clock,u,dir)

func hand_pos(i:int,dir:int) -> Vector2:
	return actors[i].position+actors[i].hand*SIZE[i]+V(18*dir,-1)

func calm() -> void:
	# The courier offers the packet and draws it back again while bargaining.
	var reach := 1.-.84*smoothstep(.23,1.,-cos(clock*1.1+.16))
	pose(0,"offer",reach,1)
	pose(1,"receive",.891+.105*sin(clock*1.1+.74),-1)
	letter = hand_pos(0,1)
	tilt = -.108+.055*sin(clock*2.)
	pose(2,"idle",0.,1 if fmod(clock+3.,11.)>9. else -1)
	pose(3,"idle",0.,-1)
	pose(4,"offer",.13+.12*sin(clock*1.31),1)

func alarm(at:Vector2) -> void:
	danger = at
	if panic<0.:
		panic = 0.
		dash = -1 if at.x>POS[0].x else 1

func target(at:Vector2) -> int:
	if visible_letter and not riding:
		var v := (at-letter).rotated(-tilt).abs()
		if v.x<=24. and v.y<=15.:return 5
	for i in [3,1,0,4,2]:
		var actor:Node2D = actors[i]
		if actor.visible and actor.hit((at-actor.position)/actor.scale):return i
	return -1

func spear_at(at:Vector2) -> bool:
	if panic>.0 or spear_hit:return false
	if Geometry2D.get_closest_point_to_segment(at,V(1039,415),V(1052,658)).distance_to(at)>6.5:return false
	spear_hit = true
	return true

func update_scene(dt:float,t:float,gate_shut:bool,car) -> void:
	clock = t
	if panic<0.:
		calm()
	else:
		panic += dt
		if injured!=-1:
			wound_time += dt
			pose(injured,"down",minf(1.,wound_time*2.24),DIR[injured])
		for i in [0,2,3,4]:
			if i!=injured:bystander(i,dt)
		if injured==1:
			letter.y = minf(actors[1].position.y-5.,letter.y+dt*990.*wound_time)
			tilt = minf(1.,wound_time*2.)*2.86
		elif not escaped:buyer(dt,gate_shut,car)
	queue_redraw()
	post.queue_redraw()

func bystander(i:int,dt:float) -> void:
	var at:Vector2 = actors[i].position
	var age := panic-.076*i
	if age<0.:return
	var dir:int = DIR[i]
	if age<.332:
		pose(i,"startle",age*3.,dir)
		return
	if i==2:
		# Guard takes cover by the pier, then looks up if the shots stop.
		var u := clampf((age-.33)*2.5,.0,1.)
		actors[i].position.x = POS[i].x-42.*u
		pose(i,"duck",u*(.86+.14*cos(age*4.)),1 if danger.x>at.x else -1)
		return
	if i==0 and age<.68:
		pose(i,"duck",(age-.33)*2.85,dir)
		return
	if i==3:dir = 1
	elif i==4:dir = -1
	else:dir = dash
	var speed := 248.+17.*i
	at.x += dt*dir*speed
	at.y = move_toward(at.y,735.+i*7.,dt*92.)
	actors[i].position = at
	pose(i,"run",fposmod(age*speed/151.,1.),dir)
	actors[i].visible = at.x> -170. and at.x<1770.

func buyer(dt:float,gate_shut:bool,car) -> void:
	var runner:Node2D = actors[1]
	if not visible_letter:
		pose(1,"duck",minf(1.,panic*2.7),-1)
		return
	if riding:
		letter = car.position+V(163,-85)
		if not car.disabled:
			car.position.x -= dt*238.
			escaped = car.position.x< -320.
			return
		riding = false
		runner.show()
		runner.position = car.position+V(166,8)
	if gate_shut and car.disabled:
		exit = "trapped"
		pose(1,"startle",1.,1)
		# The buyer lets go. The envelope comes to rest at his shoes.
		board = minf(1.,board+dt*1.53)
		letter = hand_pos(1,1)+V(48.*board,138.*board*board)
		tilt = 2.97*board
		return
	exit = "car" if gate_shut else "gate"
	if panic<.56:
		pose(1,"receive",1.,-1)
		letter = letter.lerp(hand_pos(1,-1),1.-exp(-dt*9.))
		return
	var aim:Vector2 = car.position+V(166,10) if gate_shut else V(1266,652)
	var dir := 1 if runner.position.x<aim.x else -1
	if panic<1.12:
		pose(1,"startle",smoothstep(.56,1.,panic),dir)
	else:
		var moved := dt*(122. if not gate_shut else 164.)
		stride += moved/135.
		runner.position = runner.position.move_toward(aim,moved)
		pose(1,"run",fposmod(stride,1.),dir)
		if runner.position.distance_to(aim)<2.:
			board += dt
			if board>=.35:
				runner.hide()
				if gate_shut:riding = true
				else:escaped = true
		else:board = 0.
	letter = hand_pos(1,dir)
	tilt = -.29*dir+.126*sin(stride*TAU)

func _draw() -> void:
	for i in 5:
		if not actors[i].visible:continue
		var at:Vector2 = actors[i].position
		var size:float = SIZE[i]
		var length := 199.*size
		if i==injured or (i==2 and panic>.42):length*=.49
		if panic>0. and i==1:length*=.85
		draw_set_transform(at,0.,V(1.,1.))
		p("281335b9",[-32,1,8,-6,49,-4,length,26,length+36,47,length*.69,33,54,14,22,13])
		p("1e103495",[-15,-3,44,-1,length*.8,24,length*.6,23])
		p("110b2aaa",[-34,1,-15,-4,45,-1,67,4,6,5])
	draw_set_transform(Vector2.ZERO)
	# The sentry holds a tall ceremonial spear in the stillness before the alarm.
	if actors[2].visible and injured!=2:
		var x := 1052.
		var a := smoothstep(.0,.42,panic) if spear_hit else smoothstep(.12,.88,panic)
		var tip := V(x-13.+a*208.,443.+a*213.)
		draw_line(V(x,658),tip,Color("160f2c"),4.3,true)
		draw_set_transform(tip,1.32*a)
		p("160f2c",[-7,0,0,-31,6,0,0,13])
		p("fe9456",[-6,0,0,-28,-2,3])
		box("d37941",-4,7,8,3)
		draw_set_transform(Vector2.ZERO)

func draw_letter() -> void:
	if not visible_letter or riding or escaped:return
	post.draw_set_transform(letter,tilt)
	post.draw_rect(Rect2(-21,-12,42,25),Color("ffdfa6"))
	post.draw_colored_polygon(pts([-21,13,0,-3,21,13]),Color("fff1c4"))
	post.draw_colored_polygon(pts([-21,-11,0,5,21,-11]),Color("ce7a51"))
	post.draw_colored_polygon(pts([-21,-12,0,2,21,-12]),Color("fff5ce"))
	post.draw_circle(V(0,1),5.15,Color("a81429"),true,-1,true)
	post.draw_circle(V(-.7,.1),4.24,Color("ef3133"),true,-1,true)
	post.draw_circle(V(-1.3,-1.2),1.41,Color("ff9a49"),true,-1,true)
