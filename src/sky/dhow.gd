@tool
extends "res://src/batch/plane.gd"
## A moored dhow with two cuttable stays. All positions, impact contours,
## furling, and loose cable motion are local to this moving node.
const TAR := "10132e"
const LAMP := Vector2(347,456)
const MASTHEAD := Vector2(326,311)
const AFT := Vector2(187,476)
const BOW := Vector2(518,454)
const BOOM := Vector2(177,473)
const TIP := Vector2(425,286)
const SAIL := [189,465,419,290,393,332,374,371,352,434,313,440,257,450]
const HULL := [174,467,230,473,295,476,365,473,433,465,514,449,553,428,579,406,
	553,453,529,484,498,519,465,534,230,534,205,514]
var holes := PackedVector2Array()
var sail_holes := PackedVector2Array()
var cuts: Dictionary[Vector2,Vector3] = {}
var released := -1.
var slump := 0.
var lantern_on := true
var clock := 0.
var startled := -1000.
@onready var crew:Node2D = $Deckhands
var cloth_outline := pts(SAIL)
var hull := pts(HULL)

func _ready() -> void:
	crew.draw.connect(_sailors)

func alarm() -> void:
	if startled<0.:startled=clock

func reset() -> void:
	lantern_on = true
	startled = -1000.
	cuts.clear()
	holes.clear()
	sail_holes.clear()
	slump = 0.
	released = -1.
	queue_redraw()

func update_scene(time:float) -> void:
	clock = time
	if released>=0. and (slump<1. or _recovering()):
		slump = clampf((time-released)/.865,0.,1.)
		queue_redraw()
	crew.queue_redraw()

# The spar pivots down around its inboard heel. Its tip follows a circle,
# and the cloth_outline folds against the deck. Use this same transform for hits.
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
		draw_polyline(PackedVector2Array([MASTHEAD,_bend(foot),foot]),Color(TAR),1.5,true)
		return
	var cut:Vector3 = cuts[foot]
	var severed := Vector2(cut.x,cut.y)
	var fraction := clampf((clock-cut.z)/.865,0.,1.)
	var u := minf(1.,fraction*2.4)
	var recoil := 1.-(1.-u)*(1.-u)
	var direction := signf(foot.x-MASTHEAD.x)
	var loose := MASTHEAD+Vector2(direction*9.,minf(144.,severed.distance_to(MASTHEAD)))
	var end := severed.lerp(loose,recoil)+Vector2(-direction*sin(fraction*TAU)*27.,0.)
	var tail := severed.lerp(foot+Vector2(-direction*46.,-2.),recoil)
	draw_line(MASTHEAD,end,Color(TAR),1.5,true)
	draw_line(foot,tail,Color(TAR),1.5,true)

func hit(local:Vector2) -> String:
	if lantern_on and local.distance_to(LAMP)<11.:return "lamp"
	if _stay(local,AFT) or _stay(local,BOW):return "sail"
	var cloth := _rig().affine_inverse()*local
	if Geometry2D.is_point_in_polygon(cloth,cloth_outline):return "cloth"
	if (Geometry2D.is_point_in_polygon(local,hull)
		or Rect2(320,302,23,186).has_point(local)
		or Rect2(274,298,48,18).has_point(local)
		or Rect2(190,450,116,33).has_point(local)
		or Rect2(190,473,325,28).has_point(local)
		or Rect2(431,410+31*_duck(1),26,54-31*_duck(1)).has_point(local)
		or Rect2(380,436+22*_duck(0),21,42-22*_duck(0)).has_point(local)
		or Geometry2D.get_closest_point_to_segment(cloth,BOOM,TIP).distance_to(cloth)<5.):
		return "boat"
	return ""

func strike(local:Vector2) -> String:
	var surface := hit(local)
	match surface:
		"lamp": lantern_on = false
		"sail":
			cuts[AFT if _stay(local,AFT) else BOW] = Vector3(local.x,local.y,clock)
			if released<0.:released = clock
		"cloth":
			sail_holes.append(_rig().affine_inverse()*local)
			surface = "boat"
		"boat": holes.append(local)
	queue_redraw()
	return surface

