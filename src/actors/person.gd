@tool
extends Node2D
## A performer is placed at the start of its route. Its station and fallback
## are sibling Marker2Ds, so editing the route never moves the actor's origin.
signal preview_changed

@export_enum("courier","buyer","guard","porter","sailor") var role := "sailor":
	set(value):
		role = value
		_preview()
@export_enum("deliver","receive","watch","patrol") var job := "patrol":
	set(value):
		job = value
		_preview()
@export var station: NodePath
@export var fallback: NodePath
@export_range(-1,1,2) var facing := 1:
	set(value):
		facing = value
		_preview()
@export_group("Behavior")
@export_range(1.,200.,1., "or_greater") var pace := 54.
@export_range(1.,450.,1., "or_greater") var sprint := 236.
@export_range(.1,12.,.01, "or_greater") var dwell := 1.5
@export_range(0.,1.,.01) var reflex := .17
@export_range(0.,1.,.01) var gait_offset := .08

@onready var rig := $Rig
var spawn := Vector2.ZERO
var mark := Vector2.ZERO
var shelter := Vector2.ZERO
var action := ""
var heading := 1
var stride := 0.
var speed := 0.
var reaction := -1.
var danger := Vector2.ZERO
var direction := 1.
var _dt := 0.
var _clock := 0.
var _rest := 0.
var _returning := false
var _flee_to := Vector2.ZERO
var _has_cover := false

func _ready() -> void:
	spawn = position
	set_notify_local_transform(Engine.is_editor_hint())
	_preview()

func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and Engine.is_editor_hint():
		preview_changed.emit()

func _preview() -> void:
	if Engine.is_editor_hint() and is_node_ready() and rig.has_method("pose"):
		direction = facing
		rig.pose(role,"offer" if job == "deliver" else "idle",0.,.43,facing)
		preview_changed.emit()

func reset() -> void:
	position = spawn
	mark = get_node(station).position if not station.is_empty() else spawn
	shelter = get_node(fallback).position if not fallback.is_empty() else spawn
	direction = float(facing)
	heading = facing
	stride = gait_offset
	_rest = 0.
	_returning = false
	_has_cover = false
	speed = 0.
	reaction = -1.
	visible = true
	modulate.a = 1.
	rig.scale = Vector2.ONE
	begin_step(0.,0.)

func begin_step(dt: float, t: float) -> void:
	_dt = dt
	_clock = t
	if reaction >= 0.:
		reaction += dt

func pose(next: String, u := 0., face := 0) -> void:
	action = next
	if face: heading = face
	# A turn occupies a fraction of a step. The hand passes across the
	# chest during the pivot rather than jumping to the other side.
	direction = move_toward(direction, float(heading), _dt * 6.8)
	rig.scale.x = .71 + .29 * absf(direction)
	rig.pose(role, action, _clock, u, 1 if direction >= 0. else -1)

func hand_point(offset := 0.) -> Vector2:
	var reach: Vector2 = rig.hand
	reach.x *= signf(direction)
	reach.x = (reach.x + offset) * direction
	return position + reach * scale

func hit(point: Vector2) -> bool:
	return visible and modulate.a > .3 and rig.hit((point-position)/scale/rig.scale)

func _travel(to: Vector2, motion: String) -> void:
	var delta := to - position
	var step := 144. if motion in ["run","sprint"] else 112.
	stride = fposmod(stride + delta.length()/(step*scale.x),1.)
	position = to
	pose(motion,stride,int(signf(delta.x)))

## Synchronised routes have level-authored start/end times. Only 12% of the
## trip at either end accelerates, leaving the cadence even during travel.
func arrive(from: Vector2, to: Vector2, fraction: float, motion: String) -> void:
	var t := clampf(fraction,0.,1.)
	var a := minf(t,1.-t)
	var d := (a*a/.24 if a < .12 else a-.06)/.88
	_travel(from.lerp(to, d if t < .5 else 1.-d),motion)

func advance(to: Vector2, target_speed: float, motion: String) -> bool:
	var distance := position.distance_to(to)
	var acceleration := target_speed*4.4
	var braking := sqrt(distance*2.*acceleration)
	speed = move_toward(speed,minf(braking,target_speed),acceleration*_dt)
	_travel(position.move_toward(to,speed*_dt),motion)
	if position.distance_squared_to(to) > .01: return false
	speed = 0.
	return true

func patrol() -> void:
	if _rest > 0.:
		_rest -= _dt
		pose("look",sin(PI*clampf(_rest/dwell,0.,1.)))
	elif advance(spawn if _returning else mark,pace,"walk"):
		_returning = not _returning
		_rest = dwell

func hear(at: Vector2, left: Vector2, right: Vector2) -> void:
	var first := reaction < 0.
	danger = at
	if first or position.distance_to(at) < 310. or job == "watch":
		reaction = 0.
	if first:
		_flee_to = shelter
		if fallback.is_empty() or job in ["deliver","receive"]:
			_flee_to = left if at.x >= position.x else right
	elif absf(position.x - at.x) < 200. and job != "watch":
		_flee_to = left if at.x >= position.x else right

func flee() -> void:
	if not visible or reaction < reflex: return
	var age := reaction-reflex
	if age < .28:
		if _has_cover:
			pose("duck",1.,int(signf(danger.x-position.x)))
		else:
			speed = 0.
			pose("startle",age/.28)
		return
	if job == "watch":
		if not _has_cover:
			_has_cover = advance(shelter,sprint,"run")
		else:
			var rise := .25*smoothstep(1.,1.6,age)
			pose("duck",1.-rise,int(signf(danger.x-position.x)))
	elif advance(_flee_to,sprint,"run"):
		hide()
