extends RefCounted
## The lid turns around the long brass hinge. Top and inside trade places
## edge-on. The rifle stays in a fixed velvet bed as the shadow withdraws.
const INK := "05071a"
const GILT := "fcc16e"
const PALE := "ffe7a4"


static func paint(ui, age: float) -> void:
	var open := smoothstep(.13,1.27,age)
	var c := Vector2(800,624)
	ui._anchor(ui.middle)
	ui.glow(Vector2(800,297),510.,"07091aeb",.42)
	ui.glow(Vector2(800,316),397.,"191039d9",.38)
	ui.label("Al Layl", Vector2(800,343),163,Color("160c29"))
	ui.label("Al Layl", Vector2(800,338),163,Color("e0a05b"))
	ui.label("Al Layl", Vector2(800,336),163,ui.PALE)
	ui.filigree(750,392,-243.)
	ui.filigree(850,392,243.)
	ui.diamond(Vector2(800,392),19.,ui.GOLD)
	var span: Rect2 = ui._screen
	var x: float = span.position.x - ui.middle.x
	var w := span.size.x
	var low := maxf(930.,span.end.y - ui.middle.y)
	# The parapet is independent of the optics and runs under both insets.
	ui.g("211944","060720",[x,632,x+w,632,x+w,low,x,low])
	ui.l("7274ae",[x,632,x+w,632],3.)
	ui.p("16112b",[x,672,x+w,641,x+w,low,x,low])
	ui.glow(Vector2(1407,674),506.,"ff743376",.42)
	ui.p("382445",[x,656,x+156,647,x+247,660,x+190,673,x+44,679])
	ui.p("080724",[x,658,x+56,670,x+40,688,x+163,721,x+33,703,x,698])
	ui.p("f3995447",[x+w,645,x+w-384,672,x+w-190,669,x+w,654])
	ui.l("77455b",[x+w,664,x+w-167,682,x+w-154,691,x+w-271,707],1.8)
	ui.l("401e39",[x+w,784,x+w-356,852],4.)
	ui.p("ffad6a52",[x+w,675,x+w-93,682,x+w,681])
	ui.p("321539",[349,638,1216,639,1430,low,-35,low])
	ui.g("9f323a","381236",[394,632,1177,635,1352,low,44,low])
	for i in 3:
		var shift := i*19
		ui.l("cd6751",[413+shift,629,82+shift,low],3.)
		ui.l("cc6c45",[1145-shift,634,1323-shift,low],3.)
	ui._pose(c,-.035)
	_base(ui)
	_rifle(ui)
	ui.p(Color(0.,.01,.09,.85*(1.-open)),[-493,3,493,3,570,142,-570,142])
	_lid(ui,open)
	_front(ui,open)
	# A final small glint travels over the release lever and stops.
	var a := maxf(.001,sin(PI*smoothstep(.85,1.35,age)))
	ui.glow(Vector2(367,157),68.*a,"ffb258a1")
	ui._pose()
	ui.shade(false,.39,Rect2(Vector2(x,0),Vector2(w,low)))
	ui._anchor(ui.bottom_center)
	ui.glow(Vector2(800,843),296.,"07051cb0",.21)
	ui.label("Tap to train",Vector2(800,852),34,ui.CREAM,ui.FONT,true)
	for d in [-1.,1.]:
		ui.diamond(Vector2(800.+d*143.,840.),9.,Color(ui.GOLD,.75+.22*cos(age*2.7)))


static func _base(u) -> void:
	u.p("08061cae",[-639,214,-480,2,508,25,640,218,13,252])
	u.p(INK,[-528,-9,528,-9,602,145,-602,145])
	u.g("49304c","160f29",[-518,0,518,0,571,137,-571,137])
	u.g("380f29","a72939",[-489,6,489,6,552,136,-552,136])
	for i in 43:
		var x := -490+i*23
		u.p("ff775818",[x,8,x+14,8,x*1.15+13,135,x*1.15,135])
	u.l("a86666",[-570,138,-516,1,514,1,571,138],2.)
	u.l("fda765",[-595,139,-528,-9,-206,-9],2.)
	u.glow(Vector2(243,67),338.,"ff601b66",.23)
	for x in [-361,-181,57,299]:
		u.p("220924",[x-12,12,x+11,12,x+17,132,x-13,132])


