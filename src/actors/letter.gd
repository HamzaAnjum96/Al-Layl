@tool
extends "res://src/ink.gd"
## The document lives in world space, independent of either performer's rig.
const SEAL := preload("res://src/actors/seal.svg")
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _angle := 0.

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not Engine.is_editor_hint(): return
	for actor in get_parent().get_children():
		if actor.has_signal("preview_changed"):
			actor.preview_changed.connect(queue_redraw)

func hit(at: Vector2) -> bool:
	var v := (transform.affine_inverse()*at).abs()
	return visible and v.x<=25. and v.y<=16.

func release(floor_point: Vector2) -> void:
	_from = position
	_to = floor_point
	_angle = rotation

func fall(fraction: float) -> void:
	var t := clampf(fraction,0.,1.)
	position = _from.lerp(_to,t)
	position.y -= sin(t*PI)*32.
	rotation = _angle + (3.07-_angle)*smoothstep(0.,1.,t)

func _draw() -> void:
	# Preview without writing transient hand offsets into the authored scene.
	if Engine.is_editor_hint():
		for actor in get_parent().get_children():
			if actor.has_signal("preview_changed") and actor.job == "deliver" and actor.is_node_ready():
				draw_set_transform(transform.affine_inverse()*actor.hand_point(19.),-.11*actor.facing)
				break
	draw_texture_rect(SEAL,Rect2(-23.,-14.,46.,29.),false)