func _paint_plane() -> void:
	# Waterline and far side of the hull.
	p("1e2d6e",[164,537,232,532,485,532,532,534,482,537,358,535])
	p("6e9cf9",[322,534,472,531,496,534,431,535])
	p("465dcb",[208,536,271,537,305,540,161,539])
	p("70a3db",[432,541,491,539,546,542])
	p(TAR,[180,465,264,471,390,465,477,452,555,428,506,465,291,487,196,480])

	if released<0.:
		l(TAR,[248,471,283,397],1.55)
	_flush()
	_cord(AFT)
	_cord(BOW)
	p("202145",[322,308,327,306,342,486,331,486])
	p("9898db",[322,307,324,307,332,452])
	if released<0.:l("151639",[326,310,351,342],1.45)
	l(TAR,[331,438,352,438,347,438,347,448],2.2)
	if lantern_on:
		glow(LAMP,102.,"f7782f9c")
		p("382141",[347,445,356,449,353,463,347,469,341,463,338,449])
		g("ffdd8a","ff8b31",[340,450,354,450,351,462,343,462])
		box("ffffc7",345.,450.,4.,12.)
		p("612d42",[338,449,347,443,355,449,350,449,347,447,342,449])
		p("412544",[346,449,348,449,348,461,346,461])
		p("40233b",[341,460,353,460,353,462,341,462])
		glow(LAMP,38.,"ffd766a4")
	_lateen()
	_cabin()
	_hull()
	for h in holes:
		place(h)
		p("be6945",[-12,-3,-6,-4,-11,-8,5,-5,13,8,4,6,-2,9,-5,4])
		p(TAR,[-8,-2,3,-4,7,2,-1,7,-4,2])
	place(Vector2.ZERO)

func _lateen() -> void:
	var rig := _rig()
	place_matrix(rig)
	l(TAR,[177,473,425,286],3.8)
	l("b4cffb",[178,471,425,285],1.36)
	g("c5d4fe","6875c9",SAIL)
	# Concave hems and long folds sharpen the sail silhouette.
	g("e5e4fd","899de3",[194,463,410,301,356,372,305,422,239,452])
	p("b7c8f8",[418,292,380,361,360,417,334,428,366,378])
	p("7882c5",[418,292,392,343,357,426,304,442,350,425,371,366])
	p("ecedfd",[206,456,409,299,288,400])
	l("9eb7d6",[419,290,393,332,374,371,352,434],.86)
	p("596bb2",[199,463,253,439,303,425,347,426,352,434,287,445])
	p("5360a2",[292,436,341,401,302,438,246,452])
	p("abb7ed",[195,463,274,441,309,437,261,450])
	p("92a2db",[269,439,366,378,331,408])

	_canvas()
	p("edf5ff",[228,450,256,439,204,460])
	if lantern_on:
		shade_shape(pts([224,457,375,372,352,434,313,440,257,450]),PackedColorArray([
			Color("ffda9500"),Color("ffda9500"),Color("ffc475e4"),
			Color("ffc47566"),Color("ffc47527")]))
		p("fff0a8",[316,440,352,429,352,434])
	else:p("cadbfc",[316,440,352,429,352,434])
	l("ffe7b7" if lantern_on else "ceccff",[194,464,257,450,313,440,352,434],1.35)
	for h in sail_holes:
		place_matrix(rig.translated_local(h))
		p("e9eaff",[-15,-2,-6,-4,-10,-9,5,-5,13,8,4,6,-2,12,-5,4])
		p("2d3481",[-8,-2,3,-4,7,2,-1,7,-4,2])
	place(Vector2.ZERO)

## A lateen is stitched from tapered lengths of canvas. The hem,
## corner patch, ropes and cloth holes all travel with the spar.
func _canvas() -> void:
	# Ochre piping on the luff, thin where it turns into the moonlight.
	g("fbf4dc","ffd9b9",[197,461,414,295,374,331,281,400])
	p("3d488f",[200,458,412,296,381,321,261,416])
	p("b5cffe",[199,462,311,378,266,416])
	g("fff3e2","c7cdfc",[224,450,397,320,341,380,307,400])
	p("fbf5d7",[237,435,243,434,258,416])
	# A gentle catenary at each bolt's edge. Small breaks in the dark
	# lines keep the broad body of the sail legible at normal scale.
	for line in [[244,436,229,449,215,456],[280,408,265,432,246,449],[315,381,307,416,286,436],[348,356,348,393,322,427],[381,331,371,368,353,400]]:
		var seam := pts(line)
		var a := seam[0]
		var b := seam[1]
		var c := seam[2]
		var d := a*.25 + b*.5 + c*.25
		p("5b629d71",[a.x,a.y,d.x,d.y,c.x,c.y,d.x-1.7,d.y])
		p("f9f8ffb5",[a.x,a.y,d.x+1.3,d.y,c.x,c.y,d.x,d.y])
	# Wrapped lacing around the spar.
	for i in 8:
		var at := BOOM.lerp(TIP, .107+i*.12)
		l(TAR,[at.x-3,at.y-3,at.x+1,at.y+4],1.8)
		l("e9cbaa",[at.x-3,at.y-3,at.x-1,at.y],1.25)
	g("cac7ee","efe3c6",[317,439,357,415,353,431])
	p("535085",[342,429,359,414,352,433])
	l("f9cf8e",[342,429,351,432],1.5)