static func _rifle(u) -> void:
	# Lacquered stock, comb, scope and muzzle, laid into velvet cut-outs.
	u.p("0a061eae",[-511,119,-448,65,-289,84,-203,74,115,72,410,64,405,81,61,100,-174,107,-291,98,-412,124,-501,127])
	u.p(INK,[-492,54,-466,56,-415,50,-359,49,-344,54,-264,61,-222,55,
		-193,50,99,50,175,56,382,54,381,74,86,82,-95,94,-195,87,
		-222,93,-233,115,-270,113,-266,87,-323,83,-411,112,-507,118])
	u.g("90504e","30162c",[-479,61,-418,55,-370,55,-349,60,-270,68,-231,61,-248,87,
		-325,79,-429,104,-490,111])
	u.p("f4a36b",[-479,61,-418,55,-370,55,-351,59,-413,57])
	u.p("4c2337",[-460,70,-320,71,-418,77,-451,85,-355,77,-430,96,-465,99])
	u.l("e58b55",[-473,61,-486,112],2.)
	u.g("4f5683","0a122d",[-210,53,102,54,149,66,113,73,-209,75])
	u.g("91606b","240f2b",[-107,75,125,72,83,81,-124,87])
	u.l("c2cefe",[-184,53,102,54,120,57],2.)
	u.p("262750",[114,58,384,56,381,68,148,69])
	u.l("9394da",[118,58,384,56],2.)
	u.l(GILT,[288,57,367,57],1.6)
	u.box(INK,345,53,17,23)
	u.box(INK,368,51,48,26)
	u.l("b98574",[369,52,414,52],2.)
	u.box("704039",375,52,4,23)
	u.p("482e39",[-207,62,-176,58,-143,60,-178,64])
	u.dot("150b1d",-206,73,10)
	u.dot("aa6b58",-207,71,6)
	for x in [-147,-49]:
		u.box(INK,x,30,20,30)
		u.l("909cc3",[x,51,x+1,37,x+10,37],2.)
	u.p(INK,[-245,18,-177,18,-161,23,-29,23,2,13,69,13,69,46,1,46,-31,38,-159,38,-178,44,-245,44])
	u.g("6473a8","19102e",[-244,20,-178,20,-160,25,-28,25,1,15,66,15,66,31,0,31,-23,34,-240,34])
	u.l("cbc7ff",[-221,20,-178,20,-160,25,-28,25,1,15,66,15],1.4)
	for x in [-222,-211,-139,-127,-49,-37,26,44]:
		u.box(INK,x,14 if x>0 else 19,6,28 if x>0 else 23)
		u.box("ba7863",x,14 if x>0 else 19,5,5)
	u.box(INK,-105,10,26,18)
	u.box("786293",-104,10,23,2)
	u.dot("0d0e27",-90,32,15)
	u.dot("52527c",-90,31,11)
	u.dot("17152e",-91,33,10)
	u.star("eb9251",-91,32,6)
	u.box("b67547",61,14,3,30)
	u.glass_glint(Vector2(64,15),44.,Color("fffbdc9c"))
	u.glow(Vector2(64,15),31.,"f7b25487")
	for i in 6:
		var x := 233+i*29
		u.g("ffe792","ad4d33",[x,125,x+1,104,x+6,98,x+9,87,x+13,98,x+17,104,x+17,125],0)
		u.box("ffeca4",x+3,105,3,17)
		u.box("7a3229",x,118,17,3)
		u.box("c66b3b",x-2,123,21,4)
		u.l("fff8c4",[x+3,106,x+3,118],1.8)
	u.glow(Vector2(273,109),106.,"ff8c412f",.27)
	u.g("db8455","471c23",[201,134,414,134,440,107,443,134,413,136])
	u.l("ffc15d",[226,133,390,133],1.5)


