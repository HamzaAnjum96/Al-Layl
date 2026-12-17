@tool
extends "res://src/ink.gd"
## The document lives in world space, independent of either performer's rig.
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _angle := 0.

func _ready() -> void:
	if not Engine.is_editor_hint(): return
	for actor in get_parent().get_children():
		if actor.has_signal("preview_changed"):
			actor.preview_changed.connect(queue_redraw)

func hit(at: Vector2) -> bool:
	var v := (at-position).rotated(-rotation).abs()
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
	box("4d2337", -22., -12., 44., 26.)
	g("ffdea2", "fff3ca", [-22,-13,22,-13,22,12,-22,12])
	p("df974f",[-22,12,0,-4,22,12])
	p("fff6cf",[-22,12,0,-2,22,12])
	p("cd7646",[-22,-12,0,6,22,-12])
	p("fff7da",[-22,-13,0,3,22,-13])
	dot("7d132c",0,1,5.55)
	dot("ed2335",0,0,5.)
	dot("b5152d",.45,.65,3.5)
	star("ff8b44",0.,0.,2.55)
