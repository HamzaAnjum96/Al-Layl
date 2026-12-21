extends "res://src/ink.gd"
## Directs an exchange between two jobs. Movement, awareness, poses and
## collision live on individual instances of actors/person.tscn.
signal changed(phase: String)
signal passed(from_role: String, to_role: String)
signal dropped(at: Vector2)

@export_group("Exchange")
## Times are measured from the first player input, in seconds.
@export_range(.1,90.,.05, "or_greater") var exchange_time := 4.2
@export_range(.1,90.,.05, "or_greater") var departure_time := 9.4
@export_range(.1,90.,.05, "or_greater") var deadline := 19.
## Position of the near edge of the gatepost, relative to the Gate marker.
@export var jamb_offset := 118.
## The far door latch in the sedan’s local space.
@export var door_offset := 165.
@export_range(0.,300.,1., "or_greater") var spill_radius := 96.
@export_range(1.,5.,.05, "or_greater") var recovery_time := 2.1

@onready var gate: Marker2D = $Gate
@onready var shadow: Node2D = $Shadows/Cast
@onready var post := $Letter
var wake := preload("res://missions/harbor/paper_wake.gd").new()
var torn := preload("res://missions/harbor/torn_letter.gd").new()
@onready var staff := $Spear
var actors: Array = []
var phase := ""
var panic := -1.
var injured := -1
var danger := Vector2.ZERO
var exit := ""
var riding := false
var escaped := false
var spear_hit := false
var board := 0.
var clock := 0.
var carrier := ""
var interrupted := false
var seconds_left: float:
	get: return maxf(0.,deadline-clock)
var letter: Vector2:
	get: return post.position
var tilt: float:
	get: return post.rotation
var visible_letter := true
var loose: bool:
	get: return _spill_age >= 0. and _spill_age < recovery_time - .38
var past_gate: bool:
	get: return _under_arch and _owner.position.x >= gate.position.x + jamb_offset
var _sender
var _receiver
var _watch
var _owner
var _spill := Vector2.INF
var _spill_age := -1.
var _drop_age := -1.
var _wound_age := 0.
var _passing := 0.
var _handoff_offset := Vector3.ZERO
var _drawn := 0.
var _route_wait := 0.
var _idle_time := 0.
var _route_age := 0.
var _car_speed := 0.
var vehicle
var _under_arch := false
var projection: Callable

const JAMB := preload("res://src/actors/jamb.gdshader")
const BESIDE_DOOR := 42.
# The shoulders fold under the far door frame before the envelope
# disappears below the sill. The same poses play in reverse on exit.
const BENT_AT_DOOR := .28
const SEATED := .855

func _mask(item: CanvasItem) -> void:
	var mask := ShaderMaterial.new()
	mask.shader = JAMB
	item.material = mask

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and _under_arch:
		_project_masks()

func _project_masks() -> void:
	# Both shaders clip in stage space. The lens never changes the cut.
	var jamb := gate.position.x + jamb_offset if _under_arch else 9999.
	var origin := global_transform.origin
	var view := Vector3(origin.x, origin.y, 1. / global_transform.x.length())
	for item in [_owner.rig,post]:
		var shader: ShaderMaterial = item.material
		if shader.shader == JAMB:
			shader.set_shader_parameter("view",view)
		shader.set_shader_parameter("exit_jamb",jamb)

func _mask_exit(enabled: bool) -> void:
	if _under_arch == enabled: return
	_under_arch = enabled
	_project_masks()

func _gate_cover() -> void:
	_mask_exit(_owner.position.x > gate.position.x - 68.)

func outdoors(actor: Node2D) -> float:
	if actor != _owner: return 1.
	if _under_arch: return 1.-smoothstep(-63.,61.,actor.position.x-gate.position.x)
	return 1.-smoothstep(.42,SEATED,board)

## The figure enters shade before reaching the stone edge. Its shoes
## can still touch the wet paving beyond the reach of the lantern.
func floor_limit(actor: Node2D) -> float:
	return gate.position.x + jamb_offset if actor == _owner and _under_arch else INF

func _beyond_gate() -> Vector2:
	# Carry the trailing cloth and the back foot past the sightline too.
	var trailing: float = (194. if _owner == _sender else 79.) * _owner.scale.x
	return _owner.on_lane(gate.position + V(jamb_offset+trailing,0.))

