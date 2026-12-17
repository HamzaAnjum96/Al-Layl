extends Node2D
## Layers are cached canvas commands. Only the deckhands, streamers and birds
## need to redraw each frame. The air and water share one continuous backdrop.
const PAINT := preload("res://src/harbor.gdshader")
const SUN := Vector2(423,250)
const SAIL := [189,465, 419,290, 374,360, 345,436, 286,442]
const HULL := [178,475, 254,483, 364,481, 451,469, 537,448, 564,429, 534,473, 493,511, 477,534, 223,534]
const OLD_ROSE := "a54859"
const WINE := "713659"
const PLUM := "60315c"
const IRIS := "492957"
const TAR := "251938"
var paper: Node2D
var sky := ShaderMaterial.new()
var stream: Node2D
var wind: Node2D
var mist: Node2D
var district: Node2D
var shore: Node2D
var birds: Node2D
var dhow: Node2D
var crew: Node2D
var clock := 0.
var startled := -1000.
var holes := PackedVector2Array()
var sail_holes := PackedVector2Array()
var released := -1.
var slump := 0.
const MASTHEAD := Vector2(326,311)
const AFT := Vector2(187,476)
const BOW := Vector2(518,454)
const BOOM := Vector2(177,473)
const TIP := Vector2(425,286)
var cuts: Dictionary[Vector2,Vector3] = {}

func _layer(paint:Callable, parent:Node=self) -> Node2D:
	var layer := Node2D.new()
	parent.add_child(layer)
	layer.draw.connect(func() -> void:
		paper = layer
		paint.call()
	)
	return layer

func _ready() -> void:
	sky.shader = PAINT
	stream = _layer(func() -> void:paper.draw_rect(Rect2(-125,-120,1850,1140),Color.WHITE))
	stream.material = sky
	wind = _layer(_ribbons)
	mist = _layer(_hills)
	district = _layer(_town)
	shore = _layer(_embankment)
	dhow = _layer(_ship)
	crew = _layer(_sailors,dhow)
	birds = _layer(_gulls)
	update_scene(0.,Vector2.ZERO)

func update_scene(time:float, drift:Vector2) -> void:
	clock = time
	if not wind:return
	var breeze := Vector2(32.*sin(time*.053),0.)
	sky.set_shader_parameter("seconds",time)
	sky.set_shader_parameter("sun_center",SUN+drift*Vector2(26.,10.))
	wind.position = breeze + drift*Vector2(24.,9.)
	mist.position = drift*Vector2(21.,7.)
	district.position = drift*Vector2(17.,5.)
	shore.position = drift*Vector2(11.,3.)
	dhow.position = drift*Vector2(6.,1.)+Vector2(4.5*sin(.4*time),1.44*sin(1.23*time))
	birds.position = drift*Vector2(14.,4.)
	if released>=0. and (slump<1. or _recovering()):
		slump = clampf((time-released)/.865,0.,1.)
		dhow.queue_redraw()
	crew.queue_redraw()
	birds.queue_redraw()

func alarm() -> void:
	if startled < 0.:startled=clock

func reset() -> void:
	startled = -1000.
	cuts.clear()
	holes.clear()
	sail_holes.clear()
	slump = 0.
	released = -1.
	if dhow:dhow.queue_redraw()

# The spar pivots down around its inboard heel. Its tip follows a circle,
# and the canvas folds against the deck. Use this same transform for hits.
func _rig() -> Transform2D:
	var drop := minf(1.,pow(slump/.754,2.))
	if slump>.754:drop -= .096*sin((slump-.754)*PI/.246)
	var tip := (TIP-BOOM).rotated(drop*.525)
	var mat := Transform2D(Vector2.RIGHT,(tip-Vector2.RIGHT*(TIP.x-BOOM.x))/(TIP.y-BOOM.y),Vector2.ZERO)
	mat.origin = BOOM-mat*BOOM
	return mat

func _recovering() -> bool:
	for cut in cuts.values():
		if clock-cut.z<.95:return true
	return false

