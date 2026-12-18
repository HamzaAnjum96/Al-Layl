@tool
extends "res://src/batch/plane.gd"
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

func _paint_plane() -> void:
	match layer:
		Layer.STARS:_stars()
		Layer.RIBBONS:_clouds()
		Layer.BEND:_bend()
		Layer.CITADEL:_citadel()
		Layer.ARCADE:_arcade()

func _stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8929
	for n in 55:
		var x := rng.randf_range(-60,1650)
		var y := rng.randf_range(-60,308)
		if _in_moon(V(x,y)): continue
		dot(Color(.88,.91,1.,rng.randf_range(.17,.63)),x,y,rng.randf_range(.55,1.3))
	for s in [V(507,108),V(677,55),V(307,249)]:
		if _in_moon(s):continue
		place(s)
		glow(Vector2.ZERO,13.,"d4eeff71")
		p("d6e8ff",[-5,0,-1,-1,0,-7,1,-1,5,0,1,1,0,7,-1,1])
	place(Vector2.ZERO)

func _clouds() -> void:
	# Long wind bands, near invisible at the tips.
	g("1a23524a","37478da9",[-160,-60,747,-115,291,46,90,78,-160,171])
	g("27388200","576ddcc7",[-143,260,189,117,305,97,569,8,309,111,99,174],0)
	p("889bf954",[-80,240,171,139,304,110,139,153])
	p("798ff837",[569,96,856,33,999,-29,865,41])
	p("7078d95a",[494,120,633,78,705,68,657,82])
	# Ragged moonlit ends break the long bands into brush strokes.
	g("9cbdf700","90c1fe63",[269,135,286,126,336,118,389,104,369,114,310,130],0)
	g("f5ccca52","506ea600",[274,254,398,217,459,212,518,199,468,218,392,227],0)
	p("616dde50",[225,199,282,187,320,171,269,194])
	p("afc1fa2f",[511,137,580,106,621,103,582,110])
	p("7eb2f345",[380,77,468,49,536,41,502,49])
	g("8198f100","939ffa4d",[248,272,532,211,667,169,829,147,1041,91,886,154,757,163,533,230],0)
	p("bfc7fb32",[171,326,373,277,446,265,593,233,451,271])
	g("4962b19b","8599fb17",[-90,244,277,201,226,219,147,237,-90,271],0)
	p("919ef054",[12,299,79,285,213,277,91,290])
	p("796fcb4f",[680,201,1156,114,1501,2,1710,-6,1392,99])

func _dome(x:float,y:float,s:float,face:String,shade:String,edge:String,lights:=false) -> void:
	place(V(x,y),0.,Vector2.ONE*s)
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
	fill_shape(inward,Color(face))
	fill_shape(dark,Color(shade))
	stroke(outline,Color(edge),2.4)
	p(shade,[-2,-97,-.6,-135,2,-97])
	dot(face,0.,-107.,5.5)
	dot(shade,0.,-116.,3.5)
	dot(edge,-2.,-109.,2.)
	box(shade,-68,-12,136,5)
	box(edge,-68,-13,55,2.5)
	place(Vector2.ZERO)

func _tower(x:float,y:float,s:float,face:String,shade:String,edge:String,lit:=false) -> void:
	place(V(x,y),0.,Vector2.ONE*s)
	p(face,[-24,2,-12,-155,13,-155,21,2])
	p(shade,[-5,2,-5,-155,13,-155,22,2])
	p(face,[-17,-67,-14,-83,-9,-93,-9,-156,9,-156,11,-87,19,-68])
	p(shade,[-4,-87,-4,-151,14,-151,14,-87,20,-67,-4,-67])
	for i in [-10.,0.,10.]:
		arch("482861" if lit else shade,i,-124.,5.6,28.,"ffa957" if lit else shade)
		if lit:
			glow(V(i,-105),26.,"ff8c484a")
			box("ffbd6b",i-2.75,-98.,5.5,2.)
			p("713f66",[i-3,-105,i+3,-105,i+2,-104,i-3,-104])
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
	if lit:
		p(face,[-6,-177,-3,-177,-4,-159,-6,-159])
		arch("57325f",3,-174,5.,17.,"d36d4a")
		p("151a51",[-11,-137,11,-137,14,-126,-3,-132])
		p("788ad0",[-13,-127,-14,-131,-8,-129,-5,-132,1,-127])
		p("1c245b",[-9,-67,15,-67,15,-65,5,-61,0,-43,-2,-57])
	l(edge,[-9.,-193,-11.,-183,-8.,-175],1.5)
	l(edge,[-15,-63,-20.,-16],1.8)
	place(Vector2.ZERO)

