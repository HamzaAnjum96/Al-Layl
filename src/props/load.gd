@tool
extends "res://src/props/fibre.gd"
## Origin is the rest point of the load. The anchor remains fixed while the
## payload swings about it. Floor and drop length are in stage coordinates.
signal landed(at:Vector2,kind:String)

@export_enum("cargo","lamp","basket") var kind := "lamp":
	set(value):
		kind = value
		_refresh()
@export_range(50.,480.) var drop_length := 119.:
	set(value):
		drop_length = value
		_refresh()
@export var floor_y := 656.:
	set(value):
		floor_y = value
		queue_redraw()
@export var tether := Vector2.ZERO:
	set(value):
		tether = value
		queue_redraw()

func _refresh() -> void:
	if has_node("Body"):get_node("Body").queue_redraw()
	queue_redraw()

var at := Vector2.ZERO
var speed := Vector2.ZERO
var spin := 0.
var angle := 0.
var clock := 0.
var snapped_at := 0.
var rest := false
var cut := false
var smashed := false
var scars:Array[Vector2] = []
var top:float:
	get:return position.y-drop_length
var source:Vector2:
	get:return position

func _ready() -> void:
	if Engine.is_editor_hint():set_notify_local_transform(true)
	reset()

func _notification(code:int) -> void:
	if code==NOTIFICATION_LOCAL_TRANSFORM_CHANGED and Engine.is_editor_hint():
		_refresh()

func reset() -> void:
	speed = Vector2.ZERO
	at = position
	clock = 0.
	spin = 0.
	angle = 0.
	rest = false
	cut = false
	smashed = false
	scars.clear()
	$Body.transform = Transform2D.IDENTITY
	_refresh()

func update_scene(dt:float,t:float) -> void:
	clock = t
	if not cut and not smashed:
		var omega := sqrt(632./drop_length)
		var amplitude := (.017 if kind=="cargo" else .064)
		var phase := omega*t+position.y*1.54
		angle = sin(phase)*amplitude
		at = V(position.x,top)+Vector2.DOWN.rotated(angle)*drop_length
		speed = V(-drop_length*amplitude*omega*cos(phase),0)
	elif not rest:
		at += speed*dt+V(0,648.*dt*dt)
		speed.y += dt*1296.
		angle += dt*spin
		var plane := floor_y-(26.*scale.y if kind=="basket" and not smashed else 0.)
		if at.y>=plane:
			at.y = plane
			_refresh()
			rest = true
			if kind=="cargo":
				angle = 0.
				landed.emit(at+V(0,65.*scale.y),"crate")
			else:
				smashed = true
				landed.emit(V(at.x,floor_y),"fruit" if kind=="basket" else "lamp")
	if rest and clock-snapped_at>4.:return
	$Body.position = (at-position)/scale
	$Body.rotation = angle
	if kind=="lamp" or cut or smashed:queue_redraw()

# A single geometry definition feeds both the cached render and the
# dynamic collision test. Each pair is in the swinging body's local space.
func sling() -> Array:
	var anchor := V(0,-drop_length/scale.y)
	if kind=="lamp":return [[anchor,V(0,-48.)]]
	var cargo := kind=="cargo"
	var hub := V(0,-124. if cargo else -70.)
	var links := [[anchor,hub]]
	for x in ([-85.,-13.,58.] if cargo else [-46.,46.]):
		links.append([hub,V(x,-59. if cargo else -20.)])
	return links

func _sever(where:Vector2) -> String:
	cut = true
	_refresh()
	snapped_at = clock
	spin = (.12 if kind=="cargo" else 1.4)*signf(where.x-at.x+.01)
	return "rope"

func strike(point:Vector2) -> String:
	var eye := V(position.x,top)
	if kind=="cargo" and eye.distance_to(point)<19.:return "metal"
	if smashed:return ""
	var offset := (point-at).rotated(-angle)/scale
	if not cut:
		if tether!=Vector2.ZERO and Geometry2D.get_closest_point_to_segment(point,eye,eye+tether).distance_to(point)<10.:
			return _sever(point)
		for link in sling():
			var closest := Geometry2D.get_closest_point_to_segment(offset,link[0],link[1])
			if closest.distance_to(offset)*scale.x<10.:return _sever(point)
	if kind=="cargo" and Rect2(-103,-63,206,128).has_point(offset):
		if not cut and minf(absf(offset.x+85.),absf(offset.x-58.))<8.:
			return _sever(point)
		scars.append(offset)
		_refresh()
		return "wood"
	if kind=="lamp" and (offset*V(1,.66)).length()<34.:
		smashed = true
		snapped_at = clock
		speed.x += signf(at.x-point.x)*21.
		_refresh()
		return "lamp"
	if kind=="basket" and absf(offset.x)<51. and absf(offset.y)<31.:
		smashed = true
		snapped_at = clock
		_refresh()
		return "fruit"
	return ""