func _bend(foot:Vector2) -> Vector2:
	var slack := smoothstep(0.,.44,slump)
	return foot.lerp(MASTHEAD,.5)+Vector2(signf(foot.x-MASTHEAD.x)*19.,38.)*slack

func _stay(q:Vector2, foot:Vector2) -> bool:
	if cuts.has(foot):return false
	var bend := _bend(foot)
	return (Geometry2D.get_closest_point_to_segment(q,MASTHEAD,bend).distance_to(q)<5.
		or Geometry2D.get_closest_point_to_segment(q,bend,foot).distance_to(q)<5.)

func _cord(foot:Vector2) -> void:
	if not cuts.has(foot):
		paper.draw_polyline(PackedVector2Array([MASTHEAD,_bend(foot),foot]),Color(TAR),1.5,true)
		return
	var hit:Vector3 = cuts[foot]
	var severed := Vector2(hit.x,hit.y)
	var fraction := clampf((clock-hit.z)/.865,0.,1.)
	var u := minf(1.,fraction*2.4)
	var recoil := 1.-(1.-u)*(1.-u)
	var direction := signf(foot.x-MASTHEAD.x)
	var loose := MASTHEAD+Vector2(direction*9.,minf(144.,severed.distance_to(MASTHEAD)))
	var end := severed.lerp(loose,recoil)+Vector2(-direction*sin(fraction*TAU)*27.,0.)
	var tail := severed.lerp(foot+Vector2(-direction*46.,-2.),recoil)
	paper.draw_line(MASTHEAD,end,Color(TAR),1.5,true)
	paper.draw_line(foot,tail,Color(TAR),1.5,true)

func boat_hit(p:Vector2) -> bool:
	var q := p-dhow.position
	var cloth := _rig().affine_inverse()*q
	return (Geometry2D.is_point_in_polygon(q,_pts(HULL))
		or Geometry2D.is_point_in_polygon(cloth,_pts(SAIL))
		or Rect2(320,302,26,186).has_point(q)
		or Rect2(274,298,48,18).has_point(q)
		or Rect2(190,450,116,33).has_point(q)
		or Rect2(190,473,325,28).has_point(q)
		or Rect2(431,410+31*_duck(1),26,54-31*_duck(1)).has_point(q)
		or Rect2(380,436+22*_duck(0),21,42-22*_duck(0)).has_point(q)
		or _stay(q,AFT) or _stay(q,BOW)
		or Geometry2D.get_closest_point_to_segment(cloth,BOOM,TIP).distance_to(cloth)<5.)

func strike(p:Vector2) -> void:
	var q := p-dhow.position
	var cloth := _rig().affine_inverse()*q
	if _stay(q,AFT) or _stay(q,BOW):
		cuts[AFT if _stay(q,AFT) else BOW] = Vector3(q.x,q.y,clock)
		if released<0.:released = clock
	elif Geometry2D.is_point_in_polygon(cloth,_pts(SAIL)):
		sail_holes.append(cloth)
	else:
		holes.append(q)
	dhow.queue_redraw()

func _pts(a:Array) -> PackedVector2Array:
	var v := PackedVector2Array()
	for i in range(0,a.size(),2):v.append(Vector2(a[i],a[i+1]))
	return v

func _ink(col:String, a:Array) -> void:
	paper.draw_colored_polygon(_pts(a),Color(col))

func _fade(a:Array, colors:Array) -> void:
	var c := PackedColorArray()
	for value in colors:c.append(Color(value))
	paper.draw_polygon(_pts(a),c)

func _line(col:String, w:float, a:Array) -> void:
	paper.draw_polyline(_pts(a),Color(col),w,true)

