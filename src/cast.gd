@tool
extends Node2D
## Articulated wardrobe. Each piece is painted once at 6× resolution with its
## own joint pivot. All five roles share one atlas, one gait solver and one
## picking path. The actor node owns the world transform, path and behavior.

const Breeze := preload("res://src/air/breeze.gd")
const Motion = preload("res://src/rig/motion.gd")
const ART = preload("res://src/rig/wardrobe.png")
const OPAQUE = preload("res://src/rig/wardrobe.res")
const ROLE := {"courier":0,"buyer":1,"guard":2,"porter":3,"sailor":4}
const SHADOW := Color(.72,.70,.88)
const SCALE := 6.
# Frontal cels occupy the right end of each wardrobe row. During a pivot
# the head leads, then the shoulders and finally the turn of the hips.
const FACE := Rect2(368,0,48,50)
const CHEST := Rect2(312,0,56,96)
const WRAP := Rect2(368,50,54,35)
const COAT := Rect2(424,0,86,92)
const ROW := 96.
enum {BODY, HEAD, COLLAR, UPPER, SLEEVE, THIGH, SHIN, SHOE, SKIRT, HAND, TIE}
# Source rectangle (in drawing units), then pivot in atlas space.
const REGIONS := [
	Rect2(0,0,56,96),Rect2(56,0,48,50),Rect2(56,50,54,35),
	Rect2(112,0,27,54),Rect2(140,0,25,49),
	Rect2(166,0,34,68),Rect2(201,0,25,64),Rect2(166,70,38,23),
	Rect2(226,0,86,92),Rect2(120,60,30,25),Rect2(56,85,54,11)]
const PIVOTS := [
	Vector2(28,76),Vector2(80,37),Vector2(83,66),
	Vector2(126,11),Vector2(152,9),
	Vector2(183,11),Vector2(213,9),Vector2(176,81),
	Vector2(286,15),Vector2(128,73),Vector2(106,90)]

var staff_foot := Vector2.INF
var _tie := -1
var hand := Vector2.ZERO
var wrist := Vector2.ZERO
var elbow_at := Vector2.ZERO
var exchange_reach := Vector2.ZERO
var exchange_phase := -1.
## Progress of the hand toward a concealed pocket. Zero for an empty hand.
var sash := 0.
var _role := -1
var _facing := 1
var _action := ""
var _last_t := -1.
var _fade_started := -1.
var _impulse := 0.
var _stance := Motion.new()
var _last := Motion.new()
var _yaw := 1.
var _turn := 0.
var _hip := Vector2.ZERO
# Delayed angle and height samples for the scarf. The first follows the
# collar and subsequent ones lag further behind along the length of silk.
const LINKS := 6
var _trail := PackedVector2Array()
var _blend_time := .2
var _launch_x := 0.
var _clearance := 0.
var _heading := 1
var _first_step := 0
var _pivot := 1.
var _anchors := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _ground := Vector2.ZERO
var _ground_scale := Vector2.ONE
var _last_feet := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _coat := -1
var _contact := PackedVector2Array([Vector2.ZERO,Vector2.ZERO])
const ROWS := 12
var _cloth := PackedVector2Array()
var _cloth_uv := PackedVector2Array()
var _seams := PackedInt32Array()
var _offset := PackedVector2Array()
var _cloth_ink := PackedColorArray()


# Retain the same draw slots and vertex storage throughout playback.
var _count := 0
var _bone: Array[Transform2D] = []
var _origin: Array[Rect2] = []
var _part: Array[Rect2] = []
var _dye: Array[Color] = []

