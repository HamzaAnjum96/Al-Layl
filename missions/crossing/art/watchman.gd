extends "res://src/batch/plane.gd"
## Mirrored profile at the outer side of each lamp. The drawing and the
## shot test use the same joints, even as the guard shields his face.
const Breeze := preload("res://src/air/breeze.gd")
const INK := "080b22"
const COAT := "2e356e"
const RIM := "ffc276"
const HIP := Vector2(-86,17)
var captain := false
var _pose := Transform2D.IDENTITY
var _head := Transform2D.IDENTITY
var _shoulder := Vector2.ZERO
var _elbow := Vector2.ZERO
var _hand := Vector2.ZERO
var _reach := Vector2.ZERO
var _near_elbow := Vector2.ZERO
var _grip := Vector2.ZERO
var _fall := 0.
var _wind := 0.
var _dark := 0.
var _open := 0.
var _wrist := 0.
var _dropped := 0.
var _indicate := 0.
var _turn_back := 0.
var _hem := Vector2.ZERO
var _silk := Vector2.ZERO
var _gather := 0.
var _weight := 0.
var _tube := Transform2D.IDENTITY
var _extension := 0.
var _glint := 0.
var _drop_age := INF
var _release_pose := Transform2D.IDENTITY


func reset_glass() -> void:
	_drop_age = INF


func advance_glass(dt: float) -> void:
	if _drop_age < INF:
		_drop_age += dt


func _on_glass(at: Vector2) -> bool:
	if _drop_age < INF or _extension <= 0.:
		return false
	var q := _tube.affine_inverse() * at
	var end := 8.+21.*_extension
	return q.x >= -13. and q.x <= end and absf(q.y) <= (5.7 if q.x > end-4. else 3.5)


func strike_glass(at: Vector2) -> bool:
	if not _on_glass(at):
		return false
	_release_pose = _tube
	_drop_age = 0.
	return true