func _ribbons() -> void:
	# The long shapes crossing the sunrise are deliberately much wider
	# than the small wind-cuts. Seams in this layer track no roofline.
	_fade([-152,-80,1173,-80,621,41,490,55,-152,228],
		["222655","261b49","812350","8f2d55","f04d39"])
	_ink("e657542b",[-113,116,127,41,353,21,87,75,217,47,-122,145])
	_ink("ae334f70",[364,50,637,-80,1090,-65,902,-29])
	_fade([-120,270,253,114,485,66,274,135,186,146],
		["e74543","fa4842","ff61542c","e54932","ff6343"])
	_ink("ff815981",[209,170,288,132,379,115])
	_ink("fd725680",[280,160,309,146,507,90])
	_fade([444,175,609,119,750,100,1110,-52,772,116,640,132],
		["f4633399","f5573a","ff875a","d33b4170","ff7943","fa7144"])
	_ink("fe674581",[607,148,786,124,938,76,786,133])
	_ink("ffb55957",[450,234,758,176,962,172,706,195])
	_ink("ffbb784e",[588,224,764,199,735,206])
	_ink("fff9b934",[207,327,388,300,470,296,371,313])
	_ink("fff49139",[388,347,560,300,684,282,494,321])
	_ink("54204b5c",[1048,158,1402,-84,1740,-85,1760,0])

func _hills() -> void:
	_fade([-100,393,180,355,322,397,505,382,734,338,1040,336,1750,320,1750,499,-100,499],
		["c04456","d65858","ec8052","ee7954","dd5e54","d25050","a03e56","8d4654","bb6059"])
	_ink("da6060",[-100,393,124,347,224,379,257,378,317,401,328,490,-100,502])
	_ink("d95d51",[440,401,583,371,661,344,737,351,764,366,601,449])
	# The pale outer district sits in the sun haze.
	_ink("e97456",[332,424,465,391,465,382,496,382,496,388,514,388,514,373,
		531,373,531,363,545,363,545,370,567,370,567,344,582,344,582,360,
		641,360,638,384,731,390,732,458,482,485])
	_ink("d55e55",[550,392,575,361,609,360,609,336,652,335,656,348,666,348,666,344,
		673,344,674,329,682,329,682,321,712,324,712,339,733,339,734,324,760,324,760,410])
	for p in [[128,360,.45],[612,333,.36],[942,303,.57]]:
		_tower(Vector2(p[0],p[1]),p[2],"dc6153","b54852","ad3d50")

func _tower(base:Vector2, s:float, front:String, side:String, slits:String) -> void:
	paper.draw_set_transform(base,0.,Vector2.ONE*s)
	_ink(front,[-52,48,-33,-29,-33,-117,-39,-123,-39,-134,-26,-139,-26,-128,-12,-134,
		-12,-145,-1,-149,0,-139,15,-145,15,-156,28,-161,28,-138,23,-132,23,-29,36,21])
	_ink(side,[28,-161,39,-155,39,-144,44,-142,44,-153,54,-147,54,-122,50,-116,50,-32,
		69,8,36,21,23,-29,23,-132,28,-138])
	_ink(side,[-33,-117,23,-143,23,-136,-33,-108])
	_ink(slits,[23,-143,54,-127,54,-122,23,-136])
	for j in 3:
		var x := -25.+16.*j
		var h := -103.-j*7.
		_ink(slits,[x,-29,x,h+9,x+4,h,x+9,h+5,x+9,-32])
		_ink("ff995999",[x+2,-33,x+5,h+14,x+8,-35])
	for j in 2:
		var x := 28.+11.*j
		var h := -123.+j*6.
		_ink(slits,[x,-37,x,h+10,x+3,h,x+7,h+11,x+7,-35])
	for y in [-58.,-83.]:
		_ink(side,[-51,y,-33,y-7,-33,y-1,-51,y+6])
		_ink(slits,[50,y,66,y+7,66,y+13,50,y+5])
	paper.draw_set_transform(Vector2.ZERO)

