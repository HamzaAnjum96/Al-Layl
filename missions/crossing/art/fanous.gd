extends "res://src/ink.gd"
## Lantern on the silk merchant's bracket. A dent excites the pendulum.
## Cutting the line preserves its pose and velocity until it strikes stone.
const PIVOT := Vector2(258,364)
const LENGTH := 90.
const DECK := 681.
const FRAME := [-3,-36,3,-36,5,-29,23,-19,23,-15,21,-15,16,17,20,18,20,23,6,29,2,35,-2,35,-6,29,-20,23,-20,18,-16,17,-21,-15,-23,-15,-23,-19,-5,-29]
var outline := pts(FRAME)
var pose := Transform2D.IDENTITY
var echo := Node2D.new()
var broken := false
var cut := false
var landed := false
var energy := 0.
var _angle := 0.
var _turn := 0.
var _velocity := Vector2.ZERO
var _age := 0.
var _contact := Vector2.ZERO
var _cut_at := 0.
var _cut_angle := 0.
var _cut_length := 0.
var _clock := 0.


func _ready() -> void:
	echo.draw.connect(_reflection)
	begin_round()


func begin_round() -> void:
	broken = false
	cut = false
	landed = false
	_angle = 0.
	_turn = 0.
	_age = 0.
	_velocity = Vector2.ZERO
	pose = Transform2D(0., PIVOT+V(0,LENGTH))
	_update(0.)


func _update(t: float) -> void:
	_clock = t
	energy = 0. if broken else .87+.07*sin(t*19.)+.048*sin(t*31.)
	queue_redraw()
	echo.queue_redraw()


func resolve_shot(at: Vector2) -> String:
	if not cut:
		var top := pose * V(0,-34)
		var link := Geometry2D.get_closest_point_to_segment(at,PIVOT,top)
		if at.distance_to(link) <= 4.:
			cut = true
			_cut_length = PIVOT.distance_to(link)
			_cut_at = _clock
			_cut_angle = _angle
			# Tangent to the current swing, with a small kick away from the awning.
			_velocity = V(cos(_angle),-sin(_angle))*(_turn*LENGTH) + V(55.,0.)
			_turn = -_turn + 2.
			return "rope"
	if Rect2(173,347,99,11).has_point(at) or Geometry2D.get_closest_point_to_segment(
		at,V(165,389),V(209,356)).distance_to(at) < 4.:
		return "metal"
	var q := pose.affine_inverse()*at
	if not Geometry2D.is_point_in_polygon(q,outline):
		return ""
	if not broken and absf(q.y)<15. and absf(q.x)<17. and absf(absf(q.x)-9.)>1.5:
		broken = true
		_update(_clock)
		return "glass"
	if not cut:
		_turn = clampf(_turn + (2.15 if q.x < 0. else -2.15),-2.25,2.25)
	return "metal"


func _low_edge() -> float:
	var low := 0.
	for vertex in outline:
		low = maxf(low, pose.basis_xform(vertex).y)
	return low


func simulate(dt: float, t: float) -> void:
	if not cut:
		_turn += dt * (-7.*_angle - 1.15*_turn + .115*sin(t*1.9))
		_angle += dt*_turn
		pose = Transform2D(-_angle,PIVOT+V(0,LENGTH).rotated(-_angle))
	elif not landed:
		_age += dt
		pose = Transform2D(pose.get_rotation()+_turn*dt,pose.origin+_velocity*dt+V(0,530.*dt*dt))
		_velocity.y += 1060.*dt
		if pose.origin.y+_low_edge() >= DECK:
			pose.origin.y = DECK-_low_edge()
			_contact = V(pose.origin.x,DECK)
			_angle = pose.get_rotation()
			_age = 0.
			landed = true
			var stage := get_parent()
			# The distraction starts here, never at the shot or on each bounce.
			if not stage._safe and not stage._caught:
				stage._divert(_contact)
			stage.cue.emit("metal" if broken else "glass", _contact)
			stage.cue.emit("puddle", _contact)
			if not broken:
				stage.fx.burst(pose.origin,"lamp")
			broken = true
	elif _age < 1.:
		_age += dt
		var s := minf(_age/.56,1.)
		var hop := minf(_age,.29)
		var rest := PI*.5 + roundf((_angle-PI*.5)/PI)*PI
		pose = Transform2D(lerpf(_angle,rest,smoothstep(0.,.34,_age))+.25*sin(21.*_age)*(1.-s), _contact)
		pose.origin += V(_velocity.x*.21*s*(2.-s),-_low_edge()-466.*hop*(.29-hop))
	else:
		return
	_update(t)


