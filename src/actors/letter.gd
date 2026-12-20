@tool
extends "res://src/ink.gd"
## The document lives in world space, independent of either performer's rig.
const SEAL := preload("res://src/actors/seal.svg")
const GRIP := preload("res://src/actors/grip.svg")
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _angle := 0.
var _grips: Array[Transform2D] = []
var _holders: Array[Node2D] = []
static var _thumb: BitMap
static var _envelope: BitMap
var key_at: Callable
var _shadow := 0.
var _initial_pitch := 0.
var _duration := .52
var _splash := INF
var pitch := 0.
var wet := false
var paper_tint := Color.WHITE

func _ready() -> void:
	if _thumb == null:
		_thumb = BitMap.new()
		_thumb.create_from_image_alpha(GRIP.get_image(),.55)
		_envelope = BitMap.new()
		_envelope.create_from_image_alpha(SEAL.get_image(),.5)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not Engine.is_editor_hint(): return
	for actor in get_parent().get_children():
		if actor.has_signal("preview_changed"):
			actor.preview_changed.connect(queue_redraw)

func hit(at: Vector2) -> bool:
	var local := transform.affine_inverse()*at
	return visible and _ink(_envelope,local,Rect2(-23,-14,46,29))

# Thumbs are drawn above the seal. Pick the foremost one using the same
# transforms as the art, including during hand-to-hand transfer.
func holder_at(at: Vector2) -> Node2D:
	var local := transform.affine_inverse()*at
	for i in range(_grips.size()-1,-1,-1):
		if _ink(_thumb,_grips[i].affine_inverse()*local,Rect2(-9,-7,16,10)):
			return _holders[i]
	return null

func _ink(mask: BitMap, at: Vector2, rect: Rect2) -> bool:
	if not rect.has_point(at): return false
	var uv := (at-rect.position)/rect.size
	return mask.get_bitv(Vector2i(uv*Vector2(mask.get_size())))

func reset() -> void:
	_shadow = 0.
	_splash = INF
	_pitch(0.)
	_grips.clear()
	_holders.clear()
	paper_tint = Color.WHITE

# Turn the entire page towards the ground. The thumb, the alpha mask and
# the wet reflection all use this same transform, including during pickup.
func _pitch(amount: float) -> void:
	pitch = amount
	scale.y = 1. - .43 * pitch
	skew = -.24 * pitch

func release(floor_point: Vector2) -> void:
	_from = position
	_to = floor_point
	_angle = rotation
	_initial_pitch = pitch
	# A second release just above the ground is a short slip.
	_duration = .52 * sqrt(clampf((_to.y - _from.y) / 96., .065, 1.))

func fall(age: float) -> void:
	_splash = age - _duration
	var t := clampf(age / _duration,0.,1.)
	var drift := sin(PI*t) * (_duration / .52)
	position = _from.lerp(_to,t*t)
	position.x += signf(_from.x-_to.x)*drift*5.
	position.y -= drift*6.
	rotation = lerpf(_angle,-.09,smoothstep(0.,1.,t))+.49*sin(t*TAU)*drift
	# The paper catches the wind, then flattens as the leading edge lands.
	var turn := .46 * sin(PI * smoothstep(.08,.70,t)) + smoothstep(.68,1.,t)
	_pitch(lerpf(_initial_pitch,1.,turn))

func lift(edge: Vector2, angle: float, progress: float) -> void:
	_splash = INF
	position = edge
	rotation = lerpf(-.09,angle,progress) + .19*sin(PI*progress)
	_pitch(1.-smoothstep(0.,.53,progress))

func hands(sender, receiver, passing: float, released: bool) -> void:
	_grips.clear()
	_holders.clear()
	if not released:
		_grip(sender,1.-smoothstep(.63,.95,passing))
		_grip(receiver,smoothstep(.02,.32,passing))
	if released or _shadow > 0.:
		_shadow = 1.-smoothstep(0.,43.,position.distance_to(_to))
	queue_redraw()

func _grip(actor, pressure: float) -> void:
	if pressure <= 0. or not actor.visible: return
	# A finger in front of the paper and a palm behind it. Project the
	# thumb from the actual wrist, including the turn across the chest.
	var hand: Vector2 = actor.rig.hand
	var axis: Vector2 = (hand-actor.rig.wrist).normalized()
	var side: float = actor.direction
	var across := -axis.orthogonal()*(1. if side >= 0. else -1.)
	var curl := 1.-absf(side)
	# Keep the thumb broad as the grip moves round to the top edge.
	hand += across*(2.1*curl)
	pressure *= smoothstep(.04,.47,scale.x/scale.y)
	var thumb := Transform2D(axis*(.55+.45*pressure),across*(1.-.32*curl),hand-axis*(1.-pressure)*4.5)
	_holders.append(actor)
	_grips.append(transform.affine_inverse()*actor.transform*thumb)

