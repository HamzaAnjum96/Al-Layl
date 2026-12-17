@tool
extends Node2D
## Articulated wardrobe. Each piece is painted once at 6× resolution with its
## own joint pivot. All five roles share one atlas, one gait solver and one
## picking path. The actor node owns the world transform, path and behavior.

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
enum {BODY, HEAD, COLLAR, UPPER, SLEEVE, THIGH, SHIN, SHOE, SKIRT, HAND}
# Source rectangle (in drawing units), then pivot in atlas space.
const REGIONS := [
	Rect2(0,0,56,96),Rect2(56,0,48,50),Rect2(56,50,54,35),
	Rect2(112,0,27,54),Rect2(140,0,25,49),
	Rect2(166,0,34,68),Rect2(201,0,25,64),Rect2(166,70,38,23),
	Rect2(226,0,86,92),Rect2(120,60,30,25)]
const PIVOTS := [
	Vector2(28,76),Vector2(80,37),Vector2(83,66),
	Vector2(126,11),Vector2(152,9),
	Vector2(183,11),Vector2(213,9),Vector2(176,81),
	Vector2(286,15),Vector2(128,73)]

var hand := Vector2.ZERO
var wrist := Vector2.ZERO
var exchange_reach := Vector2.ZERO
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
var _silk_angle := 0.
var _blend_time := .2
var _heading := 1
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
var _white := PackedColorArray([Color.WHITE])


# Retain the same draw slots and vertex storage throughout playback.
var _count := 0
var _bone: Array[Transform2D] = []
var _origin: Array[Rect2] = []
var _part: Array[Rect2] = []
var _dye: Array[Color] = []

const TAIL := 25
var _strip := PackedInt32Array()
var _lining := PackedColorArray([Color("a60f34")])
var _silk := PackedVector2Array()
var _under := PackedVector2Array()
var _welt := PackedVector2Array()
var _shade := PackedColorArray()
var _light := PackedColorArray()

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bone.resize(16)
	_origin.resize(16)
	_part.resize(16)
	_dye.resize(16)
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
	for strip in [_silk,_under,_welt,_shade,_light]:
		strip.resize(TAIL*2)

const SILK_LIGHT := Color("ff4635")
const SILK_DARK := Color("ae092a")
const SILK_EDGE := Color("ff9952")

func pose(role:String, action:String, t:float, progress:float, facing:int,
		yaw:=2., span:=Motion.WALK_STEP, slope:=0., velocity_x:=0.,
		ground:=Vector2.ZERO, ground_scale:=Vector2.ONE) -> void:
	var index:int = ROLE.get(role,0)
	var dt := t - _last_t
	if t < _last_t or index!=_role or t==0.:
		_fade_started = -1.
		_silk_angle = 0.
		_heading = facing
		_pivot = 1.
	elif action!=_action:
		var saved := _last
		_last = _stance
		_stance = saved
		_fade_started = t - minf(.0333,dt)
		match action:
			"startle","down","board": _blend_time = .15
			"sprint","run": _blend_time = .214
			"offer","receive","look","idle": _blend_time = .29
			_: _blend_time = Motion.FADE
	_action = action
	_last_t = t
	_role = index
	if facing != _heading:
		_heading = facing
		for i in 2: _anchors[i] = _last_feet[i] * _ground_scale + _ground
	_ground = ground
	_ground_scale = ground_scale
	_yaw = float(facing) if yaw>1. else yaw
	_pivot = 1.-acos(clampf(_yaw*facing,-1.,1.))/PI
	_facing = 1 if _yaw>=0 else -1
	_turn = 1.-absf(_yaw)
	_impulse = 0.
	_stance.sample(role,action,t,progress,1.74*index,span,slope)
	if action in ["offer","receive"]:
		_stance.hands[1] += exchange_reach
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
	# A tail streaming west in the sea breeze swings down through vertical
	# when the courier outruns the wind. Timed damping preserves momentum.
	if index==0:
		var air := PI*smoothstep(86.,204.,-velocity_x)
		_silk_angle = lerpf(_silk_angle,air,1.-exp(-maxf(dt,0.)*6.1))
	_assemble()
	queue_redraw()

func _assemble() -> void:
	_count = 0
	var side := 1. - _turn
	_hip = _stance.hip * Vector2(side,1.) + Vector2.DOWN * (_turn*1.9)
	var body := Transform2D(_stance.lean*side,_hip)
	var neck := body*Vector2(3*side,-68)
	if _role==0:
		_wind(body*Vector2(-5*side,-63))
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
	_mount(HEAD,Transform2D(_stance.nod*side,neck),false,-1,head_on)
	if _role!=1:
		_mount(COLLAR,Transform2D(_stance.lean*side,body*Vector2(0,-63)),false,-1,square)
	_arm(1,body*Vector2(_stance.spread,-54))

