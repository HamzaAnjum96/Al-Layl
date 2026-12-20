@tool
extends Node2D
## A performer is placed at the start of its route. Its station and fallback
## select horizontal destinations. Spawn Y and scale define one fixed plane.
## A new plane requires a new entrance from completely off screen.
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
var _yaw := 1.
var _step_span := 68.
var _pace_x := 0.
var _dt := 0.
var _clock := 0.
var _rest := 0.
var _returning := false
var _flee_to := Vector2.ZERO
var _has_cover := false
var _low_fall := false
var disarmed := false
var _duck_again := -1.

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

func on_lane(point: Vector2) -> Vector2:
	return Vector2(point.x,spawn.y)

func reset() -> void:
	position = spawn
	mark = on_lane(get_node(station).position) if not station.is_empty() else spawn
	shelter = on_lane(get_node(fallback).position) if not fallback.is_empty() else spawn
	direction = float(facing)
	heading = facing
	_yaw = direction
	_pace_x = 0.
	# Scale the step to the patrol. A short stroll needs shorter steps
	# instead of a single slow-motion stride.
	_step_span = clampf(47.+.12*mark.distance_to(spawn),48.,82.)
	stride = gait_offset
	_rest = 0.
	_returning = false
	_has_cover = false
	_low_fall = false
	disarmed = false
	_duck_again = -1.
	speed = 0.
	reaction = -1.
	visible = true
	modulate.a = 1.
	rig.scale = Vector2.ONE
	begin_step(0.,0.)

func begin_step(dt: float, t: float) -> void:
	_dt = dt
	_clock = t
	_pace_x = 0.
	if reaction >= 0.:
		reaction += dt

func pose(next: String, u := 0., face := 0, since_cue := -1.) -> void:
	# A hit during cover starts from the actual compressed pose, including
	# the blends into and out of a crouch. Latch the choice for the fall.
	if next == "down" and action != "down":
		_low_fall = rig._stance.kneel > .28
	action = next
	if face: heading = face
	# Project the turn through a front view. The local joints, hand anchors
	# and silhouette tests share one projection throughout the pivot.
	var speed_of_turn := 6.9 if reaction >= 0. else 4.8
	_yaw = move_toward(_yaw, float(heading), _dt * speed_of_turn)
	direction = sin(_yaw * PI * .5)
	var motion := "collapse" if action == "down" and _low_fall else action
	rig.pose(role, motion, _clock, u, heading, direction, _step_span, 0., _pace_x, position, scale, since_cue)

func hand_point(offset := 0.) -> Vector2:
	var reach: Vector2 = rig.hand + Vector2(offset * direction, 0.)
	return position + reach * scale

func hit(point: Vector2) -> bool:
	return visible and modulate.a > .3 and rig.hit((point-position)/scale/rig.scale)

func _travel(to: Vector2, motion: String) -> void:
	var delta := to - position
	var step := 144. if motion in ["run","sprint"] else _step_span
	_pace_x = delta.x / maxf(.001,_dt)
	var travel := absf(delta.x)
	stride = fposmod(stride + travel/(step*scale.x),1.)
	position = to
	pose(motion,stride,int(signf(delta.x)))

## Synchronised routes have level-authored start/end times. Only 12% of the
## trip at either end accelerates, leaving the cadence even during travel.
func arrive(from: Vector2, to: Vector2, fraction: float, motion: String) -> void:
	var t := clampf(fraction,0.,1.)
	var a := minf(t,1.-t)
	var d := (a*a/.24 if a < .12 else a-.06)/.88
	_travel(on_lane(from.lerp(to, d if t < .5 else 1.-d)),motion)

func advance(to: Vector2, target_speed: float, motion: String) -> bool:
	to = on_lane(to)
	var distance := absf(position.x-to.x)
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
	# One alarm owns the entire escape, including the reaction delay.
	# A new danger may change the exit without restarting the flinch.
	var first := reaction < 0.
	if not first and job == "watch":
		# Only a close report interrupts a lookout already peering up.
		# Never restart the run or turn a kneeling figure in place.
		if _has_cover and reaction > reflex + 1.4 and _duck_again < 0.:
			if at.distance_to(position + Vector2.UP * 75.) < 174.:
				_duck_again = 0.
		return
	if not first and reaction < reflex + .28:
		return
	danger = at
	# Test the whole silhouette. Firing at the sky directly above a
	# runner should never make them reverse back into the crowd.
	var nearest := Vector2(position.x,clampf(at.y,position.y-194.*scale.y,position.y))
	var nearby := nearest.distance_to(at)
	if first:
		reaction = 0.
		_flee_to = shelter
	var choose_exit := first and (fallback.is_empty() or job in ["deliver","receive"])
	if job != "watch" and (choose_exit or nearby < 184.):
		_flee_to = left if at.x >= position.x else right

func flee() -> void:
	var delay := 0. if disarmed else reflex
	if not visible or reaction < delay: return
	var age := reaction-delay
	if age < .28:
		if _has_cover:
			pose("duck",1.,int(signf(danger.x-position.x)))
		else:
			speed = 0.
			pose("disarm" if disarmed else "startle",age/.28)
		return
	if job == "watch":
		if not _has_cover:
			_has_cover = advance(shelter,sprint,"run")
		else:
			var rise := .25*smoothstep(1.,1.6,age)
			if _duck_again >= 0.:
				_duck_again += _dt
				rise *= 1. - smoothstep(0.,.16,_duck_again) + smoothstep(.46,1.,_duck_again)
				if _duck_again >= 1.: _duck_again = -1.
			pose("duck",1.-rise,int(signf(danger.x-position.x)))
	elif advance(_flee_to,sprint,"run"):
		hide()