func _ready() -> void:
	shadow.draw.connect(_draw_shadows)
	set_notify_transform(true)
	_mask(post)
	# Keep the torn paper on the contact plane, behind the same gate edge.
	torn.material = post.material
	add_child(torn)
	wake.material = post.material
	add_child(wake)
	move_child(wake, shadow.get_parent().get_index())
	for actor in get_children():
		if not actor.has_method("begin_step"): continue
		actors.append(actor)
		if actor.job in ["deliver","receive"]: _mask(actor.rig)
		match actor.job:
			"deliver": _sender = actor
			"receive": _receiver = actor
			"watch": _watch = actor
	assert(_sender != null and _receiver != null, "An exchange needs a deliver and a receive job")
	reset()

func reset() -> void:
	clock = 0.
	_idle_time = 0.
	panic = -1.
	injured = -1
	escaped = false
	riding = false
	board = 0.
	_car_speed = 0.
	exit = ""
	spear_hit = false
	_spill = Vector2.INF
	_spill_age = -1.
	_drop_age = -1.
	_wound_age = 0.
	_route_wait = 0.
	_route_age = 0.
	_passing = 0.
	_handoff_offset = Vector3.ZERO
	_drawn = 0.
	_sender.rig.sash = 1.
	_sender.rig.exchange_phase = -1.
	_receiver.rig.exchange_phase = -1.
	_sender.rig.exchange_reach = Vector2.ZERO
	_receiver.rig.exchange_reach = Vector2.ZERO
	interrupted = false
	visible_letter = true
	_mask_exit(false)
	post.reset()
	torn.reset()
	wake.reset()
	post.scale = Vector2.ONE
	post.show()
	_owner = _sender
	carrier = _owner.role
	staff.reset()
	staff.visible = _watch != null
	_set_phase("approach")
	for actor in actors:
		actor.reset()
	_quiet()
	_finish_step(0.)

## Survey time animates the cast without consuming patrols or deadlines.
func standby(dt: float, t: float) -> void:
	_idle_time = t
	for actor in actors:
		actor.begin_step(dt,t)
		if actor == _sender:
			actor.pose("offer",.43+.027*sin(t*1.58))
		else:
			var glance := maxf(0.,sin(t*1.23 + TAU*actor.gait_offset))
			actor.pose("look",glance*glance*.76)
	_hold()
	_finish_step(dt)

func _set_phase(next: String) -> void:
	if phase == next: return
	phase = next
	changed.emit(phase)

func _hand_over() -> void:
	if _owner == _receiver: return
	_owner = _receiver
	carrier = _owner.role
	passed.emit(_sender.role,_receiver.role)

