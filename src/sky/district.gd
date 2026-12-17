@tool
extends "res://src/ink.gd"
## Independent hand-painted depth planes. These retain their drawing commands
## between frames, so tracking the scope only moves a few transforms.
enum Layer {STARS,RIBBONS,BEND,CITADEL,ARCADE}
@export var layer:Layer:
	set(value):
		layer = value
		queue_redraw()

var exclusion := Vector3(420.,177.,79.):
	set(value):
		exclusion = value
		queue_redraw()

func _in_moon(point:Vector2) -> bool:
	return point.distance_to(V(exclusion.x,exclusion.y))<exclusion.z

func _draw() -> void:
	match layer:
		Layer.STARS:_stars()
		Layer.RIBBONS:_clouds()
		Layer.BEND:_bend()
		Layer.CITADEL:_citadel()
		Layer.ARCADE:_arcade()

func _stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8929
	for n in 85:
		var x := rng.randf_range(-60,1650)
		var y := rng.randf_range(-60,308)
		if _in_moon(V(x,y)): continue
		dot(Color(.88,.91,1.,rng.randf_range(.17,.63)),x,y,rng.randf_range(.55,1.3))
	for s in [V(507,108),V(677,55),V(307,249),V(864,173),V(1057,108),V(1391,54)]:
		if _in_moon(s):continue
		draw_set_transform(s)
		glow(Vector2.ZERO,13.,"d4eeff71")
		p("d6e8ff",[-5,0,-1,-1,0,-7,1,-1,5,0,1,1,0,7,-1,1])
	draw_set_transform(Vector2.ZERO)

func _clouds() -> void:
	# Long wind bands, near invisible at the tips.
	g("1a23524a","37478da9",[-160,-60,747,-115,291,46,90,78,-160,171])
	g("27388200","576ddcc7",[-143,260,189,117,305,97,569,8,309,111,99,174],0)
	p("889bf954",[-80,240,171,139,304,110,139,153])
	p("798ff854",[569,96,856,33,999,-29,865,41])
	p("7078d95a",[494,120,633,78,705,68,657,82])
	g("8198f100","939ffa4d",[248,272,532,211,667,169,829,147,1041,91,886,154,757,163,533,230],0)
	p("a0bafb62",[367,258,543,224,666,180,542,231])
	p("bfc7fb5b",[171,326,373,277,446,265,593,233,451,271])
	g("4962b19b","8599fb17",[-90,244,277,201,226,219,147,237,-90,271],0)
	p("919ef054",[12,299,79,285,213,277,91,290])
	p("796fcb4f",[680,201,1156,114,1501,2,1710,-6,1392,99])

func _dome(x:float,y:float,s:float,face:String,shade:String,edge:String,lights:=false) -> void:
	draw_set_transform(V(x,y),0.,Vector2.ONE*s)
	box(shade,-62,-10,124,64)
	box(face,-62,-10,47,50)
	box(shade,-50,-45,100,43)
	box(face,-50,-45,33,34)
	for i in 7:
		var wx := -39.+i*12.7
		var lit := lights and i in [1,2,5]
		arch("fbb36d" if lit else shade,wx,-29.,5.,13.)
		if lit:glow(V(wx,-22),13.,"ff984a5b")
	box(shade,-57.,-38,114,5)
	box(edge,-57.,-38,45,2)
	var outward := PackedVector2Array()
	var inward := PackedVector2Array()
	var outline := PackedVector2Array()
	for i in 23:
		var f := i/22.
		var u := V(0,-102).bezier_interpolate(V(13,-85),V(51,-91),V(54,-36),f)
		outward.append(u)
		inward.insert(0,V(-u.x,u.y))
		outline.append(V(-u.x,u.y))
	var dark := PackedVector2Array(outward)
	dark.append(V(-15,-36))
	for i in range(22,0,-1):
		var f := i/22.
		dark.append(V(0,-102).bezier_interpolate(V(-15,-96),V(-18,-74),V(-15,-35),f))
	inward.remove_at(inward.size()-1)
	inward.append_array(outward)
	draw_colored_polygon(inward,Color(face))
	draw_colored_polygon(dark,Color(shade))
	draw_polyline(outline,Color(edge),2.4,true)
	p(shade,[-2,-97,-.6,-135,2,-97])
	dot(face,0.,-107.,5.5)
	dot(shade,0.,-116.,3.5)
	dot(edge,-2.,-109.,2.)
	box(shade,-68,-12,136,5)
	box(edge,-68,-13,55,2.5)
	draw_set_transform(Vector2.ZERO)

