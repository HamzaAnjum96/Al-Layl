extends Node2D
## Cut-paper figures. The shoes touch y = 0 and the head reaches y = -200.
## The public hand point and the hit outlines are ready as soon as pose returns.
const BLACK := Color("0a0912")
const NIGHT := Color("151325")
const PALE := Color("fff0d0")
const COOL := Color("ccc5c9")
const ICE := Color("fffaf0")
const BRASS := Color("dc8d3d")
const GOLD := Color("ffd876")
const RED := Color("ed2341")
const WINE := Color("8f1034")

# Main cloth, light, shade, deep fold, trousers, trouser edge.
const DYES := {
	"courier":[Color("064354"), Color("176579"), Color("082b41"), Color("091831"), Color("10162b"), Color("1b2c49")],
	"buyer":[Color("fffaec"), Color("fffef8"), Color("c9cad8"), Color("8992a9"), Color("f7efdf"), Color("b3bbce")],
	"guard":[Color("343781"), Color("5457a2"), Color("22235b"), Color("16163c"), Color("1a1b43"), Color("35356c")],
	"porter":[Color("e98a17"), Color("ffbb33"), Color("be4e1b"), Color("7f2430"), Color("472539"), Color("733143")],
	"sailor":[Color("dd3925"), Color("fd6931"), Color("ae1b30"), Color("701734"), Color("391b3f"), Color("612a4b")]
}

var hand := Vector2.ZERO
var _paper: Array[PackedVector2Array] = []
var _pigment := PackedColorArray()
var _contour: Array[PackedVector2Array] = []
var _frame := Transform2D.IDENTITY
var _side := 1
var _role := "courier"
var _action := "idle"
var _dye: Array
var _time := 0.
var _run := 0.
var _duck := 0.
var _down := 0.
var _reach := 0.
var _alarm := 0.

# Art is described facing right. Mirror completed contours once, including
# those under the sleeve, so input is independent of the render frame.
func _cut(color:Color, points:Array, solid:=false) -> void:
	var poly := PackedVector2Array()
	poly.resize(points.size() >> 1)
	for i in poly.size():
		var p := _frame*Vector2(points[2*i],points[2*i+1])
		p.x *= _side
		poly[i] = p
	_paper.append(poly)
	_pigment.append(color)
	if solid: _contour.append(poly)

func _draw() -> void:
	for i in _paper.size():
		draw_colored_polygon(_paper[i],_pigment[i])

func hit(local:Vector2) -> bool:
	for poly in _contour:
		if Geometry2D.is_point_in_polygon(local,poly):
			return true
		# Catch a narrow seam between adjacent sleeves or at the ankles.
		var prev := poly[-1]
		for next in poly:
			var near := Geometry2D.get_closest_point_to_segment(local,prev,next)
			if local.distance_squared_to(near)<6.25:
				return true
			prev = next
	return false