func _quiet() -> void:
	if escaped and not _receiver.visible: return
	for actor in actors:
		if actor == _watch: actor.rig.staff_foot = staff.position
		if actor != _sender and actor != _receiver: actor.patrol()
	if clock < exchange_time:
		var u := clock / exchange_time
		_sender.arrive(_sender.spawn,_sender.mark,u,"carry")
		# A shorter approach gives the buyer time to check the quay first.
		var distance: float = _receiver.spawn.distance_to(_receiver.mark)
		var wait := clampf(1. - distance / (exchange_time * _receiver.pace),0.,.68)
		if u < wait:
			_receiver.pose("look",.68*sin(u*PI/wait))
		else:
			_receiver.arrive(_receiver.spawn,_receiver.mark,(u-wait)/(1.-wait),"walk")
		_hold()
	elif clock < departure_time:
		_set_phase("exchange")
		var u := (clock-exchange_time)/(departure_time-exchange_time)
		var offer := .43+.57*smoothstep(.05,.36,u)-.63*smoothstep(.69,.98,u)
		var accept := .23+.77*smoothstep(.21,.50,u)-.58*smoothstep(.76,1.,u)
		# Let the buyer test the weight before the courier lets go.
		# The page pitches between the two hand contacts, then follows
		# the buyer's wrist back. Both actors lean into the same pull.
		_passing = smoothstep(.50,.69,u)
		var touch := smoothstep(.38,.49,u)*(1.-smoothstep(.70,.8,u))
		var tug := smoothstep(.48,.65,u)-smoothstep(.65,.8,u)
		var angle := _carry_angle()*lerpf(_sender.direction,_receiver.direction,_passing)
		var pitch: float = 19.*sin(angle)*touch*_sender.direction
		# The buyer tests the weight, lifts the seal into the light and
		# takes it back. Both palms follow the same vertical travel.
		var inspect := smoothstep(.39,.56,u) - smoothstep(.64,.79,u)
		var lift := 3.2*tug - 1.8*touch + 10. * inspect
		_sender.rig.exchange_phase = u
		_receiver.rig.exchange_phase = u
		_sender.rig.exchange_reach = V(4.5*tug,-lift-pitch)
		_receiver.rig.exchange_reach = V(-4.5*tug,-lift+pitch)
		_sender.position = _sender.mark
		_receiver.position = _receiver.mark
		_sender.pose("offer",offer,int(signf(_receiver.mark.x-_sender.mark.x)))
		_receiver.pose("receive",accept,int(signf(_sender.mark.x-_receiver.mark.x)))
		if _passing >= .5: _hand_over()
		post.rotation = angle
		post.position = _edge(_sender,angle*touch).lerp(_edge(_receiver,angle*touch),_passing)
	else:
		if not escaped: _set_phase("departure")
		_hand_over()
		var u := (clock-departure_time)/maxf(.01,deadline-departure_time)
		if _sender.position.distance_squared_to(_sender.spawn) < .1:
			_sender.pose("look",sin(clock)*.25+.4)
		else:
			_sender.advance(_sender.spawn,_sender.pace,"walk")
		if u < .15:
			_receiver.pose("receive",.42+.16*sin(PI*u/.15))
		else:
			# The deadline commits the outcome. Continue through the
			# result animation until the trailing foot clears the jamb.
			_receiver.arrive(_receiver.mark,_beyond_gate(),u-.15,"carry")
			_gate_cover()
		_hold()
		if clock >= deadline:
			escaped = true
			if u >= 1.15: _receiver.hide()
			_set_phase("escaped")

func _edge(actor, angle: float) -> Vector2:
	# Roll the page about the fingers. On the turn, carry the top
	# edge past the chest instead of dragging a palm across the seal.
	var yaw: float = actor.direction
	var offset := V(19.*yaw,13.*(1.-yaw*yaw))*_drawn
	return actor.hand_point()+offset.rotated(angle)*actor.scale

func _carry_angle() -> float:
	return -.112+.018*sin(clock*3.5)

func _hold() -> void:
	post.rotation = _owner.direction*_carry_angle()
	post.position = _edge(_owner,0.)
	# The second hand lets go before the first folds the page inward.
	# Ease away the angle of their shared grip relative to the moving palm.
	if panic >= 0. and panic < .18:
		var slack := _handoff_offset * (1. - smoothstep(0., .18, panic))
		post.position += Vector2(slack.x, slack.y)
		post.rotation += slack.z

func alarm(at: Vector2) -> void:
	danger = at
	if panic < 0.:
		if phase == "exchange":
			var grip: Vector2 = post.position - _edge(_owner,0.)
			_handoff_offset = Vector3(grip.x,grip.y,post.rotation - _owner.direction * _carry_angle())
		panic = 0.
		_set_phase("chase")
	# Changes to the gate or car can still change the destination in
	# _escape(). Noise alone never rewinds a turn, sprint or pickup.
	for actor in actors:
		actor.hear(at,$West.position,$East.position)

func spill(at: Vector2) -> void:
	if not interrupted: _spill = at

func target(at: Vector2) -> int:
	# Use the visible metalwork. A figure framed by the glass is exposed.
	if vehicle and vehicle.visible and vehicle.covers(vehicle.transform.affine_inverse()*at): return -1
	var occluded := _under_arch and at.x >= gate.position.x + jamb_offset
	# The loose letter keeps a world-space transform. Its depth is the
	# carrier's, so a passer-by between us and the seal can stop a shot.
	var front := -INF
	var victim := -1
	if not occluded and visible_letter and post.visible:
		var holder = post.holder_at(at)
		if holder or post.hit(at):
			front = _owner.position.y
			victim = actors.find(holder) if holder else actors.size()
	for i in actors.size():
		var actor = actors[i]
		if occluded and actor == _owner: continue
		if actor.position.y > front and actor.hit(at):
			front = actor.position.y
			victim = i
	return victim

func spear_at(at: Vector2) -> bool:
	if not staff.visible or not staff.hit(at): return false
	if not staff.released and _watch:
		_watch.disarmed = true
	spear_hit = true
	staff.strike(at)
	return true