func act(
	time: float, pan: float, alert: float, listen: float, recoil: float,
	fall: float, break_age: float, handle: Vector2, point: float, turn_to: float,
	witness: float, attention: float
) -> void:
	_fall = fall
	# Shield against the spray, signal the opposite tower, then check the
	# housing. The captain answers with one decisive sweep. Neither arm
	# drives the lamp or changes the other tower's detection.
	_dark = smoothstep(.0124,.31,break_age)
	var t := break_age - (.11 if captain else 0.)
	var raise := smoothstep(.79,1.14,t)
	var lower := smoothstep(1.99,2.61,t)
	var salute := raise * (1.-lower)
	var wave := smoothstep(1.08,1.34,t) - smoothstep(1.34,1.63,t)
	if not captain:
		wave += .75 * (smoothstep(1.63,1.84,t) - smoothstep(1.84,2.09,t))
	var inspect := smoothstep(1.84,2.54,t)
	var shield := _dark * (1.-raise)
	var check_back := inspect * (.5+.5*sin((t-2.5)*3.4))
	# Both coats feel the same travelling gust. Only the folds nearest
	# the shoulder lift with the elbow. A heavier outer hem answers later.
	var post_x: float = get_parent().position.x
	var air := time - (PI if captain else 0.)
	var gust := Breeze.pulse(air, post_x)
	_wind = sin(time * 4.1) - 1.86 * gust
	var drag := Breeze.pulse(air - .31, post_x)
	var billow := sin(air * 4.8 + post_x * .01)
	var snap := smoothstep(.07,.39,break_age) * (1. - smoothstep(.39,.86,break_age))
	var tug := smoothstep(.93,1.29,t) * (1. - smoothstep(1.38,2.24,t))
	_gather = .92*shield + .43*recoil - .71*salute
	_weight = 3.8*shield + 2.*inspect - 2.2*salute
	_hem = V(-39.-19.*drag - 4.*snap, 11. - 17.*drag + 3.*billow - 8.*snap - 4.*tug)
	_silk = V(-25.-19.*gust, 7.-15.*gust - 4.*sin(air*5.2) - 5.*recoil)
	# The gaze leads the shoulder. A noise behind the guard requires a
	# turn over the free arm. The far glove stays on the live lever.
	var available := (1.-_dark) * (1.-smoothstep(0.,.43,fall))
	_indicate = point * available
	_turn_back = maxf(0., -turn_to) * available
	var direction := -1. if turn_to < 0. else 1.
	# Down to the belt first. Pivot from the hips to sight across the
	# gap, then settle onto the leading foot as the drawtube slides out.
	var see := witness - (.08 if captain else 0.)
	var reach := smoothstep(.09,.39,see) * (1.-smoothstep(2.39,2.79,see)) * attention
	var lift := smoothstep(.38,.98,see) * (1.-smoothstep(1.92,2.4,see)) * attention
	var draw := smoothstep(.38,.99,see) * (1.-smoothstep(1.97,2.40,see))
	var tuck := reach - lift
	var sweep := smoothstep(1.15,1.70,see)
	var brace := recoil * .25
	var lean := .12 + pan * .10 + alert * .16 + listen * .09 - brace - .18*shield
	lean += .28*inspect - .08*check_back - .1*salute + .055*wave
	lean += .15 * turn_to * available + .17*tuck - .14*lift
	_gather += .37*tuck - .31*lift
	_hem += V(-6,-9) * lift
	# The pivot stays at the hips. On impact the hands release first,
	# then the shoulders roll back and settle behind the parapet.
	# Brace by folding through the knees, then drive up onto the
	# signalling side. The steering glove is still fixed to the yoke.
	var breath := sin(time*2.5 + .46)
	var shift := 2.3*pan + 1.9*alert - 1.4*shield + 1.5*wave
	var angle := lean + .018 * breath - 1.67*smoothstep(.04,.84,fall)
	var sink := 2.1*alert + .7*sin(time*2.5) + 7.*recoil + 56.*fall*fall
	sink += 4.*inspect - 3.*salute + _weight
	sink += 4.8*tuck - 3.*lift
	shift -= 4.*tuck
	_pose = Transform2D(angle,HIP + V(-4.*recoil + shift, sink))
	var look := .08+listen*.36+pan*.09-.26*recoil+.4*shield
	look += .15 * turn_to * available - .36 * _turn_back
	look += .37*tuck
	look = lerpf(look, -.14 + .19*sweep - angle, lift)
	_head = _pose * Transform2D(look - .16*salute + .24*check_back, V(4.-8.*_turn_back + 1.8*inspect,-50. + 3.2*shield - .66*breath))

	_shoulder = _pose * V(-6,-30. - 3.2*salute - 1.4*shield)
	_reach = _pose * V(7,-31)
	var release := smoothstep(0.,.65,fall)
	# The far hand steers even while the near one is off the lever.
	_dropped = maxf(release, _dark * (1.-smoothstep(1.61,2.16,t)))
	_grip = V(-22,5).lerp(handle,.29).lerp(_pose * V(23,-6),_dropped)
	_grip.y += 8.*sin(PI*_dropped)
	_near_elbow = _reach.lerp(_grip,.48)+V(2.,-5.-alert+25.*_dropped)
	_open = 1.-(1.-listen)*(1.-recoil)*(1.-_dark)
	var target := _head * V(9.-15.*listen,6.-3.*listen)
	_hand = handle.lerp(target,_open)
	_hand.x += 8.*sin(PI*_open)
	# Arc out past the brow, sweep from the shoulder and let the wrist
	# lead the return. The near hand comes back to the actual lever tip.
	var palm := _shoulder + V(30.+16.*wave,-45.+14.*wave)
	_hand = _hand.lerp(palm,raise)
	_hand.x += 9.*sin(raise*PI)
	_hand = _hand.lerp(handle,lower)
	_hand.x += 8.*sin(lower*PI)
	# Sweep past the ear to a low, extended index. This leaves clear sky
	# above the head for the quite different broken-lens distress signal.
	# Reach over the rim when the noise is on the lamp side.
	var aim := V(-51., 8.+4.*_indicate) if direction < 0. else V(39.,-9.)
	var indicate := _shoulder + aim
	_hand = _hand.lerp(indicate,_indicate)
	_hand.y -= 15. * sin(PI*_indicate) * (1.-listen)
	_hand = _hand.lerp(_pose*V(-21,-3),release)
	_open *= (1.-release) * (1.-lower) * (1.-_indicate)
	var turn := smoothstep(.84,1.17,t) * (1.-lower)
	_wrist = -.18-.24*_open + (.53+wave*.62)*turn*(1.-release)
	_wrist = lerp_angle(_wrist, -2.45 if direction < 0. else 1.90, _indicate)
	# The eyepiece is pinned to the profile. During an interruption the
	# wrist leaves the glass on its own clock and yields to the new pose.
	var belt := _pose * V(14,-1)
	var grip := belt.lerp(_head * V(22,2),lift) + V(14.,2.) * sin(PI*lift)
	var pitch := lerp_angle(angle-1.18, _head.get_rotation(),lift)
	_hand = _hand.lerp(grip + V(0.,2.).rotated(pitch),reach)
	_wrist = lerp_angle(_wrist,pitch+.24,reach)
	_open *= 1.-reach
	if _drop_age == INF:
		_extension = draw * attention
		# Slide out of the leather case. No full-size prop appearing at
		# the wrist, even on an interrupted lift.
		var scale_out := maxf(.001, smoothstep(0.,.22,_extension))
		_tube = Transform2D(pitch, V(scale_out,1.), 0., grip)
		_glint = lift*(1.-smoothstep(.0,.19,absf(see-1.32)))
	else:
		_tube = Transform2D(_release_pose.get_rotation()-6.1*_drop_age,
			_release_pose.origin + V(-38.,-88.+441.*_drop_age)*_drop_age)
		_glint = 0.
	var arm := _hand-_shoulder
	var bend := sqrt(maxf(0., 30.*30.-.25*arm.length_squared()))
	var outside := -arm.orthogonal().normalized()
	var reach_down := outside.lerp(Vector2.DOWN,.28)
	# Keep the elbow on the lower side as the arm crosses the chest.
	var across := smoothstep(.04,.41,_indicate)
	var low := V(-.28 * direction, .91) if direction < 0. else V(.08,.78)
	_elbow = _shoulder + .5*arm + reach_down.lerp(low,across)*bend
	# Fold around the waist on the way down. A hand passing close to
	# the shoulder must never flip the elbow through the breastplate.
	var hinge := Vector2(-arm.y,arm.x).normalized().lerp(V(.08,.96),lift)
	_elbow = _elbow.lerp(_shoulder + .5*arm + hinge*bend, reach)
	# The elbow leads outwards beneath the ear before the wrist swings free.
	var lead := smoothstep(.14,1.,listen) * available * (1. - smoothstep(.1,1.,_indicate))
	var elbow_turn := (.47 + 2.3 * _indicate) if direction < 0. else .72
	_elbow = _elbow.lerp(_shoulder + Vector2.from_angle(elbow_turn) * 23., lead)
	var follow := smoothstep(.0,.33, maxf(_indicate, listen))
	var sleeve := _hand - _elbow
	_elbow += sleeve.normalized() * maxf(0., sleeve.length() - 34.) * follow
	queue_redraw()


