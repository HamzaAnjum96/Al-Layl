@tool
extends "res://src/ink.gd"
## The ship's riding light hangs outboard from a wrought davit. Use one
## clock and pose for the chain, glass, spark shower and moving water key.
signal quenched(where: Vector2)

const REST := Vector2(347.,456.)
const HOOK := Vector2(347.,408.)
const SEA := 534.
const FLIGHT := .49
const IRON := "151532"
const GILT := "ffa758"
var at := REST
var angle := 0.
var cut := -1.
var broken := -1.
var clock := 0.
var _root := REST
var _angle := 0.
var _side := 1.
var _length := 0.
var _shards := REST
var _splash := Vector2.ZERO


func reset() -> void:
	cut = -1.
	broken = -1.
	present(0.)


func _sway(t: float) -> float:
	return .085*sin(t*2.72) + .042*sin(t*4.83+.35)


func present(t: float) -> void:
	var prev := clock
	clock = t
	if cut < 0.:
		angle = _sway(clock)
		at = HOOK + (REST-HOOK).rotated(angle)
	elif prev-cut <= FLIGHT+1.45 or clock-cut <= FLIGHT+1.45:
		var u := clampf((clock-cut)/FLIGHT,0.,1.)
		angle = _angle + _side*u*2.92
		at = _root.lerp(_splash, u)
		at.y = lerpf(_root.y,SEA,u*u)
		if broken < 0. and prev-cut < FLIGHT and clock-cut >= FLIGHT:
			quenched.emit(_splash)
	else:
		return
	queue_redraw()


func lit() -> bool:
	return broken < 0. and (cut < 0. or clock-cut < FLIGHT)


func flame() -> float:
	return .89+.08*sin(clock*4.36)+.06*cos(clock*8.92) if lit() else 0.


func hit(point: Vector2) -> String:
	if not lit(): return ""
	var local := (point-at).rotated(-angle)
	if absf(local.y)<14. and absf(local.x)<11.-.24*absf(local.y): return "lamp"
	if cut < 0. and absf(local.x)<4.5 and local.y>-50. and local.y<=-14.: return "rope"
	return ""


func strike(point: Vector2) -> String:
	var surface := hit(point)
	if surface == "lamp":
		broken = clock
		_shards = at
	elif surface == "rope":
		cut = clock
		_length = point.distance_to(HOOK)
		_root = at
		_angle = angle
		_side = -1. if point.x >= HOOK.x else 1.
		_splash = Vector2(at.x+_side*38.,SEA)
	queue_redraw()
	return surface


func _draw() -> void:
	# Curved ironwork and a brass ferrule against the moonlit sail.
	p(IRON,[327,465,325,421,328,411,337,405,351,405,351,409,337,409,330,417,330,465])
	p("aec8f7",[325,421,327,410,337,404,351,404,337,406,328,412])
	p("7e6080",[329,417,336,409,340,408,331,419,330,450])
	box(GILT if lit() else "737fbd",325,435,6,2)
	dot(IRON,347.,408.,3.)
	dot("af865d",347.,408.,1.5)
	var pivot := cut if cut>=0. else broken
	var end := at+Vector2(0.,-14.).rotated(angle)
	if pivot>=0.:
		var t := clock-pivot
		var sway := _sway(pivot)+.64*sin(11.*t)*exp(-3.*t)
		end = HOOK+Vector2(0.,_length if cut>=0. else 34.).rotated(sway)
	draw_line(HOOK,end,Color(IRON),1.7,true)
	for i in range(1,int(end.distance_to(HOOK)/5.)):
		var link := HOOK + HOOK.direction_to(end)*i*5.
		dot("5f4d6b",link.x,link.y,1.7)
		dot("ffe192" if lit() else "9eb7fe",link.x-.7,link.y+.65,.69)
	if lit():
		_lantern()
	if broken >= 0.:
		_sparks(clock-broken)
	if cut>=0. and clock-cut>=FLIGHT and broken<0.:
		_plume(clock-cut-FLIGHT)