static func _lid(u,open: float) -> void:
	# A shallow arc above the hinge, followed by the last few degrees of travel.
	var angle := open * 1.94
	var top := 147.*cos(angle) - 122.*sin(angle)
	var v := 522.+80.*cos(angle)
	var rim := 20.+10.*sin(angle)
	if absf(top) > .5:
		var edge := PackedVector2Array([Vector2(-525,-6),Vector2(525,-6),
			Vector2(v,top-6),Vector2(-v,top-6)])
		var a := "13112b" if top > 0. else "210d21"
		u.draw_colored_polygon(edge,Color(a))
		if top < -16.:
			u.g("8e2534","290c22",[-503,-15,503,-15,v-21,top,-v+21,top])
			for i in 16:
				var x := -492+i*62
				u.p("ee77482a",[x,-15,x+33,-15,(x+33)*.945,top,x*.945,top])
			u.l("c56a41",[-506,-11,-v+17,top+2,v-17,top+2,506,-11],3.)
			for d in [-1.,1.]:
				u.l("060619",[d*486,32,d*482,top*.72],9.)
				u.l("995752",[d*484,30,d*480,top*.72],2.)
			if top < -93.:
				u.glow(Vector2(0,top*.55),155.,"eb66334e",.38)
				u.crest(Vector2(800,624) + Vector2(0,top*.55).rotated(-.035),.85)
				u._pose(Vector2(800,624),-.035)
		if top > 4.:
			u.l("765056",[-490,0,-v+40,top-14,v-40,top-14,490,0],3.)
			for d in [-1.,1.]:
				u.p("b16e3b",[d*330,-4,d*360,-4,d*(v-154),top-10,d*(v-192),top-10])
	# At the edge-on instant only the brass rim has area.
	u.g("754333","1c0c1f",[-v,top-rim,v,top-rim,v,top-3,-v,top-3])
	u.l(GILT,[-v,top-rim,v,top-rim],2.5)
	u.l("ffbf76",[-v,top-6,v,top-6],2.)
	for d in [-1.,1.]:
		var x: float = d*v
		u.p("d08140",[x,top-rim,x-d*58,top-rim,x-d*45,top,x,top])
		u.l(PALE,[x,top-rim,x-d*57,top-rim],3.)


static func _front(u, open: float) -> void:
	u.g("452340","110b23",[-603,137,603,137,598,202,-598,202])
	u.l("de8650",[-603,137,603,137],2.5)
	for i in 76:
		var x := -586+i*15.
		u.l("b88c7450",[x,145,x+7,145],1.3)
	u.p("0a091e",[-119,183,-111,165,-92,155,92,155,111,165,119,183,106,183,91,168,-91,168,-106,183])
	u.l("785355",[-108,168,-92,157,92,157,107,168],2.)
	u.box("211026",-91,157,181,21)
	u.l("643143",[-88,160,83,160],2.2)
	for x in [-110.,110.]:
		u.box("a06846",x-8,174,16,12)
		u.dot("ffd17d",x-3,176,2.8)
		u.dot("4a253e",x+2,181,3.)
	u.l("844a49",[-599,198,599,198],2.)
	for side in [-1.,1.]:
		u.g("f8be6b","964d33",[side*604,137,side*551,137,side*558,194,side*601,194])
		u.g("ffbd69","6c3032",[side*409,137,side*345,137,side*342,201,side*405,201])
		u.box("1b1024",side*375-12,143,24,38)
		u.box("bf693c",side*375-9,143,18,28+11*open)
		u.l(PALE,[side*375-10,151,side*375+8,151],3.)
		u.dot("ffca74",side*565,153,4)
		u.dot("632529",side*589,180,4)