func center() -> Vector2:
	return _pose * V(0,-19)


# Sample the painted contours only while aiming near the watchman. This
# keeps both mirrors, even a flapping sash or a fingertip, in sync between
# physics updates and renders. No GPU readback or stale frame of hit data.
var _picking := false
var _point := Vector2.ZERO
var _local := Vector2.ZERO
var _hit := false


func hit(at: Vector2) -> bool:
	# Leave room above the turban for the extended fingertips.
	if _fall > 0. or not Rect2(-209,-110,223,149).has_point(at):
		return false
	_picking = true
	_point = at
	_hit = false
	_paint_plane()
	_picking = false
	return _hit


func place(at: Vector2, angle := 0., stretch := Vector2.ONE) -> void:
	if _picking: _local = Transform2D(angle, stretch, 0., at).affine_inverse() * _point
	else: super(at, angle, stretch)


func place_matrix(pose: Transform2D) -> void:
	if _picking: _local = pose.affine_inverse() * _point
	else: super(pose)


func fill_shape(poly: PackedVector2Array, tint: Color) -> void:
	if _picking: _hit = _hit or Geometry2D.is_point_in_polygon(_local, poly)
	else: super(poly, tint)


func dot(c: Variant, x: float, y: float, r: float) -> void:
	if _picking: _hit = _hit or _local.distance_squared_to(V(x,y)) <= r*r
	else: super(c, x, y, r)


func l(c: Variant, a: Array, w := 1.5) -> void:
	if _picking:
		var nearest := Geometry2D.get_closest_point_to_segment(_local, V(a[0],a[1]), V(a[2],a[3]))
		_hit = _hit or nearest.distance_squared_to(_local) <= w*w*.25
	else: super(c, a, w)


func _sleeve(start: Vector2, end: Vector2, width: float, coat: String) -> void:
	# Overlap the two cuffs at acute elbow angles.
	var along := (end-start).normalized()
	start -= along*width*.46
	end += along*width*.56
	var n := along.orthogonal()*width
	fill_shape(PackedVector2Array([start-n,start+n,end+n*.75,end-n*.75]),Color(coat))