func pose(role:String, action:String, t:float, progress:float, facing:int) -> void:
	_paper.clear()
	_pigment.clear()
	_contour.clear()
	_role = role if DYES.has(role) else "courier"
	_action = action
	_dye = DYES[_role]
	_side = -1 if facing<0 else 1
	_time = t
	var p := clampf(progress,0.,1.)
	var ease := smoothstep(0.,1.,p)
	_run = 1. if action=="run" else 0.
	_reach = ease if action=="offer" or action=="receive" else 0.
	_alarm = ease if action=="startle" else 0.
	_duck = ease if action=="duck" else 0.
	_down = ease if action=="down" else 0.
	var phase := TAU*p
	var beat := _run*cos(phase)
	var breath := (1.-_run)*(1.-_down)*sin(t*2.64+_dye[0].r*4.)
	var hip := Vector2(3.*_reach-6.*_alarm-17.*_duck,-91.+.63*breath+4.*_alarm)
	var lean := .023+.145*_reach-.294*_alarm+.879*_duck+.31*_run
	hip.y += _run*(13.-8.*beat*beat)+_duck*47.
	hip = hip.lerp(Vector2(1,-19),_down)
	lean = lerpf(lean,-1.485,_down)
	var body := Transform2D(lean,hip)
	var neck := body*Vector2(3,-72)
	var nod := lean*.49+.092*_reach-.098*_alarm+.203*_duck+.026*breath-.781*_down
	var head := Transform2D(nod,neck)
	var shoulder := body*Vector2(14 if _role=="buyer" else 11,-60)
	var outer := body*Vector2(-12,-59)
	var rear := hip+Vector2(-28 - 10*_reach,10.+breath)
	var tip := hip+Vector2((36 if _role=="buyer" else 29)+breath,13)
	if action=="offer" or action=="receive":
		var arc := 4.*_reach*(1.-_reach)
		tip = Vector2(26,-105).lerp(Vector2(90,-112),_reach)
		tip.y -= arc*(11. if action=="offer" else 6.)
	elif _run>0.:
		tip = shoulder+Vector2(9+48*beat,47-23*beat-8*beat*beat+6*sin(phase))
		rear = outer+Vector2(2-48*beat,48+19*beat-10*beat*beat-6*sin(phase))
	elif _alarm>0.:
		tip = tip.lerp(shoulder+Vector2(53,-14),_alarm)
		rear = rear.lerp(outer+Vector2(-44,44),_alarm)
	elif _duck>0.:
		tip = tip.lerp(neck+Vector2(4,-22),_duck)
		rear = rear.lerp(hip+Vector2(-13,37),_duck)
	elif _down>0.:
		tip = tip.lerp(hip+Vector2(-15,11),_down)
		rear = rear.lerp(hip+Vector2(-87,6),_down)
	hand = Vector2(_side*tip.x,tip.y)
	if _role=="courier":
		_scarf(body*Vector2(-6,-68),beat)
	_arm(outer,rear,false)
	_leg(hip,1,p)
	_leg(hip,-1,p)
	_tails(hip,lean,beat)
	_frame = body
	_torso()
	_frame = head
	_head()
	_frame = body
	_collar()
	_arm(shoulder,tip,true)
	queue_redraw()

# The Y axis of each piece points down its bone. Rotating the cross section
# preserves the widths of the wrist, shoe and cuff as the joint bends.
func _bone(a:Vector2,b:Vector2,length:float) -> void:
	var v := b-a
	var unit := v.normalized()
	_frame = Transform2D(Vector2(unit.y,-unit.x),v/length,a)

func _joint(a:Vector2,b:Vector2,radius:float,side:float) -> Vector2:
	var v := b-a
	var turn := Vector2(-v.y,v.x).normalized()
	var bend := sqrt(maxf(0.,radius*radius-.25*v.length_squared()))
	return (a+b)*.5+turn*bend*side

func _leg(hip:Vector2, side:int, cycle:float) -> void:
	var near := side<0
	var foot := Vector2(side*(15.+_alarm*8.),-4.)
	var roll := 0.
	if _run>0.:
		# Each shoe stays down through the support half. The trailing heel
		# lifts first, then the knee drives the free foot past the other leg.
		var f := fposmod(cycle+(0. if near else .5),1.)
		var recover := maxf(0.,2.*f-1.)
		var lift := sin(recover*PI)
		foot.x = 42.-184.*f if f<=.5 else lerpf(-50.,42.,smoothstep(.13,1.,recover))
		foot.y -= lift*(39.-22.*recover)
		roll = lift*(1.36-1.62*recover)
	if _duck>0.:
		foot.x = lerpf(foot.x,-41. if near else 15.,_duck)
	if _down>0.:
		foot = foot.lerp(Vector2(71 if near else 88,-4),_down)
	var root := hip+Vector2(side*6,1.)
	var knee := _joint(root,foot,43.7,-1.)
	if _down>0.:
		knee = knee.lerp(Vector2(35,-35 if near else -14),_down)
	# Keep the heel planted while a bent shin rotates about the ankle.
	knee.y = minf(knee.y,-14.)
	var cant := absf((knee-foot).normalized().x)
	var ankle := foot+Vector2.UP*(5.5*smoothstep(.36,.98,cant))
	var face:Color = _dye[4]
	var shade:Color = _dye[5]
	if _role=="buyer":
		if not near:face=shade
		_bone(root,knee,44.)
		_cut(face,[-10,-5, 9,-3, 7,46, -5,48],true)
		_cut(shade,[-10,-5,-3,0, -5,44, -6,43])
		_bone(knee,ankle,43.)
		_cut(face,[-6,-4,7,-4,6,17,9,43,-7,43,-4,26],true)
		_cut(shade,[-6,-2,-1,5,-4,39,3,43,-7,43,-5,24])
	else:
		var loose := _role=="porter" or _role=="sailor"
		if not near:face=NIGHT
		_bone(root,knee,44.)
		if loose:
			_cut(face,[-13,-4,9,-5,16,20,12,36,8,50,-6,51,-15,24],true)
			_cut(shade,[2,-1,9,-4,16,20,9,39,8,21])
		else:
			_cut(face,[-9,-4,9,-4,6,20,7,43,3,49,-6,47],true)
			_cut(shade,[5,18,7,43,3,46,3,37])
		_bone(knee,ankle,43.)
		_cut(face,[-6,-4,6,-3,6,12,4,30,4,43,-5,43,-8,10],true)
		if loose:
			_cut(shade,[-8,1,10,-2,7,12,-4,18,-9,12],true)
		_cut(BLACK,[-7,13,6,14,4,39,7,44,-5,45,-6,25],true)
		_cut(NIGHT,[-7,12,7,14,6,18,-7,17])
	_frame = Transform2D(roll,foot)
	_cut(BLACK,[-5,-7,4,-7,8,0,19,3,17,4,-6,4],true)
	_cut(NIGHT,[-5,-4,3,-5,8,0,15,2,3,1])