func _stern() -> void:
	# Carved teak stern gallery. The shutters read as one shape at 1x.
	var light := "ffac5b" if lantern_on else "515db1"
	p("23214c",[190,458,245,447,293,448,309,457,252,454])
	p("5a5a94",[190,458,245,447,274,447,226,455])
	p(TAR,[200,457,264,453,292,454,292,475,201,476])
	p("303266",[265,453,289,453,289,475,265,475])
	p("4d3c6c",[292,448,309,457,265,452,244,448])
	p("14153a",[190,458,265,451,308,456,306,459,266,457,191,461])
	p("e7a568" if lantern_on else "767ec0",[189,457,265,451,303,455,265,453])
	for i in range(4):
		var x := 204.+i*15.
		var y := 458.-i*.8
		arch(light,x+5.,y,10.,18.,"fff6a8" if lantern_on else "353875")
		p("4a294c",[x+4,y+8,x+5,y+6,x+7,y+8,x+5,y+11])
		p("472749",[x,y+11,x+3,y+8,x,y+6])
		p("472749",[x+10,y+11,x+7,y+8,x+10,y+6])
		p("67415b",[x+12,y+14,x+13,y+5,x+12,y-1])
	p("22204d",[268,475,268,460,287,460,288,475])
	for i in 4:
		box("715577" if lantern_on else "434583",269,464+2*i,16.,.6)
	if lantern_on:glow(V(232,472),67.,"f4953a68",.57)

func _inlay() -> void:
	# A turquoise sheer strake punctuated by a gilded eight-point rosette.
	# Blue wood faces the water. Carved brass cools if the lamp goes out.
	var bronze := "b55f4b" if lantern_on else "535d9a"
	var gilding := "e49e5d" if lantern_on else "889cca"
	g("202448","242456",[201,495,266,500,290,505,444,491,451,488,508,479,462,509,407,513,258,522,222,512])
	p("192044",[193,481,265,487,444,472,499,461,469,479,296,504,215,497])
	p("1a4365",[183,477,301,483,438,471,481,462,531,444,510,461,452,480,337,492,218,489,197,487])
	p("245375",[191,479,294,488,427,475,472,468,335,491,212,489])
	p("2d3155",[191,489,289,492,394,484,503,459,469,475,366,495,230,499])
	p("8382be",[187,477,271,483,194,480])
	p("a795ae",[511,459,553,429,532,445])
	p("161737",[220,510,362,510,483,486,516,466,479,493,383,513,273,519,226,515])
	p("42457b",[208,498,227,514,250,525,231,524])
	p("494681",[230,518,311,518,247,520])
	p("393a70",[326,520,390,510,476,495,401,513])
	p("373866",[443,515,487,501,530,465,498,497,469,511])
	p("161737",[367,502,415,493,431,495])
	p("17142e",[230,503,266,506,330,505,287,509])
	l(bronze,[203,489,290,494],1.6)
	l(bronze,[290,494,374,490],1.6)
	l(bronze,[374,490,454,479],1.6)
	l(bronze,[454,479,517,457],1.6)
	# Swept prow. The iron cap follows the existing hit contour.
	p("354683",[485,484,519,448,553,430,540,447,525,460,505,470])
	p(TAR,[495,472,526,448,564,424,546,445,517,463])
	p(gilding,[499,474,536,446,550,435,533,451])
	p("be774c" if lantern_on else "7175ba",[551,434,571,414,542,451])
	p("cba36a" if lantern_on else "7074ae",[491,476,535,446,519,460])
	p("1e3c61",[470,485,487,465,518,456,495,485])
	star(bronze,490.,471.,15.)
	star(gilding,490.,471.,11.)
	star("182644",490.,471.,9.)
	star("4287a5",490.,471.,6.)
	p(gilding,[487,471,490,468,493,471,490,474])
	for i in 9:
		var x := 217.+i*28.
		var y := 488.-absf(x-292.)*.065-maxf(x-378.,0.)*.087
		p("5e849d",[x-9,y,x,y-2,x+9,y,x,y+2])
		p(gilding,[x-2,y,x,y-2,x+2,y,x,y+2])
	for i in 6:
		var x := 254.+i*22.
		var y := 501.-(x-308.)*.032
		dot("0b1230",x,y,3.6)
		dot("693c55" if lantern_on else "2a3057",x,y,2.5)

func _cabin() -> void:
	_stern()
	p(TAR,[296,470,296,460,317,459,317,469,367,468,367,480,295,480])
	for i in range(11):
		var x := 286.+i*22.
		var h := 477.-maxf(0.,x-343.)*.165
		p(TAR,[x,h-13,x+3,h-13,x+4,h+3,x+1,h+4])
	l("13162c",[286,464,343,464,477,442,535,424],2.8)
	l("8492da",[283,463,343,463,477,441,534,423],1.2)

