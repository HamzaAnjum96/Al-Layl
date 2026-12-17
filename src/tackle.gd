extends "res://src/ink.gd"
## A hanging object owns both its shape and cable. The same cable segments
## feed the artist's brush and the world-space hit test.
signal landed(where:Vector2, kind:String)
var loads:Array[Dictionary] = []
var jars:Array[Dictionary] = []
var marks:Array[Dictionary] = []
var broken_windows := {}
var clock := 0.
var gate_blocked := false
var falling := false
const CARGO := Vector2(1253,433)
const EYE := Vector2(1253,222)
const ANCHOR := Vector2(1437,218)
const LIGHTS := [Vector2(127,329),Vector2(1019,433),Vector2(1457,575)]
const TOPS := [220.,354.,508.]
const SCALES := [1.13,.79,.69]

func reset() -> void:
	gate_blocked = false
	falling = false
	loads.clear()
	marks.clear()
	jars.clear()
	broken_windows.clear()
	add_load("cargo",CARGO,222.,596.,1.)
	for i in 3:add_load("lamp",LIGHTS[i],TOPS[i],654.,SCALES[i])
	add_load("basket",Vector2(916,315),199.,586.,.92)
	for setting in [[87,681,1.12],[143,694,.73],[1501,687,1.25],[1556,698,.87],[679,645,.61]]:
		jars.append({"at":V(setting[0],setting[1]),"s":setting[2],"broken":false})
	queue_redraw()

func add_load(kind:String,pos:Vector2,top:float,floor_y:float,s:float) -> void:
	loads.append({"kind":kind,"at":pos,"source":pos,"top":top,"floor":floor_y,"scale":s,
		"v":0.,"snapped":0.,"cut":false,"smashed":false,"rest":false,"scars":[],"sway":0.})

func update_scene(dt:float,t:float) -> void:
	clock = t
	for obj in loads:
		if obj.rest or obj.smashed:continue
		if not obj.cut:
			var speed := 1.7 if obj.kind=="lamp" else .78
			obj.at.x = obj.source.x+sin(t*speed+obj.source.y)*4.
			obj.sway = sin(t*speed+.3+obj.source.y)*.046
			continue
		obj.v += dt*1296.
		obj.at.y += dt*obj.v
		obj.sway += dt*.69
		if obj.at.y>=obj.floor:
			obj.at.y = obj.floor
			obj.rest = true
			if obj.kind=="cargo":
				gate_blocked = true
				falling = false
				landed.emit(V(obj.at.x,662),"crate")
			else:
				obj.smashed = true
				landed.emit(obj.at,"fruit" if obj.kind=="basket" else "lamp")
	queue_redraw()

func wires(obj:Dictionary) -> Array:
	var at:Vector2 = obj.at
	var tip := V(obj.source.x,obj.top)
	if obj.kind=="lamp":
		return [[tip,at-V(0,42.*obj.scale)]]
	var main:bool = obj.kind=="cargo"
	var join := at-V(0,124. if main else 70.)
	var extent := 85. if main else 46.
	var up := 59. if main else 20.
	var lines := [[tip,join],[join,at+V(-extent,-up)],[join,at+V(58. if main else extent,-up)]]
	if main:
		lines.append([EYE,ANCHOR])
		lines.append([join,at-V(17,up)])
	return lines

func strike(at:Vector2) -> String:
	for obj in loads:
		var offset:Vector2 = (at-obj.at)/obj.scale
		if obj.smashed:continue
		if not obj.cut:
			for wire in wires(obj):
				if Geometry2D.get_closest_point_to_segment(at,wire[0],wire[1]).distance_to(at)<11.:
					obj.cut = true
					obj.snapped = clock
					if obj.kind=="cargo":falling = true
					return "rope"
		if obj.kind=="lamp" and (offset*V(1,.66)).length()<34.:
			obj.smashed = true
			return "lamp"
		if obj.kind=="cargo" and absf(offset.x)<104 and absf(offset.y)<66:
			if not obj.cut and minf(absf(offset.x+85.),absf(offset.x-58.))<9.:
				obj.cut = true
				obj.snapped = clock
				falling = true
				return "rope"
			obj.scars.append(offset)
			return "wood"
		if obj.kind=="basket" and absf(offset.x)<51 and absf(offset.y)<31:
			obj.smashed = true
			return "fruit"
	for jar in jars:
		var rel:Vector2 = (at-jar.at)/jar.s
		if not jar.broken and absf(rel.x)<(19. if rel.y< -60. else 28.) and rel.y<0 and rel.y> -89:
			jar.broken = true
			return "pot"
	for i in 3:
		if not broken_windows.has(i) and Rect2(1510+i*28,315-i*3,22,96).has_point(at):
			broken_windows[i] = true
			return "glass"
	if at.distance_to(EYE)<24.:return "metal"
	return ""