func _arm(shoulder:Vector2,tip:Vector2,front:bool) -> void:
	var open := front and (_action=="offer" or _action=="receive")
	var angle := (tip-shoulder).angle()
	if open:angle = -.045 if _action=="offer" else .053
	elif _run>0.:angle -= .2
	elif _down>0.:angle=lerp_angle(angle,-.03 if front else PI,_down)
	elif _alarm>0.:angle=lerp_angle(angle,-.89 if front else 2.,_alarm)
	elif _duck>0.:angle=lerp_angle(angle,-2.7 if front else 1.,_duck)
	var wrist := tip-Vector2.RIGHT.rotated(angle)*12.
	var elbow := _joint(shoulder,wrist,31.6,1.)
	if _down>0.:elbow=elbow.lerp((shoulder+wrist)*.5+Vector2(0,-5),_down)
	var coat:Color = _dye[0] if front else _dye[2]
	var edge:Color = _dye[1] if front else _dye[3]
	var shade:Color = _dye[2] if front else _dye[3]
	_bone(shoulder,elbow,32.)
	_cut(coat,[-8,-5,4,-6,8,1,6,27,5,35,-5,36,-8,26],true)
	_cut(shade,[-8,-5,-2,0,-3,15,-8,26])
	_cut(edge,[4,-6,8,1,6,23,5,3])
	_bone(elbow,wrist,32.)
	if _role=="sailor" or _role=="porter":
		_cut(BLACK,[-6,-3,6,-3,6,11,3,34,-4,34,-6,12],true)
		_cut(edge,[-8,-3,7,-4,9,4,6,10,-7,9],true)
		_cut(shade,[-8,-1,6,4,7,9,-7,8])
		if _role=="sailor":_cut(PALE,[-4,25,4,23,4,29,-4,29])
	else:
		_cut(coat,[-7,-4,6,-4,7,18,5,32,-6,32,-7,17],true)
		_cut(shade,[-7,-4,-2,5,-3,28,-6,31])
		_cut(edge,[1,-1,6,-3,6,14])
		if _role=="buyer":
			_cut(NIGHT,[-6,25,6,27,6,31,-6,30])
			_cut(ICE,[-5,29,5,30,5,34,-5,34],true)
			_cut(GOLD,[-2,26,1,23,4,26,1,29])
		if _role=="guard" or _role=="courier":
			_cut(NIGHT,[-6,22,6,20,6,32,-6,32])
			_cut(GOLD if _role=="guard" else BRASS,[-6,22,6,20,6,23,-6,25])
	_frame = Transform2D(angle,wrist)
	if open and _action=="offer":
		_cut(BLACK,[-2,-3,2,-4,7,-6,10,-5,6,-2,12,-1,13,0,11,2,7,4,2,4,-2,3],true)
	elif open or (_alarm>0. and front):
		_cut(BLACK,[-2,-3,4,-4,9,-7,10,-5,7,-2,15,-3,14,-1,11,2,6,4,-2,3],true)
	elif _run>0.:
		_cut(BLACK,[-2,-4,4,-5,9,-6,12,-3,11,4,4,6,-2,3],true)
	else:
		_cut(BLACK,[-3,-3,3,-4,8,-5,9,-4,7,-2,12,-2,13,1,9,4,4,4,-3,3],true)

