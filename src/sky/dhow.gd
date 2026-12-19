@tool
extends "res://src/batch/plane.gd"
## A moored dhow with two cuttable stays. All positions, impact contours,
## furling, and loose cable motion are local to this moving node.
const Breeze := preload("res://src/air/breeze.gd")
const Pennant := preload("res://src/actors/pennant.gd")
@onready var pennant := Pennant.new(Vector2(324.,310.), true)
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
const JACKET := [-4,1,-6,-10,-2,-12,-2,-15,1,-15,1,-12,5,-10,4,1]
const SASH := [-5,0,5,-2,5,.5,-5,2]
const FACE := [-3,0,-4,-6,-3,-9,3,-8,4,-6,3.3,-2,1,.6,-2,0]
const WRAP := [-6,-4,-4,-9,2,-10,5,-7,2,-7,-2,-6]
const TAIL := [-6,-4,-2,-6,4,-7,0,-5,-3,-5,-7,1]
const BROW := [-4,-9,2,-10,4,-9,-4,-8]
var startled := -1000.
var injured := -1
var _impact := 0.
var _brace := 0.
@onready var crew:Node2D = $Deckhands
var cloth_outline := pts(SAIL)
var hull := pts(HULL)

func _ready() -> void:
	add_child(pennant)
	pennant.use_parent_material = true
	move_child(pennant, crew.get_index())
	crew.draw.connect(_sailors)

func alarm() -> void:
	if startled<0.:startled=clock

func reset() -> void:
	pennant.begin_round()
	injured = -1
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
	pennant.present(time)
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
	# The breeze catches the bag of sail as the spar releases. Its
	# heel stays pinned and the fabric still gathers on the deck.
	if slump > 0. and slump < 1.:
		tip.x += Breeze.flow(clock, MASTHEAD.x) * 24. * sin(PI*slump)
	var mat := Transform2D(Vector2.RIGHT,(tip-Vector2.RIGHT*(TIP.x-BOOM.x))/(TIP.y-BOOM.y),Vector2.ZERO)
	mat.origin = BOOM-mat*BOOM
	return mat

func _recovering() -> bool:
	for cut in cuts.values():
		if clock-cut.z<.95:return true
	return false

# Approximate a loosened stay with a hanging arc. Sample the same curve for shots and ink.
func _stay_points(foot:Vector2) -> PackedVector2Array:
	var sag := smoothstep(0.,.44,slump)*26.
	if sag == 0.:return PackedVector2Array([MASTHEAD,foot])
	var points := PackedVector2Array()
	for i in 13:
		var u := i/12.
		points.append(MASTHEAD.lerp(foot,u)+V(0,4.*u*(1.-u)*sag))
	return points

func _stay(q:Vector2, foot:Vector2) -> bool:
	if cuts.has(foot):return false
	var points := _stay_points(foot)
	for i in range(1,points.size()):
		if Geometry2D.get_closest_point_to_segment(q,points[i-1],points[i]).distance_squared_to(q)<25.:
			return true
	return false

func _cord(foot:Vector2) -> void:
	if not cuts.has(foot):
		draw_polyline(_stay_points(foot),Color(TAR),1.68,true)
		return
	var cut:Vector3 = cuts[foot]
	var severed := Vector2(cut.x,cut.y)
	var fraction := clampf((clock-cut.z)/.865,0.,1.)
	var direction := signf(foot.x-MASTHEAD.x)
	# A wave runs down each severed end. Let the end nearest the mast
	# overshoot and settle while the lower length gathers on the deck.
	var drop := smoothstep(0.,.55,fraction)
	var swing := sin(fraction*TAU*1.7)*(1.-fraction)*(1.-fraction)
	var length := minf(151.,severed.distance_to(MASTHEAD))
	var tow := 0. if fraction >= 1. else .16 * Breeze.flow(clock, MASTHEAD.x) * sin(PI*fraction)
	var plumb := V(.044*direction+tow,1.).normalized().rotated(swing*.45*direction)
	var falling := PackedVector2Array()
	var landing := PackedVector2Array()
	var grounded := foot+V(-direction*minf(51.,severed.distance_to(foot)),-2.)
	for i in 13:
		var u := i/12.
		var arch := u*(1.-u)*4.
		var lag := sin((fraction*3.-u)*TAU)*arch*drop*(1.-fraction)
		var hanging := MASTHEAD+plumb*length*u
		falling.append(MASTHEAD.lerp(severed,u).lerp(hanging,drop)+V(direction*length*.136*lag,0))
		var slack := foot.lerp(grounded,u) + V(0,5.*arch)
		landing.append(foot.lerp(severed,u).lerp(slack,drop)+V(-24.*direction,8.)*lag)
	draw_polyline(falling,Color(TAR),1.63,true)
	draw_polyline(landing,Color(TAR),1.63,true)