func _reflection() -> void:
	var flip := Transform2D(Vector2.RIGHT,V(-.05,-.28),V(0.,DECK))
	echo.draw_set_transform_matrix(flip*Transform2D(pose.x,pose.y,pose.origin-V(0,DECK)))
	echo.draw_colored_polygon(outline,Color("341f38"))
	echo.draw_colored_polygon(pts([-18,-14,18,-14,14,15,-14,15]),Color("553858" if broken else "ffb440"))
	echo.draw_line(V(-18,18),V(18,18),Color("c07b50"),2.)


func _draw() -> void:
	# The post and two triangular gussets lock into the painted cornice.
	p("100e2b",[173,343,272,347,272,359,217,358,163,396,163,384,198,357,173,357])
	p("535eaa",[173,343,272,347,271,350,174,347])
	p("61384d",[187,350,265,352,269,356,185,354])
	p("be694b",[209,358,168,387,186,371])
	for x in [197.,249.,267.]:
		dot("cf9964",x,353,1.6)
	box("16122a",252,356,12,8)
	box("bd7548",254,359,8,2)
	var knot := pose*V(0,-34)
	if cut:
		# The freed cord trails the crown and folds against the wet slab.
		var elapsed := _clock - _cut_at
		var arc := _cut_angle*cos(8.*elapsed)*exp(-3.*elapsed)
		var length_left := LENGTH - 34. - _cut_length
		var beaded := knot
		var fold := smoothstep(.07,.92,elapsed)
		for j in 10:
			var angle := -_cut_angle + fold*(1.2+.38*sin(j*.51+elapsed*9.))
			if landed:
				angle = lerpf(angle,2.43+.19*sin(j*1.35),smoothstep(0.,.26,_age))
			var loose := beaded + V(0,-length_left*.1).rotated(angle)
			loose.y = minf(DECK,loose.y)
			if beaded.distance_to(loose) > .1:
				draw_line(beaded,loose,Color("140e2b"),3.,true)
				draw_line(beaded,loose,Color("c98251"),1.,true)
			beaded = loose
		knot = PIVOT + V(0,_cut_length).rotated(-arc)
	if knot.distance_to(PIVOT)>.1:
		draw_line(PIVOT,knot,Color("100c27"),4.,true)
		draw_line(PIVOT+V(1,0),knot+V(1,0),Color("c57b4a"),1.1,true)
		for i in int(knot.distance_to(PIVOT)/7.):
			var here := PIVOT + PIVOT.direction_to(knot)*(i*7.+3.)
			draw_line(here+V(-2,1),here+V(2,-1),Color("efb268"),1.,true)
	if landed:
		glow(V(pose.origin.x,DECK),65.,"080628eb",.17)
		_spray()
	if not broken:
		glow(pose.origin,154.,Color(1.,.26,.035,.65*energy),1.23)
		glow(pose.origin,81.,Color(1.,.59,.096,.88*energy))
	draw_set_transform_matrix(pose)
	fill_shape(outline,Color("100d29"))
	p("55324b",[-21,-19,-3,-29,4,-29,20,-19])
	p("cc7547",[-19,-19,-3,-29,1,-29,-9,-19])
	p("fbb860",[-2,-29,3,-29,10,-19,7,-19])
	p("775477",[-2,-34,2,-34,4,-29,-4,-29])
	for i in 3:
		var a: float = [-19.,-8.,9.][i]
		var b: float = [-10.,7.,19.][i]
		var pane := [a,-14,b,-14,b*.82,15,a*.82,15]
		if broken:
			g("19152e","393966",pane)
			p("6e7bbd",[a,-14,b,-14,a+1,-9])
		else:
			g("ff7628","fff795",pane)
			p("fff5a6",[a,-14,a+2,-14,a*.82+1,12])
	if not broken:
		var tongue := -3.*sin(15.*_clock)
		p("ffffd6",[-5,13,-4,1,tongue,-9,5,2,5,13])
		glow(V(0,5),26.,"fffd9ce8")
	for y in [-18.,18.]:
		box("a75341",-19,y,38,3)
		box("ffc86d",-18,y,23,1)
		for x in [-14.,-7.,0.,7.,14.]:
			p("472141",[x-2,y+1,x,y-1,x+2,y+1,x,y+3])
	p("7b3642",[-17,23,16,23,3,28,-3,28])
	p("d17c54",[-15,23,-5,23,-2,28])
	dot("f1b059",0,30,2.)
	if not broken:
		glow(V(0,2),45.,Color(1.,.59,.11,.50*energy))


func _spray() -> void:
	if _age > .48:
		return
	for i in 23:
		var life := .22+.042*(i%7)
		if _age >= life:
			continue
		var v := V((i-11)*21.,490.*(2.*_age-life))
		var edge := _contact + V(v.x,490.*(_age-life))*_age
		draw_line(edge-v*.018,edge,Color("b4dcff"),1.55,true)