func _tails(hip:Vector2,lean:float,beat:float) -> void:
	var gust := 3.2*sin(_time*2.6)+_run*(17.+4.*beat)
	var length := 1.-.47*_duck
	_frame = Transform2D(.16*lean+.29*_run+.21*_alarm,hip)
	# The lower coat settles across the legs in a crouch or a fall.
	_frame.y *= length
	_frame.y.x += .5*_duck + .67*_down
	_frame.y.y *= 1.-.92*_down
	match _role:
		"courier":
			_cut(_dye[3],[-13,-7, 12,-6, 23,31, 17,53, 12,44,-10,49,-32,55,-23,43,-44,43],true)
			_cut(_dye[2],[-12,-5, 14,-6, 19,26, 9,45, 8,22, -32,52,-22,28],true)
			_cut(_dye[0],[-13,-4,12,-3, 1,22,-19,45,-53-gust,60,-45-gust,48,-64-gust,50,-33,25],true)
			_cut(_dye[1],[-13,0,-33,25,-25,23])
			_cut(_dye[1],[-33,25,-64-gust,50,-25,23])
			_cut(_dye[2],[3,1,-19,31,-46-gust,50,-31,45,-19,45,1,22])
			_cut(_dye[1],[-45-gust,53,-17,38,-21,44])
			_cut(BRASS,[-52-gust,47,-30,36,-46-gust,46])
			_cut(_dye[3],[12,1,8,22,19,26])
		"buyer":
			_cut(_dye[2],[-10,-9,7,-4,19,20,16,24,3,18,-15,20,-29-gust,32],true)
			_cut(_dye[0],[-12,-7,10,-8,1,12,-8,19,-32-gust,25,-22,14],true)
			_cut(_dye[3],[-8,19,-32-gust,25,-22,20])
		"guard":
			_cut(_dye[3],[-13,-8,11,-7,19,29,13,48,0,42,-20,45,-35-gust,35],true)
			_cut(_dye[0],[-13,-7,6,0,-9,27,-25,49,-44-gust,47,-35,34],true)
			_cut(_dye[2],[-2,1,-14,22,-35,39,-26,36,-24,46,-15,25])
			_cut(BRASS,[-27,40,-30,44,-42-gust,45,-40-gust,42])
			_cut(_dye[1],[9,-6,15,-6,19,25,14,31,11,12])
		"porter":
			_cut(_dye[2],[-13,-8,11,-5,22,18,9,26,-10,20,-20,29,-30-gust,23],true)
			_cut(_dye[0],[-13,-8,4,-3,-9,21,-18,30,-35-gust,20],true)
			_cut(_dye[1],[-13,-5,-14,13,-18,29,-27,22])
		"sailor":
			_cut(_dye[2],[-16,-2,9,-4,24,15,6,10,-8,17,-30-gust,20],true)
			_cut(_dye[0],[-9,1,0,7,-22,13,-36-gust,14])

