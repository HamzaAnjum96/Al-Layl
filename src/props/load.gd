@tool
extends "res://src/props/fibre.gd"
## Origin is the rest point of the load. The anchor remains fixed while the
## payload swings about it. Floor and drop length are in stage coordinates.
signal landed(at:Vector2,kind:String)

const Citrus := preload("res://src/props/citrus.gd")
var spill: Citrus
const WICK := preload("res://src/lighting/lantern.png")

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
	elif kind == "basket":
		spill = Citrus.new()
		spill.name = "Spill"
		add_child(spill)
	reset()

func _notification(code:int) -> void:
	if code==NOTIFICATION_LOCAL_TRANSFORM_CHANGED and Engine.is_editor_hint():
		_refresh()

func reset() -> void:
	if spill: spill.reset()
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
	if spill: spill.advance(dt)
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
				if spill and not smashed: spill.release(self)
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
	if smashed:return "fruit" if spill and spill.strike(point) else ""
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
		if spill: spill.release(self)
		smashed = true
		snapped_at = clock
		_refresh()
		return "fruit"
	return ""

func intensity() -> float:
	# Position offsets keep adjacent flames out of phase at the same mission time.
	var t := clock + position.x*.057
	return .889+.074*sin(t*5.71)+.038*sin(t*11.22)+.045*sin(t*2.81+.43*sin(t*6.3))

func _paint_plane() -> void:
	if Engine.is_editor_hint():at = position
	place(-position/scale,0.,Vector2.ONE/scale)
	var eye := V(position.x,top)
	var age := clampf(clock-snapped_at,0.,4.)
	if kind=="cargo":
		# The cast bronze cheek sits above the bearing. Keep the bright
		# tether exposed where it crosses the wheel.
		l("17143a",[eye.x,eye.y-46,eye.x,eye.y],11.)
		l("794559",[eye.x-3,eye.y-41,eye.x-3,eye.y-23],2.3)
		dot("100d28",eye.x,eye.y,23.)
		dot("a5503a",eye.x,eye.y,21.5)
		dot("f6ab54",eye.x-.6,eye.y-1.,20.3)
		dot("271737",eye.x,eye.y,17.8)
		dot("632d46",eye.x,eye.y+.4,14.7)
		for j in 6:
			var direction := Vector2.from_angle(j*TAU/6.+.28)
			var tangent := direction.orthogonal()
			var tip := eye+direction*13.8
			fill_shape(PackedVector2Array([
				eye+direction*9.,tip+tangent*4.2,tip-tangent*4.2]),Color("1d122e"))
		dot("261231",eye.x,eye.y,9.2)
		dot("ca653c",eye.x,eye.y,7.4)
		dot("411e38",eye.x,eye.y,5.)
		dot("ffce76",eye.x-1.,eye.y-1.,3.7)
		_flush()
		draw_arc(eye,20.,-2.8,-1.3,18,Color("ffe9a4"),2.6,true)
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
		if kind=="basket":
			if rest:
				_broken_rushes()
		elif rest and kind=="lamp":
			_broken_lamp()
		return
	if kind=="lamp":
		var light := intensity()
		var reach := clampf(1.-(floor_y-at.y)/530.,.33,1.)
		# The openwork lantern throws two wedges down the wall.
		var len_y := floor_y+12.-at.y
		var beam := minf(112.,len_y*.48)
		if len_y>0.:
			var tilt := -32. if position.x < 800 else 12.
			var tint := Color(1.,.56,.11,(.29 if position.x > 800 else .085)*light)
			var base := Color(1.,.59,.31,.075 if position.x > 800 else .012)
			g(tint,base,[at.x-6,at.y,at.x+12,at.y,at.x+beam+tilt,floor_y+18,at.x-1+tilt,floor_y+21])
			g(tint,base,[at.x-12,at.y,at.x-8,at.y,at.x-18+tilt,floor_y+21,at.x-beam+tilt,floor_y+24])
		# A single warm, multi-radius halo stays anchored to the moving flame.
		_flush()
		var reach_xy := V(272.,302.)*scale.x
		draw_texture_rect(WICK, Rect2(at-reach_xy,reach_xy*2.), false, Color(1.,1.,1.,light))
		# Glow and near-floor reflection converge as a lit lantern drops.
		glow(V(at.x,floor_y+17),138.*scale.x,Color(1.,.37,.09,light*.31*reach),.34)
		glow(V(at.x,floor_y+24),74.*scale.x,Color(1.,.83,.34,light*.31*reach),.28)

func _loose(anchor:Vector2,t:float,stretch:float,start:float) -> void:
	var a := anchor
	for i in 5:
		var delay := t-.036*i
		var theta := PI*.5+(start-PI*.5)*exp(-1.62*maxf(0.,delay))*cos(maxf(0.,delay)*8.)
		var b := a+Vector2.from_angle(theta)*(stretch*.2)
		_cord(a,b,3.5 if kind=="cargo" else 2.2)
		a = b

# Leave ragged sections of the weave and a broken rim at the impact point.
# The loose fruit and flying weave are drawn by the Spill child.
func _broken_rushes() -> void:
	# The mount is still at the hook. Cancel it before positioning
	# each half on the stones, where the opening weave came down.
	var ground := V(at.x,floor_y)
	var spread := 54. if spill and spill._direct else 0.
	place((ground-position-V(spread,0.))/scale,0.,Vector2.ONE/scale)
	p("1d123797",[-55,0,-10,-4,2,2,-12,6])
	p("371433",[-49,-12,-31,-7,-29,-13,-24,-5,-17,-7,-8,-11,-11,-2,-35,3])
	p("b94928",[-49,-12,-23,-4,-11,-6,-14,-2,-34,-1])
	p("ffb554",[-49,-12,-23,-4,-37,-6])
	l("e89944",[-30,3,-7,-9],2.)
	place((ground-position+V(spread,0.))/scale,0.,Vector2.ONE/scale)
	p("1d123797",[12,0,42,-4,62,2,21,5])
	p("53213a",[17,2,30,-11,32,-6,45,-12,38,2])
	p("dd8647",[25,-2,47,-13,37,-4])
	l("ab5934",[19,-3,53,1],2.6)

func _broken_lamp() -> void:
	place((V(at.x,floor_y)-position)/scale,0.,Vector2.ONE/scale)
	p("100e30b9",[-48,6,-12,-1,26,-4,51,7,9,10])
	p("29162f",[-17,-4,-12,-12,17,-1,18,3,-13,5])
	p("6c2f37",[-16,-3,-11,-10,2,-5,8,2,-7,1])
	p("d87843",[-12,-12,14,-2,2,-4,-14,-10])
	p("261535",[-12,-10,-11,-6,-7,-7])
	for i in 7:
		var x := sin(i*18.5)*40.
		var y := fmod(i*7.,12.)
		p("64638d",[x,y,x-4,y-6,x+7,y+2])
		p("dec09c",[x,y-1,x-4,y-6,x+5,y])