func _hull() -> void:
	g("332351","101135",HULL)
	p("242045",[178,469,273,476,377,476,465,462,519,449,567,417,526,462,450,490,336,499,203,493])
	p("151639",[222,500,329,505,438,492,527,466,484,516,407,534,230,534])
	p("37386b",[174,467,230,473,295,476,365,473,433,465,518,448,564,415,537,451,471,465,360,479,225,478])
	p("110f2e",[229,531,394,521,490,498,538,466,497,520,455,534,231,534])
	p(TAR,[491,518,530,468,578,409,565,441,529,485])
	p(TAR,[502,453,532,412,522,446])
	_inlay()
	var rail := "ec9651" if lantern_on else "6368b1"
	l(rail,[166,465,233,472,295,475,365,472,433,464,514,448,552,427,583,401],3.5)
	p("8f9cdb",[166,462,241,471,190,468])
	l("5556a4",[237,528,337,526,413,519],1.7)
	if lantern_on:
		p("ffcf78",[241,472,289,473,381,469,366,474,303,477])
		p("a74449",[244,478,304,479,385,474,325,482])
		glow(V(329,475),102.,"d857346f",.49)
		for x in [254.,276.,298.,320.,342.,364.]:
			dot("f8a558",x,501.-(x-308.)*.032,1.72)
			dot("ffce7d",x,500.-(x-308.)*.032,.62)

func _duck(i:int) -> float:
	return smoothstep(.13,.63,clock-startled-.12*i) if startled>=0. else 0.

func _shape(color:String, flat:Array) -> void:
	crew.draw_colored_polygon(pts(flat),Color(color))

func _sailors() -> void:
	var pulse := sin(clock*4.245)
	var bend := sin(clock*3.6+.581)
	_shape("8d2040",[323,307,307,302+pulse*4,274,306+bend*6,291,310+3*bend+2*pulse,271,317+bend*6,307,313+pulse*4,323,315])
	_shape("ff5543",[323,307,307,302+pulse*4,274,306+bend*6,308,307+pulse*4,323,310])
	for i in 2:
		var pos := V(390.,468.) if i==0 else V(446.,459.)
		var duck := _duck(i)
		var sway := sin(clock*1.646+.12+i*2.)
		var direction := -1. if i==1 else 1.
		var size := .94+.32*i
		var cap := "df7236" if i==0 else "c1d1f9"
		var jacket := "302248" if i==0 else "222953"
		var rim := "fa9857" if lantern_on else "7981b6"
		crew.draw_set_transform(pos,-.035*sway+.28*duck*direction,Vector2(direction*size,size-.52*duck))
		# Keep the lower hem anchored to the deck during a duck.
		_shape(TAR,[-8,1,-5,-15,-7,-24,-4,-26,-2,-26,-4,-32,-3,-36,4,-35,4,-30,3,-28,1,-28,1,-26,5,-25,4,-17,8,0])
		_shape(jacket,[-6,0,-4,-19,-6,-24,-2,-26,2,-23,2,-18,-2,-16,-3,-4])
		_shape("5f689b",[-7,-24,-3,-26,-5,-23,-5,-18])
		_shape("ad5f4b" if i==0 else "8a3752",[-5,-15,5,-17,5,-15,-5,-14])
		_shape(cap,[-6,-31,-4,-36,2,-37,6,-34,2,-34,-2,-33])
		_shape("733052" if i==0 else "5b5f91",[-6,-31,-2,-33,4,-34,0,-32,-3,-32,-7,-26])
		_shape("ffe1a9" if lantern_on else "c7ccf2",[-4,-36,2,-37,4,-36,-4,-35])
		if i==0:
			# One sailor gestures towards the bow as the other listens.
			var reach := 17.-duck*2.
			var wrist := -19.+sway*1.4+duck*5.
			_shape(TAR,[2,-23,5,-24,9,-16,reach-4,wrist,reach-2,wrist-3,reach-2,wrist-1,reach+1,wrist-2,reach-1,wrist+1,8,-12])
			_shape(rim,[3,-24,5,-24,9,-16,8,-16])
			_shape(TAR,[-6,-23,-4,-21,-8,-15,-7,-9,-10,-15])
		else:
			_shape(TAR,[-5,-25,-8,-24,-13,-15,-3,-11,-3,-14,-9,-16])
			_shape(TAR,[3,-25,6,-25,10,-17,7,-11,6,-14,7,-17,3,-19])
			_shape(rim,[4,-26,6,-25,10,-17,7,-19])
			_shape(rim,[4,-33,4,-29,2,-28,3,-30])
		_shape("d58456" if lantern_on else "5d6394",[4,-15,8,0,5,-3])
	crew.draw_set_transform(Vector2.ZERO)
