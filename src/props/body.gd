@tool
extends "res://src/props/fibre.gd"
## Each prop and its cords share one cached drawing. A swing moves its
## transform. Only a new hit or a change of rigging rebuilds the artwork.
func _paint_plane() -> void:
	var rig = get_parent()
	if rig.smashed:return
	if not rig.cut:
		for link in rig.sling():
			if rig.kind=="lamp":_chain(link[0],link[1])
			else:_cord(link[0],link[1],5.8 if rig.kind=="cargo" else 3.1)
		if rig.kind=="cargo":_binding(0,-124,1.1)
		if rig.kind=="basket":_binding(0,-70,.71)
	match rig.kind:
		"cargo":_crate(rig.scars)
		"lamp":_lamp()
		"basket":_basket()

func _binding(x:float,y:float,s:float) -> void:
	p("331431",[x-7*s,y-7*s,x+6*s,y-8*s,x+8*s,y+4*s,x-6*s,y+7*s])
	for i in 3:
		var v := y+(i*3.4-4.)*s
		l("b94d2d",[x-6*s,v,x+6*s,v-1.5*s],3.4*s)
		l("ffcc64",[x-6*s,v-.9*s,x+3*s,v-2.2*s],1.5*s)

func _crate(scars:Array[Vector2]) -> void:
	# Cut planks, hand-planed grain and an iron-bound far corner.
	p("261534",[-104,-60,-75,-68,102,-67,104,55,80,67,-104,67])
	g("733146","351936",[-102,-58,79,-58,79,65,-102,65])
	g("ffb267","b76442",[-103,-59,-73,-67,101,-66,79,-59],0)
	for i in 9:
		var x := -101.+i*20.
		var offset := 9.+sin(3.1+i*1.72)*25.
		p("291431",[x,-49,x+4,-49,x+2,57,x,57])
		p("b65540",[x+3,-50,x+5,-50,x+2,49])
		if i%3==1:box("27112c4c",x+5,-49,15,102)
		p("a250423f",[x+11,-47,x+11,offset-12,x+14,offset,x+10,offset-4,x+9,-42])
		p("2411308a",[x+7,46,x+6,offset,x+10,offset+11])
		p("ac4d3966",[x+13,43,x+16,offset+6,x+14,offset+10])
	p("210f3080",[-99,-43,78,-43,77,-29,-94,-39])
	p("231231",[-102,45,50,-56,79,-44,-62,54])
	g("c35c37","7b323a",[-103,39,37,-55,73,-55,-72,51],0)
	p("f88c42",[-102,39,36,-55,45,-55,-81,28,-71,23,-101,44])
	p("6d2937",[-57,33,56,-46,24,-24,10,-16])
	p("e5753b",[-65,25,-24,-4,-41,10])
	p("56203c",[-30,15,66,-51,56,-40])
	for y in [-58,47]:
		g("cc6035","81313e",[-103,y,78,y,78,y+17,-103,y+17],0)
		p("6c273967",[-96,y+11,-37,y+8,21,y+11,-35,y+10])
		p("d76b3866",[-56,y+3,47,y+4,19,y+6])
		box("ff9650",-103,y,181,2)
		box("2b1231",-103,y+16,181,3)
		p("873235",[-45,y,-36,y+4,-27,y])
		for x in [-94,69]:
			dot("351431",x,y+9,2.7)
			p("ffc570",[x-2,y+9,x-1,y+7,x+1,y+7])
	p("251535",[80,-59,102,-66,102,56,80,64])
	p("512845",[81,-55,91,-59,88,58,81,62])
	l("924053",[92,-61,92,59],1.4)
	for y in [-58,47]:
		p("171434",[79,y,103,y-8,103,y+8,79,y+17])
		l("c57753",[80,y,102,y-7],1.7)
		dot("884054",85,y+6,1.9)
	p("ffb25a",[31,62,80,61,101,54,79,65])
	l("fd774b",[102,8,102,55],2.)
	for x in [-85,58]:
		p("210e2fb5",[x,-58,x+8,-57,x+11,63,x,63])
		_cord(V(x,-59),V(x,65),6.)
	# Burnished trade stamp. Two overlapping squares carry the eight-ray motif.
	dot("2c1133",-14,3,21.6)
	dot("e78739",-15,1,20.2)
	dot("6a2039",-15,1,18.5)
	p("ffbc5a",[-30,-10,-26,-14,-19,-18,-13,-18,-23,-14])
	for j in 8:
		var ray := Vector2.UP.rotated(j*PI/4.)
		var across := ray.orthogonal()
		var origin := V(-15,1)
		fill_shape(PackedVector2Array([origin+ray*15.7,origin+ray*7.-across*3.3,
			origin+ray*3.,origin+ray*7.+across*3.3]),Color("fac059" if j%2==0 else "e68840"))
	dot("ffbd5c",-15,1,2.)
	# The upper spars block the amber backlight. A narrow cool lip catches
	# the sky, while the ropes and scars stay legible at both zoom stops.
	g("1c19488d","25133300",[-102,-57,80,-57,79,22,-104,55])
	p("9894ce",[-100,-59,-72,-66,12,-66,-74,-64])
	p("ffb955",[77,61,101,54,101,30,103,55,77,65])
	for scar in scars:
		for i in 7:
			var axis := Vector2.UP.rotated(i*2.75+scar.y)
			var tangent := axis.orthogonal()
			fill_shape(PackedVector2Array([scar+tangent*2.3,scar+axis*(8.+i*.84),scar-tangent*1.8]),Color("c7734c"))
		dot("e6a067",scar.x,scar.y,5.8)
		dot("1b112d",scar.x,scar.y-1.,5.)