const TAIL := 25
var _strip := PackedInt32Array()
var _lining := PackedColorArray()
var _silk := PackedVector2Array()
var _under := PackedVector2Array()
var _welt := PackedVector2Array()
var _shade := PackedColorArray()
var _light := PackedColorArray()

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bone.resize(17)
	_origin.resize(17)
	_part.resize(17)
	_dye.resize(17)
	_trail.resize(LINKS+1)
	_cloth_ink.resize((ROWS+1)*2)
	_offset.resize(ROWS+1)
	_cloth.resize((ROWS+1)*2)
	_cloth_uv.resize((ROWS+1)*2)
	for i in ROWS:
		var k := i*2
		_seams.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2]))
	# Connect each fold only to the next one. A general polygon tessellator
	# changes diagonals every frame and flickers across the coloured bands.
	for i in TAIL-1:
		var j := 2*TAIL-i-1
		_strip.append_array(PackedInt32Array([i,i+1,j,j,i+1,j-1]))
	for strip in [_silk,_under,_welt,_shade,_light,_lining]:
		strip.resize(TAIL*2)

const SILK_LIGHT := Color("ff4635")
const SILK_DARK := Color("ae092a")
const SILK_EDGE := Color("ff9952")
const LINING_DARK := Color("750c35")
const LINING_LIGHT := Color("d71938")

func pose(role:String, action:String, t:float, progress:float, facing:int,
		yaw:=2., span:=Motion.WALK_STEP, slope:=0., velocity_x:=0.,
		ground:=Vector2.ZERO, ground_scale:=Vector2.ONE, since_cue:=-1.) -> void:
	var index:int = ROLE.get(role,0)
	var dt := t - _last_t
	if t < _last_t or index!=_role or t==0.:
		_fade_started = -1.
		dt = -1.
		_heading = facing
		_pivot = 1.
	elif action!=_action:
		var saved := _last
		_last = _stance
		_stance = saved
		# Scheduled gestures can finish between two rendered frames.
		# Start the blend at the cue and use the final recoil pose, so
		# a slower display sees the same hand path through the crouch.
		if since_cue >= 0. and _action == "startle" and action == "duck":
			_fade_started = t - since_cue
			_last.sample(role,_action,_fade_started,1.,1.74*index,span,slope)
		else:
			_fade_started = t - minf(1./30.,dt)
		_launch_x = _ground.x
		match action:
			"disarm": _blend_time = .072
			"startle","down","board": _blend_time = .15
			"sprint","run": _blend_time = .214
			"offer","receive","look","station","idle": _blend_time = .29
			_: _blend_time = Motion.FADE
	_action = action
	_last_t = t
	_role = index
	if facing != _heading:
		_heading = facing
		# This ankle will be on its support sweep at mid-turn.
		_first_step = 1 if action in ["walk","carry"] and progress<.5 else 0
		for i in 2: _anchors[i] = _last_feet[i] * _ground_scale + _ground
	_ground = ground
	_ground_scale = ground_scale
	_yaw = float(facing) if yaw>1. else yaw
	_pivot = 1.-acos(clampf(_yaw*facing,-1.,1.))/PI
	_facing = 1 if _yaw>=0 else -1
	_turn = 1.-absf(_yaw)
	_impulse = 0.
	_clearance = 0.
	_stance.sample(role,action,t,progress,1.74*index,span,slope)
	if role == "guard" and action == "station" and staff_foot.is_finite():
		# The planted foot of the spear is fixed before the second hand
		# closes. Recover its line in actor coordinates even on a return patrol.
		var base := (staff_foot-ground)/ground_scale * Vector2(_facing,1.)
		var grip := _stance.hands[1]
		var target := grip.x+(base.x-grip.x)*34./maxf(1.,base.y-grip.y)
		var lock := smoothstep(.13,.22,progress)-smoothstep(.54,.59,progress)
		_stance.hands[0].x = lerpf(_stance.hands[0].x,target,lock)
	if action in ["offer","receive"]:
		_stance.hands[1] += exchange_reach
		if exchange_phase >= 0.:
			_stance.inspect_letter(action, exchange_phase)
	if sash > 0.:
		_stance.hands[1] = _stance.hands[1].lerp(_stance.hip + Vector2(14.,-6.),sash)
		_stance.palms[1] = lerp_angle(_stance.palms[1],.61,sash)
		_stance.hand_shape = Motion.PINCH
	if t-_fade_started < _blend_time:
		var u := smoothstep(0.,_blend_time,t-_fade_started)
		# Avoid blending straight through the shoulder when a recoiling
		# arm comes forward. The hand sweeps down past the hip first.
		if action in ["sprint","run"] and _last.rear_shape==Motion.OPEN:
			_impulse = sin(PI*u)
		_stance.blend_from(_last,u)
		if _pivot >= 1. and action in ["walk","carry","run","sprint"]:
			# The root already accelerates during a launch. Keep the
			# departing pose on the ground in world space as it fades.
			var advance := (ground.x-_launch_x)*_facing/ground_scale.x
			for i in 2:
				_stance.soles[i].x -= advance*(1.-u)
		if action in ["walk","carry","run","sprint","duck","startle","idle","look","station","wait"]:
			_clearance = 5.*sin(PI*u)
	_assemble(dt,velocity_x)
	queue_redraw()