func _town() -> void:
	_ink(OLD_ROSE,[-90,371,34,376,59,406,96,398,225,367,272,378,272,412,432,430,
		520,396,586,390,587,385,673,358,676,334,730,330,862,262,954,198,1159,184,
		1270,162,1715,138,1725,505,-90,505])
	_palm(485.,412.,.38,.13,OLD_ROSE)
	_palm(903.,288.,.51,.27,OLD_ROSE)
	_tower(Vector2(829,303),.69,"d15050",OLD_ROSE,WINE)
	_tower(Vector2(725,350),.845,"e56850","ac4151",WINE)
	_ink("ef7851",[695,339,703,298,707,331,724,334,724,344])
	_ink("e46a56",[724,328,758,316,758,288,770,288,770,310,783,310,783,294,798,294,
		798,304,842,295,857,259,938,249,916,393,729,428])
	# Amber parapet in the last band of direct sun.
	_ink("d75b50",[840,282,919,260,919,245,947,237,947,225,966,220,966,232,1006,223,1006,209,
		1022,203,1022,217,1058,210,1058,198,1077,196,1077,301,893,353])
	_ink("ff9157",[917,260,918,245,964,231,948,249])
	_ink("ffa960",[693,362,704,344,747,340,781,311,803,311,766,376])
	_ink("ee7853",[780,315,786,293,796,291,796,309,854,286,838,334])
	_ink("cc5050",[805,360,882,281,901,277,900,284,941,273,941,259,954,259,954,269,
		1003,250,1003,245,1034,236,1211,160,1211,400])
	# The old quarter is an interlocking pair of angular silhouette planes.
	_ink("9d4358",[473,412,526,394,526,384,552,381,552,390,619,372,619,355,655,346,
		655,362,679,358,679,345,724,331,724,317,747,312,747,326,809,313,
		809,296,820,293,820,325,864,292,897,297,897,271,926,264,925,432,501,471])
	_ink("873658",[566,414,643,379,687,378,686,353,757,341,757,363,784,366,784,333,804,333,804,340,
		876,320,877,300,919,282,919,260,937,256,937,289,974,286,974,304,1040,296,1103,359,1093,444,581,481])
	_ink(WINE,[416,489,526,430,623,391,788,386,923,362,1015,353,1133,337,1360,351,1572,411,1774,499,-116,499])
	_ink("723051",[713,400,835,333,835,357,877,359,877,343,885,343,885,356,941,349,
		941,322,978,313,979,343,997,343,997,338,1021,333,1021,449,740,454])

func _palm(x:float,y:float,s:float,angle:float,ink:String) -> void:
	paper.draw_set_transform(Vector2(x,y),angle,Vector2.ONE*s)
	_ink(ink,[-16,6,-15,-56,-8,-112,5,-154,12,-163,2,-102,1,-48,3,5])
	for j in 10:
		var rot := (j%5)*.436-.91
		var f := (-1 if j<5 else 1)
		var length := .8+.17*sin(41.*j)
		var a := PackedVector2Array()
		var leaf := _pts([0,0,21,-17,51,-22,69,-18,96,1,70,-8,79,-2,55,-8,61,-3,
			43,-8,49,-2,32,-6,38,-1,19,-4])
		for pt in leaf:
			a.append(Vector2(8,-151)+pt.rotated(rot)*Vector2(f,1.)*length)
		paper.draw_colored_polygon(a,Color(ink))
	paper.draw_set_transform(Vector2.ZERO)

func _embankment() -> void:
	_ink(IRIS,[-120,465,39,469,201,489,347,493,573,483,591,463,603,463,
		603,454,665,450,665,438,773,438,773,421,856,414,856,403,914,411,917,387,
		1108,353,1364,362,1725,389,1725,507,-120,507])
	_palm(613,472,.994,.12,PLUM)
	_palm(839,447,.625,-.03,PLUM)
	_palm(774,453,.423,-.17,PLUM)
	_ink(PLUM,[564,458,578,435,607,435,608,459,693,459,694,423,737,424,737,426,
		753,426,754,439,816,439,816,414,866,404,944,429,941,467,628,476])
	_ink(IRIS,[542,485,595,458,655,455,679,461,709,452,732,450,759,443,879,442,920,386,
		990,422,1274,426,1118,502,566,501])
	for p in [Vector2(713,465),Vector2(721,465),Vector2(871,452),Vector2(899,448),Vector2(925,445)]:
		paper.draw_rect(Rect2(p,Vector2(3,7)),Color("ff9f55"))
	_ink("352453",[531,501,611,492,648,494,678,487,687,472,746,475,752,487,838,485,
		856,479,876,479,878,466,902,466,902,450,960,450,966,438,1080,428,1170,443,1170,505,602,505])