# A hard crease along the moon-facing seam and a second, shorter fold
# at the elbow. Use joint space so the highlights follow a raised arm.
func _fold(start: Vector2, end: Vector2, width: float, tint: Color) -> void:
	var seam := end-start
	var n := seam.normalized().orthogonal()*width
	var high := start+n
	var low := end+n*.75
	fill_shape(PackedVector2Array([high,low,low-n*.23,high-n*.49]),tint)
	fill_shape(PackedVector2Array([low-n*.27,low-n*.79,low-.29*seam-n*.30]),tint.darkened(.25))


# The lower edge trails behind a shoulder clasp. Keep the outer
# silhouette and every gilded facet in the same painted pick path.
func _mantle() -> void:
	var anchor := _pose * V(-12., -36.)
	var trail := _hem
	var middle := V(-25., 4. - 4.*_gather + _wind*1.5)
	var lining := Color("9d3548" if captain else "306c87")
	var crest := Color("d57b59" if captain else "7bc9cc")
	var field := Color("52234b" if captain else "182f5c")
	# West wears the longer half-cloak. The captain's shorter tail
	# clears the reflector as he pivots to look over his shoulder.
	if captain:
		trail.x = trail.x * .72 - 9.
		middle.x *= .8
	place(anchor, .36 * _pose.get_rotation(), V(-1. if captain else 1.,1.))
	var x := trail.x
	var y := trail.y
	var a := middle.x
	var b := middle.y
	# Each span shares its end vertices with the next one. When
	# the trailing corner flicks up, the gold piping follows the fold.
	var scallop := y + 10. + _wind * .7
	p("080d29",[8,0, -5,-1, a,b, a,b+24, -5,42, 10,40])
	p("080d29",[a,b, x,y, x+7,scallop, x-5,y+21, a,b+24])
	p(field,[6,1, -6,0, a,b, a,b+14, -6,37, 7,38])
	p(field,[a,b, x,y, x+8,scallop, a,b+14])
	p(lining,[2,0, -6,-1, a,b-1, a,b+4])
	p(lining,[a,b-1, x,y, x+2,y+5, a,b+4])
	p(crest,[0,0, -6,-2, a,b-2, x-1,y, a,b])
	p(lining,[2,5, a,b+10, a,b+16, -6,25])
	p(lining,[a,b+10,x+8,scallop-3.,x+8,scallop,a,b+16])
	p("121835",[2,8, a,b+14, a,b+24, -7,34])
	p("121835",[a,b+14, x+8,scallop, x-5,y+21, a,b+24])
	p(lining,[x,y+18, a,b+18, -5,30, a,b+22])
	p("d69a51",[x+4,y+15, a,b+16, -9,25, a,b+18])
	p(field,[-1,3, a+5,b+12, -7,13])
	p("050920",[1,5, -18,20, -12,18, -9,31])
	# The last fold rolls back on itself and exposes the pale selvedge.
	p(crest,[a-2,b+3, x+1,y+2, x+2,y+5])
	p("efb871",[x+4,scallop-4., x+10,scallop-1., x+7,scallop])