func scar(at:Vector2,kind:String) -> void:
	marks.append({"at":at,"kind":kind})

func _draw() -> void:
	for i in broken_windows:
		arch("100e2d",1521+28*i,311-3*i,21,99)
		p("fb9738",[1511+28*i,351-3*i,1521+28*i,341-3*i,1511+28*i,385-3*i])
	# Cast light from behind the arches.
	glow(V(1259,560),312,"ff953d99",1.25)
	for jar in jars:
		draw_set_transform(jar.at,0.,Vector2.ONE*jar.s)
		vase(jar.broken)
	draw_set_transform(Vector2.ZERO)
	l("21122c",[1253,174,1253,221],12.)
	dot("2b1231",1253,221,24)
	draw_arc(EYE,21,0.,TAU,32,Color("e77b3e"),2.5,true)
	dot("8d3f37",1253,221,12)
	dot("21102d",1253,221,6)
	for obj in loads:
		var at:Vector2 = obj.at
		if obj.kind=="cargo":
			var x := at.x
			p("2b123869",[x-87,675,x-2,650,x+232,653,x+126,679])
		if not obj.cut and not obj.smashed:
			for wire in wires(obj):
				cord(wire[0],wire[1],6.1 if obj.kind=="cargo" else 3.6)
		else:
			var y:float = obj.top
			var x:float = obj.source.x
			var age:float = clock-obj.snapped
			var loose := sin(age*12.)*exp(-age*3.1)
			var tail := 30.+sin(1.5*clock)*4.+41.*loose
			l("c27c47",[x,y,x+loose*23.,y+14,x-4.+loose*34.,y+tail],3.)
			if obj.kind=="cargo":
				# Recoil travels along the free end at the winch.
				var f := smoothstep(.0,.58,age)
				var swing := .8*sin(7.*age)*exp(-age*1.5)
				var theta := lerpf(PI,PI*.53,f)+swing
				var kink := ANCHOR+Vector2.from_angle(theta)*58.
				cord(ANCHOR,kink,4.)
				cord(kink,kink+Vector2.from_angle(theta-.19+.41*swing)*47.,4.)
		if obj.smashed:
			if obj.rest:
				for i in 10:
					var x := at.x+sin(i*18.5)*57.
					var y := at.y+fmod(i*7.,16.)
					if obj.kind=="basket":dot("e26a2e" if i%2==0 else "e49c31",x,y,6.)
					else:p("67364a",[x,y,x-4,y-8,x+9,y+2])
			continue
		if obj.kind=="lamp":
			glow(at,159.*obj.scale,Color(1.,.45,.08,.91+.07*sin(clock*7.+at.y)))
		draw_set_transform(at,obj.sway if obj.kind!="cargo" else 0.,Vector2.ONE*obj.scale)
		match obj.kind:
			"cargo":cargo(obj)
			"lamp":lamp()
			"basket":basket()
		draw_set_transform(Vector2.ZERO)
	for m in marks:
		wound(m.at,m.kind=="metal")

func cord(a:Vector2,b:Vector2,w:float) -> void:
	var n := a.direction_to(b).orthogonal()
	draw_line(a,b,Color("522034"),w+2.,true)
	draw_line(a,b,Color("ffad42"),w,true)
	draw_line(a+n*w*.32,b+n*w*.32,Color("ffdc77"),w*.26,true)
	var d := a.direction_to(b)
	for i in range(2,int(a.distance_to(b))-3,6):
		draw_line(a+d*i-n*w*.43,a+d*(i+3)+n*w*.43,Color("bc602a"),1.38,true)