func _ship() -> void:
	# Short reflections beneath the keel and the cast triangles of its sails.
	_ink("342044ad",[175,533,474,531,523,539,390,541,406,546,264,542,173,545,209,538])
	_ink("42245297",[271,546,461,542,389,548,457,550,197,555,294,550,210,547])
	_ink("6a375e89",[228,560,308,555,378,557,421,554,459,562,371,560,363,568,335,562,274,565])
	_ink("503264ab",[200,564,293,562,201,572,123,569])
	_ink("23204b84",[146,577,362,571,254,576,260,581,86,583])
	var rig := _rig()
	if released<0.:
		_line(TAR,2.1,[248,471,283,397])
		_line(TAR,1.8,[342,473,351,424])
	_cord(AFT)
	_cord(BOW)
	_ink("441d39",[322,308,327,306,342,486,331,486])
	_ink("f1844a",[325,309,327,309,336,431])
	paper.draw_set_transform_matrix(rig)
	_line("44213a",4.,[177,473,425,286])
	_ink("ffba61",[190,466,419,290,374,360,345,436,295,443])
	_fade([196,462,416,293,293,417],["ffe1a0","ffca69","ffdc92"])
	_ink("ffd68d",[293,417,416,293,361,381,325,438])
	_fade([293,417,325,438,288,443,193,464],["e5764b","f8994d","e57748","d3694a"])
	_ink("ffe995",[315,438,297,443,345,436,361,381])
	_ink("daa068",[347,435,361,381,416,292,375,361])
	_ink("b5414490",[195,464,415,293,202,462])
	_ink("ffda8f",[206,457,412,299,286,410])
	_ink("c9604a",[285,435,340,436,345,441])
	_ink("ffb557",[275,438,292,442,336,473])
	_line("e77040",1.4,[197,460,416,291])
	_line("542139",1.8,[184,469,201,479,208,458])
	for h in sail_holes:
		paper.draw_set_transform_matrix(rig.translated_local(h))
		_ink("f9ae63",[-18,-1,-6,-4,-10,-9,5,-5,13,8,4,6,-2,12,-5,4])
		_ink(TAR,[-8,-2,3,-4,7,2,-1,7,-4,2])
	paper.draw_set_transform(Vector2.ZERO)
	if released<0.:_line("40223d",1.5,[326,310,351,342])
	# Low, triangular aft shade with a lit edge.
	_ink("51213d",[190,460,232,450,295,452,309,464,258,459])
	_ink("6f2d47",[190,460,232,450,261,455,239,456])
	for x in [196.,233.,283.]:
		_ink(TAR,[x,456,x+3,456,x+7,484,x+2,482])
	_ink(TAR,[213,482,230,469,260,470,267,482,276,480,277,472,315,471,321,487,242,491])
	for i in range(12):
		var x := 273.+i*22.
		var h := 483.-maxf(0.,x-342.)*.162
		_ink("442033",[x,h-13,x+3,h-13,x+4,h+3,x+1,h+4])
	_line("452039",2.,[183,466,269,469,341,469,408,460,512,443,543,428])
	_line("ff9a4a",1.,[284,468,343,468,477,446])
	_ink("2d1734",HULL)
	_fade([197,498,274,498,437,483,527,458,473,528,220,524],
		["3b1c36","462140","422042","39183c","221633","291938"])
	_ink("1c1834",[245,518,406,503,526,468,486,516,477,534,222,534,205,508])
	_ink("572241",[177,474,249,476,363,474,442,464,511,449,536,438,580,400,557,441,517,460,372,481,232,487])
	_ink("fa8042",[166,472,252,477,360,475,455,462,506,450,547,431,583,399,
		558,429,512,455,454,469,359,482,258,485,176,477])
	_ink("ffc66b",[218,475,338,475,382,471,354,478,286,480])
	_ink("f34a23",[346,482,473,464,522,449,467,468])
	_ink("2a1a36",[470,523,527,476,562,426,586,395,574,425,541,470,481,529])
	_ink(TAR,[505,453,548,403,526,445])
	_line("ad4544",2.3,[200,496,308,498,420,485,533,457])
	_line("ea6842",1.65,[218,526,320,531,410,525])
	_ink("c76043",[474,533,516,530,496,533,502,535,397,536])
	for h in holes:
		paper.draw_set_transform(h)
		_ink("f9ae63",[-18,-1,-6,-4,-10,-9,5,-5,13,8,4,6,-2,12,-5,4])
		_ink(TAR,[-8,-2,3,-4,7,2,-1,7,-4,2])
		paper.draw_set_transform(Vector2.ZERO)

