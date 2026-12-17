@tool
extends "res://src/ink.gd"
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
	var hit:Vector3 = cuts[foot]
	var severed := Vector2(hit.x,hit.y)
	var fraction := clampf((clock-hit.z)/.865,0.,1.)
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
	var material := hit(local)
	match material:
		"lamp": lantern_on = false
		"sail":
			cuts[AFT if _stay(local,AFT) else BOW] = Vector3(local.x,local.y,clock)
			if released<0.:released = clock
		"cloth":
			sail_holes.append(_rig().affine_inverse()*local)
			material = "boat"
		"boat": holes.append(local)
	queue_redraw()
	return material

func _draw() -> void:
	# Waterline and far side of the hull.
	p("1e2d6e",[164,537,232,532,485,532,532,534,482,537,358,535])
	p("6e9cf9",[322,534,472,531,496,534,431,535])
	p("465dcb",[208,536,271,537,305,540,161,539])
	p("70a3db",[432,541,491,539,546,542])
	p(TAR,[180,465,264,471,390,465,477,452,555,428,506,465,291,487,196,480])

	if released<0.:
		l(TAR,[248,471,283,397],1.55)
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
		glow(LAMP,38.,"ffd766a4")
	_lateen()
	_cabin()
	_hull()
	for h in holes:
		draw_set_transform(h)
		p("be6945",[-12,-3,-6,-4,-11,-8,5,-5,13,8,4,6,-2,9,-5,4])
		p(TAR,[-8,-2,3,-4,7,2,-1,7,-4,2])
	draw_set_transform(Vector2.ZERO)

func _lateen() -> void:
	var rig := _rig()
	draw_set_transform_matrix(rig)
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

	p("edf5ff",[228,450,256,439,204,460])
	if lantern_on:
		draw_polygon(pts([224,457,375,372,352,434,313,440,257,450]),PackedColorArray([
			Color("ffda9500"),Color("ffda9500"),Color("ffc475e4"),
			Color("ffc47566"),Color("ffc47527")]))
		p("fff0a8",[316,440,352,429,352,434])
	else:p("cadbfc",[316,440,352,429,352,434])
	l("ffe7b7" if lantern_on else "ceccff",[194,464,257,450,313,440,352,434],1.35)
	for h in sail_holes:
		draw_set_transform_matrix(rig.translated_local(h))
		p("e9eaff",[-15,-2,-6,-4,-10,-9,5,-5,13,8,4,6,-2,12,-5,4])
		p("2d3481",[-8,-2,3,-4,7,2,-1,7,-4,2])
	draw_set_transform(Vector2.ZERO)

func _cabin() -> void:
	var light := "f5a053" if lantern_on else "515db1"
	p("23214c",[190,458,245,447,293,448,309,457,252,454])
	p("40438b",[190,458,245,447,274,447,226,455])
	p(TAR,[200,457,264,453,292,454,292,475,201,476])
	for i in range(4):
		var x := 206.+i*15.
		p(light,[x,473,x,460,x+5,456,x+10,460,x+10,474])
	p("303266",[265,453,289,453,289,475,265,475])
	p("4d3c6c",[292,448,309,457,265,452,244,448])
	p(TAR,[296,470,296,460,317,459,317,469,367,468,367,480,295,480])
	if lantern_on:glow(V(232,472),67.,"f4953a68",.57)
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
	var rail := "ec9651" if lantern_on else "6368b1"
	l(rail,[166,465,233,472,295,475,365,472,433,464,514,448,552,427,583,401],3.5)
	p("8f9cdb",[166,462,241,471,190,468])
	l("935365" if lantern_on else "464d9b",[193,487,281,493,368,491,454,478,517,459],1.9)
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
		var cap := "da7146" if i==0 else "abbfee"
		crew.draw_set_transform(pos,-.035*sway+.3*duck*direction,Vector2(direction*(.94+.32*i),.94+.32*i-.52*duck))
		_shape(TAR,[-7,2,-7,-13,-4,-27,5,-26,5,-16,8,-3,7,1])
		_shape(TAR,[-8,-18,-5,-26,4,-26,10,-16,5,-15,4,-19,0,-15,-4,-21,-9,-11])
		_shape(TAR,[-2,-25,-4,-33,-1,-36,4,-35,5,-29,2,-28,2,-24])
		_shape(cap,[-5,-32,-3,-36,4,-37,6,-34,2,-35])
		_shape("4e5590",[-7,-17,-6,-26,-4,-26])
		if lantern_on:
			_shape("d88050",[3,-26,7,-22,9,-18,5,-21])
			_shape("ffb765",[-5,-34,-1,-37,4,-37,-2,-36])
		if i==0:
			_shape(TAR,[7,-16,17,-22+sway*2,15,-18+sway*2,8,-13])
	crew.draw_set_transform(Vector2.ZERO)