func intensity() -> float:
	# Position offsets keep adjacent flames out of phase at the same mission time.
	var t := clock + position.x*.057
	return .889+.074*sin(t*5.71)+.038*sin(t*11.22)+.045*sin(t*2.81+.43*sin(t*6.3))

func _draw() -> void:
	if Engine.is_editor_hint():at = position
	draw_set_transform(-position/scale,0.,Vector2.ONE/scale)
	var eye := V(position.x,top)
	var age := clampf(clock-snapped_at,0.,4.)
	if kind=="cargo":
		var shade := smoothstep(0.,1.,(at.y-position.y)/maxf(1.,floor_y-position.y))
		var x := at.x if cut else position.x
		var y := floor_y+65.*scale.y
		g(Color(.08,.06,.20,.42+.44*shade),"23164415",[x-89,y-3,x+85,y-4,x-28,y+71,x-427,y+95])
		glow(V(x,y),143,Color(.08,.04,.21,.1+.86*shade),.15)
		l("17143a",[eye.x,eye.y-46,eye.x,eye.y],11.)
		dot("0c102b",eye.x,eye.y,23.)
		draw_arc(eye,21,0.,TAU,48,Color("cc7340"),2.7,true)
		draw_arc(eye,20,-2.91,-1.3,18,Color("ffd587"),2.5,true)
		dot("70405b",eye.x,eye.y,14.)
		dot("120e2a",eye.x,eye.y,8.)
		dot("d18752",eye.x-1.,eye.y,4.)
	if not cut and not smashed:
		if tether!=Vector2.ZERO:_cord(eye,eye+tether,5.8)
	elif kind=="lamp":
		var rotation_offset := sin(8.2*age)*.63*exp(-age*1.3)
		_chain(eye,eye+V(0,drop_length-48.*scale.y).rotated(rotation_offset))
	else:
		# Recoil travels down the loose ends, with a shorter swing at the eye.
		_loose(eye,age,drop_length*.36,PI*.69)
		if tether!=Vector2.ZERO:_loose(eye+tether,age,tether.length()*.73,PI)
	if smashed:
		if kind=="basket" and not rest:
			for i in 9:
				var offset := V(sin(17.*i+1.)*48.,cos(i*9.)*22.)
				dot("e95b27" if i%2 else "ff9226",at.x+offset.x,at.y+offset.y,7.)
		if rest and kind=="lamp":
			for i in 7:
				var x := at.x+sin(i*18.5)*36.
				var y := at.y+fmod(i*7.,12.)
				p("9e8397",[x,y,x-4,y-6,x+7,y+2])
		return
	if kind=="lamp":
		var light := intensity()
		var reach := clampf(1.-(floor_y-at.y)/530.,.33,1.)
		# The openwork lantern throws two wedges down the wall.
		var len_y := floor_y+12.-at.y
		var beam := minf(112.,len_y*.48)
		if len_y>0.:
			var tilt := -32. if position.x < 800 else 12.
			var tint := Color(1.,.56,.11,(.24 if position.x > 800 else .07)*light)
			var base := Color(1.,.59,.31,.075 if position.x > 800 else .012)
			g(tint,base,[at.x-6,at.y,at.x+12,at.y,at.x+beam+tilt,floor_y+18,at.x-1+tilt,floor_y+21])
			g(tint,base,[at.x-12,at.y,at.x-8,at.y,at.x-18+tilt,floor_y+21,at.x-beam+tilt,floor_y+24])
		glow(at,308.*scale.x,Color(1.,.23,.045,.71*light),1.11)
		glow(at,148.*scale.x,Color(1.,.46,.06,.94*light))
		glow(at,74.*scale.x,Color(1.,.83,.34,.85*light))
		glow(at,42.*scale.x,Color(1.,.98,.55,.72*light))
		# Glow and near-floor reflection converge as a lit lantern drops.
		glow(V(at.x,floor_y+17),138.*scale.x,Color(1.,.37,.09,light*.64*reach),.34)
		glow(V(at.x,floor_y+24),74.*scale.x,Color(1.,.83,.34,light*.64*reach),.28)

func _loose(anchor:Vector2,t:float,stretch:float,start:float) -> void:
	var a := anchor
	for i in 5:
		var delay := t-.036*i
		var theta := PI*.5+(start-PI*.5)*exp(-1.62*maxf(0.,delay))*cos(maxf(0.,delay)*8.)
		var b := a+Vector2.from_angle(theta)*(stretch*.2)
		_cord(a,b,3.5 if kind=="cargo" else 2.2)
		a = b