## One tower catches the breeze, with open louvers above a sloped buttress.
## Project the two walls separately so the lee face stays in silhouette.
func _windtower() -> void:
	g("647acf","46569f",[549,342,561,283,565,204,588,195,600,331])
	g("272e79","373979",[588,195,614,200,615,272,633,336,590,338])
	p("303681",[569,248,589,238,589,308,564,302,567,264])
	for i in 3:
		var left := 568.+i*7.
		var ledge := 277.-i*2.
		var top := 220.-i*2.
		g("18205b","9d5063",[left,ledge,left,top+6,left+2,top,left+5,top+4,left+5,ledge-2])
		g("fd904600","ffab5e",[left,ledge-27,left+5,ledge-21,left+5,ledge-2,left,ledge])
		p("1e2057",[594+i*7,271+i*2,594+i*7,218+i*2,596+i*7,214+i*2,599+i*7,220+i*2,599+i*7,272+i*2])
	p("7f90de",[561,206,558,198,588,188,589,200])
	p("2b3071",[589,200,588,188,619,197,617,207])
	p("3c4488",[561,206,589,196,617,205,613,210,588,205,564,215])
	for i in 3:
		var x := 561.+i*10.
		var y := 200.-3.*i
		p("95a7f0",[x,y,x,y-9,x+5,y-11,x+5,y-1])
		p("383976",[x+5,y-11,x+8,y-9,x+8,y-1,x+5,y-1])
	for y in [244.,256.]:
		l("262763",[554,y+3,567,y],2.)
		l("8e9de1",[554,y+2,565,y-.5],.85)
		l("202460",[612,y-4,626,y-.5],2.)
	p("696ebd",[560,281,590,273,590,280,560,287])
	p("20205f",[590,273,618,280,619,286,590,280])
	p("9cb9ee",[561,282,580,276,563,284,549,341])
	glow(V(577,269),42.,"ff8b4137")

## The big indigo dome uses the same outline as its siblings but carries
## glazed ribs, a frieze, and a pierced bronze finial above the crown.
func _cupola() -> void:
	_dome(683,320,1.097,"576ec6","2f3480","9bb9f3",true)
	place(V(683,320),0.,Vector2.ONE*1.097)
	for i in 5:
		var division := -1.+i*.5
		var stripe := PackedVector2Array()
		for k in 15:
			var t := k/14.
			stripe.append(V(0,-102).bezier_interpolate(V(division*17.-8.,-86),V(division*48.-8.,-88),V(50.*division,-38),t))
		for k in range(14,0,-1):
			var t := k/14.
			stripe.append(V(0,-102).bezier_interpolate(V(division*17.-6.,-86),V(division*48.-5.,-88),V(50.*division+1.,-38),t))
		fill_shape(stripe,Color("a0bdff42" if i<2 else "6785d541"))
	p("a6c6f451",[-49,-40,-45,-59,-39,-70,-21,-80,-31,-70,-42,-38])
	p("5065bb",[-53,-42,-50,-50,-45,-50,-39,-46,-34,-50,-26,-46,-21,-50,-11,-46,-6,-50,-1,-47,-2,-40,-53,-38])
	p("3d4999",[-5,-49,2,-45,10,-50,19,-45,26,-50,33,-45,39,-49,45,-45,50,-49,52,-39,-6,-38])
	box("212564",-55,-39,110,6)
	box("97adde",-54,-39,45,1.7)
	box("4559af",-55,-35,110,1.)
	for i in 11:
		var x := -48+i*9.5
		p("a8bcef" if i<4 else "6575be",[x,-38,x+2,-36,x,-34,x-2,-36])
	# Crown catches light along the left facet.
	p("293476",[-6,-99,-2,-105,0,-137,3,-106,7,-99])
	p("cea76f",[-5,-101,0,-111,-1,-99])
	dot("794c5f",0,-107,4.8)
	p("ffdd83",[-5,-107,0,-112,-2,-104])
	dot("ef9865",0,-116,2.6)
	var crescent := PackedVector2Array()
	for j in 15:
		crescent.append(V(-7.,-131).bezier_interpolate(V(-6.,-120),V(6.,-120.),V(7.,-131),j/14.))
	for j in range(13,0,-1):
		crescent.append(V(-7.,-131).bezier_interpolate(V(-4.,-125),V(4.,-125.),V(7.,-131),j/14.))
	fill_shape(crescent,Color("ffca76"))
	p("272957",[-54,-33,52,-33,47,-26,47,-31,-48,-30])
	box("292965",-59,-12,118,6)
	box("778ad9",-56,-12,46,1.5)
	for i in 8:
		var x := -46.+i*13.
		p("869be0" if i<3 else "484e99",[x,-32,x+3,-32,x+2,-14,x,-14])
	place(Vector2.ZERO)

