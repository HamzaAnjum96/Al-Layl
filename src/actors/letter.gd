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
var _shadow := 0.
var _initial_pitch := 0.
var _duration := .52
var pitch := 0.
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
		_shadow = 1.-smoothstep(0.,25.,position.distance_to(_to))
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

func _draw() -> void:
	if _shadow > .001:
		draw_set_transform_matrix(transform.affine_inverse()*Transform2D(0.,_to))
		# Tight contact along the near edge and a softer occlusion beyond.
		glow(Vector2(1.,5.),37.,Color(.04,.02,.13,.68*_shadow),.28)
		p(Color(.09,.05,.20,.64*_shadow),[-21,7,22,3,27,7,-17,13])
		draw_set_transform_matrix(Transform2D.IDENTITY)
	# Preview without writing transient hand offsets into the authored scene.
	if Engine.is_editor_hint():
		for actor in get_parent().get_children():
			if actor.has_signal("preview_changed") and actor.job == "deliver" and actor.is_node_ready():
				draw_set_transform(transform.affine_inverse()*actor.hand_point(19.),-.11*actor.facing)
				break
	draw_texture_rect(SEAL,Rect2(-23.,-14.,46.,29.),false,paper_tint)
	for local in _grips:
		draw_set_transform_matrix(local)
		draw_texture_rect(GRIP,Rect2(-9.,-7.,16.,10.),false)
