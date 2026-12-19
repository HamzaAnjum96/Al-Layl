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


func act(
	time: float, pan: float, alert: float, listen: float, recoil: float,
	fall: float, shield: float, handle: Vector2
) -> void:
	_fall = fall
	_dark = shield
	_wind = sin(time * 4.1) - 1.86 * Breeze.pulse(time, get_parent().position.x)
	var brace := recoil * .25
	var lean := .12 + pan * .10 + alert * .16 + listen * .09 - brace - .18*shield
	# The pivot stays at the hips. On impact the hands release first,
	# then the shoulders roll back and settle behind the parapet.
	var angle := lean - 1.67*smoothstep(.04,.84,fall)
	var sink := 2.1*alert + .7*sin(time*2.5) + 7.*recoil + 56.*fall*fall
	_pose = Transform2D(angle,HIP + V(-4.*recoil, sink))
	_head = _pose * Transform2D(.08+listen*.36+pan*.09-.26*recoil+.4*shield, V(4,-50))
	_shoulder = _pose * V(-6,-30)
	_reach = _pose * V(7,-31)
	var release := smoothstep(0.,.65,fall)
	# Both gloves share the control rod, including during a full diversion.
	# Keep a live searchlight in the far hand through a near miss.
	var released := maxf(release, shield)
	_grip = V(-22,5).lerp(handle,.29).lerp(_pose * V(23,-6),released)
	_grip.y += 8.*sin(PI*released)
	_near_elbow = _reach.lerp(_grip,.48)+V(2.,-5.-alert+25.*released)
	# Withdraw the near hand in an arc. An intact lamp can be regripped;
	# after a lens break the palm stays between the face and the shards.
	_open = 1.-(1.-listen)*(1.-recoil)*(1.-shield)
	var target := _head * V(9.-15.*listen,6.-3.*listen)
	_hand = handle.lerp(target,_open)
	_hand.x += 8.*sin(PI*_open)
	_hand = _hand.lerp(_pose*V(-21,-3),release)
	_open *= 1.-release
	var arm := _hand-_shoulder
	var bend := sqrt(maxf(0., 30.*30.-.25*arm.length_squared()))
	var outside := -arm.orthogonal().normalized()
	_elbow = _shoulder + .5*arm + outside.lerp(Vector2.DOWN,.28)*bend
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
	if _fall > 0. or at.y >= 39. or not Rect2(-164,-72,178,112).has_point(at):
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


func _paint_plane() -> void:
	if _fall >= 1.:
		return
	var gold := Color(RIM).lerp(Color("787aaf"), _dark)
	# Split skirt and the trailing strip of the sash catch the wind.
	place(V(0,33.*_fall*_fall))
	p(INK,[-98,10,-74,12,-62,44,-122,45])
	p("1f265e",[-96,14,-84,14,-101,43,-116,43])
	place(Vector2.ZERO)
	_sleeve(_reach, _near_elbow, 6.4, "141936")
	_sleeve(_near_elbow, _grip, 4., INK)
	l(gold, [_near_elbow.x,_near_elbow.y-4,_grip.x,_grip.y-3], 1.35)
	var cuff_back := _near_elbow.lerp(_grip,.72)
	_sleeve(cuff_back,cuff_back.lerp(_grip,.35),3.9,"b88562")
	_glove(_grip,.13 + 1.7*maxf(_fall,_dark),.42*_dark)
	place_matrix(_pose)
	p(INK,[-7,-49,9,-49,8,-36,-4,-29])
	p(INK,[-22,-34,-6,-41,12,-39,18,-30,11,-2,-14,6])
	p("523263" if captain else COAT,[-22,-34,-9,-40,10,-37,16,-31,9,-4,-7,-8])
	p("301943" if captain else "171b49",[-15,-28,5,-14,10,-3,-13,-4])
	p("bc7280" if captain else "6874b3",[-21,-34,-7,-41,5,-37,-7,-35,-2,-30])
	p("242348",[-10,-40,-3,-44,13,-38,16,-27])
	p("151739",[-7,-35,11,-21,11,-16,-12,-31])
	p(gold,[9,-36,17,-31,12,-5,12,-27])
	p("ab263d",[-16,-6,12,-5,13,2,-14,5])
	p("ff6540",[-14,-6,12,-6,12,-3,-11,-2])
	p("ffc974",[6,-6,10,-6,11,2,7,2])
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
	p(INK,[-10,-6,9,-8,10,5,6,13,-4,10,-11,2])
	p(gold,[9,-6,11,-4,10,5,6,13,8,6])
	p("c98678",[-14,-6,-11,-13,5,-16,13,-11,12,-4,-10,1])
	p("fff1d2",[-14,-8,-6,-15,6,-16,14,-10,12,-5,4,-7,-12,-1])
	p("dfad88",[-11,-12,4,-15,11,-11,0,-13])
	p("fff6d7",[-15,-5,12,-12,14,-9,-10,0])
	p("be5943",[-11,-2,13,-9,12,-6,-9,1])
	p(gold,[7,-7,11,-11,14,-7,11,-3])
	if captain:
		p("17112e",[-12,-7,-7,-11,12,-12,14,-9,-11,-3])
		p(gold,[-12,-5,13,-10,14,-8,-12,-4])
		p("ffead0",[-10,-3,-19,0,-20,7-_wind,-15,4,-9,1])
	else:
		p("ffead0",[-11,-3,-19,1,-23,8+_wind*2,-16,3,-9,1])
	place(Vector2.ZERO)
	_sleeve(_shoulder, _elbow, 8.1, INK)
	_sleeve(_shoulder+V(0,-1), _elbow, 6.1, "55315e" if captain else "353f83")
	dot(INK,_elbow.x,_elbow.y,5.25)
	_sleeve(_elbow, _hand, 5.1, INK)
	var cuff := _elbow.lerp(_hand,.69)
	_sleeve(_elbow, cuff, 5.3, "252a58")
	_sleeve(cuff, cuff.lerp(_hand,.36), 4.6, "c3704e")
	l(gold, [cuff.x,cuff.y-4,_hand.x,_hand.y-3], 1.1)
	_glove(_hand,-.18-.24*_open,_open)


func _glove(at: Vector2, angle: float, spread: float) -> void:
	# Curl around the brass at rest. Fan the fingers as the wrist
	# clears the rod, with the same silhouette in the shot mask.
	place_matrix(Transform2D(angle,at))
	var gold := Color(RIM).lerp(Color("787aaf"), _dark)
	p(INK,[-5,1,-4,-4,3,-5,5,-2,4,4,-2,5])
	var reach := 7.*spread
	p(INK,[-4,-2,-4,-4-reach,-2,-5-reach,-1,-4,0,-6-reach,2,-6-reach,2,-3,4,-4-.8*reach,5,-3-.8*reach,4,1])
	p(gold,[3,-4,5,-2,4,3,3,0])