func _assemble(dt:float,velocity_x:float) -> void:
	_count = 0
	_tie = -1
	var side := 1. - _turn
	var pivot_step := sin(_pivot*PI)
	_hip = _stance.hip * Vector2(side,1.) + Vector2.DOWN * (4.2*pivot_step)
	var body := Transform2D(_stance.lean*side,_hip)
	var neck := body*Vector2(3*side,-68)
	if _role==0:
		_wind(body*Vector2(-5*side,-63),dt,velocity_x)
	_arm(0,body*Vector2(-_stance.spread,-54))
	_leg(0)
	_leg(1)
	# Lead with the head. A single solid drawing is used for each part of
	# the turn, including in the picking mask and the projected shadow.
	var turn_phase := (_pivot-.5)*PI
	var head_on := absf(turn_phase+.16) < .55
	var square := absf(turn_phase) < .64
	var facing_camera := absf(turn_phase-.11) < .76
	var hem := Transform2D(_stance.trim*side,_stance.skirt,0.,_hip)
	hem.y.x += .13*_turn
	_coat = _count
	_mount(SKIRT,hem,false,-1,facing_camera)
	_drape(facing_camera)
	_mount(BODY,body,false,-1,square)
	# Drop the chin into a turn before the shoulders cross. Keep the
	# tilt continuous in world space as the side projection changes sign.
	var tilt := _stance.nod*side+.12*sin(TAU*_pivot)*pivot_step
	_mount(HEAD,Transform2D(tilt,neck),false,-1,head_on)
	if _role!=1:
		_mount(COLLAR,Transform2D(_stance.lean*side,body*Vector2(0,-63)),false,-1,square)
	if _role>=2:
		_waist_tie(body,velocity_x)
	_arm(1,body*Vector2(_stance.spread,-54))


# A weighted waist knot follows each patrol. Wind bends the free end to
# screen left. As the wearer turns, it drops vertically through the pivot.
func _waist_tie(body:Transform2D,velocity_x:float) -> void:
	var knot := body*Vector2(-11.*absf(_yaw),-11.)
	var pressure := Breeze.pulse(_last_t-.21,_ground.x)
	var pulse := sin(_last_t*5.+_role*1.2)
	var drag := clampf(velocity_x/235.,-1.,1.)
	var rest := 1.-.85*_stance.dropped-.52*_stance.kneel
	var swing := (.62*_yaw+.46*pressure+.42*drag+.083*pulse)*rest
	# The loose end folds flat on the paving when the wearer falls.
	# Pull it clear of the knee on a collapse from cover.
	var land := smoothstep(-44.,-16.,knot.y)
	swing = lerpf(swing,1.64*_facing,land)
	# Shear keeps the fold readable all the way through the pivot.
	var local := Transform2D(-PI*.5+swing*_facing,knot)
	local.x *= .43+.52*rest
	local.y *= _facing
	local.y.x += _facing*.14*sin(_last_t*6.2+_role)*(1.-land)
	_tie = _count
	_mount(TIE,local)