func _paint_plane() -> void:
	if _fall >= 1.:
		return
	var gold := Color(RIM).lerp(Color("787aaf"), _dark)
	_mantle()
	# Split skirt and the trailing strip of the sash catch the wind.
	place(V(0,33.*_fall*_fall))
	p(INK,[-98,10,-74,12,-62,44,-122,45])
	p("1f265e",[-96,14,-84,14,-101,43,-116,43])
	p("344576",[-92,15,-89,16,-107,43,-111,43])
	p("2a2546",[-79,18,-72,22,-68,42,-82,42])
	p(gold,[-78,18,-68,43,-70,43])
	place(Vector2.ZERO)
	_sleeve(_reach, _near_elbow, 6.4, "141936")
	_sleeve(_near_elbow, _grip, 4., INK)
	l(gold, [_near_elbow.x,_near_elbow.y-4,_grip.x,_grip.y-3], 1.35)
	var cuff_back := _near_elbow.lerp(_grip,.72)
	_sleeve(cuff_back,cuff_back.lerp(_grip,.35),3.9,"b88562")
	_glove(_grip,.13 + 1.7*_dropped,.42*_dropped)
	place_matrix(_pose)
	p(INK,[-7,-49,9,-49,8,-36,-4,-29])
	p(INK,[-22,-34,-6,-41,12,-39,18,-30,11,-2,-14,6])
	p("523263" if captain else COAT,[-22,-34,-9,-40,10,-37,16,-31,9,-4,-7,-8])
	p("301943" if captain else "171b49",[-15,-28,5,-14,10,-3,-13,-4])
	p("bc7280" if captain else "6874b3",[-21,-34,-7,-41,5,-37,-7,-35,-2,-30])
	p("242348",[-10,-40,-3,-44,13,-38,16,-27])
	p("151739",[-7,-35,11,-21,11,-16,-12,-31])
	p(gold,[9,-36,17,-31,12,-5,12,-27])
	p("121531",[-20,-27,6,-14,10,-5,-13,-6])
	p("414d91" if not captain else "84405b",[-17,-21,-6,-16,6,-7,-2,-9])
	p("916446",[-14,-13,10,-24,10,-21,-14,-10])
	p(gold,[-14,-13,10,-24,7,-21])
	p("ab263d",[-16,-6,12,-5,13,2,-14,5])
	p("ff6540",[-14,-6,12,-6,12,-3,-11,-2])
	p("ffc974",[6,-6,10,-6,11,2,7,2])
	p("7c1b3c",[-14,1,1,-3,6,-2,-10,4])
	p(gold,[-3,-5,1,-7,5,-3,2,1])
	p("781936",[-1,-4,1,-5,3,-3,1,-1])
	# Keep the knot on the lee side, including the mirrored guard.
	if captain:
		place_matrix(_pose * Transform2D(Vector2.LEFT, Vector2.DOWN, V(-3, 0)))
	p("762250" if captain else "a12344",[-12,3,-16,-3,-27,7,-43,6+_wind*4,-33,12+_wind*3,-22,11])
	p("f58447" if captain else "ee4b39",[-13,-3,-27,7,-44,6+_wind*4,-27,4])
	if captain:
		place_matrix(_pose)
		p("eea050",[-13,-35,-7,-31,4,-27,2,-25,-11,-31])
		star("ffd887",5,-29,4.1)
	place_matrix(_head)
	# Solid faceless profile, wrapped ivory cloth and a gold brow.
	var chin := 6.-12.*_turn_back
	p(INK,[-10,-6,9,-8,10,5,chin,13,-4.-4.*_turn_back,10,-11,2])
	p(gold,[9,-6,11,-4,10,5,chin,13,8,6])
	p("c98678",[-14,-6,-11,-13,5,-16,13,-11,12,-4,-10,1])
	p("fff1d2",[-14,-8,-6,-15,6,-16,14,-10,12,-5,4,-7,-12,-1])
	p("dfad88",[-11,-12,4,-15,11,-11,0,-13])
	p("fff6d7",[-15,-5,12,-12,14,-9,-10,0])
	p("a07780",[-14,-8,3,-10,-9,-5])
	p("ffe9c1",[-16,-8,-5,-15,1,-14,-9,-10,-12,-6])
	p("be5943",[-11,-2,13,-9,12,-6,-9,1])
	p(gold,[7,-7,11,-11,14,-7,11,-3])
	p("fff9de",[-12,-10,-6,-15,6,-16,-5,-13])
	p("8d6180",[-10,0,-1,0,-8,2])
	if captain:
		p("17112e",[-12,-7,-7,-11,12,-12,14,-9,-11,-3])
		p(gold,[-12,-5,13,-10,14,-8,-12,-4])
		var knot := _turn_back * 2. - 1.
		if absf(knot) > .03:
			p("ffead0",[10*knot,-3,19*knot,0,20*knot,7-_wind,15*knot,4,9*knot,1])
	else:
		var knot := _turn_back * 2. - 1.
		if absf(knot) > .03:
			p("ffead0",[11*knot,-3,19*knot,1,23*knot,8+_wind*2,16*knot,3,9*knot,1])
			# A narrow end follows the turn and lifts separately from
			# the mantle. It stays on the far side of the covered face.
			var tail := -_silk.x * knot
			var end := _silk.y
			p("aba0ae",[11*knot,-2, 22*knot,2, 22*knot,7, 14*knot,3])
			p("aba0ae",[22*knot,2, tail,end, 22*knot,7])
			p("fff0cb",[11*knot,-3, 22*knot,1, 22*knot,4])
			p("fff0cb",[22*knot,1, tail,end, 22*knot,4])
			p("ffe8aa",[22*knot,4, tail,end, 22*knot,5])
	place(Vector2.ZERO)
	# The belt case is part of the silhouette. Only exposed hardware
	# shields the torso, and a visible finger always wins over brass.
	place_matrix(_pose * Transform2D(-1.18,V(14,-1)))
	p("160e2b",[-12,-5,5,-6,5,6,-10,5,-14,2])
	p("713140",[-11,-4,2,-5,2,3,-10,3])
	p("b57043",[-10,-4,-8,-4,-8,4,-10,4])
	p(gold,[1,-6,4,-6,4,5,2,5])
	if _picking:
		if _on_glass(_point): _hit = false
	elif _extension > 0. and _drop_age == INF:
		_spyglass()
	place(Vector2.ZERO)
	_sleeve(_shoulder, _elbow, 8.1, INK)
	_sleeve(_shoulder+V(0,-1), _elbow, 6.1, "55315e" if captain else "353f83")
	var seam := Color("b57596" if captain else "707ec0")
	_fold(_shoulder, _elbow, 6.5, seam)
	# Shoulder braid rotates with the sleeve. The dark undercut
	# separates it from the lining as the arm crosses the chest.
	var upper := _elbow - _shoulder
	if upper.length_squared() > 1.:
		place(_shoulder, upper.angle())
		p("101532",[-7,-7,2,-10,9,-8,11,6,1,9,-6,7])
		p("91374c" if captain else "245678",[-6,-6,3,-9,8,-7,8,6,2,8,-6,6])
		p(gold,[-6,-6,3,-9,8,-7,3,-7])
		p(gold,[6,-7,8,-7,9,5,7,7])
		p(gold,[-4,-1,0,-5,4,-1,0,3])
		p("572e47",[-2,-1,0,-3,2,-1,0,1])
		place(Vector2.ZERO)
	dot(INK,_elbow.x,_elbow.y,5.25)
	_sleeve(_elbow, _hand, 5.1, INK)
	var cuff := _elbow.lerp(_hand,.69)
	_sleeve(_elbow, cuff, 5.3, "252a58")
	_fold(_elbow, cuff, 5.3, seam)
	_sleeve(cuff, cuff.lerp(_hand,.36), 4.6, "c3704e")
	_fold(cuff, _hand, 4.6, gold)
	_glove(_hand,_wrist,_open,_indicate)
	if not _picking and _drop_age < .61:
		_spyglass()