func _mount(id:int, joint:Transform2D, dim:=false, style:=-1, front:=false) -> void:
	var rect:Rect2 = REGIONS[id]
	_part[_count] = Rect2(rect.position-PIVOTS[id],rect.size)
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
	var force := 3.+7.*_stance.gust
	var knee := .14*(_stance.soles[1].x-_stance.soles[0].x)
	for row in ROWS+1:
		var v := float(row)/ROWS
		var drop := smoothstep(.15,.98,v)
		var roll := sin(5.5*v - _last_t*4.1 - _role*1.7)
		var fold := drop*(force*roll+knee*(1.-v)) * billow
		_offset[row] = Vector2(fold,0.)
		for j in 2:
			var uv := Vector2(j,v)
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

func _leg(i:int) -> void:
	var lateral := float(i*2-1)
	var hip := _hip+Vector2(lateral*5.*_yaw*_facing,0.)
	# A pivot is two consecutive steps. Pin the supporting foot to its
	# world contact until lift-off, and advance the other through a low arc.
	var ankle := _stance.soles[i]
	if _pivot < 1.:
		var step := smoothstep(.30*i,.70+.30*i,_pivot)
		var fixed := (_anchors[i]-_ground)/_ground_scale
		var next := ankle * Vector2(_heading,1.)
		ankle = fixed.lerp(next,step) * Vector2(_facing,1.)
		ankle.y -= 10.*sin(PI*step)
	_last_feet[i] = ankle * Vector2(_facing,1.)
	var knee := _hinge(hip,ankle,46.5,1.-_turn)
	if _stance.dropped>0.:
		knee = knee.lerp(Vector2(33,-39 if i==0 else -14),_stance.dropped)
	var shoe := Transform2D(_stance.rolls[i]*(1.-_turn),ankle)
	shoe.x *= 1.-.55*_turn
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
	_span(UPPER,shoulder,elbow,34.,i==0)
	_mount(HAND,Transform2D(direction,socket),i==0,_stance.hand_shape if i else _stance.rear_shape)
	_span(SLEEVE,elbow,socket,33.,i==0)

# A pair of free ends share the same anchor but have different drag. Sample
# the traveling wave only along the fabric, keeping its outer contour smooth.
func _wind(knot:Vector2) -> void:
	var t := _last_t
	var span := (116.+_stance.gust*19.)*(1.-.38*_stance.fold)*(1.-.86*_stance.tuck)
	var sweep := lerpf(-_silk_angle,-.87,_stance.tuck)
	var amplitude := 1.-.94*_stance.dropped-.60*_stance.fold
	var droop := (18.-_stance.gust*24.)*amplitude
	var origin := knot*Vector2(_facing,1.)
	for i in TAIL:
		var u := i/float(TAIL-1)
		var j := 2*TAIL-i-1
		var wave := sin(8.*u-t*3.91-.67)
		var end := sin(3.*u-t*2.06)
		var d := (12.*u*end+9.*sin(8.*u-t*3.91)*sqrt(u))*amplitude
		# The highlight rolls over each travelling fold. The bias-cut ends
		# part in the breeze and reunite as the courier bends into cover.
		var roll := smoothstep(-.7,.6,cos(8.*u-t*3.91))
		var tone := SILK_DARK.lerp(SILK_LIGHT,roll)
		_shade[i] = tone
		_shade[j] = tone.darkened(.16)
		_light[i] = tone.lerp(SILK_EDGE,.33 + .40*roll)
		_light[j] = tone
		var color_edge := (14.-5.*u+2.*wave)*(1.-smoothstep(.84,1.02,u))
		var s := origin+Vector2(-span*u,d+droop*u-6.).rotated(sweep)
		_silk[i] = s
		_silk[j] = s+Vector2(0.,color_edge).rotated(sweep)
		_welt[i] = s
		_welt[j] = s+Vector2(0.,color_edge*(.05+.15*roll)).rotated(sweep)
		_under[i] = origin+Vector2(-span*.87*u,(12.*u*end+13.*wave*sqrt(u)+8.*u)*amplitude+droop*u+3.).rotated(sweep)
		_under[j] = _under[i]+Vector2(0.,(12.-3.*u)*(1.-smoothstep(.83,1.02,u))).rotated(sweep)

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
			_draw_coat(layer,_white)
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
			var row := clampf((v.y-_part[i].position.y)*ROWS/_part[i].size.y,0.,ROWS)
			var k := mini(floori(row),ROWS-1)
			v -= _offset[k].lerp(_offset[k+1],row-k)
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