func _lamp() -> void:
	# Pierced brass canopy over three warm, bevelled glass panes.
	dot("20102c",0,-48,7.3)
	dot("c37244",0,-47,5.4)
	dot("47192e",0,-47,4.)
	p("20112c",[-33,-23,-10,-39,-7,-43,7,-43,10,-39,33,-23,29,-18,18,29,7,37,0,53,-7,37,-18,29,-29,-18])
	g("9e4241","4b1733",[-31,-23,-7,-41,5,-41,30,-23],0)
	p("3b1937",[-26,-24,-4,-41,6,-41,16,-23])
	p("ffbf62",[-32,-23,-7,-42,2,-42,-8,-38,-22,-27])
	p("cb6741",[8,-37,28,-23,22,-23])
	p("fbb254",[-13,-24,-4,-37,-9,-24])
	p("81393c",[4,-38,14,-24,11,-24])
	for i in [-1,0,1]:
		var x:float = 4.6*i
		p("ff9954",[x,-32+absf(i)*2.,x+1.55,-28,x,-26,x-1.55,-28])
	l("f8833c",[-8,-42,7,-42],2.)
	g("ffbd58","8f3842",[-32,-23,32,-23,30,-21,-31,-20],0)
	p("3a152e",[-30,-19,29,-19,27,-15,-26,-15])
	g("e55b22","ffb544",[-24,-16,24,-16,14,24,-14,24])
	g("ffba45","ffed84",[-9,-16,9,-16,6,24,-6,24])
	p("ffdf68",[-21,-12,-15,-12,-18,2])
	p("ffe477",[21,-12,16,-7,12,13,17,3])
	p("ff8837",[17,-16,22,-15,16,-3])
	# Shallow cusped arches in the glass and dark ribs with thin, warm edges.
	for s in [-1,1]:
		p("562032",[s*11,-8,s*6,-15,0,-17,s*13,-18,s*24,-16,s*17,-13])
		l("4c1732",[s*11,-17,s*7,25],2.9)
		p("db5e2a",[s*10,-12,s*9,-10,s*6,23])
		p("e78a39",[s*24,-15,s*26,-17,s*17,19])
		p("88313a",[s*28,-16,s*17,29,s*21,7])
		p("6e2a35",[s*15,26,s*6,36,s*3,36,s*8,25])
		p("ffb74b",[s*17,23,s*9,20,s*6,24])
		p("651d2c",[s*12,22,s*7,18,s*7,24])
	l("eb7630",[-16,24,16,24],1.7)
	for x in [-10,0,10]:
		p("ffc85a",[x-2.3,29,x,26,x+2.3,29,x,32])
	p("e88131",[-16,28,-7,36,-2,39,-6,39])
	p("ca6534",[-5,37,5,37,3,39,-4,40])
	p("7f3034",[-3,40,-1,41,0,51])
	glow(V(0,8),32,"ffbd5342")

func _orange(x:float,y:float,r:float,leaf:bool) -> void:
	dot("591d39",x,y,r)
	dot("b43730",x-.8,y-1.,r*.90)
	dot("ed6927",x-2.,y-2.,r*.72)
	p("ffc053",[x-r*.79,y-1.,x-r*.6,y-r*.57,x-2.,y-r*.74,x-2.5,y-4.])
	if leaf:
		p("183635",[x-2.,y-r+2.,x+1.,y-r-4.,x+9.,y-r-7.,x+7.,y-r-2.])
		p("53935c",[x-2.,y-r+2.,x+1.,y-r-4.,x+9.,y-r-7.])

func _basket() -> void:
	p("491a30",[-54,-17,-46,-22,-17,-24,46,-22,54,-17,35,19,-35,19])
	# Overlapping clusters break the outline. Leaves keep the fruit legible at 1x.
	_orange(-6,-33,10.,true)
	_orange(12,-30,9.,false)
	_orange(-24,-26,10.,true)
	_orange(28,-26,10.,true)
	_orange(-38,-21,9.,false)
	_orange(-18,-18,10.,false)
	_orange(0,-22,11.,true)
	_orange(21,-18,10.,false)
	_orange(40,-20,9.,false)
	# A rush coiling changes pitch as the bowl narrows towards the foot.
	p("411935",[-55,-17,55,-17,38,21,26,30,-24,30,-38,21])
	for j in 6:
		var y := -10.+j*6.3
		var half := 50.-j*3.34
		var foot := half-3.1
		g("ce7235","8b3a36",[-half,y,half,y,foot,y+5.,-foot,y+5.],0)
		p("f0a049",[-half,y,half,y,-half*.65,y+1.8])
		for k in range(-5,6):
			var x := k*half*.17
			var next := k*foot*.17
			var w := half*.052
			if (j+k)%2==0:
				p("722937",[x-w,y-1.,x+w,y-1.,next+w,y+5.5,next-w,y+5.5])
				p("ad5535",[x-w,y,x+w,y,next-w,y+5.])
			else:p("f5ad52",[x-w,y,x+w,y,next+w,y+2.,next-w,y+2.])
	g("22153ba9","26153834",[-52,-11,49,-11,34,23,-33,23],0)
	p("5e1b35aa",[34,-10,51,-10,33,24,7,28])
	p("b591ac",[-49,-11,-42,-9,-30,20,-37,15])
	p("773039",[-34,23,34,23,26,30,-26,30])
	p("e38341",[-33,23,20,23,-6,25,-31,25])
	p("471631",[-56,-17,56,-17,53,-9,-53,-9])
	_cord(V(-54,-15),V(54,-15),4.4)
	for x in [-46,46]:
		_binding(x,-16,.85)