func update_scene(dt: float,t: float,gate_shut: bool,car) -> void:
	clock = t
	vehicle = car
	for actor in actors: actor.begin_step(dt,t+_idle_time)
	# The courier first checks the quay. A warning shot makes them pull
	# the letter from their sash early. Never conceal it again mid-draw.
	if panic >= 0.: panic += dt
	if _drawn < 1.:
		var draw_time := minf(1.98,exchange_time*.47)
		var ready := minf(draw_time+.44,exchange_time)
		_drawn = maxf(smoothstep(draw_time,ready,clock),smoothstep(.35,.65,panic))
		_sender.rig.sash = 1.-_drawn
		# The page pivots edge-on at the sash, then opens to full width.
		# Its visible width and hit test use exactly the same transform.
		post.scale.x = maxf(.01,_drawn)
	_sender.rig.exchange_phase = -1.
	_receiver.rig.exchange_phase = -1.
	_sender.rig.exchange_reach = Vector2.ZERO
	_receiver.rig.exchange_reach = Vector2.ZERO
	if panic < 0.:
		_quiet()
	else:
		for i in actors.size():
			var actor = actors[i]
			if i == injured:
				_wound_age += dt
				var seated: bool = actor == _owner and board >= SEATED
				if seated and riding:
					# Keep the seat registered to the chassis as the sedan coasts.
					_car_speed = move_toward(_car_speed,0.,dt*440.)
					var travel := dt*_car_speed
					car.position.x -= travel
					actor.position.x -= travel
				# Never play the standing fall through the roof. The envelope
				# still comes loose until it has been stowed in the cabin.
				var bent: bool = actor == _owner and board >= BENT_AT_DOOR
				actor.pose("slump" if bent else "down",minf(1.,_wound_age*2.2))
				if actor == _owner and not seated: _drop(dt)
			elif actor == _owner:
				# Keep driving through the result beat so the plume and
				# long cast shadow sweep clear after the bumper exits.
				if not escaped or riding: _escape(dt,gate_shut,car)
			elif torn.held_by(actor) and actor.reaction < actor.reflex + .28:
				# The courier and buyer both felt the tear. Let the other
				# hand recoil until its normal run starts on the same clock.
				actor.speed = 0.
				actor.pose("recoil", torn.age + dt)
			else:
				actor.flee()
	_finish_step(dt)

func _finish_step(dt: float) -> void:
	torn.advance(dt)
	if _watch:
		if panic > _watch.reflex: staff.drop()
		if not staff.released: staff.held_by(_watch)
		staff.tick(dt)
	if _owner == _sender and _drawn < 1. and _drop_age < 0.:
		post.rotation = lerpf(.53,_carry_angle(),_drawn)*_owner.direction
		post.position = _edge(_owner,post.rotation*(1.-_drawn))
	post.visible = visible_letter and _drawn > .055 and board < SEATED and not escaped
	if post.visible:
		var grip := _passing if phase == "exchange" else (0. if _owner == _sender else 1.)
		post.hands(_sender,_receiver,grip,_drop_age >= 0.)
	wake.advance(dt, post)
	for actor in actors:
		actor.z_index = 2 if actor.position.y > _owner.position.y else 0
	shadow.queue_redraw()

func _drop(dt: float) -> void:
	if _drop_age < 0.:
		_drop_age = 0.
		var foot: Vector2 = _owner.position + V(49.*_owner.heading,-10.)*_owner.scale
		post.release(foot)
		dropped.emit(foot)
	_drop_age += dt
	post.fall(_drop_age)

func _slip(dt: float) -> void:
	interrupted = true
	_spill_age = maxf(_spill_age,0.)+dt
	var pickup := recovery_time-.38
	if _spill_age >= pickup-.42:
		_owner.pose("retrieve",(_spill_age-pickup+.42)/.8)
	else:
		var duration := pickup-.42
		var slip := _spill_age/duration
		_owner.pose("skid",slip)
		if post.wet: wake.skid(_owner,slip,duration,dt)
	if _spill_age < pickup:
		_drop(dt)
		return
	# A grip ends the previous fall. If the carrier is hit while lifting,
	# the next release must inherit this exact height and paper angle.
	_drop_age = -1.
	var lift := smoothstep(pickup,recovery_time,_spill_age)
	post.lift(_owner.hand_point(19.),_owner.direction*_carry_angle(),lift)
	if _spill_age >= recovery_time:
		_spill_age = -1.
		_owner.speed = 0.