func tie_span(placement:Transform2D) -> Vector4:
	if _tie < 0: return Vector4.ZERO
	placement.x *= _facing
	var knot := placement*_bone[_tie]
	var tip := knot*Vector2(-44.,-2.)
	return Vector4(knot.origin.x,knot.origin.y,tip.x,tip.y)


func _mount(id:int, joint:Transform2D, dim:=false, style:=-1, front:=false) -> void:
	var rect:Rect2 = REGIONS[id]
	_part[_count] = Rect2(rect.position-PIVOTS[id],rect.size)
	# Only the near wrist wears the watch. Reuse the vacant collar slot.
	if id == SLEEVE and _role == 1 and dim:
		rect.position = Vector2(68.,46.)
	if front:
		match id:
			HEAD: rect = FACE
			BODY: rect = CHEST
			COLLAR: rect = WRAP
			SKIRT:
				rect = COAT
				_part[_count].position.x = -43.
		# Frontal designs are asymmetrical. Keep them in world-space
		# orientation as the limbs change from one side to the other.
		joint.x *= _facing
	var source := rect.position+Vector2(0.,ROW*(_role if style<0 else style))
	_origin[_count] = Rect2(source*SCALE,rect.size*SCALE)
	_bone[_count] = joint
	_dye[_count] = SHADOW if dim else Color.WHITE
	_count += 1

# Skirt fabric shears progressively from the waist. Interpolate the exact
# same row offsets for picking. No mesh readback or per-frame rasterization.
func _drape(front:bool) -> void:
	var part := _part[_coat]
	var region := _origin[_coat]
	var dims := Vector2(ART.get_size())
	var billow := (1.-_stance.fold)*(1.-_stance.dropped)*(1.-_stance.tuck)
	var crosswind := Breeze.pulse(_last_t-.08, _ground.x)
	var force := 2.9 + 1.6 * crosswind + 5.5*_stance.gust
	var knee := .14*(_stance.soles[1].x-_stance.soles[0].x)
	var phase := _last_t*4.1+_role*1.7
	var flutter := _stance.flutter
	for row in ROWS+1:
		var v := float(row)/ROWS
		var drop := smoothstep(.15,.98,v)
		# Cloth follows the leading knee at the waist. Let the hem
		# kick up after toe-off, with a faster ripple along the edge.
		var roll := sin(5.5*v-phase)
		var ripple := sin(9.2*v-1.51*phase)
		var fold := force*roll+1.9*ripple+knee*(1.-v) - _facing * crosswind * 5.2
		var lift := -1.3*roll+4.1*flutter - crosswind * 2.4
		_offset[row] = Vector2(fold,lift)*(drop*billow)
		var shade := (.5+.5*cos(5.5*v-phase))*(.7+.3*ripple)*drop*billow
		for j in 2:
			var uv := Vector2(j,v)
			_cloth_ink[2*row+j] = Color.WHITE.lerp(SHADOW,shade*(.73 if j==0 else .31))
			_cloth[2*row+j] = part.position+part.size*uv+_offset[row]
			_cloth_uv[2*row+j] = (region.position+uv*region.size)/dims
	if front:
		_bone[_coat].y.x = -.20*_yaw

func _draw_coat(canvas:Node2D,colors:PackedColorArray) -> void:
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),
		_seams,_cloth,colors,_cloth_uv,PackedInt32Array(),PackedFloat32Array(),ART.get_rid())

func sole(i:int) -> Vector2:
	return _contact[i]

func _span(id:int,a:Vector2,b:Vector2,length:float,dim:bool) -> void:
	var axis := b-a
	# Preserve cross section with a non-uniform stretch along the bone.
	var unit := axis.normalized()
	_mount(id,Transform2D(unit.orthogonal(),axis/length,a),dim)