func _lantern() -> void:
	var fire := flame()
	glass_glint(at,56.,Color("ffd587",.71*fire))
	glow(at,89.,Color("ff7d18",.82*fire))
	glow(at,43.,Color("ff932b",.8*fire))
	if cut>=0.:
		# A low pool tracks the falling source across the wet planks.
		glass_glint(at,54.,Color("ffb442",.68))
		glow(_splash,60.,Color("ffb33a",.9*smoothstep(475.,SEA,at.y)),.13)
	draw_set_transform(at,angle)
	if cut>=0. and _length<32.:
		var free := 32.-_length
		l(IRON,[0,-13,0,-17,free*.46*sin(17.*(clock-cut)),-17-free*.78],1.5)
	p(IRON,[-11,-8,-2,-13,0,-17,2,-13,11,-8,7,8,3,10,0,16,-3,10,-7,8])
	p("cc6535",[-9,-8,-1,-12,-5,-8])
	p(GILT,[1,-12,9,-8,6,-8])
	p("ffd877",[-10,-8,10,-8,8,-6,-8,-7])
	g("ff9833","fff288",[-8,-6,8,-6,5,6,-5,6])
	p("fffbd6",[-3,6,-3,-1,1.45*sin(clock*7.),-6,3,-1,3,6])
	p("623042",[-6,-7,-4,-7,-3,7,-4,7])
	p("623042",[4,-7,6,-7,4,7,3,7])
	p("f89533",[-6,7,6,7,3,8,-4,8])
	dot("ffdf86",0.,10.,1.35)
	glow(Vector2.ZERO,20.,Color("ffcd55",fire*.42))
	draw_set_transform(Vector2.ZERO)


func _sparks(t: float) -> void:
	if t>.57: return
	glow(_shards,83.,Color("ff9950",maxf(0.,1.-t*7.)))
	for i in 14:
		var u := t/(.29+.02*i)
		if u>=1.: continue
		var v := Vector2(sin(i*4.92)*87.,-75.+i*8.)
		var pos := _shards+v*t+Vector2.DOWN*310.*t*t
		if pos.y>SEA: continue
		var ember := Color("fff28e" if i%2 else "fa8334",1.-u*u)
		draw_line(pos,pos+(v+Vector2.DOWN*620.*t)*.031,ember,1.5,true)
		glow(pos,10.,ember)


func _plume(t: float) -> void:
	# Broken crescents spread along the ship's waterline. Freeze the crown
	# at impact, then lift a fan of blue drops and a last few warm cinders.
	for i in 3:
		var age := (t-.145*i)/1.05
		if age<0. or age>=1.: continue
		var r := 7.+77.*sqrt(age)
		var wave := Color("afdaff",.92*(1.-age))
		for j in 2:
			var span := PI*j+.12*i
			draw_set_transform(_splash,0.,V(1.,.105))
			draw_arc(Vector2.ZERO,r,span+.13,span+2.85,18,wave,6.,true)
			draw_set_transform(Vector2.ZERO)
		glass_glint(_splash+V(-r*.21,r*.10),r*.84,wave)
	if t>.8: return
	var pulse := 1.-smoothstep(0.,.38,t)
	for i in 5:
		var plume := (t-.024*i)/.55
		if plume<0. or plume>=1.: continue
		var radius := 6.+19.*plume
		var center := _splash + V((-8.+4.*i)*plume*3.,-32.*plume)
		glow(center,radius,Color("adebff",.56*(1.-plume)),1.6)
	glow(_splash,50.,Color("ffbd67",pulse),.39)
	if pulse>.01:
		draw_set_transform(_splash,0.,V(1.,pulse))
		g("eefeff","5485ec66",[-40,1,-14,-3,-23,-19,-8,-10,-6,-28,1,-10,19,-22,12,-5,35,1,5,4])
		draw_set_transform(Vector2.ZERO)
	for i in 24:
		var u := t/(.34+.019*i)
		if u>=1.: continue
		var rise := 12.+31.*absf(cos(i*8.33))
		var x := 67.*sin(i*3.8)
		var pos := _splash+V(x*u,-rise*4.*u*(1.-u))
		var tint := Color("ffe184" if i%4==0 else "c6eeff",1.-u*u)
		draw_line(pos,pos+V(x*.025,-rise*.14*(1.-2.*u)),tint,1.65,true)
		if i%3==0: glow(pos,10.,tint)
