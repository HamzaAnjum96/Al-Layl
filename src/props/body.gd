@tool
extends "res://src/props/fibre.gd"
## This drawing changes only when hit. A swing moves cached geometry,
## including every braid of the rope, with the load in one transform.
func _draw() -> void:
	var rig = get_parent()
	if rig.smashed:return
	if not rig.cut:
		for link in rig.sling():
			if rig.kind=="lamp":_chain(link[0],link[1])
			else:_cord(link[0],link[1],5.8 if rig.kind=="cargo" else 3.1)
	match rig.kind:
		"cargo":_crate(rig.scars)
		"lamp":_lamp()
		"basket":_basket()

func _crate(scars:Array[Vector2]) -> void:
	p("2a1431",[-104,-60,-75,-68,102,-67,104,55,80,67,-104,67])
	g("86384a","381938",[-102,-58,79,-58,79,65,-102,65])
	p("fda351",[-103,-59,-73,-67,101,-66,79,-59])
	for i in 9:
		var x := -99.+i*20.
		box("281535",x,-54,2.4,114)
		box("a85241",x+2.4,-54,1.8,114)
		if i%3==1:box("35172f5c",x+5,-54,15,114)
	p("221534",[-91,47,53,-56,81,-43,-60,56])
	p("a34639",[-100,39,43,-55,75,-53,-70,48])
	l("f48647",[-100,39,42,-55],2.4)
	for y in [-58,47]:
		g("c95f38","813241",[-103,y,78,y,78,y+17,-103,y+17],0)
		box("ff9450",-103,y,181,2)
		box("301233",-103,y+16,181,3)
		for x in [-94,69]:
			dot("311735",x,y+9,2.7)
			dot("f09d67",x-1,y+8,1.)
	p("241335",[80,-59,102,-66,102,56,80,64])
	l("824055",[92,-61,92,59],3.)
	p("ffb25a",[31,62,80,61,101,54,79,65])
	l("fd774b",[102,8,102,55],2.)
	for x in [-85,58]:
		_cord(V(x,-59),V(x,65),6.)
	dot("69233b",-15,1,21)
	draw_arc(V(-15,1),19.,0.,TAU,48,Color("d48c45"),1.8,true)
	star("e27c3d",-15,1,15)
	star("73223b",-15,1,9)
	for scar in scars:
		draw_circle(scar,6.,Color("d37948"))
		draw_circle(scar+V(0,-1),5.,Color("241133"))

func _lamp() -> void:
	draw_arc(V(0,-48),6,0.,TAU,16,Color("24122f"),3.,true)
	p("21112d",[-32,-23,-5,-43,5,-43,32,-22,27,-19,17,29,6,37,0,55,-6,37,-17,29,-27,-19])
	l("ed8441",[-31,-23,-5,-42,4,-42],2.6)
	g("ff8631","ffcf62",[-22,-17,22,-17,13,23,-12,23])
	g("ffb838","fff29a",[-9,-17,9,-17,6,23,-6,23])
	p("ffe575",[-20,-15,-13,-15,-16,-6])
	p("ffe477",[19,-12,15,-9,12,9,16,3])
	for s in [-1,1]:
		l("622038",[s*11,-18,s*7,25],2.5)
		l("984940",[s*21,-24,s*4,-37],2.2)
		p("e27830",[s*18,-16,s*22,-16,s*19,0])
		dot("ffac4d",s*12,29,1.6)
	dot("ffab41",0,30,2.1)
	glow(V(0,8),32,"ffbd5342")

func _basket() -> void:
	for i in 15:
		var x := sin(i*26.)*42.
		var y := -27.+cos(i*2.)*7.+absf(x)*.23
		dot("d94525" if i%2==0 else "ff9429",x,y,9.)
		dot("ffe287",x-3,y-3,2.)
	p("4b2240",[-54,-15,55,-15,39,18,26,30,-24,30,-40,18])
	for i in 5:
		var x := 53.-6.*i
		l("af563b",[-x,-15+10*i,x,-15+10*i],6.)
		l("df9649",[-x,-17+10*i,x,-17+10*i],1.4)
	for x in [-40,-17,10,34]:l("3f1937",[x,-16,x*.62,29],4.)