func _tower(x:float,y:float,s:float,face:String,shade:String,edge:String,lit:=false) -> void:
	draw_set_transform(V(x,y),0.,Vector2.ONE*s)
	p(face,[-24,2,-12,-155,13,-155,21,2])
	p(shade,[-5,2,-5,-155,13,-155,22,2])
	p(face,[-17,-67,-14,-83,-9,-93,-9,-156,9,-156,11,-87,19,-68])
	p(shade,[-4,-87,-4,-151,14,-151,14,-87,20,-67,-4,-67])
	for i in [-10.,0.,10.]:
		arch("482861" if lit else shade,i,-124.,5.6,28.,"ffa957" if lit else shade)
		if lit:
			glow(V(i,-105),26.,"ff8c484a")
			box("ffb65b",i-2.75,-99.,5.5,3.)
	if lit:glow(V(0,-110.),55.,"fa814822")
	l(edge,[-13,-127,-16,-87],1.6)
	box(shade,-16.,-90,31.,2.4)
	box(edge,-14.,-88,9.,1.6)
	p(face,[-7,-146,-7,-175,-12,-181,-9,-194,0,-210,11,-193,12,-181,7,-175,8,-146])
	p(shade,[-2,-141,-2,-174,-6,-184,0,-210,10,-194,12,-182,8,-176,8,-145])
	p(shade,[-1.5,-200,0,-234,1.5,-200])
	box(shade,-12.,-181.,24.,3.15)
	box(face,-12.,-181.,7.,3.15)
	dot(face,0.,-213.,3.1)
	dot(edge,-1.,-214.,1.45)
	for i in [0,1]:
		var h := -153. if i==0 else -83.
		var w := 17. if i==0 else 23.
		p(shade,[-w,h,w,h,w,h+8,w-8,h+17,-w+9,h+17,-w,h+8])
		p(face,[-w,h,-6.,h,-6,h+7,-w,h+7])
		p(edge,[-w,h,-5.,h,-9.,h+2,-w,h+2])
		box(edge,-w,h+7,w*.63,1.4)
		for rib in [-.84,-.29,.29,.84]:box(shade,rib*w-1,h-4,2.,5.)
	l(edge,[-9.,-193,-11.,-183,-8.,-175],1.5)
	l(edge,[-15,-63,-20.,-16],1.8)
	draw_set_transform(Vector2.ZERO)

func _bend() -> void:
	g("7777cd","6666b5",[-120,360,112,319,225,336,500,305,715,375,1031,256,1382,336,1750,271,1750,503,-120,503])
	_dome(223,399,.62,"7786d6","6875ca","939fe8")
	_tower(526,395,.66,"7480d0","636bc3","a6aeef")
	_dome(476,395,.85,"7786d6","6875ca","929de8")
	_tower(222,404,.59,"7480d0","636bc3","a6aeef")
	_dome(69,372,.98,"6774c6","5863b2","8a94e0")
	g("575caa","4e58ab",[-120,401,90,371,85,360,133,360,133,377,221,395,361,399,461,375,479,375,479,352,545,352,545,371,727,366,984,341,1399,378,1750,357,1750,503,-120,503])