func _hinge(a:Vector2,b:Vector2,radius:float,side:float) -> Vector2:
	# Soften the knee and elbow as they approach the reach limit.
	var d := b-a
	var bend := radius*radius-d.length_squared()*.25
	bend = sqrt(.5*(bend+sqrt(bend*bend+324.)))
	return (a+b)*.5+d.normalized().orthogonal()*side*bend

# The sleeve shades the torso on the same line as the visible bones.
func sleeve_span(placement: Transform2D) -> Vector4:
	var a := placement * elbow_at
	var b := placement * wrist
	return Vector4(a.x,a.y,b.x,b.y)


func _leg(i:int) -> void:
	var lateral := float(i*2-1)
	var hip := _hip+Vector2(lateral*5.*_yaw*_facing,0.)
	# A pivot is two consecutive steps. Pin the supporting foot to its
	# world contact until lift-off, and advance the other through a low arc.
	var ankle := _stance.soles[i]
	var roll := _stance.rolls[i]
	if _pivot < 1.:
		# One foot takes the weight before the other leaves the
		# ground. Ease the toe roll out of the pivot into the stride.
		var first := i==_first_step
		var step := smoothstep(0.,.5,_pivot) if first else smoothstep(.5,1.,_pivot)
		var fixed := (_anchors[i]-_ground)/_ground_scale
		var next := ankle * Vector2(_heading,1.)
		ankle = fixed.lerp(next,step) * Vector2(_facing,1.)
		var settle := smoothstep(.50,.94,_pivot) if first else step
		var contact := lerpf(fixed.y,-6.,step)
		ankle.y = lerpf(contact,ankle.y,settle)-8.*sin(PI*step)
		roll *= settle
	elif _clearance > 0.:
		# Transfer weight rather than sliding both boots into the pose.
		# Solve after blending as interpolated rolls can dip below ground.
		var lift := smoothstep(4.,30.,absf(_last.soles[i].x-ankle.x))
		ankle.y -= _clearance*lift
		var heel_y := 6.*cos(roll)-4.*sin(roll)
		var toe_y := 5.*cos(roll)+21.*sin(roll)
		ankle.y = minf(ankle.y,-maxf(heel_y,toe_y))
	_last_feet[i] = ankle * Vector2(_facing,1.)
	var kneel := _stance.kneel if i==0 else 0.
	var knee := _hinge(hip,ankle,46.5-5.*kneel,1.-_turn)
	if _stance.dropped>0.:
		knee = knee.lerp(Vector2(33,-39 if i==0 else -14),_stance.dropped)
	var shoe := Transform2D(roll*(1.-_turn),ankle)
	shoe.x *= 1.-.61*_turn
	shoe.origin -= shoe.x*(8.*_turn)
	_mount(SHOE,shoe,i==0)
	# Use whichever end of the shoe is lower as a heel lifts or lands.
	var heel := shoe*Vector2(-4,6)
	var toe := shoe*Vector2(21,5)
	var w := smoothstep(-3.,3.,toe.y-heel.y)
	_contact[i] = Vector2(lerpf(heel.x,toe.x,w)*_facing,maxf(heel.y,toe.y))
	_span(SHIN,knee,ankle,47.,i==0)
	_span(THIGH,hip,knee,49.,i==0)