## Houses on the hillside form a soft, irregular band between the water
## and citadel. Most shutters are dark. A few throw light into the haze.
func _hillside() -> void:
	for block in [[123,412,57],[180,393,39],[219,405,47],[266,418,71],[360,406,72],[432,381,32],[462,372,68],[495,364,27]]:
		var x:float = block[0]
		var y:float = block[1]
		var w:float = block[2]
		box("373782",x,y,w,446.-y)
		box("5055a7",x,y,w*.25,442.-y)
		box("555caf",x-2.,y-2.,w*.54,2.)
		p("313276",[x,y,x+w,y-1,x+w,y+3,x+6,y+4])
		for i in 3:
			var lit := int(x+i)%7==0 or (i==1 and x in [180.,462.])
			var wx := x+w-6.-i*5.
			arch("e68c65" if lit else "222867",wx,y+9,2.85,6.)
			if lit:box("ffb77f",wx-1.4,y+13,2.8,2.)
	g("5f579700","7c62ae4a",[60,371,524,355,580,442,60,471])

func _bend() -> void:
	g("7777cd","6666b5",[-384,323,-120,360,112,319,225,336,500,305,715,375,1031,256,1382,336,1750,271,1750,503,-384,503])
	_tower(-271,377,.72,"7480d0","636bc3","a6aeef")
	_dome(-39,391,.78,"7786d6","6875ca","939fe8")
	_dome(223,399,.62,"7786d6","6875ca","939fe8")
	_tower(505,395,.57,"7480d0","636bc3","a6aeef")
	_dome(476,395,.85,"7786d6","6875ca","929de8")
	_tower(258,401,.68,"7480d0","636bc3","a6aeef")
	_dome(69,372,.98,"6774c6","5863b2","8a94e0")
	g("575caa","4e58ab",[-384,393,-120,401,90,371,85,360,133,360,133,377,221,395,361,399,461,375,479,375,479,352,545,352,545,371,727,366,984,341,1399,378,1750,357,1750,503,-384,503])

# Windows are grouped by facade with a few shutters still open. Keep the
# warm star shapes narrow enough to read as points outside the scope.
func _row(x: float, y: float, count: int, lit: int) -> void:
	var width := count * 6.5 + 4.
	box("1d2464",x,y-3.,width,1.7)
	box("8093d3",x-1.,y-4.,width*.78,1.)
	p("202567",[x+width,y-3,x+width+2,y-2,x+width+2,y+11,x+width,y+9])
	for i in count:
		var u := x + 5.1 + i * 6.5
		arch("212660",u,y,4.3,9.)
		if lit & (1 << i):
			arch("c45857",u,y+.8,3.55,8.2,"ffd882")
			box("ffca75",u-1.75,y+7.5,3.5,1.3)
			l("542c645d",[u-2,y+4,u+2,y+4],.68)
		else:
			box("757cc5",u-2.,y+9,4.,.72)