func crew_at(local: Vector2) -> int:
	if not Rect2(343,394,160,93).has_point(local): return -1
	for i in [1,0]:
		if i != injured and _aboard(local,i): return i
	return -1

func hit(local:Vector2) -> String:
	if crew_at(local) >= 0: return "body"
	if pennant.hit(local) == "rope": return "rope"
	if lantern_on and local.distance_to(LAMP)<11.:return "lamp"
	if _stay(local,AFT) or _stay(local,BOW):return "sail"
	var cloth := _rig().affine_inverse()*local
	if Geometry2D.is_point_in_polygon(cloth,cloth_outline):return "cloth"
	if (Geometry2D.is_point_in_polygon(local,hull)
		or Rect2(320,302,23,186).has_point(local)
		or Rect2(190,450,116,33).has_point(local)
		or Rect2(190,473,325,28).has_point(local)
		or Geometry2D.get_closest_point_to_segment(cloth,BOOM,TIP).distance_to(cloth)<5.):
		return "boat"
	return ""

func strike(local:Vector2) -> String:
	var surface := hit(local)
	match surface:
		"rope": return pennant.resolve_shot(local)
		"body":
			var sailor := crew_at(local)
			_brace = _duck(sailor)
			_impact = clock
			injured = sailor
			crew.queue_redraw()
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
	# The waterline is drawn by the channel shader under the hull.
	p(TAR,[180,465,264,471,390,465,477,452,555,428,506,465,291,487,196,480])

	if released<0.:
		l(TAR,[248,471,283,397],1.55)
	_flush()
	_cord(AFT)
	_cord(BOW)
	p("202145",[322,308,327,306,342,486,331,486])
	p("9898db",[322,307,324,307,332,452])
	if released<0.:l("151639",[326,310,351,342],1.45)
	_lateen()
	# The lamp hangs on the near side of the mast. Keep it visible and
	# shootable even when the loose canvas has settled onto the rail.
	l(TAR,[331,438,352,438],2.2)
	l(TAR,[347,438,347,448],1.6)
	if lantern_on:
		glow(LAMP,102.,"f7782f9c")
		p("382141",[346,436,348,436,348,445,346,445])
		p("382141",[347,445,356,449,353,463,347,469,341,463,338,449])
		g("ffdd8a","ff8b31",[340,450,354,450,351,462,343,462])
		box("ffffc7",345.,450.,4.,12.)
		p("612d42",[338,449,347,443,355,449,350,449,347,447,342,449])
		p("412544",[346,449,348,449,348,461,346,461])
		p("40233b",[341,460,353,460,353,462,341,462])
		glow(LAMP,38.,"ffd766a4")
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
	# Once the spar drops to the rail, loop the slack canvas between ties.
	var gather := smoothstep(.46,.8,slump)
	if gather>0.:
		for j in 4:
			var a := BOOM.lerp(TIP,.24+.138*j)
			var b := a+V(39.,-29.)
			var belly := a.lerp(b,.54)+V(2.,69.+14.*sin(j*2.))
			var dim := Color("273267",gather)
			var fold := Color("bacdf4",gather)
			shade_shape(PackedVector2Array([a,b,b.lerp(belly,.69),belly,a.lerp(belly,.77)]),
				PackedColorArray([dim,dim,fold,dim,fold]))
			fill_shape(PackedVector2Array([a,b,belly]),Color("c7d7ff",.38*gather))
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
			var y: float = 501.-(x-308.)*.032
			dot("f8a558",x,y,1.72)
			dot("ffce7d",x,y-1.,.62)
			# Soft traces on the wet hull beneath the cabin lights.
			g("ff8a473c","ff8a4700",[x-2,y+2,x+2,y+2,x+3,y+10,x-3,y+10])
		p("fff1ae",[279,474,309,473,365,471,337,474,291,475])
		p("fff4bc",[437,462,465,457,451,461,441,462])