func _arm(i:int,shoulder:Vector2) -> void:
	# Rotate both arms through a relaxed front three-quarter pose instead
	# of reflecting the extended wrist when the actor changes direction.
	var lateral := float(i*2-1)*_facing
	var palm := _stance.hands[i]
	if i==0:
		palm.y += _impulse*32.
	var chest := _hip.y+(6. if i==1 else 14.)
	var cross := sin(_turn*1.38)/sin(1.38)
	palm = palm.lerp(Vector2((13. if i==1 else 24.)*lateral,chest),cross)
	# Let the arm swing low as it crosses the torso so the cuff
	# clears the upper sleeve even in the foreshortened view.
	palm.y += 9.*sin(PI*cross)
	if i==1: hand = palm*Vector2(_facing,1.)
	shoulder = shoulder.lerp(_hip+Vector2(17.*lateral,-54.),cross)
	var direction := lerp_angle(_stance.palms[i],PI*.5,cross)
	var socket := palm-Vector2.RIGHT.rotated(direction)*14.
	if i==1: wrist = socket*Vector2(_facing,1.)
	# Rotate the bend around the shoulder-to-wrist axis. Sliding an elbow
	# directly to a turnaround key can push it right through the cuff.
	var bend := lerpf(-1.,.78*lateral,smoothstep(.18,1.,cross))
	var elbow := _hinge(shoulder,socket,34.7,bend)
	if _stance.dropped>0.:
		elbow = elbow.lerp((shoulder+socket)*.5+Vector2.UP*4.,_stance.dropped)
	if i == 1:
		elbow_at = elbow * Vector2(_facing,1.)
	_span(UPPER,shoulder,elbow,34.,i==0)
	_mount(HAND,Transform2D(direction,socket),i==0,_stance.hand_shape if i else _stance.rear_shape)
	_span(SLEEVE,elbow,socket,33.,i==0)

# Damped follow-through along the scarf. A bank of small delays lets a
# reversal flow out toward the tip. Store only in pose(), so additional
# shadow and reflection passes never advance the simulation.
func _drag(target:Vector2,dt:float) -> void:
	if dt < 0. or dt > .5:
		_trail.fill(target)
		return
	if dt == 0.: return
	var steps := ceili(dt*90.)
	var pull := 1.-exp(-dt*12./steps)
	var drift := 1.-exp(-dt*27./steps)
	for step in steps:
		_trail[0] = Vector2(lerpf(_trail[0].x,target.x,pull),target.y)
		for i in range(1,LINKS+1):
			_trail[i] = _trail[i].lerp(_trail[i-1],drift)

func _wind(knot:Vector2,dt:float,velocity_x:float) -> void:
	var t := _last_t
	var pressure := Breeze.pulse(t-.13, _ground.x)
	var span := (109. + 13. * pressure + _stance.gust*19.)*(1.-.38*_stance.fold)*(1.-.86*_stance.tuck)
	var air := -PI*smoothstep(86.,204.,-velocity_x - 19.*pressure)
	_drag(Vector2(air,knot.y),dt)
	var amplitude := 1.-.94*_stance.dropped-.60*_stance.fold
	var droop := (27. - pressure * 30. - _stance.gust*18.)*amplitude
	var origin := knot*Vector2(_facing,1.)
	var arc := Vector2.ZERO
	var phase := -Breeze.drift(t) * 5.8 + .41*sin(1.8*t)
	var gust := (.62 + .43 * pressure)*amplitude
	for i in TAIL:
		var u := i/float(TAIL-1)
		var j := 2*TAIL-i-1
		var link := mini(floori(u*LINKS),LINKS-1)
		var sample := _trail[link].lerp(_trail[link+1],u*LINKS-link)
		var sweep := lerpf(sample.x,-.87,_stance.tuck)
		var normal := Vector2(-sin(sweep),cos(sweep))
		if i>0:
			arc -= normal.orthogonal()*(span/(TAIL-1))
		var lag := clampf(sample.y-knot.y,-10.,10.)*amplitude*(1.-_stance.tuck)
		var wave := sin(8.6*u-phase)
		var end := sin(3.4*u-t*2.09)
		var roll := smoothstep(-.7,.6,cos(8.6*u-phase))
		# Highlights travel across each fold as the trailing points
		# separate. The shorter lining catches the breeze later.
		var tone := SILK_DARK.lerp(SILK_LIGHT,roll)
		_shade[i] = tone
		_shade[j] = tone.darkened(.18)
		_light[i] = tone.lerp(SILK_EDGE,.29+.57*roll)
		_light[j] = tone
		_lining[i] = LINING_DARK.lerp(LINING_LIGHT,.5+.5*wave)
		_lining[j] = _lining[i].darkened(.13)
		var width := (14.-5.*u+2.*wave)*(1.-smoothstep(.84,1.02,u))
		var root := origin+Vector2(0.,lag)
		var d := (13.*u*end+10.*wave*sqrt(u))*gust+droop*u
		_silk[i] = root+arc+normal*(d-6.)
		_silk[j] = _silk[i]+normal*width
		_welt[i] = _silk[i]
		_welt[j] = _silk[i]+normal*(width*(.054+.117*roll))
		var curl := (11.*u*end+14.*sin(9.3*u-phase-.71)*sqrt(u)+8.*u)*gust
		_under[i] = root+arc*.87+normal*(curl+droop*u+3.)
		_under[j] = _under[i]+normal*((12.-3.*u)*(1.-smoothstep(.83,1.02,u)))