func _citadel() -> void:
	var light := "4b61ba"
	var dark := "313783"
	var edge := "788bd6"
	_dome(816,359,.77,light,dark,edge)
	_windtower()
	_dome(629,351,.622,light,dark,edge)
	_tower(769,331,1.114,"4052a7","2c3076","96a8e9",true)
	_cupola()
	p("373d90",[551,383,551,343,572,342,572,327,617,327,617,314,655,314,655,335,696,335,696,317,756,317,756,336,778,336,778,320,834,320,834,286,937,286,986,236,1197,230,1331,304,1729,292,1729,503,566,503])
	p("535fb6",[553,373,553,344,574,344,574,329,620,329,620,316,653,316,634,351])
	g("313784","3d4896",[-384,408,-122,408,256,385,312,407,457,404,587,358,634,356,715,341,782,365,884,320,925,318,925,287,1005,287,1121,261,1730,226,1726,503,-384,503])
	p("30347a",[581,357,581,338,621,338,621,326,663,326,663,356])
	p("4d56aa",[581,357,581,338,620,338,607,357])
	for i in 5:
		var x := 625+i*8.
		p("2b2f6e",[x,349,x,338,x+3,333,x+6,338,x+6,349])
		if i==1:p("e99661",[x+1,349,x+1,339,x+3,336,x+4,339,x+4,349])
	l("8093d7",[617,326,665,326],1.8)
	l("7181cf",[578,338,621,338],1.6)
	p("282f7c",[566,405,566,379,611,365,668,349,732,344,766,360,773,408])
	p("3f4794",[549,391,549,369,582,367,582,360,616,358,616,352,649,351,649,343,686,342,686,336,717,336,716,349])
	p("2a307a",[702,372,718,338,731,339,731,333,760,330,759,323,803,322,805,367])
	l("677cc3",[590,358,616,357],1.3)
	l("667ac2",[649,343,686,341],1.6)
	for x in [625.,633.,691.]:
		arch("ec996c" if x!=633. else "171d51",x,402.-x*.067,4.,8.)
	_row(566.,376.,4,0b1000)
	_row(590.,345.,3,0b011)
	_row(652.,350.,3,0b100)
	_row(731.,341.,4,0b0110)
	_row(699.,326.,5,0b00010)
	_row(781.,329.,3,0b101)
	_row(535.,384.,3,0b100)
	glow(V(598,351),32.,"ff765f73")
	glow(V(748,348),25.,"ff885858")
	glow(V(635,343),19.,"ff845975")
	_hillside()
	_tower(-123,424,.86,light,dark,edge,true)
	_dome(-204,419,.89,light,dark,edge)
	_dome(82,415,.68,"4153ab","303881","606dba")
	_tower(178,419,.705,"444e98","383b89","7075c6",false)
	_tower(13,405,.531,"4d59a9","343583","91a1ef")
	_dome(972,328,1.31,light,dark,edge,true)
	_tower(1074,362,1.22,light,dark,edge,true)
	_dome(1436,297,1.38,light,dark,edge,true)
	# A bank of violet air separates the hill from the dark causeway.
	g("d7dcff00","c4c9ff99",[-384,445,-126,404,139,351,605,344,944,266,1410,224,1728,329,1728,503,-384,503])
	g("c2c3ff00","dee3ff43",[74,408,228,387,545,374,758,343,982,332,770,365,639,376,486,403],0)