func _fall(i: int) -> float:
	return smoothstep(.025,.54,clock-_impact) if i == injured else 0.

func _duck(i:int) -> float:
	if i == injured: return _brace*(1.-_fall(i))
	return smoothstep(.12,.62,clock-startled-.115*i) if startled>=0. else 0.

# Deckhands keep their original scale. Bend the coat at the waist and tuck the
# chin on the way down, so their silhouettes and aim contours stay together.
func _station(i:int) -> Transform2D:
	var size := .94+.32*i
	var home := Transform2D(0.,V(size if i==0 else -size,size),0.,V(390,468) if i==0 else V(446,459))
	# The stricken sailor falls outwards onto the deck. The other ducks.
	if i != injured: return home
	var fall := _fall(i)
	return home * Transform2D(-1.55*fall, V(-2.4*sin(PI*fall),-4.8*fall))

func _torso(i:int, duck:float) -> Transform2D:
	var sway := sin(clock*1.646+.12+i*2.)
	var belt := V(-5.*duck,-15.+7.*duck)
	return Transform2D(.033*sway + .976*duck,belt)

func _head(i:int, body:Transform2D, duck:float) -> Transform2D:
	var nod := sin(clock*2.64+2.4*i)*.071
	return body*Transform2D(nod+.31*sin(PI*duck)+.08*duck,V(.35,-12.2))

func _coat(body:Transform2D, duck:float) -> PackedVector2Array:
	var knee := V(6.+6.*duck,-5.-5.*duck)
	return PackedVector2Array([V(-8.-5.*duck,.6),body*V(-5,-2),body*V(4,-1.5),knee,V(8,0)])

func _aboard(local:Vector2, i:int) -> bool:
	var q := _station(i).affine_inverse()*local
	if absf(q.x)>24. or q.y < -42. or q.y>2.:return false
	var duck := _duck(i)
	var body := _torso(i,duck)
	var face := _head(i,body,duck).affine_inverse()*q
	for part in [FACE,WRAP,TAIL,BROW]:
		if Geometry2D.is_point_in_polygon(face,pts(part)): return true
	var chest := body.affine_inverse()*q
	if Geometry2D.is_point_in_polygon(chest,pts(JACKET)) or Geometry2D.is_point_in_polygon(chest,pts(SASH)):
		return true
	if Geometry2D.is_point_in_polygon(q,_coat(body,duck)): return true
	for front in [true,false]:
		var sleeve := _sleeve(i,body,duck,front)
		if sleeve[1].distance_squared_to(q) <= 1.65*1.65: return true
		for piece in _arm_parts(sleeve,i==0 and front):
			if Geometry2D.is_point_in_polygon(q,piece): return true
	return false

func _shape(color:String, flat:Array) -> void:
	crew.draw_colored_polygon(pts(flat),Color(color))

# Overtopping wavelets interrupt the straight waterline. Only the near lip
# is painted over the hull, the trailing wake runs on the channel plane.
func _wash() -> void:
	for i in 7:
		var phase := 1.89*clock + 2.39*i
		var pulse := .5 + .5*sin(phase)
		var x := 222. + 42.*i + 8.*cos(phase)
		var y := 534. - 2.*pulse + 1.1*sin(.74*phase)
		var width := 13. + 20.*pulse
		var crest := 1.4 + 2.5*pulse
		crew.draw_colored_polygon(PackedVector2Array([
			V(x-width,y+1),V(x-4.,y-crest),V(x+2.,y-crest*.4),
			V(x+width,y-.4),V(x+4.,y+2.5)
		]),Color("233882",.20+.48*pulse))
		if i == 3 or i == 5: continue
		var glint := Color("ffbc71") if i == 1 and lantern_on else Color("abcaff")
		crew.draw_colored_polygon(PackedVector2Array([
			V(x-width*.74,y+.1),V(x-4.,y-crest),V(x-1.,y-crest*.67),
			V(x+width*.59,y-.5),V(x-4.,y-crest*.38)
		]),Color(glint,pulse*.64))