func _draw() -> void:
	draw_costume(self, Transform2D.IDENTITY)


## The rain strip can reuse the live wardrobe, including the silk and coat,
## without duplicating the skeleton or simulating a second performance.
func draw_costume(layer:Node2D, placement:Transform2D) -> void:
	if _role==0:
		layer.draw_set_transform_matrix(placement)
		var canvas := layer.get_canvas_item()
		RenderingServer.canvas_item_add_triangle_array(canvas,_strip,_under,_lining)
		RenderingServer.canvas_item_add_triangle_array(canvas,_strip,_silk,_shade)
		RenderingServer.canvas_item_add_triangle_array(canvas,_strip,_welt,_light)
	placement.x *= _facing
	for i in _count:
		layer.draw_set_transform_matrix(placement*_bone[i])
		if i==_coat:
			_draw_coat(layer,_cloth_ink)
		else:
			layer.draw_texture_rect_region(ART,_part[i],_origin[i],_dye[i])
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)


func hit(local:Vector2) -> bool:
	if _role<0:return false
	if _role==0 and (Geometry2D.is_point_in_polygon(local,_silk) or Geometry2D.is_point_in_polygon(local,_under)):
		return true
	local.x *= _facing
	for i in range(_count-1,-1,-1):
		var v := _bone[i].affine_inverse()*local
		if i==_coat:
			# Each row now lifts as well as shears. Invert the same
			# monotone bands used for rendering, including the hem.
			if v.y < _cloth[0].y or v.y >= _cloth[2*ROWS].y: continue
			var k := 0
			while k < ROWS-1 and v.y >= _cloth[2*k+2].y: k += 1
			var u := inverse_lerp(_cloth[2*k].y,_cloth[2*k+2].y,v.y)
			v -= _offset[k].lerp(_offset[k+1],u)
		if not _part[i].has_point(v):continue
		var texel := _origin[i].position+(v-_part[i].position)*SCALE
		if OPAQUE.get_bit(floori(texel.x),floori(texel.y)):return true
	return false


## Preserve each limb's silhouette in projected scene light. The caller passes
## the actor's complete transform into its shadow plane, including any turn.
func draw_shadow(canvas:Node2D, projection:Transform2D, tint:Color) -> void:
	if _role==0:
		canvas.draw_set_transform_matrix(projection)
		var cloth_ink := PackedColorArray([tint])
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),_strip,_under,cloth_ink)
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),_strip,_silk,cloth_ink)
	projection.x *= _facing
	for i in _count:
		canvas.draw_set_transform_matrix(projection*_bone[i])
		if i==_coat:
			_draw_coat(canvas,PackedColorArray([tint]))
		else:
			canvas.draw_texture_rect_region(ART,_part[i],_origin[i],tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