func _arcade() -> void:
	# Open horseshoe windows face the channel.
	g("20275c","151743",[-384,471,-120,457,203,422,444,453,514,432,514,413,551,413,551,400,591,400,591,393,730,393,730,406,807,399,929,359,1502,430,1702,354,1702,503,-384,503])
	p("30397d",[518,416,572,396,766,384,766,402,519,428])
	for i in 8:
		var x := 554.+40.*i
		var y := 425.-(x-554.)*.084
		arch("393676",x,y-4,37.,70.+3.*i)
		arch("1b1b50",x,y,35.,70.+3.*i)
		arch("4d5098",x+4,y+8,24.,63.+3.*i,"39468a")
		if i==2:
			arch("b75042",x+4,y+18,24.,53.+3.*i,"ffbd64")
			# An iron screen in silhouette, with amber light catching the stairs.
			for u in [-6.,2.,10.]:
				box("4c2845",x+u,y+35.,1.2,42.)
			for h in [37.,53.]:
				l("592642",[x-8,y+h,x+16,y+h],1.4)
			star("693443",x+7.,y+45.,4.)
			box("5a2d43",x-8.,y+68.,24.,7.)
			box("ec8950",x-8.,y+68.,24.,1.8)
			glow(V(x+4,y+47),52.,"ff91376f")
		elif i == 3:
			p("cb603f",[x-8,y+36,x-5,y+39,x-5,490,x-8,490])
			p("fa9856",[x-8,y+39,x-7,y+51,x-7,490,x-8,490])
	p("141643",[479,482,599,494,673,491,673,478,704,478,704,491,754,490,781,475,878,475,892,485,1199,479,1221,489,1780,467,1780,503,479,503])
	p("151946",[533,416,571,413,616,412,667,406,764,399,790,388,787,380])
	p("25225a",[530,411,630,398,635,383,673,383,673,393,808,378,813,388,930,358,913,392,532,419])
	l("494fa0",[552,410,803,384],1.3)
	l("3d4582",[571,415,786,391],1.2)
	for i in 7:
		var x := 577.+i*40.
		var y := 423.-(x-554.)*.084
		p("222654",[x-4,y+17,x+4,y+17,x+3,y+22,x+2,494,x-3,494,x-3,y+23])
		p("4c5291",[x-5,y+17,x+4,y+17,x-1,y+19,x-2,y+32])
		if i==1:
			p("ffb15eaf",[x+2,y+26,x+2,491,x+6,491])
	p("22235e",[473,449,497,436,530,430,530,406,565,406,565,434,590,421,590,484,505,490])
	box("141643",495.,481.,108.,17.)
	p("151740",[-384,479,-120,457,54,452,61,463,168,462,187,453,251,451,353,503,-384,503])
	p("16153f",[612,495,612,456,616,455,616,495])
	# Thin wet bands on the water-facing edge and a single lantern.
	p("654057",[609,496,640,493,672,494,646,496])
	p("ffae628d",[624,494,649,492,659,493,646,494])
	l("ffbd7968",[603,499,628,498],1.)
	p("101339",[609,449,614,443,619,449,617,459,611,459])
	g("ff8741","ffdf92",[611,450,617,450,616,457,612,457])
	dot("ffc978",614.,454.,2.3)
	glow(V(614,454),23.,"ff874678")
	# Fishing district beyond the west side of the gantry.
	for block in [[-361,454,123],[-240,440,52],[-188,421,71],[-120,433,57],[-66,416,61],[-12,451,68]]:
		var x: float = block[0]
		var y: float = block[1]
		var w: float = block[2]
		g("272d72","151744",[x,y,x+w,y-4,x+w,487,x,486])
		p("394389",[x-2,y-2,x+w,y-6,x+w,y-3,x,y+2])
		p("151740",[x,y+2,x+w,y-3,x+w,y+1,x,y+7])
		_row(x+6.,y+11.,6,0b00010 if x < -100 else 0b10010)
		box("1a1b4e",x+w-12.,y-12.,7.,11.)
		l("41489a",[x+w-12.,y-12.,x+w-5.,y-12.],1.5)
	for x in [-211.,-133.,-37.]:
		glow(V(x,495),23.,"ff8b3b59")
		l("855450",[x-7,495,x+9,494],1.3)
		dot("ffb659",x,493.,1.5)
	_palm(-224.,450.,.496,-.14)
	_palm(820.,425.,.643,-.013)
	_palm(515.,434.,.499,-.17)
	_palm(106.,465.,.879,-.22)

func _palm(x:float,y:float,s:float,angle:float) -> void:
	var ink := "1b215b"
	place(V(x,y),angle,Vector2.ONE*s)
	p(ink,[-15,7,-14,-56,-8,-112,5,-154,12,-163,2,-102,1,-48,3,7])
	dot(ink,8.,-151.,13.)
	for j in 8:
		var rot := (j%4)*.56-.76
		var f := (-1 if j<4 else 1)
		var length := .94+.195*sin(41.*j + .05*x)
		var a := PackedVector2Array()
		var leaf := pts([0,0,21,-17,51,-22,69,-18,96,1,70,-8,79,-2,55,-8,61,-3,43,-8,49,-2,32,-6,38,-1,19,-4])
		for pt in leaf:a.append(V(8,-151)+pt.rotated(rot)*V(f,1.)*length)
		fill_shape(a,Color(ink))
		if j in [0,1,4]:
			var rim := PackedVector2Array()
			for pt in pts([2,-1,20,-18,52,-23,65,-19,49,-20,21,-15]):
				rim.append(V(8,-151)+pt.rotated(rot)*V(f,1.)*length)
			fill_shape(rim,Color("3f539c"))
	p("314387",[-14,-51,-7,-110,5,-149,4,-130,-1,-111,-5,-107])
	p("101546",[-4,-95,4,-110,3,-103,-4,-93])
	p("101546",[-12,-55,2,-68,1,-64,-12,-51])
	place(Vector2.ZERO)