func _torso() -> void:
	var cloth:Color = _dye[0]
	var dark:Color = _dye[2]
	var lit:Color = _dye[1]
	var deep:Color = _dye[3]
	_cut(BLACK,[-6,-61,-4,-81,9,-82,10,-61],true)
	_cut(cloth,[-18,-62,-6,-69,8,-69,15,-62,18,-44,12,-12,15,1,-15,2,-13,-28],true)
	_cut(dark,[-18,-62,-5,-52,-11,-33,-6,-8,-15,-6,-13,-28])
	_cut(lit,[7,-63,15,-62,18,-44,12,-24,12,-48])
	match _role:
		"courier":
			_cut(deep,[-17,-62,0,-55,5,-43,-10,-55])
			_cut(dark,[14,-61,13,-30,-9,-9,-3,-32])
			_cut(lit,[9,-51,-12,-17,-12,-27])
			_cut(deep,[-15,-15,14,-21,13,-6,-15,-3])
			_cut(WINE,[-15,-14,13,-17,15,-5,-15,-2],true)
			_cut(RED,[-16,-8,14,-13,15,-9,-16,-5])
			_cut(BRASS,[-14,-15,13,-18,14,-16,-14,-13])
			_cut(GOLD,[6,-10,10,-15,14,-11,10,-6])
			_cut(WINE,[8,-10,10,-13,12,-11,10,-8])
			_frame.x *= 1.-.59*_down
			_cut(WINE,[-13,-9,-19,2,-33,13,-28,4,-40,9,-21,-5])
		"buyer":
			# Long black lapels, a bright collar and a knife-pleated pocket square.
			_cut(dark,[-3,-66,10,-68,8,-21,1,-43])
			_cut(ICE,[-3,-65,6,-69,13,-57,7,-30])
			_cut(NIGHT,[1,-65,8,-62,7,-57,12,-31,7,-21,3,-55])
			_cut(BLACK,[-3,-69,-15,-61,-7,-56,-12,-52,9,-18,1,-49])
			_cut(BLACK,[10,-67,16,-60,13,-56,18,-51,8,-18,10,-43])
			_cut(ICE,[-6,-72,4,-66,1,-56,-6,-64])
			_cut(ICE,[8,-69,13,-68,11,-59,4,-65])
			_cut(dark,[-14,-42,-11,-10,-17,10,-11,8,-4,-11])
			_cut(NIGHT,[-12,-41,-4,-43,-4,-41,-12,-39])
			_cut(RED,[-11,-42,-9,-46,-7,-45,-5,-48,-5,-43])
			_cut(dark,[8,-19,10,-8,4,8,0,12])
			_cut(NIGHT,[6,-16,8,-18,10,-16,8,-14])
			_cut(NIGHT,[5,-8,7,-10,9,-8,7,-6])
		"guard":
			_cut(deep,[-17,-58,10,-28,13,-34,-11,-66])
			_cut(lit,[-11,-66,14,-34,15,-38,-8,-68])
			_cut(BRASS,[-14,-59,-10,-64,10,-36,10,-33])
			_cut(GOLD,[-6,-48,-2,-52,2,-48,-2,-44])
			_cut(BRASS,[-16,-16,14,-17,16,-4,-17,-3],true)
			_cut(GOLD,[-16,-16,14,-17,15,-14,-16,-12])
			_cut(deep,[3,-10,9,-16,15,-10,9,-4])
			_cut(GOLD,[6,-10,9,-13,12,-10,9,-7])
			_cut(NIGHT,[-14,-13,-8,-12,-9,-5,-14,-4])
			_cut(lit,[-18,-58,-22,-63,-13,-69,-5,-68,2,-61])
			_cut(BRASS,[-22,-63,-13,-69,0,-64,-12,-65])
		"porter":
			_cut(dark,[14,-61,13,-36,-5,-19,-7,-26])
			_cut(lit,[-17,-59,-2,-47,-11,-38,-13,-48])
			_cut(PALE,[-17,-18,15,-16,14,-2,-15,-5],true)
			_cut(BRASS,[-16,-13,13,-8,13,-5,-16,-11])
			_frame.x *= 1.-.59*_down
			_cut(COOL,[-15,-14,-20,5,-28,12,-20,10,-24,23,-11,-7])
		"sailor":
			_cut(deep,[-9,-65,10,-65,3,-41])
			_cut(lit,[-18,-58,-7,-65,-9,-53,3,-41,-10,-46])
			_cut(dark,[11,-53,3,-41,12,-45])
			_cut(deep,[-16,-15,13,-19,17,-2,-15,1],true)
			_cut(BRASS,[-16,-13,14,-18,15,-15,-15,-10])
			_cut(PALE,[-15,-9,16,-7,16,-4,-14,-6])
			_frame.x *= 1.-.59*_down
			_cut(WINE,[-12,-9,-20,4,-35,5,-24,10,-38,17,-11,7])