# The document borrows the actor's projected shadow buffer, so a hand
# crossing its silhouette cannot produce a second layer of darkness.
func cast_pose(line: float, light: Vector4) -> Transform2D:
	var key := smoothstep(.04,.91,light.x)
	var edge := clampf((791. - .044 * position.x - line) / 212., .085, .36)
	var away := V(lerpf(.98,-light.y * 1.44,key),minf(edge,.27 + .11*light.x))
	# The centre of a horizontal page sits ten units above the foot line.
	# Blend its basis from upright to ground-facing without inflating it.
	var height := maxf(0.,line - position.y - pitch * 10.)
	var axis := Transform2D(Vector2.RIGHT, -away, Vector2.ZERO)
	var x := (axis * transform.x).lerp(transform.x,pitch)
	var y := (axis * transform.y).lerp(transform.y,pitch)
	return Transform2D(x, y, V(position.x,line-10.*pitch)+away*height+V(.6,1.5)*pitch)


func draw_cast(canvas: Node2D, line: float, exposure: float) -> void:
	if not key_at.is_valid() or exposure <= .001: return
	var source: Vector4 = key_at.call(V(position.x,line))
	var density := (.44 + .44 * source.x) * exposure
	var shade := Color(1.,source.x,clampf((line-500.)/300.,0.,1.)) * density
	shade.a = 1.
	canvas.draw_set_transform_matrix(cast_pose(line,source))
	canvas.draw_rect(Rect2(-22.,-13.,44.,26.),shade)
	canvas.draw_set_transform(Vector2.ZERO)


func _damp_fold() -> void:
	# As the leading edge absorbs rain, expose the thickness of the
	# embossed wax and the hairline of light under the lifted fold.
	var water := pitch * smoothstep(-.04,.22,_splash) if is_finite(_splash) else pitch
	if wet:
		p(Color(.41,.13,.16,.51*water),[-22,7,-18,8,-14,7,-6,10,6,9,10,8,22,7,22,12,-22,13])
		p(Color(paper_tint,.86*water),[-22,11,-18,10,-7,12,-22,13])
		p(Color(paper_tint,.7*water),[8,10,21,8,21,10,16,11])
		p(Color(.11,.09,.22,.5*water),[-22,-11,-14,-5,-5,1,-12,-1])
		p(Color(.11,.09,.22,.5*water),[21,-10,12,-1,4,3,10,-3])
	var wax := pts([-7,0,-6,-4,-2,-6.5,2,-6.5,6,-4,7,1,5,5,1,7,-3,6,-6,4])
	var uv := PackedVector2Array()
	for i in wax.size():
		uv.append((wax[i]+V(23.,14.))/V(46.,29.))
		wax[i] *= V(1.+.13*pitch,1.+.37*pitch)
		wax[i].y -= 1.2*pitch
	draw_colored_polygon(wax,paper_tint,uv,SEAL)


func _draw() -> void:
	if _shadow > .001:
		draw_set_transform_matrix(transform.affine_inverse()*Transform2D(0.,_to))
		# The wide penumbra closes up as the leading edge makes contact.
		glow(V(1.,3.),49.,Color(.02,.01,.11,.90*_shadow),.42)
		glow(V(1.,6.),34.,Color(.03,.02,.11,.83*_shadow),.25)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	# Preview without writing transient hand offsets into the authored scene.
	if Engine.is_editor_hint():
		for actor in get_parent().get_children():
			if actor.has_signal("preview_changed") and actor.job == "deliver" and actor.is_node_ready():
				draw_set_transform(transform.affine_inverse()*actor.hand_point(19.),-.11*actor.facing)
				break
	draw_texture_rect(SEAL,Rect2(-23.,-14.,46.,29.),false,paper_tint)
	if pitch > .01: _damp_fold()
	# As the sheet turns, the lit facet of the gold impression moves
	# against the dark red rim. Keep the dark wax readable in moonlight.
	var roll := smoothstep(-.13,.13,rotation)
	var key := smoothstep(.77,1.,paper_tint.r)
	var point := V(-2.81 + 5.25 * roll,-4.4 + .6 * cos(TAU * roll)-2.7*pitch)
	glass_glint(point, 3.7 + 4.7 * sin(PI * roll), Color(1.,.92,.67,.22 + .6 * key))
	var rim := Color(1.,.97,.74,.44 + key * .46)
	draw_arc(V(0.,-1.7*pitch),4.94+1.5*pitch,-2.42 + 1.15 * roll,-1.96 + 1.15 * roll,8,rim,.81,true)
	for local in _grips:
		# A sliver of occlusion where the padded thumb presses the fold.
		var shade := local
		shade.origin.y += 1.24
		draw_set_transform_matrix(shade)
		draw_texture_rect(GRIP, Rect2(-9.,-7.,16.,10.), false, Color(.57,.16,.13,.32))
		draw_set_transform_matrix(local)
		draw_texture_rect(GRIP,Rect2(-9.,-7.,16.,10.),false)