func _citadel() -> void:
	var light := "4b61ba"
	var dark := "313783"
	var edge := "788bd6"
	_tower(821,333,.862,light,dark,edge,false)
	_dome(816,359,.77,light,dark,edge)
	_tower(595,355,.899,light,dark,edge,true)
	_dome(629,351,.622,light,dark,edge)
	_tower(769,331,1.114,"4052a7","2c3076","96a8e9",true)
	_dome(683,320,1.097,"5f73cc","3a3c90","91a8ec",true)
	p("373d90",[551,383,551,343,572,342,572,327,617,327,617,314,655,314,655,335,696,335,696,317,756,317,756,336,778,336,778,320,834,320,834,286,937,286,986,236,1197,230,1331,304,1729,292,1729,503,566,503])
	p("535fb6",[553,373,553,344,574,344,574,329,620,329,620,316,653,316,634,351])
	g("313784","3d4896",[-122,408,256,385,312,407,457,404,587,358,634,356,715,341,782,365,884,320,925,318,925,287,1005,287,1121,261,1730,226,1726,503,-122,503])
	p("282f7c",[566,405,566,379,611,365,668,349,732,344,766,360,773,408])
	for x in [573.,586.,625.,633.,691.,718.,728.]:
		arch("ec996c" if x!=633. else "171d51",x,402.-x*.067,4.,8.)
	_dome(82,415,.68,"4153ab","303881","606dba")
	_tower(178,419,.705,"444e98","383b89","7075c6",false)
	_tower(13,405,.531,"4d59a9","343583","91a1ef")
	_dome(972,328,1.31,light,dark,edge,true)
	_tower(1074,362,1.22,light,dark,edge,true)
	_dome(1436,297,1.38,light,dark,edge,true)

func _arcade() -> void:
	# Open horseshoe windows face the channel.
	g("20275c","151743",[-120,457,203,422,444,453,514,432,514,413,551,413,551,400,591,400,591,393,730,393,730,406,807,399,929,359,1502,430,1702,354,1702,503,-120,503])
	p("30397d",[518,416,572,396,766,384,766,402,519,428])
	for i in 8:
		var x := 554.+40.*i
		var y := 425.-(x-554.)*.084
		arch("393676",x,y-4,37.,70.+3.*i)
		arch("1b1b50",x,y,35.,70.+3.*i)
		arch("4d5098",x+4,y+8,24.,63.+3.*i,"39468a")
		if i in [2,5]:
			arch("b75042",x+4,y+18,24.,53.+3.*i,"ffbd64")
			glow(V(x+4,y+47),47.,"ff91374d")
	p("141643",[479,482,599,494,673,491,673,478,704,478,704,491,754,490,781,475,878,475,892,485,1199,479,1221,489,1780,467,1780,503,479,503])
	p("25225a",[530,411,630,398,635,383,673,383,673,393,808,378,813,388,930,358,913,392,532,419])
	p("22235e",[473,449,497,436,530,430,530,406,565,406,565,434,590,421,590,484,505,490])
	box("141643",495.,481.,108.,17.)
	p("151740",[-120,457,54,452,61,463,168,462,187,453,251,451,353,503,-120,503])
	p("16153f",[612,495,612,456,616,455,616,495])
	dot("ffc978",614.,454.,2.3)
	glow(V(614,454),23.,"ff874678")
	_palm(820.,425.,.643,-.013)
	_palm(515.,434.,.499,-.17)
	_palm(106.,465.,.879,-.22)

func _palm(x:float,y:float,s:float,angle:float) -> void:
	var ink := "1b215b"
	draw_set_transform(V(x,y),angle,Vector2.ONE*s)
	p(ink,[-15,7,-14,-56,-8,-112,5,-154,12,-163,2,-102,1,-48,3,7])
	dot(ink,8.,-151.,13.)
	for j in 8:
		var rot := (j%4)*.56-.76
		var f := (-1 if j<4 else 1)
		var length := .97+.128*sin(41.*j)
		var a := PackedVector2Array()
		var leaf := pts([0,0,21,-17,51,-22,69,-18,96,1,70,-8,79,-2,55,-8,61,-3,43,-8,49,-2,32,-6,38,-1,19,-4])
		for pt in leaf:a.append(V(8,-151)+pt.rotated(rot)*V(f,1.)*length)
		draw_colored_polygon(a,Color(ink))
	draw_set_transform(Vector2.ZERO)
