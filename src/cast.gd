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
var _role := -1
var _facing := 1
var _action := ""
var _last_t := -1.
var _fade_started := -1.
var _stance := Motion.new()
var _last := Motion.new()

# Retain the same draw slots and vertex storage throughout playback.
var _count := 0
var _bone: Array[Transform2D] = []
var _origin: Array[Rect2] = []
var _part: Array[Rect2] = []
var _dye: Array[Color] = []

const TAIL := 22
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
	for strip in [_silk,_under,_welt,_shade,_light]:
		strip.resize(TAIL*2)
	for j in TAIL:
		var mix := smoothstep(-.8,.9,cos(j*.51))
		var tone := Color("c41239").lerp(Color("fa3045"),mix)
		_shade[j] = tone
		_shade[TAIL*2-1-j] = tone.darkened(.12)
		_light[j] = tone.lightened(.26)
		_light[TAIL*2-1-j] = tone

func pose(role:String, action:String, t:float, progress:float, facing:int) -> void:
	var index:int = ROLE.get(role,0)
	if t < _last_t or index!=_role or t==0.:
		_fade_started = -1.
	elif action!=_action:
		var saved := _last
		_last = _stance
		_stance = saved
		_fade_started = t
	elif action in ["idle","wait"] and t-_fade_started>Motion.FADE and t-_last_t<.030 and facing==_facing:
		return
	_action = action
	_last_t = t
	_role = index
	_facing = 1 if facing>=0 else -1
	_stance.sample(role,action,t,progress,1.74*index)
	if t-_fade_started < Motion.FADE:
		_stance.blend_from(_last,smoothstep(0.,Motion.FADE,t-_fade_started))
	hand = _stance.hands[1]*Vector2(_facing,1.)
	_assemble()
	queue_redraw()

func _assemble() -> void:
	_count = 0
	var body := Transform2D(_stance.lean,_stance.hip)
	var neck := body*Vector2(3,-68)
	if _role==0:
		_wind(body*Vector2(-5,-63))
	_arm(0,body*Vector2(-_stance.spread,-54))
	_leg(0)
	_leg(1)
	_mount(SKIRT,Transform2D(_stance.trim,_stance.skirt,0.,_stance.hip))
	_mount(BODY,body)
	_mount(HEAD,Transform2D(_stance.nod,neck))
	if _role!=1:
		_mount(COLLAR,Transform2D(_stance.lean,body*Vector2(0,-63)))
	_arm(1,body*Vector2(_stance.spread,-54))

func _mount(id:int, joint:Transform2D, dim:=false, style:=-1) -> void:
	var rect:Rect2 = REGIONS[id]
	var source := rect.position+Vector2(0.,ROW*(_role if style<0 else style))
	_origin[_count] = Rect2(source*SCALE,rect.size*SCALE)
	_part[_count] = Rect2(rect.position-PIVOTS[id],rect.size)
	_bone[_count] = joint
	_dye[_count] = SHADOW if dim else Color.WHITE
	_count += 1

func _span(id:int,a:Vector2,b:Vector2,len:float,dim:bool) -> void:
	var axis := b-a
	# Preserve cross section with a non-uniform stretch along the bone.
	var unit := axis.normalized()
	_mount(id,Transform2D(unit.orthogonal(),axis/len,a),dim)

func _hinge(a:Vector2,b:Vector2,radius:float,side:float) -> Vector2:
	# Soften the knee and elbow as they approach the reach limit.
	var d := b-a
	var bend := radius*radius-d.length_squared()*.25
	bend = sqrt(.5*(bend+sqrt(bend*bend+324.)))
	return (a+b)*.5+d.normalized().orthogonal()*side*bend

func _leg(i:int) -> void:
	var hip := _stance.hip+Vector2((2*i-1)*5.,0.)
	var ankle := _stance.soles[i]
	var knee := _hinge(hip,ankle,46.5,1.)
	if _stance.dropped>0.:
		knee = knee.lerp(Vector2(33,-39 if i==0 else -14),_stance.dropped)
	_mount(SHOE,Transform2D(_stance.rolls[i],ankle),i==0)
	_span(SHIN,knee,ankle,47.,i==0)
	_span(THIGH,hip,knee,49.,i==0)

func _arm(i:int,shoulder:Vector2) -> void:
	var direction := _stance.palms[i]
	var wrist := _stance.hands[i]-Vector2.RIGHT.rotated(direction)*14.
	var elbow := _hinge(shoulder,wrist,34.7,-1.)
	if _stance.dropped>0.:
		elbow = elbow.lerp((shoulder+wrist)*.5+Vector2.UP*4.,_stance.dropped)
	_span(UPPER,shoulder,elbow,34.,i==0)
	_mount(HAND,Transform2D(direction,wrist),i==0,_stance.hand_shape if i else _stance.rear_shape)
	_span(SLEEVE,elbow,wrist,33.,i==0)

# A pair of free ends share the same anchor but have different drag. Sample
# the traveling wave only along the fabric, keeping its outer contour smooth.
func _wind(knot:Vector2) -> void:
	var t := _last_t
	var span := (116.+_stance.gust*19.)*(1.-.38*_stance.fold)
	var amplitude := 1.-.94*_stance.dropped-.60*_stance.fold
	var droop := (18.-_stance.gust*24.)*amplitude
	var origin := knot*Vector2(_facing,1.)
	for i in TAIL:
		var u := i/float(TAIL-1)
		var j := 2*TAIL-i-1
		var wave := sin(8.*u-t*3.91-.67)
		var end := sin(3.*u-t*2.06)
		var d := (12.*u*end+9.*sin(8.*u-t*3.91)*sqrt(u))*amplitude
		var color_edge := (11.-6.*u+2.*wave)*smoothstep(1.01,.89,u)
		var s := origin+Vector2(-span*u,d+droop*u-6.)
		_silk[i] = s
		_silk[j] = s+Vector2(0.,color_edge)
		_welt[i] = s
		_welt[j] = s+Vector2(0.,color_edge*.23)
		_under[i] = origin+Vector2(-span*.84*u,(16.*u*end+8.*wave*sqrt(u))*amplitude+droop*u+2.)
		_under[j] = _under[i]+Vector2(0.,(10.-4.*u)*smoothstep(1.01,.84,u))

func _draw() -> void:
	if _role==0:
		draw_colored_polygon(_under,Color("a60f34"))
		draw_polygon(_silk,_shade)
		draw_polygon(_welt,_light)
	var reflect := Transform2D(Vector2(_facing,0),Vector2.DOWN,Vector2.ZERO)
	for i in _count:
		draw_set_transform_matrix(reflect*_bone[i])
		draw_texture_rect_region(ART,_part[i],_origin[i],_dye[i])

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
