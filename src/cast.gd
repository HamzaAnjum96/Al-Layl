@tool
extends Node2D
## Articulated wardrobe. Each piece is painted once at 6× resolution with its
## own joint pivot. All five roles share one atlas, one gait solver and one
## picking path. The actor node owns the world transform, path and behavior.

const Motion = preload("res://src/rig/motion.gd")
const ART = preload("res://src/rig/wardrobe.png")
const OPAQUE = preload("res://src/rig/wardrobe.res")
const ROLE := {"courier":0,"buyer":1,"guard":2,"porter":3,"sailor":4}
const SHADOW := Color(.78,.76,.92)
const SCALE := 6.
const HEM_SKEW := [.27,.33,.20,.11,.11]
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
## Progress of the hand toward a concealed pocket. Zero for an empty hand.
var sash := 0.
var _role := -1
var _facing := 1
var _action := ""
var _last_t := -1.
var _fade_started := -1.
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
var _patch := PackedByteArray()


# Retain the same draw slots and vertex storage throughout playback.
var _count := 0
var _bone: Array[Transform2D] = []
var _origin: Array[Rect2] = []
var _part: Array[Rect2] = []
var _dye: Array[Color] = []

const TAIL := 25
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
	_patch.resize(16)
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
			"sprint","run": _blend_time = .18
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
	_stance.sample(role,action,t,progress,1.74*index,span,slope)
	if sash > 0.:
		_stance.hands[1] = _stance.hands[1].lerp(_stance.hip + Vector2(14.,-6.),sash)
		_stance.palms[1] = lerp_angle(_stance.palms[1],.61,sash)
		_stance.hand_shape = Motion.PINCH
	if t-_fade_started < _blend_time:
		_stance.blend_from(_last,smoothstep(0.,_blend_time,t-_fade_started))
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
	# Ease the trailing hem back towards the center of the belt as the
	# character faces the camera. Preserve the width where it meets the sash.
	var hem := Transform2D(_stance.trim*side,_stance.skirt,0.,_hip)
	hem.x *= 1.-.21*_turn
	hem.y.x += HEM_SKEW[_role]*_turn
	_mount(SKIRT,hem)
	_mount(BODY,body)
	_mount(HEAD,Transform2D(_stance.nod*side,neck))
	if _role!=1:
		_mount(COLLAR,Transform2D(_stance.lean*side,body*Vector2(0,-63)))
	_arm(1,body*Vector2(_stance.spread,-54))

func _mount(id:int, joint:Transform2D, dim:=false, style:=-1) -> void:
	var rect:Rect2 = REGIONS[id]
	var source := rect.position+Vector2(0.,ROW*(_role if style<0 else style))
	_origin[_count] = Rect2(source*SCALE,rect.size*SCALE)
	_part[_count] = Rect2(rect.position-PIVOTS[id],rect.size)
	_bone[_count] = joint
	_dye[_count] = SHADOW if dim else Color.WHITE
	_patch[_count] = id
	_count += 1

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
	var knee := _hinge(hip,ankle,46.5,1.)
	knee.x = lerpf(knee.x,ankle.x*.68,_turn)
	if _stance.dropped>0.:
		knee = knee.lerp(Vector2(33,-39 if i==0 else -14),_stance.dropped)
	var shoe := Transform2D(_stance.rolls[i]*(1.-_turn),ankle)
	shoe.x *= 1.-.55*_turn
	_mount(SHOE,shoe,i==0)
	_span(SHIN,knee,ankle,47.,i==0)
	_span(THIGH,hip,knee,49.,i==0)

func _arm(i:int,shoulder:Vector2) -> void:
	# Rotate both arms through a relaxed front three-quarter pose instead
	# of reflecting the extended wrist when the actor changes direction.
	var lateral := float(i*2-1)*_facing
	var palm := _stance.hands[i]
	palm = palm.lerp(Vector2(10.*lateral,_hip.y+(-7 if i==1 else 1)),_turn)
	if i==1: hand = palm*Vector2(_facing,1.)
	shoulder = shoulder.lerp(_hip+Vector2(13.*lateral,-54.),_turn)
	var direction := lerp_angle(_stance.palms[i],PI*.5,_turn)
	var wrist := palm-Vector2.RIGHT.rotated(direction)*14.
	var elbow := _hinge(shoulder,wrist,34.7,-1.)
	elbow = elbow.lerp(_hip+Vector2(27.*lateral,-23.),_turn)
	if _stance.dropped>0.:
		elbow = elbow.lerp((shoulder+wrist)*.5+Vector2.UP*4.,_stance.dropped)
	_span(UPPER,shoulder,elbow,34.,i==0)
	_mount(HAND,Transform2D(direction,wrist),i==0,_stance.hand_shape if i else _stance.rear_shape)
	_span(SLEEVE,elbow,wrist,33.,i==0)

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
	if _role==0:
		draw_colored_polygon(_under,Color("a60f34"))
		draw_polygon(_silk,_shade)
		draw_polygon(_welt,_light)
	var reflect := Transform2D(Vector2(_facing,0),Vector2.DOWN,Vector2.ZERO)
	for i in _count:
		draw_set_transform_matrix(reflect*_bone[i])
		draw_texture_rect_region(ART,_part[i],_origin[i],_dye[i])
		if _turn > .001 and _patch[i] <= COLLAR:
			# A face-on fold of cloth borrows equal light from both sides.
			# As the shoulder turns away the far-side glint dies out.
			var flipped := reflect*_bone[i]
			flipped.x *= -1.
			draw_set_transform_matrix(flipped)
			draw_texture_rect_region(ART,_part[i],_origin[i],Color(_dye[i],.5*_turn))

func hit(local:Vector2) -> bool:
	if _role<0:return false
	if _role==0 and (Geometry2D.is_point_in_polygon(local,_silk) or Geometry2D.is_point_in_polygon(local,_under)):
		return true
	local.x *= _facing
	for i in range(_count-1,-1,-1):
		var v := _bone[i].affine_inverse()*local
		if not _part[i].has_point(v):continue
		var texel := _origin[i].position+(v-_part[i].position)*SCALE
		if OPAQUE.get_bit(floori(texel.x),floori(texel.y)):return true
	return false


## Preserve each limb's silhouette in projected scene light. The caller passes
## the actor's complete transform into its shadow plane, including any turn.
func draw_shadow(canvas:Node2D, projection:Transform2D, tint:Color) -> void:
	if _role==0:
		canvas.draw_set_transform_matrix(projection)
		canvas.draw_colored_polygon(_under,tint)
		canvas.draw_colored_polygon(_silk,tint)
	projection.x *= _facing
	for i in _count:
		canvas.draw_set_transform_matrix(projection*_bone[i])
		canvas.draw_texture_rect_region(ART,_part[i],_origin[i],tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