func wound(at:Vector2,metal:bool=false) -> void:
	draw_circle(at,5.,Color("eca05f") if not metal else Color("606081"))
	draw_circle(at+V(1,-1),4.,Color("190e28"))
	for i in 3:
		var ray := Vector2.UP.rotated(2.23*i+at.x)
		draw_line(at+ray*4.,at+ray*(11.-i*2.),Color("2c163a"),1.4,true)

func cargo(obj:Dictionary) -> void:
	p("5a2036",[-103,-59,-75,-67,99,-66,103,54,80,65,-103,65])
	g("9c3e31","542039",[-102,-58,79,-58,79,65,-102,65])
	p("f79442",[-103,-59,-73,-67,100,-66,79,-59])
	for i in 9:
		var x := -99.+i*20.
		box("241535",x,-54,3,114)
		box("d96938",x+3,-54,1.8,114)
		if i%3==1:box("35172f4c",x+5,-54,15,114)
	p("32132b",[-91,47,53,-56,81,-43,-60,56])
	p("dc6331",[-100,39,43,-55,75,-53,-70,48])
	l("ff9955",[-100,39,42,-55],2.4)
	for y in [-58,47]:
		box("d6582e",-103,y,181,17)
		box("ff9043",-103,y,181,2)
		box("3c122d",-103,y+16,181,4)
		for x in [-94,69]:dot("591934",x,y+9,2.4)
	for x in [-85,58]:
		cord(V(x,-59),V(x,65),7.)
	p("3b1a32",[80,-59,102,-66,102,56,80,64])
	l("cf5c34",[92,-61,92,59],3.)
	# A faded customs seal burned into the side.
	draw_arc(V(-15,1),19.,0.,TAU,30,Color("562034"),3.,true)
	star("532039",-15,1,15)
	for scar_pos in obj.scars:wound(scar_pos)

func lamp() -> void:
	draw_arc(V(0,-48),6,0.,TAU,16,Color("23112b"),3.,true)
	p("28112d",[-32,-23,-5,-43,5,-43,32,-22,27,-19,17,29,6,37,0,55,-6,37,-17,29,-27,-19])
	l("ed8441",[-31,-23,-5,-42,4,-42],2.6)
	g("ff9233","fff49a",[-22,-17,22,-17,13,23,-12,23])
	p("fffcc8",[-8,15,1,-13,6,12,2,24])
	for s in [-1,1]:
		l("4b1d2a",[s*11,-18,s*7,25],3.)
		l("77333a",[s*18,-24,s*4,-37],3.)
	l("9c4535",[-18,29,15,29],3.)

func basket() -> void:
	for i in 16:
		var x := sin(i*26.)*42.
		var y := -24.+cos(i*2.)*6.+absf(x)*.19
		dot("e94421" if i%2==0 else "f6a629",x,y,9.)
		dot("ffd659",x-3,y-3,2.)
	p("77313a",[-54,-15,55,-15,39,18,26,30,-24,30,-40,18])
	for i in 5:
		var x := 58.-5.*i
		l("c16435",[-x,-15+10*i,x,-15+10*i],5.)
	for x in [-40,-17,10,34]:l("4b1832",[x,-16,x*.62,29],4.)

func vase(broken:bool) -> void:
	p("22123491",[-18,-3,21,-3,105,10,52,12])
	if broken:
		p("361833",[-23,-25,-9,-13,0,-21,6,-9,22,-23,18,0,-17,0])
		p("a04943",[-48,3,-33,-9,-23,5])
		p("522049",[26,1,44,-5,60,4])
		return
	p("412149",[-17,0,-28,-53,-12,-75,-21,-90,20,-90,12,-75,29,-53,17,0])
	g("a2404d","63254b",[-17,0,-28,-53,-12,-75,-21,-89,2,-89,-6,-74,3,-51,-4,0])
	p("ef6c40",[-26,-55,-12,-76,-6,-76,-22,-55,-18,-32])
	p("2e1433",[-20,-88,19,-88,17,-83,-18,-83])
	p("d97942",[-28,-52,28,-52,27,-47,-26,-47])
	for x in [-18,-7,4,15]:p("a85b42",[x,-45,x+4,-37,x,-29,x-4,-37])