# Sliding brass sections, blackened leather grip and a single moving
# glint on the glass. This hardware has a separate hit from the glove.
func _spyglass() -> void:
	place_matrix(_tube)
	var end := 8.+21.*_extension
	var iris := end-4.
	p(INK,[-13,-3,iris,-4,iris,4,-13,3])
	p("7b4245",[-12,-2,iris,-3,iris,2,-12,1])
	p("a25337",[-12,-1.9,iris,-2.5,iris,.2,-12,-.3])
	p("fff2bc",[-12,-2.4,iris,-3.3,iris,-1.9,-11,-1.6])
	for ring in [-11., 4., iris*.63]:
		box("311737",ring,-3.7,2.6,7.4)
		box("f1ac60",ring,-3.7,1.3,6.)
	p("251833",[iris,-5,end,-6,end,6,iris,5])
	box("d58850",iris,-4.5,2.5,8.5)
	box("ffedb2",iris,-4.5,2.5,2.)
	box("85cafc",end-1.,-4.,1.2,7.)
	if _glint > .01:
		star(Color(.88,.97,1.,_glint),end,-2.,4.8*_glint)


func _glove(at: Vector2, angle: float, spread: float, point := 0.) -> void:
	# Curl around the brass at rest. Fan the fingers as the wrist
	# clears the rod, with the same silhouette in the shot mask.
	place_matrix(Transform2D(angle,at))
	var gold := Color(RIM).lerp(Color("787aaf"), _dark)
	p(INK,[-5,1,-4,-4,3,-5,5,-2,4,4,-2,5])
	if point > .02:
		var tip := -5.-12.*point
		p(INK,[-4,0,-5,-5,-2,-9,0,-8,1,0])
		p(INK,[1,-3,1,tip,4,tip+.5,5,-5,3,-2])
		p(gold,[4,tip+.5,5,-5,3,-4])
	var reach := 7.*spread
	p(INK,[-4,-2,-4,-4-reach,-2,-5-reach,-1,-4,0,-6-reach,2,-6-reach,2,-3,4,-4-.8*reach,5,-3-.8*reach,4,1])
	p(gold,[3,-4,5,-2,4,3,3,0])
	if spread > .1:
		p(INK,[-3,3,-4-5*spread,-3,-3-4*spread,-5,-1,-2])
		p(gold,[0,-6-reach,2,-6-reach,2,-3,1,-4])