func _escape(dt: float,gate_shut: bool,car) -> void:
	if not visible_letter:
		if torn.held_by(_owner):
			# Age from the tear even if another report started the chase.
			_owner.pose("miss", torn.age + dt)
		else:
			_owner.pose("duck",minf(1.,panic*2.7))
		return
	if riding:
		if not car.disabled:
			_car_speed = move_toward(_car_speed,286.,dt*380.)
			car.position.x -= dt*_car_speed
			_board_car(car,1.)
			escaped = car.rear_edge() < 0.
			if escaped: _set_phase("escaped")
			return
		riding = false
	if board > 0. and car.disabled:
		# If the car is stopped mid-step or already in motion, play the
		# same door and seat movement back from its actual position.
		_board_car(car, maxf(0., board-dt/.68))
		return
	if past_gate:
		# Once behind the far pillar no late impact can pull them back.
		if _owner.advance(_beyond_gate(),_owner.sprint,"sprint"):
			_owner.hide()
			escaped = true
			_set_phase("escaped")
		else:
			_hold()
		return
	var route := "trapped" if gate_shut and car.disabled else "car" if gate_shut else "gate"
	if route != exit:
		_route_wait = .29 if exit != "" else .71
		_route_age = 0.
		exit = route
		_owner.speed = 0.
		board = 0.
	_route_age += dt
	if exit == "trapped":
		if _route_age < .33:
			_owner.pose("startle",smoothstep(0.,.33,_route_age))
		else:
			_owner.pose("duck",smoothstep(.33,.82,_route_age),0,_route_age-.33)
		_drop(dt)
		return
	if _spill_age >= 0. or (not interrupted and _owner.position.distance_squared_to(_spill) < spill_radius*spill_radius):
		_slip(dt)
		return
	var to: Vector2 = car.transform*V(door_offset+BESIDE_DOOR,0.) if gate_shut else _beyond_gate()
	if _route_age < _route_wait:
		_owner.pose("protect",smoothstep(0.,_route_wait,_route_age))
		_hold()
		return
	var arrived: bool = board > 0. or _owner.advance(to,_owner.sprint,"sprint")
	if not arrived:
		_gate_cover()
		_hold()
	elif gate_shut:
		_board_car(car,minf(1.,board+dt/1.1))
		riding = board >= 1.
	else:
		_owner.hide()
		escaped = true
		_set_phase("escaped")

func _board_car(car, progress: float) -> void:
	board = progress
	car.board(board)
	# The same actor sits down, stays visible through the glass and rides
	# sideways with the car. The metal covers the pose in both directions.
	var step_in := smoothstep(.39,SEATED,board)
	var seat := door_offset + lerpf(BESIDE_DOOR,11.,step_in)
	_owner.position.x = (car.transform*V(seat,0.)).x
	_owner.pose("board",board,-1)
	_hold()
	# Tuck the envelope against the lap as the forearm passes behind
	# the sill. The visible latch remains a metal target.
	var tuck := smoothstep(.39,.79,board)
	post.position = _owner.hand_point(lerpf(19.,-8.,tuck))
	post.rotation = lerpf(post.rotation,-.41,tuck)

## Composite the overlapping limb masks once before applying the shadow's
## opacity. This avoids building up dark patches at shoulders and knees.
func _draw_shadows() -> void:
	if projection.is_valid():
		if post.visible and _owner.visible:
			post.draw_cast(shadow, _owner.position.y, outdoors(_owner))
		projection.call(shadow)
		return
	for actor in actors:
		if not actor.visible: continue
		var alpha := outdoors(actor)
		if alpha <= 0.: continue
		var ahead := Vector2(actor.scale.x*actor.rig.scale.x,0.)
		var altitude: Vector2 = Vector2(-.68,-.152)*actor.scale.y*alpha
		var cast := Transform2D(ahead,altitude,actor.position)
		actor.rig.draw_shadow(shadow,cast,Color(.063,.038,.231,alpha))
		shadow.draw_set_transform(actor.position + V(2.,1.),0.,V(1.,.15))
		shadow.draw_circle(Vector2.ZERO,32.,Color(.02,.016,.119,.88*alpha),true,-1.,true)
	shadow.draw_set_transform(Vector2.ZERO)