# Six stitched panels between the fixed yard and the free hem. The crease
# travels from the leech to the tack, with the body lagging the rope.
# Keep the painted silhouette and hit contour fixed to the same spar.
const HEAD := [Vector2(189,465),Vector2(244,426),Vector2(280,399),Vector2(315,372),
	Vector2(348,347),Vector2(381,322),Vector2(419,290)]
const FOOT := [Vector2(189,465),Vector2(230,455),Vector2(268,447),Vector2(312,439),
	Vector2(351,433),Vector2(373,370),Vector2(419,290)]
const NIGHT := Color("171844")
const PEARL := Color("feffff")
const HONEY := Color("ffae47")

func _cloth_light() -> void:
	var taut := 1.-smoothstep(.4,.74,slump)
	if taut <= 0.: return
	var rig := _rig()
	crew.draw_set_transform_matrix(rig)
	var gust := Breeze.pulse(clock, MASTHEAD.x)
	var last: Vector2 = HEAD[0]
	var last_lift := 0.
	for i in range(1,HEAD.size()):
		var a:Vector2 = HEAD[i]
		var b:Vector2 = FOOT[i]
		var phase := clock*3.34 + i*.88
		var lift := (.44+.56*gust)*sin(phase)+.22*sin(phase*1.84+.4)
		var pull := (1.+.67*lift)*taut
		var waist := a.lerp(b,.57) + V(-.128,-.04)*a.distance_to(b)*pull
		var far:Vector2 = HEAD[i-1]
		var hem:Vector2 = FOOT[i-1]
		# Paint the light and shade together so they share the curved seam
		# even when the breeze runs against the falling spar.
		var front := Color(PEARL,(.66+.28*last_lift)*taut)
		var back := Color(NIGHT,(.26+.21*lift)*taut)
		var top := Color(PEARL,.35*taut)
		var base := Color(NIGHT,.12*taut)
		if i==1:
			crew.draw_polygon(PackedVector2Array([far,a,waist,b]),PackedColorArray([front,top,back,base]))
		elif i==HEAD.size()-1:
			crew.draw_polygon(PackedVector2Array([far,a,hem,last]),PackedColorArray([top,base,back,front]))
		else:
			crew.draw_polygon(PackedVector2Array([far,a,waist,b,hem,last]),PackedColorArray([top,top,back,base,base,front]))
		if i<HEAD.size()-1:
			var edge := V(1.68+.62*lift,0.)
			crew.draw_colored_polygon(PackedVector2Array([a,waist+edge,b,waist]),Color(PEARL,.52*pull))
			crew.draw_polyline(PackedVector2Array([a,waist,b]),Color(NIGHT,.29*taut),.64,true)
			# A travelling lick of moonlight catches sewn bias tape.
			var sheen := maxf(0.,.52+.48*sin(phase-.8))
			var head := a.lerp(waist,.12+.58*sheen)
			var tail := head.lerp(waist,.63)
			crew.draw_colored_polygon(PackedVector2Array([
				a,head+V(1.9,0.),tail,head-V(.35,0.)
			]),Color(PEARL,taut*sheen))
		last = waist
		last_lift = lift
	for spot in sail_holes:
		# A split leaves two loose lips on the downwind side.
		var flap := sin(14.*clock+.16*spot.x)*.85+sin(19.*clock)*.33
		crew.draw_set_transform_matrix(rig.translated_local(spot))
		crew.draw_colored_polygon(PackedVector2Array([
			V(-16,-2),V(-8,-3),V(-12,-8),V(3,-4),V(12,6),V(3,4),V(-3,8)
		]),Color("20204b"))
		crew.draw_colored_polygon(PackedVector2Array([
			V(4,-4),V(-4,-1),V(-18.-4.*flap,-7.+2.*flap)
		]),Color("fff2db"))
		crew.draw_colored_polygon(PackedVector2Array([
			V(4,3),V(-14.+3.*flap,10.+2.*flap),V(-3,1)
		]),Color("a2b4ef"))
	crew.draw_set_transform(Vector2.ZERO)