func _head() -> void:
	# One uninterrupted black profile. All identity is in the cut of the dress.
	_cut(BLACK,[-11,-22,-5,-28,5,-29,11,-24,12,-13,8,-2,4,0,-6,-3,-11,-12],true)
	match _role:
		"courier":
			_cut(COOL,[-13,-23,0,-30,12,-27,9,-17,-5,-10,-5,2,-11,0],true)
			_cut(PALE,[-12,-26,4,-32,12,-29,15,-22,-9,-17,-14,-21],true)
			_cut(ICE,[-14,-24,5,-31,11,-29,-11,-21])
			_cut(COOL,[-10,-20,14,-26,15,-22,-5,-17])
			_cut(PALE,[-11,-13,-1,-8,10,-11,6,1,-7,4,-11,-4],true)
			_cut(COOL,[-10,-9,-1,-6,8,-9,-5,0])
			_cut(GOLD,[9,-22,12,-25,14,-21,11,-18])
		"buyer":
			_cut(BLACK,[-10,-13,-16,-25,-10,-25,-17,-30,1,-31,10,-29,13,-23,8,-19],true)
			_cut(NIGHT,[-12,-28,4,-31,10,-28,0,-27])
		"guard":
			_cut(_dye[3],[-13,-19,-10,-32,12,-33,12,-18,-7,-16,-8,-7],true)
			_cut(_dye[0],[-11,-31,8,-32,11,-26,-13,-20])
			_cut(BRASS,[-13,-22,12,-24,15,-20,-12,-17])
			_cut(GOLD,[5,-22,9,-29,13,-23,10,-17])
			_cut(_dye[1],[-11,-30,-4,-32,3,-32,-7,-29])
		"porter":
			_cut(_dye[3],[-14,-22,-6,-30,8,-31,15,-22,6,-18,-8,-16,-11,-5],true)
			_cut(_dye[1],[-14,-24,1,-35,12,-31,16,-23,11,-21,-9,-18],true)
			_cut(_dye[0],[-12,-22,12,-31,14,-27,-8,-18])
			_cut(PALE,[-13,-25,2,-34,7,-32])
			_cut(_dye[2],[-12,-18,-16,-3,-12,9,-20,1,-20,-10])
		"sailor":
			_cut(WINE,[-13,-16,-11,-27,7,-30,14,-21,-9,-17],true)
			_cut(_dye[0],[-12,-24,-4,-31,7,-30,12,-27,14,-22])
			_cut(_dye[1],[-9,-28,4,-31,9,-29])
			_cut(_dye[3],[-7,-22,-17,-20,-28,-8,-18,-11,-11,-6,-14,-14])

func _collar() -> void:
	match _role:
		"courier":
			_cut(WINE,[-14,-69,0,-68,12,-72,15,-67,3,-56,-18,-62],true)
			_cut(RED,[-15,-71,11,-73,14,-66,5,-62,-8,-64,-16,-61],true)
			_cut(Color("ff6341"),[-15,-70,12,-73,13,-70,-7,-67])
		"guard":
			_cut(_dye[3],[-11,-71,11,-70,10,-62,-8,-61],true)
			_cut(GOLD,[-11,-71,11,-70,11,-68,-11,-69])
		"porter":
			_cut(_dye[3],[-12,-70,7,-65,14,-69,14,-60,2,-54,-12,-65])
		"sailor":
			_cut(PALE,[-11,-69,2,-62,13,-67,3,-54,-11,-65])

func _scarf(anchor:Vector2,beat:float) -> void:
	# The ends follow street wind, even when the courier turns.
	var wave := 7.*sin(3.1*_time)+3.*beat
	var fold := 5.*sin(3.1*_time-1.89)-4.*beat
	var tip := 10.*sin(3.1*_time-3.09)
	var fall := 2.*_down
	_frame = Transform2D(0.,anchor)
	_frame.x.x = _side*(1.+.15*_run-.44*_down)
	_frame.y.y = 1.-.73*_down
	_cut(WINE,[-2,3,-32,6+wave,-53,18+fold,-74,10+tip,-102,26+tip+fall,-80,17+tip,-51,28+fold,-31,12+wave],true)
	_cut(RED,[1,-2,-30,-9+wave,-59,6+fold,-87,-3+tip,-119,8+tip+fall,-95,7+tip,-100,14+tip,-61,19+fold,-32,3+wave,-1,7],true)
	_cut(Color("ff5236"),[-1,-1,-30,-9+wave,-57,5+fold,-30,-4+wave])
	_cut(WINE,[-32,3+wave,-59,6+fold,-61,19+fold])