func _duck(i:int) -> float:
	return smoothstep(.13,.63,clock-startled-.12*i) if startled>=0. else 0.

func _sailors() -> void:
	var pulse := sin(clock*4.245)
	var bend := sin(clock*3.6+.581)
	_ink("a32033",[323,307,307,302+pulse*4,274,306+bend*6,291,310+3*bend+2*pulse,271,317+bend*6,307,313+pulse*4,323,315])
	_ink("ff5843",[323,307,307,302+pulse*4,274,306+bend*6,308,307+pulse*4,323,310])
	for i in 2:
		var p := Vector2(390.,472.) if i==0 else Vector2(446.,462.)
		var duck := _duck(i)
		var sway := sin(clock*1.646+.12+i*2.)
		var direction := -1. if i==1 else 1.
		paper.draw_set_transform(p,-.026*sway+.3*duck*direction,Vector2(direction*(.91+.32*i),.91+.32*i-.63*duck))
		_ink(TAR,[-7,2,-7,-13,-4,-27,5,-26,5,-16,8,-3,7,1])
		_ink(TAR,[-8,-18,-5,-26,4,-26,10,-16,5,-15,4,-19,0,-15,-4,-21,-9,-11])
		_ink(TAR,[-2,-25,-4,-33,-1,-36,4,-35,5,-29,2,-28,2,-24])
		_ink("b85745",[3,-33,5,-32,3,-28,4,-31])
		_ink("793046",[-7,-17,-6,-26,-4,-26])
		_ink("dc6048",[3,-26,7,-22,9,-18,5,-21])
		if i==0:
			_ink(TAR,[7,-16,17,-22+sway*2,15,-18+sway*2,8,-13])
			_ink("a33840",[-6,-31,-4,-34,1,-36,6,-33])
		else:
			_ink("cc5645",[-5,-32,-3,-36,4,-37,6,-34,2,-35])
		paper.draw_set_transform(Vector2.ZERO)

func _gulls() -> void:
	# Orbit within the open band between the sun and the wind towers.
	for i in range(7):
		var dist := float(i)/6.
		var seconds := clock-startled
		var fly := clampf(seconds*.392,0.,1.) if startled >= 0. else 0.
		var phase := i*.54+clock*(.41+dist*.14)
		var yaw := sin(i+.33)
		var bird := Vector2(539.+dist*187.+17.*cos(phase),161.-dist*67.+17.*sin(phase)+11.*cos(i*2.34))
		bird += Vector2(yaw*261.,-345.)*fly*fly
		var flap := pow(.5+.5*sin(i+.41+clock*(8.8+float(i)*.33)),3.)*12.-4.
		var ink := "3e2042" if i<3 else "592245"
		paper.draw_set_transform(bird,cos(phase)*.38,Vector2.ONE*(1.06-dist*.62))
		_ink(ink,[-11,flap,-5,-5,0,-2,5,-6,13,flap,5,-3,0,2,-5,-3])
		paper.draw_set_transform(Vector2.ZERO)