# Broken rows of reflected sky skim across wet teak as the hull rocks.
# These lights belong to the water side, not the deck lantern.
func _caustics() -> void:
	for i in 8:
		var phase := clock*1.65 + i*1.39
		var x := 247.+i*32.+11.*sin(phase)
		var y := 525.-maxf(0.,x-331.)*.092 + 2.2*sin(phase*.67)
		var pulse := .5+.5*cos(phase+1.7)
		var rise := V(0,7.+14.*pulse)
		var w := 8.+17.*pulse
		var glint := Color("86c9ff",.055+.21*pulse)
		var fade := Color(glint,0.)
		crew.draw_polygon(PackedVector2Array([
			V(x-w,y),V(x-6,y)-rise,V(x+5,y)-rise*.6,V(x+w,y-1.),V(x+2,y+1.)
		]),PackedColorArray([fade,fade,fade,fade,glint]))
		crew.draw_colored_polygon(PackedVector2Array([
			V(x-w,y+1.),V(x-1.,y-.9),V(x+w,y-2.),V(x-4.,y+.51)
		]),glint)


func deck_flame() -> float:
	return .89+.08*sin(clock*4.36)+.06*cos(clock*8.92) if lantern_on else 0.


func _brass() -> void:
	if not lantern_on:return
	var flame := deck_flame()
	crew.draw_texture_rect(AURA,Rect2(LAMP-V(68,66),V(136,132)),false,Color(HONEY,.71*flame))
	crew.draw_texture_rect(GLINT,Rect2(LAMP-V(41,6),V(82,12)),false,Color("ffda8b",.84*flame))
	crew.draw_colored_polygon(PackedVector2Array([
		LAMP+V(-1.,5.),LAMP+V(-1.3,-.4),LAMP+V(.6*sin(clock*9.),-5.*flame),
		LAMP+V(1.3,-1.),LAMP+V(.7,5.)
	]),Color("ffffcd"))
	# Warm glint along the wet gilding.
	var reflection := 324.+9.*sin(2.1*clock)
	crew.draw_texture_rect(GLINT,Rect2(reflection-94.,466.,188.,15.),false,Color(HONEY,.66*flame))
	for i in 6:
		var x := 254.+22.*i
		var y := 501.-(x-308.)*.032
		var intensity := .49+.25*sin(clock*2.85+i*.73)
		crew.draw_texture_rect(AURA,Rect2(x-21.,y-21.,42.,42.),false,Color(HONEY,intensity))
	for i in 6:
		var x := 254.+22.*i
		var y := 501.-(x-308.)*.032
		crew.draw_colored_polygon(PackedVector2Array([
			V(x-1.6,y),V(x,y-1.9),V(x+1.6,y),V(x,y+1.3)
		]),Color("fff6c4",flame))


func _sailors() -> void:
	_cloth_light()
	_brass()
	_caustics()
	_wash()
	for i in 2:
		var home := _station(i)
		var duck := _duck(i)
		var body := _torso(i,duck)
		var rim := "fa9857" if lantern_on else "7981b6"
		var coat := _coat(body,duck)
		var seam := body*V(-2.,-.5)
		# Keep feet grounded as each deckhand folds onto the rail.
		var foot := home.origin+V(0.,.7+1.7*i)
		var reach := (19.+i*4.)*(1.-.42*duck)
		var cast := V(1.,-.18)*reach*(1. if lantern_on else -.61)
		var edge := cast.normalized().orthogonal()
		crew.draw_polygon(PackedVector2Array([
			foot-edge*2.,foot+cast-edge*.8,foot+cast+edge*.8,foot+edge*2.
		]),PackedColorArray([Color(TAR),Color(TAR,.05),Color(TAR,.15),Color(TAR,.84)]))
		crew.draw_set_transform_matrix(home)
		crew.draw_colored_polygon(coat,Color(TAR))
		crew.draw_colored_polygon(PackedVector2Array([coat[0],coat[1],seam,V(-4.-5.*duck,-2.)]),Color("424575" if i==0 else rim))
		crew.draw_colored_polygon(PackedVector2Array([coat[2],coat[3],coat[4],V(3,-2)]),Color("473851" if i==0 else "39406b"))
		crew.draw_colored_polygon(PackedVector2Array([coat[3],coat[4],coat[4]-V(2.4,3)]),Color(rim if i==0 else "61739e"))
		crew.draw_set_transform_matrix(home*body)
		_shape(TAR,JACKET)
		_shape("302248" if i==0 else "242c59",[-5,0,-6,-10,-2,-12,3,-7,2,0])
		_shape("5f689b",[-6,-10,-2,-12,-5,-8,-5,-4])
		_shape("ad5f4b" if i==0 else "8a3752",SASH)
		_shape(rim,[-5,0,2,-1.4,-4,.6])
		crew.draw_set_transform_matrix(home*_head(i,body,duck))
		_shape(TAR,FACE)
		_shape("df7236" if i==0 else "c1d1f9",WRAP)
		_shape("733052" if i==0 else "5b5f91",TAIL)
		_shape("ffe1a9" if lantern_on else "c7ccf2",BROW)
		_shape(rim,[4,-6,3.3,-2,1,.6,2.6,-2.4])
		crew.draw_set_transform_matrix(home)
		_arm(_sleeve(i,body,duck,true),rim,i==0)
		_arm(_sleeve(i,body,duck,false),"484b78",false)
	crew.draw_set_transform(Vector2.ZERO)

# One sailor gestures. The other listens with a hand at his waist.
# On alarm a forearm comes up to guard the head before both crouch.
func _sleeve(i:int, body:Transform2D, duck:float, front:bool) -> PackedVector2Array:
	if front:
		var raise := sin(PI*duck)
		var pulse := sin(clock*2.94)+.68*sin(clock*1.42)
		var elbow := V(9,-16) if i==0 else V(11,-17)
		var wrist := V(16,-19.+1.38*pulse) if i==0 else V(5,-13)
		return PackedVector2Array([body*V(4,-9),
			(elbow.lerp(V(12,-7),duck)+V(1,-2)*raise).lerp(V(0,-21),_fall(i)),
			(wrist.lerp(V(14,-17),duck)+V(4,-6)*raise).lerp(V(2,-13),_fall(i))])
	return PackedVector2Array([body*V(-5,-9),
		(V(-9,-15) if i==0 else V(-11,-16)).lerp(V(-8,-10),duck),
		(V(-6,-10) if i==0 else V(-4,-13)).lerp(V(-6,-2),duck)])

func _arm_parts(joints:PackedVector2Array, gesture:bool) -> Array[PackedVector2Array]:
	var shoulder := joints[0]
	var elbow := joints[1]
	var wrist := joints[2]
	var upper := (elbow-shoulder).normalized().orthogonal()
	var fore := (wrist-elbow).normalized().orthogonal()
	var palm := wrist-fore.orthogonal()*1.9
	var parts: Array[PackedVector2Array] = [
		PackedVector2Array([shoulder-upper*2.,shoulder+upper*2.,elbow+upper*1.6,elbow-upper*1.6]),
		PackedVector2Array([shoulder+upper,shoulder+upper*2.,elbow+upper*1.6,elbow+upper]),
		PackedVector2Array([elbow-fore*1.72,elbow+fore*1.72,palm+fore,palm-fore])
	]
	if gesture:
		parts.append(PackedVector2Array([wrist-fore,wrist+fore*2.5,palm+fore,palm+fore*1.5-fore.orthogonal()*1.6,palm-fore]))
	return parts

func _arm(joints:PackedVector2Array, edge:String, gesture:bool) -> void:
	var parts := _arm_parts(joints,gesture)
	for index in parts.size():
		crew.draw_colored_polygon(parts[index],Color(edge if index==1 else TAR))
	crew.draw_circle(joints[1],1.65,Color(TAR),true,-1.,false)
